/* ============================================================================
   08/12/2026 — Chuyển «Phân công dự án» (phancongduancontroller) sang nhóm menu «Công việc»
   Chủ dự án: «Đưa chức năng phân công dự án (phancongduan) vào nhóm công việc».
   (Đảo lại lần chuyển trước menu_phancongduan_chamcongsl_08-12.sql đưa vào «Chấm công – Sản lượng dự án».)
   Chỉ đổi cách HIỂN THỊ menu trái (NhomQuyenId + Sort), KHÔNG đổi PHANQUYEN / quyền.
   Idempotent. Nhóm resolve theo TenGoi (Id có thể khác giữa DEV/PROD). Sao lưu + khối phục hồi bên dưới.
   Chạy: DEV trước → kiểm → PROD. Menu cache FE: người dùng ĐĂNG NHẬP LẠI để thấy.
   ============================================================================ */
SET NOCOUNT ON;

/* --- sao lưu dòng SYS_MENU của phancongduan trước khi đổi --- */
IF OBJECT_ID('dbo._bk_SYS_MENU_phancongduan_cv_20261208') IS NULL
    SELECT * INTO dbo._bk_SYS_MENU_phancongduan_cv_20261208
    FROM dbo.SYS_MENU WHERE ControllerName = 'phancongduancontroller';

DECLARE @cv UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN
    WHERE LTRIM(RTRIM(TenGoi)) = N'Công việc' AND ParentId IS NULL ORDER BY Sort);

IF @cv IS NULL
    SET @cv = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE LTRIM(RTRIM(TenGoi)) = N'Công việc' ORDER BY Sort);

IF @cv IS NOT NULL
    UPDATE dbo.SYS_MENU
    SET NhomQuyenId = @cv, Sort = 6, IsShowMenu = 1
    WHERE ControllerName = 'phancongduancontroller';

/* --- kiểm --- */
SELECT m.ControllerName, g.TenGoi AS Nhom, m.Sort, m.IsShowMenu
FROM dbo.SYS_MENU m JOIN dbo.PHANQUYEN_NHOMQUYEN g ON g.Id = m.NhomQuyenId
WHERE m.ControllerName = 'phancongduancontroller';

/* ============================================================================
   KHỐI PHỤC HỒI (chạy tay nếu cần trả lại nhóm cũ «Chấm công – Sản lượng dự án»):

   UPDATE m SET m.NhomQuyenId = b.NhomQuyenId, m.Sort = b.Sort, m.IsShowMenu = b.IsShowMenu
   FROM dbo.SYS_MENU m
   JOIN dbo._bk_SYS_MENU_phancongduan_cv_20261208 b ON b.ControllerName = m.ControllerName
   WHERE m.ControllerName = 'phancongduancontroller';
   ============================================================================ */
