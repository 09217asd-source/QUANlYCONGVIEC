/* =====================================================================
   ĐA ĐƠN VỊ — CẤU HÌNH RIÊNG ĐƠN VỊ (12/12/2026) — chủ dự án: «Làm cấu hình riêng đơn vị trên DEV».
   Nền Đợt 4d: HT_CAUHINH_DONVI (+_LS), fn_HT_CauHinh. Tệp này NỐI vào chỗ đọc + màn Cấu hình chung:
   1) HT_CAUHINH_KHOA_DONVI — danh sách khoá ĐƯỢC đặt riêng theo đơn vị (khoá nghiệp vụ: nhắc, chấm công, lương, tài chính, BGĐ…).
      Khoá toàn hệ thống (ADMIN_LA_CEO, QUYEN_TOAN_MENU, NHOMQUYEN_MACDINH, PHANCONG_QUYEN, RASOAT_QUYEN, ZALO_*, CC_MAY_ZK,
      DANHGIA_CHUCNANG, TK_TUKHOA_NGHI, TVCV_*, HOSO_UYQUYEN…) KHÔNG có trong danh sách → luôn dùng giá trị chung.
   2) vw_HT_CauHinhHieuLuc — giống HT_CAUHINH_CHUNG nhưng GiaTri = giá trị riêng của đơn vị người gọi đang chọn (nếu khoá được phép
      và đơn vị đã đặt), ngược lại giá trị chung. Không có phiên (job nền, SSMS) → giá trị chung = như cũ.
   3) Mọi thủ tục / hàm CHỈ ĐỌC HT_CAUHINH_CHUNG (FROM / JOIN) đổi sang đọc view — trừ: thủ tục có GHI vào HT_CAUHINH_CHUNG
      (tránh ghi giá trị đơn vị ngược vào giá trị chung), sp_HT_CauHinhChung_Doc/_Luu, sp_HT_CauHinhDonVi, fn_HT_CauHinh,
      fn_HT_LaCeo / fn_HT_QuyenToanMenu / fn_HT_NhomQuyen_MacDinh (toàn hệ thống). Sao lưu định nghĩa _bk_cauhinhdv_DinhNghia_20261212.
   4) sp_HT_CauHinhChung_Doc / _Luu thêm @iDonViId (mặc định NULL = như cũ): đọc / lưu giá trị riêng đơn vị.
      Lưu riêng: ceo tập đoàn, admin hoặc CEO còn hiệu lực của đúng đơn vị đó; khoá phải được phép; ghi HT_CAUHINH_DONVI_LS.
   5) sp_HT_CauHinhChung_DonVi: DONVI (đơn vị + khoá được phép + khoá đã đặt riêng của một đơn vị) · XOA (về giá trị chung).
   Mặc định KHÔNG đổi gì khi chưa đơn vị nào đặt riêng (bảng HT_CAUHINH_DONVI trống).
   CHƯA: job nền chạy theo từng đơn vị (job không có phiên → dùng giá trị chung); 16 thủ tục có ghi cấu hình vẫn đọc giá trị chung.
   Idempotent. Chạy: DEV 12/12/2026 · PROD 12/12/2026 (chủ dự án «Chạy PROD»; md5 6/6 khớp DEV).
   ===================================================================== */
SET NOCOUNT ON; SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON;
GO
IF OBJECT_ID('dbo.HT_CAUHINH_KHOA_DONVI') IS NULL
    CREATE TABLE dbo.HT_CAUHINH_KHOA_DONVI (Khoa varchar(100) NOT NULL CONSTRAINT PK_HT_CAUHINH_KHOA_DONVI PRIMARY KEY, GhiChu nvarchar(300) NULL);
INSERT dbo.HT_CAUHINH_KHOA_DONVI (Khoa)
SELECT v.k FROM (VALUES ('BAN_GIAMDOC'),('CC_DUAN_TUANTHU'),('CC_HAN_CHOT'),('CC_NHAC_TUDONG'),('CC_XACNHAN_TUDONG'),('CL_NHAC_THIEUBUOI'),
    ('CV_CUOITHANG'),('CV_NGOAILE_MOC'),('DACT_CHUCNANG_MACDINH'),('DUAN_TB_THAMQUYEN'),('DUYET_CHUNG'),('HS_NHAC_HETHAN'),('LUONG_BATTHUONG'),
    ('LUONG_CHISAI'),('LUONG_DUAN'),('NHAC_BOSUNG'),('NHAC_NGAYTRUOC'),('NHAC_SUKIEN_NV'),('NHAC_THIEUGIO'),('QCV_CANHBAO_NHAC'),('TC_CHUACHI'),
    ('TC_VANHANH'),('TRUYTHU_CUOINAM'),('VH_BAOCAO'),('VH_PHANBO_CPC')) v(k)
