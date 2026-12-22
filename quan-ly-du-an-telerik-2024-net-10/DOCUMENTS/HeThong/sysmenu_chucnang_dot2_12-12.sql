/* ============================================================================
   P1-1 đợt 2 — chức năng SYS_MENU thay chỗ viết cứng «ceo» (12/12/2026, chủ dự án «Làm tiếp đợt 2»). Kiểu CỘNG như đợt 1.
     #9  duan_moiduancontroller             Quản lý dự án · Toàn quyền mọi dự án (thấy 100% + số tiền; cộng với đủ Thêm∧Sửa∧Xoá QLDA)
     #10 duan_hopdongcontroller             Quản lý dự án · Xem hợp đồng / giá trị (cộng với Kế toán, toàn quyền QLDA)
     #11 hosoduan_toanquyencontroller       Hồ sơ dự án · Toàn quyền mọi loại hồ sơ (huỷ vĩnh viễn vẫn chỉ ceo — mục 4a)
     #12 chamcongchinhly_moiduancontroller  Chấm công sản lượng · Toàn quyền mọi dự án (gộp #13 phân quyền / uỷ quyền chấm công)
     #15 thongtinnhansu_machamcongcontroller Thông tin nhân sự · Sửa mã chấm công / mã ràng buộc / lịch sử điều chỉnh
   Cấp sẵn vai trò «Điều hành (CEO)». Không làm: #16 thông báo nhanh (đã có hệ phân quyền gửi riêng, ceo quản lý), hopdongphuluc (đã xét theo màn gốc 11/12).
   Hàm dbo.fn_HT_CoChucNang có từ đợt 1. Thủ tục đổi (cộng điều kiện): sysmenu_chucnang_dot2_sinh.py <DEV|PROD>.
   Idempotent. ĐÃ CHẠY: DEV ✓ 12/12 (13 thủ tục / hàm; so ảnh chụp 50 TK: 0 mất, chỉ ceo +5 dòng) · PROD ✓ 12/12 «Chạy PROD» (72 TK: 0 mất, ceo +5; md5 DEV = PROD 13/13)
   ============================================================================ */
SET NOCOUNT ON;
IF OBJECT_ID('dbo._bk_SYS_MENU_p11b_20261212') IS NULL SELECT * INTO dbo._bk_SYS_MENU_p11b_20261212 FROM dbo.SYS_MENU;
IF OBJECT_ID('dbo._bk_PHANQUYEN_p11b_20261212') IS NULL SELECT * INTO dbo._bk_PHANQUYEN_p11b_20261212 FROM dbo.PHANQUYEN;

DECLARE @ds TABLE (Ma varchar(256), Cha varchar(256), Ten nvarchar(256), Sort int);
INSERT @ds VALUES
 ('duan_moiduancontroller', 'quanlyduancontroller', N'Quản lý dự án · Toàn quyền mọi dự án', 990),
 ('duan_hopdongcontroller', 'quanlyduancontroller', N'Quản lý dự án · Xem hợp đồng / giá trị', 991),
 ('hosoduan_toanquyencontroller', 'hosoduancontroller', N'Hồ sơ dự án · Toàn quyền mọi loại hồ sơ', 992),
 ('chamcongchinhly_moiduancontroller', 'chamcongnhansuchinhlycontroller', N'Chấm công sản lượng · Toàn quyền mọi dự án (gồm phân quyền / uỷ quyền chấm công)', 993),
 ('thongtinnhansu_machamcongcontroller', 'thongtinnhansucontroller', N'Thông tin nhân sự · Sửa mã chấm công / mã ràng buộc', 994);

INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
SELECT d.Ma, 'chucnang', REPLACE(d.Ma, 'controller', ''), d.Ten, (SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = d.Cha), d.Sort, 1, 0, 0, 0, 0, 0, 1, 0
FROM @ds d WHERE NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU s WHERE s.ControllerName = d.Ma);

DECLARE @Ceo uniqueidentifier = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = N'Điều hành (CEO)' AND ISNULL(IsDeleted, 0) = 0);
INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), @Ceo, d.Ma, 1, 0, 0, 0, 0, 0 FROM @ds d
WHERE @Ceo IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @Ceo AND p.ControllerName = d.Ma)
  AND NOT EXISTS (SELECT 1 FROM dbo._bk_SYS_MENU_p11b_20261212 b WHERE b.ControllerName = d.Ma);
GO

/* ===== PHỤC HỒI =====
-- (1) chạy _saoluu_sysmenu_chucnang_dot2_sp_truoc_<DEV|PROD>_12-12.sql;
-- (2) DELETE FROM dbo.PHANQUYEN WHERE ControllerName IN (5 mã trên); DELETE FROM dbo.SYS_MENU WHERE ControllerName IN (5 mã trên)
--     AND ControllerName NOT IN (SELECT ControllerName FROM dbo._bk_SYS_MENU_p11b_20261212);
*/
