/* ============================================================================
   «Phân công dự án» — nhóm Công việc + MẶC ĐỊNH ai cũng truy cập được — 12/12/2026
   Chủ dự án 12/12 tối: «Hãy đưa chức năng Phân công dự án vào nhóm Công việc, mặc định ai cũng có quyền truy cập chức năng này».
   - SYS_MENU 'phancongduancontroller' vốn đã ở nhóm «Quản lý Việc» (A39FBD7C) — giữ; script chỉ đảm bảo (idempotent) nhóm + IsShowMenu = 1.
     Menu mới ẩn mục ngoài mẫu nhóm «Quản lý Việc» → FE sb-khung.js thêm «Phân công dự án» vào mẫu (MUC_MOTA) để hiện.
   - Mặc định ai cũng truy cập = quyền Xem ở VAI TRÒ NỀN mặc định (Cấu hình chung NHOMQUYEN_MACDINH = «Cá nhân (tối giản)», vai trò chính của
     68/72 tài khoản PROD + mọi tài khoản tạo mới) — theo nguyên tắc 12/12 «mọi quyền do admin phân công»: admin vẫn tắt / bật ở Phân quyền vai trò
     (vai trò «Cá nhân (tối giản)») hoặc từng người. Chỉ cấp Xem; Thêm / Sửa / Xoá / Duyệt giữ như cũ.
   - Dữ liệu thấy được KHÔNG mở rộng: sp_DUAN_PHANCONGDUAN_GetListPaging tự lọc theo người (CEO / Điều phối mọi dự án / chủ trì / được cấp quyền
     dự án / QL chấm công / thành viên chỉ xem). Người không thuộc dự án nào → danh sách trống.
   Idempotent. Sao lưu _bk_PHANQUYEN_phancong_20261212 (dòng phancongduancontroller trước khi sửa).
   ĐÃ CHẠY: DEV ✓ 12/12 · PROD ✓ 12/12 (chủ dự án «Chạy PROD»; 29 → 72/72 TK có Xem; dòng PHANQUYEN + SYS_MENU DEV = PROD)
   PHỤC HỒI (cuối tệp).
   ============================================================================ */
SET NOCOUNT ON;
DECLARE @Ma varchar(100) = 'phancongduancontroller';
DECLARE @NhomViec uniqueidentifier = 'A39FBD7C-EAEC-48B2-8DF9-04AFDF21A9F4';   -- «Quản lý Việc»
DECLARE @TenNen nvarchar(200) = ISNULL((SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NHOMQUYEN_MACDINH'), N'Cá nhân (tối giản)');
DECLARE @Nen uniqueidentifier = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = @TenNen AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao);
IF @Nen IS NULL THROW 52710, N'Không tìm thấy vai trò nền mặc định (Cấu hình chung NHOMQUYEN_MACDINH).', 1;

IF OBJECT_ID('dbo._bk_PHANQUYEN_phancong_20261212') IS NULL
    SELECT * INTO dbo._bk_PHANQUYEN_phancong_20261212 FROM dbo.PHANQUYEN WHERE ControllerName = @Ma;
IF OBJECT_ID('dbo._bk_SYS_MENU_phancong_20261212') IS NULL
    SELECT * INTO dbo._bk_SYS_MENU_phancong_20261212 FROM dbo.SYS_MENU WHERE ControllerName = @Ma;

-- 1. Nhóm Công việc (đã đúng trên DEV + PROD 12/12 — giữ chắc)
UPDATE dbo.SYS_MENU SET NhomQuyenId = @NhomViec, IsShowMenu = 1, IsActived = 1
WHERE ControllerName = @Ma AND (NhomQuyenId <> @NhomViec OR ISNULL(IsShowMenu, 0) = 0 OR ISNULL(IsActived, 0) = 0)
  AND EXISTS (SELECT 1 FROM dbo.PHANQUYEN_NHOMQUYEN WHERE Id = @NhomViec);

-- 2. Xem cho vai trò nền mặc định
DECLARE @truoc int = (SELECT COUNT(*) FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND dbo.fn_HT_QuyenHieuLuc_Ma(UserName, @Ma) & 1 = 1);
IF EXISTS (SELECT 1 FROM dbo.PHANQUYEN WHERE VaiTroId = @Nen AND ControllerName = @Ma)
    UPDATE dbo.PHANQUYEN SET IsXem = 1 WHERE VaiTroId = @Nen AND ControllerName = @Ma AND ISNULL(IsXem, 0) = 0;
ELSE
    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    VALUES (NEWID(), @Nen, @Ma, 1, 0, 0, 0, 0, 0);

-- 3. Kiểm
SELECT VaiTroNen = @TenNen,
       CoXemTruoc = @truoc,
       CoXemSau = (SELECT COUNT(*) FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND dbo.fn_HT_QuyenHieuLuc_Ma(UserName, @Ma) & 1 = 1),
       TongTK = (SELECT COUNT(*) FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1);
SELECT ChuaCoXem = UserName FROM dbo.TAIKHOAN
WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND dbo.fn_HT_QuyenHieuLuc_Ma(UserName, @Ma) & 1 = 0;
GO

/* ===== PHỤC HỒI =====
DECLARE @Nen uniqueidentifier = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = N'Cá nhân (tối giản)' AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao);
DELETE FROM dbo.PHANQUYEN WHERE VaiTroId = @Nen AND ControllerName = 'phancongduancontroller';
INSERT dbo.PHANQUYEN SELECT * FROM dbo._bk_PHANQUYEN_phancong_20261212 WHERE VaiTroId = @Nen;   -- (không có dòng → không chèn)
UPDATE m SET NhomQuyenId = b.NhomQuyenId, IsShowMenu = b.IsShowMenu, IsActived = b.IsActived
FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_phancong_20261212 b ON b.ControllerName = m.ControllerName;
*/
