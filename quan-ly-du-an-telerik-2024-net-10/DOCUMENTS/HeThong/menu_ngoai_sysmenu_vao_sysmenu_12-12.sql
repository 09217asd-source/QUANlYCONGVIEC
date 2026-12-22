/* ============================================================================
   Mục menu viết cứng ngoài SYS_MENU → chức năng SYS_MENU (phân quyền như mọi màn) — 12/12/2026
   Chủ dự án: «Rà soát lại toàn bộ src, kiểm tra những thành phần menu nào không có trong SYS_MENU thì chỉnh sửa lại và làm một chức năng riêng
   và gắn vào menu (cho SYS_MENU quản lý) để phục vụ cho thao tác phân quyền». Báo cáo: DOCUMENTS/HeThong/RaSoat_MenuNgoaiSYSMENU_12-12.md
   Chủ dự án duyệt 12/12: «Duyệt cả 4, A2 (ii)».

   4 dòng SYS_MENU mới:
     A1 home_dieuhanhcontroller   «Tổng quan điều hành» (/?tab=dieuhanh — Bento)      chỉ Xem, IsShowMenu = 0 (FE vẽ ở nhóm Dashboard), nhóm «Quản lý Việc»
     A2 home_banketoancontroller  «Bàn Kế toán – Quản lý» (/?tab=ql)                 chỉ Xem, IsShowMenu = 0 (tab Trang chủ), nhóm «Quản lý Việc»
     A3 menucontroller            «Menu» (/Menu — danh sách chức năng + Bố cục menu)  Xem/Thêm/Sửa/Xoá, nhóm «02. Tài khoản – Phân quyền»
     A4 nhomquyencontroller       «Nhóm quyền» (/NhomQuyen)                          Xem/Thêm/Sửa/Xoá, nhóm «02. Tài khoản – Phân quyền»

   Cấp sẵn (CHỈ khi dòng SYS_MENU vừa được thêm lần này — chạy lại không cấp lại cho người admin đã tắt), bằng sp_HT_QuyenRieng_Luu
   (người 'admin', HT_QUYEN_RIENG.MaThem + nhật ký lô HT_QUYEN_RIENG_LS). admin luôn toàn quyền (không cần dòng):
     A1: đúng người ĐANG thấy tab Điều hành theo luật cũ = ceo · hoặc có Xem một màn Chi phí dự án / Dashboard tài chính / Thu / Chi /
         Kế hoạch chi phí / Chấm công lao động trong menu · hoặc người quản lý chấm công (≥1 dự án được phân công, hoặc «quản lý nhân sự»).
         (PROD đo 12/12: 37 TK gồm admin.)
     A2: phương án (ii) — người có Xem Thu / Chi / Kế toán / Lương / In phiếu lương trong menu (bỏ Tạm ứng). (PROD đo 12/12: 6 TK gồm admin
         → 66 TK hết thấy tab «Kế toán – Quản lý», đã duyệt.)
     A3, A4: hieutc (trước: viết cứng FE LeftMenuViewComponent + BE AttributePermission «admin / hieutc»), MaThem 15 = Xem|Thêm|Sửa|Xoá.
   Cần FE/BE kèm theo (sb-khung.js, XuLyCongViec/Index.cshtml, LeftMenu, BE Helper/AttributePermission.cs). Chạy SQL TRƯỚC deploy:
     FE/BE cũ không đọc 2 dòng home_* (IsShowMenu = 0); A3/A4 với BE cũ: hieutc vẫn qua luật viết cứng, menu cũ hiện thêm 2 mục cho hieutc
     trong nhóm «02. Tài khoản – Phân quyền» (trùng nhóm Administrator cứng tới khi deploy FE).
   Idempotent.
   ĐÃ CHẠY: DEV ✓ 12/12 (37 người A1 + 32 người A2 [đa số TK thử DEV] + hieutc A3/A4; menu cũ 53 TK trước–sau 0 lệch) · PROD ✓ 12/12 («chạy PROD»: 36 người A1 + 5 người A2 [admin toàn quyền sẵn] + hieutc A3/A4; menu cũ 72 TK trước–sau chỉ hieutc thêm Menu & chức năng + Nhóm menu)
   PHỤC HỒI (cuối tệp).
   ============================================================================ */
SET NOCOUNT ON;