WHERE NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_KHOA_DONVI x WHERE x.Khoa = v.k);
GO
CREATE OR ALTER VIEW dbo.vw_HT_CauHinhHieuLuc
AS
/* Cấu hình hiệu lực theo đơn vị người gọi đang chọn — xem đầu tệp dadonvi_cauhinh_donvi_12-12.sql */
SELECT g.Khoa, COALESCE(d.GiaTri, g.GiaTri) AS GiaTri, g.MoTa,
       CASE WHEN d.Khoa IS NULL THEN g.NguoiSua ELSE d.NguoiSua END AS NguoiSua,
       CASE WHEN d.Khoa IS NULL THEN g.NgaySua ELSE d.NgaySua END AS NgaySua
FROM dbo.HT_CAUHINH_CHUNG g
LEFT JOIN dbo.HT_CAUHINH_DONVI d ON d.Khoa = g.Khoa AND d.DonViId = dbo.fn_DonViHienHanh()
                               AND EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_KHOA_DONVI k WHERE k.Khoa = g.Khoa);
GO
CREATE OR ALTER FUNCTION dbo.fn_HT_CauHinh (@Khoa varchar(100))
RETURNS nvarchar(max)
AS
BEGIN
    /* Đợt 4d + 12/12: giá trị hiệu lực (riêng đơn vị đang chọn nếu khoá được phép, ngược lại chung) */
    RETURN (SELECT TOP 1 GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = @Khoa);
END
GO
CREATE OR ALTER FUNCTION dbo.fn_HT_CauHinhDonVi_DuocSua (@u nvarchar(256), @DonVi uniqueidentifier)
RETURNS bit
AS
BEGIN
    /* ceo tập đoàn, admin, hoặc CEO còn hiệu lực của đơn vị @DonVi */
    IF dbo.fn_HT_LaCeo(@u) = 1 OR LTRIM(RTRIM(@u)) = 'admin' RETURN 1;
    IF EXISTS (SELECT 1 FROM dbo.HT_DONVI_LANHDAO l JOIN dbo.TAIKHOAN t ON t.Id = l.TaiKhoanId
               WHERE t.UserName = LTRIM(RTRIM(@u)) AND l.DonViId = @DonVi AND l.VaiTro = 'CEO' AND l.IsActived = 1
                 AND l.TuNgay <= CAST(GETDATE() AS date) AND (l.DenNgay IS NULL OR l.DenNgay >= CAST(GETDATE() AS date)))
        RETURN 1;
    RETURN 0;
END
GO
IF OBJECT_ID('tempdb..#ChayAlter') IS NOT NULL DROP PROCEDURE #ChayAlter;
GO
CREATE PROCEDURE #ChayAlter @d nvarchar(max)
AS
BEGIN
    /* đổi lệnh CREATE [OR ALTER] FUNCTION|PROC|VIEW đầu tiên (bỏ chữ CREATE trong chú thích) thành ALTER rồi chạy */
    DECLARE @k int = 0, @p int = 0, @sau nvarchar(60), @dai int;
    WHILE 1 = 1
    BEGIN
        SET @k = CHARINDEX('CREATE', @d, @k + 1);
        IF @k = 0 BREAK;
        SET @sau = UPPER(LTRIM(REPLACE(REPLACE(REPLACE(SUBSTRING(@d, @k + 6, 60), CHAR(13), ' '), CHAR(10), ' '), CHAR(9), ' ')));
        IF @sau LIKE 'OR ALTER %' SET @sau = LTRIM(SUBSTRING(@sau, 10, 60));
        IF @sau LIKE 'FUNCTION%' OR @sau LIKE 'PROC%' OR @sau LIKE 'VIEW%' BEGIN SET @p = @k; BREAK; END
    END
    IF @p = 0 THROW 52420, N'Không tìm thấy lệnh CREATE.', 1;
    SET @sau = UPPER(REPLACE(REPLACE(REPLACE(SUBSTRING(@d, @p, 40), CHAR(13), ' '), CHAR(10), ' '), CHAR(9), ' '));
    SET @dai = CASE WHEN LTRIM(SUBSTRING(@sau, 7, 40)) LIKE 'OR ALTER %'
                    THEN 6 + (LEN(SUBSTRING(@sau, 7, 40)) - LEN(LTRIM(SUBSTRING(@sau, 7, 40)))) + 9 ELSE 6 END;
    SET @d = STUFF(@d, @p, @dai, 'ALTER ');
    EXEC (@d);
