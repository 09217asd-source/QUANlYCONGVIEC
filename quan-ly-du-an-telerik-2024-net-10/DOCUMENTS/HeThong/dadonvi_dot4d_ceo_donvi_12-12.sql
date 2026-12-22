/* =====================================================================
   ĐA ĐƠN VỊ — ĐỢT 4d (12/12/2026): «CEO / BAN GIÁM ĐỐC CỦA ĐƠN VỊ» + CẤU HÌNH GHI ĐÈ THEO ĐƠN VỊ
   Chủ dự án 12/12: «Làm Đợt 4d trên DEV». Thiết kế: báo cáo DeXuat_DaDonVi_ChoThue_12-12.md mục 10.2 / 12.14.
   MẶC ĐỊNH KHÔNG ĐỔI GÌ: bảng lãnh đạo đơn vị trống → mọi thủ tục trả lời quyền đúng như cũ.
   1) HT_DONVI_LANHDAO (+_LS): tài khoản là CEO / BGD của một đơn vị, có hiệu lực theo ngày. Gán / bỏ qua
      sp_HT_DonVi_LanhDao (DS · GAN · BO · LS) — chỉ ceo tập đoàn (fn_HT_LaCeo) ở chế độ «xem tất cả» hoặc SSMS.
   2) dbo.fn_HT_LaCeoDonVi(@u) = fn_HT_LaCeo(@u) HOẶC @u là CEO còn hiệu lực của ĐÚNG đơn vị đang chọn và tài khoản đó
      KHÔNG «xem tất cả» (quyền ceo bị RLS giới hạn trong đơn vị mình).
   3) Các thủ tục / hàm dữ liệu nghiệp vụ (chấm công, công việc, dự án, điểm, thưởng, tài chính dự án…) đổi lời gọi
      fn_HT_LaCeo( → fn_HT_LaCeoDonVi( (chỉ đổi tên hàm, cùng tham số / kiểu trả về; sao lưu định nghĩa _bk_4d_DinhNghia_20261212).
      GIỮ fn_HT_LaCeo (chỉ ceo tập đoàn) ở thủ tục toàn hệ thống: cấu hình chung, phân quyền / rà soát quyền / quyền riêng,
      gắn người vào đơn vị, sổ mã nhân sự / mã chấm công, công thức thưởng, quyền gửi thông báo nhanh.
   4) HT_CAUHINH_DONVI (+_LS) + dbo.fn_HT_CauHinh(@Khoa) (giá trị đơn vị đang chọn nếu có, ngược lại giá trị chung) +
      sp_HT_CauHinhDonVi (DS · LUU · XOA): ceo tập đoàn mọi đơn vị, CEO đơn vị cho đơn vị mình. CHƯA nối vào chỗ đọc cấu hình
      (thủ tục đang đọc HT_CAUHINH_CHUNG trực tiếp) — nối từng khoá khi chủ dự án chọn.
   Thủ tục tạo lại sau 4d (script khác CREATE OR ALTER với fn_HT_LaCeo) chỉ mất phần «CEO đơn vị» — chạy lại tệp này (idempotent).
   CHƯA làm: ~120 thủ tục viết cứng 'ceo' (phần lớn là tìm tài khoản ceo để gửi nhắc) — giữ ceo tập đoàn; job nền theo đơn vị.
   Idempotent. Chạy: DEV 12/12/2026 ✓ (3 lần; 69 thủ tục / hàm đổi sang fn_HT_LaCeoDonVi — so định nghĩa trước / sau chỉ khác tên hàm (sp_CV_NgoaiLe phiên khác sửa xen giữa, đã giữ bản của họ); giữ fn_HT_LaCeo 15 chỗ toàn hệ thống; 135/135 tài khoản fn_HT_LaCeo = fn_HT_LaCeoDonVi khi bảng trống; thử: sontc / admin (DEV ADMIN_LA_CEO tắt) gán bị 52402, gán nhidh4 CEO Golf → LaCeoDonVi 1, LaCeo 0; nhidh4 đặt cấu hình riêng Golf được, HINOVA bị 52412, fn_HT_CauHinh nhidh4 ra giá trị Golf / sontc ra giá trị chung; nhidh4 tự gán bị 52402; bỏ → 0; dữ liệu thử đã dọn) · PROD 12/12/2026 ✓ (chủ dự án «Chạy PROD»; 2 lần; 68 thủ tục / hàm đổi, so định nghĩa chỉ khác tên hàm; 128/128 tài khoản fn_HT_LaCeo = fn_HT_LaCeoDonVi; md5 4 đối tượng mới = DEV; chênh DEV chỉ do sp_CC_May_NhacChuaGan (chỉ có ở DEV, phiên khác) và sp_HT_DaDonVi_XemTatCa (4e chưa chạy PROD); bảng lãnh đạo / cấu hình đơn vị trống).
   ===================================================================== */