-- 0. Sao lưu (một lần)
IF OBJECT_ID('dbo._bk_SYS_MENU_menungoai_20261212') IS NULL SELECT * INTO dbo._bk_SYS_MENU_menungoai_20261212 FROM dbo.SYS_MENU;
IF OBJECT_ID('dbo._bk_HT_QUYEN_RIENG_menungoai_20261212') IS NULL SELECT * INTO dbo._bk_HT_QUYEN_RIENG_menungoai_20261212 FROM dbo.HT_QUYEN_RIENG;

DECLARE @NhomViec uniqueidentifier = ISNULL((SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName IN ('home_dashboardtongcontroller', 'homecontroller', 'homecongvieccontroller') ORDER BY CASE ControllerName WHEN 'home_dashboardtongcontroller' THEN 0 ELSE 1 END),
                                        'A39FBD7C-EAEC-48B2-8DF9-04AFDF21A9F4');   -- «Quản lý Việc»
DECLARE @NhomTk uniqueidentifier = ISNULL((SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'vaitrocontroller'),
                                      '35A26E61-8BFD-4042-9F67-0DF0D2C83C6C');      -- «02. Tài khoản – Phân quyền»
DECLARE @SortTk int = ISNULL((SELECT MAX(Sort) FROM dbo.SYS_MENU WHERE NhomQuyenId = @NhomTk), 0);

DECLARE @Moi TABLE (Ma varchar(100) PRIMARY KEY);

-- 1. Dòng SYS_MENU
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'home_dieuhanhcontroller')
BEGIN
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES ('home_dieuhanhcontroller', 'home', 'dieuhanh', N'Tổng quan điều hành', @NhomViec, 0, 1, 0, 0, 0, 0, 0, 1, 0);
    INSERT @Moi VALUES ('home_dieuhanhcontroller');
END
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'home_banketoancontroller')
BEGIN
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES ('home_banketoancontroller', 'home', 'banketoan', N'Bàn Kế toán – Quản lý', @NhomViec, 0, 1, 0, 0, 0, 0, 0, 1, 0);
    INSERT @Moi VALUES ('home_banketoancontroller');
END
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'menucontroller')
BEGIN
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES ('menucontroller', 'menu', 'index', N'Menu & chức năng', @NhomTk, @SortTk + 1, 1, 1, 1, 1, 0, 0, 1, 1);
    INSERT @Moi VALUES ('menucontroller');
END
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'nhomquyencontroller')
BEGIN
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES ('nhomquyencontroller', 'nhomquyen', 'index', N'Nhóm menu', @NhomTk, @SortTk + 2, 1, 1, 1, 1, 0, 0, 1, 1);
    INSERT @Moi VALUES ('nhomquyencontroller');
END

-- 2. Người đang thấy (luật cũ) — chỉ cho dòng vừa thêm
DECLARE @Cap TABLE (TaiKhoanId uniqueidentifier, UserName varchar(256), Ma varchar(100), MaThem int);
DECLARE @DA TABLE (Id uniqueidentifier);
INSERT @DA SELECT Id FROM dbo.DUAN_QUANLYDUAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1;
DECLARE @MN TABLE (ControllerName varchar(256), C varchar(256));
INSERT @MN SELECT ControllerName, LOWER(Controller) FROM dbo.SYS_MENU WHERE ISNULL(IsActived, 1) = 1 AND ISNULL(IsShowMenu, 1) = 1;

;WITH TK AS (SELECT Id, UserName FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND UserName IS NOT NULL AND LOWER(UserName) <> 'admin')
INSERT @Cap
SELECT t.Id, t.UserName, 'home_dieuhanhcontroller', 1 FROM TK t
WHERE EXISTS (SELECT 1 FROM @Moi WHERE Ma = 'home_dieuhanhcontroller')
  AND (dbo.fn_HT_LaCeo(t.UserName) = 1
       OR EXISTS (SELECT 1 FROM @MN m WHERE m.C IN ('chiphiduan', 'dashboardtaichinh', 'quanlythu', 'quanlychi', 'kehoachchiphi', 'chamcongchinhly', 'chamcongnhanvien') AND dbo.fn_HT_QuyenHieuLuc_Ma(t.UserName, m.ControllerName) & 1 = 1)
       OR dbo.fn_HT_QuyenHieuLuc_Ma(t.UserName, 'quanlychamcongcontroller') & 20 <> 0 OR dbo.fn_HT_QuyenHieuLuc_Ma(t.UserName, 'payrollcontroller') & 1 = 1
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN c WHERE c.NguoiQuanLyId = t.Id AND ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.IsActived, 1) = 1)
       OR EXISTS (SELECT 1 FROM @DA d WHERE dbo.fn_CL_CHAMNHANH_Quyen(t.UserName, d.Id) & 1 = 1))
