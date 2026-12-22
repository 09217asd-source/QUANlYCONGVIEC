/* 12/12/2026 — chủ dự án: «sửa chức năng Việc của tôi trong nhóm Quản lý việc: thay link xulycongviec thành quanlycongviec?module=phanViec trên PROD».
   Menu dựng href bằng Url.Action(Action, Controller) → không chứa được «?module=…»; /QuanLyCongViec/Index mặc định mở module phanViec
   (Views/DuAn/QuanLyCongViec/Index.cshtml) nên đổi Controller/Action = quanlycongviec/index. Giữ ControllerName (khoá quyền) xulycongvieccontroller.
   Chạy DEV + PROD 12/12. Sao lưu _bk_SYS_MENU_viecuatoi_20261212.
   PHỤC HỒI: UPDATE dbo.SYS_MENU SET Controller='xulycongviec', Action='index' WHERE ControllerName='xulycongvieccontroller';
*/
IF OBJECT_ID('dbo._bk_SYS_MENU_viecuatoi_20261212') IS NULL
    SELECT * INTO dbo._bk_SYS_MENU_viecuatoi_20261212 FROM dbo.SYS_MENU WHERE ControllerName='xulycongvieccontroller';
GO
UPDATE dbo.SYS_MENU SET Controller='quanlycongviec', Action='index'
WHERE ControllerName='xulycongvieccontroller' AND Controller='xulycongviec';
GO
