/* an_menu_baocaothongke_duan_11-12.sql — chủ dự án 11/12 khuya «Hãy bỏ luôn menu này»: bỏ mục «Báo cáo & Thống kê dự án»
   (/quanlyduan/baocaothongke, ControllerName quanlyduan_baocaothongkecontroller) khỏi nhóm «Thống kê - Báo cáo» (vừa chuyển vào bằng
   baocaothongke_duan_vao_tkbc_11-12.sql). SYS_MENU.IsShowMenu = 0, KHÔNG đụng PHANQUYEN (màn vẫn mở được bằng link theo quyền cũ).
   Idempotent. Sao lưu _bk_SYS_MENU_anbctkduan_20261211. Phục hồi: khối cuối.
   ĐÃ CHẠY: DEV ✓ 11/12 khuya · PROD ✓ 11/12 khuya (chủ dự án «Chạy PROD», 1 dòng) */
SET NOCOUNT ON;
IF OBJECT_ID('dbo._bk_SYS_MENU_anbctkduan_20261211') IS NULL
    SELECT ControllerName, NhomQuyenId, Sort, IsShowMenu, NgaySaoLuu = GETDATE()
    INTO dbo._bk_SYS_MENU_anbctkduan_20261211 FROM dbo.SYS_MENU WHERE ControllerName = 'quanlyduan_baocaothongkecontroller';
UPDATE dbo.SYS_MENU SET IsShowMenu = 0 WHERE ControllerName = 'quanlyduan_baocaothongkecontroller' AND IsShowMenu = 1;
SELECT SoDong = @@ROWCOUNT;
GO
/* ---- PHỤC HỒI ----
UPDATE m SET m.IsShowMenu = b.IsShowMenu FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_anbctkduan_20261211 b ON b.ControllerName = m.ControllerName;
*/
