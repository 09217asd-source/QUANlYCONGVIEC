/* =====================================================================================
   07/12/2026 — BỔ SUNG LƯƠNG ĐÃ TRẢ T6–T9/2026 CHO CTV ĐOÀN TRUNG KIÊN (O2-002, NhanSuId 3F02B4A1-7846-4DF8-BD40-2A4068D922B7)
   Phát hiện khi ghi sẵn phân bổ lương vào dự án: Kiên có 168 / 154 / 83 giờ dự án T7 / T8 / T9 nhưng T6–T9 KHÔNG có dòng
   HR_BANGLUONG_THANG lẫn HR_LUONGKHOAN_THANG (T1–T5, T10–T12 đều 8.000.000). Chủ dự án 07/12: «Có, 8 tr/tháng» (đã trả).
   Cách làm: chép đúng dòng T5 (bảng lương đã chi + lương khoán) sang T6–T9 — chỉ THÊM dòng thiếu, không sửa dòng có sẵn;
   NguoiTao = 'claude:bosung-o2-002-0712', GhiChu ghi lý do → phục hồi = xoá đúng các dòng này.
   Tháng đã chi (TrangThaiDuyet = 3) giữ nguyên mọi dòng khác; tổng bảng lương T6–T9 tăng 8.000.000/tháng (khoản đã trả thật bị thiếu).
   Sau đó ghi sẵn phân bổ lương T7–T9 (sp_DUAN_LuongDuAn_GhiNhan) — xem tệp DOCUMENTS/DuAn/ghisan_phanbo_luong_T1-T10_2026_07-12.sql.
   T6: Kiên không có giờ dự án; phân bổ T6 đã ghi + khoá trước khi bổ sung → thiếu dòng «ngoài dự án» của Kiên (không ảnh hưởng chi phí dự án).

   DEV: KHÔNG có nhân sự O2-002 → không chạy.  PROD: diễn tập trong giao dịch + ROLLBACK 07/12 (xem kết quả ở ghi chú khcp-nhomchi-0712); ĐÃ GHI PROD 07/12 (chủ dự án «Chạy PROD»): 4 dòng bảng lương + 4 dòng khoán, kiểm bằng kết nối mới.
   ===================================================================================================== */
SET XACT_ABORT ON;
DECLARE @ns UNIQUEIDENTIFIER = '3F02B4A1-7846-4DF8-BD40-2A4068D922B7', @nguoi VARCHAR(50) = 'claude:bosung-o2-002-0712',
        @ly NVARCHAR(300) = N'07/12/2026 bổ sung: CTV đã được trả 8.000.000/tháng nhưng thiếu dòng (chủ dự án xác nhận) — chép từ T5';

IF NOT EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG WHERE NhanSuId = @ns AND Nam = 2026 AND Thang = 5 AND IsDeleted = 0)
   OR NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG WHERE NhanSuId = @ns AND Nam = 2026 AND Thang = 5 AND IsDeleted = 0)
    THROW 51990, N'Không thấy dòng mẫu T5 của O2-002', 1;