SET NOCOUNT ON; SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON;
GO
IF OBJECT_ID('dbo.HT_DONVI_LANHDAO') IS NULL
    CREATE TABLE dbo.HT_DONVI_LANHDAO (
        Id uniqueidentifier NOT NULL CONSTRAINT PK_HT_DONVI_LANHDAO PRIMARY KEY DEFAULT NEWID(),
        DonViId uniqueidentifier NOT NULL CONSTRAINT FK_HT_DONVI_LANHDAO_DonVi REFERENCES dbo.DM_DONVI(Id),
        TaiKhoanId uniqueidentifier NOT NULL CONSTRAINT FK_HT_DONVI_LANHDAO_TaiKhoan REFERENCES dbo.TAIKHOAN(Id),
        VaiTro varchar(10) NOT NULL CONSTRAINT CK_HT_DONVI_LANHDAO_VaiTro CHECK (VaiTro IN ('CEO', 'BGD')),
        TuNgay date NOT NULL CONSTRAINT DF_HT_DONVI_LANHDAO_TuNgay DEFAULT CAST(GETDATE() AS date),
        DenNgay date NULL,
        IsActived bit NOT NULL CONSTRAINT DF_HT_DONVI_LANHDAO_IsActived DEFAULT 1,
        GhiChu nvarchar(500) NULL,
        NguoiTao nvarchar(256) NULL, NgayTao datetime NOT NULL CONSTRAINT DF_HT_DONVI_LANHDAO_NgayTao DEFAULT GETDATE(),
        NguoiSua nvarchar(256) NULL, NgaySua datetime NULL);
IF OBJECT_ID('dbo.HT_DONVI_LANHDAO_LS') IS NULL
    CREATE TABLE dbo.HT_DONVI_LANHDAO_LS (
        Id uniqueidentifier NOT NULL CONSTRAINT PK_HT_DONVI_LANHDAO_LS PRIMARY KEY DEFAULT NEWID(),
        LanhDaoId uniqueidentifier NOT NULL, HanhDong varchar(10) NOT NULL, TruocJson nvarchar(max) NULL, SauJson nvarchar(max) NULL,
        LyDo nvarchar(500) NULL, Nguoi nvarchar(256) NULL, Ngay datetime NOT NULL CONSTRAINT DF_HT_DONVI_LANHDAO_LS_Ngay DEFAULT GETDATE());
IF OBJECT_ID('dbo.HT_CAUHINH_DONVI') IS NULL
    CREATE TABLE dbo.HT_CAUHINH_DONVI (
        Khoa varchar(100) NOT NULL, DonViId uniqueidentifier NOT NULL CONSTRAINT FK_HT_CAUHINH_DONVI_DonVi REFERENCES dbo.DM_DONVI(Id),
        GiaTri nvarchar(max) NULL, NguoiSua nvarchar(256) NULL, NgaySua datetime NOT NULL CONSTRAINT DF_HT_CAUHINH_DONVI_NgaySua DEFAULT GETDATE(),
        CONSTRAINT PK_HT_CAUHINH_DONVI PRIMARY KEY (Khoa, DonViId));
