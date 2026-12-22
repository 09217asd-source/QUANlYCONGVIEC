/* an_3link_hong_thongke_baocao_11-12.sql — chủ dự án 11/12 khuya «Ẩn 3 link»: nhóm gốc «Thống kê - Báo cáo» có 3 link không có trang riêng
     · Thống kê báo cáo công việc tháng (/thongkebaocaocongviec → 500) · Báo Cáo Công Tác (/baocaocongtac → 404, nằm trong popup Lịch công tác)
     · Báo cáo kiểm thử - Phạm vi kiểm thử (/baocaokiemthu_phamvikiemthucontroller → 404, chỉ API cho popup dự án)
   → SYS_MENU.IsShowMenu = 0 (như trước phuchoi_thongke_baocao_hienltt_11-12.sql). Quyền không đổi.
   Sao lưu _bk_SYS_MENU_an3link_20261211. Phục hồi: khối cuối. ĐÃ CHẠY: DEV + PROD ✓ 11/12 khuya */
DECLARE @nhom uniqueidentifier = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE TenGoi = N'Thống kê - Báo cáo' AND ParentId IS NULL);
IF OBJECT_ID('dbo._bk_SYS_MENU_an3link_20261211') IS NULL
    SELECT * INTO dbo._bk_SYS_MENU_an3link_20261211 FROM dbo.SYS_MENU
    WHERE NhomQuyenId = @nhom AND ControllerName IN ('thongkebaocaocongvieccontroller', 'baocaocongtaccontroller', 'baocaokiemthu_phamvikiemthucontroller');
UPDATE dbo.SYS_MENU SET IsShowMenu = 0
WHERE NhomQuyenId = @nhom AND ControllerName IN ('thongkebaocaocongvieccontroller', 'baocaocongtaccontroller', 'baocaokiemthu_phamvikiemthucontroller');
GO
/* ---- PHỤC HỒI ----
UPDATE m SET m.IsShowMenu = b.IsShowMenu FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_an3link_20261211 b ON b.ControllerName = m.ControllerName AND b.NhomQuyenId = m.NhomQuyenId;
*/
