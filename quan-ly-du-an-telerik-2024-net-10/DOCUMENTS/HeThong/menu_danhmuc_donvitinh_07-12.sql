/* 07/12/2026 — MENU + QUYỀN màn «Đơn vị tính» (DM_DONVITINH — có controller, chưa có màn, chưa ở menu; tài sản đang dùng DonViTinhId).
   Chủ dự án «còn màn hình nào nữa chưa có?» → «hãy bổ sung». Cùng mẫu _DanhMucDon + sb-dm-don.js; đặt cạnh «Loại tài sản» (cùng nhóm menu),
   PHANQUYEN chép y «Loại tài sản». Không tạo quyền mới. Màn chạy được sau khi deploy BE + FE.
   Idempotent. Phục hồi: khối cuối tệp.
   Đã chạy: DEV 07/12/2026 ✓ (chạy lại không đổi) · PROD 07/12/2026 ✓ (chủ dự án «Chạy PROD»; 5 vai trò như Loại tài sản — màn mở ra lỗi tới khi deploy BE + FE)
*/
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRAN;

DECLARE @nhom uniqueidentifier = (SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'loaitaisancontroller');
DECLARE @sort int = (SELECT TOP 1 ISNULL(Sort, 0) + 1 FROM dbo.SYS_MENU WHERE ControllerName = 'loaitaisancontroller');
IF @nhom IS NULL THROW 51993, N'Không thấy nhóm menu của «Loại tài sản».', 1;

INSERT INTO dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
SELECT 'donvitinhcontroller', 'donvitinh', 'index', N'Đơn vị tính', @nhom, @sort, 1, 1, 1, 1, 0, 0, 1, 1
WHERE NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU x WHERE x.ControllerName = 'donvitinhcontroller');

UPDATE dbo.SYS_MENU SET NhomQuyenId = @nhom, IsActived = 1, IsShowMenu = 1
WHERE ControllerName = 'donvitinhcontroller' AND (NhomQuyenId <> @nhom OR ISNULL(IsActived, 0) = 0 OR ISNULL(IsShowMenu, 0) = 0);

INSERT INTO dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), q.VaiTroId, 'donvitinhcontroller', q.IsXem, q.IsThem, q.IsCapNhat, q.IsXoa, q.IsDuyet, q.IsThongKe
FROM dbo.PHANQUYEN q WHERE q.ControllerName = 'loaitaisancontroller'
  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.ControllerName = 'donvitinhcontroller' AND x.VaiTroId = q.VaiTroId);

COMMIT;

/* ===== PHỤC HỒI =====
DELETE FROM dbo.PHANQUYEN WHERE ControllerName = 'donvitinhcontroller';
DELETE FROM dbo.SYS_MENU  WHERE ControllerName = 'donvitinhcontroller';
*/