END
GO
/* 3) đổi chỗ chỉ đọc sang view — sao lưu định nghĩa */
IF OBJECT_ID('dbo._bk_cauhinhdv_DinhNghia_20261212') IS NULL
    SELECT OBJECT_NAME(m.object_id) AS Ten, m.definition AS DinhNghia, GETDATE() AS Ngay INTO dbo._bk_cauhinhdv_DinhNghia_20261212
    FROM sys.sql_modules m WHERE m.definition LIKE '%HT_CAUHINH_CHUNG%';
GO
DECLARE @Giu TABLE (Ten sysname PRIMARY KEY);
INSERT @Giu VALUES ('sp_HT_CauHinhChung_Doc'),('sp_HT_CauHinhChung_Luu'),('sp_HT_CauHinhDonVi'),('sp_HT_CauHinhChung_DonVi'),('fn_HT_CauHinh'),
    ('fn_HT_LaCeo'),('fn_HT_QuyenToanMenu'),('fn_HT_NhomQuyen_MacDinh'),('vw_HT_CauHinhHieuLuc'),('fn_HT_CauHinhDonVi_DuocSua');
DECLARE @t sysname, @d nvarchar(max), @n nvarchar(max), @moi nvarchar(max), @dem int = 0, @bo int = 0;
DECLARE cu CURSOR LOCAL FAST_FORWARD FOR
    SELECT OBJECT_NAME(m.object_id), m.definition FROM sys.sql_modules m
    WHERE m.definition LIKE '%HT_CAUHINH_CHUNG%' AND OBJECT_NAME(m.object_id) NOT IN (SELECT Ten FROM @Giu)
      AND OBJECTPROPERTY(m.object_id, 'IsSchemaBound') = 0;
OPEN cu; FETCH NEXT FROM cu INTO @t, @d;
WHILE @@FETCH_STATUS = 0
BEGIN
    -- có GHI vào HT_CAUHINH_CHUNG → giữ đọc giá trị chung
    SET @n = ' ' + REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(@d, CHAR(13), ' '), CHAR(10), ' '), CHAR(9), ' '), '[dbo].[HT_CAUHINH_CHUNG]', 'dbo.HT_CAUHINH_CHUNG'), '(', ' (') + ' ';
    WHILE CHARINDEX('  ', @n) > 0 SET @n = REPLACE(@n, '  ', ' ');
    SET @n = REPLACE(@n, ' dbo.HT_CAUHINH_CHUNG ', ' HT_CAUHINH_CHUNG ');
    IF @n LIKE '% UPDATE HT_CAUHINH_CHUNG %' OR @n LIKE '% INSERT HT_CAUHINH_CHUNG %' OR @n LIKE '% INSERT INTO HT_CAUHINH_CHUNG %'
       OR @n LIKE '% MERGE HT_CAUHINH_CHUNG %' OR @n LIKE '% MERGE INTO HT_CAUHINH_CHUNG %'
       OR @n LIKE '% DELETE HT_CAUHINH_CHUNG %' OR @n LIKE '% DELETE FROM HT_CAUHINH_CHUNG %'
        SET @bo += 1;
    ELSE
    BEGIN
        SET @moi = @d;
        -- FROM/JOIN [dbo.]HT_CAUHINH_CHUNG (không phải _LS) → dbo.vw_HT_CauHinhHieuLuc
        SET @moi = REPLACE(REPLACE(REPLACE(REPLACE(@moi, 'dbo.HT_CAUHINH_CHUNG_', '§§LS§§'), 'dbo.HT_CAUHINH_CHUNG', 'dbo.vw_HT_CauHinhHieuLuc'), '§§LS§§', 'dbo.HT_CAUHINH_CHUNG_'), '[dbo].[HT_CAUHINH_CHUNG]', 'dbo.vw_HT_CauHinhHieuLuc');
        SET @moi = REPLACE(REPLACE(@moi, 'FROM HT_CAUHINH_CHUNG ', 'FROM dbo.vw_HT_CauHinhHieuLuc '), 'JOIN HT_CAUHINH_CHUNG ', 'JOIN dbo.vw_HT_CauHinhHieuLuc ');
        IF @moi <> @d
        BEGIN
            EXEC #ChayAlter @moi;
            SET @dem += 1;
        END
    END
    FETCH NEXT FROM cu INTO @t, @d;
