/* ============================================================================
   P0-3 — Bỏ quyền viết cứng theo tên tài khoản «hieutc» → chức năng SYS_MENU do admin phân công (12/12/2026)
   Báo cáo: DOCUMENTS/HeThong/RaSoat_QuyenSYSMENU_12-12.md mục 4b (#1, #2) + 8. Chủ dự án «Làm P0 trước» (12/12 tối);
   nguyên tắc «mọi quyền do admin phân công» + «giữ nguyên các quyền tài khoản đang có sẵn».

   3 chức năng mới (ẩn khỏi menu — chỉ để admin bật / tắt ở /VaiTro/Index theo vai trò / nhóm / từng người), chỉ ô Xem:
     taichinh_hieuchinhhocontroller  «Tài chính · Hiệu chỉnh hộ phiếu»            (nhóm «03. Thu – Chi»)
         Tạm ứng / Đề nghị thanh toán / Thanh toán tạm ứng: sửa Level, đổi người xác nhận khi phiếu theo quy trình tự động, sửa chi tiết,
         lưu nháp không ghi tên người sửa. Trước: FE 3 PopupDetail + CORE 3 service so userName == "hieutc".
     taichinh_xemmoiphongcontroller  «Tài chính · Xem phiếu của mọi người»        (nhóm «03. Thu – Chi»)
         Danh sách 3 loại phiếu trên thấy hết như kế toán. Trước: 3 SP «OR @iUsername LIKE 'hieutc'».
     quanly_xemtatcacontroller       «Quản lý · Xem toàn bộ nhân viên / đơn vị»   (nhóm «02. Tài khoản – Phân quyền»)
         Danh sách quản lý (chấm công quản lý, tài khoản quản lý, ô chọn đơn vị / phòng ban quản lý) thấy tất cả như ceo.
         Trước: 4 SP «… OR UserName = 'hieutc'». ceo giữ nguyên viết cứng (toàn quyền điều hành).
   Cấp sẵn cho hieutc (MaThem 1 qua sp_HT_QuyenRieng_Luu, có nhật ký lô) CHỈ khi dòng vừa thêm lần này → hieutc giữ đúng như cũ, không ai thêm.
   SP sửa: tệp sinh từng bên `bo_hieutc_vietcung_sp_<DEV|PROD>_12-12.sql` (bo_hieutc_vietcung_sinh.py, từ định nghĩa sống — chạy SAU tệp này).
   Không đổi: sp_ThongKe_SoGioCongNhanVien_TuyChinh (danh sách người không tính trong thống kê giờ — không phải quyền);
              4 đối tượng chỉ còn chữ «hieutc» trong chú thích.
   Cần FE + CORE kèm theo (chờ deploy): FE BaseControlller.CoQuyenPhanCong + 3 controller + 3 PopupDetail; LeftMenuViewComponent
   (hieutc → quyền Sửa «Menu & chức năng» menucontroller, đã cấp 12/12); CORE HETHONG/TAIKHOAN/QuyenPhanCong.cs + 3 service.
   Chạy SQL TRƯỚC deploy: FE/CORE cũ vẫn so tên hieutc → không ai đổi; SP mới hỏi quyền → hieutc vẫn thấy hết.
   Idempotent. ĐÃ CHẠY: DEV ✓ 12/12 (3 dòng SYS_MENU + hieutc MaThem lô E6A8A07C…; 7 SP bản mới = bản cũ 350/350 lần chạy (7 SP × 50 TK); so ảnh chụp: chỉ hieutc thêm 3 mã mới, 0 mất) · PROD ✓ 12/12 «chạy PROD» (lô quyền 6B71134A…; 7 SP bản mới = bản cũ 504/504 lần (7 × 72 TK), md5 7/7 = DEV; so ảnh chụp: chỉ hieutc thêm 3 mã mới)
   PHỤC HỒI: cuối tệp (+ chạy lại tệp _saoluu_bo_hieutc_sp_truoc_<DB>_12-12.sql cho SP).
   ============================================================================ */
SET NOCOUNT ON;
IF OBJECT_ID('dbo._bk_SYS_MENU_bohieutc_20261212') IS NULL SELECT * INTO dbo._bk_SYS_MENU_bohieutc_20261212 FROM dbo.SYS_MENU;
IF OBJECT_ID('dbo._bk_HT_QUYEN_RIENG_bohieutc_20261212') IS NULL SELECT * INTO dbo._bk_HT_QUYEN_RIENG_bohieutc_20261212 FROM dbo.HT_QUYEN_RIENG;

