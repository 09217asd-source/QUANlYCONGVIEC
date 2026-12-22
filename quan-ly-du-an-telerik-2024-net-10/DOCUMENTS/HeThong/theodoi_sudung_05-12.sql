/* =====================================================================
   NÂNG CẤP THEO DÕI SỬ DỤNG — ghi mỗi lượt mở màn/chức năng của người dùng
   → thống kê chức năng dùng NHIỀU nhất / ÍT nhất, theo người, theo ngày.
   Nhẹ (fire-and-forget từ FE), chỉ đọc khi thống kê. Tạo DEV trước (05/12/2026). PROD: ĐÃ CHẠY 06/12/2026 theo lệnh chủ dự án — md5 sp_HT_SuDung_Ghi 837DDDFF029ECEBC48ABF836058B4F23, sp_HT_SuDung_ThongKe F0BDD17B7AA43126F584D0B9CDAF9AC4 khớp DEV; bảng + 3 index giống DEV, 0 dòng.
   ===================================================================== */
IF OBJECT_ID('dbo.HT_SUDUNG_LOG','U') IS NULL
BEGIN
  CREATE TABLE dbo.HT_SUDUNG_LOG (
    Id        BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HT_SUDUNG_LOG PRIMARY KEY,
    UserName  VARCHAR(256) NULL,
    DonViId   UNIQUEIDENTIFIER NULL,
    Url       NVARCHAR(400) NOT NULL,       -- pathname (chữ thường, bỏ query)
    TieuDe    NVARCHAR(400) NULL,           -- tên chức năng (best-effort từ menu/tiêu đề)
    NgayGio   DATETIME NOT NULL CONSTRAINT DF_HT_SUDUNG_LOG_NgayGio DEFAULT(GETDATE()),
    IpAddress VARCHAR(64) NULL
  );
  CREATE INDEX IX_HT_SUDUNG_LOG_Url ON dbo.HT_SUDUNG_LOG(Url);
  CREATE INDEX IX_HT_SUDUNG_LOG_NgayGio ON dbo.HT_SUDUNG_LOG(NgayGio);
  CREATE INDEX IX_HT_SUDUNG_LOG_User ON dbo.HT_SUDUNG_LOG(UserName);
END
GO

/* Ghi 1 lượt dùng (gọi từ FE, fire-and-forget) */
CREATE OR ALTER PROCEDURE dbo.sp_HT_SuDung_Ghi
    @UserName VARCHAR(256) = NULL, @DonViId UNIQUEIDENTIFIER = NULL,
    @Url NVARCHAR(400), @TieuDe NVARCHAR(400) = NULL, @IpAddress VARCHAR(64) = NULL
AS
BEGIN
  SET NOCOUNT ON;
  IF @Url IS NULL OR LTRIM(RTRIM(@Url)) = N'' RETURN;
  -- bỏ qua tài nguyên tĩnh / nhịp nền
  IF @Url LIKE N'%/account/%' OR @Url LIKE N'%onlineheartbeat%' OR @Url LIKE N'%/thongbao/%'
     OR @Url LIKE N'%.js' OR @Url LIKE N'%.css' OR @Url LIKE N'%.png' OR @Url LIKE N'%.woff%' RETURN;
  INSERT dbo.HT_SUDUNG_LOG (UserName, DonViId, Url, TieuDe, NgayGio, IpAddress)
  VALUES (NULLIF(LTRIM(RTRIM(@UserName)),N''), @DonViId, LOWER(LTRIM(RTRIM(@Url))), NULLIF(LTRIM(RTRIM(@TieuDe)),N''), GETDATE(), @IpAddress);
END
GO

/* Thống kê: nhiều nhất / ít nhất / theo người / theo ngày.
   4 bộ kết quả: (0) tổng quan, (1) theo chức năng (sort giảm — nhiều→ít), (2) theo người, (3) theo ngày. */
CREATE OR ALTER PROCEDURE dbo.sp_HT_SuDung_ThongKe
    @TuNgay DATE = NULL, @DenNgay DATE = NULL, @UserName VARCHAR(256) = NULL, @Top INT = 50
AS
BEGIN
  SET NOCOUNT ON;
  IF @TuNgay IS NULL SET @TuNgay = CAST(DATEADD(DAY,-30,GETDATE()) AS DATE);
  IF @DenNgay IS NULL SET @DenNgay = CAST(GETDATE() AS DATE);
  IF @Top IS NULL OR @Top < 1 SET @Top = 50;
  DECLARE @d2 DATETIME = DATEADD(DAY,1,CAST(@DenNgay AS DATETIME));

  ;WITH L AS (
    SELECT * FROM dbo.HT_SUDUNG_LOG
    WHERE NgayGio >= CAST(@TuNgay AS DATETIME) AND NgayGio < @d2
      AND (@UserName IS NULL OR UserName = @UserName)
  )
  SELECT COUNT(*) AS TongLuot, COUNT(DISTINCT UserName) AS SoNguoi,
         COUNT(DISTINCT Url) AS SoChucNang, MIN(NgayGio) AS TuThucTe, MAX(NgayGio) AS DenThucTe
  FROM L;

  ;WITH L AS (
    SELECT * FROM dbo.HT_SUDUNG_LOG
    WHERE NgayGio >= CAST(@TuNgay AS DATETIME) AND NgayGio < @d2
      AND (@UserName IS NULL OR UserName = @UserName)
  )
  SELECT TOP (@Top) Url,
         MAX(TieuDe) AS TieuDe,
         COUNT(*) AS SoLuot,
         COUNT(DISTINCT UserName) AS SoNguoi,
         MAX(NgayGio) AS LanCuoi
  FROM L GROUP BY Url
  ORDER BY SoLuot DESC;

  ;WITH L AS (
    SELECT * FROM dbo.HT_SUDUNG_LOG
    WHERE NgayGio >= CAST(@TuNgay AS DATETIME) AND NgayGio < @d2
      AND (@UserName IS NULL OR UserName = @UserName)
  )
  SELECT TOP (@Top) ISNULL(UserName,N'(ẩn danh)') AS UserName,
         COUNT(*) AS SoLuot, COUNT(DISTINCT Url) AS SoChucNang, MAX(NgayGio) AS LanCuoi
  FROM L GROUP BY UserName
  ORDER BY SoLuot DESC;

  ;WITH L AS (
    SELECT * FROM dbo.HT_SUDUNG_LOG
    WHERE NgayGio >= CAST(@TuNgay AS DATETIME) AND NgayGio < @d2
      AND (@UserName IS NULL OR UserName = @UserName)
  )
  SELECT CAST(NgayGio AS DATE) AS Ngay, COUNT(*) AS SoLuot, COUNT(DISTINCT UserName) AS SoNguoi
  FROM L GROUP BY CAST(NgayGio AS DATE)
  ORDER BY Ngay;
END
GO
