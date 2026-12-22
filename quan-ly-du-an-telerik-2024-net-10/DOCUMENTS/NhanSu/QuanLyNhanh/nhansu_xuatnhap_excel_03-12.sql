/* =====================================================================================================================
   03/12/2026 — NHÂN SỰ › Quản lý nhanh: XUẤT EXCEL → điền / sửa → NHẬP LẠI (xem trước khác biệt, người dùng xác nhận)
   - sp_HR_NSN_XuatCot(@iIds, @iCots): giá trị hiện tại các trường được phép sửa (HR_NHANSU_TRUONG.ChoSua = 1) của danh sách người.
     Dùng cho xuất Excel VÀ để so khác biệt khi nhập (máy chủ tự so, không tin dữ liệu gửi lên).
   - Ghi thật vẫn qua sp_HR_NSN_Luu có sẵn (cùng kiểm tra + nhật ký như sửa tay) — KHÔNG sửa SP cũ.
   - HR_NHANSU_NHAPEXCEL: gom các lô (LoId) của một lần nhập → «Hoàn tác lần nhập» = sp_HR_NSN_PhucHoi từng lô, ngược thứ tự.
   Ô trống trong Excel = KHÔNG ĐỔI (không xoá dữ liệu thật). CREATE OR ALTER — y hệt DEV + PROD. Script không ghi dữ liệu.
   ===================================================================================================================== */
