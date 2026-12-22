/* baocaothongke_duan_vao_tkbc_11-12.sql — chủ dự án 11/12 khuya: «bỏ chức năng Báo cáo & Thống kê (BaoCaoThongKe) khỏi menu,
   nếu có thì đưa vào Thống kê - Báo cáo, không có thì bỏ».
   Màn /QuanLyDuAn/BaoCaoThongKe CÓ (view Views/DuAn/QuanLyDuAn/BaoCaoThongKe.cshtml; lỗi «view not found» là bản FE cũ trước khi sửa đường dẫn
   view 11/12 — hết sau deploy FE). Nên: FE bỏ mục viết cứng ở gốc menu (LeftMenu/Default.cshtml) + dòng SYS_MENU
   quanlyduan_baocaothongkecontroller chuyển từ «05. Báo cáo & Thống kê» (QLDA; DEV: Quản lý Việc) sang nhóm gốc «Thống kê - Báo cáo», Sort 13.
   CHỈ SYS_MENU, KHÔNG đụng PHANQUYEN. Idempotent. Sao lưu _bk_SYS_MENU_bctkduan_20261211. Phục hồi: khối cuối.
   ĐÃ CHẠY: DEV ✓ 11/12 khuya · PROD ✓ 11/12 khuya (chủ dự án «Chạy PROD», 1 dòng) */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @nhom uniqueidentifier = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE TenGoi = N'Thống kê - Báo cáo' AND ParentId IS NULL);
IF @nhom IS NULL THROW 51000, N'Không thấy nhóm gốc «Thống kê - Báo cáo»', 1;
IF OBJECT_ID('dbo._bk_SYS_MENU_bctkduan_20261211') IS NULL
    SELECT ControllerName, NhomQuyenId, Sort, IsShowMenu, NgaySaoLuu = GETDATE()
    INTO dbo._bk_SYS_MENU_bctkduan_20261211 FROM dbo.SYS_MENU WHERE ControllerName = 'quanlyduan_baocaothongkecontroller';
UPDATE dbo.SYS_MENU SET NhomQuyenId = @nhom, Sort = 13, IsShowMenu = 1
WHERE ControllerName = 'quanlyduan_baocaothongkecontroller' AND IsActived = 1
  AND (NhomQuyenId <> @nhom OR Sort <> 13 OR IsShowMenu = 0);
SELECT SoDong = @@ROWCOUNT;
GO
/* ---- PHỤC HỒI ----
UPDATE m SET m.NhomQuyenId = b.NhomQuyenId, m.Sort = b.Sort, m.IsShowMenu = b.IsShowMenu
FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_bctkduan_20261211 b ON b.ControllerName = m.ControllerName;
*/
