/* 02/12/2026 — PHẦN 2 (CHỈ PROD): ghi LỊCH SỬ TÌNH HUỐNG THỰC TẾ cho các trường hợp còn lại khi rà soát T1–T10. KHÔNG sửa số đã chi. Chạy lại được (không ghi trùng).
   Xoá (nếu cần): UPDATE dbo.HR_LUONG_TINHHUONG SET IsDeleted = 1 WHERE Nguon = N'Rà soát T1–T10 (02/12)'; */
SET XACT_ABORT ON;
DECLARE @Nguon NVARCHAR(120) = N'Rà soát T1–T10 (02/12)', @Nguoi NVARCHAR(100) = N'ceo';
BEGIN TRAN;
-- (1) dòng bảng lương 0đ của người không làm trong tháng / loại «không trả lương»
INSERT dbo.HR_LUONG_TINHHUONG (NhanSuId, Nam, Thang, Ngay, Loai, NoiDung, SoTien, RefBang, RefId, Nguon, NguoiTao)
SELECT b.NhanSuId, b.Nam, b.Thang, EOMONTH(DATEFROMPARTS(b.Nam, b.Thang, 1)), 'BL_0D',
       CASE WHEN l.L = 6 THEN N'Loại «Không trả lương» nhưng có dòng bảng lương 0đ trong tháng — không chi tiền; dữ liệu đã chi giữ nguyên'
            WHEN dt.Co = 0 THEN N'Có dòng bảng lương 0đ nhưng chưa có đợt làm việc trong hồ sơ — không chi tiền; dữ liệu đã chi giữ nguyên'
            ELSE N'Có dòng bảng lương 0đ nhưng không làm trong tháng (ngoài đợt làm việc) — không chi tiền; dữ liệu đã chi giữ nguyên' END,
       0, 'HR_BANGLUONG_THANG', b.Id, @Nguon, @Nguoi
FROM dbo.HR_BANGLUONG_THANG b
OUTER APPLY (SELECT TOP 1 LoaiNhanVienId L FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(b.NhanSuId, EOMONTH(DATEFROMPARTS(2026, b.Thang, 1)))) l
OUTER APPLY (SELECT TOP 1 CoLam FROM dbo.fn_HR_NhanSu_LamTrongKy(b.NhanSuId, DATEFROMPARTS(2026, b.Thang, 1), EOMONTH(DATEFROMPARTS(2026, b.Thang, 1)))) lk
OUTER APPLY (SELECT Co = CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = b.NhanSuId AND d.IsDeleted = 0) THEN 1 ELSE 0 END) dt
WHERE b.Nam = 2026 AND b.Thang <= 10 AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.ThucLinh, 0) = 0
  AND (ISNULL(lk.CoLam, 0) = 0 OR l.L = 6)
  AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_TINHHUONG g WHERE g.RefId = b.Id AND g.IsDeleted = 0);
-- (2) CTV chi qua bảng lương, không có dòng lương khoán (Nguyễn Hoàng Tuấn Vũ T6)
INSERT dbo.HR_LUONG_TINHHUONG (NhanSuId, Nam, Thang, Ngay, Loai, NoiDung, SoTien, RefBang, RefId, Nguon, NguoiTao)
SELECT b.NhanSuId, b.Nam, b.Thang, EOMONTH(DATEFROMPARTS(b.Nam, b.Thang, 1)), 'CTV_QUA_BL',
       N'CTV nhưng tháng này chi qua bảng lương (lương ' + FORMAT(b.LuongTinhLuong, N'#,##0') + N' + cơm trưa ' + FORMAT(b.PhuCapAnTrua, N'#,##0') + N'), không có dòng lương khoán — không hiện ở sheet Lương CTV tháng này; số đã chi giữ nguyên',
       b.ThucLinh, 'HR_BANGLUONG_THANG', b.Id, @Nguon, @Nguoi
FROM dbo.HR_BANGLUONG_THANG b
OUTER APPLY (SELECT TOP 1 LoaiNhanVienId L FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(b.NhanSuId, EOMONTH(DATEFROMPARTS(2026, b.Thang, 1)))) l
WHERE b.Nam = 2026 AND b.Thang <= 10 AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.ThucLinh, 0) > 0 AND l.L IN (3, 8)
  AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.NhanSuId = b.NhanSuId AND k.Nam = b.Nam AND k.Thang = b.Thang AND ISNULL(k.IsDeleted, 0) = 0)
  AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_TINHHUONG g WHERE g.RefId = b.Id AND g.IsDeleted = 0);
-- (3) lương khoán của người loại «Không trả lương» (Lê Thị Thu Hiền T5, T6)
INSERT dbo.HR_LUONG_TINHHUONG (NhanSuId, Nam, Thang, Ngay, Loai, NoiDung, SoTien, RefBang, RefId, Nguon, NguoiTao)
SELECT k.NhanSuId, k.Nam, k.Thang, EOMONTH(DATEFROMPARTS(k.Nam, k.Thang, 1)), 'KHOAN_NGOAIBL',
       N'Loại «Không trả lương» (ngoài bảng lương) nhưng nhận tiền công theo đợt qua lương khoán: ' + ISNULL(k.GhiChu, N'') + N' — không phải lương tháng; số đã chi giữ nguyên',
       k.TongThucLanh, 'HR_LUONGKHOAN_THANG', k.Id, @Nguon, @Nguoi
FROM dbo.HR_LUONGKHOAN_THANG k
OUTER APPLY (SELECT TOP 1 LoaiNhanVienId L FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(k.NhanSuId, EOMONTH(DATEFROMPARTS(2026, k.Thang, 1)))) l
WHERE k.Nam = 2026 AND k.Thang <= 10 AND ISNULL(k.IsDeleted, 0) = 0 AND l.L = 6
  AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_TINHHUONG g WHERE g.RefId = k.Id AND g.IsDeleted = 0);
-- (4) chi thời vụ chưa gán dự án (chuyển gộp / tiền công trưởng nhóm)
INSERT dbo.HR_LUONG_TINHHUONG (NhanSuId, Nam, Thang, Ngay, Loai, NoiDung, SoTien, RefBang, RefId, Nguon, NguoiTao)
SELECT t.NhanSuId, t.Nam, t.Thang, ISNULL(t.NgayChi, EOMONTH(DATEFROMPARTS(t.Nam, t.Thang, 1))), 'TV_CHUA_DUAN',
       CASE WHEN t.ThanhTien >= 60000000 THEN N'Chuyển gộp lớn (trưởng nhóm / tạm ứng đợt) chưa xác định dự án: '
            ELSE N'Chi thời vụ chưa xác định dự án: ' END + ISNULL(t.NoiDung, N'') + N' — đã chi, giữ nguyên; chi phí dự án chưa phân bổ khoản này',
       t.ThanhTien, 'HR_THOIVU_CHITRA', t.Id, @Nguon, @Nguoi
FROM dbo.HR_THOIVU_CHITRA t
WHERE t.Nam = 2026 AND t.Thang <= 10 AND t.IsDeleted = 0 AND t.DuAnId IS NULL
  AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_TINHHUONG g WHERE g.RefId = t.Id AND g.IsDeleted = 0);
COMMIT;
SELECT Loai, COUNT(*) SoDong, SUM(SoTien) Tien FROM dbo.HR_LUONG_TINHHUONG WHERE Nguon = @Nguon AND IsDeleted = 0 GROUP BY Loai;
