/* ============================================================================
   P1-5 — tab nhạy cảm trong màn → dòng SYS_MENU con (12/12/2026, chủ dự án «Làm P1-5»)
   Mỗi tab = dòng SYS_MENU ẩn menu (IsShowMenu = 0, chỉ Xem) trong nhóm của màn cha, tên «Màn cha · tab».
   CẤP SẴN = CHÉP ĐÚNG quyền Xem của màn cha (PHANQUYEN vai trò / nhóm có Xem cha → Xem con; cấp thêm riêng Xem cha → cấp Xem con;
   hạn chế riêng Xem cha → hạn chế con) → ai đang mở được màn cha thấy tab như cũ. Sau đó admin thu hẹp từng tab ở /VaiTro/Index.
   Riêng «Uỷ quyền hồ sơ» (trước chỉ tài khoản ceo): cấp vai trò «Điều hành (CEO)»; code «ceo HOẶC có chức năng».
   Không làm đợt này: 15 sheet Sổ lương (đã theo quyền màn lương riêng), tab KPI «Thưởng cuối năm / Toàn công ty» (đã theo quyền Duyệt KPI ở BE).
   Idempotent (chỉ chép khi dòng con mới tạo). ĐÃ CHẠY: DEV ✓ 12/12 (50 TK: 0 mất; con = cha 0 lệch) · PROD ✓ 12/12 «Chạy PROD» (72 TK: 0 mất, con = cha 0 lệch; Thống kê công việc 72 người, Dashboard tài chính 5, Lương / Hợp đồng hồ sơ 8)
   ============================================================================ */
SET NOCOUNT ON; SET XACT_ABORT ON;
IF OBJECT_ID('dbo._bk_SYS_MENU_p15_20261212') IS NULL SELECT * INTO dbo._bk_SYS_MENU_p15_20261212 FROM dbo.SYS_MENU;
IF OBJECT_ID('dbo._bk_PHANQUYEN_p15_20261212') IS NULL SELECT * INTO dbo._bk_PHANQUYEN_p15_20261212 FROM dbo.PHANQUYEN;
IF OBJECT_ID('dbo._bk_HT_QUYEN_RIENG_p15_20261212') IS NULL SELECT * INTO dbo._bk_HT_QUYEN_RIENG_p15_20261212 FROM dbo.HT_QUYEN_RIENG;

DECLARE @ds TABLE (Ma varchar(256), Cha varchar(256), Ten nvarchar(256), Sort int, ChiCeo bit);
INSERT @ds VALUES
 ('cauhinhhethong_sodoquyencontroller', 'cauhinhhethongcontroller', N'Cấu hình hệ thống · Sơ đồ phân quyền', 990, 0),
 ('cauhinhhethong_uyquyenhosocontroller', 'cauhinhhethongcontroller', N'Cấu hình hệ thống · Uỷ quyền hồ sơ dùng chung', 991, 1),
 ('thongtinnhansu_tongquannhansu_chiphicontroller', 'thongtinnhansu_tongquannhansucontroller', N'Tổng quan nhân sự · Chi phí nhân sự', 990, 0),
 ('dashboardtaichinh_tongquancontroller', 'dashboardtaichinhcontroller', N'Dashboard tài chính · Tổng quan', 990, 0),
 ('dashboardtaichinh_dieuhanhcontroller', 'dashboardtaichinhcontroller', N'Dashboard tài chính · Điều hành', 991, 0),
 ('dashboardtaichinh_taichinhduancontroller', 'dashboardtaichinhcontroller', N'Dashboard tài chính · Tài chính dự án', 992, 0),
 ('dashboardtaichinh_doichieuchiphicontroller', 'dashboardtaichinhcontroller', N'Dashboard tài chính · Đối chiếu chi phí', 993, 0),
 ('dashboardtaichinh_vanhanhcontroller', 'dashboardtaichinhcontroller', N'Dashboard tài chính · Vận hành tháng', 994, 0),
 ('dashboardtaichinh_taichinhcontroller', 'dashboardtaichinhcontroller', N'Dashboard tài chính · Tài chính', 995, 0),
 ('dashboardtaichinh_tonghopcontroller', 'dashboardtaichinhcontroller', N'Dashboard tài chính · Tổng hợp', 996, 0),
 ('quanlycongviec_thongkecontroller', 'quanlycongvieccontroller', N'Quản lý công việc · Thống kê công việc (xếp hạng toàn công ty)', 993, 0),
 ('thongtinnhansu_luongcontroller', 'thongtinnhansucontroller', N'Thông tin nhân sự · Tab Lương & đãi ngộ trong hồ sơ', 996, 0),
 ('thongtinnhansu_hopdongcontroller', 'thongtinnhansucontroller', N'Thông tin nhân sự · Tab Hợp đồng trong hồ sơ', 997, 0);

