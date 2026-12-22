/* ============================================================================
   08/12/2026 — Đưa «Kế hoạch chi phí», «Ghi nhận chi phí thực tế», «Quản lý chi phí dự án»
   vào nhóm menu «Tài chính» (chủ dự án: «Phục hồi lại ... đưa vào nhóm Tài chính»).
   Chỉ đổi HIỂN THỊ menu trái (NhomQuyenId + Sort), KHÔNG đổi PHANQUYEN / quyền.
   Idempotent. Nhóm resolve theo TenGoi. Sao lưu + khối phục hồi bên dưới.
   Chạy: DEV trước → kiểm → PROD. FE: đăng nhập lại để thấy.
   ============================================================================ */
SET NOCOUNT ON;

IF OBJECT_ID('dbo._bk_SYS_MENU_chiphi_taichinh_20261208') IS NULL
    SELECT * INTO dbo._bk_SYS_MENU_chiphi_taichinh_20261208
    FROM dbo.SYS_MENU
    WHERE ControllerName IN ('kehoachchiphicontroller', 'ghinhanchiphithucteduancontroller', 'chiphiduancontroller');

DECLARE @tc UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN
    WHERE LTRIM(RTRIM(TenGoi)) = N'Tài chính' AND ParentId IS NULL ORDER BY Sort);
IF @tc IS NULL SET @tc = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE LTRIM(RTRIM(TenGoi)) = N'Tài chính' ORDER BY Sort);

IF @tc IS NOT NULL
BEGIN
    UPDATE dbo.SYS_MENU SET NhomQuyenId = @tc, Sort = 7, IsShowMenu = 1 WHERE ControllerName = 'kehoachchiphicontroller';
    UPDATE dbo.SYS_MENU SET NhomQuyenId = @tc, Sort = 8, IsShowMenu = 1 WHERE ControllerName = 'ghinhanchiphithucteduancontroller';
    UPDATE dbo.SYS_MENU SET NhomQuyenId = @tc, Sort = 9, IsShowMenu = 1 WHERE ControllerName = 'chiphiduancontroller';
END

SELECT m.ControllerName, m.TenGoi, g.TenGoi AS Nhom, m.Sort, m.IsShowMenu
FROM dbo.SYS_MENU m JOIN dbo.PHANQUYEN_NHOMQUYEN g ON g.Id = m.NhomQuyenId
WHERE m.ControllerName IN ('kehoachchiphicontroller', 'ghinhanchiphithucteduancontroller', 'chiphiduancontroller');

/* ============================================================================
   KHỐI PHỤC HỒI (trả lại nhóm cũ):
   UPDATE m SET m.NhomQuyenId = b.NhomQuyenId, m.Sort = b.Sort, m.IsShowMenu = b.IsShowMenu
   FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_chiphi_taichinh_20261208 b ON b.ControllerName = m.ControllerName
   WHERE m.ControllerName IN ('kehoachchiphicontroller', 'ghinhanchiphithucteduancontroller', 'chiphiduancontroller');
   ============================================================================ */
