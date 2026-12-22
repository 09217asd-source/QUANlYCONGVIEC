/* 07/12/2026 — BỎ MỤC MENU TRÙNG sau khi gom dashboard (chủ dự án «Duyệt bỏ menu trùng»; ghi chú ClaudeMemory/gom-dashboard-tab-0712.md).
   «Tổng quan nhân sự theo tháng» (thongtinnhansu_tongquannhansucontroller) và «Tổng quan» nhân sự (dashboardnhansucontroller) nay mở CÙNG một màn
   (/ThongTinNhanSu/TongQuanNhanSu, 2 tab) → ẨN mục «theo tháng» (IsShowMenu = 0), giữ «Tổng quan» vì PROD 13 vai trò thấy (8 vai trò chỉ có mục này).
   KHÔNG xoá dòng, KHÔNG đổi quyền (PHANQUYEN giữ nguyên) → URL /ThongTinNhanSu/TongQuanNhanSu vẫn mở được.
   An toàn: chỉ ẩn khi mục «Tổng quan» nhân sự còn hiện VÀ mọi vai trò thấy mục «theo tháng» đều thấy «Tổng quan» (không ai mất lối vào); ngược lại báo BỎ QUA.
   /ThongKeTaiChinh (menu «Dashboard» trùng /DashBoardTaiChinh) đã IsShowMenu = 0 từ trước — chỉ chuyển hướng ở FE, không cần SQL.
   Chạy lại được. Đã chạy: DEV 07/12/2026 (DEV không có dòng dashboardnhansucontroller → BỎ QUA, không đổi gì). PROD 07/12/2026 ✓ (chủ dự án «Chạy PROD»; đã ẩn, sao lưu _bk_SYS_MENU_bo_trung_20261207). */
SET NOCOUNT ON;
IF OBJECT_ID('dbo._bk_SYS_MENU_bo_trung_20261207') IS NULL
    SELECT * INTO dbo._bk_SYS_MENU_bo_trung_20261207 FROM dbo.SYS_MENU WHERE ControllerName IN ('thongtinnhansu_tongquannhansucontroller', 'dashboardnhansucontroller');

DECLARE @giu bit = CASE WHEN EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'dashboardnhansucontroller' AND IsActived = 1 AND IsShowMenu = 1) THEN 1 ELSE 0 END;
DECLARE @matLoi int = (SELECT COUNT(*) FROM dbo.PHANQUYEN a WHERE a.ControllerName = 'thongtinnhansu_tongquannhansucontroller' AND a.IsXem = 1
                         AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN b WHERE b.VaiTroId = a.VaiTroId AND b.ControllerName = 'dashboardnhansucontroller' AND b.IsXem = 1));
IF @giu = 1 AND @matLoi = 0
    UPDATE dbo.SYS_MENU SET IsShowMenu = 0 WHERE ControllerName = 'thongtinnhansu_tongquannhansucontroller' AND IsShowMenu = 1;

SELECT CASE WHEN @giu = 1 AND @matLoi = 0 THEN N'ĐÃ ẨN / đã ẩn từ trước' ELSE N'BỎ QUA: ' + CASE WHEN @giu = 0 THEN N'không có mục «Tổng quan» nhân sự đang hiện' ELSE CAST(@matLoi AS nvarchar(10)) + N' vai trò sẽ mất lối vào' END END KetQua,
       ControllerName, TenGoi, IsActived, IsShowMenu
FROM dbo.SYS_MENU WHERE ControllerName IN ('thongtinnhansu_tongquannhansucontroller', 'dashboardnhansucontroller');

/* ===== PHỤC HỒI =====
UPDATE m SET m.IsShowMenu = b.IsShowMenu FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_bo_trung_20261207 b ON b.ControllerName = m.ControllerName;
*/