IF OBJECT_ID('dbo.HT_CAUHINH_DONVI_LS') IS NULL
    CREATE TABLE dbo.HT_CAUHINH_DONVI_LS (
        Id uniqueidentifier NOT NULL CONSTRAINT PK_HT_CAUHINH_DONVI_LS PRIMARY KEY DEFAULT NEWID(),
        Khoa varchar(100) NOT NULL, DonViId uniqueidentifier NOT NULL, HanhDong varchar(10) NOT NULL,
        GiaTriCu nvarchar(max) NULL, GiaTriMoi nvarchar(max) NULL, Nguoi nvarchar(256) NULL,
        Ngay datetime NOT NULL CONSTRAINT DF_HT_CAUHINH_DONVI_LS_Ngay DEFAULT GETDATE());
GO
CREATE OR ALTER FUNCTION dbo.fn_HT_LaCeoDonVi (@u NVARCHAR(256))
RETURNS BIT
AS
BEGIN
    /* Đợt 4d — ceo tập đoàn (fn_HT_LaCeo) hoặc CEO còn hiệu lực của đúng đơn vị tài khoản đang chọn (không «xem tất cả»).
       Bảng HT_DONVI_LANHDAO trống → giống hệt fn_HT_LaCeo. */
    IF dbo.fn_HT_LaCeo(@u) = 1 RETURN 1;
    IF EXISTS (SELECT 1
               FROM dbo.TAIKHOAN t
               JOIN dbo.TAIKHOAN_DONVI m ON m.TaiKhoanId = t.Id AND m.IsDangChon = 1 AND m.IsActived = 1 AND ISNULL(m.IsXemTatCa, 0) = 0
               JOIN dbo.HT_DONVI_LANHDAO l ON l.TaiKhoanId = t.Id AND l.DonViId = m.DonViId AND l.VaiTro = 'CEO' AND l.IsActived = 1
                                          AND l.TuNgay <= CAST(GETDATE() AS date) AND (l.DenNgay IS NULL OR l.DenNgay >= CAST(GETDATE() AS date))
               WHERE t.UserName = LTRIM(RTRIM(@u)) AND ISNULL(t.IsDeleted, 0) = 0)
        RETURN 1;
    RETURN 0;
END
GO
CREATE OR ALTER FUNCTION dbo.fn_HT_CauHinh (@Khoa varchar(100))
RETURNS nvarchar(max)
AS
BEGIN
    /* Đợt 4d — cấu hình: giá trị riêng của đơn vị đang chọn (HT_CAUHINH_DONVI) nếu có, ngược lại giá trị chung */
    DECLARE @dv uniqueidentifier = dbo.fn_DonViHienHanh();
    RETURN COALESCE((SELECT GiaTri FROM dbo.HT_CAUHINH_DONVI WHERE Khoa = @Khoa AND DonViId = @dv),
                    (SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = @Khoa));
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HT_DonVi_LanhDao
    @ThamSo nvarchar(max), @Nguoi nvarchar(256) = NULL
