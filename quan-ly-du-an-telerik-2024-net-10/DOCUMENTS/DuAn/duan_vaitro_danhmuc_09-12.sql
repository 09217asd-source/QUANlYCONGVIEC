-- =====================================================================
-- Vai trò dự án = NHÁNH CON DANH MỤC của Vị trí việc làm (không cố định trong code)
-- 09/12/2026. Chủ dự án: «Code, Tester quản lý/tạo thêm trong danh mục, nhánh con của Vị trí việc làm»
--   + «dính lương/chế độ/kế toán → làm khoa học» → CHỐT: TÁCH 2 TRỤC.
--
-- NGUYÊN TẮC (toàn vẹn):
--   • Trục HR (DM_CHUCVU + thâm niên + thang bảng lương) GIỮ NGUYÊN, là nguồn DUY NHẤT quyết định
--     lương & chế độ của mỗi người. Danh mục này KHÔNG ghi số lương, KHÔNG đổi lương cá nhân.
--   • Trục vai trò dự án (DM_DUAN_VAITRO) chỉ ảnh hưởng CHI PHÍ NHÂN CÔNG + KẾ TOÁN của dự án,
--     và CHỈ KHI admin bật cờ TinhCong / TinhChiPhi (mặc định = 0 → thêm danh mục KHÔNG đổi hành vi nào).
--   • Di trú CỘNG DỒN: thêm cột VaiTroId, GIỮ cột VaiTro cũ; seed 3 vai trò hiện có (IsHeThong=1)
--     → mọi dòng DUAN_QUANLYDUAN_VAITRO cũ vẫn hợp lệ; BE/FE cũ vẫn chạy.
--   • Idempotent / CREATE OR ALTER; có sao lưu + khối phục hồi cuối tệp.
--
-- Trạng thái chạy: ĐÃ CHẠY DEV 09/12/2026 ✓ (11 batch; danh mục 3 seed IsHeThong, cờ TinhCong/TinhChiPhi=0;
--   CHECK cũ đã nới; FK mới có; thử LUU động OK: Items phân vai trò, Ma lạ bị loại, VaiTroId ghi kèm, đã dọn DEV về 0).
--   ĐÃ CHẠY PROD 09/12/2026 ✓ (chủ dự án «Chạy PROD bây giờ»): danh mục 3 seed, cờ=0; CHECK nới; FK + _bk có;
--     PROD chưa có dự án gán vai trò → backfill 0 dòng (đúng). md5 OBJECT_DEFINITION PROD = DEV KHỚP:
--     sp_DUAN_VaiTro=14F786129F058D1D6C7FE4D696BE6476 · sp_DM_DuanVaiTro=813CCF17F777622E5BC9D98B1ACB2BEC
-- =====================================================================

------------------------------------------------------------------ 1. DANH MỤC
IF OBJECT_ID('dbo.DM_DUAN_VAITRO','U') IS NULL
BEGIN
    CREATE TABLE dbo.DM_DUAN_VAITRO(
        Id             UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DM_DUAN_VAITRO PRIMARY KEY DEFAULT NEWID(),
        Ma             VARCHAR(30)  NOT NULL,                 -- ổn định (khoá cho dữ liệu cũ): TESTER, CODE_PH, TEST_PH...
        Ten            NVARCHAR(100) NOT NULL,
        MoTa           NVARCHAR(300) NULL,
        NhomVaiTro     NVARCHAR(50)  NULL,                    -- gom nhóm: Kỹ thuật / Kiểm thử / Quản lý...
        LoaiChon       VARCHAR(5)   NOT NULL CONSTRAINT DF_DMDVT_LoaiChon DEFAULT 'NHIEU',  -- MOT | NHIEU
        ThuTu          INT          NOT NULL CONSTRAINT DF_DMDVT_ThuTu    DEFAULT 0,
        -- Cờ ảnh hưởng (minh bạch, mặc định KHÔNG dính gì):
        TinhCong       BIT          NOT NULL CONSTRAINT DF_DMDVT_TinhCong   DEFAULT 0,  -- có vào bảng công / sản lượng?
        TinhChiPhi     BIT          NOT NULL CONSTRAINT DF_DMDVT_TinhChiPhi DEFAULT 0,  -- có cấu thành chi phí nhân công dự án?
        -- Liên kết tham chiếu (TUỲ CHỌN, KHÔNG nhập số tiền) — để kế toán/chi phí book nhất quán:
        NhomChiPhiMa   VARCHAR(50)  NULL,                     -- tuyến nhóm chi phí nhân công dự án (nguồn chung)
        TaiKhoanKeToan VARCHAR(20)  NULL,                     -- tài khoản kế toán (nếu phân hệ KT cần)
        ChucVuGoiYId   UNIQUEIDENTIFIER NULL,                 -- gợi ý DM_CHUCVU khi ƯỚC TÍNH (số vẫn lấy từ HR)
        IsHeThong      BIT          NOT NULL CONSTRAINT DF_DMDVT_IsHeThong DEFAULT 0,    -- vai trò hệ thống: không xoá, không đổi Ma
        IsActived      BIT          NOT NULL CONSTRAINT DF_DMDVT_IsActived DEFAULT 1,
        NguoiTao       NVARCHAR(100) NULL,
        NgayTao        DATETIME     NOT NULL CONSTRAINT DF_DMDVT_NgayTao DEFAULT GETDATE(),
        NguoiSua       NVARCHAR(100) NULL,
        NgaySua        DATETIME     NULL,
        CONSTRAINT CK_DMDVT_LoaiChon CHECK (LoaiChon IN ('MOT','NHIEU'))
    );
    CREATE UNIQUE INDEX UX_DM_DUAN_VAITRO_Ma ON dbo.DM_DUAN_VAITRO(Ma);