DECLARE @NhomTC uniqueidentifier = ISNULL((SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'quanlytamungcontroller'),
                                         'CEC23BE2-8600-4D8C-8457-608042704824');   -- «03. Thu – Chi»
DECLARE @NhomTk uniqueidentifier = ISNULL((SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'taikhoancontroller'),
                                         '35A26E61-8BFD-4042-9F67-0DF0D2C83C6C');   -- «02. Tài khoản – Phân quyền»
DECLARE @Moi TABLE (Ma varchar(100) PRIMARY KEY);

IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'taichinh_hieuchinhhocontroller')
BEGIN
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES ('taichinh_hieuchinhhocontroller', 'quanlytamung', 'hieuchinhho', N'Tài chính · Hiệu chỉnh hộ phiếu', @NhomTC, 990, 1, 0, 0, 0, 0, 0, 1, 0);
    INSERT @Moi VALUES ('taichinh_hieuchinhhocontroller');
END
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'taichinh_xemmoiphongcontroller')
BEGIN
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES ('taichinh_xemmoiphongcontroller', 'quanlytamung', 'xemmoiphieu', N'Tài chính · Xem phiếu của mọi người', @NhomTC, 991, 1, 0, 0, 0, 0, 0, 1, 0);
    INSERT @Moi VALUES ('taichinh_xemmoiphongcontroller');
END
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'quanly_xemtatcacontroller')
BEGIN
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES ('quanly_xemtatcacontroller', 'taikhoan', 'xemtatca', N'Quản lý · Xem toàn bộ nhân viên / đơn vị', @NhomTk, 990, 1, 0, 0, 0, 0, 0, 1, 0);
    INSERT @Moi VALUES ('quanly_xemtatcacontroller');
END

-- Cấp hieutc (chỉ dòng vừa thêm; chạy lại không cấp lại cho người admin đã tắt)
DECLARE @Id uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE LOWER(UserName) = 'hieutc' AND ISNULL(IsDeleted, 0) = 0);
DECLARE @Json nvarchar(max) = (SELECT c = m.Ma, t = 1 | ISNULL(r.MaThem, 0) FROM @Moi m
                               LEFT JOIN dbo.HT_QUYEN_RIENG r ON r.TaiKhoanId = @Id AND r.ControllerName = m.Ma FOR JSON PATH);
DECLARE @KQ TABLE (SoThayDoi int, Lo varchar(36), UserName varchar(256));
IF @Id IS NOT NULL AND @Json IS NOT NULL
    INSERT @KQ EXEC dbo.sp_HT_QuyenRieng_Luu @iNguoi = 'admin', @iTaiKhoanId = @Id, @iJson = @Json,
        @iLyDo = N'12/12/2026 P0-3 bỏ viết cứng «hieutc» → chức năng SYS_MENU (Hiệu chỉnh hộ phiếu / Xem phiếu của mọi người / Xem toàn bộ nhân viên – đơn vị); giữ đúng quyền cũ';

SELECT Moi = (SELECT STRING_AGG(Ma, ', ') FROM @Moi), Cap = @Json, Lo = (SELECT TOP 1 Lo FROM @KQ);
SELECT UserName = 'hieutc', x.Ma, Q = dbo.fn_HT_QuyenHieuLuc_Ma('hieutc', x.Ma)
FROM (VALUES ('taichinh_hieuchinhhocontroller'), ('taichinh_xemmoiphongcontroller'), ('quanly_xemtatcacontroller')) x (Ma);
GO

/* ===== PHỤC HỒI =====
-- (1) SP: chạy lại DOCUMENTS/HeThong/_saoluu_bo_hieutc_sp_truoc_<DEV|PROD>_12-12.sql (định nghĩa cũ còn so tên hieutc) TRƯỚC khi xoá dòng dưới.
-- (2) Quyền + dòng SYS_MENU:
DELETE FROM dbo.HT_QUYEN_RIENG WHERE ControllerName IN ('taichinh_hieuchinhhocontroller', 'taichinh_xemmoiphongcontroller', 'quanly_xemtatcacontroller');
DELETE FROM dbo.PHANQUYEN      WHERE ControllerName IN ('taichinh_hieuchinhhocontroller', 'taichinh_xemmoiphongcontroller', 'quanly_xemtatcacontroller');
DELETE FROM dbo.SYS_MENU       WHERE ControllerName IN ('taichinh_hieuchinhhocontroller', 'taichinh_xemmoiphongcontroller', 'quanly_xemtatcacontroller');
-- (nhật ký HT_QUYEN_RIENG_LS giữ lại). FE/CORE mới khi không có các dòng này: không ai «hiệu chỉnh hộ» — cần hoàn FE/CORE nếu phục hồi.
*/
