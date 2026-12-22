/* 01/12/2026 — NHẬT KÝ THAY ĐỔI THAM SỐ TÍNH LƯƠNG (truy vết bất kỳ lúc nào).
   Mọi thêm / sửa / xoá trên các bảng đầu vào tính lương được ghi lại TỰ ĐỘNG (trigger): bảng, khoá dòng, nhân sự, thao tác,
   giá trị TRƯỚC / SAU (JSON đầy đủ dòng), người, lúc ghi. Kết hợp với ngày hiệu lực có sẵn trong từng bảng → truy xuất được
   «dữ liệu có hiệu lực tại ngày X» và «ai đã sửa gì, lúc nào».
   Các bảng EF Core đang ghi (HR_QUATRINH_BACLUONG, HR_DM_MUCLUONG_COSO, HR_PHUCAP_KY, HR_LUONGKHOAN_THANG, HR_CAUHINH_LUONG) đã khai báo HasTrigger trong DbContext (BE/DBContent).
   PROD + DEV. Chạy lại được. */
IF OBJECT_ID('dbo.HR_NHATKY_THAMSO_LUONG') IS NULL
BEGIN
    CREATE TABLE dbo.HR_NHATKY_THAMSO_LUONG (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HR_NHATKY_THAMSO_LUONG PRIMARY KEY,
        Bang VARCHAR(60) NOT NULL, TenBang NVARCHAR(100) NULL, KhoaId NVARCHAR(50) NULL, NhanSuId UNIQUEIDENTIFIER NULL,
        HanhDong CHAR(1) NOT NULL,                   -- I thêm · U sửa · D xoá
        TruocJson NVARCHAR(MAX) NULL, SauJson NVARCHAR(MAX) NULL,
        NguoiSua NVARCHAR(256) NULL, LucSua DATETIME NOT NULL DEFAULT GETDATE(), DangNhapSql NVARCHAR(128) NULL DEFAULT SUSER_SNAME());
    CREATE INDEX IX_HR_NHATKY_THAMSO_LUONG_NS ON dbo.HR_NHATKY_THAMSO_LUONG (NhanSuId, LucSua);
    CREATE INDEX IX_HR_NHATKY_THAMSO_LUONG_LUC ON dbo.HR_NHATKY_THAMSO_LUONG (LucSua) INCLUDE (Bang, HanhDong);
END
GO
CREATE OR ALTER TRIGGER dbo.trg_NK_HR_LUONG_THAMSO_NHANSU ON dbo.HR_LUONG_THAMSO_NHANSU AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    ;WITH x AS (
        SELECT Khoa = COALESCE(i.Id, d.Id), NhanSuId = COALESCE(i.NhanSuId, d.NhanSuId),
               HanhDong = CASE WHEN d.Id IS NULL THEN 'I' WHEN i.Id IS NULL THEN 'D' ELSE 'U' END,
               Truoc = (SELECT d2.* FROM deleted d2 WHERE d2.Id = d.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES),
               Sau = (SELECT i2.* FROM inserted i2 WHERE i2.Id = i.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES),
               Nguoi = COALESCE(i.NguoiSua, i.NguoiTao, d.NguoiSua)
        FROM inserted i FULL JOIN deleted d ON d.Id = i.Id)
    INSERT dbo.HR_NHATKY_THAMSO_LUONG (Bang, TenBang, KhoaId, NhanSuId, HanhDong, TruocJson, SauJson, NguoiSua)
    SELECT 'HR_LUONG_THAMSO_NHANSU', N'Chế độ lương (E, cơm, xăng)', CONVERT(NVARCHAR(50), Khoa), NhanSuId, HanhDong, Truoc, Sau, Nguoi FROM x
    WHERE NOT (HanhDong = 'U' AND ISNULL(Truoc, N'') = ISNULL(Sau, N''));   -- bỏ cập nhật không đổi gì
END
GO
CREATE OR ALTER TRIGGER dbo.trg_NK_HR_NHANSU_DIENBIEN_LOAI ON dbo.HR_NHANSU_DIENBIEN_LOAI AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    ;WITH x AS (
        SELECT Khoa = COALESCE(i.Id, d.Id), NhanSuId = COALESCE(i.NhanSuId, d.NhanSuId),
               HanhDong = CASE WHEN d.Id IS NULL THEN 'I' WHEN i.Id IS NULL THEN 'D' ELSE 'U' END,
               Truoc = (SELECT d2.* FROM deleted d2 WHERE d2.Id = d.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES),
               Sau = (SELECT i2.* FROM inserted i2 WHERE i2.Id = i.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES),
               Nguoi = COALESCE(i.NguoiSua, i.NguoiTao, d.NguoiSua)
        FROM inserted i FULL JOIN deleted d ON d.Id = i.Id)
    INSERT dbo.HR_NHATKY_THAMSO_LUONG (Bang, TenBang, KhoaId, NhanSuId, HanhDong, TruocJson, SauJson, NguoiSua)
    SELECT 'HR_NHANSU_DIENBIEN_LOAI', N'Loại nhân viên theo thời gian', CONVERT(NVARCHAR(50), Khoa), NhanSuId, HanhDong, Truoc, Sau, Nguoi FROM x
    WHERE NOT (HanhDong = 'U' AND ISNULL(Truoc, N'') = ISNULL(Sau, N''));   -- bỏ cập nhật không đổi gì
