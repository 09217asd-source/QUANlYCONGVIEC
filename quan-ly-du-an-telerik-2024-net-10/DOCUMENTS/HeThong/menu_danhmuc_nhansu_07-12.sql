/* 07/12/2026 — NHÓM «07. Danh mục – Thiết lập» TRONG QUẢN LÝ NHÂN SỰ (Sheet đề xuất NS 05/06 «Danh mục – Thiết lập»)
   Chủ dự án: «còn màn hình nào nữa chưa có?» → «hãy làm luôn».
   7 màn danh mục nhân sự có code + view nhưng PROD không có dòng SYS_MENU/PHANQUYEN → không có lối vào (DEV có menu trong nhóm «Danh mục»).
   Không đưa vào: Dân tộc / Tôn giáo / Quốc tịch / Mối quan hệ / Nơi làm việc chỉnh lý (chỉ có API ô chọn, không có view → mở sẽ lỗi);
                 Nội dung yêu cầu (danh mục Công việc, không phải nhân sự).
   - Tạo nhóm con «07. Danh mục – Thiết lập» (fa-cogs) dưới gốc «Quản lý nhân sự» nếu chưa có.
   - SYS_MENU: đúng tên controller; có rồi (DEV) thì chuyển vào nhóm mới + bật.
   - PHANQUYEN: mỗi vai trò (cả vai trò-nhóm) nhận quyền y như màn gốc — Thông tin nhân sự; Hệ số lương theo Lương hàng tháng (payroll).
     Không tạo quyền mới, không đổi quyền màn gốc → hienltt nhận qua nhóm Nhân sự / Lương.
   Idempotent. Sao lưu: _bk_SYS_MENU_dmns_20261207 (NhomQuyenId cũ của các dòng có sẵn).
   Đã chạy: DEV 07/12/2026 · PROD 07/12/2026 (chủ dự án «hãy làm luôn» cho câu hỏi «trên DEV rồi PROD»)
*/
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRAN;

DECLARE @ds TABLE (Moi varchar(100), Goc varchar(100), Controller varchar(100), TenGoi nvarchar(200), ThuTu int);
INSERT INTO @ds VALUES
 ('chucdanhcontroller',           'thongtinnhansucontroller', 'chucdanh',           N'Chức danh',               1),
 ('nhomchucdanhcontroller',       'thongtinnhansucontroller', 'nhomchucdanh',       N'Nhóm chức danh',          2),
 ('loaihopdonglaodongcontroller', 'thongtinnhansucontroller', 'loaihopdonglaodong', N'Loại hợp đồng lao động',  3),
 ('hesoluongcontroller',          'payrollcontroller',        'hesoluong',          N'Hệ số lương',             4),
 ('hinhthucdaotaocontroller',     'thongtinnhansucontroller', 'hinhthucdaotao',     N'Hình thức đào tạo',       5),
 ('hinhthuckhenthuongcontroller', 'thongtinnhansucontroller', 'hinhthuckhenthuong', N'Hình thức khen thưởng',   6),
 ('danhhieukhenthuongcontroller', 'thongtinnhansucontroller', 'danhhieukhenthuong', N'Danh hiệu khen thưởng',   7);

DECLARE @goc uniqueidentifier = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE TenGoi = N'Quản lý nhân sự' AND ParentId IS NULL);
IF @goc IS NULL THROW 51990, N'Không có nhóm gốc «Quản lý nhân sự».', 1;

IF NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN_NHOMQUYEN WHERE ParentId = @goc AND TenGoi = N'07. Danh mục – Thiết lập')
    INSERT INTO dbo.PHANQUYEN_NHOMQUYEN (Id, TenGoi, Sort, Icon, IsActived, ParentId)
    VALUES (NEWID(), N'07. Danh mục – Thiết lập', 7, 'fa-cogs', 1, @goc);
DECLARE @nhom uniqueidentifier = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE ParentId = @goc AND TenGoi = N'07. Danh mục – Thiết lập');

IF OBJECT_ID('dbo._bk_SYS_MENU_dmns_20261207') IS NULL
    SELECT m.ControllerName, m.NhomQuyenId, m.Sort, m.IsActived, m.IsShowMenu, NgaySaoLuu = GETDATE()
    INTO dbo._bk_SYS_MENU_dmns_20261207 FROM dbo.SYS_MENU m WHERE m.ControllerName IN (SELECT Moi FROM @ds);

INSERT INTO dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
SELECT d.Moi, d.Controller, 'index', d.TenGoi, @nhom, d.ThuTu, 1, 1, 1, 1, 0, 0, 1, 1
FROM @ds d WHERE NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU x WHERE x.ControllerName = d.Moi);

UPDATE m SET NhomQuyenId = @nhom, Sort = d.ThuTu, IsActived = 1, IsShowMenu = 1
FROM dbo.SYS_MENU m JOIN @ds d ON d.Moi = m.ControllerName
WHERE m.NhomQuyenId <> @nhom OR ISNULL(m.Sort, -1) <> d.ThuTu OR ISNULL(m.IsActived, 0) = 0 OR ISNULL(m.IsShowMenu, 0) = 0;

INSERT INTO dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), q.VaiTroId, d.Moi, q.IsXem, q.IsThem, q.IsCapNhat, q.IsXoa, q.IsDuyet, q.IsThongKe
FROM @ds d JOIN dbo.PHANQUYEN q ON q.ControllerName = d.Goc
WHERE NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.ControllerName = d.Moi AND x.VaiTroId = q.VaiTroId);

COMMIT;

/* ===== PHỤC HỒI =====
-- PROD (không có dòng cũ): xoá hẳn
DELETE FROM dbo.PHANQUYEN WHERE ControllerName IN ('chucdanhcontroller','nhomchucdanhcontroller','loaihopdonglaodongcontroller','hesoluongcontroller','hinhthucdaotaocontroller','hinhthuckhenthuongcontroller','danhhieukhenthuongcontroller')
   AND ControllerName NOT IN (SELECT ControllerName FROM dbo._bk_SYS_MENU_dmns_20261207);
DELETE FROM dbo.SYS_MENU WHERE ControllerName IN ('chucdanhcontroller','nhomchucdanhcontroller','loaihopdonglaodongcontroller','hesoluongcontroller','hinhthucdaotaocontroller','hinhthuckhenthuongcontroller','danhhieukhenthuongcontroller')
   AND ControllerName NOT IN (SELECT ControllerName FROM dbo._bk_SYS_MENU_dmns_20261207);
-- DEV (dòng có sẵn): trả nhóm cũ
UPDATE m SET NhomQuyenId = b.NhomQuyenId, Sort = b.Sort, IsActived = b.IsActived, IsShowMenu = b.IsShowMenu FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_dmns_20261207 b ON b.ControllerName = m.ControllerName;
DELETE FROM dbo.PHANQUYEN_NHOMQUYEN WHERE TenGoi = N'07. Danh mục – Thiết lập' AND NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU m WHERE m.NhomQuyenId = PHANQUYEN_NHOMQUYEN.Id);
*/
