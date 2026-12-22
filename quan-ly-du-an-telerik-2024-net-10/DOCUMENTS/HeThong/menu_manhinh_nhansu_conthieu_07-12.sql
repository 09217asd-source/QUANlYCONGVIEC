/* 07/12/2026 — BỔ SUNG CÁC MÀN NHÂN SỰ ĐÃ CÓ CODE NHƯNG CHƯA CÓ TRÊN MENU TRÁI PROD (+ quyền theo màn gốc → hienltt thấy qua nhóm «Nhân sự» / «Lương»)
   Chủ dự án: «bổ sung thêm các màn hình khác chưa có và gắn quyền cho hienltt» (đối chiếu menu đề xuất Sheet: NS 01 Cơ cấu tổ chức · Vị trí việc làm,
   02 Hợp đồng, 03/04 Tiền lương – Thu nhập, 05 Khen thưởng – Kỷ luật, 06 Báo cáo nhân sự).
   Trước: PROD không có dòng SYS_MENU + PHANQUYEN cho các màn dưới (DEV có 5 dòng từ menu_nhom_qlda_nhansu_06-12.sql) → không ai thấy ở menu trái;
          chỉ vào được qua cửa sổ phân hệ Nhân sự / Lương (sbph).
   Cách làm (như menu_trang_moi_07-12.sql + Insert_Menu_PhanQuyen_ViTriViecLam.sql):
     - SYS_MENU: màn có controller riêng dùng đúng tên controller; màn là action của controller khác dùng tên riêng '<controller>_<action>controller' (chỉ để hiện menu).
     - PHANQUYEN: mỗi vai trò (cả vai trò-nhóm) nhận quyền y như MÀN GỐC → ai có quyền màn gốc thì thấy menu. Không tạo quyền mới, không đổi quyền màn gốc.
       Gốc: Thông tin nhân sự (thongtinnhansucontroller) cho màn hồ sơ / tổ chức / khen thưởng; Lương hàng tháng (payrollcontroller) cho Tổng thu nhập;
       Thống kê số giờ công NV (thongkesogiocongcontroller) cho 2 màn báo cáo.
     - hienltt không có dòng hạn chế riêng (HT_QUYEN_RIENG) trên các tên mới → nhận theo nhóm.
   Idempotent (không tạo trùng; nhóm menu không có thì bỏ qua mục đó).
   Sao lưu: không đổi dòng cũ nào → phục hồi = khối PHỤC HỒI cuối tệp (xoá đúng các dòng thêm).
   Đã chạy: DEV 07/12/2026 · PROD 07/12/2026 (chủ dự án «Chạy PROD»): 8 mục menu, số vai trò = màn gốc (10/10/10/8/10/10/10/10), hienltt 63·5·63·63·63·63·33·33
*/
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRAN;

DECLARE @ds TABLE (Moi varchar(100), Goc varchar(100), Controller varchar(100), Action varchar(100), TenGoi nvarchar(200),
                   NhomCha nvarchar(200), Nhom nvarchar(200), ThuTu int, ChiXemSua bit);
INSERT INTO @ds VALUES
 ('thongtinnhansu_khaibaotochuccontroller', 'thongtinnhansucontroller',  'thongtinnhansu',          'khaibaotochuc',  N'Cơ cấu tổ chức',                 N'Quản lý nhân sự', N'01. Tổng quan nhân sự',     2, 0),
 ('vitrivieclamcontroller',                 'thongtinnhansucontroller',  'vitrivieclam',            'index',          N'Vị trí việc làm',                N'Quản lý nhân sự', N'01. Tổng quan nhân sự',     3, 1),
 ('thongtinnhansu_phuluchopdongcontroller', 'thongtinnhansucontroller',  'thongtinnhansu',          'phuluchopdong',  N'Phụ lục hợp đồng lao động',      N'Quản lý nhân sự', N'02. Thông tin nhân sự',     3, 0),
 ('luong_tongthunhapcontroller',            'payrollcontroller',         'luong',                   'tongthunhap',    N'Chấm công – Thu nhập',           N'Quản lý nhân sự', N'04. Lương – Phụ cấp',       0, 0),
 ('khenthuongkyluatcontroller',             'thongtinnhansucontroller',  'khenthuongkyluat',        'index',          N'Khen thưởng – Kỷ luật',          N'Quản lý nhân sự', N'05. Khen thưởng – Kỷ luật', 1, 0),
 ('quyetdinhdaotaoboiduongcontroller',      'thongtinnhansucontroller',  'quyetdinhdaotaoboiduong', 'index',          N'Quyết định đào tạo – bồi dưỡng', N'Quản lý nhân sự', N'05. Khen thưởng – Kỷ luật', 2, 0),
 ('baocaonhansucongvieccontroller',         'thongkesogiocongcontroller','baocaonhansucongviec',    'index',          N'Báo cáo nhân sự – công việc',    N'Quản lý nhân sự', N'06. Báo cáo – Thống kê',    4, 0),
 ('thongkecongviecotcontroller',            'thongkesogiocongcontroller','thongkecongviecot',       'index',          N'Thống kê làm thêm giờ (OT)',     N'Quản lý nhân sự', N'06. Báo cáo – Thống kê',    5, 0);

