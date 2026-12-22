/* =====================================================================
   ĐA ĐƠN VỊ — CÁCH B, ĐỢT B3a (12/12/2026): DỮ LIỆU NHÂN SỰ / LƯƠNG THEO ĐƠN VỊ CỦA DÒNG
   Chủ dự án 12/12: «Làm B3 trên DEV». Thiết kế: DeXuat_DaDonVi_ChoThue_12-12.md mục 12.3 (câu 2–3) + 12.6.

   1. Thêm cột DonViId (NULL) vào 62 bảng lương / hợp đồng / quá trình / phụ cấp / thuế / quyết định… (nhóm «việc làm», đang lọc theo người).
      NULL = đơn vị chính của người (dữ liệu cũ KHÔNG sửa → số liệu không đổi). Mặc định khi ghi = dbo.fn_HR_LUONG_DonViPhamVi():
      tài khoản đang chọn MỘT đơn vị (không «xem tất cả») → ghi đơn vị đó; «xem tất cả» / job → NULL (= đơn vị chính, như hiện nay).
      Khoá ngoại DM_DONVI. Không trigger, không đổi EF (cột không ánh xạ → mặc định tự điền).
   2. Lọc nhóm «việc làm» theo ĐƠN VỊ CỦA DÒNG: dbo.fn_RLS_NhanSuDong(NhanSuId, DonViId) — dòng có DonViId → chỉ đơn vị đó (+ «xem tất cả»,
      + chính người đó); dòng NULL → như cũ (đơn vị chính). HR_NHANSU_DOTLAMVIEC dùng cột DonViId sẵn có (đơn vị của đợt).
      → người làm ở HINOVA + DND: HINOVA không thấy lương / hợp đồng DND của người đó và ngược lại.
   3. Nhóm «cá nhân» (8 bảng: người phụ thuộc, giảm trừ gia cảnh, gia đình, đào tạo, kỹ năng, nước ngoài, pháp luật, đề xuất tự sửa hồ sơ):
      dbo.fn_RLS_NhanSuCaNhan(NhanSuId) = thấy được hồ sơ người (fn_RLS_HoSo, gồm đơn vị phụ của Đợt B2) — thông tin cá nhân dùng chung.
   4. Giữ nguyên: bảng theo tài khoản (chấm công công ty, điểm tháng, nghỉ bù…), HR_TBL_LANDOI_CT (sp_HR_LUONG_NhatKy ghép UNION cột cố định),
      HR_LUONG_DONVI_CHITRA (DonViId nghĩa «đơn vị chi trả»).
   CHƯA làm (Đợt B3b — đụng cách tính lương, cần chủ dự án xác nhận): thủ tục tính lương / sổ lương / phiếu lương / chuyển khoản / thuế
   tính theo (người, đơn vị) + lấy tham số theo quan hệ làm việc HR_NHANSU_DONVI. Tới lúc đó: KHÔNG nhập lương đơn vị phụ.
   Người dùng hiện KHÔNG thấy khác: mọi tài khoản đang dùng «xem tất cả»; dữ liệu cũ NULL = đơn vị chính.
   Rà trước khi thêm cột (DEV + PROD 12/12): không thủ tục / trigger nào INSERT không danh sách cột hay SELECT * vào bảng cột cố định
   (trừ HR_TBL_LANDOI_CT đã loại); trigger nhật ký 5 bảng chỉ chụp JSON; không view schemabound; C# không ghi thẳng không cột.
   PROD đo 12/12: HR_NHANSU_DOTLAMVIEC 1/892 đợt có đơn vị khác đơn vị chính (đợt đó chỉ đơn vị của đợt thấy — đúng nghĩa).
   TẮT KHẨN lọc theo dòng (trả về như Đợt 4a): chạy khối «PHỤC HỒI LỌC» cuối tệp (đổi predicate về fn_RLS_NhanSu). Cột DonViId giữ lại vô hại.
   Idempotent. Chạy: DEV 12/12/2026 ✓ (2 lần; 62 cột, 63 bảng lọc theo dòng, 8 bảng cá nhân; số dòng 6 kiểu người dùng × 74 bảng trước = sau; thử thuB3 đạt)
   · PROD 12/12/2026 ✓ (2 lần; số dòng 7 kiểu người dùng × 74 bảng trước = sau, tiền lương 16 kỳ không đổi; md5 hàm = DEV).
   ===================================================================== */
