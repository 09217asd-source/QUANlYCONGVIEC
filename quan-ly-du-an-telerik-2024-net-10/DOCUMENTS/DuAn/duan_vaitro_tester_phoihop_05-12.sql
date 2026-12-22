-- =====================================================================
-- Dự án — vai trò theo hình Drive «smartbee DA MỚI» (nhóm 26): Leader (= Người chủ trì, có sẵn) · Code phối hợp · Tester · Test phối hợp
-- 05/12/2026, lượt 23 rà soát hình Drive.
-- Bảng phụ DUAN_QUANLYDUAN_VAITRO (KHÔNG thêm cột vào bảng EF DUAN_QUANLYDUAN / DUAN_QUANLYDUAN_PHANCONGNHANSU)
--   → BE/FE cũ chạy bình thường dù bảng chưa có; popup dự án bắt lỗi, bỏ qua.
-- TaiKhoanId = TAIKHOAN.Id (cùng quy ước NguoiChuTriId / PHANCONGNHANSU.NhanSuId).
-- SP sp_DUAN_VaiTro(@iUserName, @iThaoTac DOC|LUU, @iJson):
--   DOC {DuAnId} → VaiTro, TaiKhoanId, Ten
--   LUU {DuAnId | MaDuAn, Tester, CodePH:[...], TestPH:[...]} — ghi đè cả bộ vai trò; nhật ký ở DUAN_QUANLYDUAN_VAITRO_LS
--   Quyền ghi: quản trị (fn_QCV_LaQuanTri) · người chủ trì · người tạo dự án.
-- Idempotent. Trạng thái chạy: DEV + PROD 05/12/2026 (PROD theo lệnh chủ dự án «Chạy lên PROD»)
-- =====================================================================
IF OBJECT_ID('dbo.DUAN_QUANLYDUAN_VAITRO','U') IS NULL
BEGIN
    CREATE TABLE dbo.DUAN_QUANLYDUAN_VAITRO(
        Id         UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_QUANLYDUAN_VAITRO PRIMARY KEY DEFAULT NEWID(),
        DuAnId     UNIQUEIDENTIFIER NOT NULL,
        VaiTro     VARCHAR(20) NOT NULL,      -- TESTER | CODE_PH | TEST_PH
        TaiKhoanId UNIQUEIDENTIFIER NOT NULL,
        ThuTu      INT NOT NULL CONSTRAINT DF_DUAN_QLDA_VAITRO_ThuTu DEFAULT (0),
        NguoiTao   NVARCHAR(100) NULL,
        NgayTao    DATETIME NOT NULL CONSTRAINT DF_DUAN_QLDA_VAITRO_NgayTao DEFAULT (GETDATE()),
        CONSTRAINT FK_DUAN_QLDA_VAITRO_DUAN FOREIGN KEY (DuAnId) REFERENCES dbo.DUAN_QUANLYDUAN(Id),
        CONSTRAINT CK_DUAN_QLDA_VAITRO_VaiTro CHECK (VaiTro IN ('TESTER','CODE_PH','TEST_PH'))
    );
    CREATE UNIQUE INDEX UX_DUAN_QLDA_VAITRO ON dbo.DUAN_QUANLYDUAN_VAITRO(DuAnId, VaiTro, TaiKhoanId);
END
GO
IF OBJECT_ID('dbo.DUAN_QUANLYDUAN_VAITRO_LS','U') IS NULL
    CREATE TABLE dbo.DUAN_QUANLYDUAN_VAITRO_LS(
        Id       BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DUAN_QLDA_VAITRO_LS PRIMARY KEY,
        DuAnId   UNIQUEIDENTIFIER NOT NULL,
        Truoc    NVARCHAR(MAX) NULL,
        Sau      NVARCHAR(MAX) NULL,
        NguoiSua NVARCHAR(100) NULL,
        NgaySua  DATETIME NOT NULL CONSTRAINT DF_DUAN_QLDA_VAITRO_LS_NgaySua DEFAULT (GETDATE())
    );
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_VaiTro
    @iUserName NVARCHAR(100), @iThaoTac VARCHAR(10), @iJson NVARCHAR(MAX)
