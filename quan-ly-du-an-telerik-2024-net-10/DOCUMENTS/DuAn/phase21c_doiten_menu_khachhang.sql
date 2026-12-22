-- Phase 21c: đổi tên menu "Chủ đầu tư" -> "Khách hàng / Chủ đầu tư" (đã chạy DEV + PROD 30/11/2026)
UPDATE SYS_MENU SET TenGoi = N'Khách hàng / Chủ đầu tư'
WHERE Controller = 'chudautu' AND Action = 'index' AND TenGoi = N'Chủ đầu tư';
-- Hoàn tác:
-- UPDATE SYS_MENU SET TenGoi = N'Chủ đầu tư' WHERE Controller = 'chudautu' AND Action = 'index';
GO
