/* 02/12/2026 — PHẦN 2 (CHỈ PROD): T11/2026 CHƯA CHỐT → tính lại theo công thức (xem luong_t11_reset_congthuc_02-12.sql). Chạy 1 lần; có khối PHỤC HỒI cuối tệp. */
SET XACT_ABORT ON;
IF dbo.fn_HR_LUONG_KhoaChiTra(2026, 11) = 1 THROW 51901, N'T11/2026 đã chốt chi trả — không tính lại.', 1;
IF OBJECT_ID('dbo._bk_lk_t11_reset_20261202') IS NOT NULL THROW 51902, N'Đã chạy (có bản sao lưu) — dùng khối phục hồi trước nếu muốn chạy lại.', 1;
SELECT * INTO dbo._bk_lk_t11_reset_20261202 FROM dbo.HR_LUONGKHOAN_THANG WHERE Nam = 2026 AND Thang = 11;
SELECT * INTO dbo._bk_bl_t11_reset_20261202 FROM dbo.HR_BANGLUONG_THANG WHERE Nam = 2026 AND Thang = 11;
SELECT t.* INTO dbo._bk_qt_t11_reset_20261202 FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.TuNgay = '2026-11-01';
BEGIN TRAN;
-- (1) Quá trình thâm niên 01/11 của CTV (tự phát sinh 01/12 từ dòng khoán T11 sai) → mức khoán T10 ĐÃ CHI
UPDATE t SET t.LuongCB = k.MucTienCongKhoan, t.NgaySua = GETDATE(), t.NguoiSua = N'ceo',
             t.GhiChu = LEFT(ISNULL(t.GhiChu, N'') + N' · [02/12] sửa về mức khoán T10 đã chi (trước: ' + FORMAT(t.LuongCB, 'N0', 'vi-VN') + N' = thực lãnh, không phải mức)', 500)
FROM dbo.HR_LUONG_THAMSO_NHANSU t
JOIN dbo.HR_LUONGKHOAN_THANG k ON k.NhanSuId = t.NhanSuId AND k.Nam = 2026 AND k.Thang = 10 AND ISNULL(k.IsDeleted, 0) = 0 AND ISNULL(k.MucTienCongKhoan, 0) > 0
WHERE t.TuNgay = '2026-11-01' AND ISNULL(t.IsDeleted, 0) = 0 AND t.GhiChu LIKE N'Tự phát sinh 01/12%'
  AND (SELECT TOP 1 x.LoaiNhanVienId FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(t.NhanSuId, '2026-11-30') x) IN (3, 8)
  AND t.LuongCB <> k.MucTienCongKhoan;
-- (2) Dòng khoán CTV T11 (loại 3/8, chưa khoá) = mức Quá trình thâm niên tại 30/11 (thành tiền = mức; tăng thêm giữ; thực lãnh theo công thức ở bước 4)
UPDATE k SET k.MucTienCongKhoan = q.LuongCB, k.ThanhTien = q.LuongCB, k.NgaySua = GETDATE(), k.NguoiSua = N'ceo',
             k.GhiChu = N'Tính lại theo công thức 02/12: mức khoán = Quá trình thâm niên; tăng thêm / tạm ứng người làm lương nhập'
FROM dbo.HR_LUONGKHOAN_THANG k
CROSS APPLY (SELECT TOP 1 CAST(t.LuongCB AS DECIMAL(18,2)) LuongCB FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = k.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.LuongCB, 0) > 0 AND t.TuNgay <= '2026-11-30' ORDER BY t.TuNgay DESC) q
WHERE k.Nam = 2026 AND k.Thang = 11 AND ISNULL(k.IsDeleted, 0) = 0 AND ISNULL(k.IsKhoaDuLieu, 0) = 0
  AND (SELECT TOP 1 x.LoaiNhanVienId FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(k.NhanSuId, '2026-11-30') x) IN (3, 8)
  AND (ISNULL(k.MucTienCongKhoan, 0) <> q.LuongCB OR ISNULL(k.ThanhTien, 0) <> q.LuongCB);
