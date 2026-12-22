/* 16/12/2026 — HAUKIEM-TUDONG-1612: hậu kiểm không bắt người quản lý duyệt ngày «Thiếu check-out» khi công đã có
   (chủ dự án «tại sao nó không tự động ghi nhận điểm danh mà nó phải bắt người quản lý duyệt?» → «Sửa luôn»).
   Viết từ định nghĩa đang chạy (DEV = PROD md5 C92969C0 trước khi sửa); sao lưu cạnh tệp: sp_CL_CHAMNHANH_HauKiem_truoc_16-12.sql.
   Đã chạy: DEV ✓ 16/12 khuya (md5 433909636C06ECF8; thử 4 ca rollback: có bảng công QL → không gắn cờ · gắn cờ rồi QL nhập → tự ghi nhận, giữ 8 giờ · quét ra sau → tự ghi nhận, giờ tính lại · thiếu thật → vẫn chờ duyệt). Mô phỏng PROD chỉ đọc: 1 bản sẽ tự ghi nhận (br26.clshbhh 16/12). PROD ✓ 16/12 khuya theo «Chạy PROD» (md5 PROD = DEV 433909636C06ECF8; sao lưu _bk_CL_CHAMNHANH_NGAY_haukiem_20261216; thẻ Vũ đã tự ghi nhận, giữ 8 giờ, PROD còn 0 bản chờ).
   Phục hồi dữ liệu: UPDATE dbo.CL_CHAMNHANH_NGAY SET TrangThai = 0, NguoiDuyet = NULL, NgayDuyet = NULL, LyDo = NULL, CanhBao = ISNULL(CanhBao, N'Thiếu check-out') WHERE NguoiDuyet = N'he-thong:haukiem';
   (loại 2 đã ghi giờ vào bảng công qua phần tổng hợp — xoá bằng tay theo nhật ký nếu cần) */
GO

