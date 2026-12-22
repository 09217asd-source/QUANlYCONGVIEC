/* ===== ĐÃ CHẠY PROD 30/11/2026 (phiên chính) — PROD giống hệt DEV, KHÔNG chạy lại ===== */
/* =====================================================================
   GAP #3 — Phụ lục hợp đồng lao động (màn riêng).
   Hợp đồng NS ở NHANSU_QUANLYHOPDONG (NhanSuId → THONGTINNHANSU.Id); chưa có bảng phụ lục HĐ lao động
   (DUAN_QUANLYDUAN_PHULUCHD là của hợp đồng dự án). Thêm bảng + SP; phụ lục có hiệu lực tự áp:
   gia hạn → đổi HD_DenNgay, điều chỉnh lương → đổi LuongHopDong (1 lần, cờ DaApDung).
   Tạo DEV trước; PROD *** CHỜ DUYỆT ***. 30/11/2026.
   ===================================================================== */
IF OBJECT_ID('dbo.HR_HOPDONG_PHULUC','U') IS NULL
BEGIN
  CREATE TABLE dbo.HR_HOPDONG_PHULUC (
    Id             UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_HOPDONG_PHULUC PRIMARY KEY DEFAULT NEWID(),
    HopDongId      UNIQUEIDENTIFIER NOT NULL,   -- → NHANSU_QUANLYHOPDONG.Id
    NhanSuId       UNIQUEIDENTIFIER NULL,        -- tiện lọc; → THONGTINNHANSU.Id
    SoPhuLuc       NVARCHAR(256) NULL,
    LoaiPhuLuc     INT NOT NULL DEFAULT(3),      -- 1=Gia hạn HĐ, 2=Điều chỉnh lương, 3=Điều chỉnh khác
    NgayKy         DATE NULL,
    NgayHieuLuc    DATE NULL,
    NgayKetThucMoi DATE NULL,                     -- khi gia hạn
    LuongMoi       FLOAT NULL,                    -- khi điều chỉnh lương
    NoiDung        NVARCHAR(MAX) NULL,
    GhiChu         NVARCHAR(MAX) NULL,
    DaApDung       BIT NOT NULL DEFAULT(0),
    NgayTao        DATETIME NOT NULL DEFAULT(GETDATE()),
    NguoiTao       NVARCHAR(256) NULL,
    NgaySua        DATETIME NULL,
    NguoiSua       NVARCHAR(256) NULL,
    NgayXoa        DATETIME NULL,
    NguoiXoa       NVARCHAR(256) NULL,
    IsActived      BIT NOT NULL DEFAULT(1),
    IsDeleted      BIT NOT NULL DEFAULT(0)
  );
  CREATE INDEX IX_HR_HOPDONG_PHULUC_HD ON dbo.HR_HOPDONG_PHULUC(HopDongId) WHERE IsDeleted=0;
END
GO

/* Danh sách hợp đồng của 1 nhân sự (đổ combo trong form phụ lục) */
CREATE OR ALTER PROCEDURE dbo.sp_HR_HopDongPhuLuc_HopDongCuaNhanSu
    @NhanSuId UNIQUEIDENTIFIER
AS
BEGIN
  SET NOCOUNT ON;
  SELECT h.Id, h.SoHopDong, h.NgayHopDong, h.HD_TuNgay, h.HD_DenNgay, h.LuongHopDong, lhd.TenGoi AS LoaiHopDong
  FROM dbo.NHANSU_QUANLYHOPDONG h
  LEFT JOIN dbo.DM_LOAIHOPDONGLAODONG lhd ON lhd.Id = h.LoaiHopDongId
  WHERE h.NhanSuId=@NhanSuId AND ISNULL(h.IsDeleted,0)=0
  ORDER BY h.NgayHopDong DESC;
END
GO

/* Danh sách phụ lục (lọc nhân sự / hợp đồng / loại / từ khoá), phân trang */
CREATE OR ALTER PROCEDURE dbo.sp_HR_HopDongPhuLuc_GetListPaging
    @NhanSuId UNIQUEIDENTIFIER = NULL, @HopDongId UNIQUEIDENTIFIER = NULL,
    @LoaiPhuLuc INT = NULL, @Keyword NVARCHAR(256) = NULL,
    @PageIndex INT = 1, @PageSize INT = 20