AS
BEGIN
    -- Dự án: Tester / Code phối hợp / Test phối hợp (hình Drive «DA MỚI») — 05/12/2026
    SET NOCOUNT ON;
    DECLARE @tt VARCHAR(10) = UPPER(ISNULL(@iThaoTac,'DOC'));
    IF ISJSON(ISNULL(@iJson,'{}')) = 0 THROW 51301, N'Dữ liệu gửi lên không hợp lệ.', 1;
    DECLARE @da UNIQUEIDENTIFIER = TRY_CAST(NULLIF(JSON_VALUE(@iJson,'$.DuAnId'),'') AS UNIQUEIDENTIFIER);
    DECLARE @ma NVARCHAR(100) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson,'$.MaDuAn'))),'');
    IF @da IS NULL AND @ma IS NOT NULL
        SELECT TOP 1 @da = Id FROM dbo.DUAN_QUANLYDUAN WHERE MaDuAn = @ma AND ISNULL(IsDeleted,0) = 0 ORDER BY NgayTao DESC;

    IF @tt = 'DOC'
    BEGIN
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
        THROW 51304, N'Chỉ người chủ trì, người tạo dự án hoặc quản trị được đổi Tester / người phối hợp.', 1;

    DECLARE @moi TABLE (VaiTro VARCHAR(20), TaiKhoanId UNIQUEIDENTIFIER, ThuTu INT);
    INSERT @moi SELECT 'TESTER', TRY_CAST(NULLIF(JSON_VALUE(@iJson,'$.Tester'),'') AS UNIQUEIDENTIFIER), 0;
    INSERT @moi SELECT 'CODE_PH', TRY_CAST([value] AS UNIQUEIDENTIFIER), CAST([key] AS INT) FROM OPENJSON(@iJson,'$.CodePH');
    INSERT @moi SELECT 'TEST_PH', TRY_CAST([value] AS UNIQUEIDENTIFIER), CAST([key] AS INT) FROM OPENJSON(@iJson,'$.TestPH');
    DELETE m FROM @moi m WHERE m.TaiKhoanId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN tk WHERE tk.Id = m.TaiKhoanId);
    -- bỏ trùng trong cùng vai trò
    ;WITH x AS (SELECT *, ROW_NUMBER() OVER (PARTITION BY VaiTro, TaiKhoanId ORDER BY ThuTu) rn FROM @moi) DELETE FROM x WHERE rn > 1;

    DECLARE @truoc NVARCHAR(MAX) = (SELECT VaiTro, CAST(TaiKhoanId AS VARCHAR(36)) TaiKhoanId FROM dbo.DUAN_QUANLYDUAN_VAITRO WHERE DuAnId = @da ORDER BY VaiTro, ThuTu FOR JSON PATH);
    DECLARE @sau NVARCHAR(MAX) = (SELECT VaiTro, CAST(TaiKhoanId AS VARCHAR(36)) TaiKhoanId FROM @moi ORDER BY VaiTro, ThuTu FOR JSON PATH);
    IF ISNULL(@truoc,'') <> ISNULL(@sau,'')
    BEGIN
        BEGIN TRAN;
        DELETE dbo.DUAN_QUANLYDUAN_VAITRO WHERE DuAnId = @da;
        INSERT dbo.DUAN_QUANLYDUAN_VAITRO(DuAnId, VaiTro, TaiKhoanId, ThuTu, NguoiTao)
        SELECT @da, VaiTro, TaiKhoanId, ThuTu, @iUserName FROM @moi;
        INSERT dbo.DUAN_QUANLYDUAN_VAITRO_LS(DuAnId, Truoc, Sau, NguoiSua) VALUES (@da, @truoc, @sau, @iUserName);
        COMMIT;
    END
    SELECT CAST(@da AS VARCHAR(36)) AS DuAnId, CASE WHEN ISNULL(@truoc,'') <> ISNULL(@sau,'') THEN 1 ELSE 0 END AS DaDoi;
END
GO
