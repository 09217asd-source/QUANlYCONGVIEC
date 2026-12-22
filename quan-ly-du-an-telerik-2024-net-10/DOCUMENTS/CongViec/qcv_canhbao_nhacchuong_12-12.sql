/* =====================================================================================================
   CẢNH BÁO – NHẮC VIỆC: ĐẾN HẠN THÌ NHẮC CHUÔNG (12/12/2026) — đi kèm màn 1.6 /ThongBao (sb-canhbao-nhac.js)
   «Mô tả smartbee» 1.6: Cảnh báo tự động theo hợp đồng + kế hoạch đã duyệt; Nhắc việc cá nhân (sổ ghi chú việc của tôi).
   dbo.sp_QCV_CANHBAO_GuiNhac — job NhacVanHanh (mỗi 30′) gọi, chỉ chạy từ 08:00:
     A. Nhắc việc cá nhân (HT_HOATDONG RefType GHICHUDAN · Loai VIEC · TrangThai 1 chờ) có hạn ≤ hôm nay (quá hạn ≤ 30 ngày)
        → MỘT chuông / việc / ngày cho chính người ghi (RefId = TAIKHOAN.Id), Khoa NHACCN|<việc>|yyyymmdd;
        việc đã xong / đã xoá / dời hạn sang sau hôm nay → ẩn chuông cũ (DaAn = 1). Chuông hôm trước chưa đọc cũng ẩn khi có chuông mới.
     B. Cảnh báo dự án (cùng nguồn + điều kiện sp_QCV_CANHBAO, chỉ đọc): hạng mục kế hoạch (Dự trù công việc chưa đủ khối lượng,
        hạn = kết thúc dự án) + đợt thanh toán / bàn giao hợp đồng chưa xong, QUÁ HẠN hoặc ĐẾN HẠN HÔM NAY
        → MỘT chuông tổng hợp / người / ngày (Khoa CANHBAO|yyyymmdd) cho người chủ trì dự án + ceo (fn_HT_LaCeo); dự án đã đóng bỏ qua.
     Link chuông = /ThongBao (màn Cảnh báo – Nhắc việc; PROD 72/72 tài khoản hoạt động có quyền Xem — 12/12).
     Tắt/bật: HT_CAUHINH_CHUNG Khoa QCV_CANHBAO_NHAC {"Bat":true,"CaNhan":true,"CanhBao":true} (mặc định bật).
     @iThu = 1: chỉ trả danh sách sẽ gửi, KHÔNG ghi (thử an toàn).
   CHỈ GHI bảng chuông DUAN_THONGBAO_NHACVIEC. Idempotent (CREATE OR ALTER / IF NOT EXISTS).
   Kèm CORE NhacVanHanh.cs thêm "sp_QCV_CANHBAO_GuiNhac" (chờ deploy BE — trước đó SP không ai gọi, không hại).
   ĐÃ CHẠY: DEV 12/12/2026 ✓ · PROD 12/12/2026 ✓ (chủ dự án «Chạy PROD»; md5 48D59495 DEV = PROD)
   Phục hồi: DROP PROCEDURE dbo.sp_QCV_CANHBAO_GuiNhac;
     DELETE dbo.DUAN_THONGBAO_NHACVIEC WHERE NguoiTao IN (N'he-thong:nhac-canhan', N'he-thong:canhbao');
     DELETE dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'QCV_CANHBAO_NHAC';
   ===================================================================================================== */
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'QCV_CANHBAO_NHAC')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
    VALUES ('QCV_CANHBAO_NHAC', N'{"Bat":true,"CaNhan":true,"CanhBao":true}',
            N'Cảnh báo – Nhắc việc: chuông nhắc việc cá nhân đến hạn (CaNhan) + chuông tổng hợp cảnh báo kế hoạch / hợp đồng quá hạn, đến hạn hôm nay cho chủ trì + ceo (CanhBao) — sp_QCV_CANHBAO_GuiNhac',
            N'claude:canhbao-nhacviec-1212', GETDATE());
