-- 16/12/2026 — «TẠM ỨNG VÀ THU HỒI» tệp 3/3: dòng chức năng trong menu. Chạy lại được. CHẠY SAU KHI CÀI FE (menu trỏ tới màn mới).
--  SYS_MENU quanlytamung_thuhoicontroller → /QuanLyTamUng/ThuHoi; quyền chép từ «Tạm ứng» (quanlytamungcontroller) theo vai trò / mặc định / uỷ quyền / riêng từng người.
--  Không đụng quyền hay menu đang có. Xác nhận thu hồi vẫn chỉ kế toán (cờ «Tài khoản kế toán») hoặc CEO; admin tắt / mở màn ở /VaiTro.
-- Đã chạy: DEV 16/12/2026. PROD ✓ 16/12/2026 sau khi cài goichung2 (KHÔNG cần chạy lại).
-- Phục hồi: khối cuối tệp.
SET XACT_ABORT ON; SET NOCOUNT ON;
BEGIN TRAN;
DECLARE @moi VARCHAR(256) = 'quanlytamung_thuhoicontroller', @goc VARCHAR(256) = 'quanlytamungcontroller';
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @moi)
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    SELECT @moi, 'quanlytamung', 'thuhoi', N'Tạm ứng và thu hồi', NhomQuyenId, 1, 1, 1, 1, 0, 1, 0, 1, 1 FROM dbo.SYS_MENU WHERE ControllerName = @goc;
INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), p.VaiTroId, @moi, p.IsXem, p.IsThem, p.IsCapNhat, 0, p.IsDuyet, 0 FROM dbo.PHANQUYEN p WHERE p.ControllerName = @goc
  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.VaiTroId = p.VaiTroId AND x.ControllerName = @moi);
IF OBJECT_ID('dbo.HT_VAITRO_MACDINH') IS NOT NULL
    INSERT dbo.HT_VAITRO_MACDINH (VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe, NguoiLuu, NgayLuu)
    SELECT m.VaiTroId, @moi, m.IsXem, m.IsThem, m.IsCapNhat, 0, m.IsDuyet, 0, 'claude:tamung-thuhoi', GETDATE() FROM dbo.HT_VAITRO_MACDINH m WHERE m.ControllerName = @goc
      AND NOT EXISTS (SELECT 1 FROM dbo.HT_VAITRO_MACDINH x WHERE x.VaiTroId = m.VaiTroId AND x.ControllerName = @moi);
IF OBJECT_ID('dbo.HT_UYQUYEN_PHAMVI') IS NOT NULL
    INSERT dbo.HT_UYQUYEN_PHAMVI (UyQuyenId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    SELECT u.UyQuyenId, @moi, u.IsXem, u.IsThem, u.IsCapNhat, 0, u.IsDuyet, 0 FROM dbo.HT_UYQUYEN_PHAMVI u WHERE u.ControllerName = @goc
      AND NOT EXISTS (SELECT 1 FROM dbo.HT_UYQUYEN_PHAMVI x WHERE x.UyQuyenId = u.UyQuyenId AND x.ControllerName = @moi);
INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, LyDo, NguoiSua, NgaySua, MaThem)
SELECT r.TaiKhoanId, @moi, r.MaBo, N'Theo «Tạm ứng» (16/12)', 'claude:tamung-thuhoi', GETDATE(), r.MaThem FROM dbo.HT_QUYEN_RIENG r WHERE r.ControllerName = @goc
  AND NOT EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG x WHERE x.TaiKhoanId = r.TaiKhoanId AND x.ControllerName = @moi);
COMMIT;
-- Kiểm: có «Tạm ứng» mà không vào được màn mới (phải 0 dòng)
SELECT t.UserName FROM dbo.TAIKHOAN t WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.IsActived = 1
  AND dbo.fn_HT_QuyenHieuLuc_Ma(t.UserName, 'quanlytamungcontroller') & 1 <> dbo.fn_HT_QuyenHieuLuc_Ma(t.UserName, 'quanlytamung_thuhoicontroller') & 1;
GO
/* ===== PHỤC HỒI =====
DELETE dbo.PHANQUYEN WHERE ControllerName = 'quanlytamung_thuhoicontroller';
DELETE dbo.HT_VAITRO_MACDINH WHERE ControllerName = 'quanlytamung_thuhoicontroller';
DELETE dbo.HT_UYQUYEN_PHAMVI WHERE ControllerName = 'quanlytamung_thuhoicontroller';
DELETE dbo.HT_QUYEN_RIENG WHERE ControllerName = 'quanlytamung_thuhoicontroller';
DELETE dbo.SYS_MENU WHERE ControllerName = 'quanlytamung_thuhoicontroller';
*/
