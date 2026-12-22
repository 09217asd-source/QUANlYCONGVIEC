/* 07/12/2026 — MENU + QUYỀN cho 2 màn danh mục còn thiếu (chủ dự án «hãy thiết kế những màn hình còn thiếu»), cùng mẫu Dân tộc / Tôn giáo / Quốc tịch
   (Views/DanhMuc/_DanhMucDon.cshtml + js/sb-dm-don.js, BE api/<controller>/dm-*):
   - «Mối quan hệ gia đình» (SYS_MOIQUANHE) → nhóm «07. Danh mục – Thiết lập» (Quản lý nhân sự); PHANQUYEN chép y «Thông tin nhân sự».
   - «Nơi làm việc» (DM_NOILAMVIECCHINHLY) → cùng nhóm với «Nhân lực dự án & phân bổ» (Chấm công – Sản lượng dự án); PHANQUYEN chép y «Nhân lực dự án & phân bổ».
   Không tạo quyền mới. CHƯA có tác dụng trên máy chủ thật tới khi deploy BE + FE.
   Idempotent. Phục hồi: khối cuối tệp.
   Đã chạy: DEV 07/12/2026 · PROD 07/12/2026 ✓ (chủ dự án «Chạy PROD», trước khi deploy BE + FE — mục menu mở ra lỗi tới khi deploy)
*/
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRAN;

DECLARE @goc uniqueidentifier = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE TenGoi = N'Quản lý nhân sự' AND ParentId IS NULL);
DECLARE @nhomNs uniqueidentifier = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE ParentId = @goc AND TenGoi = N'07. Danh mục – Thiết lập');
DECLARE @nhomCl uniqueidentifier = (SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'nhansuchinhlycontroller');
IF @nhomNs IS NULL THROW 51991, N'Chưa có nhóm «07. Danh mục – Thiết lập» — chạy menu_danhmuc_nhansu_07-12.sql trước.', 1;
IF @nhomCl IS NULL THROW 51992, N'Không thấy nhóm menu của «Nhân lực dự án & phân bổ».', 1;

DECLARE @ds TABLE (Moi varchar(100), Controller varchar(100), TenGoi nvarchar(200), ThuTu int, Nhom uniqueidentifier, Goc varchar(100));
INSERT INTO @ds VALUES
 ('moiquanhecontroller',         'moiquanhe',         N'Mối quan hệ gia đình', 11, @nhomNs, 'thongtinnhansucontroller'),
 ('noilamviecchinhlycontroller', 'noilamviecchinhly', N'Nơi làm việc',          6, @nhomCl, 'nhansuchinhlycontroller');

INSERT INTO dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
SELECT d.Moi, d.Controller, 'index', d.TenGoi, d.Nhom, d.ThuTu, 1, 1, 1, 1, 0, 0, 1, 1
FROM @ds d WHERE NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU x WHERE x.ControllerName = d.Moi);

UPDATE m SET NhomQuyenId = d.Nhom, IsActived = 1, IsShowMenu = 1
FROM dbo.SYS_MENU m JOIN @ds d ON d.Moi = m.ControllerName
WHERE m.NhomQuyenId <> d.Nhom OR ISNULL(m.IsActived, 0) = 0 OR ISNULL(m.IsShowMenu, 0) = 0;

INSERT INTO dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), q.VaiTroId, d.Moi, q.IsXem, q.IsThem, q.IsCapNhat, q.IsXoa, q.IsDuyet, q.IsThongKe
FROM @ds d JOIN dbo.PHANQUYEN q ON q.ControllerName = d.Goc
WHERE NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.ControllerName = d.Moi AND x.VaiTroId = q.VaiTroId);

COMMIT;

/* ===== PHỤC HỒI =====
DELETE FROM dbo.PHANQUYEN WHERE ControllerName IN ('moiquanhecontroller','noilamviecchinhlycontroller');
DELETE FROM dbo.SYS_MENU  WHERE ControllerName IN ('moiquanhecontroller','noilamviecchinhlycontroller');
*/
