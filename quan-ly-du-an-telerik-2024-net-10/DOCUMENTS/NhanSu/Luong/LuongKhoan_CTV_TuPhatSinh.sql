/* =====================================================================================
   LƯƠNG CTV TỰ PHÁT SINH HẰNG THÁNG (sheet «CTV <tháng>» của kế toán), 01/12/2026.
   Công thức file: Thực lãnh = Mức khoán + ngày nghỉ/tăng thêm ± thêm giờ/nghỉ − tạm ứng.
   sp_HR_LuongKhoan_TuPhatSinh: tháng chưa có dòng lương khoán → CTV (Loại 3, 8) đang làm trong tháng, có mức khoán
   ở một tháng trong 3 tháng gần nhất → tạo dòng mới với mức khoán gần nhất (chưa tính tăng thêm/tạm ứng; kế toán sửa
   trên màn «Thanh toán lương khoán» nếu tháng đó có phát sinh). Không đụng dòng đã có.
   Được gọi trước khi tính lương (ThongTinNhanSuService.CalculateAll) → job đêm và nút «Tính lương» đều tự phát sinh.
   Chạy được nhiều lần. Tạo y hệt trên DEV và PROD.
   ===================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HR_LuongKhoan_TuPhatSinh @iNam int, @iThang int, @iNguoi nvarchar(256) = N'system'
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @dau date = DATEFROMPARTS(@iNam, @iThang, 1);
    DECLARE @cuoi date = EOMONTH(@dau), @k int = @iNam * 12 + @iThang;
    INSERT INTO dbo.HR_LUONGKHOAN_THANG (Id, NhanSuId, Nam, Thang, MucTienCongKhoan, ThanhTien, NgayNghiTangThem, TongThucLanh, GhiChu,
                                         IsDeleted, IsActived, NgayTao, NguoiTao, LoaiNhanVienId, IsDaTinhLuong, IsKhoaDuLieu, IsDieuChinhTay, IsXacNhanTinhLuong)
    SELECT NEWID(), NS.Id, @iNam, @iThang, P.MucTienCongKhoan, P.MucTienCongKhoan, 0, P.MucTienCongKhoan,
           N'Tự phát sinh theo mức khoán tháng ' + CAST(P.Thang AS nvarchar(2)) + N'/' + CAST(P.Nam AS nvarchar(4)),
           0, 1, GETDATE(), @iNguoi, NS.LoaiNhanVienId, 0, 0, 0, 0
    FROM dbo.THONGTINNHANSU NS
    CROSS APPLY (SELECT TOP (1) L.MucTienCongKhoan, L.Nam, L.Thang
                 FROM dbo.HR_LUONGKHOAN_THANG L
                 WHERE L.NhanSuId = NS.Id AND ISNULL(L.IsDeleted, 0) = 0 AND ISNULL(L.MucTienCongKhoan, 0) > 0
                   AND L.Nam * 12 + L.Thang < @k AND L.Nam * 12 + L.Thang >= @k - 3
                 ORDER BY L.Nam DESC, L.Thang DESC) P
    WHERE ISNULL(NS.IsDeleted, 0) = 0
      AND NS.LoaiNhanVienId IN (3, 8)
      AND (ISNULL(NS.IsActived, 1) = 1 OR NS.NgayKetThucHopDong IS NOT NULL)
      AND (NS.NgayVaoCty IS NULL OR NS.NgayVaoCty <= @cuoi)
      AND (NS.NgayKetThucHopDong IS NULL OR NS.NgayKetThucHopDong >= @dau)
      AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG X WHERE X.NhanSuId = NS.Id AND X.Nam = @iNam AND X.Thang = @iThang AND ISNULL(X.IsDeleted, 0) = 0);
    SELECT @@ROWCOUNT AS SoDong;
END
GO