AS
BEGIN
    /* Đợt 4d — DS · GAN {DonViId, TaiKhoanId|UserName, VaiTro CEO|BGD, TuNgay, DenNgay, GhiChu} · BO {Id, LyDo} · LS */
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @HD varchar(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')),
            @Tk uniqueidentifier = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'));
    IF @HD NOT IN ('DS', 'GAN', 'BO', 'LS') THROW 52401, N'Thao tác không hợp lệ.', 1;
    IF @HD IN ('GAN', 'BO') AND @Tk IS NOT NULL
       AND NOT (dbo.fn_HT_LaCeo(@Nguoi) = 1
                AND EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = @Tk AND m.IsDangChon = 1 AND m.IsActived = 1 AND m.IsXemTatCa = 1))
        THROW 52402, N'Chỉ ceo tập đoàn (chế độ xem tất cả) được gán / bỏ lãnh đạo đơn vị.', 1;

    IF @HD = 'GAN'
    BEGIN
        DECLARE @DonVi uniqueidentifier = TRY_CONVERT(uniqueidentifier, JSON_VALUE(@ThamSo, '$.DonViId')),
                @TaiKhoan uniqueidentifier = TRY_CONVERT(uniqueidentifier, JSON_VALUE(@ThamSo, '$.TaiKhoanId')),
                @VaiTro varchar(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.VaiTro'), 'CEO')),
                @Tu date = ISNULL(TRY_CONVERT(date, JSON_VALUE(@ThamSo, '$.TuNgay')), CAST(GETDATE() AS date)),
                @Den date = TRY_CONVERT(date, JSON_VALUE(@ThamSo, '$.DenNgay'));
        IF @TaiKhoan IS NULL
            SELECT @TaiKhoan = Id FROM dbo.TAIKHOAN WHERE UserName = JSON_VALUE(@ThamSo, '$.UserName') AND ISNULL(IsDeleted, 0) = 0;
        IF NOT EXISTS (SELECT 1 FROM dbo.DM_DONVI WHERE Id = @DonVi) THROW 52403, N'Đơn vị không tồn tại.', 1;
        IF @TaiKhoan IS NULL THROW 52404, N'Không tìm thấy tài khoản.', 1;
        IF @VaiTro NOT IN ('CEO', 'BGD') THROW 52405, N'Vai trò chỉ CEO hoặc BGD.', 1;
        IF @Den IS NOT NULL AND @Den < @Tu THROW 52406, N'Đến ngày trước từ ngày.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = @TaiKhoan AND m.DonViId = @DonVi AND m.IsActived = 1)
            THROW 52407, N'Tài khoản chưa thuộc đơn vị này (gắn tài khoản vào đơn vị trước).', 1;
        IF EXISTS (SELECT 1 FROM dbo.HT_DONVI_LANHDAO WHERE DonViId = @DonVi AND TaiKhoanId = @TaiKhoan AND VaiTro = @VaiTro AND IsActived = 1
                     AND (DenNgay IS NULL OR DenNgay >= @Tu) AND (@Den IS NULL OR TuNgay <= @Den))
            THROW 52408, N'Đã có khoảng hiệu lực trùng.', 1;
        DECLARE @Id uniqueidentifier = NEWID();
        INSERT dbo.HT_DONVI_LANHDAO (Id, DonViId, TaiKhoanId, VaiTro, TuNgay, DenNgay, GhiChu, NguoiTao)
        VALUES (@Id, @DonVi, @TaiKhoan, @VaiTro, @Tu, @Den, JSON_VALUE(@ThamSo, '$.GhiChu'), @Nguoi);
        INSERT dbo.HT_DONVI_LANHDAO_LS (LanhDaoId, HanhDong, SauJson, Nguoi)
        SELECT @Id, 'GAN', (SELECT * FROM dbo.HT_DONVI_LANHDAO WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @Nguoi;
        SELECT (SELECT @Id AS Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @HD = 'BO'
    BEGIN
        DECLARE @IdBo uniqueidentifier = TRY_CONVERT(uniqueidentifier, JSON_VALUE(@ThamSo, '$.Id')),
                @LyDo nvarchar(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.LyDo'))), N'');
        IF @LyDo IS NULL THROW 52409, N'Nhập lý do.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.HT_DONVI_LANHDAO WHERE Id = @IdBo AND IsActived = 1) THROW 52410, N'Không tìm thấy dòng đang hiệu lực.', 1;
        INSERT dbo.HT_DONVI_LANHDAO_LS (LanhDaoId, HanhDong, TruocJson, LyDo, Nguoi)
        SELECT @IdBo, 'BO', (SELECT * FROM dbo.HT_DONVI_LANHDAO WHERE Id = @IdBo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @Nguoi;
        UPDATE dbo.HT_DONVI_LANHDAO SET IsActived = 0, DenNgay = ISNULL(DenNgay, CAST(GETDATE() AS date)), NguoiSua = @Nguoi, NgaySua = GETDATE()
        WHERE Id = @IdBo;
        SELECT (SELECT @IdBo AS Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @HD = 'LS'
    BEGIN
        SELECT (SELECT TOP 200 LanhDaoId, HanhDong, TruocJson, SauJson, LyDo, Nguoi, Ngay FROM dbo.HT_DONVI_LANHDAO_LS ORDER BY Ngay DESC FOR JSON PATH) AS Json;
        RETURN;
    END
    SELECT (SELECT l.Id, l.DonViId, d.TenGoi AS DonVi, t.UserName, l.VaiTro, l.TuNgay, l.DenNgay, l.IsActived, l.GhiChu
            FROM dbo.HT_DONVI_LANHDAO l JOIN dbo.DM_DONVI d ON d.Id = l.DonViId JOIN dbo.TAIKHOAN t ON t.Id = l.TaiKhoanId
            ORDER BY d.TenGoi, l.VaiTro, t.UserName FOR JSON PATH) AS Json;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HT_CauHinhDonVi
    @ThamSo nvarchar(max), @Nguoi nvarchar(256) = NULL
AS
BEGIN
    /* Đợt 4d — DS {DonViId?} · LUU {Khoa, DonViId, GiaTri} · XOA {Khoa, DonViId}. ceo tập đoàn mọi đơn vị; CEO đơn vị chỉ đơn vị mình. */
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @HD varchar(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')),
            @Tk uniqueidentifier = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId')),
            @Khoa varchar(100) = JSON_VALUE(@ThamSo, '$.Khoa'),
            @DonVi uniqueidentifier = TRY_CONVERT(uniqueidentifier, JSON_VALUE(@ThamSo, '$.DonViId'));
    IF @HD NOT IN ('DS', 'LUU', 'XOA') THROW 52411, N'Thao tác không hợp lệ.', 1;
    IF @HD IN ('LUU', 'XOA')
    BEGIN
        IF @Tk IS NOT NULL AND dbo.fn_HT_LaCeo(@Nguoi) = 0
           AND NOT (dbo.fn_HT_LaCeoDonVi(@Nguoi) = 1 AND @DonVi = dbo.fn_DonViHienHanh())
            THROW 52412, N'Chỉ ceo tập đoàn hoặc CEO của đơn vị này được sửa cấu hình đơn vị.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = @Khoa) THROW 52413, N'Khoá cấu hình không có trong Cấu hình chung.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.DM_DONVI WHERE Id = @DonVi) THROW 52414, N'Đơn vị không tồn tại.', 1;
        DECLARE @Cu nvarchar(max) = (SELECT GiaTri FROM dbo.HT_CAUHINH_DONVI WHERE Khoa = @Khoa AND DonViId = @DonVi),
                @Moi nvarchar(max) = JSON_VALUE(@ThamSo, '$.GiaTri');
        IF @Moi IS NULL SET @Moi = JSON_QUERY(@ThamSo, '$.GiaTri');
        BEGIN TRAN;
        INSERT dbo.HT_CAUHINH_DONVI_LS (Khoa, DonViId, HanhDong, GiaTriCu, GiaTriMoi, Nguoi) VALUES (@Khoa, @DonVi, @HD, @Cu, CASE WHEN @HD = 'LUU' THEN @Moi END, @Nguoi);
        IF @HD = 'XOA' DELETE dbo.HT_CAUHINH_DONVI WHERE Khoa = @Khoa AND DonViId = @DonVi;
        ELSE IF @Cu IS NULL AND NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_DONVI WHERE Khoa = @Khoa AND DonViId = @DonVi)
            INSERT dbo.HT_CAUHINH_DONVI (Khoa, DonViId, GiaTri, NguoiSua) VALUES (@Khoa, @DonVi, @Moi, @Nguoi);
        ELSE UPDATE dbo.HT_CAUHINH_DONVI SET GiaTri = @Moi, NguoiSua = @Nguoi, NgaySua = GETDATE() WHERE Khoa = @Khoa AND DonViId = @DonVi;
        COMMIT;
    END
    SELECT (SELECT c.Khoa, c.DonViId, d.TenGoi AS DonVi, c.GiaTri, g.GiaTri AS GiaTriChung, c.NguoiSua, c.NgaySua
            FROM dbo.HT_CAUHINH_DONVI c JOIN dbo.DM_DONVI d ON d.Id = c.DonViId LEFT JOIN dbo.HT_CAUHINH_CHUNG g ON g.Khoa = c.Khoa
            WHERE @DonVi IS NULL OR c.DonViId = @DonVi ORDER BY d.TenGoi, c.Khoa FOR JSON PATH) AS Json;
END
GO
/* ---------- 3) đổi lời gọi ở thủ tục dữ liệu nghiệp vụ ---------- */
IF OBJECT_ID('dbo._bk_4d_DinhNghia_20261212') IS NULL
    CREATE TABLE dbo._bk_4d_DinhNghia_20261212 (Ten sysname PRIMARY KEY, DinhNghia nvarchar(max), Ngay datetime DEFAULT GETDATE());
DECLARE @Giu TABLE (Ten sysname PRIMARY KEY);
INSERT @Giu VALUES ('fn_HT_LaCeo'), ('fn_HT_LaCeoDonVi'), ('sp_HT_CauHinhDonVi'), ('sp_HT_DonVi_LanhDao'),
    ('sp_HT_CauHinhChung_Luu'), ('sp_HT_PhanQuyen_SoDo'), ('sp_HT_QuyenRieng_PhucHoi'), ('sp_HT_RaSoatQuyen'), ('sp_HT_RaSoatQuyen_MoDot'),
    ('sp_HR_NhanSu_DonVi'), ('sp_HR_NhanSu_MaChamCong'), ('sp_HR_NhanSu_MaRangBuoc'), ('sp_THUONG_CongThuc'),
    ('fn_HT_TBNHANH_Quyen'), ('sp_HT_TBNHANH_Quyen_Lay'), ('sp_HT_TBNHANH_Quyen_Luu'), ('sp_HT_DaDonVi_XemTatCa');
DECLARE @ten sysname, @d nvarchar(max), @p int;
DECLARE cu CURSOR LOCAL FAST_FORWARD FOR
    SELECT OBJECT_NAME(m.object_id) FROM sys.sql_modules m
    WHERE m.definition LIKE '%fn_HT_LaCeo(%' AND OBJECT_NAME(m.object_id) NOT IN (SELECT Ten FROM @Giu)
      AND OBJECTPROPERTY(m.object_id, 'IsSchemaBound') = 0;
OPEN cu; FETCH NEXT FROM cu INTO @ten;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @d = OBJECT_DEFINITION(OBJECT_ID('dbo.' + @ten));
    IF NOT EXISTS (SELECT 1 FROM dbo._bk_4d_DinhNghia_20261212 WHERE Ten = @ten)
        INSERT dbo._bk_4d_DinhNghia_20261212 (Ten, DinhNghia) VALUES (@ten, @d);
    SET @d = REPLACE(@d, 'fn_HT_LaCeo(', 'fn_HT_LaCeoDonVi(');
    SET @d = REPLACE(@d, 'fn_HT_LaCeo (', 'fn_HT_LaCeoDonVi (');
    /* tìm đúng lệnh CREATE [OR ALTER] FUNCTION|PROC (bỏ qua chữ CREATE trong chú thích) */
    DECLARE @k int = 0, @sau nvarchar(60), @dai int = 0;
    SET @p = 0;
    WHILE 1 = 1
    BEGIN
        SET @k = CHARINDEX('CREATE', @d, @k + 1);
        IF @k = 0 BREAK;
        SET @sau = UPPER(LTRIM(REPLACE(REPLACE(REPLACE(SUBSTRING(@d, @k + 6, 60), CHAR(13), ' '), CHAR(10), ' '), CHAR(9), ' ')));
        IF @sau LIKE 'OR ALTER %' SET @sau = LTRIM(SUBSTRING(@sau, 10, 60));
        IF @sau LIKE 'FUNCTION%' OR @sau LIKE 'PROC%' BEGIN SET @p = @k; BREAK; END
    END
    IF @p = 0 THROW 52420, N'Không tìm thấy lệnh CREATE.', 1;
    SET @sau = UPPER(REPLACE(REPLACE(REPLACE(SUBSTRING(@d, @p, 40), CHAR(13), ' '), CHAR(10), ' '), CHAR(9), ' '));
    SET @dai = CASE WHEN LTRIM(SUBSTRING(@sau, 7, 40)) LIKE 'OR ALTER %'
                    THEN 6 + (LEN(SUBSTRING(@sau, 7, 40)) - LEN(LTRIM(SUBSTRING(@sau, 7, 40)))) + 9 ELSE 6 END;
    SET @d = STUFF(@d, @p, @dai, 'ALTER ');
    EXEC (@d);
    FETCH NEXT FROM cu INTO @ten;
END
CLOSE cu; DEALLOCATE cu;
SELECT N'Đợt 4d' AS Muc,
       (SELECT COUNT(*) FROM sys.sql_modules WHERE definition LIKE '%fn_HT_LaCeoDonVi(%' AND OBJECT_NAME(object_id) <> 'fn_HT_LaCeoDonVi') AS SoDoiSangDonVi,
       (SELECT COUNT(*) FROM sys.sql_modules WHERE definition LIKE '%fn_HT_LaCeo(%' AND definition NOT LIKE '%fn_HT_LaCeoDonVi(%'
          AND OBJECT_NAME(object_id) NOT IN ('fn_HT_LaCeo')) AS SoGiuCeoTapDoan;
GO
/* ===================== PHỤC HỒI (bỏ chú thích) =====================
-- đổi tên hàm ngược trên ĐỊNH NGHĨA HIỆN TẠI (không dùng bản sao lưu cũ — phiên khác có thể đã sửa thủ tục sau 4d):
DECLARE @t sysname, @d nvarchar(max), @p int, @k int, @sau nvarchar(60), @dai int;
DECLARE c CURSOR LOCAL FOR SELECT OBJECT_NAME(object_id) FROM sys.sql_modules
    WHERE definition LIKE '%fn_HT_LaCeoDonVi(%' AND OBJECT_NAME(object_id) NOT IN ('fn_HT_LaCeoDonVi', 'sp_HT_CauHinhDonVi');
OPEN c; FETCH NEXT FROM c INTO @t;
WHILE @@FETCH_STATUS = 0 BEGIN
  SET @d = REPLACE(OBJECT_DEFINITION(OBJECT_ID('dbo.' + @t)), 'fn_HT_LaCeoDonVi(', 'fn_HT_LaCeo(');
  SET @k = 0; SET @p = 0;
  WHILE 1 = 1 BEGIN SET @k = CHARINDEX('CREATE', @d, @k + 1); IF @k = 0 BREAK;
    SET @sau = UPPER(LTRIM(REPLACE(REPLACE(REPLACE(SUBSTRING(@d, @k + 6, 60), CHAR(13), ' '), CHAR(10), ' '), CHAR(9), ' ')));
    IF @sau LIKE 'OR ALTER %' SET @sau = LTRIM(SUBSTRING(@sau, 10, 60));
    IF @sau LIKE 'FUNCTION%' OR @sau LIKE 'PROC%' BEGIN SET @p = @k; BREAK; END END;
  SET @sau = UPPER(REPLACE(REPLACE(REPLACE(SUBSTRING(@d, @p, 40), CHAR(13), ' '), CHAR(10), ' '), CHAR(9), ' '));
  SET @dai = CASE WHEN LTRIM(SUBSTRING(@sau, 7, 40)) LIKE 'OR ALTER %' THEN 6 + (LEN(SUBSTRING(@sau, 7, 40)) - LEN(LTRIM(SUBSTRING(@sau, 7, 40)))) + 9 ELSE 6 END;
  SET @d = STUFF(@d, @p, @dai, 'ALTER '); EXEC (@d);
  FETCH NEXT FROM c INTO @t; END; CLOSE c; DEALLOCATE c;
DROP PROCEDURE IF EXISTS dbo.sp_HT_CauHinhDonVi, dbo.sp_HT_DonVi_LanhDao;
DROP FUNCTION IF EXISTS dbo.fn_HT_CauHinh, dbo.fn_HT_LaCeoDonVi;   -- sau khi đã trả định nghĩa cũ
-- bảng HT_DONVI_LANHDAO(_LS), HT_CAUHINH_DONVI(_LS) giữ lại được (không ai đọc khi hàm đã bỏ)
   ================================================================== */
