/* 15/12/2026 — Chức năng «Kho lưu trữ & Hiệu năng máy chủ» (Đợt 1 chỉ đọc) vào NHÓM QUYỀN HỆ THỐNG, cạnh «Cập nhật & Phục hồi».
   Thiết kế: DOCUMENTS/HeThong/ThietKe_LuuTru_DiDong_GiamSatMayChu_15-12.md
   - SYS_MENU 'cauhinhhethong_kholuutrucontroller' (Controller cauhinhhethong / Action kholuutru), cùng NhomQuyenId với cauhinhhethongcontroller.
   - Chỉ cờ Xem (Đợt 2+ sẽ bật thêm Thêm = đóng gói, Cập nhật = gắn/gỡ tra cứu, Xoá = dọn máy chủ — script riêng khi chủ dự án duyệt).
   - Menu: nằm trong nhóm «04. Cấu hình hệ thống» (Quản trị hệ thống) theo NhomQuyenId, ngay sau «Cập nhật & Phục hồi»; icon fa-server (sb-menu-bocuc.js).
   - Quyền mặc định admin (chủ dự án 15/12 «phân quyền mặc định cho admin»): dòng PHANQUYEN Xem cho vai trò «Admin · Toàn quyền» (Ma ADMIN_TOANQUYEN —
     nhóm cộng dồn của admin; trên PROD hieutc cũng thuộc nhóm này từ 13/12). Code vẫn cho admin / CapNhat:TaiKhoanQuanTri mặc định. Người khác admin cấp ở Phân quyền.
   Code: BE/Helper/LuuTru/KhoLuuTruApi.cs, FE/Controllers/HETHONG/CauHinhHeThongController.KhoLuuTru.cs.
   Chạy lại được nhiều lần. Đã chạy: DEV 15/12/2026 (bản 2 có quyền admin). PROD 15/12/2026 (chủ dự án «Chạy PROD»: nhóm Cấu hình hệ thống, Sort 3, 1 dòng quyền, nhóm admin = admin, hieutc). */
SET NOCOUNT ON;

INSERT INTO dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
SELECT 'cauhinhhethong_kholuutrucontroller', 'cauhinhhethong', 'kholuutru', N'Kho lưu trữ & Hiệu năng máy chủ',
       g.NhomQuyenId, ISNULL(c.Sort, ISNULL(g.Sort, 0) + 1) + 1, 1, 0, 0, 0, 0, 0, 1, 1
FROM dbo.SYS_MENU g
LEFT JOIN dbo.SYS_MENU c ON c.ControllerName = 'cauhinhhethong_capnhathethongcontroller'
WHERE g.ControllerName = 'cauhinhhethongcontroller'
  AND NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU x WHERE x.ControllerName = 'cauhinhhethong_kholuutrucontroller');

-- quyền mặc định: vai trò «Admin · Toàn quyền» (chỉ Xem — chức năng chỉ có cờ Xem)
INSERT dbo.PHANQUYEN (VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT V.Id, 'cauhinhhethong_kholuutrucontroller', 1, 1, 1, 1, 1, 1
FROM dbo.VAITRO V
WHERE V.Ma = 'ADMIN_TOANQUYEN'
  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN P WHERE P.VaiTroId = V.Id AND P.ControllerName = 'cauhinhhethong_kholuutrucontroller');

SELECT m.ControllerName, m.TenGoi, m.NhomQuyenId, m.Sort, m.CoXem, m.CoThem, m.CoCapNhat, m.CoXoa, m.IsShowMenu,
       (SELECT COUNT(*) FROM dbo.PHANQUYEN p WHERE p.ControllerName = m.ControllerName) AS SoDongPhanQuyen,
       (SELECT STRING_AGG(t.UserName, ',') FROM dbo.HT_TAIKHOAN_NHOMQUYEN n JOIN dbo.VAITRO v ON v.Id = n.VaiTroId AND v.Ma = 'ADMIN_TOANQUYEN' JOIN dbo.TAIKHOAN t ON t.Id = n.TaiKhoanId) AS NhomAdminGom
FROM dbo.SYS_MENU m WHERE m.ControllerName = 'cauhinhhethong_kholuutrucontroller';

/* ===== PHỤC HỒI =====
DELETE FROM dbo.PHANQUYEN WHERE ControllerName = 'cauhinhhethong_kholuutrucontroller';
DELETE FROM dbo.HT_QUYEN_RIENG WHERE ControllerName = 'cauhinhhethong_kholuutrucontroller';
DELETE FROM dbo.SYS_MENU  WHERE ControllerName = 'cauhinhhethong_kholuutrucontroller';
*/
