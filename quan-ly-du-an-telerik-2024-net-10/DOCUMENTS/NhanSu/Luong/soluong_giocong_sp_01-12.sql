/* 01/12/2026 — Sổ lương: sheet «Thống kê giờ công» và «Thống kê làm thêm giờ» lấy ĐÚNG hàm hệ thống sp_ThongKe_SoGioCongNhanVien
   (EXEC sp_ThongKe_SoGioCongNhanVien @iTuNgay = đầu tháng, @iDenNgay = cuối tháng, @iDonViId = đơn vị đang lọc, @iPhongBanId = NULL).
   Số đã sửa trên trang thống kê (HR_GIOCONG_DIEUCHINH: SoGioCong / SoGioOT / SoGioCongOTWeekend / SoNgayChamCong, IsHieuLuc = 1) được áp,
   kèm số gốc để hiện «đã sửa». Cột như file lương (sheet ThongKeGioCong):
     Ngày làm = giờ công ÷ 8 · Giờ công · OT ngày thường · OT cuối tuần · Ngày chấm công · Lệch = ngày làm − ngày chấm công · nghỉ phép (ngày).
   Cầu nối /Payroll/TncnApi/gc-tk (đọc). PROD + DEV. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_SOLUONG_GioCong
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @DonVi UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.DonViId') AS UNIQUEIDENTIFIER);
    IF @Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12 THROW 50301, N'Chọn kỳ (tháng/năm).', 1;
    DECLARE @Tu DATETIME = DATEFROMPARTS(@Nam, @Thang, 1); DECLARE @Den DATETIME = EOMONTH(@Tu);
    CREATE TABLE #g (STT BIGINT NULL, UserName NVARCHAR(256) NULL, HoTen NVARCHAR(500) NULL, TenPhongBan NVARCHAR(500) NULL,
                     SoGioCong FLOAT NULL, SoGioOT FLOAT NULL, SoGioCongOTWeekend FLOAT NULL, SoNgayChamCong FLOAT NULL,
                     TongGioHuongLuong FLOAT NULL, TongGioKhongHuongLuong FLOAT NULL, TongSoGioCongTieuChuan FLOAT NULL, TongSoNgayCongTieuChuan FLOAT NULL);
    INSERT #g EXEC dbo.sp_ThongKe_SoGioCongNhanVien @iTuNgay = @Tu, @iDenNgay = @Den, @iDonViId = @DonVi, @iPhongBanId = NULL;
    ;WITH dc AS (SELECT d.UserName, d.Cot, d.GiaTriMoi, ROW_NUMBER() OVER (PARTITION BY d.UserName, d.Cot ORDER BY d.Id DESC) rn
                 FROM dbo.HR_GIOCONG_DIEUCHINH d WHERE d.Nam = @Nam AND d.Thang = @Thang AND d.IsHieuLuc = 1 AND d.Loai = 'SUA' AND d.ChiTietId IS NULL),
         x AS (SELECT g.*,
                  Gio = COALESCE((SELECT TOP 1 GiaTriMoi FROM dc WHERE dc.UserName = g.UserName AND dc.Cot = 'SoGioCong' AND rn = 1), g.SoGioCong),
                  OT = COALESCE((SELECT TOP 1 GiaTriMoi FROM dc WHERE dc.UserName = g.UserName AND dc.Cot = 'SoGioOT' AND rn = 1), g.SoGioOT),
                  OTCT = COALESCE((SELECT TOP 1 GiaTriMoi FROM dc WHERE dc.UserName = g.UserName AND dc.Cot = 'SoGioCongOTWeekend' AND rn = 1), g.SoGioCongOTWeekend),
                  NgayCC = COALESCE((SELECT TOP 1 GiaTriMoi FROM dc WHERE dc.UserName = g.UserName AND dc.Cot = 'SoNgayChamCong' AND rn = 1), g.SoNgayChamCong),
                  SoSua = (SELECT COUNT(*) FROM dc WHERE dc.UserName = g.UserName AND rn = 1)
               FROM #g g)
    SELECT (SELECT Nam = @Nam, Thang = @Thang, DonViId = @DonVi,
        Dong = JSON_QUERY(ISNULL((
            SELECT STT, UserName, HoTen, TenPhongBan,
                   SoGioCong = Gio, SoGioOT = OT, SoGioCongOTWeekend = OTCT, SoNgayChamCong = NgayCC,
                   TongSoNgayLamViec = ROUND(ISNULL(Gio, 0) / 8.0, 2), TongSoGioCongTieuChuan = Gio,
                   LechNgaySoVoiMayChamCong = ROUND(ISNULL(Gio, 0) / 8.0, 2) - ISNULL(NgayCC, 0),
                   TongNgayHuongLuong = ROUND(ISNULL(TongGioHuongLuong, 0) / 8.0, 2), TongNgayKhongHuongLuong = ROUND(ISNULL(TongGioKhongHuongLuong, 0) / 8.0, 2),
                   GioTieuChuanThang = TongSoGioCongTieuChuan, NgayTieuChuanThang = TongSoNgayCongTieuChuan,
                   GocGio = SoGioCong, GocOT = SoGioOT, GocOTCT = SoGioCongOTWeekend, GocNgayCC = SoNgayChamCong, SoSua
            FROM x ORDER BY STT FOR JSON PATH, INCLUDE_NULL_VALUES), '[]'))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
