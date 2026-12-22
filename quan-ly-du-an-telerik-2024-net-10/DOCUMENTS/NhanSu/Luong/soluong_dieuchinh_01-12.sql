/* 01/12/2026 — SỔ LƯƠNG (/KeToan/SoLuong): sửa trực tiếp ô trên các sheet, CÓ ĐÁNH DẤU + PHỤC HỒI.
   - Mỗi ô sửa = 1 dòng HR_SOLUONG_DIEUCHINH (theo kỳ Nam/Thang · Sheet · KhoaDong · Cot), giữ GiaTriGoc của lần sửa đầu.
   - Không ghi đè số lương đã tính: số gốc vẫn tính theo nguyên tắc; sổ lương hiển thị số sửa + đánh dấu.
   - Phục hồi = IsDeleted = 1 (giữ lịch sử).
   - Gọi qua cầu nối /Payroll/TncnApi/{sl-dc-ds | sl-dc-luu | sl-dc-phuchoi} (ThueTncnService: @ThamSo JSON, @Nguoi, trả cột Json).
   Chạy giống nhau trên PROD và DEV. */
IF OBJECT_ID('dbo.HR_SOLUONG_DIEUCHINH', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HR_SOLUONG_DIEUCHINH
    (
        Id          UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_SOLUONG_DIEUCHINH PRIMARY KEY DEFAULT NEWID(),
        Nam         INT            NOT NULL,
        Thang       INT            NOT NULL,
        Sheet       VARCHAR(30)    NOT NULL,   -- mã sheet: ns3341, bhxh, thang…
        KhoaDong    NVARCHAR(200)  NOT NULL,   -- khóa dòng: mã nhân sự / họ tên / nội dung / mã VTVL|chỉ tiêu
        Cot         NVARCHAR(100)  NOT NULL,   -- khóa cột trong sheet
        TenCot      NVARCHAR(200)  NULL,       -- tên cột để đọc lịch sử
        GiaTriGoc   NVARCHAR(500)  NULL,       -- số/chữ tính theo nguyên tắc (lần sửa đầu)
        GiaTriMoi   NVARCHAR(500)  NULL,
        LyDo        NVARCHAR(500)  NULL,
        NguoiSua    NVARCHAR(100)  NULL,
        NgaySua     DATETIME       NOT NULL DEFAULT GETDATE(),
        IsDeleted   BIT            NOT NULL DEFAULT 0,
        NguoiPhucHoi NVARCHAR(100) NULL,
        NgayPhucHoi DATETIME       NULL
    );
    CREATE UNIQUE INDEX UX_HR_SOLUONG_DIEUCHINH_O ON dbo.HR_SOLUONG_DIEUCHINH (Nam, Thang, Sheet, KhoaDong, Cot) WHERE IsDeleted = 0;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_SOLUONG_DieuChinh_DS
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT);
    SELECT (SELECT (SELECT Sheet, KhoaDong, Cot, TenCot, GiaTriGoc, GiaTriMoi, LyDo, NguoiSua, NgaySua = CONVERT(VARCHAR(16), NgaySua, 120)
                    FROM dbo.HR_SOLUONG_DIEUCHINH
                    WHERE IsDeleted = 0 AND Nam = @Nam AND Thang = @Thang
                    ORDER BY NgaySua DESC
                    FOR JSON PATH, INCLUDE_NULL_VALUES) AS Dong
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_SOLUONG_DieuChinh_Luu
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT),
            @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @Sheet VARCHAR(30) = JSON_VALUE(@ThamSo, '$.Sheet'),
            @KhoaDong NVARCHAR(200) = JSON_VALUE(@ThamSo, '$.KhoaDong'),
            @Cot NVARCHAR(100) = JSON_VALUE(@ThamSo, '$.Cot'),
            @TenCot NVARCHAR(200) = JSON_VALUE(@ThamSo, '$.TenCot'),
            @Goc NVARCHAR(500) = JSON_VALUE(@ThamSo, '$.GiaTriGoc'),
            @Moi NVARCHAR(500) = JSON_VALUE(@ThamSo, '$.GiaTriMoi'),
            @LyDo NVARCHAR(500) = JSON_VALUE(@ThamSo, '$.LyDo');
    IF @Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12 OR ISNULL(@Sheet, '') = '' OR ISNULL(@KhoaDong, '') = '' OR ISNULL(@Cot, '') = ''
        THROW 50001, N'Thiếu kỳ, sheet, dòng hoặc cột cần sửa.', 1;

    DECLARE @Id UNIQUEIDENTIFIER, @GocCu NVARCHAR(500);
    SELECT @Id = Id, @GocCu = GiaTriGoc FROM dbo.HR_SOLUONG_DIEUCHINH
    WHERE IsDeleted = 0 AND Nam = @Nam AND Thang = @Thang AND Sheet = @Sheet AND KhoaDong = @KhoaDong AND Cot = @Cot;

    IF ISNULL(@Moi, N'') = ISNULL(ISNULL(@GocCu, @Goc), N'')
    BEGIN   -- sửa về đúng số gốc = phục hồi
        UPDATE dbo.HR_SOLUONG_DIEUCHINH SET IsDeleted = 1, NguoiPhucHoi = @Nguoi, NgayPhucHoi = GETDATE() WHERE Id = @Id;
    END
    ELSE IF @Id IS NULL
        INSERT dbo.HR_SOLUONG_DIEUCHINH (Nam, Thang, Sheet, KhoaDong, Cot, TenCot, GiaTriGoc, GiaTriMoi, LyDo, NguoiSua)
        VALUES (@Nam, @Thang, @Sheet, @KhoaDong, @Cot, @TenCot, @Goc, @Moi, @LyDo, @Nguoi);
    ELSE
        UPDATE dbo.HR_SOLUONG_DIEUCHINH   -- giữ GiaTriGoc của lần sửa đầu
        SET GiaTriMoi = @Moi, LyDo = ISNULL(@LyDo, LyDo), TenCot = ISNULL(@TenCot, TenCot), NguoiSua = @Nguoi, NgaySua = GETDATE()
        WHERE Id = @Id;

    EXEC dbo.sp_HR_SOLUONG_DieuChinh_DS @ThamSo, @Nguoi;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_SOLUONG_DieuChinh_PhucHoi
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- Sheet/KhoaDong/Cot để trống = phục hồi tất cả trong phạm vi (cả kỳ, hoặc cả sheet)
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT),
            @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @Sheet VARCHAR(30) = NULLIF(JSON_VALUE(@ThamSo, '$.Sheet'), ''),
            @KhoaDong NVARCHAR(200) = NULLIF(JSON_VALUE(@ThamSo, '$.KhoaDong'), ''),
            @Cot NVARCHAR(100) = NULLIF(JSON_VALUE(@ThamSo, '$.Cot'), '');
    IF @Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12 THROW 50001, N'Thiếu kỳ cần phục hồi.', 1;
    UPDATE dbo.HR_SOLUONG_DIEUCHINH SET IsDeleted = 1, NguoiPhucHoi = @Nguoi, NgayPhucHoi = GETDATE()
    WHERE IsDeleted = 0 AND Nam = @Nam AND Thang = @Thang
      AND (@Sheet IS NULL OR Sheet = @Sheet) AND (@KhoaDong IS NULL OR KhoaDong = @KhoaDong) AND (@Cot IS NULL OR Cot = @Cot);
    EXEC dbo.sp_HR_SOLUONG_DieuChinh_DS @ThamSo, @Nguoi;
END
GO
