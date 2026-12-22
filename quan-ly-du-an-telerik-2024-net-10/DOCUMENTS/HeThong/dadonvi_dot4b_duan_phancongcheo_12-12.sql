/* =====================================================================
   ĐA ĐƠN VỊ — ĐỢT 4b (12/12/2026): DỰ ÁN + CÔNG VIỆC + BẢNG CON DỰ ÁN THẤY THEO ĐƠN VỊ HOẶC PHÂN CÔNG CHÉO
   Chủ dự án 12/12: «Làm 4b trên DEV». Câu 3 mục 10.3 (theo công ty lớn, mục 12.3): người đơn vị A được phân công
   dự án đơn vị B thấy dự án / việc mình được giao ở B; chấm công dự án do B quản, lương do A trả.
   Thiết kế:
     • fn_RLS_DuAnGoc(@Id,@DonViId,@ChuTri) — lọc DUAN_QUANLYDUAN: đơn vị dự án thuộc phạm vi (như fn_RLS_DonVi)
       HOẶC người gọi: được phân công (DUAN_QUANLYDUAN_PHANCONGNHANSU, NhanSuId = TAIKHOAN.Id) · chủ trì ·
       quản lý chấm công còn hiệu lực (CL_CHAMNHANH_QUANLY, NhanSuId = hồ sơ) · người phụ trách chính (CL_DUAN_CC_CHINH) ·
       đối tác còn hiệu lực (DUAN_DOITAC).
     • fn_RLS_DuAn(@DuAnId) — bảng con có DuAnId: DuAnId trống / GUID rỗng → như cũ; còn lại thấy khi thấy được dự án theo quy tắc trên.
     • fn_RLS_CongViec(@DonViId,@DuAnId,@NguoiThucHienId,@NguoiKiemTraId) — DUAN_QUANLYCONGVIEC: đơn vị của việc thuộc phạm vi
       HOẶC mình thực hiện / kiểm tra HOẶC thấy được dự án của việc.
     • Luôn thấy như cũ: job nền / SSMS (không SESSION_CONTEXT), tài khoản «xem tất cả».
   Phạm vi bảng con: bảng DUAN_* / CL_* / CHAMCONGNHANSUCHINHLY / NHANSUCHINHLY / BANGLUONGCHINHLY / HR_NHANSU_DUAN /
     HR_CHIPHI_DUAN_NHANSU / QUANLYDUAN_NGUOIDUNG có cột DuAnId (uniqueidentifier) và CHƯA có predicate nào (bảng đã lọc theo
     đơn vị riêng / theo người giữ nguyên). Không lọc 4 bảng nguồn phân công mà hàm đọc (tránh lọc vòng):
     DUAN_QUANLYDUAN_PHANCONGNHANSU, CL_CHAMNHANH_QUANLY, CL_DUAN_CC_CHINH, DUAN_DOITAC.
   Policy mới pol_DaDonVi_DuAn (tắt khẩn: ALTER SECURITY POLICY dbo.pol_DaDonVi_DuAn WITH (STATE = OFF)) cho bảng con;
   DUAN_QUANLYDUAN / DUAN_QUANLYCONGVIEC đổi predicate trong pol_DaDonVi (FILTER + BLOCK AFTER UPDATE; AFTER INSERT của dự án
   giữ fn_RLS_DonVi — dự án mới phải thuộc đơn vị mình). Không thêm cột, không sửa SP, không đổi dữ liệu.
   Không tác dụng với tài khoản «xem tất cả» (PROD hiện 126/126 tài khoản đang chọn đơn vị).
   Idempotent (xoá policy con tạo lại; predicate dự án / công việc thay bằng DROP + ADD). Chạy: DEV 12/12/2026 ✓ (2 lần; 129 bảng con, 387 predicate; admin / hieutc trước = sau 175 bảng; người HINOVA chỉ ẩn 10 dòng mồ côi (dự án không còn) ở 5 bảng; nhidh4 (Golf) hết thấy dữ liệu dự án HINOVA (3.655 → 2.109 dòng, phần còn lại là dòng không gắn dự án); phân công chéo vào 1 dự án → thấy dự án + 201 việc + 889 chấm công, sửa việc trong dự án được, dự án khác 0 dòng, chuyển / thêm dòng sang dự án khác bị chặn 33504; qua người phụ trách chính như nhau; dữ liệu thử đã dọn; tốc độ +10…40 ms / lần quét toàn bảng) · PROD 12/12/2026 ✓ (chủ dự án «Chạy PROD»; 2 lần; 129 bảng con / 387 predicate như DEV; md5 3 hàm B3939AE8 / C36FFC96 / 5AF1F9DD + danh sách predicate = DEV; ceo, admin, sontc, kiendt, hoadt, hienltt trước = sau 21.084 dòng / 175 bảng; 16 dòng mồ côi ở 13 bảng chỉ ẩn với người không «xem tất cả»).
   ===================================================================== */