/* 09/12/2026 gộp lại (hồi quy 08/12): sp_CL_CHAMNHANH_HauKiem ← qr_nhac_han_06-12 */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_HauKiem
    @iNgay DATE = NULL, @iNguoi NVARCHAR(100) = N'he-thong', @iDuAnId UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @Ngay DATE = ISNULL(@iNgay, CAST(GETDATE() AS DATE));
    DECLARE @HetCa DATETIME = DATEADD(MINUTE, 60 + DATEDIFF(MINUTE, 0, ISNULL((SELECT TOP 1 ThoiGianKetThuc FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau), '17:30')), CAST(@Ngay AS DATETIME));
    DECLARE @XetThieu BIT = CASE WHEN @Ngay < CAST(GETDATE() AS DATE) OR GETDATE() >= @HetCa THEN 1 ELSE 0 END;
    DECLARE @thieu TABLE (DuAnId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, DangKyId UNIQUEIDENTIFIER, GioVao DATETIME);
    INSERT @thieu
    SELECT l.DuAnId, l.NhanSuId, CASE WHEN l.NhanSuId IS NULL THEN l.DangKyId END, MIN(l.GioGhi)
    FROM dbo.CL_CHAMNHANH_LOG l
    WHERE @XetThieu = 1 AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai = 'VAO' AND l.CachCham <> 'HO' AND l.DuAnId IS NOT NULL AND (@iDuAnId IS NULL OR l.DuAnId = @iDuAnId)
      AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG r WHERE r.Ngay = @Ngay AND r.KetQua = 'OK' AND r.Loai = 'RA' AND r.DuAnId = l.DuAnId
                      AND ((l.NhanSuId IS NOT NULL AND r.NhanSuId = l.NhanSuId) OR (l.NhanSuId IS NULL AND r.DangKyId = l.DangKyId)))
      AND NOT EXISTS (SELECT 1 FROM dbo.CHINHLY_DULIEUCHAMCONG c WHERE l.NhanSuId IS NOT NULL AND c.NhanSuId = l.NhanSuId AND CAST(c.Ngay AS DATE) = @Ngay AND c.GioRa IS NOT NULL AND ISNULL(c.IsDeleted, 0) = 0)
      -- 16/12 HAUKIEM-TUDONG-1612 (chủ dự án «tại sao không tự động ghi nhận điểm danh mà phải bắt người quản lý duyệt»): bảng công ngày đó đã có giờ do người quản lý nhập
      -- (không tính số tự khai «tukhai:» / số hậu kiểm tự ghi «he-thong») → công đã đủ, không gắn cờ «Thiếu check-out», không đưa vào hàng chờ duyệt
      AND NOT (l.NhanSuId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY cq JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC vq ON vq.ChamCongId = cq.Id AND ISNULL(vq.IsDeleted, 0) = 0
                          WHERE cq.NhanSuId = l.NhanSuId AND cq.DuAnId = l.DuAnId AND CAST(cq.NgayChamCong AS DATE) = @Ngay AND ISNULL(cq.IsDeleted, 0) = 0
                            AND ISNULL(vq.TGian, 0) + ISNULL(vq.OT_TGian, 0) > 0
                            AND ISNULL(vq.NguoiTao, N'') NOT LIKE N'tukhai:%' AND ISNULL(vq.NguoiTao, N'') NOT LIKE N'he-thong%'))
    GROUP BY l.DuAnId, l.NhanSuId, CASE WHEN l.NhanSuId IS NULL THEN l.DangKyId END;
    DECLARE @moi TABLE (DuAnId UNIQUEIDENTIFIER);   -- ca MỚI bị gắn cờ lượt này (chỉ báo những ca này — chạy mỗi giờ không nhắc lặp)
    BEGIN TRAN;
    UPDATE g SET CanhBao = LEFT(ISNULL(g.CanhBao + N' · ', N'') + N'Thiếu check-out', 500), TrangThai = CASE WHEN g.TrangThai IN (1, 9) THEN g.TrangThai WHEN g.DangKyId IS NOT NULL THEN 2 ELSE 0 END, NgaySua = GETDATE()
    OUTPUT inserted.DuAnId INTO @moi
    FROM dbo.CL_CHAMNHANH_NGAY g JOIN @thieu t ON t.DuAnId = g.DuAnId AND g.Ngay = @Ngay
         AND ((t.NhanSuId IS NOT NULL AND g.NhanSuId = t.NhanSuId AND g.DangKyId IS NULL) OR (t.NhanSuId IS NULL AND g.DangKyId = t.DangKyId))
    WHERE ISNULL(g.CanhBao, N'') NOT LIKE N'%Thiếu check-out%';
    INSERT dbo.CL_CHAMNHANH_NGAY (DuAnId, NhanSuId, Ngay, GioVao, TrangThai, Nguon, CanhBao)
    OUTPUT inserted.DuAnId INTO @moi
    SELECT t.DuAnId, t.NhanSuId, @Ngay, t.GioVao, 0, 'HAUKIEM', N'Thiếu check-out'
    FROM @thieu t WHERE t.NhanSuId IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = t.DuAnId AND g.Ngay = @Ngay AND g.NhanSuId = t.NhanSuId AND g.DangKyId IS NULL);
    COMMIT;
    /* 16/12 HAUKIEM-TUDONG-1612: bản chỉ vướng «Thiếu check-out» đang chờ duyệt (31 ngày gần nhất, người lao động không tự khai số) được tự ghi nhận khi:
       (1) bảng công đã có giờ người quản lý nhập → duyệt hệ thống, KHÔNG ghi thêm giờ (giữ số người quản lý);
       (2) người lao động đã quét ra sau lúc hậu kiểm (có lượt RA hợp lệ + giờ ra trong dữ liệu chấm công) → bỏ cờ, phần tổng hợp công ngay dưới tự tính giờ như ngày bình thường.
       Có cảnh báo khác (ngoài phạm vi, thiết bị lạ…) hoặc có tự khai → vẫn để người quản lý duyệt. Nhật ký: CL_CHAMNHANH_LOG NguoiCham 'he-thong:haukiem'. Phục hồi: NguoiDuyet = 'he-thong:haukiem'. */
    DECLARE @tu TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, Loai TINYINT, GioRa DATETIME);
    INSERT @tu
    SELECT g.Id, CASE WHEN EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY cq JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC vq ON vq.ChamCongId = cq.Id AND ISNULL(vq.IsDeleted, 0) = 0
                          WHERE cq.NhanSuId = g.NhanSuId AND cq.DuAnId = g.DuAnId AND CAST(cq.NgayChamCong AS DATE) = g.Ngay AND ISNULL(cq.IsDeleted, 0) = 0
                            AND ISNULL(vq.TGian, 0) + ISNULL(vq.OT_TGian, 0) > 0
                            AND ISNULL(vq.NguoiTao, N'') NOT LIKE N'tukhai:%' AND ISNULL(vq.NguoiTao, N'') NOT LIKE N'he-thong%') THEN 1 ELSE 2 END, r.GioRa
    FROM dbo.CL_CHAMNHANH_NGAY g
    OUTER APPLY (SELECT TOP 1 c.GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG c WHERE c.NhanSuId = g.NhanSuId AND CAST(c.Ngay AS DATE) = g.Ngay AND c.GioRa IS NOT NULL AND ISNULL(c.IsDeleted, 0) = 0
                   AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG lr WHERE lr.Ngay = g.Ngay AND lr.DuAnId = g.DuAnId AND lr.NhanSuId = g.NhanSuId AND lr.KetQua = 'OK' AND lr.Loai = 'RA' AND lr.HopLe = 1)) r
    WHERE g.TrangThai = 0 AND g.NhanSuId IS NOT NULL AND g.DangKyId IS NULL
      AND g.Ngay BETWEEN DATEADD(DAY, -31, @Ngay) AND @Ngay AND (@iDuAnId IS NULL OR g.DuAnId = @iDuAnId)
      AND LTRIM(RTRIM(ISNULL(g.CanhBao, N''))) = N'Thiếu check-out'
      AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI x WHERE x.NgayId = g.Id AND ISNULL(x.TuDong, 0) = 0
                      AND ISNULL(x.TGian, 0) + ISNULL(x.OT_TGian, 0) + ISNULL(x.KLuong, 0) + ISNULL(x.OT_KLuong, 0) > 0)
      AND dbo.fn_CL_BM12_DaChot(g.DuAnId, g.Ngay) = 0
      AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT ch WHERE ch.DuAnId = g.DuAnId AND ch.Thang = DATEFROMPARTS(YEAR(g.Ngay), MONTH(g.Ngay), 1) AND ch.TrangThai = 1)
      AND (EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY cq JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC vq ON vq.ChamCongId = cq.Id AND ISNULL(vq.IsDeleted, 0) = 0
                          WHERE cq.NhanSuId = g.NhanSuId AND cq.DuAnId = g.DuAnId AND CAST(cq.NgayChamCong AS DATE) = g.Ngay AND ISNULL(cq.IsDeleted, 0) = 0
                            AND ISNULL(vq.TGian, 0) + ISNULL(vq.OT_TGian, 0) > 0
                            AND ISNULL(vq.NguoiTao, N'') NOT LIKE N'tukhai:%' AND ISNULL(vq.NguoiTao, N'') NOT LIKE N'he-thong%') OR (g.Ngay = @Ngay AND r.GioRa IS NOT NULL));
    IF EXISTS (SELECT 1 FROM @tu)
    BEGIN
        BEGIN TRAN;
        UPDATE g SET TrangThai = 1, NguoiDuyet = N'he-thong:haukiem', NgayDuyet = GETDATE(), NgaySua = GETDATE(),
               LyDo = N'Tự ghi nhận (hậu kiểm) — bảng công đã có giờ người quản lý nhập, không ghi thêm'
        FROM dbo.CL_CHAMNHANH_NGAY g JOIN @tu t ON t.Id = g.Id AND t.Loai = 1;
        UPDATE g SET CanhBao = NULL, GioRa = ISNULL(g.GioRa, t.GioRa), TrangThai = 1, NguoiDuyet = N'he-thong:haukiem', NgayDuyet = GETDATE(), NgaySua = GETDATE(),
               LyDo = N'Tự ghi nhận (hậu kiểm) — người lao động đã quét ra lúc ' + CONVERT(VARCHAR(5), t.GioRa, 108) + N', giờ công tính như ngày bình thường'
        FROM dbo.CL_CHAMNHANH_NGAY g JOIN @tu t ON t.Id = g.Id AND t.Loai = 2;
        INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, Ngay, NguoiCham)
        SELECT 'HO', 'OK', CASE WHEN t.Loai = 1 THEN N'Tự ghi nhận ngày «Thiếu check-out»: bảng công đã có giờ người quản lý nhập' ELSE N'Tự ghi nhận ngày «Thiếu check-out»: đã quét ra sau hậu kiểm' END,
               g.NhanSuId, g.DuAnId, g.Ngay, N'he-thong:haukiem'
        FROM @tu t JOIN dbo.CL_CHAMNHANH_NGAY g ON g.Id = t.Id;
        COMMIT;
    END
    -- tổng hợp công: tự chấm hợp lệ (không gắn cờ), có vào + ra, bảng công chưa có giờ ngày đó
    DECLARE @th TABLE (DuAnId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, Gio FLOAT);
    INSERT @th
    SELECT r.DuAnId, r.NhanSuId, dbo.fn_CL_CHAMNHANH_SoGio(c.GioVao, c.GioRa)
    FROM (SELECT DISTINCT DuAnId, NhanSuId FROM dbo.CL_CHAMNHANH_LOG WHERE Ngay = @Ngay AND KetQua = 'OK' AND Loai = 'RA' AND HopLe = 1 AND NhanSuId IS NOT NULL AND (@iDuAnId IS NULL OR DuAnId = @iDuAnId)) r
    CROSS APPLY (SELECT TOP 1 GioVao, GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG WHERE NhanSuId = r.NhanSuId AND CAST(Ngay AS DATE) = @Ngay AND ISNULL(IsDeleted, 0) = 0 AND GioVao IS NOT NULL AND GioRa IS NOT NULL) c
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = r.DuAnId AND g.Ngay = @Ngay AND g.NhanSuId = r.NhanSuId AND (g.CanhBao IS NOT NULL OR g.TrangThai = 9
                      OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI x WHERE x.NgayId = g.Id AND ISNULL(x.TGian, 0) > 0 AND x.TuDong = 0)))
      AND NOT EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY cc JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = cc.Id AND ISNULL(v.IsDeleted, 0) = 0
                      WHERE cc.NhanSuId = r.NhanSuId AND cc.DuAnId = r.DuAnId AND CAST(cc.NgayChamCong AS DATE) = @Ngay AND ISNULL(cc.IsDeleted, 0) = 0 AND ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) > 0);
    DECLARE @dTH UNIQUEIDENTIFIER, @nTH UNIQUEIDENTIFIER, @gTH FLOAT, @cvTH UNIQUEIDENTIFIER, @g8 FLOAT, @gOT FLOAT;
    DECLARE cth CURSOR LOCAL FAST_FORWARD FOR SELECT DuAnId, NhanSuId, Gio FROM @th WHERE Gio > 0;
    OPEN cth; FETCH NEXT FROM cth INTO @dTH, @nTH, @gTH;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SELECT @cvTH = (SELECT TOP 1 CongViecId FROM dbo.fn_CL_CHAMNHANH_CongViec(@nTH, @dTH, @Ngay) ORDER BY DaGan DESC, NgayApDung DESC, Ma),
               @g8 = CASE WHEN @gTH > 8 THEN 8 ELSE @gTH END, @gOT = CASE WHEN @gTH > 8 THEN @gTH - 8 END;
        BEGIN TRAN; EXEC dbo.sp_CL_CHAMNHANH_GhiCong @nTH, @dTH, @Ngay, @cvTH, @g8, @gOT, NULL, NULL, NULL, @iNguoi; COMMIT;
        FETCH NEXT FROM cth INTO @dTH, @nTH, @gTH;
    END
    CLOSE cth; DEALLOCATE cth;
    -- đồng bộ chi phí các dự án có hoạt động trong ngày (lưới an toàn cho thời gian thực)
    DECLARE @dCP UNIQUEIDENTIFIER;
    DECLARE ccp2 CURSOR LOCAL FAST_FORWARD FOR
        SELECT DISTINCT DuAnId FROM (SELECT DuAnId FROM dbo.CL_CHAMNHANH_NGAY WHERE Ngay = @Ngay UNION SELECT DuAnId FROM dbo.CL_CHAMNHANH_LOG WHERE Ngay = @Ngay AND KetQua = 'OK') x
        WHERE DuAnId IS NOT NULL AND (@iDuAnId IS NULL OR DuAnId = @iDuAnId);
    OPEN ccp2; FETCH NEXT FROM ccp2 INTO @dCP;
    WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_CHAMNHANH_DongBoChiPhi @dCP, @Ngay, @iNguoi; FETCH NEXT FROM ccp2 INTO @dCP; END
    CLOSE ccp2; DEALLOCATE ccp2;
    -- ghi lượt hậu kiểm + báo người quản lý dự án có ca thiếu check-out
    INSERT dbo.CL_CHAMNHANH_HAUKIEM (Ngay, DuAnId, SoThieuRa, SoTongHop, NguoiChay)
    SELECT @Ngay, x.DuAnId, SUM(x.Thieu), SUM(x.TH), @iNguoi   -- chỉ dự án có việc
    FROM (SELECT DuAnId, 1 AS Thieu, 0 AS TH FROM @thieu UNION ALL SELECT DuAnId, 0, 1 FROM @th WHERE Gio > 0) x GROUP BY x.DuAnId;
    -- dòng ghi lượt chạy (DuAnId = phạm vi chạy, NULL = mọi dự án) — xem lần hậu kiểm gần nhất
    INSERT dbo.CL_CHAMNHANH_HAUKIEM (Ngay, DuAnId, SoThieuRa, SoTongHop, NguoiChay) VALUES (@Ngay, @iDuAnId, (SELECT COUNT(*) FROM @thieu), (SELECT COUNT(*) FROM @th WHERE Gio > 0), @iNguoi);
    DECLARE @dTB UNIQUEIDENTIFIER, @soTB INT, @skTB NVARCHAR(300);
    DECLARE ctb CURSOR LOCAL FAST_FORWARD FOR SELECT DuAnId, COUNT(*) FROM @moi GROUP BY DuAnId;
    OPEN ctb; FETCH NEXT FROM ctb INTO @dTB, @soTB;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @skTB = N'Hậu kiểm ' + CONVERT(VARCHAR(5), @Ngay, 103) + N': thêm ' + CAST(@soTB AS NVARCHAR(10)) + N' người vào ca nhưng THIẾU CHECK-OUT — xử lý ở tab Duyệt';
        EXEC dbo.sp_CL_CHAMNHANH_ThongBao @dTB, @skTB, @iNguoi;
        FETCH NEXT FROM ctb INTO @dTB, @soTB;
    END
    CLOSE ctb; DEALLOCATE ctb;
    -- 06/12: 3) NHẮC THỜI HẠN MÃ QR — chỉ lượt chạy mọi dự án của hôm nay; mỗi người 1 thông báo gộp / ngày
    DECLARE @SoNhacHan INT = 0;
    IF @iDuAnId IS NULL AND @Ngay = CAST(GETDATE() AS DATE)
    BEGIN
        BEGIN TRY
            DECLARE @hh TABLE (DuAnId UNIQUEIDENTIFIER, Loai VARCHAR(10), HetHan DATE, SoNgay INT);
            INSERT @hh SELECT x.DuAnId, x.Loai, x.HetHan, DATEDIFF(DAY, @Ngay, x.HetHan)
            FROM dbo.CL_CHAMNHANH_THE x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.DuAnId AND ISNULL(d.IsDeleted, 0) = 0
            WHERE x.TrangThai = 1 AND x.Loai IN ('DIEM', 'CANHAN') AND x.HetHan IS NOT NULL AND DATEDIFF(DAY, @Ngay, x.HetHan) IN (7, 3, 1, 0, -1);
            IF EXISTS (SELECT 1 FROM @hh)
            BEGIN
                DECLARE @pj TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, Txt NVARCHAR(400), SoMa INT, MinNgay INT);
                INSERT @pj
                SELECT h.DuAnId,
                       ISNULL(d.MaDuAn, N'?') + N': ' +
                       ISNULL((SELECT TOP 1 N'mã chung ' + CASE WHEN z.SoNgay < 0 THEN N'đã hết hạn ' + CONVERT(VARCHAR(5), z.HetHan, 103)
                                                               WHEN z.SoNgay = 0 THEN N'hết hạn cuối hôm nay'
                                                               ELSE N'hết hạn ' + CONVERT(VARCHAR(5), z.HetHan, 103) + N' (còn ' + CAST(z.SoNgay AS NVARCHAR(5)) + N' ngày)' END
                               FROM @hh z WHERE z.DuAnId = h.DuAnId AND z.Loai = 'DIEM'), N'')
                       + CASE WHEN SUM(CASE WHEN h.Loai = 'CANHAN' THEN 1 ELSE 0 END) > 0
                              THEN CASE WHEN MAX(CASE WHEN h.Loai = 'DIEM' THEN 1 ELSE 0 END) = 1 THEN N' · ' ELSE N'' END + CAST(SUM(CASE WHEN h.Loai = 'CANHAN' THEN 1 ELSE 0 END) AS NVARCHAR(10)) + N' thẻ riêng sắp / vừa hết hạn' ELSE N'' END,
                       COUNT(*), MIN(h.SoNgay)
                FROM @hh h JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = h.DuAnId GROUP BY h.DuAnId, d.MaDuAn;
                DECLARE @nn TABLE (UserId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, PRIMARY KEY (UserId, DuAnId));
                INSERT @nn SELECT DISTINCT a.Id, p.DuAnId FROM @pj p JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = p.DuAnId
                    JOIN dbo.TAIKHOAN a ON a.Id = d.NguoiChuTriId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1;
                INSERT @nn SELECT DISTINCT a.Id, p.DuAnId FROM @pj p JOIN dbo.CL_CHAMNHANH_QUANLY q ON q.TrangThai = 1 AND q.DuAnId = p.DuAnId
                    JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
                    WHERE NOT EXISTS (SELECT 1 FROM @nn n WHERE n.UserId = a.Id AND n.DuAnId = p.DuAnId);
                INSERT @nn SELECT c.Id, p.DuAnId FROM @pj p CROSS JOIN (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0) c
                    WHERE NOT EXISTS (SELECT 1 FROM @nn n WHERE n.DuAnId = p.DuAnId);
                DECLARE @KhoaHan NVARCHAR(40) = N'QRHAN|' + CONVERT(VARCHAR(10), @Ngay, 23);
                INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                SELECT NEWID(), '00000000-0000-0000-0000-000000000000', g.UserId, 'NHAC',
                       LEFT(N'Mã QR chấm công: ' + CAST(g.SoMa AS NVARCHAR(10)) + N' mã / thẻ ' + CASE WHEN g.MinNgay < 0 THEN N'đã hết hạn — gia hạn để không gián đoạn chấm công' ELSE N'sắp hết hạn — gia hạn trước khi người lao động bị chặn chấm' END, 300),
                       (SELECT g.Nd AS Nd, 'MOTLAN' AS Kieu, @KhoaHan AS Khoa, 'he-thong' AS Gui FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                       N'/ChamCongChinhLy?chamnhanh=1&tab=ma&han=co', CASE WHEN g.MinNgay <= 0 THEN 'warn' ELSE 'info' END, 0, 0, GETDATE(), @iNguoi, GETDATE()
                FROM (SELECT n.UserId, SUM(p.SoMa) AS SoMa, MIN(p.MinNgay) AS MinNgay, LEFT(STRING_AGG(CAST(p.Txt AS NVARCHAR(MAX)), N' ; ') WITHIN GROUP (ORDER BY p.MinNgay, p.Txt), 1800) AS Nd
                      FROM @nn n JOIN @pj p ON p.DuAnId = n.DuAnId GROUP BY n.UserId) g
                WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC t WHERE t.UserId = g.UserId AND t.LoaiNhac = 'NHAC' AND t.NgayTao >= CAST(@Ngay AS DATETIME)
                                  AND JSON_VALUE(t.NoiDung, '$.Khoa') = @KhoaHan);
                SET @SoNhacHan = @@ROWCOUNT;
            END
        END TRY
        BEGIN CATCH SET @SoNhacHan = -1; END CATCH   -- nhắc lỗi không làm hỏng hậu kiểm
    END
    SELECT (SELECT CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay, (SELECT COUNT(*) FROM @thieu) AS SoThieuRa, (SELECT COUNT(*) FROM @moi) AS SoMoiGanCo, (SELECT COUNT(*) FROM @th WHERE Gio > 0) AS SoTongHop, @XetThieu AS DaXetThieuRa,
                   CONVERT(VARCHAR(5), @HetCa, 108) AS XetThieuTuLuc,
                   (SELECT COUNT(DISTINCT DuAnId) FROM @thieu) AS SoDuAnThieu, (SELECT COUNT(*) FROM @tu) AS SoTuGhiNhan, @SoNhacHan AS SoNhacHan FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END

GO
