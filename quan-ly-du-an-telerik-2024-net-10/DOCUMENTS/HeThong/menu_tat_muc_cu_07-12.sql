/* 07/12/2026 — TẮT MỤC MENU CŨ không còn dùng (chủ dự án «hãy tắt các menu cũ đó»).
   Rà kỹ: phần lớn mục ẨN (IsShowMenu=0) trong SYS_MENU là chỗ giữ quyền cho chức năng trong popup (phản hồi công việc, việc lỗi,
   thành phần tham gia, người duyệt lương, biên bản dự án…) — sp_TaiKhoan_LayDanhSachPhanQuyenTheoUser… lọc theo IsActived nên tắt sẽ MẤT QUYỀN → GIỮ.
   Chỉ tắt 3 mục không có controller BE lẫn màn FE: congtac_phuongtien (2 dòng trùng «Quản Lý Xe Công Ty»), dangkycongtac_thanhphancontroller.
   Không xoá dòng nào (PHANQUYEN giữ nguyên) → bật lại bằng khối phục hồi.
   Đã chạy: DEV 07/12/2026 ✓ (3 dòng IsActived=0) · PROD 07/12/2026 ✓ (chủ dự án «Chạy PROD»; 3 dòng IsActived=0, PHANQUYEN giữ)
*/
SET NOCOUNT ON;
UPDATE dbo.SYS_MENU SET IsActived = 0
WHERE ControllerName IN ('congtac_phuongtien', 'congtac_phuongtiencontroller', 'dangkycongtac_thanhphancontroller') AND IsActived = 1;
SELECT ControllerName, TenGoi, IsActived, IsShowMenu FROM dbo.SYS_MENU
WHERE ControllerName IN ('congtac_phuongtien', 'congtac_phuongtiencontroller', 'dangkycongtac_thanhphancontroller');

/* ===== PHỤC HỒI =====
UPDATE dbo.SYS_MENU SET IsActived = 1 WHERE ControllerName IN ('congtac_phuongtien', 'congtac_phuongtiencontroller', 'dangkycongtac_thanhphancontroller');
*/
