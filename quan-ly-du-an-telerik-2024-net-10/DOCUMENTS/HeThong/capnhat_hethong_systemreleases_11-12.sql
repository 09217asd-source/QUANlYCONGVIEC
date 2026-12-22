/* =====================================================================================================
   11/12/2026 — TỰ ĐỘNG CẬP NHẬT KHÔNG GIÁN ĐOẠN · QUẢN TRỊ TẬP TRUNG · PHỤC HỒI / SỬA CHỮA
   Code: PROJECTBASE/BE/Helper/CapNhat/(tệp .cs) (cổng điều phối + YARP + API api/system/updates/…),
         FE /CauHinhHeThong/CapNhatHeThong (wwwroot/js/sb-capnhat-hethong.js), build-release.ps1 ở gốc repo.
   Hướng dẫn: DOCUMENTS/HeThong/HuongDan_CapNhat_KhongGianDoan_11-12.md

   3 bảng (KHÔNG thuộc mô hình EF — BE đọc/ghi bằng ADO thuần, không cần deploy lại EF):
     dbo.SystemReleases          — mỗi gói cập nhật (.zip) tải lên + trạng thái cài đặt
     dbo.SystemReleaseLogs       — nhật ký từng bước + nhật ký thao tác quản trị (ai, lúc nào, IP)
     dbo.SystemReleaseMigrations — script SQL trong gói đã chạy (bỏ qua khi cài lại / sửa chữa)

   Idempotent: chạy lại nhiều lần không sao (chỉ tạo khi chưa có, thêm cột/ràng buộc khi thiếu).
   ĐÃ CHẠY: DEV QUANLYDUAN_2024_DEV 11/12/2026 · PROD QUANLYDUAN_2024 11/12/2026 (chủ dự án «chạy PROD SQL SystemReleases»; cấu trúc 45 cột/chỉ mục/ràng buộc md5 EFDFD8BB = DEV)
   ===================================================================================================== */
SET NOCOUNT ON;
GO

IF OBJECT_ID(N'dbo.SystemReleases', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.SystemReleases
    (
        Id              INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_SystemReleases PRIMARY KEY,
        Version         NVARCHAR(64)   NOT NULL,
        UpdateScope     NVARCHAR(20)   NOT NULL,             -- FrontendOnly / BackendOnly / FullStack
        HasBackend      BIT            NOT NULL CONSTRAINT DF_SystemReleases_HasBackend DEFAULT (0),
        HasFrontend     BIT            NOT NULL CONSTRAINT DF_SystemReleases_HasFrontend DEFAULT (0),
        PackageFileName NVARCHAR(260)  NULL,
        PackagePath     NVARCHAR(1000) NULL,
        PackageSize     BIGINT         NULL,
        ChecksumSha256  VARCHAR(64)    NULL,                 -- SHA-256 tổng hợp nội dung gói (manifest.sha256, đã kiểm)
        Status          NVARCHAR(20)   NOT NULL CONSTRAINT DF_SystemReleases_Status DEFAULT (N'Uploaded'),
        IsCurrent       BIT            NOT NULL CONSTRAINT DF_SystemReleases_IsCurrent DEFAULT (0),   -- bản ĐANG CHẠY (chỉ một dòng = 1)
        ReleaseFolder   NVARCHAR(1000) NULL,
        ReleaseNotes    NVARCHAR(MAX)  NULL,
        ManifestJson    NVARCHAR(MAX)  NULL,                 -- manifest rút gọn (không gồm danh sách tệp)
        CreatedAt       DATETIME2(0)   NOT NULL CONSTRAINT DF_SystemReleases_CreatedAt DEFAULT (SYSDATETIME()),
        CreatedBy       NVARCHAR(100)  NULL,
        DeployedAt      DATETIME2(0)   NULL,
        DeployedBy      NVARCHAR(100)  NULL,
        RolledBackAt    DATETIME2(0)   NULL,
        RolledBackBy    NVARCHAR(100)  NULL,
        ErrorLog        NVARCHAR(MAX)  NULL
    );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'CK_SystemReleases_Status')
    ALTER TABLE dbo.SystemReleases WITH CHECK ADD CONSTRAINT CK_SystemReleases_Status
        CHECK (Status IN (N'Uploaded', N'Verifying', N'Deploying', N'Active', N'Failed', N'RolledBack'));
