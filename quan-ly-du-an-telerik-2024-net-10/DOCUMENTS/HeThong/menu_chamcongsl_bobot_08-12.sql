/* =====================================================================================================================
   BỎ BỚT MENU TRÙNG trong nhóm «Chấm công – Sản lượng dự án» (08/12/2026)
   Chủ dự án 08/12: «mấy chức năng gắn vô tab thì bỏ luôn trong menu trái» + «kiểm tra và bỏ bớt trong nhóm Chấm công – Sản lượng dự án».
   Chủ dự án chọn (card): ẩn «Nơi làm việc» + «Nhập nhanh sản lượng», chuyển «Công việc dự án & quy đổi» sang nhóm Danh mục.
     1) noilamviecchinhlycontroller                       → IsShowMenu=0 (đã là tab «Bản đồ nơi làm việc» trong «Nhân lực dự án & phân bổ»)
     2) chamcongnhansuchinhly_menusanluongnhanhcontroller → IsShowMenu=0 (đã có nút ở Chấm công nhanh / Dự án của tôi / thẻ dự án)
     3) congvieccontroller                                → NhomQuyenId = nhóm «Danh mục» (top-level)
   GIỮ IsActived=1 (URL/action vẫn chạy để nhúng/tab dùng chung). KHÔNG đổi quyền thật (PHANQUYEN khoá theo ControllerName).
   Idempotent. Sao lưu: _bk_SYS_MENU_ccslbobot_20261208. Đảo ngược: khối cuối.
   Đã chạy: DEV 08/12/2026 ✓ · PROD 08/12/2026 ✓ (chủ dự án đang dùng PROD, chốt qua card). Menu trái FE có cache → đăng nhập lại / lưu một menu để nạp lại.
   ===================================================================================================================== */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @danhmuc UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE TenGoi = N'Danh mục' AND ParentId IS NULL);
IF @danhmuc IS NULL BEGIN RAISERROR(N'Không thấy nhóm «Danh mục» (top-level).',16,1); RETURN; END;
BEGIN TRAN;
    IF OBJECT_ID('dbo._bk_SYS_MENU_ccslbobot_20261208') IS NULL
        SELECT ControllerName, IsShowMenu, NhomQuyenId, NgaySaoLuu = GETDATE()
        INTO dbo._bk_SYS_MENU_ccslbobot_20261208
        FROM dbo.SYS_MENU
        WHERE ControllerName IN ('noilamviecchinhlycontroller','chamcongnhansuchinhly_menusanluongnhanhcontroller','congvieccontroller');

    UPDATE dbo.SYS_MENU SET IsShowMenu = 0
    WHERE ControllerName IN ('noilamviecchinhlycontroller','chamcongnhansuchinhly_menusanluongnhanhcontroller') AND IsShowMenu <> 0;

    UPDATE dbo.SYS_MENU SET NhomQuyenId = @danhmuc
    WHERE ControllerName = 'congvieccontroller' AND ISNULL(NhomQuyenId,0x0) <> @danhmuc;
COMMIT;
SELECT ControllerName, TenGoi, IsShowMenu, (SELECT TenGoi FROM dbo.PHANQUYEN_NHOMQUYEN WHERE Id=m.NhomQuyenId) Nhom
FROM dbo.SYS_MENU m
WHERE ControllerName IN ('noilamviecchinhlycontroller','chamcongnhansuchinhly_menusanluongnhanhcontroller','congvieccontroller');

/* ===== ĐẢO NGƯỢC =====
UPDATE m SET m.IsShowMenu = b.IsShowMenu, m.NhomQuyenId = b.NhomQuyenId
FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_ccslbobot_20261208 b ON b.ControllerName = m.ControllerName;
*/