GO
CREATE OR ALTER PROCEDURE dbo.sp_QCV_CANHBAO_GuiNhac
    @iBayGio DATETIME = NULL,
    @iThu BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cfg NVARCHAR(MAX) = (SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'QCV_CANHBAO_NHAC');
    IF ISJSON(ISNULL(@cfg, N'')) <> 1 SET @cfg = N'{}';
    IF ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.Bat') AS BIT), 1) = 0 RETURN;
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE());
    DECLARE @ngay DATE = CAST(@bg AS DATE), @rong UNIQUEIDENTIFIER = '00000000-0000-0000-0000-000000000000';
    IF DATEPART(HOUR, @bg) < 8 AND @iThu = 0 RETURN;
    DECLARE @caNhan BIT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.CaNhan') AS BIT), 1),
            @canhBao BIT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.CanhBao') AS BIT), 1);

    /* ---------- A. Nhắc việc cá nhân ---------- */
    CREATE TABLE #cn (Id UNIQUEIDENTIFIER, UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(300), RefTen NVARCHAR(500), Han DATE, Khoa NVARCHAR(100));
    IF @caNhan = 1 AND OBJECT_ID('dbo.HT_HOATDONG', 'U') IS NOT NULL
    BEGIN
        INSERT #cn
        SELECT h.Id, a.Id, ISNULL(NULLIF(LTRIM(RTRIM(h.TieuDe)), N''), LEFT(h.NoiDung, 300)), h.RefTen, CAST(h.HanXuLy AS DATE),
               N'NHACCN|' + LOWER(CAST(h.Id AS VARCHAR(36))) + N'|' + CONVERT(VARCHAR(8), @ngay, 112)
        FROM dbo.HT_HOATDONG h
        JOIN dbo.TAIKHOAN a ON a.Id = h.RefId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
        WHERE h.RefType = 'GHICHUDAN' AND h.Loai = 'VIEC' AND ISNULL(h.IsDeleted, 0) = 0 AND h.TrangThai = 1
          AND h.HanXuLy IS NOT NULL AND CAST(h.HanXuLy AS DATE) <= @ngay AND CAST(h.HanXuLy AS DATE) >= DATEADD(DAY, -30, @ngay);

        IF @iThu = 0
        BEGIN
            -- ẩn chuông cũ: việc đã xong / xoá / dời hạn, hoặc chuông ngày trước của việc vẫn còn (sắp có chuông mới hôm nay)
            UPDATE b SET DaAn = 1, DaDoc = 1, NgayDoc = ISNULL(b.NgayDoc, @bg)
            FROM dbo.DUAN_THONGBAO_NHACVIEC b
            WHERE b.LoaiNhac = 'NHAC' AND b.NguoiTao = N'he-thong:nhac-canhan' AND b.DaAn = 0
              AND (NOT EXISTS (SELECT 1 FROM #cn c WHERE c.Id = TRY_CAST(JSON_VALUE(b.NoiDung, '$.Hd') AS UNIQUEIDENTIFIER))
                   OR (b.NgayNhac < @ngay AND EXISTS (SELECT 1 FROM #cn c WHERE c.Id = TRY_CAST(JSON_VALUE(b.NoiDung, '$.Hd') AS UNIQUEIDENTIFIER))));

            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), @rong, c.UserId, 'NHAC', LEFT(N'Nhắc việc: ' + ISNULL(c.TieuDe, N''), 300),
                   (SELECT Nd = CASE WHEN c.Han < @ngay THEN N'Quá hạn ' + CAST(DATEDIFF(DAY, c.Han, @ngay) AS NVARCHAR(10)) + N' ngày (hạn ' + CONVERT(VARCHAR(10), c.Han, 103) + N')'
                                     ELSE N'Đến hạn hôm nay' END
                                + ISNULL(N' · Dự án: ' + NULLIF(c.RefTen, N''), N'') + N'. Đánh dấu xong ở «Nhắc việc cá nhân».',
                           Kieu = 'MOTLAN', Khoa = c.Khoa, Hd = LOWER(CAST(c.Id AS VARCHAR(36))), Gui = CONVERT(VARCHAR(19), @bg, 120)
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   N'/ThongBao', 'warn', 0, 0, @bg, N'he-thong:nhac-canhan', GETDATE()
            FROM #cn c
            WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b WHERE b.UserId = c.UserId AND b.LoaiNhac = 'NHAC'
                              AND b.NguoiTao = N'he-thong:nhac-canhan' AND b.NgayNhac >= @ngay AND JSON_VALUE(b.NoiDung, '$.Khoa') = c.Khoa);
        END
    END

    /* ---------- B. Cảnh báo dự án (kế hoạch + hợp đồng) — tổng hợp cho chủ trì + ceo ---------- */
    CREATE TABLE #cb (DuAnId UNIQUEIDENTIFIER, ChuTriId UNIQUEIDENTIFIER, Nguon VARCHAR(10), ConLai INT);
    IF @canhBao = 1
    BEGIN
        SELECT d.Id, d.NguoiChuTriId, CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS DATE) KetThuc INTO #da
        FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0
          AND NOT (ISNULL(d.TrangThaiDuAnId, 0) = 6 OR (ISNULL(d.TrangThaiDuAnId, 0) NOT BETWEEN 1 AND 7 AND ISNULL(d.IsActived, 1) = 0));

        INSERT #cb
        SELECT a.Id, a.NguoiChuTriId, 'KEHOACH', DATEDIFF(DAY, @ngay, a.KetThuc)
        FROM #da a CROSS APPLY dbo.fn_QCV_ChotKy_Tinh(a.Id, @ngay, @ngay) f
        WHERE a.KetThuc IS NOT NULL AND a.KetThuc <= @ngay
          AND ISNULL(f.KhoiLuongKH, 0) > 0 AND ISNULL(f.LuyKe, 0) + 0.0005 < f.KhoiLuongKH;

        INSERT #cb
        SELECT a.Id, a.NguoiChuTriId, 'HOPDONG', DATEDIFF(DAY, @ngay, CAST(t.NgayDuKien AS DATE))
        FROM #da a JOIN dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN t ON t.DuAnId = a.Id AND ISNULL(t.IsDeleted, 0) = 0
        WHERE ISNULL(t.DaThanhToan, 0) = 0 AND t.NgayThucTe IS NULL AND t.NgayDuKien IS NOT NULL AND CAST(t.NgayDuKien AS DATE) <= @ngay;
    END

    -- người nhận: chủ trì dự án + ceo (mọi dự án)
    SELECT r.UserId, c.DuAnId, c.Nguon, c.ConLai INTO #nhan FROM #cb c
    CROSS APPLY (SELECT c.ChuTriId UserId
                 UNION SELECT a.Id FROM dbo.TAIKHOAN a WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND a.UserName IN ('ceo', 'admin') AND dbo.fn_HT_LaCeo(a.UserName) = 1) r
    WHERE r.UserId IS NOT NULL
      AND EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.Id = r.UserId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1);

    SELECT UserId,
           QuaHan = SUM(CASE WHEN ConLai < 0 THEN 1 ELSE 0 END), HomNay = SUM(CASE WHEN ConLai = 0 THEN 1 ELSE 0 END),
           SoDuAn = COUNT(DISTINCT DuAnId), KeHoach = SUM(CASE WHEN Nguon = 'KEHOACH' THEN 1 ELSE 0 END), HopDong = SUM(CASE WHEN Nguon = 'HOPDONG' THEN 1 ELSE 0 END),
           Khoa = N'CANHBAO|' + CONVERT(VARCHAR(8), @ngay, 112)
    INTO #tong FROM #nhan GROUP BY UserId;

    IF @iThu = 1
    BEGIN
        SELECT c.UserId, a.UserName, c.TieuDe, c.Han, c.Khoa FROM #cn c LEFT JOIN dbo.TAIKHOAN a ON a.Id = c.UserId ORDER BY a.UserName, c.Han;
        SELECT t.UserId, a.UserName, t.QuaHan, t.HomNay, t.SoDuAn, t.KeHoach, t.HopDong FROM #tong t LEFT JOIN dbo.TAIKHOAN a ON a.Id = t.UserId ORDER BY t.QuaHan + t.HomNay DESC;
        RETURN;
    END

    -- chuông tổng hợp hôm trước chưa đọc: ẩn (chuông hôm nay thay thế)
    UPDATE b SET DaAn = 1, DaDoc = 1, NgayDoc = ISNULL(b.NgayDoc, @bg)
    FROM dbo.DUAN_THONGBAO_NHACVIEC b
    WHERE b.LoaiNhac = 'NHAC' AND b.NguoiTao = N'he-thong:canhbao' AND b.DaAn = 0 AND b.NgayNhac < @ngay;

    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), @rong, t.UserId, 'NHAC',
           LEFT(N'Cảnh báo: ' + STUFF(CONCAT(CASE WHEN t.QuaHan > 0 THEN N' · ' + CAST(t.QuaHan AS NVARCHAR(10)) + N' việc quá hạn' END,
                                             CASE WHEN t.HomNay > 0 THEN N' · ' + CAST(t.HomNay AS NVARCHAR(10)) + N' việc đến hạn hôm nay' END), 1, 3, N''), 300),
           (SELECT Nd = CAST(t.SoDuAn AS NVARCHAR(10)) + N' dự án có hạng mục chưa hoàn thành đúng hạn ('
                        + STUFF(CONCAT(CASE WHEN t.KeHoach > 0 THEN N', ' + CAST(t.KeHoach AS NVARCHAR(10)) + N' theo kế hoạch' END,
                                       CASE WHEN t.HopDong > 0 THEN N', ' + CAST(t.HopDong AS NVARCHAR(10)) + N' theo hợp đồng' END), 1, 2, N'')
                        + N'). Xem chi tiết ở «Cảnh báo – Nhắc việc».',
                   Kieu = 'MOTLAN', Khoa = t.Khoa, Gui = CONVERT(VARCHAR(19), @bg, 120)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           N'/ThongBao', 'warn', 0, 0, @bg, N'he-thong:canhbao', GETDATE()
    FROM #tong t
    WHERE t.QuaHan + t.HomNay > 0
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b WHERE b.UserId = t.UserId AND b.LoaiNhac = 'NHAC'
                      AND b.NguoiTao = N'he-thong:canhbao' AND b.NgayNhac >= @ngay AND JSON_VALUE(b.NoiDung, '$.Khoa') = t.Khoa);
END
GO
