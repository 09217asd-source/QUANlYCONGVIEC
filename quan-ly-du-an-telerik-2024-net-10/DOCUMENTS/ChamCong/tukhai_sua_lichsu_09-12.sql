/* =====================================================================================================================
   SỬA SỐ TỰ KHAI KHI DUYỆT → TỰ GHI LỊCH SỬ (09/12/2026)
   Chủ dự án: «người quản lý chủ động mọi thứ: không có khai báo thì tự cập nhật; có khai báo thì vào chỉnh sửa —
   nếu khác thì tự động ghi nhận lịch sử để biết có sửa».
   Trước đây: tab Duyệt cho sửa giờ / sản lượng trên dòng rồi duyệt nhưng GHI ĐÈ thẳng CL_CHAMNHANH_TUKHAI → mất số gốc người lao động khai.
   Nay:
   · Bảng CL_CHAMNHANH_TUKHAI_LS: mỗi trường khác số tự khai (Giờ / SL / Giờ OT / SL OT / Công việc) → 1 dòng (cũ = số khai, mới = số quản lý sửa, ai, lúc nào).
     Ghi ở cả cấp kiểm tra (người quản lý chấm công không tài khoản) và cấp duyệt.
   · sp_CL_CHAMNHANH (tk-duyet / tk-tuchoi): chèn khối ghi lịch sử TRƯỚC lệnh UPDATE số sửa; tk-ds trả thêm DaSua (lịch sử từng dòng) cho FE hiện «✎ đã sửa».
   · sp_CL_CHAMNHANH_DuyetNgay: duyệt xong chép lịch sử sang CL_CHAMCONG_O_LS (Nguon = TUKHAI) của đúng ô bảng công → «Lịch sử ô» ở lưới sản lượng
     thấy đủ chuỗi: tự khai → quản lý sửa khi duyệt → sửa sau (LUOI / NHANH).
   · Không đổi số liệu cũ, không đổi tham số SP. Vá bằng REPLACE trên định nghĩa đang chạy (DEV = PROD md5 a603d24e / 866714ca trước khi vá),
     có dấu «09/12 TUKHAI_LS» nên chạy lại không vá lần hai (idempotent).
   Đã chạy: DEV 09/12/2026 ✓ · PROD 09/12/2026 ✓ (chủ dự án «Chạy PROD»; md5 DEV = PROD 1e6c6f9f / 60b7333d)
   PHỤC HỒI: chạy lại định nghĩa cũ từ _bk_SP_TUKHAI_LS_20261209 (cột DinhNghia) bằng EXEC; bảng _LS để nguyên (chỉ lịch sử).
   ===================================================================================================================== */
SET NOCOUNT ON;
IF OBJECT_ID('dbo.CL_CHAMNHANH_TUKHAI_LS') IS NULL
BEGIN
    CREATE TABLE dbo.CL_CHAMNHANH_TUKHAI_LS (
        Id        BIGINT IDENTITY(1, 1) NOT NULL CONSTRAINT PK_CL_CHAMNHANH_TUKHAI_LS PRIMARY KEY,
        TuKhaiId  UNIQUEIDENTIFIER NOT NULL,
        NgayId    UNIQUEIDENTIFIER NOT NULL,
        Truong    VARCHAR(30)  NOT NULL,          -- TGian | OT_TGian | KLuong | OT_KLuong | CongViec
        Cu        NVARCHAR(300) NULL,             -- số / việc người lao động khai (lần sửa đầu) hoặc số trước lần sửa này
        Moi       NVARCHAR(300) NULL,
        Nguoi     NVARCHAR(100) NULL,
        ThoiGian  DATETIME NOT NULL CONSTRAINT DF_CL_CHAMNHANH_TUKHAI_LS_TG DEFAULT (GETDATE())
    );
    CREATE INDEX IX_CL_CHAMNHANH_TUKHAI_LS_Ngay ON dbo.CL_CHAMNHANH_TUKHAI_LS (NgayId);
    CREATE INDEX IX_CL_CHAMNHANH_TUKHAI_LS_TK ON dbo.CL_CHAMNHANH_TUKHAI_LS (TuKhaiId);