END
GO
IF OBJECT_ID('dbo.DM_DUAN_VAITRO_LS','U') IS NULL
    CREATE TABLE dbo.DM_DUAN_VAITRO_LS(
        Id       BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DM_DUAN_VAITRO_LS PRIMARY KEY,
        VaiTroId UNIQUEIDENTIFIER NULL,
        Truoc    NVARCHAR(MAX) NULL,
        Sau      NVARCHAR(MAX) NULL,
        NguoiSua NVARCHAR(100) NULL,
        NgaySua  DATETIME NOT NULL CONSTRAINT DF_DMDVT_LS_NgaySua DEFAULT GETDATE()
    );
GO

------------------------------------------------------------------ 2. SEED 3 vai trò hiện có (idempotent, giữ dữ liệu cũ hợp lệ)
MERGE dbo.DM_DUAN_VAITRO AS t
USING (VALUES
    ('TESTER',  N'Tester',          N'Kiểm thử', 'MOT',   10),
    ('CODE_PH', N'Code phối hợp',    N'Kỹ thuật', 'NHIEU', 20),
    ('TEST_PH', N'Test phối hợp',    N'Kiểm thử', 'NHIEU', 30)
) AS s(Ma, Ten, NhomVaiTro, LoaiChon, ThuTu)
ON t.Ma = s.Ma
WHEN MATCHED THEN UPDATE SET t.IsHeThong = 1   -- không ghi đè Ten/cờ admin đã sửa; chỉ đảm bảo là hệ thống
WHEN NOT MATCHED THEN
    INSERT (Ma, Ten, NhomVaiTro, LoaiChon, ThuTu, TinhCong, TinhChiPhi, IsHeThong, NguoiTao)
    VALUES (s.Ma, s.Ten, s.NhomVaiTro, s.LoaiChon, s.ThuTu, 0, 0, 1, 'claude:danhmuc-vaitro-0912');
GO

------------------------------------------------------------------ 3. SAO LƯU bảng gán vai trò trước khi sửa cấu trúc
IF OBJECT_ID('dbo._bk_DUAN_QLDA_VAITRO_20261209','U') IS NULL
    SELECT * INTO dbo._bk_DUAN_QLDA_VAITRO_20261209 FROM dbo.DUAN_QUANLYDUAN_VAITRO;
GO

------------------------------------------------------------------ 4. Thêm cột VaiTroId (giữ cột VaiTro cũ), FK, backfill, nới CHECK
IF COL_LENGTH('dbo.DUAN_QUANLYDUAN_VAITRO','VaiTroId') IS NULL
    ALTER TABLE dbo.DUAN_QUANLYDUAN_VAITRO ADD VaiTroId UNIQUEIDENTIFIER NULL;
GO
-- Backfill theo Ma = VaiTro
UPDATE v SET v.VaiTroId = d.Id
FROM dbo.DUAN_QUANLYDUAN_VAITRO v
JOIN dbo.DM_DUAN_VAITRO d ON d.Ma = v.VaiTro
WHERE v.VaiTroId IS NULL;
GO
-- FK mềm (dữ liệu đã backfill mới thêm FK)
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_DUAN_QLDA_VAITRO_DM')
   AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_VAITRO WHERE VaiTroId IS NULL)
    ALTER TABLE dbo.DUAN_QUANLYDUAN_VAITRO
        ADD CONSTRAINT FK_DUAN_QLDA_VAITRO_DM FOREIGN KEY (VaiTroId) REFERENCES dbo.DM_DUAN_VAITRO(Id);
