/* =====================================================================
   BẢNG LƯƠNG GỘP THEO MẪU + CHI PHÍ NHÂN SỰ THEO PHÒNG (01/12/2026) — CHỈ ĐỌC
   1) sp_HR_BANGLUONG_TongHop: đúng các cột sheet "MERGE LUONG T01" của mẫu lương công ty (34 cột): LCB, LCB/ngày, LCB/giờ,
      số công, LCB thực lãnh (= lương theo công − BH NLĐ, như sheet NS 3341), PC ăn trưa / điện thoại / CTP / VPP / xăng xe /
      chuyên cần, thưởng hiệu suất, thưởng khác, làm thêm ngày thường / cuối tuần (HR_TANGCA_THANG: thành tiền + tăng thêm),
      tạm ứng chi theo dự án (PhuCapKhac), tổng cộng lương, BHXH 8% / BHYT 1,5% / BHTN 1%, thuế TNCN, tổng giảm trừ,
      thực lãnh, số tài khoản, người nhận.
   2) sp_HR_CHIPHI_NhanSuTheoPhong: sheet "tong NS theo phong": theo phòng ban → người: chi lương & PC & TUDA (thực lĩnh bảng
      lương), chi CTV (lương khoán), tổng chi, điểm tích luỹ (HR_DIEMTHANG, gợi ý % thưởng). % chi phí / % thưởng / chênh lệch
      tính ở màn hình (% thưởng nhập được như mẫu).
   Kỳ: Nam + TuThang..DenThang (mặc định 1 tháng). DEV trước, PROD sau — giống hệt.
   ===================================================================== */
SET NOCOUNT ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_BANGLUONG_TongHop @ThamSo nvarchar(max), @Nguoi nvarchar(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nam int = JSON_VALUE(@ThamSo, '$.Nam'), @Thang int = JSON_VALUE(@ThamSo, '$.Thang');
    IF @Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12 THROW 50201, N'Chọn kỳ (tháng/năm).', 1;
    SELECT (SELECT Nam = @Nam, Thang = @Thang,
        Dong = JSON_QUERY(ISNULL((
            SELECT n.HoTen, n.MaNhanSu, PhongBan = pb.TenGoi, ChucVu = cv.TenChucVu,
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

CREATE OR ALTER PROCEDURE dbo.sp_HR_CHIPHI_NhanSuTheoPhong @ThamSo nvarchar(max), @Nguoi nvarchar(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nam int = JSON_VALUE(@ThamSo, '$.Nam'), @Tu int = ISNULL(TRY_CONVERT(int, JSON_VALUE(@ThamSo, '$.TuThang')), TRY_CONVERT(int, JSON_VALUE(@ThamSo, '$.Thang'))),
            @Den int = ISNULL(TRY_CONVERT(int, JSON_VALUE(@ThamSo, '$.DenThang')), TRY_CONVERT(int, JSON_VALUE(@ThamSo, '$.Thang')));
    IF @Nam IS NULL OR @Tu IS NULL OR @Den IS NULL OR @Tu > @Den THROW 50202, N'Chọn kỳ.', 1;
    ;WITH luong AS (SELECT NhanSuId, Tien = SUM(ISNULL(ThucLinh, 0)) FROM dbo.HR_BANGLUONG_THANG WHERE Nam = @Nam AND Thang BETWEEN @Tu AND @Den AND ISNULL(IsDeleted, 0) = 0 GROUP BY NhanSuId),
          ctv AS (SELECT NhanSuId, Tien = SUM(ISNULL(TongThucLanh, 0)) FROM dbo.HR_LUONGKHOAN_THANG WHERE Nam = @Nam AND Thang BETWEEN @Tu AND @Den AND ISNULL(IsDeleted, 0) = 0 GROUP BY NhanSuId),
          diem AS (SELECT tk.NhanSuId, Diem = SUM(ISNULL(d.DiemTichLuy, 0)) FROM dbo.HR_DIEMTHANG d JOIN dbo.TAIKHOAN tk ON tk.Id = d.TaiKhoanId
                   WHERE d.Nam = @Nam AND d.Thang BETWEEN @Tu AND @Den AND tk.NhanSuId IS NOT NULL GROUP BY tk.NhanSuId),
          ns AS (SELECT NhanSuId FROM luong UNION SELECT NhanSuId FROM ctv)
    SELECT (SELECT Nam = @Nam, TuThang = @Tu, DenThang = @Den,
        Dong = JSON_QUERY(ISNULL((
            SELECT PhongBan = ISNULL(pb.TenGoi, N'(Chưa gán phòng)'), n.HoTen, n.MaNhanSu, ChucVu = cv.TenChucVu,
                   ChiLuong = ISNULL(l.Tien, 0), ChiCtv = ISNULL(c.Tien, 0), TongChi = ISNULL(l.Tien, 0) + ISNULL(c.Tien, 0), DiemTichLuy = ISNULL(dm.Diem, 0)
            FROM ns JOIN dbo.THONGTINNHANSU n ON n.Id = ns.NhanSuId
            LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = n.PhongBanId
            LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = n.ChucVuId
            LEFT JOIN luong l ON l.NhanSuId = ns.NhanSuId LEFT JOIN ctv c ON c.NhanSuId = ns.NhanSuId LEFT JOIN diem dm ON dm.NhanSuId = ns.NhanSuId
            ORDER BY ISNULL(pb.TenGoi, N' zz'), ISNULL(l.Tien, 0) + ISNULL(c.Tien, 0) DESC FOR JSON PATH, INCLUDE_NULL_VALUES), '[]'))
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
PRINT N'Bảng lương gộp + chi phí nhân sự theo phòng: đã cài xong.';
