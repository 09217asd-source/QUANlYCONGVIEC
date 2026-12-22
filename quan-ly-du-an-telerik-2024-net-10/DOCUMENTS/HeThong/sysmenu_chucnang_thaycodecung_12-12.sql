/* ============================================================================
   P1-1 đợt 1 — chức năng SYS_MENU thay chỗ viết cứng tên «ceo» (12/12/2026, chủ dự án «Làm tiếp P1»)
   Mỗi chức năng = dòng SYS_MENU ẩn menu (IsShowMenu = 0, chỉ Xem), trong nhóm của màn cha, tên «Màn cha · thao tác».
   Code đổi theo kiểu CỘNG: «ceo (như cũ) HOẶC được phân công chức năng» → không ai mất; admin cấp thêm cho người khác ở /VaiTro/Index.
   Cấp sẵn: vai trò «Điều hành (CEO)» (chỉ ceo) — để «Ai có quyền» hiện đúng; Ban Giám đốc thêm «Nhóm · Ban Giám đốc» (hienltt, đang có qua khoá BAN_GIAMDOC).
     #3  qlcv_giaoviectoancongtycontroller     Công việc · Lãnh đạo toàn công ty (giao / chuyển / duyệt / mở khoá mọi việc) — gộp #4 «Mở lại việc đã hoàn thành»
     #5  qlcv_quantribinhluancontroller        Công việc · Quản trị bình luận (sửa / xoá bình luận người khác)
     #6  qlcv_loaitruxephangcontroller         Công việc · Loại trừ khỏi xếp hạng
     #7  xulycongviec_goclanhdaocontroller     Việc của tôi · Góc lãnh đạo
     #8  hethong_bangiamdoccontroller          Ban Giám đốc · Xem toàn công ty (cộng với khoá BAN_GIAMDOC ở Cấu hình chung)
     #14 thongtinnhansu_nguoiduyetluongcontroller Thông tin nhân sự · Người duyệt lương
     #17 cauhinhhethong_zalocontroller         Cấu hình hệ thống · Zalo OA
     #19 taikhoan_uyquyenquantricontroller     Tài khoản · Quản trị uỷ quyền người khác
   Hàm dbo.fn_HT_CoChucNang(@UserName, @Ma): 1 = có Xem chức năng (quyền hiệu lực, hạn chế riêng thắng; không tự cho admin).
   Thủ tục đổi (cộng điều kiện; 6 đối tượng: fn_QCV_GiaoViecMoi_CoQuyen, fn_QCV_CoThamQuyenGiaoViec, sp_QCV_GiaoViecMoi, sp_QCV_ThongKe_LoaiTru,
   fn_QCV_LaBanGiamDoc, fn_HT_UYQUYEN_LaQuanTri): bộ sinh `sysmenu_chucnang_thaycodecung_sinh.py <DEV|PROD>`.
   Idempotent. ĐÃ CHẠY: DEV ✓ 12/12 (so ảnh chụp 50 TK: 0 mất; chỉ ceo +8 dòng, hienltt +1 dòng Ban Giám đốc — đúng người đang có) · PROD ✓ 12/12 «Chạy PROD» (72 TK: 0 mất; ceo +8, hienltt +1; md5 DEV = PROD 7/7)
   ============================================================================ */
SET NOCOUNT ON;
IF OBJECT_ID('dbo._bk_SYS_MENU_p11_20261212') IS NULL SELECT * INTO dbo._bk_SYS_MENU_p11_20261212 FROM dbo.SYS_MENU;
IF OBJECT_ID('dbo._bk_PHANQUYEN_p11_20261212') IS NULL SELECT * INTO dbo._bk_PHANQUYEN_p11_20261212 FROM dbo.PHANQUYEN;

