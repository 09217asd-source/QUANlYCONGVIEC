-- 16/12/2026 — «THU – CHI (New)»: dòng chức năng trong menu. Chạy lại được. CHẠY SAU KHI CÀI FE (menu trỏ tới màn mới).
--  SYS_MENU quanlythu_thuchimoicontroller → /QuanLyThu/ThuChiMoi; quyền chép từ «Quản lý thu» (quanlythucontroller) theo vai trò / mặc định / uỷ quyền / riêng từng người.
--  Không đụng quyền hay menu đang có (màn cũ Quản lý thu / chi giữ nguyên). Admin tắt / mở ở /VaiTro.
-- Đã chạy: DEV 16/12/2026. PROD CHƯA.
-- Phục hồi: khối cuối tệp.
SET XACT_ABORT ON; SET NOCOUNT ON;
BEGIN TRAN;
DECLARE @moi VARCHAR(256) = 'quanlythu_thuchimoicontroller', @goc VARCHAR(256) = 'quanlythucontroller';
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @moi)
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    SELECT @moi, 'quanlythu', 'thuchimoi', N'Thu – Chi (New)', NhomQuyenId, 1, 1, 1, 1, 0, 1, 0, 1, 1 FROM dbo.SYS_MENU WHERE ControllerName = @goc;
INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), p.VaiTroId, @moi, p.IsXem, p.IsThem, p.IsCapNhat, 0, p.IsDuyet, 0 FROM dbo.PHANQUYEN p WHERE p.ControllerName = @goc
  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.VaiTroId = p.VaiTroId AND x.ControllerName = @moi);
IF OBJECT_ID('dbo.HT_VAITRO_MACDINH') IS NOT NULL
    INSERT dbo.HT_VAITRO_MACDINH (VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe, NguoiLuu, NgayLuu)
    SELECT m.VaiTroId, @moi, m.IsXem, m.IsThem, m.IsCapNhat, 0, m.IsDuyet, 0, 'claude:thuchi-moi', GETDATE() FROM dbo.HT_VAITRO_MACDINH m WHERE m.ControllerName = @goc
      AND NOT EXISTS (SELECT 1 FROM dbo.HT_VAITRO_MACDINH x WHERE x.VaiTroId = m.VaiTroId AND x.ControllerName = @moi);
IF OBJECT_ID('dbo.HT_UYQUYEN_PHAMVI') IS NOT NULL
    INSERT dbo.HT_UYQUYEN_PHAMVI (UyQuyenId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    SELECT u.UyQuyenId, @moi, u.IsXem, u.IsThem, u.IsCapNhat, 0, u.IsDuyet, 0 FROM dbo.HT_UYQUYEN_PHAMVI u WHERE u.ControllerName = @goc
      AND NOT EXISTS (SELECT 1 FROM dbo.HT_UYQUYEN_PHAMVI x WHERE x.UyQuyenId = u.UyQuyenId AND x.ControllerName = @moi);
INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, LyDo, NguoiSua, NgaySua, MaThem)
SELECT r.TaiKhoanId, @moi, r.MaBo, N'Theo «Quản lý thu» (16/12)', 'claude:thuchi-moi', GETDATE(), r.MaThem FROM dbo.HT_QUYEN_RIENG r WHERE r.ControllerName = @goc
  AND NOT EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG x WHERE x.TaiKhoanId = r.TaiKhoanId AND x.ControllerName = @moi);
COMMIT;
-- Kiểm: có «Tạm ứng» mà không vào được màn mới (phải 0 dòng)
SELECT t.UserName FROM dbo.TAIKHOAN t WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.IsActived = 1
  AND dbo.fn_HT_QuyenHieuLuc_Ma(t.UserName, 'quanlythucontroller') & 1 <> dbo.fn_HT_QuyenHieuLuc_Ma(t.UserName, 'quanlythu_thuchimoicontroller') & 1;
GO
/* ===== PHỤC HỒI =====
DELETE dbo.PHANQUYEN WHERE ControllerName = 'quanlythu_thuchimoicontroller';
DELETE dbo.HT_VAITRO_MACDINH WHERE ControllerName = 'quanlythu_thuchimoicontroller';
DELETE dbo.HT_UYQUYEN_PHAMVI WHERE ControllerName = 'quanlythu_thuchimoicontroller';
DELETE dbo.HT_QUYEN_RIENG WHERE ControllerName = 'quanlythu_thuchimoicontroller';
DELETE dbo.SYS_MENU WHERE ControllerName = 'quanlythu_thuchimoicontroller';
*/