SET NOCOUNT ON; SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON;
GO
IF EXISTS (SELECT 1 FROM sys.security_policies WHERE name = 'pol_DaDonVi_DuAn') DROP SECURITY POLICY dbo.pol_DaDonVi_DuAn;
GO
/* gỡ predicate dự án / công việc dùng hàm mới (nếu chạy lại) để sửa được hàm */
DECLARE @s nvarchar(max) = N'';
SELECT @s += N'ALTER SECURITY POLICY dbo.pol_DaDonVi DROP ' + CASE sp.predicate_type WHEN 0 THEN N'FILTER' ELSE N'BLOCK' END
           + N' PREDICATE ON dbo.' + OBJECT_NAME(sp.target_object_id)
           + CASE WHEN sp.predicate_type = 1 THEN N' ' + sp.operation_desc ELSE N'' END + N';'
FROM sys.security_predicates sp
WHERE sp.object_id = OBJECT_ID('dbo.pol_DaDonVi')
  AND OBJECT_NAME(sp.target_object_id) IN ('DUAN_QUANLYDUAN', 'DUAN_QUANLYCONGVIEC')
  AND (sp.predicate_definition LIKE '%fn_RLS_DuAnGoc%' OR sp.predicate_definition LIKE '%fn_RLS_CongViec%');
IF @s <> N'' EXEC (@s);
GO
DROP FUNCTION IF EXISTS dbo.fn_RLS_CongViec;
DROP FUNCTION IF EXISTS dbo.fn_RLS_DuAn;
DROP FUNCTION IF EXISTS dbo.fn_RLS_DuAnGoc;
GO
CREATE FUNCTION dbo.fn_RLS_DuAnGoc(@Id uniqueidentifier, @DonViId uniqueidentifier, @ChuTri uniqueidentifier)
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN
    /* Đợt 4b — dòng dự án: đơn vị trong phạm vi hoặc người gọi có vai trò trong dự án (phân công chéo) */
    SELECT 1 AS ok
    WHERE SESSION_CONTEXT(N'UserId') IS NULL
       OR @DonViId IS NULL
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m
                  WHERE m.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'))
                    AND m.IsDangChon = 1 AND m.IsActived = 1
                    AND (m.DonViId = @DonViId OR m.IsXemTatCa = 1))
       OR @ChuTri = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'))
       OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU pc
                  WHERE pc.DuAnId = @Id AND pc.NhanSuId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'))
                    AND ISNULL(pc.IsDeleted, 0) = 0)
       OR EXISTS (SELECT 1 FROM dbo.CL_DUAN_CC_CHINH c
                  WHERE c.DuAnId = @Id AND c.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId')))
       OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN t ON t.NhanSuId = q.NhanSuId
                  WHERE q.DuAnId = @Id AND q.TrangThai = 1 AND t.Id = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId')))
       OR EXISTS (SELECT 1 FROM dbo.DUAN_DOITAC d JOIN dbo.TAIKHOAN t ON t.NhanSuId = d.NhanSuId
                  WHERE d.DuAnId = @Id AND d.TrangThai = 1 AND t.Id = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId')));
GO
CREATE FUNCTION dbo.fn_RLS_DuAn(@DuAnId uniqueidentifier)
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN
    /* Đợt 4b — bảng con theo dự án */
    SELECT 1 AS ok
    WHERE SESSION_CONTEXT(N'UserId') IS NULL
       OR @DuAnId IS NULL OR @DuAnId = '00000000-0000-0000-0000-000000000000'
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m
                  WHERE m.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'))
                    AND m.IsDangChon = 1 AND m.IsActived = 1 AND m.IsXemTatCa = 1)
       OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN p CROSS APPLY dbo.fn_RLS_DuAnGoc(p.Id, p.DonViId, p.NguoiChuTriId) f
                  WHERE p.Id = @DuAnId);
