/* 01/12/2026 — sp_HR_BANGLUONG_TongHop: thêm NhanSuId + LoaiTaiKy (loại nhân viên tại tháng, fn_HR_NhanSu_LoaiTaiNgay) để Sổ lương tách sheet
   «Lương chính thức (NS 3341)» (loại 1,2,4) và «Lương CTV» (loại 3,8) đúng như file lương từng tháng. Bản PROD; DEV áp cùng thay đổi. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_BANGLUONG_TongHop @ThamSo nvarchar(max), @Nguoi nvarchar(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nam int = JSON_VALUE(@ThamSo, '$.Nam'), @Thang int = JSON_VALUE(@ThamSo, '$.Thang');
    IF @Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12 THROW 50201, N'Chọn kỳ (tháng/năm).', 1;
    SELECT (SELECT Nam = @Nam, Thang = @Thang,
        Dong = JSON_QUERY(ISNULL((
            SELECT n.HoTen, n.MaNhanSu, NhanSuId = n.Id, PhongBan = pb.TenGoi, ChucVu = cv.TenChucVu,
                   LoaiTaiKy = (SELECT TOP 1 lt.LoaiNhanVienId FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(n.Id, EOMONTH(DATEFROMPARTS(@Nam, @Thang, 1))) lt),   -- [01/12] loại tại tháng: 1,2,4 → sheet chính thức; 3,8 → CTV; 9 → thời vụ (như file lương)
                   LuongCoBan = ISNULL(b.LuongTinhLuong, 0),
                   LcbNgay = CASE WHEN ISNULL(b.SoNgayCongChuan, 0) > 0 THEN ROUND(ISNULL(b.LuongTinhLuong, 0) / b.SoNgayCongChuan, 0) ELSE 0 END,
                   LcbGio = CASE WHEN ISNULL(b.SoNgayCongChuan, 0) > 0 THEN ROUND(ISNULL(b.LuongTinhLuong, 0) / b.SoNgayCongChuan / 8, 0) ELSE 0 END,
                   SoCong = ISNULL(b.SoNgayCongThucTe, 0), SoCongChuan = ISNULL(b.SoNgayCongChuan, 0),
                   LcbThucLanh = ISNULL(b.LuongTheoNgayCong, 0) - ISNULL(b.TongBaoHiemNlD, 0),
                   PcAnTrua = ISNULL(b.PhuCapAnTrua, 0), PcDienThoai = ISNULL(b.PhuCapDienThoai, 0), PcCtp = ISNULL(b.PhuCapCongTacPhiThuongXuyen, 0),
                   PcVpp = ISNULL(b.PhuCapVanPhongPham, 0), PcXangXe = ISNULL(b.PhuCapXangXe, 0), ChuyenCan = ISNULL(b.PhuCapChuyenCan, 0), PcDocHai = ISNULL(b.PhuCapDocHai, 0),
                   ThuongHieuSuat = ISNULL(b.KpiAmount, 0), ThuongKhac = ISNULL(b.ThuongKhac, 0),
                   GioOtThuong = ISNULL(tc.SoGioOT, 0), TienOtThuong = ISNULL(tc.ThanhTienOTThuong, 0) + ISNULL(tc.TangThemOTThuong, 0),
                   GioOtCuoiTuan = ISNULL(tc.SoGioOTWeekend, 0), TienOtCuoiTuan = ISNULL(tc.ThanhTienOTWeekend, 0) + ISNULL(tc.TangThemOTWeekend, 0),
                   TienOtBangLuong = ISNULL(b.OvertimeAmount, 0),
                   TamUngDuAn = ISNULL(b.PhuCapKhac, 0),
                   TongCong = ISNULL(b.TongThuNhap, 0),
                   Bhxh = ISNULL(b.BhxhNlD, 0), Bhyt = ISNULL(b.BhytNlD, 0), Bhtn = ISNULL(b.BhtnNlD, 0), ThueTncn = ISNULL(b.ThueTncn, 0),
                   TamUng = ISNULL(b.TamUng, 0), KhauTruKhac = ISNULL(b.KhauTruKhac, 0),
                   TongGiamTru = ISNULL(b.TongBaoHiemNlD, 0) + ISNULL(b.ThueTncn, 0) + ISNULL(b.TamUng, 0) + ISNULL(b.KhauTruKhac, 0),
                   ThucLanh = ISNULL(b.ThucLinh, 0),
                   SoTaiKhoan = NULLIF(LTRIM(RTRIM(n.SoTaiKhoan)), ''), NguoiNhan = COALESCE(NULLIF(LTRIM(RTRIM(n.ChuTaiKhoan)), ''), n.HoTen),
                   NganHang = NULLIF(LTRIM(RTRIM(n.NganHang)), ''), DuyetLuong = ISNULL(b.TrangThaiDuyet, 0)
            FROM dbo.HR_BANGLUONG_THANG b
            JOIN dbo.THONGTINNHANSU n ON n.Id = b.NhanSuId
            LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = n.PhongBanId
            LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = n.ChucVuId
            OUTER APPLY (SELECT TOP (1) t.* FROM dbo.HR_TANGCA_THANG t WHERE t.NhanSuId = b.NhanSuId AND t.Nam = @Nam AND t.Thang = @Thang AND ISNULL(t.IsDeleted, 0) = 0 ORDER BY t.NgaySua DESC, t.NgayTao DESC) tc
            WHERE b.Nam = @Nam AND b.Thang = @Thang AND ISNULL(b.IsDeleted, 0) = 0
            ORDER BY pb.TenGoi, n.HoTen FOR JSON PATH, INCLUDE_NULL_VALUES), '[]'))
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END

GO
