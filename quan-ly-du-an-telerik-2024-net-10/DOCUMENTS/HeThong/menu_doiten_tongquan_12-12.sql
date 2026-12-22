/* Đổi tên chức năng «Tổng quan Ban Giám đốc» → «Tổng quan» (/Home/DashboardTong) — 12/12/2026
   Chủ dự án 12/12: «Chức năng Tổng quan Ban Giám đốc sửa thành Tổng quan». Chỉ đổi chữ hiển thị (SYS_MENU.TenGoi), quyền không đổi.
   Idempotent. DEV 12/12/2026 · PROD 12/12/2026 (chủ dự án «Chạy PROD đổi tên Tổng quan»; sao lưu _bk_SYS_MENU_tongquan_20261212).
   Phục hồi: UPDATE dbo.SYS_MENU SET TenGoi = N'Tổng quan Ban Giám đốc' WHERE ControllerName = 'home_dashboardtongcontroller'; */
SET NOCOUNT ON;
UPDATE dbo.SYS_MENU SET TenGoi = N'Tổng quan'
WHERE ControllerName = 'home_dashboardtongcontroller' AND TenGoi <> N'Tổng quan';
SELECT ControllerName, TenGoi FROM dbo.SYS_MENU WHERE ControllerName = 'home_dashboardtongcontroller';
GO
