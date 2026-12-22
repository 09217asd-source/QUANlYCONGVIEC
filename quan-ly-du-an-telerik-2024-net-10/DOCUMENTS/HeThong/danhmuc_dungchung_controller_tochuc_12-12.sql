/* =====================================================================================================================
   12/12/2026 — «Danh mục dùng chung» thành chức năng riêng DanhMucDungChungController (FE/Controllers/DANHMUC)
   Chủ dự án: «gom các chức năng vào Danh mục dùng chung: donvi; phongban; chucvu; chucdanh; nhomchucdanh và cho ẩn các menu này
   … cấu hình chức năng này thuộc nhóm Hệ thống và chỉ cho phép phân quyền mặc định là admin».
   · SYS_MENU danhmucdungchungcontroller (/DanhMucDungChung, «Danh mục dùng chung») — nhóm «03. Danh mục dùng chung» (Quản trị hệ thống),
     hiện menu, Sort 0 (menu trái nhóm 03 một dòng mở thẳng màn này). PHANQUYEN: chỉ vai trò của admin (Xem + Thêm + Sửa + Xoá).
   · 5 danh mục tổ chức (Đơn vị, Phòng ban, Chức vụ, Chức danh, Nhóm chức danh): chuyển về nhóm 03 + ẩn menu (IsShowMenu = 0).
     GIỮ dòng SYS_MENU + PHANQUYEN (khoá quyền / ô chọn ở màn Nhân sự vẫn dùng) — mở từ màn Danh mục dùng chung.
   Idempotent. Sao lưu: _bk_SYS_MENU_dmdc_20261212. Phục hồi: khối cuối tệp.
   Đã chạy: DEV ✓ 12/12 (5 menu ẩn + chuyển nhóm 03, menu danhmucdungchung + PHANQUYEN admin 1 dòng) · PROD ✓ 12/12 08:05 (chủ dự án «Chạy PROD SQL đó»; kết quả = DEV, sao lưu _bk_SYS_MENU_dmdc_20261212)
   ===================================================================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRAN;
IF OBJECT_ID('dbo._bk_SYS_MENU_dmdc_20261212') IS NULL
    SELECT *, NgaySaoLuu = GETDATE() INTO dbo._bk_SYS_MENU_dmdc_20261212 FROM dbo.SYS_MENU;
DECLARE @nhom03 UNIQUEIDENTIFIER = (SELECT TOP 1 g.Id FROM dbo.PHANQUYEN_NHOMQUYEN g JOIN dbo.PHANQUYEN_NHOMQUYEN p ON p.Id = g.ParentId
                                    WHERE g.TenGoi = N'03. Danh mục dùng chung' AND p.TenGoi = N'Quản trị hệ thống');
DECLARE @vtAdmin UNIQUEIDENTIFIER = (SELECT TOP 1 VaiTroId FROM dbo.TAIKHOAN WHERE LOWER(UserName) = 'admin' AND IsDeleted = 0);
IF @nhom03 IS NULL OR @vtAdmin IS NULL THROW 51000, N'Thiếu nhóm «03. Danh mục dùng chung» hoặc vai trò admin.', 1;

IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'danhmucdungchungcontroller')
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES ('danhmucdungchungcontroller', 'danhmucdungchung', 'index', N'Danh mục dùng chung', @nhom03, 0, 1, 1, 1, 1, 0, 0, 1, 1);
IF NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN WHERE VaiTroId = @vtAdmin AND ControllerName = 'danhmucdungchungcontroller')
    INSERT dbo.PHANQUYEN (VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    VALUES (@vtAdmin, 'danhmucdungchungcontroller', 1, 1, 1, 1, 0, 0);

UPDATE dbo.SYS_MENU SET NhomQuyenId = @nhom03, IsShowMenu = 0
WHERE ControllerName IN ('donvicontroller', 'phongbancontroller', 'chucvucontroller', 'chucdanhcontroller', 'nhomchucdanhcontroller')
  AND (NhomQuyenId <> @nhom03 OR IsShowMenu <> 0);
COMMIT;
GO

/* ===== PHỤC HỒI =====
UPDATE m SET m.NhomQuyenId = b.NhomQuyenId, m.IsShowMenu = b.IsShowMenu, m.Sort = b.Sort
FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_dmdc_20261212 b ON b.ControllerName = m.ControllerName
WHERE m.ControllerName IN ('donvicontroller','phongbancontroller','chucvucontroller','chucdanhcontroller','nhomchucdanhcontroller');
DELETE dbo.PHANQUYEN WHERE ControllerName = 'danhmucdungchungcontroller';
DELETE dbo.SYS_MENU WHERE ControllerName = 'danhmucdungchungcontroller';
*/
