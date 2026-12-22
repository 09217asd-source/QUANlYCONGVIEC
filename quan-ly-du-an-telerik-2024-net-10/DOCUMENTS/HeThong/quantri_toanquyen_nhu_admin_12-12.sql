/* ============================================================================
   «Hệ thống · Toàn quyền như admin» = chức năng SYS_MENU (12/12/2026 tối)
   Chủ dự án: «hieutc cho quyền admin luôn» → «Có, sửa code» (cả đặc quyền trước viết cứng theo tên tài khoản «admin»).
   Trước: code / SQL so tên 'admin' (toàn quyền mọi màn, ghi phân quyền ở /VaiTro, sửa nhóm quyền, cấu hình đơn vị, giao việc toàn công ty…).
   Sau : thêm chức năng ẩn `hethong_toanquyencontroller` (nhóm «02. Tài khoản – Phân quyền», chỉ Xem), cấp cho vai trò «Quản trị»
         (vai trò chính của admin; hieutc có vai trò này làm nhóm cộng dồn từ hieutc_quyen_quantri_12-12.sql). Ai được admin bật chức năng này
         ở /VaiTro/Index = toàn quyền như admin. Tài khoản tên «admin» vẫn luôn toàn quyền (dự phòng, không phụ thuộc dữ liệu).
   Hàm dbo.fn_HT_LaQuanTriHeThong(@UserName): 1 = admin hoặc có Xem chức năng trên (quyền hiệu lực fn_HT_QuyenHieuLuc_Ma, hạn chế riêng thắng).
   31 thủ tục / hàm đổi «= 'admin'» → hàm này: tệp sinh `quantri_toanquyen_sp_<DEV|PROD>_12-12.sql` (quantri_toanquyen_sinh.py, chạy SAU tệp này).
   GIỮ so tên 'admin' ở chỗ không phải đặc quyền: loại admin khỏi bảng lương / KPI / chấm công / người duyệt, người nhận thông báo,
   admin là người ghi nhật ký (sp_HT_RaSoatQuyen gọi QuyenRieng_Luu @iNguoi='admin'), «không gán nhóm cho tài khoản admin», fn_HT_LaCeo (cờ ADMIN_LA_CEO),
   fn_HT_QuyenRieng_MienTru (admin không bị hạn chế riêng), sơ đồ / «ai có quyền» hiển thị.
   Ảnh hưởng quyền: chỉ admin + hieutc có thêm dòng chức năng mới; không ai mất (so ảnh chụp).
   Idempotent. ĐÃ CHẠY: DEV ✓ 12/12 (31 đối tượng; so ảnh chụp 50 TK: chỉ thêm dòng hethong_toanquyencontroller cho 4 TK có vai trò «Quản trị» trên DEV — admin, hieutc, hieuhh, nhidhtp; 0 mất; hàm ~0,07 ms/lần) · PROD ✓ 12/12 «Chạy PROD» (72 TK: chỉ admin + hieutc thêm dòng mới, 0 mất; md5 DEV = PROD 32/32)
   PHỤC HỒI: cuối tệp + _saoluu_quantri_toanquyen_sp_truoc_<DB>_12-12.sql.
   ============================================================================ */
SET NOCOUNT ON;
IF OBJECT_ID('dbo._bk_SYS_MENU_toanquyen_20261212') IS NULL SELECT * INTO dbo._bk_SYS_MENU_toanquyen_20261212 FROM dbo.SYS_MENU;
IF OBJECT_ID('dbo._bk_PHANQUYEN_toanquyen_20261212') IS NULL SELECT * INTO dbo._bk_PHANQUYEN_toanquyen_20261212 FROM dbo.PHANQUYEN;

DECLARE @NhomTk uniqueidentifier = ISNULL((SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'taikhoancontroller'),
                                         '35A26E61-8BFD-4042-9F67-0DF0D2C83C6C');   -- «02. Tài khoản – Phân quyền»
DECLARE @QT uniqueidentifier = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = N'Quản trị' AND ISNULL(IsDeleted, 0) = 0);
IF @QT IS NULL THROW 50001, N'Không thấy vai trò «Quản trị».', 1;

IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'hethong_toanquyencontroller')
BEGIN
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES ('hethong_toanquyencontroller', 'vaitro', 'toanquyen', N'Hệ thống · Toàn quyền như admin', @NhomTk, 999, 1, 0, 0, 0, 0, 0, 1, 0);
    IF NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN WHERE VaiTroId = @QT AND ControllerName = 'hethong_toanquyencontroller')
        INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
        VALUES (NEWID(), @QT, 'hethong_toanquyencontroller', 1, 0, 0, 0, 0, 0);
END
GO

CREATE OR ALTER FUNCTION dbo.fn_HT_LaQuanTriHeThong (@UserName varchar(256))
RETURNS bit
AS
BEGIN
    -- 12/12/2026: «toàn quyền như admin» — tài khoản admin, hoặc người admin phân công chức năng SYS_MENU hethong_toanquyencontroller
    -- (vai trò «Quản trị» có sẵn). Thay mọi so tên 'admin' mang nghĩa đặc quyền. Chỉ đọc.
    DECLARE @t varchar(256) = LOWER(LTRIM(RTRIM(ISNULL(@UserName, ''))));
    IF @t = '' RETURN 0;
    IF @t = 'admin' RETURN 1;
    IF dbo.fn_HT_QuyenHieuLuc_Ma(@t, 'hethong_toanquyencontroller') & 1 = 1 RETURN 1;
    RETURN 0;
END
GO

SELECT UserName, LaQuanTri = dbo.fn_HT_LaQuanTriHeThong(UserName)
FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND dbo.fn_HT_LaQuanTriHeThong(UserName) = 1;
GO

/* ===== PHỤC HỒI =====
-- (1) chạy _saoluu_quantri_toanquyen_sp_truoc_<DEV|PROD>_12-12.sql (31 đối tượng bản cũ) TRƯỚC;
-- (2) DROP FUNCTION dbo.fn_HT_LaQuanTriHeThong;
-- (3) DELETE FROM dbo.PHANQUYEN WHERE ControllerName = 'hethong_toanquyencontroller'; DELETE FROM dbo.SYS_MENU WHERE ControllerName = 'hethong_toanquyencontroller';
-- FE/BE mới khi không có dòng này: chỉ tài khoản «admin» toàn quyền (như trước).
*/
