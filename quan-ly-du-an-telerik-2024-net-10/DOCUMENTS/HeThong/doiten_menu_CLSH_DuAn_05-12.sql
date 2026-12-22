/* 05/12/2026 — Đổi tên menu «… CL&SH» thành «… Dự Án» (chủ dự án yêu cầu «chỉnh tên CL&SH thành Dự Án»).
   Chỉ đổi SYS_MENU.TenGoi của 2 màn: congviec/index («Thiết lập công việc») và nhansuchinhly/index («Cấu hình nhân sự»).
   Idempotent; sao lưu tên cũ vào _bk_SYS_MENU_TenGoi_20261205 (chỉ tạo lần đầu).
   DEV: menu đặt tên khác (vd «Nhân sự») → cũng đặt cùng tên để DEV = PROD.
   Đã chạy: DEV 05/12/2026. PROD: ĐÃ chạy 05/12/2026 (chủ dự án duyệt «Chạy lên PROD») — đăng nhập lại để menu nạp tên mới.
   PHỤC HỒI:
     UPDATE m SET TenGoi = b.TenGoi FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_TenGoi_20261205 b ON b.ControllerName = m.ControllerName AND b.Action = m.Action; */
IF OBJECT_ID('dbo._bk_SYS_MENU_TenGoi_20261205') IS NULL
    SELECT ControllerName, Action, TenGoi, GETDATE() AS NgaySaoLuu INTO dbo._bk_SYS_MENU_TenGoi_20261205
    FROM dbo.SYS_MENU WHERE ControllerName IN ('congvieccontroller', 'nhansuchinhlycontroller') AND Action = 'index';
GO
UPDATE dbo.SYS_MENU SET TenGoi = N'Thiết lập công việc Dự Án'
WHERE ControllerName = 'congvieccontroller' AND Action = 'index' AND TenGoi <> N'Thiết lập công việc Dự Án';
UPDATE dbo.SYS_MENU SET TenGoi = N'Cấu hình nhân sự Dự Án'
WHERE ControllerName = 'nhansuchinhlycontroller' AND Action = 'index' AND TenGoi <> N'Cấu hình nhân sự Dự Án';
GO
