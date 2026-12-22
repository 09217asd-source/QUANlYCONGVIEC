/* =====================================================================================================
   06/12/2026 — NHẮC THỜI HẠN MÃ QR CHẤM CÔNG (tiếp qr_thoihan_06-12.sql): sp_CL_CHAMNHANH_HauKiem (job BE ChamNhanhHauKiemService, mỗi 60 phút)
   thêm bước 3: mã chung / thẻ riêng còn 7 / 3 / 1 / 0 ngày hoặc vừa hết hạn hôm qua → mỗi người nhận 1 thông báo chuông gộp / ngày.
   Không đổi bước 1–2 (thiếu check-out, tổng hợp công). Không đổi bảng. CREATE OR ALTER.
   ĐÃ CHẠY: DEV 06/12, PROD 06/12 (chủ dự án «Chạy PROD») — md5 DEV = PROD A11C06B7A84318987C40D42BA14BC2A1. «Có gì mới» (b6) PROD = DEV đã có sẵn, không ghi lại.
   PHỤC HỒI: _saoluu_sp_CL_CHAMNHANH_HauKiem_truoc_nhac_han_06-12.sql
   ===================================================================================================== */
/* 06/12/2026 — 3) NHẮC THỜI HẠN MÃ QR (qr_thoihan_06-12.sql): lượt chạy mọi dự án của HÔM NAY → mã chung / thẻ riêng còn 7 / 3 / 1 / 0 ngày hoặc vừa hết hạn hôm qua
   → MỖI người nhận MỘT thông báo gộp / ngày (Khoa QRHAN|yyyy-mm-dd): chủ trì dự án + người được CEO phân công quản lý chấm công dự án (có tài khoản); không ai thì ceo.
   Link sâu /ChamCongChinhLy?chamnhanh=1&tab=ma&han=co. Lỗi phần nhắc không làm hỏng hậu kiểm. Bản gốc: _saoluu_sp_CL_CHAMNHANH_HauKiem_truoc_nhac_han_06-12.sql (md5 503B2569…). */

/* HẬU KIỂM & TỔNG HỢP CÔNG — chạy BẤT CỨ LÚC NÀO: BackgroundService BE (ChamNhanhHauKiemService) chạy định kỳ; người có quyền Duyệt bấm «Hậu kiểm ngay» (lệnh hau-kiem).
   Hôm nay: chỉ gắn «thiếu check-out» khi đã qua giờ kết thúc ca + 60 phút (người đang làm không bị báo nhầm); ngày đã qua: gắn ngay.
   1) Ca thiếu check-out: có VÀO (tự chấm) mà không có RA → gắn cờ «Thiếu check-out» vào danh sách Duyệt + báo người quản lý.
   2) Tổng hợp công: ngày tự chấm hợp lệ có vào + ra mà bảng công chưa có giờ → ghi giờ (an toàn chạy lại nhiều lần). */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_HauKiem @iNgay DATE = NULL, @iNguoi NVARCHAR(100) = N'he-thong', @iDuAnId UNIQUEIDENTIFIER = NULL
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
                   (SELECT COUNT(DISTINCT DuAnId) FROM @thieu) AS SoDuAnThieu, @SoNhacHan AS SoNhacHan FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END

GO