SET NOCOUNT ON; SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON;
GO
IF OBJECT_ID('dbo.fn_RLS_HoSo') IS NULL OR OBJECT_ID('dbo.HR_NHANSU_DONVI') IS NULL OR OBJECT_ID('dbo.fn_HR_LUONG_DonViPhamVi') IS NULL
    THROW 52301, N'Chạy Đợt B2 (dadonvi_B2_quanhe_lamviec_12-12.sql) và Đợt 4a-2 trước.', 1;
GO
IF OBJECT_ID('tempdb..##B3_D') IS NOT NULL DROP TABLE ##B3_D;
IF OBJECT_ID('tempdb..##B3_P') IS NOT NULL DROP TABLE ##B3_P;
CREATE TABLE ##B3_D (Bang sysname PRIMARY KEY);
CREATE TABLE ##B3_P (Bang sysname PRIMARY KEY);
INSERT ##B3_D (Bang) VALUES
    (N'HR_BANGCHAMCONG_THANG'),
    (N'HR_BANGLUONG_THANG'),
    (N'HR_CHIPHI_NHOM_GAN'),
    (N'HR_CHITAMUNG_NHANSU'),
    (N'HR_CHUYENKHOAN_DONG'),
    (N'HR_DANHGIA_KETQUA'),
    (N'HR_HOPDONG_PHULUC'),
    (N'HR_KHOAN_NGAYNGHI_TANGTHEM_THANG'),
    (N'HR_LUONGCB_TTNS_LS'),
    (N'HR_LUONGKHOAN_THANG'),
    (N'HR_LUONG_BATTHUONG_XACNHAN'),
    (N'HR_LUONG_CHISAI_CHOT'),
    (N'HR_LUONG_CHISAI_KQ'),
    (N'HR_LUONG_CHISAI_XACNHAN'),
    (N'HR_LUONG_CHUYENGOP'),
    (N'HR_LUONG_DIEUCHINH'),
    (N'HR_LUONG_DONGBO_LS'),
    (N'HR_LUONG_GHINHAN_DUOISAN'),
    (N'HR_LUONG_LINHHOAT'),
    (N'HR_LUONG_NGUOIKY'),
    (N'HR_LUONG_THAMSO_NHANSU'),
    (N'HR_LUONG_TINHHUONG'),
    (N'HR_NHANSU_CHUYENNHOM'),
    (N'HR_NHANSU_DIENBIEN_LOAI'),
    (N'HR_NHANSU_DONGBO_LOG'),
    (N'HR_NHANSU_DONGDOT'),
    (N'HR_NHANSU_LICHSU'),
    (N'HR_NHANSU_LICHSU_DC'),
    (N'HR_NHANSU_LUONG_LS'),
    (N'HR_NHANSU_NGAYLAMVIEC_THANG'),
    (N'HR_NHANSU_SUADOT'),
    (N'HR_NHANSU_SUANHANH_LS'),
    (N'HR_NHANSU_THEMDOT'),
    (N'HR_NHATKY_THAMSO_LUONG'),
    (N'HR_PHIEULUONG_GUI'),
    (N'HR_PHUCAP_KY'),
    (N'HR_QT_DOIHIEULUC_LS'),
    (N'HR_QT_LUONGCB_LS'),
    (N'HR_QT_THEM_LS'),
    (N'HR_QT_XEPBAC_LS'),
    (N'HR_QUATRINH_BACLUONG'),
    (N'HR_QUYETDINH_NHANSU'),
    (N'HR_SOLUONG_GHIBL_LS'),
    (N'HR_SOLUONG_GHILK_LS'),
    (N'HR_TANGCA_THANG'),
    (N'HR_THOIVU_CHITRA'),
    (N'HR_THUETNCN_NHANSU'),
    (N'HR_THUETNCN_THANG'),
    (N'HR_TRALUONG_NHAP'),
    (N'HR_TRALUONG_THANG'),
    (N'HR_TRUYTHU_CUOINAM'),
    (N'HR_TUYENDUNG_UNGVIEN'),
    (N'NHANSU_DANHHIEU_PHONGTANG'),
    (N'NHANSU_DIENBIENBACLUONG'),
    (N'NHANSU_DIENBIENCHUCDANH'),
    (N'NHANSU_LUONGCOBAN'),
    (N'NHANSU_PHUCAP_KHAC_CHITIET'),
    (N'NHANSU_QUANLYHOPDONG'),
    (N'NHANSU_QUATRINH_CONGTAC'),
    (N'NHANSU_QUATRINH_LICHSU'),
    (N'NHANSU_VITRICONGTAC'),
    (N'THONGTINNHANSU_PHUCAP');
