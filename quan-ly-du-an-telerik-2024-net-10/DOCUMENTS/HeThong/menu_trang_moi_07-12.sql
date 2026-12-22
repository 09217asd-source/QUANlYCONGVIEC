/* 07/12/2026 — đưa 6 màn mới (xây 05–06/12) vào menu trái.
   Menu trái (sb-khung.js) chỉ dựng từ SYS_MENU đã lọc quyền → màn chưa có dòng SYS_MENU thì không hiện ở menu.
   Theo mẫu phase20_menu_cohoi_baogia.sql:
   - SYS_MENU: ControllerName là khoá chính → tên riêng '<controller>_<action>controller' (chỉ để hiện menu),
     cùng nhóm với màn gốc cùng controller, đứng ngay sau nó.
   - PHANQUYEN: mỗi vai trò nhận quyền y như màn gốc → ai vào được màn (quyền thật xét theo controller gốc) thì thấy menu.
   Không tạo quyền mới. Chạy lại được nhiều lần (không tạo trùng).
   Đã chạy: DEV 07/12/2026 + PROD 07/12/2026 (chủ dự án «Chạy lên PROD»; PROD số vai trò thấy menu = màn gốc: 3/12/12/5/5/19). */
SET NOCOUNT ON;
DECLARE @ds TABLE (Moi varchar(100), Goc varchar(100), Controller varchar(100), Action varchar(100), TenGoi nvarchar(200), ThuTu int);
INSERT INTO @ds VALUES
 ('nhatky_theodoisudungcontroller',          'nhatkycontroller',         'nhatky',         'theodoisudung',  N'Theo dõi sử dụng',            1),
 ('thongtintaisan_giaonhanxecontroller',     'thongtintaisancontroller', 'thongtintaisan', 'giaonhanxe',     N'Giao nhận xe',                1),
 ('thongtintaisan_muagiaocontroller',        'thongtintaisancontroller', 'thongtintaisan', 'muagiao',        N'Mua & giao thiết bị',         2),
 ('quanlythu_theodoithucontroller',          'quanlythucontroller',      'quanlythu',      'theodoithu',     N'Theo dõi thu',                1),
 ('thongtinnhansu_tongquannhansucontroller', 'thongtinnhansucontroller', 'thongtinnhansu', 'tongquannhansu', N'Tổng quan nhân sự theo tháng', 1),
 ('quanlycongviec_vieccuoithangcontroller',  'quanlycongvieccontroller', 'quanlycongviec', 'vieccuoithang',  N'Việc chốt cuối tháng',        1);

INSERT INTO dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
SELECT d.Moi, d.Controller, d.Action, d.TenGoi, g.NhomQuyenId, ISNULL(g.Sort, 0) + d.ThuTu, 1, 1, 1, 1, 0, 0, 1, 1
FROM @ds d JOIN dbo.SYS_MENU g ON g.ControllerName = d.Goc
WHERE NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU x WHERE x.ControllerName = d.Moi);

INSERT INTO dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), q.VaiTroId, d.Moi, q.IsXem, q.IsThem, q.IsCapNhat, q.IsXoa, q.IsDuyet, q.IsThongKe
FROM @ds d JOIN dbo.PHANQUYEN q ON q.ControllerName = d.Goc
WHERE NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.ControllerName = d.Moi AND x.VaiTroId = q.VaiTroId);

SELECT d.Moi, d.TenGoi,
       (SELECT COUNT(*) FROM dbo.SYS_MENU m WHERE m.ControllerName = d.Moi) SoMenu,
       (SELECT COUNT(*) FROM dbo.PHANQUYEN p WHERE p.ControllerName = d.Moi AND p.IsXem = 1) SoVaiTroThay,
       (SELECT COUNT(*) FROM dbo.PHANQUYEN p WHERE p.ControllerName = d.Goc AND p.IsXem = 1) SoVaiTroGoc
FROM @ds d;

/* ===== PHỤC HỒI (bỏ 6 mục menu, không đụng màn gốc) =====
DELETE FROM dbo.PHANQUYEN WHERE ControllerName IN ('nhatky_theodoisudungcontroller','thongtintaisan_giaonhanxecontroller','thongtintaisan_muagiaocontroller','quanlythu_theodoithucontroller','thongtinnhansu_tongquannhansucontroller','quanlycongviec_vieccuoithangcontroller');
DELETE FROM dbo.SYS_MENU  WHERE ControllerName IN ('nhatky_theodoisudungcontroller','thongtintaisan_giaonhanxecontroller','thongtintaisan_muagiaocontroller','quanlythu_theodoithucontroller','thongtinnhansu_tongquannhansucontroller','quanlycongviec_vieccuoithangcontroller');
*/