GO
CREATE FUNCTION dbo.fn_RLS_CongViec(@DonViId uniqueidentifier, @DuAnId uniqueidentifier, @NguoiThucHienId uniqueidentifier, @NguoiKiemTraId uniqueidentifier)
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN
    /* Đợt 4b — công việc: đơn vị của việc trong phạm vi, hoặc việc của mình, hoặc thấy được dự án của việc */
    SELECT 1 AS ok
    WHERE SESSION_CONTEXT(N'UserId') IS NULL
       OR @DonViId IS NULL
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m
                  WHERE m.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'))
                    AND m.IsDangChon = 1 AND m.IsActived = 1
                    AND (m.DonViId = @DonViId OR m.IsXemTatCa = 1))
       OR @NguoiThucHienId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'))
       OR @NguoiKiemTraId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'))
       OR (@DuAnId IS NOT NULL AND @DuAnId <> '00000000-0000-0000-0000-000000000000'
           AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN p CROSS APPLY dbo.fn_RLS_DuAnGoc(p.Id, p.DonViId, p.NguoiChuTriId) f
                       WHERE p.Id = @DuAnId));
GO
/* ---- dự án + công việc: thay predicate trong pol_DaDonVi ---- */
DECLARE @s nvarchar(max) = N'';
SELECT @s += N'ALTER SECURITY POLICY dbo.pol_DaDonVi DROP ' + CASE sp.predicate_type WHEN 0 THEN N'FILTER' ELSE N'BLOCK' END
           + N' PREDICATE ON dbo.' + OBJECT_NAME(sp.target_object_id)
           + CASE WHEN sp.predicate_type = 1 THEN N' ' + sp.operation_desc ELSE N'' END + N';'
FROM sys.security_predicates sp
WHERE sp.object_id = OBJECT_ID('dbo.pol_DaDonVi')
  AND ((OBJECT_NAME(sp.target_object_id) = 'DUAN_QUANLYDUAN' AND (sp.predicate_type = 0 OR sp.operation_desc = 'AFTER UPDATE'))
    OR  OBJECT_NAME(sp.target_object_id) = 'DUAN_QUANLYCONGVIEC');
IF @s <> N'' EXEC (@s);
GO
ALTER SECURITY POLICY dbo.pol_DaDonVi
    ADD FILTER PREDICATE dbo.fn_RLS_DuAnGoc(Id, DonViId, NguoiChuTriId) ON dbo.DUAN_QUANLYDUAN,
    ADD BLOCK  PREDICATE dbo.fn_RLS_DuAnGoc(Id, DonViId, NguoiChuTriId) ON dbo.DUAN_QUANLYDUAN AFTER UPDATE,
    ADD FILTER PREDICATE dbo.fn_RLS_CongViec(DonViId, DuAnId, NguoiThucHienId, NguoiKiemTraId) ON dbo.DUAN_QUANLYCONGVIEC,
    ADD BLOCK  PREDICATE dbo.fn_RLS_CongViec(DonViId, DuAnId, NguoiThucHienId, NguoiKiemTraId) ON dbo.DUAN_QUANLYCONGVIEC AFTER INSERT,
    ADD BLOCK  PREDICATE dbo.fn_RLS_CongViec(DonViId, DuAnId, NguoiThucHienId, NguoiKiemTraId) ON dbo.DUAN_QUANLYCONGVIEC AFTER UPDATE;