END
GO
IF OBJECT_ID('dbo._bk_SP_TUKHAI_LS_20261209') IS NULL
    SELECT o.name AS Ten, OBJECT_DEFINITION(o.object_id) AS DinhNghia, GETDATE() AS NgaySaoLuu
    INTO dbo._bk_SP_TUKHAI_LS_20261209 FROM sys.objects o WHERE o.name IN ('sp_CL_CHAMNHANH', 'sp_CL_CHAMNHANH_DuyetNgay');
GO
/* ---------- 1) sp_CL_CHAMNHANH: ghi lịch sử trước khi áp số sửa + tk-ds trả DaSua ---------- */
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_CL_CHAMNHANH'));
IF CHARINDEX(N'09/12 TUKHAI_LS', @d) = 0
BEGIN
    DECLARE @neo1 NVARCHAR(400) = N'UPDATE x SET TGian = s.TGian, OT_TGian = s.OT_TGian, KLuong = s.KLuong, OT_KLuong = s.OT_KLuong, CongViecId = ISNULL(s.CongViecId, x.CongViecId)';
    DECLARE @neo2 NVARCHAR(400) = N'x.OT_NoiDung, x.TuDong,';
    IF (LEN(@d) - LEN(REPLACE(@d, @neo1, N''))) / LEN(@neo1) <> 1 OR (LEN(@d) - LEN(REPLACE(@d, @neo2, N''))) / LEN(@neo2) <> 1
        THROW 51990, N'sp_CL_CHAMNHANH: không thấy đúng 1 điểm chèn — định nghĩa đã đổi, kiểm tra lại trước khi vá.', 1;
    DECLARE @khoi1 NVARCHAR(MAX) = N'/* 09/12 TUKHAI_LS: số quản lý sửa khác số tự khai → ghi lịch sử (giữ số gốc người lao động khai) */
        INSERT dbo.CL_CHAMNHANH_TUKHAI_LS (TuKhaiId, NgayId, Truong, Cu, Moi, Nguoi)
        SELECT x.Id, x.NgayId, v.Truong, v.Cu, v.Moi, LEFT(CAST(@u AS NVARCHAR(200)), 100)
        FROM dbo.CL_CHAMNHANH_TUKHAI x
        JOIN OPENJSON(@j, ''$.Sua'') WITH (Id UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, TGian FLOAT, OT_TGian FLOAT, KLuong FLOAT, OT_KLuong FLOAT) s ON s.Id = x.Id
        LEFT JOIN dbo.DM_CONGVIEC c1 ON c1.Id = x.CongViecId
        LEFT JOIN dbo.DM_CONGVIEC c2 ON c2.Id = ISNULL(s.CongViecId, x.CongViecId)
        CROSS APPLY (VALUES (''TGian'', FORMAT(x.TGian, ''0.####''), FORMAT(s.TGian, ''0.####'')),
                            (''OT_TGian'', FORMAT(x.OT_TGian, ''0.####''), FORMAT(s.OT_TGian, ''0.####'')),
                            (''KLuong'', FORMAT(x.KLuong, ''0.####''), FORMAT(s.KLuong, ''0.####'')),
                            (''OT_KLuong'', FORMAT(x.OT_KLuong, ''0.####''), FORMAT(s.OT_KLuong, ''0.####'')),
                            (''CongViec'', CASE WHEN x.CongViecId IS NULL THEN NULL ELSE ISNULL(c1.TenGoi, N''(việc đã xoá)'') END,
                                         CASE WHEN ISNULL(s.CongViecId, x.CongViecId) IS NULL THEN NULL ELSE ISNULL(c2.TenGoi, N''(việc đã xoá)'') END)) v (Truong, Cu, Moi)
        WHERE @iLenh = ''tk-duyet'' AND x.NgayId IN (SELECT Id FROM @ids) AND ISNULL(v.Cu, N''\0'') <> ISNULL(v.Moi, N''\0'');
        ';
    DECLARE @khoi2 NVARCHAR(MAX) = N'x.OT_NoiDung, x.TuDong,
                                             JSON_QUERY((SELECT l.Truong, l.Cu, l.Moi, dbo.fn_CL_CHAMNHANH_TenNguoi(l.Nguoi) AS Nguoi, CONVERT(VARCHAR(16), l.ThoiGian, 120) AS Luc
                                                         FROM dbo.CL_CHAMNHANH_TUKHAI_LS l WHERE l.TuKhaiId = x.Id ORDER BY l.Id FOR JSON PATH)) AS DaSua,   /* 09/12 TUKHAI_LS */';
    SET @d = REPLACE(REPLACE(@d, @neo1, @khoi1 + @neo1), @neo2, @khoi2);
    DECLARE @p INT = CHARINDEX(N'PROCEDURE dbo.sp_CL_CHAMNHANH', @d);
    DECLARE @c INT = @p - CHARINDEX(REVERSE(N'CREATE'), REVERSE(LEFT(@d, @p - 1))) - LEN(N'CREATE') + 1;
    SET @d = STUFF(@d, @c, @p - @c, N'ALTER ');
    EXEC (@d);
    PRINT N'Đã vá sp_CL_CHAMNHANH';
END
ELSE PRINT N'sp_CL_CHAMNHANH đã có TUKHAI_LS — bỏ qua';
GO
/* ---------- 2) sp_CL_CHAMNHANH_DuyetNgay: chép lịch sử sang lịch sử ô bảng công ---------- */
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_CL_CHAMNHANH_DuyetNgay'));
IF CHARINDEX(N'09/12 TUKHAI_LS', @d) = 0
BEGIN
    DECLARE @neo NVARCHAR(400) = N'    UPDATE dbo.CL_CHAMNHANH_NGAY SET TrangThai = 1, NguoiDuyet = @Nguoi';
    IF (LEN(@d) - LEN(REPLACE(@d, @neo, N''))) / LEN(@neo) <> 1 THROW 51991, N'sp_CL_CHAMNHANH_DuyetNgay: không thấy đúng 1 điểm chèn.', 1;
    DECLARE @khoi NVARCHAR(MAX) = N'    /* 09/12 TUKHAI_LS: số đã sửa so với tự khai → lịch sử ô bảng công (Nguon TUKHAI), xem ở «Lịch sử ô» lưới sản lượng */
    INSERT dbo.CL_CHAMCONG_O_LS (DongId, ChamCongId, Truong, Cu, Moi, Nguoi, Nguon, LyDo, SauChi)
    SELECT r.Id, r.ChamCongId, l.Truong, l.Cu, l.Moi, l.Nguoi, N''TUKHAI'', N''Sửa so với số người lao động tự khai (lúc duyệt)'', 0
    FROM dbo.CL_CHAMNHANH_TUKHAI_LS l
    JOIN dbo.CL_CHAMNHANH_TUKHAI x ON x.Id = l.TuKhaiId
    CROSS APPLY (SELECT TOP 1 v.Id, v.ChamCongId FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                 WHERE c.NhanSuId = @Ns AND c.DuAnId = @Da AND CAST(c.NgayChamCong AS DATE) = @Ng AND ISNULL(c.IsDeleted, 0) = 0
                   AND ((v.CongViecId = x.CongViecId) OR (v.CongViecId IS NULL AND x.CongViecId IS NULL)) ORDER BY v.NgayTao) r
    WHERE l.NgayId = @NgayId
      AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMCONG_O_LS o WHERE o.DongId = r.Id AND o.Nguon = N''TUKHAI'' AND o.Truong = l.Truong AND ISNULL(o.Cu, N'''') = ISNULL(l.Cu, N'''') AND ISNULL(o.Moi, N'''') = ISNULL(l.Moi, N''''));
';
    SET @d = REPLACE(@d, @neo, @khoi + @neo);
    DECLARE @p INT = CHARINDEX(N'PROCEDURE dbo.sp_CL_CHAMNHANH_DuyetNgay', @d);
    DECLARE @c INT = @p - CHARINDEX(REVERSE(N'CREATE'), REVERSE(LEFT(@d, @p - 1))) - LEN(N'CREATE') + 1;
    SET @d = STUFF(@d, @c, @p - @c, N'ALTER ');
    EXEC (@d);
    PRINT N'Đã vá sp_CL_CHAMNHANH_DuyetNgay';
END
ELSE PRINT N'sp_CL_CHAMNHANH_DuyetNgay đã có TUKHAI_LS — bỏ qua';
GO