GO
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'CK_SystemReleases_Scope')
    ALTER TABLE dbo.SystemReleases WITH CHECK ADD CONSTRAINT CK_SystemReleases_Scope
        CHECK (UpdateScope IN (N'FrontendOnly', N'BackendOnly', N'FullStack'));
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_SystemReleases_CreatedAt' AND object_id = OBJECT_ID(N'dbo.SystemReleases'))
    CREATE INDEX IX_SystemReleases_CreatedAt ON dbo.SystemReleases (CreatedAt DESC) INCLUDE (Version, Status, UpdateScope, IsCurrent);
GO
-- chỉ một bản đang chạy
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UX_SystemReleases_IsCurrent' AND object_id = OBJECT_ID(N'dbo.SystemReleases'))
    CREATE UNIQUE INDEX UX_SystemReleases_IsCurrent ON dbo.SystemReleases (IsCurrent) WHERE IsCurrent = 1;
GO

IF OBJECT_ID(N'dbo.SystemReleaseLogs', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.SystemReleaseLogs
    (
        Id         BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_SystemReleaseLogs PRIMARY KEY,
        ReleaseId  INT            NULL,
        Action     NVARCHAR(30)   NOT NULL,                  -- upload / deploy / rollback / repair / tu-phuc-hoi / xem …
        Step       TINYINT        NULL,                      -- 1..6 (bước cài đặt) hoặc NULL
        Level      NVARCHAR(10)   NOT NULL CONSTRAINT DF_SystemReleaseLogs_Level DEFAULT (N'INFO'),   -- INFO / WARN / ERROR / AUDIT
        Message    NVARCHAR(MAX)  NOT NULL,
        Actor      NVARCHAR(100)  NULL,
        ClientIp   NVARCHAR(64)   NULL,
        CreatedAt  DATETIME2(3)   NOT NULL CONSTRAINT DF_SystemReleaseLogs_CreatedAt DEFAULT (SYSDATETIME())
    );
    CREATE INDEX IX_SystemReleaseLogs_Release ON dbo.SystemReleaseLogs (ReleaseId, Id);
END
GO

IF OBJECT_ID(N'dbo.SystemReleaseMigrations', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.SystemReleaseMigrations
    (
        Id             INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_SystemReleaseMigrations PRIMARY KEY,
        ReleaseId      INT            NULL,
        ScriptName     NVARCHAR(260)  NOT NULL,
        ChecksumSha256 VARCHAR(64)    NOT NULL,
        AppliedAt      DATETIME2(0)   NOT NULL CONSTRAINT DF_SystemReleaseMigrations_AppliedAt DEFAULT (SYSDATETIME()),
        AppliedBy      NVARCHAR(100)  NULL
    );
    CREATE UNIQUE INDEX UX_SystemReleaseMigrations ON dbo.SystemReleaseMigrations (ScriptName, ChecksumSha256);
END
GO

/* Kiểm nhanh:
   SELECT TOP 20 Id, Version, UpdateScope, Status, IsCurrent, CreatedAt, DeployedAt, DeployedBy FROM dbo.SystemReleases ORDER BY Id DESC;
   SELECT TOP 100 * FROM dbo.SystemReleaseLogs ORDER BY Id DESC;
   Phục hồi (gỡ hẳn): DROP TABLE dbo.SystemReleaseMigrations; DROP TABLE dbo.SystemReleaseLogs; DROP TABLE dbo.SystemReleases;
*/