UNION ALL
SELECT t.Id, t.UserName, 'home_banketoancontroller', 1 FROM TK t
WHERE EXISTS (SELECT 1 FROM @Moi WHERE Ma = 'home_banketoancontroller')
  AND EXISTS (SELECT 1 FROM @MN m WHERE m.C IN ('quanlythu', 'quanlychi', 'ketoan', 'payroll', 'phieuinluong') AND dbo.fn_HT_QuyenHieuLuc_Ma(t.UserName, m.ControllerName) & 1 = 1)
UNION ALL
SELECT t.Id, t.UserName, x.Ma, 15 FROM TK t CROSS JOIN (VALUES ('menucontroller'), ('nhomquyencontroller')) x (Ma)
WHERE LOWER(t.UserName) = 'hieutc' AND EXISTS (SELECT 1 FROM @Moi WHERE Ma = x.Ma);

-- 3. Ghi qua sp_HT_QuyenRieng_Luu (mỗi người một lô, có nhật ký)
DECLARE @Id uniqueidentifier, @Json nvarchar(max);
DECLARE @KQ TABLE (SoThayDoi int, Lo varchar(36), UserName varchar(256));
DECLARE cu CURSOR LOCAL FAST_FORWARD FOR
    SELECT TaiKhoanId, (SELECT c2.Ma AS c, c2.MaThem | ISNULL(r.MaThem, 0) AS t FROM @Cap c2 LEFT JOIN dbo.HT_QUYEN_RIENG r ON r.TaiKhoanId = c2.TaiKhoanId AND r.ControllerName = c2.Ma
                        WHERE c2.TaiKhoanId = c.TaiKhoanId FOR JSON PATH)
    FROM @Cap c GROUP BY TaiKhoanId;
OPEN cu; FETCH NEXT FROM cu INTO @Id, @Json;
WHILE @@FETCH_STATUS = 0
BEGIN
    INSERT @KQ EXEC dbo.sp_HT_QuyenRieng_Luu @iNguoi = 'admin', @iTaiKhoanId = @Id, @iJson = @Json,
        @iLyDo = N'12/12/2026 chủ dự án duyệt «menu ngoài SYS_MENU vào SYS_MENU» — giữ người đang thấy (Tổng quan điều hành / Bàn Kế toán – Quản lý / Menu, Nhóm menu)';
    FETCH NEXT FROM cu INTO @Id, @Json;
END
CLOSE cu; DEALLOCATE cu;

-- 4. Kiểm
SELECT Moi = (SELECT STRING_AGG(Ma, ', ') FROM @Moi), SoNguoiCap = (SELECT COUNT(DISTINCT TaiKhoanId) FROM @Cap), SoLo = (SELECT COUNT(*) FROM @KQ WHERE SoThayDoi > 0);
SELECT Ma, SoNguoi = COUNT(*), Nguoi = STRING_AGG(UserName, ', ') FROM @Cap GROUP BY Ma;
GO

/* ===== PHỤC HỒI =====
-- (1) Bỏ quyền riêng đã cấp (chỉ 4 chức năng này; dòng khác của HT_QUYEN_RIENG không đụng):
DELETE FROM dbo.HT_QUYEN_RIENG WHERE ControllerName IN ('home_dieuhanhcontroller', 'home_banketoancontroller', 'menucontroller', 'nhomquyencontroller');
INSERT dbo.HT_QUYEN_RIENG SELECT * FROM dbo._bk_HT_QUYEN_RIENG_menungoai_20261212 b
 WHERE b.ControllerName IN ('home_dieuhanhcontroller', 'home_banketoancontroller', 'menucontroller', 'nhomquyencontroller');   -- (bản sao lưu không có dòng nào → không chèn gì)
DELETE FROM dbo.PHANQUYEN WHERE ControllerName IN ('home_dieuhanhcontroller', 'home_banketoancontroller', 'menucontroller', 'nhomquyencontroller');
DELETE FROM dbo.SYS_MENU  WHERE ControllerName IN ('home_dieuhanhcontroller', 'home_banketoancontroller', 'menucontroller', 'nhomquyencontroller');
-- (nhật ký HT_QUYEN_RIENG_LS giữ lại). FE mới khi không có các dòng này: chỉ admin thấy 4 mục — cần hoàn lại FE/BE nếu phục hồi.
*/
