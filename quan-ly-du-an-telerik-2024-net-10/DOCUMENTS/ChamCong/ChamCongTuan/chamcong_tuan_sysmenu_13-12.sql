/* ============================================================================
   13/12/2026 — Chức năng «Chấm công» theo tuần × dự án (nhóm Quản lý nhân sự)
   URL: /ChamCongNhanVien/ChamCongTuan · mã chức năng SYS_MENU: chamcongnhanvien_chamcongtuancontroller
   (FE ChamCongNhanVienController.ChamCongTuan.cs — ChanTheoDong: CSDL CHƯA có dòng thì KHÔNG chặn ai.)
   Dữ liệu theo dự án vẫn xét ở SQL các lệnh sẵn có (sp_CL_SANLUONG_NHANH ds / sp_CL_CHAMNHANH tk-ds, tk-duyet, toi) — tệp này chỉ thêm dòng menu + cấp sẵn.

   Nhóm menu: mặc định đặt vào nhóm con «03. Chấm công – Thu nhập» (PHANQUYEN_NHOMQUYEN 29714B78-…, cha «Quản lý nhân sự»).
   Chủ dự án 13/12 đang gom «Chấm công, Thu nhập, Tiền lương» thành một nhóm con — PHIÊN CHA gom menu có thể đổi @Nhom / Sort trước khi chạy.
   Cấp sẵn = CHÉP quyền Xem màn «Chấm công sản lượng» (chamcongnhansuchinhlycontroller), như mẫu sanluong_thunhap_13-12.sql
   (chỉ khi dòng vừa thêm; chạy lại không cấp lại cho người admin đã tắt).
   TUỲ CHỌN (chờ chủ dự án): người lao động tự xem / tự khai của mình → cấp thêm vai trò nền «Cá nhân (tối giản)» — khối cuối, đang để chú thích.

   ĐÃ CHẠY: DEV 13/12 (phiên cha, nhóm 03. Chấm công – Thu nhập; 9 vai trò có Xem) · PROD ✓ 13/12 (chủ dự án «Chạy PROD»), 19 TK có Xem.
   Idempotent. PHỤC HỒI: cuối tệp.
   ============================================================================ */
SET NOCOUNT ON;
SET XACT_ABORT ON;
IF OBJECT_ID('dbo._bk_PHANQUYEN_cctuan_20261213') IS NULL SELECT * INTO dbo._bk_PHANQUYEN_cctuan_20261213 FROM dbo.PHANQUYEN;
IF OBJECT_ID('dbo._bk_HT_QUYEN_RIENG_cctuan_20261213') IS NULL SELECT * INTO dbo._bk_HT_QUYEN_RIENG_cctuan_20261213 FROM dbo.HT_QUYEN_RIENG;
DECLARE @Ma varchar(100) = 'chamcongnhanvien_chamcongtuancontroller', @Cha varchar(100) = 'chamcongnhansuchinhlycontroller';
DECLARE @Nhom uniqueidentifier = '29714B78-8D44-4660-A086-D22F8058A35C';   -- «03. Chấm công – Thu nhập» (Quản lý nhân sự)
IF NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN_NHOMQUYEN WHERE Id = @Nhom) SET @Nhom = (SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'luong_tongthunhapcontroller');
BEGIN TRAN;
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @Ma)
BEGIN
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES (@Ma, 'chamcongnhanvien', 'chamcongtuan', N'Chấm công', @Nhom, 1, 1, 0, 0, 0, 0, 0, 1, 1);

    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    SELECT NEWID(), p.VaiTroId, @Ma, 1, 0, 0, 0, 0, 0
    FROM (SELECT DISTINCT VaiTroId FROM dbo.PHANQUYEN WHERE ControllerName = @Cha AND IsXem = 1 AND VaiTroId IS NOT NULL) p;

    INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, MaThem, LyDo, NguoiSua, NgaySua)
    SELECT r.TaiKhoanId, @Ma, CASE WHEN r.MaBo & 1 = 1 THEN 63 ELSE 0 END, CASE WHEN r.MaThem & 1 = 1 AND r.MaBo & 1 = 0 THEN 1 ELSE 0 END,
           N'13/12/2026 Chấm công theo tuần: chép theo quyền Xem màn Chấm công sản lượng', 'admin', GETDATE()
    FROM dbo.HT_QUYEN_RIENG r WHERE r.ControllerName = @Cha AND (r.MaBo & 1 = 1 OR r.MaThem & 1 = 1);
END
COMMIT;
SELECT DongMenu = (SELECT COUNT(*) FROM dbo.SYS_MENU WHERE ControllerName = @Ma),
       VaiTro = (SELECT COUNT(*) FROM dbo.PHANQUYEN WHERE ControllerName = @Ma),
       Rieng = (SELECT COUNT(*) FROM dbo.HT_QUYEN_RIENG WHERE ControllerName = @Ma);
GO

-- Kiểm: quyền Xem hiệu lực màn mới so với màn cha — phải KHÔNG lệch (0 dòng)
SELECT a.UserName, dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, 'chamcongnhansuchinhlycontroller') & 1 AS XemCha,
       dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, 'chamcongnhanvien_chamcongtuancontroller') & 1 AS XemMoi
FROM dbo.TAIKHOAN a
WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
  AND (dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, 'chamcongnhansuchinhlycontroller') & 1) <> (dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, 'chamcongnhanvien_chamcongtuancontroller') & 1);
GO

/* ===== TUỲ CHỌN — chỉ chạy khi chủ dự án đồng ý cho MỌI người lao động có tài khoản mở màn (xem / tự khai của chính mình) =====
DECLARE @VtNen uniqueidentifier = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenVaiTro = N'Cá nhân (tối giản)');   -- kiểm tên bảng / cột vai trò nền trước khi chạy
IF @VtNen IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN WHERE ControllerName = 'chamcongnhanvien_chamcongtuancontroller' AND VaiTroId = @VtNen)
    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    VALUES (NEWID(), @VtNen, 'chamcongnhanvien_chamcongtuancontroller', 1, 0, 0, 0, 0, 0);
*/

/* ===== PHỤC HỒI =====
DELETE FROM dbo.PHANQUYEN      WHERE ControllerName = 'chamcongnhanvien_chamcongtuancontroller';
DELETE FROM dbo.HT_QUYEN_RIENG WHERE ControllerName = 'chamcongnhanvien_chamcongtuancontroller';
DELETE FROM dbo.SYS_MENU       WHERE ControllerName = 'chamcongnhanvien_chamcongtuancontroller';
*/
