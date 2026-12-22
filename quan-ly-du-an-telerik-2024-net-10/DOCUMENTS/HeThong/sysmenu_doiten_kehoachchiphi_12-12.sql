-- 12/12/2026 — chủ dự án: đổi tên menu kehoachchiphi (nhóm Quản lý Tài chính) «Kế hoạch chi phí» → «Kế hoạch tài chính - Kế hoạch chi phí».
-- Chỉ chữ hiển thị (SYS_MENU.TenGoi), quyền không đổi. Chạy DEV rồi PROD 12/12. Idempotent.
-- Sao lưu: _bk_SYS_MENU_kehoachchiphi_20261212. Phục hồi:
--   UPDATE m SET TenGoi = b.TenGoi FROM SYS_MENU m JOIN _bk_SYS_MENU_kehoachchiphi_20261212 b ON b.ControllerName = m.ControllerName;
IF OBJECT_ID('dbo._bk_SYS_MENU_kehoachchiphi_20261212') IS NULL
    SELECT * INTO dbo._bk_SYS_MENU_kehoachchiphi_20261212 FROM dbo.SYS_MENU WHERE ControllerName = 'kehoachchiphicontroller';
GO
UPDATE dbo.SYS_MENU SET TenGoi = N'Kế hoạch tài chính - Kế hoạch chi phí'
WHERE ControllerName = 'kehoachchiphicontroller' AND TenGoi <> N'Kế hoạch tài chính - Kế hoạch chi phí';
GO
