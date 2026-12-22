/* ĐÃ CHẠY DEV + PROD 10/12/2026 sau deploy BE (chủ dự án xác nhận), md5 5/5 khớp. Phục hồi: DROP TRIGGER dbo.trg_NK_HR_QUATRINH_BACLUONG, dbo.trg_NK_HR_DM_MUCLUONG_COSO, dbo.trg_NK_HR_PHUCAP_KY, dbo.trg_NK_HR_LUONGKHOAN_THANG, dbo.trg_NK_HR_CAUHINH_LUONG; */
/* 01/12/2026 — PHẦN 2 nhật ký tham số lương: trigger cho 5 bảng EF Core đang ghi.
   ⚠ CHỈ CHẠY SAU KHI ĐÃ DEPLOY BE/CORE có khai báo tb.HasTrigger("trg_NK_…") trong DbContext (BE/DBContent, CORE/ENTITIES/DBContent).
   Chạy trước khi deploy → EF Core SaveChanges trên các bảng này sẽ lỗi (OUTPUT clause + trigger). Cần bảng HR_NHATKY_THAMSO_LUONG (phần 1). */
CREATE OR ALTER TRIGGER dbo.trg_NK_HR_QUATRINH_BACLUONG ON dbo.HR_QUATRINH_BACLUONG AFTER INSERT, UPDATE, DELETE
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
    SELECT 'HR_QUATRINH_BACLUONG', N'Quá trình bậc lương', CONVERT(NVARCHAR(50), Khoa), NhanSuId, HanhDong, Truoc, Sau, Nguoi FROM x
    WHERE NOT (HanhDong = 'U' AND ISNULL(Truoc, N'') = ISNULL(Sau, N''));   -- bỏ cập nhật không đổi gì
END
GO
CREATE OR ALTER TRIGGER dbo.trg_NK_HR_DM_MUCLUONG_COSO ON dbo.HR_DM_MUCLUONG_COSO AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    ;WITH x AS (
        SELECT Khoa = COALESCE(i.Id, d.Id), NhanSuId = CAST(NULL AS UNIQUEIDENTIFIER),
               HanhDong = CASE WHEN d.Id IS NULL THEN 'I' WHEN i.Id IS NULL THEN 'D' ELSE 'U' END,
               Truoc = (SELECT d2.* FROM deleted d2 WHERE d2.Id = d.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES),
               Sau = (SELECT i2.* FROM inserted i2 WHERE i2.Id = i.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES),
               Nguoi = COALESCE(i.NguoiSua, i.NguoiTao, d.NguoiSua)
        FROM inserted i FULL JOIN deleted d ON d.Id = i.Id)
    INSERT dbo.HR_NHATKY_THAMSO_LUONG (Bang, TenBang, KhoaId, NhanSuId, HanhDong, TruocJson, SauJson, NguoiSua)
    SELECT 'HR_DM_MUCLUONG_COSO', N'Mức lương cơ sở', CONVERT(NVARCHAR(50), Khoa), NhanSuId, HanhDong, Truoc, Sau, Nguoi FROM x
    WHERE NOT (HanhDong = 'U' AND ISNULL(Truoc, N'') = ISNULL(Sau, N''));   -- bỏ cập nhật không đổi gì
END
GO
CREATE OR ALTER TRIGGER dbo.trg_NK_HR_PHUCAP_KY ON dbo.HR_PHUCAP_KY AFTER INSERT, UPDATE, DELETE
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
    SELECT 'HR_PHUCAP_KY', N'Khoản trong kỳ (thêm giờ, TUDA, tạm ứng)', CONVERT(NVARCHAR(50), Khoa), NhanSuId, HanhDong, Truoc, Sau, Nguoi FROM x
    WHERE NOT (HanhDong = 'U' AND ISNULL(Truoc, N'') = ISNULL(Sau, N''));   -- bỏ cập nhật không đổi gì
END
GO
CREATE OR ALTER TRIGGER dbo.trg_NK_HR_LUONGKHOAN_THANG ON dbo.HR_LUONGKHOAN_THANG AFTER INSERT, UPDATE, DELETE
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
    SELECT 'HR_LUONGKHOAN_THANG', N'Lương khoán tháng', CONVERT(NVARCHAR(50), Khoa), NhanSuId, HanhDong, Truoc, Sau, Nguoi FROM x
    WHERE NOT (HanhDong = 'U' AND ISNULL(Truoc, N'') = ISNULL(Sau, N''));   -- bỏ cập nhật không đổi gì
END
GO
CREATE OR ALTER TRIGGER dbo.trg_NK_HR_CAUHINH_LUONG ON dbo.HR_CAUHINH_LUONG AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    ;WITH x AS (
        SELECT Khoa = COALESCE(i.Id, d.Id), NhanSuId = CAST(NULL AS UNIQUEIDENTIFIER),
               HanhDong = CASE WHEN d.Id IS NULL THEN 'I' WHEN i.Id IS NULL THEN 'D' ELSE 'U' END,
               Truoc = (SELECT d2.* FROM deleted d2 WHERE d2.Id = d.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES),
               Sau = (SELECT i2.* FROM inserted i2 WHERE i2.Id = i.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES),
               Nguoi = COALESCE(i.NguoiSua, i.NguoiTao, d.NguoiSua)
        FROM inserted i FULL JOIN deleted d ON d.Id = i.Id)
    INSERT dbo.HR_NHATKY_THAMSO_LUONG (Bang, TenBang, KhoaId, NhanSuId, HanhDong, TruocJson, SauJson, NguoiSua)
    SELECT 'HR_CAUHINH_LUONG', N'Cấu hình lương tháng', CONVERT(NVARCHAR(50), Khoa), NhanSuId, HanhDong, Truoc, Sau, Nguoi FROM x
    WHERE NOT (HanhDong = 'U' AND ISNULL(Truoc, N'') = ISNULL(Sau, N''));   -- bỏ cập nhật không đổi gì
END
GO
