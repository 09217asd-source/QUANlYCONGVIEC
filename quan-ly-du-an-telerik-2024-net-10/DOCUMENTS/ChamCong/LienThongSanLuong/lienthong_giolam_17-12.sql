/* 17/12/2026 — «Đồng bộ sản lượng»: GIỜ BẮT ĐẦU / KẾT THÚC từ hệ thống nguồn → Dữ liệu chấm công chỉnh lý (CHINHLY_DULIEUCHAMCONG).
   Nguồn trả ThoiGianBatDau / ThoiGianKetThuc (tên khác thì khai ở CL_SLLT_NGUON.CauTruc) → GioVao / GioRa. Gọi từ BE/Helper/SanLuongLienThong.cs sau sp_CL_SLLT_Nhan.
   · Ghép nhân sự theo CCCD như import Excel (ChamCongChinhLyService): chỉ so chữ số, chỉ ghép khi CCCD thuộc đúng 1 hồ sơ.
     Không khớp / CCCD trùng nhiều hồ sơ → VẪN LƯU với NhanSuId = NULL (như import); lượt sau khớp được thì tự gắn. Dòng nguồn không có CCCD → bỏ qua (như import).
   · KHÔNG đè giờ có sẵn (QR, import Excel, nhập tay): chỉ thêm khi người đó chưa có dòng trong ngày; chỉ sửa dòng do chính đồng bộ ghi và chưa ai sửa (NguoiTao = NguoiSua = 'lienthong').
   · Dòng 'lienthong' đã bị người dùng xoá thì không tạo lại. Không ghi tháng đã khoá (fn_CL_SLLT_Khoa).
   · Chưa đổi cách tính tiền: giờ công vẫn theo sp_CL_SLLT_GioTamTinh.
   CHẠY TRƯỚC khi cài BE mới, SAU lienthong_sanluong_16-12.sql (chạy lại tệp đó thì phải chạy lại tệp này). Chạy lại được (idempotent).
   DEV: chưa chạy · PROD: chưa chạy. Phục hồi: khối cuối tệp. */
