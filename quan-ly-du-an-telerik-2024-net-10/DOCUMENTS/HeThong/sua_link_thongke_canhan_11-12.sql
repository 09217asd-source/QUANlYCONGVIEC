/* sua_link_thongke_canhan_11-12.sql — chủ dự án 11/12 khuya «thongkebaocaocongvieccanhan sửa thành thongkebaocaocongvieccanhan»:
   dòng menu «Thông kê số giờ công việc cá nhân» (ControllerName thongkebaocaocongvieccanhan) có Controller sai = 'thongkebaocaocongvieccanhancontroller'
   → link /thongkebaocaocongvieccanhancontroller 404. Sửa Controller = 'thongkebaocaocongvieccanhan' (→ /ThongKeBaoCaoCongViecCaNhan/Index, đã thử 200).
   Chỉ đổi 1 ô. Sao lưu _bk_SYS_MENU_linkcanhan_20261211. Phục hồi: khối cuối. ĐÃ CHẠY: DEV + PROD ✓ 11/12 khuya */
IF OBJECT_ID('dbo._bk_SYS_MENU_linkcanhan_20261211') IS NULL
    SELECT * INTO dbo._bk_SYS_MENU_linkcanhan_20261211 FROM dbo.SYS_MENU WHERE ControllerName = 'thongkebaocaocongvieccanhan';
UPDATE dbo.SYS_MENU SET Controller = 'thongkebaocaocongvieccanhan'
WHERE ControllerName = 'thongkebaocaocongvieccanhan' AND Controller = 'thongkebaocaocongvieccanhancontroller';
GO
/* ---- PHỤC HỒI ----
UPDATE m SET m.Controller = b.Controller FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_linkcanhan_20261211 b ON b.ControllerName = m.ControllerName;
*/