DECLARE @ds TABLE (Ma varchar(256), Cha varchar(256), Ten nvarchar(256), Sort int);
INSERT @ds VALUES
 ('qlcv_giaoviectoancongtycontroller', 'quanlycongviecprocontroller', N'Công việc · Lãnh đạo toàn công ty (giao / chuyển / duyệt / mở khoá mọi việc)', 990),
 ('qlcv_quantribinhluancontroller', 'quanlycongvieccontroller', N'Công việc · Quản trị bình luận', 991),
 ('qlcv_loaitruxephangcontroller', 'quanlycongvieccontroller', N'Công việc · Loại trừ khỏi xếp hạng', 992),
 ('xulycongviec_goclanhdaocontroller', 'xulycongvieccontroller', N'Việc của tôi · Góc lãnh đạo', 993),
 ('hethong_bangiamdoccontroller', 'home_dashboardtongcontroller', N'Ban Giám đốc · Xem toàn công ty', 994),
 ('thongtinnhansu_nguoiduyetluongcontroller', 'thongtinnhansucontroller', N'Thông tin nhân sự · Người duyệt lương', 995),
 ('cauhinhhethong_zalocontroller', 'cauhinhhethongcontroller', N'Cấu hình hệ thống · Zalo OA', 996),
 ('taikhoan_uyquyenquantricontroller', 'taikhoancontroller', N'Tài khoản · Quản trị uỷ quyền người khác', 997);

INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
SELECT d.Ma, 'chucnang', REPLACE(d.Ma, 'controller', ''), d.Ten, (SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = d.Cha), d.Sort, 1, 0, 0, 0, 0, 0, 1, 0
FROM @ds d WHERE NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU s WHERE s.ControllerName = d.Ma);

DECLARE @Ceo uniqueidentifier = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = N'Điều hành (CEO)' AND ISNULL(IsDeleted, 0) = 0);
DECLARE @Bgd uniqueidentifier = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = N'Nhóm · Ban Giám đốc' AND ISNULL(IsDeleted, 0) = 0);
INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), v.Id, d.Ma, 1, 0, 0, 0, 0, 0
FROM @ds d CROSS JOIN (SELECT @Ceo Id WHERE @Ceo IS NOT NULL) v
WHERE NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = v.Id AND p.ControllerName = d.Ma)
  AND NOT EXISTS (SELECT 1 FROM dbo._bk_SYS_MENU_p11_20261212 b WHERE b.ControllerName = d.Ma);   -- chỉ cấp sẵn lần đầu tạo dòng (admin bỏ sau đó thì không cấp lại)
IF @Bgd IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN WHERE VaiTroId = @Bgd AND ControllerName = 'hethong_bangiamdoccontroller')
   AND NOT EXISTS (SELECT 1 FROM dbo._bk_SYS_MENU_p11_20261212 WHERE ControllerName = 'hethong_bangiamdoccontroller')
    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem) VALUES (NEWID(), @Bgd, 'hethong_bangiamdoccontroller', 1);
GO

CREATE OR ALTER FUNCTION dbo.fn_HT_CoChucNang (@UserName varchar(256), @Ma varchar(256))
RETURNS bit
AS
BEGIN
    -- 12/12/2026 P1-1: tài khoản được admin phân công chức năng SYS_MENU @Ma (Xem) — đúng theo phân quyền, không tự cho admin. Chỉ đọc.
    IF NULLIF(LTRIM(RTRIM(ISNULL(@UserName, ''))), '') IS NULL RETURN 0;
    RETURN CASE WHEN dbo.fn_HT_QuyenHieuLuc_Ma(LTRIM(RTRIM(@UserName)), @Ma) & 1 = 1 THEN 1 ELSE 0 END;
END
GO

/* ===== PHỤC HỒI =====
-- (1) chạy _saoluu_sysmenu_chucnang_sp_truoc_<DEV|PROD>_12-12.sql; (2) DROP FUNCTION dbo.fn_HT_CoChucNang;
-- (3) DELETE FROM dbo.PHANQUYEN WHERE ControllerName IN (8 mã trên); DELETE FROM dbo.SYS_MENU WHERE ControllerName IN (8 mã trên)
--     AND ControllerName NOT IN (SELECT ControllerName FROM dbo._bk_SYS_MENU_p11_20261212);
*/