SET NOCOUNT ON;
GO
/* Chuẩn hoá CCCD: chỉ giữ chữ số — giống NormalizeCCCD trong ChamCongChinhLyService */
CREATE OR ALTER FUNCTION dbo.fn_CL_SLLT_CCCD (@s NVARCHAR(256))
RETURNS VARCHAR(256)
AS
BEGIN
    DECLARE @i INT = PATINDEX('%[^0-9]%', @s COLLATE Latin1_General_BIN2);
    WHILE @i > 0 SELECT @s = STUFF(@s, @i, 1, N''), @i = PATINDEX('%[^0-9]%', @s COLLATE Latin1_General_BIN2);
    RETURN NULLIF(CAST(@s AS VARCHAR(256)), '');
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_CL_SLLT_GioLam
    @NguonId UNIQUEIDENTIFIER, @Tu DATE, @Den DATE, @Json NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @Da UNIQUEIDENTIFIER, @them INT = 0, @sua INT = 0, @luc DATETIME = GETDATE();
    SELECT @Da = DuAnId FROM dbo.CL_SLLT_NGUON WHERE Id = @NguonId AND IsDeleted = 0;
    IF @Da IS NULL RETURN;

    -- một người (CCCD) × ngày: giờ vào sớm nhất, giờ ra muộn nhất
    SELECT x.CCCD COLLATE DATABASE_DEFAULT AS CCCD, x.N AS Ngay, MIN(x.B) AS GioVao, MAX(x.E) AS GioRa INTO #g
    FROM (SELECT dbo.fn_CL_SLLT_CCCD(j.C) AS CCCD, j.N, j.B, j.E FROM OPENJSON(@Json) WITH (C NVARCHAR(256), N DATE, B DATETIME, E DATETIME) j WHERE j.N BETWEEN @Tu AND @Den AND (j.B IS NOT NULL OR j.E IS NOT NULL)) x
    WHERE x.CCCD IS NOT NULL GROUP BY x.CCCD, x.N;
    UPDATE #g SET GioRa = NULL WHERE GioRa <= GioVao;
    DELETE FROM #g WHERE GioVao IS NULL AND GioRa IS NULL;
    IF NOT EXISTS (SELECT 1 FROM #g) RETURN;

    -- ghép nhân sự: CCCD thuộc đúng 1 hồ sơ
    SELECT h.CCCD COLLATE DATABASE_DEFAULT AS CCCD, MIN(CAST(h.Id AS VARCHAR(36))) AS NhanSuId INTO #ns
    FROM (SELECT t.Id, dbo.fn_CL_SLLT_CCCD(t.CCCD) AS CCCD FROM dbo.THONGTINNHANSU t WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.CCCD IS NOT NULL) h
    WHERE h.CCCD IS NOT NULL GROUP BY h.CCCD HAVING COUNT(*) = 1;
    SELECT g.CCCD, g.Ngay, g.GioVao, g.GioRa, t.Id AS NhanSuId, ISNULL(LTRIM(RTRIM(t.MaNhanSu)), N'') AS MaNhanSu INTO #d
    FROM #g g LEFT JOIN #ns n ON n.CCCD = g.CCCD LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = CAST(n.NhanSuId AS UNIQUEIDENTIFIER);
    DELETE d FROM #d d JOIN (SELECT Ngay FROM (SELECT DISTINCT Ngay FROM #d) z WHERE dbo.fn_CL_SLLT_Khoa(@Da, z.Ngay) IS NOT NULL) k ON k.Ngay = d.Ngay;
    IF NOT EXISTS (SELECT 1 FROM #d) RETURN;

    BEGIN TRAN;
    UPDATE c SET GioVao = d.GioVao, GioRa = d.GioRa, NhanSuId = ISNULL(d.NhanSuId, c.NhanSuId), MaNhanSu = CASE WHEN d.NhanSuId IS NULL THEN c.MaNhanSu ELSE d.MaNhanSu END, NgaySua = @luc
    FROM dbo.CHINHLY_DULIEUCHAMCONG c JOIN #d d ON d.CCCD = c.CCCD AND c.Ngay >= d.Ngay AND c.Ngay < DATEADD(DAY, 1, d.Ngay)
    WHERE c.IsDeleted = 0 AND c.NguoiTao = 'lienthong' AND c.NguoiSua = 'lienthong'
      AND (ISNULL(c.GioVao, '19000101') <> ISNULL(d.GioVao, '19000101') OR ISNULL(c.GioRa, '19000101') <> ISNULL(d.GioRa, '19000101') OR (c.NhanSuId IS NULL AND d.NhanSuId IS NOT NULL))
      AND NOT EXISTS (SELECT 1 FROM dbo.CHINHLY_DULIEUCHAMCONG k WHERE k.Id <> c.Id AND k.NhanSuId = d.NhanSuId AND k.IsDeleted = 0 AND k.Ngay >= d.Ngay AND k.Ngay < DATEADD(DAY, 1, d.Ngay));   -- người đó đã có giờ từ nơi khác
    SET @sua = @@ROWCOUNT;
    INSERT dbo.CHINHLY_DULIEUCHAMCONG (Id, NhanSuId, MaNhanSu, CCCD, Ngay, GioVao, GioRa, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
    SELECT NEWID(), d.NhanSuId, d.MaNhanSu, d.CCCD, d.Ngay, d.GioVao, d.GioRa, @luc, 'lienthong', @luc, 'lienthong', 0
    FROM #d d
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CHINHLY_DULIEUCHAMCONG c WITH (UPDLOCK, HOLDLOCK) WHERE c.Ngay >= d.Ngay AND c.Ngay < DATEADD(DAY, 1, d.Ngay) AND (c.IsDeleted = 0 OR c.NguoiTao = 'lienthong')
                        AND (c.NhanSuId = d.NhanSuId OR dbo.fn_CL_SLLT_CCCD(c.CCCD) = d.CCCD));
    SET @them = @@ROWCOUNT;
    IF @them + @sua > 0 INSERT dbo.CL_SLLT_LAN (NguonId, Loai, SoGhi, GhiChu) VALUES (@NguonId, 'GIO', @them + @sua, CONCAT(N'Thêm ', @them, N', cập nhật ', @sua, N' · ghép theo CCCD'));
    COMMIT;
END
GO
/* sp_CL_SLLT lệnh «o»: trả thêm giờ đang có ở Dữ liệu chấm công chỉnh lý (mọi nguồn: đồng bộ, QR, import) */
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_CL_SLLT')),
        @c1 NVARCHAR(400) = N'o.TrangThai, o.LyDo, o.AnhHuongTien,',
        @c2 NVARCHAR(400) = N'FROM dbo.CL_SLLT_O o LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = o.NhanSuId LEFT JOIN dbo.DM_CONGVIEC c ON c.Id = o.CongViecId';
IF @d IS NULL THROW 50001, N'Chưa có dbo.sp_CL_SLLT — chạy lienthong_sanluong_16-12.sql trước.', 1;
IF CHARINDEX(N'ThoiGianBatDau', @d) = 0
BEGIN
    IF (LEN(@d) - LEN(REPLACE(@d, @c1, N''))) <> LEN(@c1) OR (LEN(@d) - LEN(REPLACE(@d, @c2, N''))) <> LEN(@c2) THROW 50002, N'dbo.sp_CL_SLLT đã khác bản 16/12 — không tự sửa, cần xem lại.', 1;
    SET @d = REPLACE(@d, @c1, @c1 + N' CONVERT(VARCHAR(19), gl.GioVao, 126) AS ThoiGianBatDau, CONVERT(VARCHAR(19), gl.GioRa, 126) AS ThoiGianKetThuc,');
    SET @d = REPLACE(@d, @c2, @c2 + N'
                OUTER APPLY (SELECT TOP 1 x.GioVao, x.GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG x WHERE x.NhanSuId = o.NhanSuId AND x.IsDeleted = 0 AND x.Ngay >= o.Ngay AND x.Ngay < DATEADD(DAY, 1, o.Ngay) ORDER BY x.NgaySua DESC) gl /* 17/12: lienthong_giolam_17-12.sql */');
    SET @d = STUFF(@d, CHARINDEX(N'CREATE', @d), 6, N'ALTER');
    EXEC (@d);
END
GO
/* PHỤC HỒI:
   DELETE dbo.CHINHLY_DULIEUCHAMCONG WHERE NguoiTao = 'lienthong' AND NguoiSua = 'lienthong';   -- chỉ giờ do đồng bộ ghi và chưa ai sửa
   DROP PROCEDURE dbo.sp_CL_SLLT_GioLam; DROP FUNCTION dbo.fn_CL_SLLT_CCCD;   -- cài lại BE cũ trước
   rồi chạy lại phần CREATE OR ALTER PROCEDURE dbo.sp_CL_SLLT trong lienthong_sanluong_16-12.sql */
