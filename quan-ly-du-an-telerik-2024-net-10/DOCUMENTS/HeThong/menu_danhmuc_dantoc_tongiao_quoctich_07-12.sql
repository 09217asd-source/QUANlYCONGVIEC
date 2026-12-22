/* 07/12/2026 — MENU + QUYỀN cho 3 màn danh mục mới: Dân tộc / Tôn giáo / Quốc tịch (Views/DanhMuc/_DanhMucDon.cshtml + js/sb-dm-don.js)
   Chủ dự án: «làm màn cho dân tộc, tôn giáo, quốc tịch luôn». Nhóm «07. Danh mục – Thiết lập» (Quản lý nhân sự, tạo ở menu_danhmuc_nhansu_07-12.sql).
   PHANQUYEN chép y như «Thông tin nhân sự» cho mọi vai trò (cả vai trò-nhóm) → hienltt nhận qua nhóm Nhân sự. Không tạo quyền mới.
   CHƯA có tác dụng trên máy chủ thật tới khi deploy BE + FE (màn + API dm-*); trước đó mục menu mở ra trang trống/lỗi.
   Idempotent. Phục hồi: khối cuối tệp.
   Đã chạy: DEV 07/12/2026 · PROD 07/12/2026 ✓ (chủ dự án «Chạy PROD», trước khi deploy BE + FE — mục menu mở ra lỗi tới khi deploy)
*/
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRAN;

DECLARE @ds TABLE (Moi varchar(100), Controller varchar(100), TenGoi nvarchar(200), ThuTu int);
INSERT INTO @ds VALUES
 ('dantoccontroller',   'dantoc',   N'Dân tộc',   8),
 ('tongiaocontroller',  'tongiao',  N'Tôn giáo',  9),
 ('quoctichcontroller', 'quoctich', N'Quốc tịch', 10);

DECLARE @goc uniqueidentifier = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE TenGoi = N'Quản lý nhân sự' AND ParentId IS NULL);
DECLARE @nhom uniqueidentifier = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE ParentId = @goc AND TenGoi = N'07. Danh mục – Thiết lập');
IF @nhom IS NULL THROW 51991, N'Chưa có nhóm «07. Danh mục – Thiết lập» — chạy menu_danhmuc_nhansu_07-12.sql trước.', 1;

INSERT INTO dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
SELECT d.Moi, d.Controller, 'index', d.TenGoi, @nhom, d.ThuTu, 1, 1, 1, 1, 0, 0, 1, 1
FROM @ds d WHERE NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU x WHERE x.ControllerName = d.Moi);

UPDATE m SET NhomQuyenId = @nhom, IsActived = 1, IsShowMenu = 1
FROM dbo.SYS_MENU m JOIN @ds d ON d.Moi = m.ControllerName
WHERE m.NhomQuyenId <> @nhom OR ISNULL(m.IsActived, 0) = 0 OR ISNULL(m.IsShowMenu, 0) = 0;

INSERT INTO dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), q.VaiTroId, d.Moi, q.IsXem, q.IsThem, q.IsCapNhat, q.IsXoa, q.IsDuyet, q.IsThongKe
FROM @ds d JOIN dbo.PHANQUYEN q ON q.ControllerName = 'thongtinnhansucontroller'
WHERE NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.ControllerName = d.Moi AND x.VaiTroId = q.VaiTroId);

COMMIT;

/* ===== PHỤC HỒI =====
DELETE FROM dbo.PHANQUYEN WHERE ControllerName IN ('dantoccontroller','tongiaocontroller','quoctichcontroller');
DELETE FROM dbo.SYS_MENU  WHERE ControllerName IN ('dantoccontroller','tongiaocontroller','quoctichcontroller');
*/
