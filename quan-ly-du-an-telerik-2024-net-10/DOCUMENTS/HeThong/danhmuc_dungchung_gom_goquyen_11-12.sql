/* =====================================================================================================================
   «03. DANH MỤC DÙNG CHUNG» (Quản trị hệ thống) — gom danh mục + gỡ quyền mọi tài khoản trừ admin — 11/12/2026 khuya
   Chủ dự án:
     · «Hàng hoá, Hãng sản xuất, Nhà cung cấp · Khách hàng – CĐT · Ca làm việc · Chủng loại tài sản, Trạng thái tài sản · Tỉnh/Quận/Phường
        — đưa vào danh mục dùng chung. Những loại còn lại giữ nguyên.»
     · «các danh mục nào đã được thêm vào danh mục dùng chung thì loại bỏ tất cả ra khỏi quyền của các tài khoản đang phân cho nó»
   Làm:
     1. Chuyển SYS_MENU hanghoa / hangsanxuat / nhacungcap (Quản lý bán hàng) + chudautu (QLDA › 03 Cơ hội & Báo giá) vào nhóm 03.
     2. Thêm dòng SYS_MENU nhóm 03 cho 2 danh mục ĐÃ CÓ MÀN: Ca làm việc (/CaLamViec), Chủng loại tài sản (/ChungLoaiTaiSan)
        + PHANQUYEN đủ X/T/S/X cho vai trò của admin (để admin thấy). Tỉnh/Quận/Phường + Trạng thái tài sản: bảng hệ thống SYS_*,
        CHƯA có màn quản lý → chưa thêm dòng menu (chờ làm màn).
     3. Gỡ quyền: mọi dòng PHANQUYEN của controller thuộc nhóm 03 (sau bước 1–2) ở MỌI vai trò TRỪ vai trò của tài khoản admin
        + xoá phần «cấp thêm» (HT_QUYEN_RIENG.MaThem) của các controller đó. Quyền uỷ quyền / làm thay đi theo vai trò → tự mất.
        Ô chọn danh mục ở màn nghiệp vụ dùng get-all-combobox (ActionType.NONE) → không ảnh hưởng.
        @GiuMan: controller muốn GIỮ quyền người dùng (mặc định rỗng = gỡ hết theo lời chủ dự án).
   Sao lưu: _bk_SYS_MENU_dmdc_20261211, _bk_PHANQUYEN_dmdc_20261211 (chỉ dòng bị xoá), _bk_HT_QUYEN_RIENG_dmdc_20261211. Phục hồi: khối cuối tệp.
   Idempotent. Đã chạy: DEV ✓ 11/12 khuya (250 dòng PHANQUYEN gỡ, có bản sao lưu) · PROD ✓ 11/12 khuya (chủ dự án «Chạy PROD, gỡ hết»): 310 dòng PHANQUYEN gỡ (cả mục ẩn nhóm 03), 3 quyền riêng cấp thêm bỏ; kiểm lại 0 tài khoản ngoài admin còn quyền
   ===================================================================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRAN;

DECLARE @nhom03 UNIQUEIDENTIFIER = (SELECT TOP 1 g.Id FROM dbo.PHANQUYEN_NHOMQUYEN g JOIN dbo.PHANQUYEN_NHOMQUYEN p ON p.Id = g.ParentId
                                    WHERE g.TenGoi = N'03. Danh mục dùng chung' AND p.TenGoi = N'Quản trị hệ thống');
DECLARE @vtAdmin UNIQUEIDENTIFIER = (SELECT TOP 1 VaiTroId FROM dbo.TAIKHOAN WHERE LOWER(UserName) = 'admin' AND IsDeleted = 0);
IF @nhom03 IS NULL OR @vtAdmin IS NULL THROW 51000, N'Thiếu nhóm «03. Danh mục dùng chung» hoặc vai trò admin.', 1;

IF OBJECT_ID('dbo._bk_SYS_MENU_dmdc_20261211') IS NULL
    SELECT *, NgaySaoLuu = GETDATE() INTO dbo._bk_SYS_MENU_dmdc_20261211 FROM dbo.SYS_MENU;
IF OBJECT_ID('dbo._bk_PHANQUYEN_dmdc_20261211') IS NULL
    SELECT TOP 0 *, NgaySaoLuu = GETDATE() INTO dbo._bk_PHANQUYEN_dmdc_20261211 FROM dbo.PHANQUYEN;
IF OBJECT_ID('dbo._bk_HT_QUYEN_RIENG_dmdc_20261211') IS NULL
    SELECT *, NgaySaoLuu = GETDATE() INTO dbo._bk_HT_QUYEN_RIENG_dmdc_20261211 FROM dbo.HT_QUYEN_RIENG;

/* ---------- 1. Chuyển mục có sẵn vào nhóm 03 ---------- */
DECLARE @chuyen TABLE (Ctl VARCHAR(200), Sort INT);
INSERT @chuyen VALUES ('chudautucontroller', 40), ('hanghoacontroller', 41), ('hangsanxuatcontroller', 42), ('nhacungcapcontroller', 43);
UPDATE m SET NhomQuyenId = @nhom03, Sort = c.Sort
FROM dbo.SYS_MENU m JOIN @chuyen c ON c.Ctl = m.ControllerName
WHERE m.NhomQuyenId <> @nhom03 OR ISNULL(m.Sort, -1) <> c.Sort;

