/* 16/12/2026 — KHO TỆP THÔNG MINH: nén theo luồng + chống trùng SHA-256 + tối ưu kho tệp cũ.
   Thiết kế: DOCUMENTS/HeThong/KhoTep/ThietKe_KhoTep_ThongMinh_16-12.md · Code: BE/Helper/KhoTep, CORE/MODELS/COMMON/KhoTepDoc.cs
   - HT_TEP_KHOI      («PhysicalFileBlobs»): một dòng / một nội dung (sha256) — đường khối, cỡ gốc / cỡ lưu, cách nén, số tham chiếu.
   - HT_TEP_BIDANH    : đường cũ «Files/…/x.pdf» (giữ nguyên trong bảng nghiệp vụ) → khối. Id dùng cho /files/view|download/{Id}.
   - HT_TEP_TOIUU_LO  : nhật ký mỗi lượt kiểm thử / tối ưu.
   - sp_HT_TepKhoi_Ghi: ghi khối + bí danh trong MỘT giao dịch (BE gọi trước khi xoá tệp gốc).
   KHÔNG sửa bảng nghiệp vụ, KHÔNG đổi đường dẫn tệp nào. Quyền: dùng chức năng sẵn có «cauhinhhethong_kholuutrucontroller» (không thêm SYS_MENU).
   Chạy lại được nhiều lần. Đã chạy: DEV ✓ 16/12/2026 22:00 (thử trên máy ảo đạt, dữ liệu thử đã xoá) · PROD ✓ 16/12/2026 (chủ dự án «Chạy PROD SQL kho tệp»; md5 sp_HT_TepKhoi_Ghi 0834ADDC… khớp DEV, 3 bảng 0 dòng) */