INSERT ##B3_P (Bang) VALUES
    (N'HR_NGUOIPHUTHUOC'),
    (N'HR_KHAUTRU_GIACANH'),
    (N'NHANSU_QUANHEGIADINH'),
    (N'NHANSU_QUATRINHDAOTAO'),
    (N'NHANSU_KYNANG'),
    (N'NHANSU_NUOCNGOAI_DADI'),
    (N'NHANSU_LICHSU_PHAPLUAT'),
    (N'HR_NHANSU_TUSUA_DEXUAT');
GO
/* ---------- 1. Hàm lọc (tạo nếu chưa có; muốn sửa thân hàm: chạy PHỤC HỒI LỌC trước) ---------- */
IF OBJECT_ID('dbo.fn_RLS_NhanSuDong') IS NULL EXEC (N'
/* B3a: lọc dòng nhân sự / lương theo đơn vị CỦA DÒNG; DonViId NULL = đơn vị chính của người (như fn_RLS_NhanSu) */
CREATE FUNCTION dbo.fn_RLS_NhanSuDong(@NhanSuId uniqueidentifier, @DonViId uniqueidentifier)
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN
    SELECT 1 AS ok
    WHERE SESSION_CONTEXT(N''UserId'') IS NULL
       OR @NhanSuId IS NULL
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI cur
                  WHERE cur.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N''UserId''))
                    AND cur.IsDangChon = 1 AND cur.IsActived = 1
                    AND (cur.IsXemTatCa = 1
                         OR (@DonViId IS NOT NULL AND @DonViId = cur.DonViId)
                         OR (@DonViId IS NULL AND EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n
                                                          WHERE n.Id = @NhanSuId AND (n.DonViId IS NULL OR n.DonViId = cur.DonViId)))))
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN t
                  WHERE t.Id = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N''UserId'')) AND t.NhanSuId = @NhanSuId);');
GO
IF OBJECT_ID('dbo.fn_RLS_NhanSuCaNhan') IS NULL EXEC (N'
/* B3a: thông tin cá nhân dùng chung — thấy khi thấy được hồ sơ người (fn_RLS_HoSo: đơn vị chính hoặc đơn vị có quan hệ làm việc) */
CREATE FUNCTION dbo.fn_RLS_NhanSuCaNhan(@NhanSuId uniqueidentifier)
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN
    SELECT 1 AS ok
    WHERE SESSION_CONTEXT(N''UserId'') IS NULL
       OR @NhanSuId IS NULL
       OR EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n CROSS APPLY dbo.fn_RLS_HoSo(n.Id, n.DonViId) h WHERE n.Id = @NhanSuId)
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN t
                  WHERE t.Id = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N''UserId'')) AND t.NhanSuId = @NhanSuId);');
GO
/* ---------- 2. Cột DonViId + mặc định + khoá ngoại ---------- */
DECLARE @b sysname, @s nvarchar(max), @n int = 0;
DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT Bang FROM ##B3_D WHERE OBJECT_ID(N'dbo.' + Bang, 'U') IS NOT NULL;
OPEN c; FETCH NEXT FROM c INTO @b;
WHILE @@FETCH_STATUS = 0
BEGIN
    IF COL_LENGTH(N'dbo.' + @b, 'DonViId') IS NULL
    BEGIN
        SET @s = N'ALTER TABLE dbo.' + QUOTENAME(@b) + N' ADD DonViId uniqueidentifier NULL CONSTRAINT ' + QUOTENAME(N'DF_' + @b + N'_DonViId')
               + N' DEFAULT (dbo.fn_HR_LUONG_DonViPhamVi()) CONSTRAINT ' + QUOTENAME(N'FK_' + @b + N'_DonViId') + N' REFERENCES dbo.DM_DONVI(Id);';
        EXEC (@s); SET @n += 1;
    END
    FETCH NEXT FROM c INTO @b;
END
CLOSE c; DEALLOCATE c;
SELECT N'Thêm cột DonViId' AS Muc, @n AS SoBang;
GO
/* ---------- 3. Đổi hàm lọc ---------- */
DECLARE @b sysname, @s nvarchar(max), @n int = 0;
DECLARE c CURSOR LOCAL FAST_FORWARD FOR
    SELECT Bang FROM ##B3_D UNION SELECT N'HR_NHANSU_DOTLAMVIEC';