DECLARE @moi TABLE (Ma varchar(256), Cha varchar(256), ChiCeo bit);
BEGIN TRAN;
INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
OUTPUT inserted.ControllerName, NULL, NULL INTO @moi (Ma, Cha, ChiCeo)
SELECT d.Ma, 'tab', REPLACE(d.Ma, 'controller', ''), d.Ten, (SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = d.Cha), d.Sort, 1, 0, 0, 0, 0, 0, 1, 0
FROM @ds d WHERE NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU s WHERE s.ControllerName = d.Ma);
UPDATE m SET Cha = d.Cha, ChiCeo = d.ChiCeo FROM @moi m JOIN @ds d ON d.Ma = m.Ma;

-- (1) vai trò / nhóm: Xem cha → Xem con
INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), p.VaiTroId, m.Ma, 1, 0, 0, 0, 0, 0
FROM @moi m JOIN (SELECT DISTINCT VaiTroId, ControllerName FROM dbo.PHANQUYEN WHERE IsXem = 1) p ON p.ControllerName = m.Cha
WHERE m.ChiCeo = 0;
-- (2) cấp thêm / hạn chế riêng của từng người trên màn cha → chép sang con
INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, MaThem, LyDo, NguoiSua, NgaySua)
SELECT r.TaiKhoanId, m.Ma, CASE WHEN r.MaBo & 1 = 1 THEN 63 ELSE 0 END, CASE WHEN r.MaThem & 1 = 1 AND r.MaBo & 1 = 0 THEN 1 ELSE 0 END,
       N'P1-5: chép theo quyền Xem màn cha ' + m.Cha, 'admin', GETDATE()
FROM @moi m JOIN dbo.HT_QUYEN_RIENG r ON r.ControllerName = m.Cha
WHERE m.ChiCeo = 0 AND (r.MaBo & 1 = 1 OR r.MaThem & 1 = 1);
-- (3) chỉ ceo trước đây → vai trò «Điều hành (CEO)»
INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), v.Id, m.Ma, 1, 0, 0, 0, 0, 0
FROM @moi m CROSS JOIN dbo.VAITRO v WHERE m.ChiCeo = 1 AND v.TenGoi = N'Điều hành (CEO)' AND ISNULL(v.IsDeleted, 0) = 0;
COMMIT;
SELECT m.Ma, (SELECT COUNT(*) FROM dbo.PHANQUYEN WHERE ControllerName = m.Ma) VaiTro, (SELECT COUNT(*) FROM dbo.HT_QUYEN_RIENG WHERE ControllerName = m.Ma) Rieng FROM @moi m;
GO

/* ===== PHỤC HỒI =====
DELETE FROM dbo.PHANQUYEN WHERE ControllerName IN (SELECT ControllerName FROM dbo.SYS_MENU WHERE Controller = 'tab' AND ControllerName NOT IN (SELECT ControllerName FROM dbo._bk_SYS_MENU_p15_20261212));
DELETE FROM dbo.HT_QUYEN_RIENG WHERE LyDo LIKE N'P1-5: chép theo quyền Xem màn cha%';
DELETE FROM dbo.SYS_MENU WHERE Controller = 'tab' AND ControllerName NOT IN (SELECT ControllerName FROM dbo._bk_SYS_MENU_p15_20261212);
*/
