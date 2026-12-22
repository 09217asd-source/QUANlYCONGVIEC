-- 02/12/2026 · Lương T11/2026 = ĐÚNG file gốc T11.2026.xlsx (người dùng duyệt «Bỏ tất cả»), giữ CHƯA DUYỆT.
-- (1) Đoàn Trung Kiên: CTV tự phát sinh, không có trong file T9/T10/T11 → xoá mềm lương khoán + bảng lương T11.
-- (2) 6 người chỉnh lý ĐH Đồng Nai (loại 9, NguoiTao 'chinh-ly') → xoá mềm lương khoán + bảng lương T11.
-- (3) Dòng bảng lương «bản sao» của CTV trong file → theo lương khoán đã import (quy ước như T10 đã chi:
--     LuongTinhLuong = LuongTheoNgayCong = TongThuNhap = ThuNhapChiuThue = F; TamUng = F − H; ThucLinh = H).
-- Sao lưu: _bk_bl_t11_bocu_20261202, _bk_lk_t11_bocu_20261202 (cả tháng). Phục hồi: UPDATE từ bản sao lưu theo Id.
SET XACT_ABORT ON;
IF dbo.fn_HR_LUONG_KhoaChiTra(2026, 11) = 1 OR dbo.fn_HR_LUONG_DaDuyet(2026, 11) = 1 THROW 51101, N'T11 đã chốt — không chạy.', 1;
IF OBJECT_ID('dbo._bk_bl_t11_bocu_20261202') IS NULL SELECT * INTO dbo._bk_bl_t11_bocu_20261202 FROM dbo.HR_BANGLUONG_THANG WHERE Nam = 2026 AND Thang = 11;
IF OBJECT_ID('dbo._bk_lk_t11_bocu_20261202') IS NULL SELECT * INTO dbo._bk_lk_t11_bocu_20261202 FROM dbo.HR_LUONGKHOAN_THANG WHERE Nam = 2026 AND Thang = 11;

DECLARE @Bo TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY);
INSERT @Bo SELECT n.Id FROM dbo.THONGTINNHANSU n
WHERE n.HoTen IN (N'Đoàn Trung Kiên', N'Dương Thanh Phong', N'Trần Anh Khoa', N'Trần Tuyết Mai', N'Nguyễn Hoàng Anh', N'Lê Văn Chương', N'Trần Văn Huy')
  AND EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG l WHERE l.NhanSuId = n.Id AND l.Nam = 2026 AND l.Thang = 11 AND ISNULL(l.IsDeleted, 0) = 0);

BEGIN TRAN;
UPDATE dbo.HR_LUONGKHOAN_THANG SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = N'ceo'
WHERE Nam = 2026 AND Thang = 11 AND ISNULL(IsDeleted, 0) = 0 AND NhanSuId IN (SELECT NhanSuId FROM @Bo);
PRINT CONCAT('LK xoa mem: ', @@ROWCOUNT);
UPDATE dbo.HR_BANGLUONG_THANG SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = N'ceo'
WHERE Nam = 2026 AND Thang = 11 AND ISNULL(IsDeleted, 0) = 0 AND NhanSuId IN (SELECT NhanSuId FROM @Bo);
PRINT CONCAT('BL xoa mem: ', @@ROWCOUNT);

-- (3) bản sao CTV = lương khoán
UPDATE b SET b.LuongTinhLuong = l.ThanhTien + ISNULL(l.NgayNghiTangThem, 0), b.LuongTheoNgayCong = l.ThanhTien + ISNULL(l.NgayNghiTangThem, 0),
             b.TongThuNhap = l.ThanhTien + ISNULL(l.NgayNghiTangThem, 0), b.ThuNhapChiuThue = l.ThanhTien + ISNULL(l.NgayNghiTangThem, 0),
             b.TamUng = l.ThanhTien + ISNULL(l.NgayNghiTangThem, 0) - l.TongThucLanh, b.ThucLinh = l.TongThucLanh,
             b.NgaySua = GETDATE(), b.NguoiSua = N'ceo'
FROM dbo.HR_BANGLUONG_THANG b
JOIN dbo.HR_LUONGKHOAN_THANG l ON l.NhanSuId = b.NhanSuId AND l.Nam = b.Nam AND l.Thang = b.Thang AND ISNULL(l.IsDeleted, 0) = 0
WHERE b.Nam = 2026 AND b.Thang = 11 AND ISNULL(b.IsDeleted, 0) = 0
  AND (ABS(ISNULL(b.ThucLinh, 0) - l.TongThucLanh) >= 1 OR ABS(ISNULL(b.TongThuNhap, 0) - (l.ThanhTien + ISNULL(l.NgayNghiTangThem, 0))) >= 1);
PRINT CONCAT('BL ban sao CTV cap nhat: ', @@ROWCOUNT);
COMMIT;