OPEN c; FETCH NEXT FROM c INTO @b;
WHILE @@FETCH_STATUS = 0
BEGIN
    IF EXISTS (SELECT 1 FROM sys.security_predicates p JOIN sys.security_policies s ON s.object_id = p.object_id
               WHERE s.name = N'pol_DaDonVi_NhanSu' AND p.target_object_id = OBJECT_ID(N'dbo.' + @b) AND p.predicate_type = 0
                 AND p.predicate_definition NOT LIKE N'%fn_RLS_NhanSuDong%')
       AND COL_LENGTH(N'dbo.' + @b, 'DonViId') IS NOT NULL AND COL_LENGTH(N'dbo.' + @b, 'NhanSuId') IS NOT NULL
    BEGIN
        SET @s = N'ALTER SECURITY POLICY dbo.pol_DaDonVi_NhanSu ALTER FILTER PREDICATE dbo.fn_RLS_NhanSuDong(NhanSuId, DonViId) ON dbo.' + QUOTENAME(@b) + N';';
        EXEC (@s); SET @n += 1;
    END
    FETCH NEXT FROM c INTO @b;
END
CLOSE c; DEALLOCATE c;
SELECT N'Lọc theo đơn vị của dòng' AS Muc, @n AS SoBang;
GO
DECLARE @b sysname, @s nvarchar(max), @n int = 0;
DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT Bang FROM ##B3_P;
OPEN c; FETCH NEXT FROM c INTO @b;
WHILE @@FETCH_STATUS = 0
BEGIN
    IF EXISTS (SELECT 1 FROM sys.security_predicates p JOIN sys.security_policies s ON s.object_id = p.object_id
               WHERE s.name = N'pol_DaDonVi_NhanSu' AND p.target_object_id = OBJECT_ID(N'dbo.' + @b) AND p.predicate_type = 0
                 AND p.predicate_definition NOT LIKE N'%fn_RLS_NhanSuCaNhan%')
    BEGIN
        SET @s = N'ALTER SECURITY POLICY dbo.pol_DaDonVi_NhanSu ALTER FILTER PREDICATE dbo.fn_RLS_NhanSuCaNhan(NhanSuId) ON dbo.' + QUOTENAME(@b) + N';';
        EXEC (@s); SET @n += 1;
    END
    FETCH NEXT FROM c INTO @b;
END
CLOSE c; DEALLOCATE c;
SELECT N'Lọc thông tin cá nhân theo hồ sơ' AS Muc, @n AS SoBang;
GO
/* ---------- 4. Kiểm ---------- */
SELECT N'Bảng lọc theo dòng' AS Muc, COUNT(*) AS SoBang FROM sys.security_predicates WHERE predicate_definition LIKE N'%fn_RLS_NhanSuDong%'
UNION ALL SELECT N'Bảng thông tin cá nhân', COUNT(*) FROM sys.security_predicates WHERE predicate_definition LIKE N'%fn_RLS_NhanSuCaNhan%'
UNION ALL SELECT N'Bảng còn lọc theo người (fn_RLS_NhanSu)', COUNT(*) FROM sys.security_predicates WHERE predicate_definition LIKE N'%fn_RLS_NhanSu]%';
DROP TABLE ##B3_D; DROP TABLE ##B3_P;
GO
/* ===================== PHỤC HỒI LỌC (chỉ chạy khi cần tắt khẩn — bỏ chú thích) =====================
DECLARE @s nvarchar(max) = N'';
SELECT @s += N'ALTER SECURITY POLICY dbo.pol_DaDonVi_NhanSu ALTER FILTER PREDICATE dbo.fn_RLS_NhanSu(NhanSuId) ON '
           + QUOTENAME(OBJECT_SCHEMA_NAME(target_object_id)) + N'.' + QUOTENAME(OBJECT_NAME(target_object_id)) + N';' + CHAR(10)
FROM sys.security_predicates WHERE predicate_definition LIKE N'%fn_RLS_NhanSuDong%' OR predicate_definition LIKE N'%fn_RLS_NhanSuCaNhan%';
EXEC (@s);
-- gỡ hẳn: DROP FUNCTION dbo.fn_RLS_NhanSuDong, dbo.fn_RLS_NhanSuCaNhan; cột DonViId: ALTER TABLE … DROP CONSTRAINT DF_…/FK_…, DROP COLUMN DonViId
   ================================================================================================== */