-- nhóm menu đích (theo tên nhóm cha + nhóm con)
DECLARE @nhom TABLE (Moi varchar(100), NhomQuyenId uniqueidentifier, SortGoc int);
INSERT INTO @nhom
SELECT d.Moi, c.Id, ISNULL((SELECT MAX(m.Sort) FROM dbo.SYS_MENU m WHERE m.NhomQuyenId = c.Id AND m.ControllerName NOT IN (SELECT Moi FROM @ds)), 0)
FROM @ds d
JOIN dbo.PHANQUYEN_NHOMQUYEN p ON p.TenGoi = d.NhomCha AND p.ParentId IS NULL
JOIN dbo.PHANQUYEN_NHOMQUYEN c ON c.ParentId = p.Id AND c.TenGoi = d.Nhom;

-- 1. SYS_MENU: thêm mục chưa có; mục đã có (DEV) chỉ chuyển đúng nhóm + bật
INSERT INTO dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
SELECT d.Moi, d.Controller, d.Action, d.TenGoi, n.NhomQuyenId, n.SortGoc + d.ThuTu,
       1, CASE WHEN d.ChiXemSua = 1 THEN 0 ELSE 1 END, 1, CASE WHEN d.ChiXemSua = 1 THEN 0 ELSE 1 END, 0, 1, 1, 1
FROM @ds d JOIN @nhom n ON n.Moi = d.Moi
WHERE NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU x WHERE x.ControllerName = d.Moi);

UPDATE m SET NhomQuyenId = n.NhomQuyenId, IsActived = 1, IsShowMenu = 1
FROM dbo.SYS_MENU m JOIN @ds d ON d.Moi = m.ControllerName JOIN @nhom n ON n.Moi = d.Moi
WHERE m.NhomQuyenId <> n.NhomQuyenId OR ISNULL(m.IsActived, 0) = 0 OR ISNULL(m.IsShowMenu, 0) = 0;

-- 2. PHANQUYEN: vai trò chưa có dòng → nhận y như màn gốc (Vị trí việc làm: chỉ Xem + Cập nhật như script gốc của nhidh)
INSERT INTO dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), q.VaiTroId, d.Moi, q.IsXem,
       CASE WHEN d.ChiXemSua = 1 THEN 0 ELSE q.IsThem END, q.IsCapNhat,
       CASE WHEN d.ChiXemSua = 1 THEN 0 ELSE q.IsXoa END,
       CASE WHEN d.ChiXemSua = 1 THEN 0 ELSE q.IsDuyet END,
       CASE WHEN d.ChiXemSua = 1 THEN 0 ELSE q.IsThongKe END
FROM @ds d JOIN @nhom n ON n.Moi = d.Moi
JOIN dbo.PHANQUYEN q ON q.ControllerName = d.Goc
WHERE NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.ControllerName = d.Moi AND x.VaiTroId = q.VaiTroId);

COMMIT;

SELECT d.Moi, d.TenGoi, d.Nhom,
       SoMenu = (SELECT COUNT(*) FROM dbo.SYS_MENU m WHERE m.ControllerName = d.Moi AND m.IsActived = 1),
       VaiTroXem = (SELECT COUNT(*) FROM dbo.PHANQUYEN p WHERE p.ControllerName = d.Moi AND p.IsXem = 1),
       VaiTroGoc = (SELECT COUNT(*) FROM dbo.PHANQUYEN p WHERE p.ControllerName = d.Goc AND p.IsXem = 1),
       hienltt = dbo.fn_HT_QuyenHieuLuc_Ma('hienltt', d.Moi)
FROM @ds d;

/* ===== PHỤC HỒI (bỏ các mục thêm; màn gốc không đổi) — DEV: 5 dòng SYS_MENU cũ có từ 06/12, chỉ xoá 3 dòng tên riêng =====
DELETE FROM dbo.PHANQUYEN WHERE ControllerName IN ('thongtinnhansu_khaibaotochuccontroller','vitrivieclamcontroller','thongtinnhansu_phuluchopdongcontroller','luong_tongthunhapcontroller',
       'khenthuongkyluatcontroller','quyetdinhdaotaoboiduongcontroller','baocaonhansucongvieccontroller','thongkecongviecotcontroller');
DELETE FROM dbo.SYS_MENU  WHERE ControllerName IN ('thongtinnhansu_khaibaotochuccontroller','vitrivieclamcontroller','thongtinnhansu_phuluchopdongcontroller','luong_tongthunhapcontroller',
       'khenthuongkyluatcontroller','quyetdinhdaotaoboiduongcontroller','baocaonhansucongvieccontroller','thongkecongviecotcontroller');
*/