GO
/* ---- bảng con theo DuAnId: policy riêng ---- */
DECLARE @ds TABLE (Ten sysname PRIMARY KEY);
INSERT @ds
SELECT t.name
FROM sys.tables t JOIN sys.columns c ON c.object_id = t.object_id AND c.name = 'DuAnId' AND TYPE_NAME(c.user_type_id) = 'uniqueidentifier'
WHERE t.schema_id = SCHEMA_ID('dbo') AND t.is_ms_shipped = 0
  AND t.name NOT LIKE '[_]%' AND t.name NOT LIKE '%[_]bk%' AND t.name NOT LIKE '%[_]BK[_]%'
  AND (t.name LIKE 'DUAN[_]%' OR t.name LIKE 'CL[_]%'
       OR t.name IN ('CHAMCONGNHANSUCHINHLY', 'NHANSUCHINHLY', 'BANGLUONGCHINHLY', 'HR_NHANSU_DUAN', 'HR_CHIPHI_DUAN_NHANSU', 'QUANLYDUAN_NGUOIDUNG'))
  AND t.name NOT IN ('DUAN_QUANLYDUAN', 'DUAN_QUANLYCONGVIEC', 'DUAN_QUANLYDUAN_PHANCONGNHANSU', 'CL_CHAMNHANH_QUANLY', 'CL_DUAN_CC_CHINH', 'DUAN_DOITAC')
  AND NOT EXISTS (SELECT 1 FROM sys.security_predicates sp WHERE sp.target_object_id = t.object_id);
DECLARE @sql nvarchar(max) = N'CREATE SECURITY POLICY dbo.pol_DaDonVi_DuAn ';
SELECT @sql += STRING_AGG(CAST(
         N'ADD FILTER PREDICATE dbo.fn_RLS_DuAn(DuAnId) ON dbo.' + QUOTENAME(Ten)
       + N', ADD BLOCK PREDICATE dbo.fn_RLS_DuAn(DuAnId) ON dbo.' + QUOTENAME(Ten) + N' AFTER INSERT'
       + N', ADD BLOCK PREDICATE dbo.fn_RLS_DuAn(DuAnId) ON dbo.' + QUOTENAME(Ten) + N' AFTER UPDATE' AS nvarchar(max)), N', ')
FROM @ds;
SET @sql += N' WITH (STATE = ON, SCHEMABINDING = ON);';
EXEC (@sql);
SELECT N'Đợt 4b' AS Muc, (SELECT COUNT(*) FROM @ds) AS SoBangCon,
       (SELECT COUNT(*) FROM sys.security_predicates WHERE object_id = OBJECT_ID('dbo.pol_DaDonVi_DuAn')) AS SoPredicate;
GO
/* ===================== PHỤC HỒI (bỏ chú thích) =====================
DROP SECURITY POLICY IF EXISTS dbo.pol_DaDonVi_DuAn;
ALTER SECURITY POLICY dbo.pol_DaDonVi
    DROP FILTER PREDICATE ON dbo.DUAN_QUANLYDUAN, DROP BLOCK PREDICATE ON dbo.DUAN_QUANLYDUAN AFTER UPDATE,
    DROP FILTER PREDICATE ON dbo.DUAN_QUANLYCONGVIEC, DROP BLOCK PREDICATE ON dbo.DUAN_QUANLYCONGVIEC AFTER INSERT,
    DROP BLOCK PREDICATE ON dbo.DUAN_QUANLYCONGVIEC AFTER UPDATE;
ALTER SECURITY POLICY dbo.pol_DaDonVi
    ADD FILTER PREDICATE dbo.fn_RLS_DonVi(DonViId) ON dbo.DUAN_QUANLYDUAN,
    ADD BLOCK  PREDICATE dbo.fn_RLS_DonVi(DonViId) ON dbo.DUAN_QUANLYDUAN AFTER UPDATE,
    ADD FILTER PREDICATE dbo.fn_RLS_DonVi(DonViId) ON dbo.DUAN_QUANLYCONGVIEC,
    ADD BLOCK  PREDICATE dbo.fn_RLS_DonVi(DonViId) ON dbo.DUAN_QUANLYCONGVIEC AFTER INSERT,
    ADD BLOCK  PREDICATE dbo.fn_RLS_DonVi(DonViId) ON dbo.DUAN_QUANLYCONGVIEC AFTER UPDATE;
DROP FUNCTION IF EXISTS dbo.fn_RLS_CongViec; DROP FUNCTION IF EXISTS dbo.fn_RLS_DuAn; DROP FUNCTION IF EXISTS dbo.fn_RLS_DuAnGoc;
   ================================================================== */