IF OBJECT_ID('dbo.HR_NHANSU_NHAPEXCEL') IS NULL
CREATE TABLE dbo.HR_NHANSU_NHAPEXCEL (
    Id BIGINT IDENTITY(1,1) PRIMARY KEY,
    NhapId UNIQUEIDENTIFIER NOT NULL,
    LoId UNIQUEIDENTIFIER NOT NULL,
    TenFile NVARCHAR(260) NULL,
    SoO INT NULL,
    NguoiNhap VARCHAR(256) NULL,
    NgayNhap DATETIME NOT NULL DEFAULT GETDATE()
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_NHANSU_NHAPEXCEL_Nhap' AND object_id = OBJECT_ID('dbo.HR_NHANSU_NHAPEXCEL'))
    CREATE INDEX IX_HR_NHANSU_NHAPEXCEL_Nhap ON dbo.HR_NHANSU_NHAPEXCEL (NhapId, Id);
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_XuatCot
    @iIds NVARCHAR(MAX), @iCots NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ids dbo.HR_NSN_DS;
    INSERT @ids SELECT DISTINCT TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) FROM STRING_SPLIT(@iIds, ',') WHERE TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) IS NOT NULL;
    IF (SELECT COUNT(*) FROM @ids) > 10000 THROW 52191, N'Mỗi lần tối đa 10.000 người.', 1;
    -- chỉ trường cho phép sửa, đúng tên cột thật của THONGTINNHANSU (chống chèn SQL)
    DECLARE @f TABLE (ThuTu INT IDENTITY, Cot SYSNAME, Kieu VARCHAR(10));
    INSERT @f (Cot, Kieu)
    SELECT f.Cot, f.Kieu FROM STRING_SPLIT(@iCots, ',') s JOIN dbo.HR_NHANSU_TRUONG f ON f.Cot = LTRIM(RTRIM(s.value))
    WHERE f.ChoSua = 1 AND COL_LENGTH('dbo.THONGTINNHANSU', f.Cot) IS NOT NULL;
    IF NOT EXISTS (SELECT 1 FROM @f) THROW 52192, N'Chưa chọn trường nào được phép sửa.', 1;
    DECLARE @sel NVARCHAR(MAX) = (SELECT STRING_AGG(CAST(N', NULLIF(LTRIM(RTRIM(' + CASE WHEN Kieu = 'date' THEN N'CONVERT(VARCHAR(10), t.' + QUOTENAME(Cot) + N', 23)'
                                    WHEN Kieu = 'so' THEN N'CONVERT(NVARCHAR(50), CAST(t.' + QUOTENAME(Cot) + N' AS DECIMAL(19,4)))'
                                    ELSE N'CONVERT(NVARCHAR(MAX), t.' + QUOTENAME(Cot) + N')' END + N')), N'''') ' + QUOTENAME(Cot) AS NVARCHAR(MAX)), N'') WITHIN GROUP (ORDER BY ThuTu) FROM @f);
    DECLARE @sql NVARCHAR(MAX) = N'SELECT CAST(t.Id AS VARCHAR(36)) Id, t.MaNhanSu, t.HoTen' + @sel +
        N' FROM dbo.THONGTINNHANSU t JOIN @ids d ON d.Id = t.Id WHERE ISNULL(t.IsDeleted, 0) = 0 ORDER BY t.HoTen';
    EXEC sp_executesql @sql, N'@ids dbo.HR_NSN_DS READONLY', @ids;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_NhapExcel_GhiLo
    @iUserName VARCHAR(256), @iNhapId UNIQUEIDENTIFIER, @iLoId UNIQUEIDENTIFIER, @iTenFile NVARCHAR(260) = NULL, @iSoO INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT dbo.HR_NHANSU_NHAPEXCEL (NhapId, LoId, TenFile, SoO, NguoiNhap) VALUES (@iNhapId, @iLoId, @iTenFile, @iSoO, @iUserName);
END
GO

/* Các lần nhập gần đây */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_NhapExcel_Ds
    @iSo INT = 30
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP (@iSo) CAST(n.NhapId AS VARCHAR(36)) NhapId, MIN(n.TenFile) TenFile, MIN(n.NguoiNhap) NguoiNhap, MIN(n.NgayNhap) NgayNhap,
           COUNT(*) SoLo, SUM(ISNULL(n.SoO, 0)) SoO,
           (SELECT COUNT(DISTINCT l.NhanSuId) FROM dbo.HR_NHANSU_SUANHANH_LS l WHERE l.LoId IN (SELECT x.LoId FROM dbo.HR_NHANSU_NHAPEXCEL x WHERE x.NhapId = n.NhapId)) SoNguoi,
           (SELECT COUNT(*) FROM dbo.HR_NHANSU_SUANHANH_LS l WHERE l.DaPhucHoi = 1 AND l.LoId IN (SELECT x.LoId FROM dbo.HR_NHANSU_NHAPEXCEL x WHERE x.NhapId = n.NhapId)) SoODaPhucHoi
    FROM dbo.HR_NHANSU_NHAPEXCEL n
    GROUP BY n.NhapId
    ORDER BY MIN(n.NgayNhap) DESC;
END
GO

/* Hoàn tác cả lần nhập: phục hồi từng lô, lô sau trước (ô đã bị đổi tiếp sau đó → giữ giá trị mới, đếm «bỏ qua») */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_NhapExcel_HoanTac
    @iUserName VARCHAR(256), @iNhapId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_NHAPEXCEL WHERE NhapId = @iNhapId) THROW 52193, N'Không tìm thấy lần nhập.', 1;
    DECLARE @kq TABLE (SoPhucHoi INT, SoBoQua INT);
    DECLARE @lo UNIQUEIDENTIFIER;
    DECLARE cr CURSOR LOCAL FAST_FORWARD FOR SELECT LoId FROM dbo.HR_NHANSU_NHAPEXCEL WHERE NhapId = @iNhapId ORDER BY Id DESC;
    OPEN cr; FETCH NEXT FROM cr INTO @lo;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        INSERT @kq EXEC dbo.sp_HR_NSN_PhucHoi @iUserName, NULL, @lo;
        FETCH NEXT FROM cr INTO @lo;
    END
    CLOSE cr; DEALLOCATE cr;
    SELECT ISNULL(SUM(SoPhucHoi), 0) SoPhucHoi, ISNULL(SUM(SoBoQua), 0) SoBoQua FROM @kq;
END
GO
