/* 12/12/2026 tối — chủ dự án «Đổi tên (DEV)»: sau khi home_dieuhanhcontroller đổi tên «Tổng quan» (sysmenu_doiten_tongquan_12-12.sql),
   màn Phân quyền có 2 dòng cùng tên «Tổng quan» → đổi home_dashboardtongcontroller (/Home/DashboardTong, cờ Ban Giám đốc) về «Tổng quan Ban Giám đốc».
   Ghi đè quyết định cũ menu_doiten_tongquan_12-12.sql. Chỉ chữ hiển thị (SYS_MENU.TenGoi), quyền không đổi. Idempotent.
   Phục hồi: UPDATE dbo.SYS_MENU SET TenGoi = N'Tổng quan' WHERE ControllerName = 'home_dashboardtongcontroller';
   Đã chạy: DEV 12/12/2026 · PROD 12/12/2026 (chủ dự án «Chạy PROD cả hai tệp đổi tên»; sao lưu _bk_SYS_MENU_tongquan2_20261212) */
SET NOCOUNT ON;
UPDATE dbo.SYS_MENU SET TenGoi = N'Tổng quan Ban Giám đốc'
WHERE ControllerName = 'home_dashboardtongcontroller' AND ISNULL(TenGoi, N'') <> N'Tổng quan Ban Giám đốc';
SELECT ControllerName, TenGoi FROM dbo.SYS_MENU WHERE ControllerName IN ('home_dashboardtongcontroller', 'home_dieuhanhcontroller');