GO
-- Nới ràng buộc cứng 3 giá trị → cho phép Ma mới (hợp lệ qua catalog/SP)
IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_DUAN_QLDA_VAITRO_VaiTro')
    ALTER TABLE dbo.DUAN_QUANLYDUAN_VAITRO DROP CONSTRAINT CK_DUAN_QLDA_VAITRO_VaiTro;
GO

------------------------------------------------------------------ 5. SP đọc/ghi danh mục (admin) — nhánh con Vị trí việc làm
CREATE OR ALTER PROCEDURE dbo.sp_DM_DuanVaiTro
    @iUserName NVARCHAR(100), @iThaoTac VARCHAR(10), @iJson NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @tt VARCHAR(10) = UPPER(ISNULL(@iThaoTac,'DOC'));

    IF @tt = 'DOC'
    BEGIN
        SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.Ma, d.Ten, d.MoTa, d.NhomVaiTro, d.LoaiChon, d.ThuTu,
               d.TinhCong, d.TinhChiPhi, d.NhomChiPhiMa, d.TaiKhoanKeToan,
               CAST(d.ChucVuGoiYId AS VARCHAR(36)) AS ChucVuGoiYId, d.IsHeThong, d.IsActived,
               (SELECT COUNT(*) FROM dbo.DUAN_QUANLYDUAN_VAITRO v WHERE v.VaiTroId = d.Id) AS SoGan
        FROM dbo.DM_DUAN_VAITRO d
        WHERE (@iJson IS NULL OR JSON_VALUE(@iJson,'$.ChiHieuLuc') IS NULL OR JSON_VALUE(@iJson,'$.ChiHieuLuc')='0' OR d.IsActived = 1)
        ORDER BY d.ThuTu, d.Ten;
        RETURN;
    END

    -- Ghi danh mục: chỉ quản trị
    IF dbo.fn_QCV_LaQuanTri(@iUserName) = 0 THROW 51321, N'Chỉ quản trị được sửa danh mục vai trò dự án.', 1;
    IF ISJSON(ISNULL(@iJson,'{}')) = 0 THROW 51322, N'Dữ liệu gửi lên không hợp lệ.', 1;

    DECLARE @id  UNIQUEIDENTIFIER = TRY_CAST(NULLIF(JSON_VALUE(@iJson,'$.Id'),'') AS UNIQUEIDENTIFIER);
    DECLARE @ma  VARCHAR(30)   = UPPER(NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson,'$.Ma'))),''));
    DECLARE @ten NVARCHAR(100) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson,'$.Ten'))),'');

    IF @tt = 'XOA'
    BEGIN
        IF @id IS NULL THROW 51323, N'Thiếu Id.', 1;
        IF EXISTS (SELECT 1 FROM dbo.DM_DUAN_VAITRO WHERE Id=@id AND IsHeThong=1)
            THROW 51324, N'Vai trò hệ thống không xoá được (chỉ có thể ẩn).', 1;
        IF EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_VAITRO WHERE VaiTroId=@id)
        BEGIN
            -- Còn người gán → KHÔNG xoá, chỉ ẩn (giữ toàn vẹn dữ liệu cũ)
            UPDATE dbo.DM_DUAN_VAITRO SET IsActived=0, NguoiSua=@iUserName, NgaySua=GETDATE() WHERE Id=@id;
            SELECT 'ANHIEN' AS KetQua; RETURN;
        END
        INSERT dbo.DM_DUAN_VAITRO_LS(VaiTroId, Truoc, NguoiSua)
            SELECT Id, (SELECT Ma,Ten,NhomVaiTro,LoaiChon FROM dbo.DM_DUAN_VAITRO x WHERE x.Id=@id FOR JSON PATH), @iUserName FROM dbo.DM_DUAN_VAITRO WHERE Id=@id;
        DELETE dbo.DM_DUAN_VAITRO WHERE Id=@id;
        SELECT 'XOA' AS KetQua; RETURN;
    END

    IF @tt <> 'LUU' THROW 51325, N'Thao tác không hợp lệ.', 1;
    IF @ten IS NULL THROW 51326, N'Thiếu tên vai trò.', 1;

    DECLARE @loai VARCHAR(5) = UPPER(ISNULL(NULLIF(JSON_VALUE(@iJson,'$.LoaiChon'),''),'NHIEU'));
    IF @loai NOT IN ('MOT','NHIEU') SET @loai='NHIEU';
    DECLARE @truoc NVARCHAR(MAX) = (SELECT Ma,Ten,NhomVaiTro,LoaiChon,ThuTu,TinhCong,TinhChiPhi,NhomChiPhiMa,TaiKhoanKeToan FROM dbo.DM_DUAN_VAITRO WHERE Id=@id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);

    IF @id IS NULL
    BEGIN
        -- Thêm mới: sinh Ma nếu trống (không trùng)
        IF @ma IS NULL SET @ma = 'VT_' + RIGHT(CONVERT(VARCHAR(36),NEWID()),8);
        IF EXISTS (SELECT 1 FROM dbo.DM_DUAN_VAITRO WHERE Ma=@ma) THROW 51327, N'Mã vai trò đã tồn tại.', 1;
        SET @id = NEWID();
        INSERT dbo.DM_DUAN_VAITRO(Id, Ma, Ten, MoTa, NhomVaiTro, LoaiChon, ThuTu, TinhCong, TinhChiPhi, NhomChiPhiMa, TaiKhoanKeToan, ChucVuGoiYId, IsHeThong, IsActived, NguoiTao)
        SELECT @id, @ma, @ten,
               NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson,'$.MoTa'))),''),
               NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson,'$.NhomVaiTro'))),''),
               @loai, ISNULL(TRY_CAST(JSON_VALUE(@iJson,'$.ThuTu') AS INT),0),
               ISNULL(TRY_CAST(JSON_VALUE(@iJson,'$.TinhCong') AS BIT),0),
               ISNULL(TRY_CAST(JSON_VALUE(@iJson,'$.TinhChiPhi') AS BIT),0),
               NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson,'$.NhomChiPhiMa'))),''),
               NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson,'$.TaiKhoanKeToan'))),''),
               TRY_CAST(NULLIF(JSON_VALUE(@iJson,'$.ChucVuGoiYId'),'') AS UNIQUEIDENTIFIER),
               0, ISNULL(TRY_CAST(JSON_VALUE(@iJson,'$.IsActived') AS BIT),1), @iUserName;
    END
    ELSE
    BEGIN
        -- Sửa: KHÔNG đổi Ma của vai trò hệ thống (giữ khoá cho dữ liệu cũ)
        UPDATE d SET
            d.Ma = CASE WHEN d.IsHeThong=1 OR @ma IS NULL THEN d.Ma ELSE @ma END,
            d.Ten = @ten,
            d.MoTa = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson,'$.MoTa'))),''),
            d.NhomVaiTro = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson,'$.NhomVaiTro'))),''),
            d.LoaiChon = @loai,
            d.ThuTu = ISNULL(TRY_CAST(JSON_VALUE(@iJson,'$.ThuTu') AS INT), d.ThuTu),
            d.TinhCong = ISNULL(TRY_CAST(JSON_VALUE(@iJson,'$.TinhCong') AS BIT), d.TinhCong),
            d.TinhChiPhi = ISNULL(TRY_CAST(JSON_VALUE(@iJson,'$.TinhChiPhi') AS BIT), d.TinhChiPhi),
            d.NhomChiPhiMa = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson,'$.NhomChiPhiMa'))),''),
            d.TaiKhoanKeToan = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson,'$.TaiKhoanKeToan'))),''),
            d.ChucVuGoiYId = TRY_CAST(NULLIF(JSON_VALUE(@iJson,'$.ChucVuGoiYId'),'') AS UNIQUEIDENTIFIER),
            d.IsActived = ISNULL(TRY_CAST(JSON_VALUE(@iJson,'$.IsActived') AS BIT), d.IsActived),
            d.NguoiSua = @iUserName, d.NgaySua = GETDATE()
        FROM dbo.DM_DUAN_VAITRO d WHERE d.Id = @id;
    END
    INSERT dbo.DM_DUAN_VAITRO_LS(VaiTroId, Truoc, Sau, NguoiSua)
        VALUES (@id, @truoc, (SELECT Ma,Ten,NhomVaiTro,LoaiChon,ThuTu,TinhCong,TinhChiPhi,NhomChiPhiMa,TaiKhoanKeToan FROM dbo.DM_DUAN_VAITRO WHERE Id=@id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @iUserName);
    SELECT CAST(@id AS VARCHAR(36)) AS Id;
END
GO

------------------------------------------------------------------ 6. sp_DUAN_VaiTro ĐỘNG (DOC giữ shape; LUU động + tương thích ngược; ghi cả VaiTroId)
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_VaiTro
    @iUserName NVARCHAR(100), @iThaoTac VARCHAR(10), @iJson NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @tt VARCHAR(10) = UPPER(ISNULL(@iThaoTac,'DOC'));
    IF ISJSON(ISNULL(@iJson,'{}')) = 0 THROW 51301, N'Dữ liệu gửi lên không hợp lệ.', 1;
    DECLARE @da UNIQUEIDENTIFIER = TRY_CAST(NULLIF(JSON_VALUE(@iJson,'$.DuAnId'),'') AS UNIQUEIDENTIFIER);
    DECLARE @ma NVARCHAR(100) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson,'$.MaDuAn'))),'');
    IF @da IS NULL AND @ma IS NOT NULL
        SELECT TOP 1 @da = Id FROM dbo.DUAN_QUANLYDUAN WHERE MaDuAn = @ma AND ISNULL(IsDeleted,0) = 0 ORDER BY NgayTao DESC;

    IF @tt = 'DOC'
    BEGIN
        -- Shape giữ nguyên để BE/FE cũ chạy; VaiTro = Ma danh mục (động, không chỉ 3)
        SELECT v.VaiTro, CAST(v.TaiKhoanId AS VARCHAR(36)) AS TaiKhoanId,
               LTRIM(RTRIM(ISNULL(tk.HoLot,'') + ' ' + ISNULL(tk.Ten,''))) AS Ten
        FROM dbo.DUAN_QUANLYDUAN_VAITRO v LEFT JOIN dbo.TAIKHOAN tk ON tk.Id = v.TaiKhoanId
        WHERE v.DuAnId = @da
        ORDER BY v.VaiTro, v.ThuTu;
        RETURN;
    END
    IF @tt <> 'LUU' THROW 51302, N'Thao tác không hợp lệ.', 1;
    IF @da IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @da AND ISNULL(IsDeleted,0) = 0)
        THROW 51303, N'Không tìm thấy dự án.', 1;
    IF dbo.fn_QCV_LaQuanTri(@iUserName) = 0 AND NOT EXISTS (
        SELECT 1 FROM dbo.DUAN_QUANLYDUAN d LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = d.NguoiChuTriId
        WHERE d.Id = @da AND (d.NguoiTao = @iUserName OR ct.UserName = @iUserName))
        THROW 51304, N'Chỉ người chủ trì, người tạo dự án hoặc quản trị được đổi vai trò dự án.', 1;

    DECLARE @moi TABLE (Ma VARCHAR(30), VaiTroId UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, ThuTu INT, LoaiChon VARCHAR(5));

    IF JSON_QUERY(@iJson,'$.Items') IS NOT NULL
    BEGIN
        -- Mới (động): Items:[{Ma, TaiKhoanIds:[...]}] — thay TOÀN BỘ bộ vai trò của dự án
        INSERT @moi(Ma, TaiKhoanId, ThuTu)
        SELECT UPPER(i.Ma), TRY_CAST(tk.[value] AS UNIQUEIDENTIFIER), CAST(tk.[key] AS INT)
        FROM OPENJSON(@iJson,'$.Items') WITH (Ma VARCHAR(30) '$.Ma', TaiKhoanIds NVARCHAR(MAX) '$.TaiKhoanIds' AS JSON) i
        CROSS APPLY OPENJSON(i.TaiKhoanIds) tk;
    END
    ELSE
    BEGIN
        -- Cũ (tương thích): Tester / CodePH / TestPH
        INSERT @moi(Ma,TaiKhoanId,ThuTu) SELECT 'TESTER', TRY_CAST(NULLIF(JSON_VALUE(@iJson,'$.Tester'),'') AS UNIQUEIDENTIFIER), 0;
        INSERT @moi(Ma,TaiKhoanId,ThuTu) SELECT 'CODE_PH', TRY_CAST([value] AS UNIQUEIDENTIFIER), CAST([key] AS INT) FROM OPENJSON(@iJson,'$.CodePH');
        INSERT @moi(Ma,TaiKhoanId,ThuTu) SELECT 'TEST_PH', TRY_CAST([value] AS UNIQUEIDENTIFIER), CAST([key] AS INT) FROM OPENJSON(@iJson,'$.TestPH');
    END

    -- Gắn VaiTroId + LoaiChon từ danh mục (chỉ vai trò còn hiệu lực); loại Ma lạ / người không tồn tại
    UPDATE m SET m.VaiTroId = d.Id, m.LoaiChon = d.LoaiChon
    FROM @moi m JOIN dbo.DM_DUAN_VAITRO d ON d.Ma = m.Ma AND d.IsActived = 1;
    DELETE FROM @moi WHERE VaiTroId IS NULL OR TaiKhoanId IS NULL
        OR NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN tk WHERE tk.Id = TaiKhoanId);
    -- Bỏ trùng trong cùng vai trò
    ;WITH x AS (SELECT *, ROW_NUMBER() OVER (PARTITION BY Ma, TaiKhoanId ORDER BY ThuTu) rn FROM @moi) DELETE FROM x WHERE rn > 1;
    -- LoaiChon = MOT → chỉ giữ 1 người
    ;WITH y AS (SELECT *, ROW_NUMBER() OVER (PARTITION BY Ma ORDER BY ThuTu) rn FROM @moi WHERE LoaiChon='MOT') DELETE FROM y WHERE rn > 1;

    DECLARE @truoc NVARCHAR(MAX) = (SELECT VaiTro, CAST(TaiKhoanId AS VARCHAR(36)) TaiKhoanId FROM dbo.DUAN_QUANLYDUAN_VAITRO WHERE DuAnId = @da ORDER BY VaiTro, ThuTu FOR JSON PATH);
    DECLARE @sau   NVARCHAR(MAX) = (SELECT Ma AS VaiTro, CAST(TaiKhoanId AS VARCHAR(36)) TaiKhoanId FROM @moi ORDER BY Ma, ThuTu FOR JSON PATH);
    IF ISNULL(@truoc,'') <> ISNULL(@sau,'')
    BEGIN
        BEGIN TRAN;
        DELETE dbo.DUAN_QUANLYDUAN_VAITRO WHERE DuAnId = @da;
        INSERT dbo.DUAN_QUANLYDUAN_VAITRO(DuAnId, VaiTro, VaiTroId, TaiKhoanId, ThuTu, NguoiTao)
        SELECT @da, Ma, VaiTroId, TaiKhoanId, ThuTu, @iUserName FROM @moi;
        INSERT dbo.DUAN_QUANLYDUAN_VAITRO_LS(DuAnId, Truoc, Sau, NguoiSua) VALUES (@da, @truoc, @sau, @iUserName);
        COMMIT;
    END
    SELECT CAST(@da AS VARCHAR(36)) AS DuAnId, CASE WHEN ISNULL(@truoc,'') <> ISNULL(@sau,'') THEN 1 ELSE 0 END AS DaDoi;
