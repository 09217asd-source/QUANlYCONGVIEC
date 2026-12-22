/* 12/12/2026 — Ẩn mục menu «Bán hàng» (SYS_MENU banhangcontroller) — chủ dự án: «Ẩn menu Bán hàng trên PROD» (sau khi xoá đơn vị Golf).
   Chỉ IsShowMenu = 0; quyền, dữ liệu, màn /BanHang giữ nguyên (gõ đường dẫn / Ctrl+K vẫn mở được nếu có quyền).
   Giữ: Phiếu nhập, Xuất nhập tồn kho (cùng nhóm), Hàng hóa, Loại hàng hóa, Bảng tổng hợp lợi nhuận.
   Đã chạy PROD + DEV 12/12/2026. Idempotent. */
IF OBJECT_ID('dbo._bk_SYS_MENU_banhang_20261212') IS NULL
    SELECT * INTO dbo._bk_SYS_MENU_banhang_20261212 FROM dbo.SYS_MENU WHERE ControllerName = 'banhangcontroller';
UPDATE dbo.SYS_MENU SET IsShowMenu = 0 WHERE ControllerName = 'banhangcontroller' AND IsShowMenu = 1;
GO
/* PHỤC HỒI: UPDATE dbo.SYS_MENU SET IsShowMenu = 1 WHERE ControllerName = 'banhangcontroller'; */