END
CLOSE cu; DEALLOCATE cu;
PRINT CONCAT(N'Đổi sang view: ', @dem, N' · giữ đọc chung (có ghi): ', @bo);
GO
/* 4) Doc / Luu thêm @iDonViId */
DECLARE @d nvarchar(max) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_HT_CauHinhChung_Doc'));
IF @d NOT LIKE '%@iDonViId%'
BEGIN
    SET @d = REPLACE(@d, '@iKhoa VARCHAR(100)' + CHAR(13) + CHAR(10) + 'AS', '@iKhoa VARCHAR(100), @iDonViId UNIQUEIDENTIFIER = NULL' + CHAR(13) + CHAR(10) + 'AS');
    IF @d NOT LIKE '%@iDonViId UNIQUEIDENTIFIER = NULL%' SET @d = REPLACE(@d, '@iKhoa VARCHAR(100)' + CHAR(10) + 'AS', '@iKhoa VARCHAR(100), @iDonViId UNIQUEIDENTIFIER = NULL' + CHAR(10) + 'AS');
    SET @d = REPLACE(@d, 'SELECT Khoa, GiaTri, MoTa, NguoiSua, NgaySua FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = @iKhoa;',
        '-- 12/12/2026 đa đơn vị: @iDonViId → giá trị riêng của đơn vị (khoá được phép) nếu đã đặt, kèm cờ RiengDonVi / DuocDatRieng
    SELECT g.Khoa, COALESCE(d.GiaTri, g.GiaTri) GiaTri, g.MoTa, CASE WHEN d.Khoa IS NULL THEN g.NguoiSua ELSE d.NguoiSua END NguoiSua,
           CASE WHEN d.Khoa IS NULL THEN g.NgaySua ELSE d.NgaySua END NgaySua, CAST(CASE WHEN d.Khoa IS NULL THEN 0 ELSE 1 END AS bit) RiengDonVi,
           CAST(CASE WHEN k.Khoa IS NULL THEN 0 ELSE 1 END AS bit) DuocDatRieng, g.GiaTri GiaTriChung
    FROM dbo.HT_CAUHINH_CHUNG g LEFT JOIN dbo.HT_CAUHINH_KHOA_DONVI k ON k.Khoa = g.Khoa
    LEFT JOIN dbo.HT_CAUHINH_DONVI d ON d.Khoa = g.Khoa AND d.DonViId = @iDonViId AND k.Khoa IS NOT NULL
    WHERE g.Khoa = @iKhoa;');
    IF @d NOT LIKE '%RiengDonVi%' THROW 52421, N'Không sửa được sp_HT_CauHinhChung_Doc (mẫu không khớp).', 1;
    EXEC #ChayAlter @d;
END
GO
DECLARE @d nvarchar(max) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_HT_CauHinhChung_Luu'));
IF @d NOT LIKE '%@iDonViId%'
BEGIN
    SET @d = REPLACE(@d, '@iGiaTri NVARCHAR(MAX)', '@iGiaTri NVARCHAR(MAX), @iDonViId UNIQUEIDENTIFIER = NULL');
    SET @d = STUFF(@d, CHARINDEX('IF ISJSON(@iGiaTri) = 0 THROW 51701', @d), 0,
'IF ISJSON(@iGiaTri) = 0 THROW 51701, N''Giá trị cấu hình không hợp lệ.'', 1;
    -- 12/12/2026 đa đơn vị: lưu giá trị RIÊNG của đơn vị (không đụng giá trị chung)
    IF @iDonViId IS NOT NULL
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_KHOA_DONVI WHERE Khoa = @iKhoa) THROW 52422, N''Cấu hình này dùng chung toàn hệ thống, không đặt riêng theo đơn vị.'', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.DM_DONVI WHERE Id = @iDonViId) THROW 52414, N''Đơn vị không tồn tại.'', 1;
        IF dbo.fn_HT_CauHinhDonVi_DuocSua(@iUserName, @iDonViId) = 0 THROW 52412, N''Chỉ ceo tập đoàn, admin hoặc CEO của đơn vị này được sửa cấu hình đơn vị.'', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = @iKhoa) THROW 52413, N''Khoá cấu hình không có trong Cấu hình chung.'', 1;
        DECLARE @dvCu nvarchar(max) = (SELECT GiaTri FROM dbo.HT_CAUHINH_DONVI WHERE Khoa = @iKhoa AND DonViId = @iDonViId);
        BEGIN TRAN;
        INSERT dbo.HT_CAUHINH_DONVI_LS (Khoa, DonViId, HanhDong, GiaTriCu, GiaTriMoi, Nguoi) VALUES (@iKhoa, @iDonViId, ''LUU'', @dvCu, @iGiaTri, @iUserName);
        UPDATE dbo.HT_CAUHINH_DONVI SET GiaTri = @iGiaTri, NguoiSua = @iUserName, NgaySua = GETDATE() WHERE Khoa = @iKhoa AND DonViId = @iDonViId;
        IF @@ROWCOUNT = 0 INSERT dbo.HT_CAUHINH_DONVI (Khoa, DonViId, GiaTri, NguoiSua) VALUES (@iKhoa, @iDonViId, @iGiaTri, @iUserName);
        COMMIT;
        SELECT Khoa, GiaTri, NgaySua FROM dbo.HT_CAUHINH_DONVI WHERE Khoa = @iKhoa AND DonViId = @iDonViId;
        RETURN;
    END
    ');
    IF @d NOT LIKE '%fn_HT_CauHinhDonVi_DuocSua%' THROW 52423, N'Không sửa được sp_HT_CauHinhChung_Luu (mẫu không khớp).', 1;
    EXEC #ChayAlter @d;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HT_CauHinhChung_DonVi
    @iUserName varchar(256), @iJson nvarchar(max)