-- (3) Thời vụ: xoá mềm dòng khoán T11 CHÉP TỰ ĐỘNG (giữ «Bảng lương chỉnh lý» và dòng nhập tay) + bản sao bảng lương của họ
UPDATE k SET k.IsDeleted = 1, k.NgaySua = GETDATE(), k.NguoiSua = N'ceo',
             k.GhiChu = LEFT(ISNULL(k.GhiChu, N'') + N' · [02/12] xoá: thời vụ chỉ tự nhập / import, không tự phát sinh', 500)
FROM dbo.HR_LUONGKHOAN_THANG k
WHERE k.Nam = 2026 AND k.Thang = 11 AND ISNULL(k.IsDeleted, 0) = 0 AND k.GhiChu LIKE N'Tự phát sinh theo mức khoán tháng%'
  AND (SELECT TOP 1 x.LoaiNhanVienId FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(k.NhanSuId, '2026-11-30') x) = 9;
UPDATE b SET b.IsDeleted = 1, b.NgaySua = GETDATE(), b.NguoiSua = N'ceo'
FROM dbo.HR_BANGLUONG_THANG b
WHERE b.Nam = 2026 AND b.Thang = 11 AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.TrangThaiDuyet, 0) < 2
  AND (SELECT TOP 1 x.LoaiNhanVienId FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(b.NhanSuId, '2026-11-30') x) NOT IN (1, 2, 4)
  AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.NhanSuId = b.NhanSuId AND k.Nam = 2026 AND k.Thang = 11 AND ISNULL(k.IsDeleted, 0) = 0);
COMMIT;
-- (4) công thức hiện có: thực lãnh CTV = thành tiền + tăng thêm − tạm ứng; bản sao bảng lương theo lương khoán
EXEC dbo.sp_HR_LuongKhoan_TinhCongThuc 2026, 11, NULL, N'ceo';
EXEC dbo.sp_HR_BangLuong_DongBoKhoan 2026, 11, N'ceo';
SELECT KhoanSoDong = (SELECT COUNT(*) FROM dbo.HR_LUONGKHOAN_THANG WHERE Nam = 2026 AND Thang = 11 AND ISNULL(IsDeleted, 0) = 0),
       KhoanTong = (SELECT SUM(TongThucLanh) FROM dbo.HR_LUONGKHOAN_THANG WHERE Nam = 2026 AND Thang = 11 AND ISNULL(IsDeleted, 0) = 0),
       BlSoDong = (SELECT COUNT(*) FROM dbo.HR_BANGLUONG_THANG WHERE Nam = 2026 AND Thang = 11 AND ISNULL(IsDeleted, 0) = 0),
       BlTong = (SELECT SUM(ThucLinh) FROM dbo.HR_BANGLUONG_THANG WHERE Nam = 2026 AND Thang = 11 AND ISNULL(IsDeleted, 0) = 0);
/* ===== PHỤC HỒI (chạy riêng khi cần) =====
UPDATE k SET MucTienCongKhoan = b.MucTienCongKhoan, ThanhTien = b.ThanhTien, NgayNghiTangThem = b.NgayNghiTangThem, TongThucLanh = b.TongThucLanh, GhiChu = b.GhiChu, IsDeleted = b.IsDeleted, NgaySua = b.NgaySua, NguoiSua = b.NguoiSua
  FROM dbo.HR_LUONGKHOAN_THANG k JOIN dbo._bk_lk_t11_reset_20261202 b ON b.Id = k.Id;
UPDATE x SET LuongTinhLuong = b.LuongTinhLuong, LuongTheoNgayCong = b.LuongTheoNgayCong, TongThuNhap = b.TongThuNhap, ThuNhapChiuThue = b.ThuNhapChiuThue, TamUng = b.TamUng, ThucLinh = b.ThucLinh, IsDeleted = b.IsDeleted, NgaySua = b.NgaySua, NguoiSua = b.NguoiSua
  FROM dbo.HR_BANGLUONG_THANG x JOIN dbo._bk_bl_t11_reset_20261202 b ON b.Id = x.Id;
UPDATE t SET LuongCB = b.LuongCB, GhiChu = b.GhiChu, NgaySua = b.NgaySua, NguoiSua = b.NguoiSua FROM dbo.HR_LUONG_THAMSO_NHANSU t JOIN dbo._bk_qt_t11_reset_20261202 b ON b.Id = t.Id;
*/