/* ---------- 2. Thêm dòng menu cho danh mục đã có màn ---------- */
INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
SELECT x.Ctl, x.C, 'index', x.Ten, @nhom03, x.Sort, 1, 1, 1, 1, 0, 0, 1, 1
FROM (VALUES ('calamvieccontroller', 'calamviec', N'Ca làm việc', 44),
             ('chungloaitaisancontroller', 'chungloaitaisan', N'Chủng loại tài sản', 45)) x(Ctl, C, Ten, Sort)
WHERE NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU m WHERE m.ControllerName = x.Ctl);
UPDATE m SET NhomQuyenId = @nhom03, IsActived = 1, IsShowMenu = 1
FROM dbo.SYS_MENU m WHERE m.ControllerName IN ('calamvieccontroller', 'chungloaitaisancontroller') AND (m.NhomQuyenId <> @nhom03 OR m.IsActived = 0 OR m.IsShowMenu = 0);

INSERT dbo.PHANQUYEN (VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT @vtAdmin, x.Ctl, 1, 1, 1, 1, 0, 0
FROM (VALUES ('calamvieccontroller'), ('chungloaitaisancontroller')) x(Ctl)
WHERE NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @vtAdmin AND p.ControllerName = x.Ctl);

/* ---------- 3. Gỡ quyền mọi tài khoản (trừ admin) ở danh mục nhóm 03 ---------- */
DECLARE @GiuMan TABLE (Ctl VARCHAR(200) PRIMARY KEY);   -- để trống = gỡ hết
DECLARE @dm TABLE (Ctl VARCHAR(200) PRIMARY KEY);
INSERT @dm SELECT DISTINCT ControllerName FROM dbo.SYS_MENU WHERE NhomQuyenId = @nhom03 AND ControllerName NOT IN (SELECT Ctl FROM @GiuMan);

INSERT dbo._bk_PHANQUYEN_dmdc_20261211 SELECT p.*, GETDATE()
FROM dbo.PHANQUYEN p JOIN @dm d ON d.Ctl = p.ControllerName
WHERE p.VaiTroId <> @vtAdmin AND NOT EXISTS (SELECT 1 FROM dbo._bk_PHANQUYEN_dmdc_20261211 b WHERE b.Id = p.Id);
DELETE p FROM dbo.PHANQUYEN p JOIN @dm d ON d.Ctl = p.ControllerName WHERE p.VaiTroId <> @vtAdmin;
DECLARE @xoa INT = @@ROWCOUNT;

UPDATE r SET MaThem = 0, LyDo = LEFT(ISNULL(r.LyDo + N' · ', N'') + N'11/12: danh mục dùng chung chỉ admin', 500),
       NguoiSua = 'claude:danhmuc-dungchung', NgaySua = GETDATE()
FROM dbo.HT_QUYEN_RIENG r JOIN @dm d ON d.Ctl = r.ControllerName
WHERE ISNULL(r.MaThem, 0) <> 0;

PRINT N'Gỡ ' + CAST(@xoa AS NVARCHAR(10)) + N' dòng PHANQUYEN';
COMMIT;
GO

/* ===== PHỤC HỒI =====
SET XACT_ABORT ON; BEGIN TRAN;
INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT b.Id, b.VaiTroId, b.ControllerName, b.IsXem, b.IsThem, b.IsCapNhat, b.IsXoa, b.IsDuyet, b.IsThongKe
FROM dbo._bk_PHANQUYEN_dmdc_20261211 b WHERE NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = b.VaiTroId AND p.ControllerName = b.ControllerName);
UPDATE r SET MaThem = b.MaThem, LyDo = b.LyDo, NguoiSua = b.NguoiSua, NgaySua = b.NgaySua
FROM dbo.HT_QUYEN_RIENG r JOIN dbo._bk_HT_QUYEN_RIENG_dmdc_20261211 b ON b.TaiKhoanId = r.TaiKhoanId AND b.ControllerName = r.ControllerName;
UPDATE m SET NhomQuyenId = b.NhomQuyenId, Sort = b.Sort, IsActived = b.IsActived, IsShowMenu = b.IsShowMenu
FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_dmdc_20261211 b ON b.ControllerName = m.ControllerName;
DELETE m FROM dbo.SYS_MENU m WHERE m.ControllerName IN ('calamvieccontroller','chungloaitaisancontroller')
  AND NOT EXISTS (SELECT 1 FROM dbo._bk_SYS_MENU_dmdc_20261211 b WHERE b.ControllerName = m.ControllerName);
DELETE p FROM dbo.PHANQUYEN p WHERE p.ControllerName IN ('calamvieccontroller','chungloaitaisancontroller')
  AND p.VaiTroId = (SELECT TOP 1 VaiTroId FROM dbo.TAIKHOAN WHERE LOWER(UserName) = 'admin' AND IsDeleted = 0)
  AND NOT EXISTS (SELECT 1 FROM dbo._bk_SYS_MENU_dmdc_20261211 b WHERE b.ControllerName = p.ControllerName);
COMMIT;
*/