AS
BEGIN
    /* 12/12/2026 — màn Cấu hình chung theo đơn vị: DONVI {DonViId?} · XOA {DonViId, Khoa} (về giá trị chung) */
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @HD varchar(10) = UPPER(ISNULL(JSON_VALUE(@iJson, '$.HanhDong'), 'DONVI')),
            @DonVi uniqueidentifier = TRY_CONVERT(uniqueidentifier, JSON_VALUE(@iJson, '$.DonViId')),
            @Khoa varchar(100) = JSON_VALUE(@iJson, '$.Khoa');
    IF @HD NOT IN ('DONVI', 'XOA') THROW 52424, N'Thao tác không hợp lệ.', 1;
    IF @HD = 'XOA'
    BEGIN
        IF dbo.fn_HT_CauHinhDonVi_DuocSua(@iUserName, @DonVi) = 0 THROW 52412, N'Chỉ ceo tập đoàn, admin hoặc CEO của đơn vị này được sửa cấu hình đơn vị.', 1;
        BEGIN TRAN;
        INSERT dbo.HT_CAUHINH_DONVI_LS (Khoa, DonViId, HanhDong, GiaTriCu, GiaTriMoi, Nguoi)
        SELECT Khoa, DonViId, 'XOA', GiaTri, NULL, @iUserName FROM dbo.HT_CAUHINH_DONVI WHERE Khoa = @Khoa AND DonViId = @DonVi;
        DELETE dbo.HT_CAUHINH_DONVI WHERE Khoa = @Khoa AND DonViId = @DonVi;
        COMMIT;
    END
    SELECT (SELECT d.Id, LTRIM(d.TenGoi) TenGoi,
                   CAST(dbo.fn_HT_CauHinhDonVi_DuocSua(@iUserName, d.Id) AS bit) DuocSua,
                   (SELECT COUNT(*) FROM dbo.HT_CAUHINH_DONVI c WHERE c.DonViId = d.Id) SoRieng
            FROM dbo.DM_DONVI d
            WHERE ISNULL(d.IsDeleted, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.DonViId = d.Id AND m.IsActived = 1)
            ORDER BY CASE WHEN d.IsDefault = 1 THEN 0 ELSE 1 END, d.TenGoi FOR JSON PATH) AS DonVi,
           (SELECT Khoa FROM dbo.HT_CAUHINH_KHOA_DONVI ORDER BY Khoa FOR JSON PATH) AS Khoa,
           (SELECT c.Khoa, c.NguoiSua, c.NgaySua FROM dbo.HT_CAUHINH_DONVI c WHERE c.DonViId = @DonVi ORDER BY c.Khoa FOR JSON PATH) AS Rieng;
END
GO
/* PHỤC HỒI:
   - Thủ tục / hàm: ALTER lại từ _bk_cauhinhdv_DinhNghia_20261212 (đổi CREATE → ALTER) — hoặc REPLACE 'dbo.vw_HT_CauHinhHieuLuc' → 'dbo.HT_CAUHINH_CHUNG' trên định nghĩa hiện tại.
   - Doc / Luu: ALTER lại từ bảng sao lưu.
   - Tắt nhanh mà không sửa thủ tục: DELETE dbo.HT_CAUHINH_KHOA_DONVI (view trả giá trị chung cho mọi khoá). */