AS
BEGIN
  SET NOCOUNT ON;
  IF @PageIndex<1 SET @PageIndex=1; IF @PageSize<1 SET @PageSize=20;
  ;WITH q AS (
    SELECT pl.Id, pl.HopDongId, pl.NhanSuId, pl.SoPhuLuc, pl.LoaiPhuLuc, pl.NgayKy, pl.NgayHieuLuc,
           pl.NgayKetThucMoi, pl.LuongMoi, pl.NoiDung, pl.GhiChu, pl.DaApDung, pl.NgayTao,
           h.SoHopDong, ns.MaNhanSu, ns.HoTen
    FROM dbo.HR_HOPDONG_PHULUC pl
    JOIN dbo.NHANSU_QUANLYHOPDONG h ON h.Id = pl.HopDongId
    LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = pl.NhanSuId
    WHERE pl.IsDeleted=0
      AND (@NhanSuId IS NULL OR pl.NhanSuId=@NhanSuId)
      AND (@HopDongId IS NULL OR pl.HopDongId=@HopDongId)
      AND (@LoaiPhuLuc IS NULL OR pl.LoaiPhuLuc=@LoaiPhuLuc)
      AND (@Keyword IS NULL OR ns.HoTen LIKE N'%'+@Keyword+N'%' OR ns.MaNhanSu LIKE N'%'+@Keyword+N'%'
           OR pl.SoPhuLuc LIKE N'%'+@Keyword+N'%' OR h.SoHopDong LIKE N'%'+@Keyword+N'%')
  )
  SELECT *, (SELECT COUNT(*) FROM q) AS TongSo
  FROM q ORDER BY NgayKy DESC, NgayTao DESC
  OFFSET (@PageIndex-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_HopDongPhuLuc_GetById @Id UNIQUEIDENTIFIER
AS
BEGIN
  SET NOCOUNT ON;
  SELECT pl.*, h.SoHopDong, ns.MaNhanSu, ns.HoTen
  FROM dbo.HR_HOPDONG_PHULUC pl
  JOIN dbo.NHANSU_QUANLYHOPDONG h ON h.Id=pl.HopDongId
  LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id=pl.NhanSuId
  WHERE pl.Id=@Id AND pl.IsDeleted=0;
END
GO

/* Save: upsert + áp hiệu lực 1 lần (gia hạn → HD_DenNgay; điều chỉnh lương → LuongHopDong) */
CREATE OR ALTER PROCEDURE dbo.sp_HR_HopDongPhuLuc_Save
    @Id UNIQUEIDENTIFIER=NULL, @HopDongId UNIQUEIDENTIFIER, @SoPhuLuc NVARCHAR(256)=NULL,
    @LoaiPhuLuc INT, @NgayKy DATE=NULL, @NgayHieuLuc DATE=NULL,
    @NgayKetThucMoi DATE=NULL, @LuongMoi FLOAT=NULL, @NoiDung NVARCHAR(MAX)=NULL,
    @GhiChu NVARCHAR(MAX)=NULL, @NguoiThaoTac NVARCHAR(256)=N'system'
AS
BEGIN
  SET NOCOUNT ON;
  BEGIN TRY
    BEGIN TRAN;
    DECLARE @now DATETIME=GETDATE();
    DECLARE @NhanSuId UNIQUEIDENTIFIER = (SELECT NhanSuId FROM dbo.NHANSU_QUANLYHOPDONG WHERE Id=@HopDongId);
    IF @Id IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.HR_HOPDONG_PHULUC WHERE Id=@Id)
    BEGIN
      SET @Id = ISNULL(@Id, NEWID());
      INSERT dbo.HR_HOPDONG_PHULUC (Id,HopDongId,NhanSuId,SoPhuLuc,LoaiPhuLuc,NgayKy,NgayHieuLuc,NgayKetThucMoi,LuongMoi,NoiDung,GhiChu,DaApDung,NgayTao,NguoiTao,IsActived,IsDeleted)
      VALUES (@Id,@HopDongId,@NhanSuId,@SoPhuLuc,@LoaiPhuLuc,@NgayKy,@NgayHieuLuc,@NgayKetThucMoi,@LuongMoi,@NoiDung,@GhiChu,0,@now,@NguoiThaoTac,1,0);
    END
    ELSE
      UPDATE dbo.HR_HOPDONG_PHULUC
        SET HopDongId=@HopDongId, NhanSuId=@NhanSuId, SoPhuLuc=@SoPhuLuc, LoaiPhuLuc=@LoaiPhuLuc, NgayKy=@NgayKy,
            NgayHieuLuc=@NgayHieuLuc, NgayKetThucMoi=@NgayKetThucMoi, LuongMoi=@LuongMoi, NoiDung=@NoiDung,
            GhiChu=@GhiChu, NgaySua=@now, NguoiSua=@NguoiThaoTac
      WHERE Id=@Id;

    DECLARE @daAp BIT = (SELECT DaApDung FROM dbo.HR_HOPDONG_PHULUC WHERE Id=@Id);
    IF @daAp=0 AND @NgayHieuLuc IS NOT NULL AND @NgayHieuLuc <= CAST(@now AS DATE)
    BEGIN
      IF @LoaiPhuLuc=1 AND @NgayKetThucMoi IS NOT NULL
        UPDATE dbo.NHANSU_QUANLYHOPDONG SET HD_DenNgay=@NgayKetThucMoi, NgaySua=@now, NguoiSua=@NguoiThaoTac WHERE Id=@HopDongId;
      ELSE IF @LoaiPhuLuc=2 AND @LuongMoi IS NOT NULL
        UPDATE dbo.NHANSU_QUANLYHOPDONG SET LuongHopDong=@LuongMoi, NgaySua=@now, NguoiSua=@NguoiThaoTac WHERE Id=@HopDongId;
      UPDATE dbo.HR_HOPDONG_PHULUC SET DaApDung=1 WHERE Id=@Id;
    END
    COMMIT;
    SELECT 1 AS Success, N'Đã lưu phụ lục hợp đồng' AS [Message], @Id AS Id;
  END TRY
  BEGIN CATCH
    IF @@TRANCOUNT>0 ROLLBACK;
    SELECT 0 AS Success, ERROR_MESSAGE() AS [Message], CAST(NULL AS UNIQUEIDENTIFIER) AS Id;
  END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_HopDongPhuLuc_Delete @Id UNIQUEIDENTIFIER, @NguoiThaoTac NVARCHAR(256)=N'system'
AS
BEGIN
  SET NOCOUNT ON;
  UPDATE dbo.HR_HOPDONG_PHULUC SET IsDeleted=1, NgayXoa=GETDATE(), NguoiXoa=@NguoiThaoTac WHERE Id=@Id;
  SELECT 1 AS Success, N'Đã xóa phụ lục' AS [Message];
END
GO
