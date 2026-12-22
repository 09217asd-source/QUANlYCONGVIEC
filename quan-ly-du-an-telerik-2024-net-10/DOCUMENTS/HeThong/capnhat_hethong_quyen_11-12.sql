/* 11/12/2026 — Chức năng «Cập nhật & Phục hồi hệ thống» vào NHÓM QUYỀN HỆ THỐNG (chủ dự án: «tích hợp việc cập nhật này trong nhóm quyền
   hệ thống và admin là quyền mặc định»).
   - SYS_MENU: 'cauhinhhethong_capnhathethongcontroller' (Controller cauhinhhethong / Action capnhathethong), cùng nhóm quyền với
     «Cấu hình hệ thống» (cauhinhhethongcontroller), đứng ngay sau nó → hiện ở menu Hệ thống + có dòng trong màn Phân quyền.
   - Cờ quyền: Xem (xem trạng thái / lịch sử / nhật ký) · Thêm (tải gói / tệp lên) · Cập nhật (cài đặt / rollback / sửa chữa). Không Xoá/Duyệt/Thống kê.
   - KHÔNG thêm dòng PHANQUYEN nào → mặc định chỉ admin (admin bỏ qua kiểm quyền; BE còn tài khoản CapNhat:TaiKhoanQuanTri).
     Người khác: admin cấp ở Phân quyền như mọi chức năng. Code: BE/Helper/CapNhat/CapNhatApi.cs (MA_CHUC_NANG),
     FE/Controllers/HETHONG/CauHinhHeThongController.CapNhat.cs (MA_CAP_NHAT).
   Chạy lại được nhiều lần. Đã chạy: DEV 11/12/2026 + PROD 11/12/2026 (chủ dự án «Chạy PROD»; kiểm lại 2 bên: cùng nhóm Cấu hình hệ thống, Sort 2, X/T/CN, 0 dòng PHANQUYEN). */
SET NOCOUNT ON;

INSERT INTO dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
SELECT 'cauhinhhethong_capnhathethongcontroller', 'cauhinhhethong', 'capnhathethong', N'Cập nhật & Phục hồi hệ thống',
       g.NhomQuyenId, ISNULL(g.Sort, 0) + 1, 1, 1, 1, 0, 0, 0, 1, 1
FROM dbo.SYS_MENU g
WHERE g.ControllerName = 'cauhinhhethongcontroller'
  AND NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU x WHERE x.ControllerName = 'cauhinhhethong_capnhathethongcontroller');

SELECT m.ControllerName, m.TenGoi, m.NhomQuyenId, m.Sort, m.CoXem, m.CoThem, m.CoCapNhat, m.CoXoa,
       g.TenGoi AS CungNhomVoi,
       (SELECT COUNT(*) FROM dbo.PHANQUYEN p WHERE p.ControllerName = m.ControllerName) AS SoDongPhanQuyen
FROM dbo.SYS_MENU m
LEFT JOIN dbo.SYS_MENU g ON g.ControllerName = 'cauhinhhethongcontroller'
WHERE m.ControllerName = 'cauhinhhethong_capnhathethongcontroller';

/* ===== PHỤC HỒI (bỏ chức năng — chỉ còn admin / CapNhat:TaiKhoanQuanTri dùng được) =====
DELETE FROM dbo.PHANQUYEN WHERE ControllerName = 'cauhinhhethong_capnhathethongcontroller';
DELETE FROM dbo.HT_QUYEN_RIENG WHERE ControllerName = 'cauhinhhethong_capnhathethongcontroller';
DELETE FROM dbo.SYS_MENU  WHERE ControllerName = 'cauhinhhethong_capnhathethongcontroller';
*/
