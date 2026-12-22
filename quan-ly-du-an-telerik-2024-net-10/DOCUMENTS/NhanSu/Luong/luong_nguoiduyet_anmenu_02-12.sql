/* 02/12/2026 — Ẩn mục «Người duyệt lương» khỏi menu hệ thống (đã thành tab chỉ ceo trong Thông tin nhân sự). Giữ dòng + quyền, chỉ IsShowMenu = 0.
   Hoàn tác: UPDATE dbo.SYS_MENU SET IsShowMenu = 1 WHERE Controller = N'nguoiduyetluong' AND Action = N'index'; DEV + PROD. */
UPDATE dbo.SYS_MENU SET IsShowMenu = 0 WHERE Controller = N'nguoiduyetluong' AND Action = N'index' AND IsShowMenu = 1;
SELECT Controller, TenGoi, IsShowMenu FROM dbo.SYS_MENU WHERE Controller = N'nguoiduyetluong';
GO