END
GO
CREATE OR ALTER TRIGGER dbo.trg_NK_HR_NHANSU_DOTLAMVIEC ON dbo.HR_NHANSU_DOTLAMVIEC AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    ;WITH x AS (
        SELECT Khoa = COALESCE(i.Id, d.Id), NhanSuId = COALESCE(i.NhanSuId, d.NhanSuId),
               HanhDong = CASE WHEN d.Id IS NULL THEN 'I' WHEN i.Id IS NULL THEN 'D' ELSE 'U' END,
               Truoc = (SELECT d2.* FROM deleted d2 WHERE d2.Id = d.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES),
               Sau = (SELECT i2.* FROM inserted i2 WHERE i2.Id = i.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES),
               Nguoi = COALESCE(i.NguoiSua, i.NguoiTao, d.NguoiSua)
        FROM inserted i FULL JOIN deleted d ON d.Id = i.Id)
    INSERT dbo.HR_NHATKY_THAMSO_LUONG (Bang, TenBang, KhoaId, NhanSuId, HanhDong, TruocJson, SauJson, NguoiSua)
    SELECT 'HR_NHANSU_DOTLAMVIEC', N'Đợt làm việc (vào / nghỉ / công ty)', CONVERT(NVARCHAR(50), Khoa), NhanSuId, HanhDong, Truoc, Sau, Nguoi FROM x
    WHERE NOT (HanhDong = 'U' AND ISNULL(Truoc, N'') = ISNULL(Sau, N''));   -- bỏ cập nhật không đổi gì
END
GO
CREATE OR ALTER TRIGGER dbo.trg_NK_HR_LUONG_DONVI_CHITRA ON dbo.HR_LUONG_DONVI_CHITRA AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    ;WITH x AS (
        SELECT Khoa = COALESCE(i.Id, d.Id), NhanSuId = COALESCE(i.NhanSuId, d.NhanSuId),
               HanhDong = CASE WHEN d.Id IS NULL THEN 'I' WHEN i.Id IS NULL THEN 'D' ELSE 'U' END,
               Truoc = (SELECT d2.* FROM deleted d2 WHERE d2.Id = d.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES),
               Sau = (SELECT i2.* FROM inserted i2 WHERE i2.Id = i.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES),
               Nguoi = COALESCE(i.NguoiSua, i.NguoiTao, d.NguoiSua)
        FROM inserted i FULL JOIN deleted d ON d.Id = i.Id)
    INSERT dbo.HR_NHATKY_THAMSO_LUONG (Bang, TenBang, KhoaId, NhanSuId, HanhDong, TruocJson, SauJson, NguoiSua)
    SELECT 'HR_LUONG_DONVI_CHITRA', N'Đơn vị chi trả khác', CONVERT(NVARCHAR(50), Khoa), NhanSuId, HanhDong, Truoc, Sau, Nguoi FROM x
    WHERE NOT (HanhDong = 'U' AND ISNULL(Truoc, N'') = ISNULL(Sau, N''));   -- bỏ cập nhật không đổi gì
END
GO
CREATE OR ALTER TRIGGER dbo.trg_NK_HR_DM_THANGBANG_LUONG_PHIENBAN ON dbo.HR_DM_THANGBANG_LUONG_PHIENBAN AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    ;WITH x AS (
        SELECT Khoa = COALESCE(i.Id, d.Id), NhanSuId = CAST(NULL AS UNIQUEIDENTIFIER),
               HanhDong = CASE WHEN d.Id IS NULL THEN 'I' WHEN i.Id IS NULL THEN 'D' ELSE 'U' END,
               Truoc = (SELECT d2.* FROM deleted d2 WHERE d2.Id = d.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES),
               Sau = (SELECT i2.* FROM inserted i2 WHERE i2.Id = i.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES),
               Nguoi = COALESCE(i.NguoiTao, d.NguoiTao)
        FROM inserted i FULL JOIN deleted d ON d.Id = i.Id)
    INSERT dbo.HR_NHATKY_THAMSO_LUONG (Bang, TenBang, KhoaId, NhanSuId, HanhDong, TruocJson, SauJson, NguoiSua)
    SELECT 'HR_DM_THANGBANG_LUONG_PHIENBAN', N'Thang bảng lương (phiên bản)', CONVERT(NVARCHAR(50), Khoa), NhanSuId, HanhDong, Truoc, Sau, Nguoi FROM x
    WHERE NOT (HanhDong = 'U' AND ISNULL(Truoc, N'') = ISNULL(Sau, N''));   -- bỏ cập nhật không đổi gì
END
GO
GO
