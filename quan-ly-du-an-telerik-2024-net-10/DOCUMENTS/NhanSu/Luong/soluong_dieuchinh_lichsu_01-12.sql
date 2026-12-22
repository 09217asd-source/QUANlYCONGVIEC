/* 01/12/2026 — SỔ LƯƠNG: SỬA SỐ NHIỀU LẦN, LƯU VẾT ĐẦY ĐỦ + COMMENT TẠI Ô SỬA.
   Trước: sửa lần 2 ghi đè lần 1 (chỉ còn số gốc + số mới nhất), lý do tuỳ chọn.
   Nay:
     • HR_SOLUONG_DIEUCHINH vẫn là «trạng thái hiện tại» của ô (số gốc theo công thức + số đang dùng + comment mới nhất + SoLan).
     • HR_SOLUONG_DIEUCHINH_LS: MỖI lần sửa / phục hồi là 1 dòng (Lần, số trước, số sau, comment, người, lúc) — không bao giờ ghi đè.
     • Sửa phải có comment (lý do / căn cứ) → hiện như comment Excel tại ô; chuột phải ô → xem toàn bộ lịch sử ô đó.
   Khởi tạo lịch sử từ các ô đã sửa trước đây (1 dòng/ô). Cầu nối: sl-dc-ds · sl-dc-luu · sl-dc-phuchoi · sl-dc-ls (mới). PROD + DEV. */