SET NOCOUNT ON;
GO
IF OBJECT_ID('dbo.HT_TEP_KHOI') IS NULL
CREATE TABLE dbo.HT_TEP_KHOI (
    Id               UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HT_TEP_KHOI PRIMARY KEY DEFAULT NEWID(),
    FileHashSha256   CHAR(64)         NOT NULL,
    PhysicalPath     NVARCHAR(400)    NOT NULL,          -- tương đối thư mục Files («__khotep/ab/<sha>.zst» hoặc tệp «tại chỗ» chưa trùng)
    OriginalSize     BIGINT           NOT NULL,
    StoredSize       BIGINT           NOT NULL,
    CompressionMode  VARCHAR(10)      NOT NULL,          -- None | Zstd | WebP
    ContentType      NVARCHAR(150)    NULL,
    ReferenceCount   INT              NOT NULL CONSTRAINT DF_HT_TEP_KHOI_Ref DEFAULT 0,
    CreatedAt        DATETIME2(0)     NOT NULL CONSTRAINT DF_HT_TEP_KHOI_Tao DEFAULT SYSDATETIME(),
    UpdatedAt        DATETIME2(0)     NULL,
    CONSTRAINT UX_HT_TEP_KHOI_Sha UNIQUE (FileHashSha256)
);
GO
IF OBJECT_ID('dbo.HT_TEP_BIDANH') IS NULL
CREATE TABLE dbo.HT_TEP_BIDANH (
    Id               UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HT_TEP_BIDANH PRIMARY KEY DEFAULT NEWID(),
    LogicalPath      NVARCHAR(1000)   NOT NULL,          -- «Files/…/x.pdf» như trong bảng nghiệp vụ
    LogicalPathHash  BINARY(32)       NOT NULL,          -- SHA2_256(LOWER(LogicalPath)) — khoá duy nhất (đường dài quá giới hạn chỉ mục)
    KhoiId           UNIQUEIDENTIFIER NOT NULL CONSTRAINT FK_HT_TEP_BIDANH_KHOI REFERENCES dbo.HT_TEP_KHOI(Id),
    TenGoc           NVARCHAR(400)    NULL,
    NgaySuaGoc       DATETIME2(0)     NULL,
    CreatedAt        DATETIME2(0)     NOT NULL CONSTRAINT DF_HT_TEP_BIDANH_Tao DEFAULT SYSDATETIME(),
    UpdatedAt        DATETIME2(0)     NULL,
    CONSTRAINT UX_HT_TEP_BIDANH_Duong UNIQUE (LogicalPathHash)
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HT_TEP_BIDANH_Khoi')
    CREATE INDEX IX_HT_TEP_BIDANH_Khoi ON dbo.HT_TEP_BIDANH (KhoiId);
GO
IF OBJECT_ID('dbo.HT_TEP_TOIUU_LO') IS NULL
CREATE TABLE dbo.HT_TEP_TOIUU_LO (
    Id        BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HT_TEP_TOIUU_LO PRIMARY KEY,
    Viec      VARCHAR(10)   NOT NULL,                  -- KIEMTHU | TOIUU
    TrangThai VARCHAR(10)   NOT NULL,                  -- XONG | DADUNG | LOI
    Nguoi     NVARCHAR(100) NULL,
    BatDau    DATETIME2(0)  NULL,
    KetThuc   DATETIME2(0)  NULL,
    SoTep     INT NOT NULL, ByteTruoc BIGINT NOT NULL, ByteSau BIGINT NOT NULL,
    SoNen     INT NOT NULL, SoTrung INT NOT NULL, SoGiu INT NOT NULL, SoLoi INT NOT NULL,
    ChiTiet   NVARCHAR(MAX) NULL
);
GO
CREATE OR ALTER PROCEDURE dbo.sp_HT_TepKhoi_Ghi
    @Sha CHAR(64), @PhysicalPath NVARCHAR(400), @OriginalSize BIGINT, @StoredSize BIGINT, @CompressionMode VARCHAR(10),
    @ContentType NVARCHAR(150) = NULL, @LogicalPath NVARCHAR(1000), @TenGoc NVARCHAR(400) = NULL, @NgaySuaGoc DATETIME2(0) = NULL
AS
/* 16/12/2026 — kho tệp thông minh: ghi khối (thêm mới hoặc +1 tham chiếu) + bí danh đường cũ → khối. BE gọi trong giao dịch, xoá tệp gốc SAU khi lệnh này xong. */
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @KhoiId UNIQUEIDENTIFIER, @Hash BINARY(32) = HASHBYTES('SHA2_256', LOWER(@LogicalPath)), @CuKhoi UNIQUEIDENTIFIER;
    SELECT @KhoiId = Id FROM dbo.HT_TEP_KHOI WITH (UPDLOCK, HOLDLOCK) WHERE FileHashSha256 = @Sha;
    IF @KhoiId IS NULL
    BEGIN
        SET @KhoiId = NEWID();
        INSERT dbo.HT_TEP_KHOI (Id, FileHashSha256, PhysicalPath, OriginalSize, StoredSize, CompressionMode, ContentType, ReferenceCount)
        VALUES (@KhoiId, @Sha, @PhysicalPath, @OriginalSize, @StoredSize, @CompressionMode, @ContentType, 0);
    END
    ELSE IF @PhysicalPath LIKE N'\_\_khotep/%' ESCAPE '\'
        UPDATE dbo.HT_TEP_KHOI SET PhysicalPath = @PhysicalPath, StoredSize = @StoredSize, CompressionMode = @CompressionMode,
               ContentType = ISNULL(@ContentType, ContentType), UpdatedAt = SYSDATETIME()
        WHERE Id = @KhoiId AND PhysicalPath NOT LIKE N'\_\_khotep/%' ESCAPE '\';

    SELECT @CuKhoi = KhoiId FROM dbo.HT_TEP_BIDANH WITH (UPDLOCK, HOLDLOCK) WHERE LogicalPathHash = @Hash;
    IF @CuKhoi IS NULL
    BEGIN
        INSERT dbo.HT_TEP_BIDANH (LogicalPath, LogicalPathHash, KhoiId, TenGoc, NgaySuaGoc) VALUES (@LogicalPath, @Hash, @KhoiId, @TenGoc, @NgaySuaGoc);
        UPDATE dbo.HT_TEP_KHOI SET ReferenceCount = ReferenceCount + 1, UpdatedAt = SYSDATETIME() WHERE Id = @KhoiId;
    END
    ELSE IF @CuKhoi <> @KhoiId
    BEGIN   -- cùng đường cũ nhưng nội dung đã đổi (tệp bị ghi đè) → trỏ sang khối mới
        UPDATE dbo.HT_TEP_BIDANH SET KhoiId = @KhoiId, TenGoc = @TenGoc, NgaySuaGoc = @NgaySuaGoc, UpdatedAt = SYSDATETIME() WHERE LogicalPathHash = @Hash;
        UPDATE dbo.HT_TEP_KHOI SET ReferenceCount = CASE WHEN ReferenceCount > 0 THEN ReferenceCount - 1 ELSE 0 END, UpdatedAt = SYSDATETIME() WHERE Id = @CuKhoi;
        UPDATE dbo.HT_TEP_KHOI SET ReferenceCount = ReferenceCount + 1, UpdatedAt = SYSDATETIME() WHERE Id = @KhoiId;
    END
    SELECT @KhoiId AS KhoiId;
END
GO
SELECT OBJECT_ID('dbo.HT_TEP_KHOI') AS Khoi, OBJECT_ID('dbo.HT_TEP_BIDANH') AS BiDanh, OBJECT_ID('dbo.HT_TEP_TOIUU_LO') AS Lo, OBJECT_ID('dbo.sp_HT_TepKhoi_Ghi') AS Sp;
/* ===== PHỤC HỒI (chỉ khi CHƯA có tệp nào được tối ưu — nếu đã có tệp «.sbz» thì bấm «Trả tệp gốc» trên màn trước, đừng xoá bảng) =====
DROP PROCEDURE dbo.sp_HT_TepKhoi_Ghi; DROP TABLE dbo.HT_TEP_BIDANH; DROP TABLE dbo.HT_TEP_KHOI; DROP TABLE dbo.HT_TEP_TOIUU_LO;
*/
