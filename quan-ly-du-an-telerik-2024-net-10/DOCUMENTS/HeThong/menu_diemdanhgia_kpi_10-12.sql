/* 10/12/2026 — đưa «Điểm đánh giá & KPI» (/ThongTinNhanSu/DiemDanhGia) và «Quy chế lương – thưởng & KPI» (/ThongTinNhanSu/QuyCheKPI) vào menu trái, nhóm Nhân sự
   (chủ dự án «Làm cả A, B, C»). Theo mẫu menu_trang_moi_07-12.sql: dòng SYS_MENU riêng '<controller>_<action>controller', cùng nhóm màn gốc
   Thông tin nhân sự, quyền thấy menu = quyền màn gốc (không tạo quyền mới). Chạy lại được nhiều lần.
   Đã chạy: DEV 10/12/2026 + PROD 10/12/2026 (chủ dự án «Có, chạy PROD»). */
SET NOCOUNT ON;
DECLARE @ds TABLE (Moi varchar(100), Goc varchar(100), Controller varchar(100), Action varchar(100), TenGoi nvarchar(200), ThuTu int);
INSERT INTO @ds VALUES
 ('thongtinnhansu_diemdanhgiacontroller', 'thongtinnhansucontroller', 'thongtinnhansu', 'diemdanhgia', N'Điểm đánh giá & KPI',            2),
 ('thongtinnhansu_quychekpicontroller',   'thongtinnhansucontroller', 'thongtinnhansu', 'quychekpi',   N'Quy chế lương – thưởng & KPI',   3);

INSERT INTO dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
SELECT d.Moi, d.Controller, d.Action, d.TenGoi, g.NhomQuyenId, ISNULL(g.Sort, 0) + d.ThuTu, 1, 0, 0, 0, 0, 0, 1, 1
FROM @ds d JOIN dbo.SYS_MENU g ON g.ControllerName = d.Goc
WHERE NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU x WHERE x.ControllerName = d.Moi);

INSERT INTO dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), q.VaiTroId, d.Moi, q.IsXem, 0, 0, 0, 0, 0
FROM @ds d JOIN dbo.PHANQUYEN q ON q.ControllerName = d.Goc
WHERE NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.ControllerName = d.Moi AND x.VaiTroId = q.VaiTroId);

SELECT d.Moi, d.TenGoi,
       (SELECT COUNT(*) FROM dbo.SYS_MENU m WHERE m.ControllerName = d.Moi) SoMenu,
       (SELECT COUNT(*) FROM dbo.PHANQUYEN p WHERE p.ControllerName = d.Moi AND p.IsXem = 1) SoVaiTroThay,
       (SELECT COUNT(*) FROM dbo.PHANQUYEN p WHERE p.ControllerName = d.Goc AND p.IsXem = 1) SoVaiTroGoc
FROM @ds d;

/* ===== PHỤC HỒI =====
DELETE FROM dbo.PHANQUYEN WHERE ControllerName IN ('thongtinnhansu_diemdanhgiacontroller','thongtinnhansu_quychekpicontroller');
DELETE FROM dbo.SYS_MENU  WHERE ControllerName IN ('thongtinnhansu_diemdanhgiacontroller','thongtinnhansu_quychekpicontroller');
*/