END
GO

-- =====================================================================
-- KHỐI PHỤC HỒI (chạy tay nếu cần quay lại trạng thái trước):
--   -- 1) Trả cấu trúc bảng gán về như cũ:
--   -- IF EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_DUAN_QLDA_VAITRO_DM') ALTER TABLE dbo.DUAN_QUANLYDUAN_VAITRO DROP CONSTRAINT FK_DUAN_QLDA_VAITRO_DM;
--   -- IF COL_LENGTH('dbo.DUAN_QUANLYDUAN_VAITRO','VaiTroId') IS NOT NULL ALTER TABLE dbo.DUAN_QUANLYDUAN_VAITRO DROP COLUMN VaiTroId;
--   -- IF NOT EXISTS(SELECT 1 FROM sys.check_constraints WHERE name='CK_DUAN_QLDA_VAITRO_VaiTro')
--   --     ALTER TABLE dbo.DUAN_QUANLYDUAN_VAITRO ADD CONSTRAINT CK_DUAN_QLDA_VAITRO_VaiTro CHECK (VaiTro IN ('TESTER','CODE_PH','TEST_PH'));
--   -- 2) Khôi phục dữ liệu gán (nếu lỡ sai): TRUNCATE + INSERT từ dbo._bk_DUAN_QLDA_VAITRO_20261209
--   -- 3) Bỏ danh mục: DROP TABLE dbo.DM_DUAN_VAITRO_LS; DROP TABLE dbo.DM_DUAN_VAITRO;
--   -- 4) Phục hồi SP cũ: chạy lại DOCUMENTS/DuAn/duan_vaitro_tester_phoihop_05-12.sql
-- =====================================================================