IF COL_LENGTH('dbo.HR_SOLUONG_DIEUCHINH', 'SoLan') IS NULL ALTER TABLE dbo.HR_SOLUONG_DIEUCHINH ADD SoLan INT NOT NULL CONSTRAINT DF_HR_SOLUONG_DIEUCHINH_SoLan DEFAULT 1;
GO
IF OBJECT_ID('dbo.HR_SOLUONG_DIEUCHINH_LS', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HR_SOLUONG_DIEUCHINH_LS (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HR_SOLUONG_DIEUCHINH_LS PRIMARY KEY,
        Nam INT NOT NULL, Thang INT NOT NULL, Sheet VARCHAR(30) NOT NULL, KhoaDong NVARCHAR(200) NOT NULL, Cot NVARCHAR(100) NOT NULL, TenCot NVARCHAR(200) NULL,
        Lan INT NOT NULL, HanhDong VARCHAR(10) NOT NULL,          -- SUA | PHUCHOI
        GiaTriGoc NVARCHAR(500) NULL,                             -- số theo công thức (để đối chiếu)
        GiaTriTruoc NVARCHAR(500) NULL, GiaTriSau NVARCHAR(500) NULL,
        GhiChu NVARCHAR(1000) NULL,                               -- comment tại ô
        NguoiSua NVARCHAR(100) NULL, NgaySua DATETIME NOT NULL DEFAULT GETDATE());
    CREATE INDEX IX_HR_SOLUONG_DIEUCHINH_LS ON dbo.HR_SOLUONG_DIEUCHINH_LS (Nam, Thang, Sheet, KhoaDong, Cot, Id);
    -- khởi tạo từ ô đã sửa trước đây (đang hiệu lực và đã phục hồi)
    INSERT dbo.HR_SOLUONG_DIEUCHINH_LS (Nam, Thang, Sheet, KhoaDong, Cot, TenCot, Lan, HanhDong, GiaTriGoc, GiaTriTruoc, GiaTriSau, GhiChu, NguoiSua, NgaySua)
    SELECT Nam, Thang, Sheet, KhoaDong, Cot, TenCot, 1, 'SUA', GiaTriGoc, GiaTriGoc, GiaTriMoi, ISNULL(LyDo, N'(sửa trước 01/12/2026 — chưa ghi lý do)'), NguoiSua, NgaySua
    FROM dbo.HR_SOLUONG_DIEUCHINH;
    INSERT dbo.HR_SOLUONG_DIEUCHINH_LS (Nam, Thang, Sheet, KhoaDong, Cot, TenCot, Lan, HanhDong, GiaTriGoc, GiaTriTruoc, GiaTriSau, GhiChu, NguoiSua, NgaySua)
    SELECT Nam, Thang, Sheet, KhoaDong, Cot, TenCot, 2, 'PHUCHOI', GiaTriGoc, GiaTriMoi, GiaTriGoc, N'Phục hồi số theo công thức', NguoiPhucHoi, NgayPhucHoi
    FROM dbo.HR_SOLUONG_DIEUCHINH WHERE IsDeleted = 1 AND NgayPhucHoi IS NOT NULL;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_SOLUONG_DieuChinh_DS
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT);
    SELECT (SELECT (SELECT d.Sheet, d.KhoaDong, d.Cot, d.TenCot, d.GiaTriGoc, d.GiaTriMoi, d.LyDo, d.NguoiSua, NgaySua = CONVERT(VARCHAR(16), d.NgaySua, 120),
                           SoLan = (SELECT COUNT(*) FROM dbo.HR_SOLUONG_DIEUCHINH_LS l WHERE l.Nam = d.Nam AND l.Thang = d.Thang AND l.Sheet = d.Sheet AND l.KhoaDong = d.KhoaDong AND l.Cot = d.Cot AND l.HanhDong = 'SUA')
                    FROM dbo.HR_SOLUONG_DIEUCHINH d
                    WHERE d.IsDeleted = 0 AND d.Nam = @Nam AND d.Thang = @Thang
                    ORDER BY d.NgaySua DESC
                    FOR JSON PATH, INCLUDE_NULL_VALUES) AS Dong
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_SOLUONG_DieuChinh_Luu
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT),
            @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @Sheet VARCHAR(30) = JSON_VALUE(@ThamSo, '$.Sheet'),
            @KhoaDong NVARCHAR(200) = JSON_VALUE(@ThamSo, '$.KhoaDong'),
            @Cot NVARCHAR(100) = JSON_VALUE(@ThamSo, '$.Cot'),
            @TenCot NVARCHAR(200) = JSON_VALUE(@ThamSo, '$.TenCot'),
            @Goc NVARCHAR(500) = JSON_VALUE(@ThamSo, '$.GiaTriGoc'),
            @Moi NVARCHAR(500) = JSON_VALUE(@ThamSo, '$.GiaTriMoi'),
            @LyDo NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.LyDo'))), N'');
    IF @Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12 OR ISNULL(@Sheet, '') = '' OR ISNULL(@KhoaDong, '') = '' OR ISNULL(@Cot, '') = ''
        THROW 50001, N'Thiếu kỳ, sheet, dòng hoặc cột cần sửa.', 1;

    DECLARE @Id UNIQUEIDENTIFIER, @GocCu NVARCHAR(500), @Truoc NVARCHAR(500);
    SELECT @Id = Id, @GocCu = GiaTriGoc, @Truoc = GiaTriMoi FROM dbo.HR_SOLUONG_DIEUCHINH
    WHERE IsDeleted = 0 AND Nam = @Nam AND Thang = @Thang AND Sheet = @Sheet AND KhoaDong = @KhoaDong AND Cot = @Cot;
    DECLARE @GocDung NVARCHAR(500) = ISNULL(@GocCu, @Goc);
    DECLARE @Lan INT = 1 + (SELECT COUNT(*) FROM dbo.HR_SOLUONG_DIEUCHINH_LS WHERE Nam = @Nam AND Thang = @Thang AND Sheet = @Sheet AND KhoaDong = @KhoaDong AND Cot = @Cot);
    IF ISNULL(@Moi, N'') <> ISNULL(@GocDung, N'') AND @LyDo IS NULL
        THROW 50002, N'Nhập ghi chú (lý do / căn cứ) cho lần sửa này — comment sẽ hiện tại ô.', 1;

    BEGIN TRAN;
    IF ISNULL(@Moi, N'') = ISNULL(@GocDung, N'')
    BEGIN   -- sửa về đúng số gốc = phục hồi
        IF @Id IS NOT NULL
        BEGIN
            UPDATE dbo.HR_SOLUONG_DIEUCHINH SET IsDeleted = 1, NguoiPhucHoi = @Nguoi, NgayPhucHoi = GETDATE() WHERE Id = @Id;
            INSERT dbo.HR_SOLUONG_DIEUCHINH_LS (Nam, Thang, Sheet, KhoaDong, Cot, TenCot, Lan, HanhDong, GiaTriGoc, GiaTriTruoc, GiaTriSau, GhiChu, NguoiSua)
            VALUES (@Nam, @Thang, @Sheet, @KhoaDong, @Cot, @TenCot, @Lan, 'PHUCHOI', @GocDung, @Truoc, @GocDung, ISNULL(@LyDo, N'Về số theo công thức'), @Nguoi);
        END
    END
    ELSE
    BEGIN
        IF @Id IS NULL
            INSERT dbo.HR_SOLUONG_DIEUCHINH (Nam, Thang, Sheet, KhoaDong, Cot, TenCot, GiaTriGoc, GiaTriMoi, LyDo, NguoiSua, SoLan)
            VALUES (@Nam, @Thang, @Sheet, @KhoaDong, @Cot, @TenCot, @Goc, @Moi, @LyDo, @Nguoi, @Lan);
        ELSE
            UPDATE dbo.HR_SOLUONG_DIEUCHINH   -- giữ GiaTriGoc của lần sửa đầu; trạng thái hiện tại = lần mới nhất
            SET GiaTriMoi = @Moi, LyDo = @LyDo, TenCot = ISNULL(@TenCot, TenCot), NguoiSua = @Nguoi, NgaySua = GETDATE(), SoLan = @Lan
            WHERE Id = @Id;
        INSERT dbo.HR_SOLUONG_DIEUCHINH_LS (Nam, Thang, Sheet, KhoaDong, Cot, TenCot, Lan, HanhDong, GiaTriGoc, GiaTriTruoc, GiaTriSau, GhiChu, NguoiSua)
        VALUES (@Nam, @Thang, @Sheet, @KhoaDong, @Cot, @TenCot, @Lan, 'SUA', @GocDung, ISNULL(@Truoc, @GocDung), @Moi, @LyDo, @Nguoi);
    END
    COMMIT;
    EXEC dbo.sp_HR_SOLUONG_DieuChinh_DS @ThamSo, @Nguoi;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_SOLUONG_DieuChinh_PhucHoi
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    -- Sheet/KhoaDong/Cot để trống = phục hồi tất cả trong phạm vi (cả kỳ, hoặc cả sheet) — mỗi ô phục hồi ghi 1 dòng lịch sử
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT),
            @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @Sheet VARCHAR(30) = NULLIF(JSON_VALUE(@ThamSo, '$.Sheet'), ''),
            @KhoaDong NVARCHAR(200) = NULLIF(JSON_VALUE(@ThamSo, '$.KhoaDong'), ''),
            @Cot NVARCHAR(100) = NULLIF(JSON_VALUE(@ThamSo, '$.Cot'), ''),
            @LyDo NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.LyDo'))), N'');
    IF @Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12 THROW 50001, N'Thiếu kỳ cần phục hồi.', 1;
    BEGIN TRAN;
    INSERT dbo.HR_SOLUONG_DIEUCHINH_LS (Nam, Thang, Sheet, KhoaDong, Cot, TenCot, Lan, HanhDong, GiaTriGoc, GiaTriTruoc, GiaTriSau, GhiChu, NguoiSua)
    SELECT d.Nam, d.Thang, d.Sheet, d.KhoaDong, d.Cot, d.TenCot,
           1 + (SELECT COUNT(*) FROM dbo.HR_SOLUONG_DIEUCHINH_LS l WHERE l.Nam = d.Nam AND l.Thang = d.Thang AND l.Sheet = d.Sheet AND l.KhoaDong = d.KhoaDong AND l.Cot = d.Cot),
           'PHUCHOI', d.GiaTriGoc, d.GiaTriMoi, d.GiaTriGoc, ISNULL(@LyDo, N'Phục hồi số theo công thức'), @Nguoi
    FROM dbo.HR_SOLUONG_DIEUCHINH d
    WHERE d.IsDeleted = 0 AND d.Nam = @Nam AND d.Thang = @Thang
      AND (@Sheet IS NULL OR d.Sheet = @Sheet) AND (@KhoaDong IS NULL OR d.KhoaDong = @KhoaDong) AND (@Cot IS NULL OR d.Cot = @Cot);
    UPDATE dbo.HR_SOLUONG_DIEUCHINH SET IsDeleted = 1, NguoiPhucHoi = @Nguoi, NgayPhucHoi = GETDATE()
    WHERE IsDeleted = 0 AND Nam = @Nam AND Thang = @Thang
      AND (@Sheet IS NULL OR Sheet = @Sheet) AND (@KhoaDong IS NULL OR KhoaDong = @KhoaDong) AND (@Cot IS NULL OR Cot = @Cot);
    COMMIT;
    EXEC dbo.sp_HR_SOLUONG_DieuChinh_DS @ThamSo, @Nguoi;
