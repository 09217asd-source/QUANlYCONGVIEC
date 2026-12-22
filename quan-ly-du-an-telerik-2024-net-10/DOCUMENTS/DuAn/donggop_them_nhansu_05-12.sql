/* =====================================================================================
   05/12/2026 (lượt 24 rà hình Drive) — «Tổng hợp chi thưởng đóng góp thêm» (hình «smartbee CN- THUONG.pdf», nhóm 34):
   mỗi nhân sự: phòng/nhóm · chi tiết giờ công (giờ chuẩn, giờ HT, giờ trễ hạn) · trách nhiệm % · sắp trễ hạn / trễ hạn (khối lượng, %).
   SP MỚI chỉ đọc — KHÔNG ghi gì. Cùng quy ước và phạm vi với sp_QCV_TinhTrangPhongBan (khối ngay trên, màn Thống kê công việc):
     - Giờ chuẩn   = 8h × số ngày làm việc T2–T6 trong kỳ (dbo.fn_DG_SoNgayLamViec — cùng cách «Đánh giá điểm & quỹ thưởng»).
     - Giờ HT      = giờ ghi ở dòng chi tiết công việc (SoGioCong) có ngày hoàn thành trong kỳ; % HT = Giờ HT / Giờ chuẩn.
     - Giờ trễ hạn = phần Giờ HT ghi SAU hạn (DuKienDenNgay) của việc.
     - Trách nhiệm % = (Giờ HT − Giờ trễ hạn) / Giờ HT — tỷ lệ giờ làm đúng hạn.
     - Sắp trễ / trễ hạn = việc lá đang mở (TrangThaiId <> 6): hạn hôm nay hoặc ngày mai / đã qua hạn; khối lượng = số việc, % trên số việc đang mở của người đó.
   Phạm vi: quản trị (fn_QCV_LaQuanTri) thấy mọi người; người khác chỉ người cùng phòng.
   @iJson: {TuNgay, DenNgay, PhongBanId?} (mặc định đầu tháng → hôm nay).
   Trạng thái chạy: DEV + PROD 05/12/2026 (PROD theo lệnh chủ dự án «Chạy lên PROD»)
   ===================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_DongGopThem
    @iUserName varchar(256), @iJson nvarchar(max) = N'{}'
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    SET @iJson = ISNULL(NULLIF(@iJson, N''), N'{}');
    DECLARE @Hom date = CAST(GETDATE() AS date);
    DECLARE @Tu date = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TuNgay') AS date), DATEFROMPARTS(YEAR(@Hom), MONTH(@Hom), 1)),
            @Den date = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.DenNgay') AS date), @Hom),
            @Pb uniqueidentifier = TRY_CAST(NULLIF(JSON_VALUE(@iJson, '$.PhongBanId'), '') AS uniqueidentifier),
            @QT bit = dbo.fn_QCV_LaQuanTri(@iUserName);
    IF @Den < @Tu BEGIN DECLARE @t date = @Tu; SET @Tu = @Den; SET @Den = @t; END
    DECLARE @PbToi uniqueidentifier = (SELECT TOP 1 PhongBanId FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @GioChuan float = 8.0 * dbo.fn_DG_SoNgayLamViec(DATEADD(DAY, -1, @Tu), @Den);

    SELECT t.Id, t.UserName, t.PhongBanId, HoTen = LTRIM(RTRIM(ISNULL(t.HoLot, '') + ' ' + ISNULL(t.Ten, '')))
    INTO #TK
    FROM dbo.TAIKHOAN t
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND t.PhongBanId IS NOT NULL
      AND (@QT = 1 OR t.PhongBanId = @PbToi)
      AND (@Pb IS NULL OR t.PhongBanId = @Pb);

    -- giờ HT trong kỳ + phần ghi sau hạn của việc
    SELECT tk.Id, Gio = SUM(CAST(ct.SoGioCong AS float)),
           GioTre = SUM(CASE WHEN c.DuKienDenNgay IS NOT NULL AND CAST(ct.NgayHoanThanh AS date) > CAST(c.DuKienDenNgay AS date) THEN CAST(ct.SoGioCong AS float) ELSE 0 END)
    INTO #G
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
    JOIN #TK tk ON tk.UserName = ct.NguoiTao
    LEFT JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = ct.CongViecId
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ISNULL(ct.SoGioCong, 0) > 0 AND ct.NgayHoanThanh >= @Tu AND ct.NgayHoanThanh < DATEADD(DAY, 1, @Den)
    GROUP BY tk.Id;

    -- việc lá đang mở
    SELECT c.NguoiThucHienId, Sl = COUNT(*),
           Sap = SUM(CASE WHEN c.DuKienDenNgay IS NOT NULL AND CAST(c.DuKienDenNgay AS date) >= @Hom AND CAST(c.DuKienDenNgay AS date) <= DATEADD(DAY, 1, @Hom) THEN 1 ELSE 0 END),
           Tre = SUM(CASE WHEN c.DuKienDenNgay IS NOT NULL AND CAST(c.DuKienDenNgay AS date) < @Hom THEN 1 ELSE 0 END)
    INTO #V
    FROM dbo.DUAN_QUANLYCONGVIEC c
    JOIN #TK tk ON tk.Id = c.NguoiThucHienId
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.TrangThaiId, 0) <> 6
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC z WHERE z.ParentId = c.Id AND ISNULL(z.IsDeleted, 0) = 0)
    GROUP BY c.NguoiThucHienId;

    -- 0: theo nhân sự
    SELECT TaiKhoanId = CAST(tk.Id AS varchar(36)), tk.HoTen, tk.UserName, PhongBanId = CAST(tk.PhongBanId AS varchar(36)), PhongBan = pb.TenGoi,
           GioChuan = @GioChuan,
           GioHT = ROUND(ISNULL(g.Gio, 0), 1),
           PtHT = CASE WHEN @GioChuan > 0 THEN ROUND(100.0 * ISNULL(g.Gio, 0) / @GioChuan, 1) END,
           GioTreHan = ROUND(ISNULL(g.GioTre, 0), 1),
           TrachNhiem = CASE WHEN ISNULL(g.Gio, 0) > 0 THEN CAST(ROUND(100.0 * (g.Gio - g.GioTre) / g.Gio, 1) AS decimal(9,1)) END,
           SoViecMo = ISNULL(v.Sl, 0),
           SapTre = ISNULL(v.Sap, 0), PtSapTre = CASE WHEN ISNULL(v.Sl, 0) > 0 THEN CAST(ROUND(100.0 * v.Sap / v.Sl, 1) AS decimal(9,1)) END,
           Tre = ISNULL(v.Tre, 0),    PtTre    = CASE WHEN ISNULL(v.Sl, 0) > 0 THEN CAST(ROUND(100.0 * v.Tre / v.Sl, 1) AS decimal(9,1)) END
    FROM #TK tk
    JOIN dbo.DM_PHONGBAN pb ON pb.Id = tk.PhongBanId
    LEFT JOIN #G g ON g.Id = tk.Id
    LEFT JOIN #V v ON v.NguoiThucHienId = tk.Id
    ORDER BY pb.TenGoi, ISNULL(g.Gio, 0) DESC, tk.HoTen;

    -- 1: thông tin kỳ
    SELECT TuNgay = @Tu, DenNgay = @Den, GioChuan = @GioChuan, SoNgayLamViec = CAST(@GioChuan / 8 AS int), LaQuanTri = @QT;
END
GO
