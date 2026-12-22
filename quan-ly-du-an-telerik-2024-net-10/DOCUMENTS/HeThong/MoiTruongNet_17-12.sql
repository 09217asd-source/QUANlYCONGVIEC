/* 17/12/2026 — Chức năng «Môi trường .NET» (chỉ đọc, chuẩn bị nâng cấp .NET 10) trong NHÓM QUYỀN HỆ THỐNG, ngay sau «Kho lưu trữ & Hiệu năng máy chủ».
   SYS_MENU 'cauhinhhethong_moitruongnetcontroller' (cờ Xem); quyền mặc định vai trò «Admin · Toàn quyền» (ADMIN_TOANQUYEN); code còn cho admin / CapNhat:TaiKhoanQuanTri.
   CEO / người khác: admin cấp ở Phân quyền (không viết cứng). Code: BE/Helper/LuuTru/MoiTruongNetApi.cs, FE CauHinhHeThongController.MoiTruong.cs, wwwroot/js/sb-moitruongnet.js.
   Chạy lại được nhiều lần. Đã chạy DEV 17/12/2026. PROD chưa (chờ «chạy PROD»). */
SET NOCOUNT ON;

INSERT INTO dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
SELECT 'cauhinhhethong_moitruongnetcontroller', 'cauhinhhethong', 'moitruongnet', N'Môi trường .NET',
       g.NhomQuyenId, ISNULL(c.Sort, ISNULL(g.Sort, 0) + 1) + 1, 1, 0, 0, 0, 0, 0, 1, 1
FROM dbo.SYS_MENU g
LEFT JOIN dbo.SYS_MENU c ON c.ControllerName = 'cauhinhhethong_kholuutrucontroller'
WHERE g.ControllerName = 'cauhinhhethongcontroller'
  AND NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU x WHERE x.ControllerName = 'cauhinhhethong_moitruongnetcontroller');

INSERT dbo.PHANQUYEN (VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT V.Id, 'cauhinhhethong_moitruongnetcontroller', 1, 1, 1, 1, 1, 1
FROM dbo.VAITRO V
WHERE V.Ma = 'ADMIN_TOANQUYEN'
  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN P WHERE P.VaiTroId = V.Id AND P.ControllerName = 'cauhinhhethong_moitruongnetcontroller');

SELECT m.ControllerName, m.TenGoi, m.NhomQuyenId, m.Sort, m.CoXem, m.IsShowMenu,
       (SELECT COUNT(*) FROM dbo.PHANQUYEN p WHERE p.ControllerName = m.ControllerName) AS SoDongPhanQuyen
FROM dbo.SYS_MENU m WHERE m.ControllerName = 'cauhinhhethong_moitruongnetcontroller';

/* ===== PHỤC HỒI =====
DELETE FROM dbo.PHANQUYEN WHERE ControllerName = 'cauhinhhethong_moitruongnetcontroller';
DELETE FROM dbo.HT_QUYEN_RIENG WHERE ControllerName = 'cauhinhhethong_moitruongnetcontroller';
DELETE FROM dbo.SYS_MENU  WHERE ControllerName = 'cauhinhhethong_moitruongnetcontroller';
*/
