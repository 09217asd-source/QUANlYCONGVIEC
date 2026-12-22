/* =====================================================================================================================
   ẨN MENU CON «Sổ chấm công dự án (BM12)» (08/12/2026)
   Chủ dự án 08/12: bỏ menu con «Sổ chấm công dự án (BM12)» — truy cập qua ChamCongNhanSuChinhLy/Index?bm12=1 (nhúng trong trang).
   Chỉ ẩn khỏi menu trái (IsShowMenu=0), GIỮ IsActived=1 → URL/action vẫn chạy (sổ nhúng dùng chung API).
   Row: chamcongnhansuchinhly_menusochamcongcontroller (Controller=chamcongnhansuchinhly, Action=menusochamcong).
   Idempotent. Sao lưu: _bk_SYS_MENU_sochamcong_20261208. Đảo ngược: khối cuối tệp.
   Đã chạy: PROD 08/12/2026 ✓ (IsShowMenu 1→0) · DEV 08/12/2026 ✓. Menu trái FE có cache → đăng nhập lại / lưu quyền để thấy mất.
   ===================================================================================================================== */
SET NOCOUNT ON; SET XACT_ABORT ON;
BEGIN TRAN;
    IF OBJECT_ID('dbo._bk_SYS_MENU_sochamcong_20261208') IS NULL
        SELECT ControllerName, IsShowMenu, IsActived, NgaySaoLuu = GETDATE()
        INTO dbo._bk_SYS_MENU_sochamcong_20261208
        FROM dbo.SYS_MENU WHERE ControllerName = 'chamcongnhansuchinhly_menusochamcongcontroller';

    UPDATE dbo.SYS_MENU SET IsShowMenu = 0
    WHERE ControllerName = 'chamcongnhansuchinhly_menusochamcongcontroller' AND IsShowMenu <> 0;
    DECLARE @so INT = @@ROWCOUNT;
COMMIT;
SELECT DaAn = @so, TrangThai = (SELECT TOP 1 CONVERT(VARCHAR(5),IsShowMenu)+'/'+CONVERT(VARCHAR(5),IsActived) FROM dbo.SYS_MENU WHERE ControllerName='chamcongnhansuchinhly_menusochamcongcontroller');

/* ===== ĐẢO NGƯỢC =====
UPDATE m SET m.IsShowMenu = b.IsShowMenu
FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_sochamcong_20261208 b ON b.ControllerName = m.ControllerName;
*/
