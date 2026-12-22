/* =====================================================================================================================
   hienltt: MỞ LẠI nhóm «Quản lý dự án» (11/12/2026 khuya) — chủ dự án gửi hình nhóm Quản lý dự án 5 mục
   (Tổng quan · Thông tin dự án · Cơ hội & Báo giá · Kho lưu trữ hồ sơ · Báo cáo & Thống kê): «thêm vào những chức năng này».
   Hoàn tác phần chặn của quyen_hienltt_menu_hinh_11-12.sql CHỈ cho 16 chức năng thuộc nhóm Quản lý dự án (SYS_MENU):
     dòng HT_QUYEN_RIENG do 'claude:hienltt-menu-hinh' ghi → có trong sao lưu _bk_QUYENRIENG_hienlttmenuhinh_20261211 thì trả lại giá trị cũ,
     không có thì xoá (về quyền theo vai trò / nhóm như trước). Không tạo quyền mới. Idempotent.
   Sao lưu trước khi chạy: _bk_QUYENRIENG_hienlttmoqlda_20261211 (khối phục hồi cuối tệp).
   Đã chạy: DEV ✓ 11/12 khuya · PROD ✓ 11/12 khuya (16/16 chức năng mã hiệu lực 63; menu PROD 5 nhóm: Việc · Dự án 13 mục · CC–SL · NS · TC)
   ===================================================================================================================== */
SET NOCOUNT ON;
DECLARE @Id uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'hienltt' AND ISNULL(IsDeleted, 0) = 0);
IF @Id IS NULL THROW 50001, N'Không thấy tài khoản hienltt', 1;

IF OBJECT_ID('dbo._bk_QUYENRIENG_hienlttmoqlda_20261211') IS NULL
    SELECT * INTO dbo._bk_QUYENRIENG_hienlttmoqlda_20261211 FROM dbo.HT_QUYEN_RIENG WHERE TaiKhoanId = @Id;

DECLARE @ds TABLE (ControllerName varchar(256) PRIMARY KEY);
INSERT @ds VALUES ('dashboardduancontroller'),('cayduancontroller'),('quanlyduancontroller'),('theodoiduancontroller'),('tiendoduancontroller'),
 ('quanlyduan_quahancontroller'),('kehoachcontroller'),('quanlyduan_cohoicontroller'),('chudautucontroller'),('hosoduancontroller'),('hosomaucontroller'),
 ('quanlyduan_baocaothongkecontroller'),('thongkesogiocongtheoduancontroller'),('sogiocongnhanviensovoiduancontroller'),('thongkevieccontroller'),
 ('thongkebaocaocongvieccanhancontroller');

IF OBJECT_ID('dbo._bk_QUYENRIENG_hienlttmenuhinh_20261211') IS NOT NULL
BEGIN
    UPDATE R SET R.MaBo = B.MaBo, R.MaThem = B.MaThem, R.NguoiSua = B.NguoiSua
    FROM dbo.HT_QUYEN_RIENG R JOIN @ds D ON D.ControllerName = R.ControllerName
    JOIN dbo._bk_QUYENRIENG_hienlttmenuhinh_20261211 B ON B.TaiKhoanId = R.TaiKhoanId AND B.ControllerName = R.ControllerName
    WHERE R.TaiKhoanId = @Id AND R.NguoiSua = 'claude:hienltt-menu-hinh';

    DELETE R FROM dbo.HT_QUYEN_RIENG R JOIN @ds D ON D.ControllerName = R.ControllerName
    WHERE R.TaiKhoanId = @Id AND R.NguoiSua = 'claude:hienltt-menu-hinh'
      AND NOT EXISTS (SELECT 1 FROM dbo._bk_QUYENRIENG_hienlttmenuhinh_20261211 B WHERE B.TaiKhoanId = R.TaiKhoanId AND B.ControllerName = R.ControllerName);
END

SELECT D.ControllerName, dbo.fn_HT_QuyenHieuLuc_Ma('hienltt', D.ControllerName) MaHieuLuc FROM @ds D ORDER BY 1;
GO
/* ---- PHỤC HỒI (chặn lại như trước khi chạy tệp này) ----
DECLARE @Id uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'hienltt' AND ISNULL(IsDeleted, 0) = 0);
DELETE FROM dbo.HT_QUYEN_RIENG WHERE TaiKhoanId = @Id;
INSERT dbo.HT_QUYEN_RIENG SELECT * FROM dbo._bk_QUYENRIENG_hienlttmoqlda_20261211;
*/