BEGIN TRAN;
DECLARE @t INT = 6;
WHILE @t <= 9
BEGIN
    IF NOT EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG WHERE NhanSuId = @ns AND Nam = 2026 AND Thang = @t AND IsDeleted = 0)
        INSERT dbo.HR_BANGLUONG_THANG (Id, NhanSuId, Nam, Thang, SoNgayCongChuan, SoNgayCongThucTe, LuongHopDong, LuongTinhLuong, LuongTheoNgayCong,
               PhuCapAnTrua, PhuCapChuyenCan, PhuCapDienThoai, PhuCapVanPhongPham, PhuCapXangXe, PhuCapCongTacPhiThuongXuyen, PhuCapKhac,
               OvertimeAmount, KpiAmount, ThuongKhac, TongThuNhap, BhxhNlD, BhytNlD, BhtnNlD, CongDoanNlD, TongBaoHiemNlD, ThuNhapChiuThue,
               ThuNhapTinhThue, ThueTncn, TamUng, KhauTruKhac, ThucLinh, KpiFactor, KpiBaseAmount, TrangThaiDuyet, GhiChu, NgayChotLuong,
               NguoiChotLuong, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted, PhuCapDocHai, SoThangLamViec)
        SELECT NEWID(), NhanSuId, 2026, @t, SoNgayCongChuan, SoNgayCongThucTe, LuongHopDong, LuongTinhLuong, LuongTheoNgayCong,
               PhuCapAnTrua, PhuCapChuyenCan, PhuCapDienThoai, PhuCapVanPhongPham, PhuCapXangXe, PhuCapCongTacPhiThuongXuyen, PhuCapKhac,
               OvertimeAmount, KpiAmount, ThuongKhac, TongThuNhap, BhxhNlD, BhytNlD, BhtnNlD, CongDoanNlD, TongBaoHiemNlD, ThuNhapChiuThue,
               ThuNhapTinhThue, ThueTncn, TamUng, KhauTruKhac, ThucLinh, KpiFactor, KpiBaseAmount, 3, @ly, NgayChotLuong,
               NguoiChotLuong, GETDATE(), @nguoi, NULL, NULL, IsActived, 0, PhuCapDocHai, SoThangLamViec
        FROM dbo.HR_BANGLUONG_THANG WHERE NhanSuId = @ns AND Nam = 2026 AND Thang = 5 AND IsDeleted = 0;

    IF NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG WHERE NhanSuId = @ns AND Nam = 2026 AND Thang = @t AND IsDeleted = 0)
        INSERT dbo.HR_LUONGKHOAN_THANG (Id, NhanSuId, Nam, Thang, MucTienCongKhoan, SoNgayCong, ThanhTien, NgayNghiTangThem, TongThucLanh, GhiChu,
               IsDeleted, IsActived, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDaTinhLuong, IsKhoaDuLieu, IsDieuChinhTay, NgayTinhLuong, NguoiTinhLuong,
               SoNgayLamViec, SoNgayLamViecQuyDinh, IsChamCong, LoaiNhanVienId, IsXacNhanTinhLuong)
        SELECT NEWID(), NhanSuId, 2026, @t, MucTienCongKhoan, SoNgayCong, ThanhTien, NgayNghiTangThem, TongThucLanh, @ly,
               0, IsActived, GETDATE(), @nguoi, NULL, NULL, IsDaTinhLuong, IsKhoaDuLieu, IsDieuChinhTay, NgayTinhLuong, NguoiTinhLuong,
               SoNgayLamViec, SoNgayLamViecQuyDinh, IsChamCong, LoaiNhanVienId, IsXacNhanTinhLuong
        FROM dbo.HR_LUONGKHOAN_THANG WHERE NhanSuId = @ns AND Nam = 2026 AND Thang = 5 AND IsDeleted = 0;
    SET @t += 1;
END
COMMIT;

SELECT 'BL' Bang, Thang, TongThuNhap, TrangThaiDuyet, NguoiTao FROM dbo.HR_BANGLUONG_THANG WHERE NhanSuId = @ns AND Nam = 2026 AND IsDeleted = 0
UNION ALL SELECT 'KHOAN', Thang, ThanhTien, NULL, NguoiTao FROM dbo.HR_LUONGKHOAN_THANG WHERE NhanSuId = @ns AND Nam = 2026 AND IsDeleted = 0
ORDER BY 1, 2;
GO

/* PHỤC HỒI (chỉ khi cần):
BEGIN TRAN;
DELETE dbo.HR_BANGLUONG_THANG  WHERE NguoiTao = 'claude:bosung-o2-002-0712';
DELETE dbo.HR_LUONGKHOAN_THANG WHERE NguoiTao = 'claude:bosung-o2-002-0712';
COMMIT;
-- nếu đã ghi phân bổ T7–T9: dùng PHUCHOI của sp_HR_LUONG_ChiPhiDuAn / xoá dòng DUAN_PHANBO_CHIPHINHANSU T7–T9 (trước đó không có dòng)
*/
