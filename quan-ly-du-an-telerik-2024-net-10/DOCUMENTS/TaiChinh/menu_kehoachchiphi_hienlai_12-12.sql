/* =====================================================================================================
   HIỆN LẠI mục menu «Quản lý Tài chính › 02. Kế hoạch tài chính › Kế hoạch chi phí» (kehoachchiphicontroller) — 12/12/2026
   Chủ dự án: «Hiện lại, DEV rồi PROD» (đổi ngược phần ẩn mục cũ của menu_kehoach_taichinh_nam_12-12.sql;
   «Kế hoạch chi phí năm» vẫn giữ, hai mục đứng cạnh nhau). Chỉ đổi cờ IsShowMenu, KHÔNG thêm / đổi quyền —
   người đang có quyền (9 tài khoản PROD 12/12) thấy lại mục sau khi đăng nhập lại.
   Idempotent. Sao lưu: _bk_SYS_MENU_khcp_hien_20261212. Phục hồi: khối cuối tệp.
   ĐÃ CHẠY: DEV ✓ 12/12/2026 (mục «Kế hoạch chi phí dự án» hiện lại) · PROD ✓ 12/12/2026 (1 mục hiện lại, quyền 9 TK không đổi, sao lưu _bk_SYS_MENU_khcp_hien_20261212)
   ===================================================================================================== */
SET NOCOUNT ON; SET XACT_ABORT ON;
BEGIN TRAN;
IF OBJECT_ID('dbo._bk_SYS_MENU_khcp_hien_20261212') IS NULL
    SELECT ControllerName, IsShowMenu, Sort, NgaySaoLuu = GETDATE()
    INTO dbo._bk_SYS_MENU_khcp_hien_20261212 FROM dbo.SYS_MENU WHERE ControllerName = 'kehoachchiphicontroller';
UPDATE dbo.SYS_MENU SET IsShowMenu = 1 WHERE ControllerName = 'kehoachchiphicontroller' AND IsActived = 1 AND IsShowMenu = 0;
PRINT N'Hiện lại: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));
COMMIT;

/* ---- PHỤC HỒI ----
UPDATE m SET m.IsShowMenu = b.IsShowMenu FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_khcp_hien_20261212 b ON b.ControllerName = m.ControllerName;
*/