END
GO

/* lịch sử 1 ô (chuột phải ô → «Lịch sử sửa») hoặc cả kỳ (không truyền ô) */
CREATE OR ALTER PROCEDURE dbo.sp_HR_SOLUONG_DieuChinh_LichSu
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @Sheet VARCHAR(30) = NULLIF(JSON_VALUE(@ThamSo, '$.Sheet'), ''), @KhoaDong NVARCHAR(200) = NULLIF(JSON_VALUE(@ThamSo, '$.KhoaDong'), ''),
            @Cot NVARCHAR(100) = NULLIF(JSON_VALUE(@ThamSo, '$.Cot'), '');
    SELECT (SELECT (SELECT Sheet, KhoaDong, Cot, TenCot, Lan, HanhDong, GiaTriGoc, GiaTriTruoc, GiaTriSau, GhiChu, NguoiSua, NgaySua = CONVERT(VARCHAR(16), NgaySua, 120)
                    FROM dbo.HR_SOLUONG_DIEUCHINH_LS
                    WHERE Nam = @Nam AND Thang = @Thang AND (@Sheet IS NULL OR Sheet = @Sheet) AND (@KhoaDong IS NULL OR KhoaDong = @KhoaDong) AND (@Cot IS NULL OR Cot = @Cot)
                    ORDER BY Id DESC FOR JSON PATH, INCLUDE_NULL_VALUES) AS Dong
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
