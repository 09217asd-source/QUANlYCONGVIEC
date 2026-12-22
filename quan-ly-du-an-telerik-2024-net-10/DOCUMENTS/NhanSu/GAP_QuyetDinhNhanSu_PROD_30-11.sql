/* ===== ĐÃ CHẠY PROD 30/11/2026 (phiên chính) — PROD giống hệt DEV, KHÔNG chạy lại ===== */
/* =====================================================================
   GAP #1 — Quyết định nhân sự (bổ nhiệm / điều chuyển / nghỉ việc) + bàn giao.
   Khi QĐ có hiệu lực: đổi trạng thái/chức vụ/phòng ban của THONGTINNHANSU, ghi NHANSU_QUATRINH_LICHSU.
   Tạo DEV trước; PROD *** CHỜ DUYỆT *** (phiên chính rà rồi chạy). 30/11/2026.
   KHÔNG đụng HR_TRALUONG_THANG, HR_NHANSU_DONGBO_LOG.
   ===================================================================== */

/* ---- Bảng QĐ nhân sự (1 QĐ / 1 nhân sự) ---- */
IF OBJECT_ID('dbo.HR_QUYETDINH_NHANSU','U') IS NULL
BEGIN
  CREATE TABLE dbo.HR_QUYETDINH_NHANSU (
    Id              UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_QUYETDINH_NHANSU PRIMARY KEY DEFAULT NEWID(),
    NhanSuId        UNIQUEIDENTIFIER NOT NULL,
    LoaiQD          INT NOT NULL,             -- 1=Bổ nhiệm, 2=Điều chuyển, 3=Nghỉ việc
    SoQuyetDinh     NVARCHAR(256) NULL,
    NgayQuyetDinh   DATE NOT NULL,
    NgayHieuLuc     DATE NULL,
    ChucVuCuId      UNIQUEIDENTIFIER NULL,
    ChucVuMoiId     UNIQUEIDENTIFIER NULL,
    PhongBanCuId    UNIQUEIDENTIFIER NULL,
    PhongBanMoiId   UNIQUEIDENTIFIER NULL,
    DonViCuId       UNIQUEIDENTIFIER NULL,
    DonViMoiId      UNIQUEIDENTIFIER NULL,
    LyDo            NVARCHAR(MAX) NULL,
    BanGiao         NVARCHAR(MAX) NULL,        -- nội dung bàn giao (nghỉ việc)
    NguoiKy         NVARCHAR(256) NULL,
    GhiChu          NVARCHAR(MAX) NULL,
    DaApDung        BIT NOT NULL DEFAULT(0),   -- đã áp hiệu lực (đổi trạng thái NS) chưa
    NgayTao         DATETIME NOT NULL DEFAULT(GETDATE()),
    NguoiTao        NVARCHAR(256) NOT NULL DEFAULT(N'system'),
    NgaySua         DATETIME NULL,
    NguoiSua        NVARCHAR(256) NULL,
    NgayXoa         DATETIME NULL,
    NguoiXoa        NVARCHAR(256) NULL,
    IsActived       BIT NOT NULL DEFAULT(1),
    IsDeleted       BIT NOT NULL DEFAULT(0)
  );
  CREATE INDEX IX_HR_QUYETDINH_NHANSU_NhanSu ON dbo.HR_QUYETDINH_NHANSU(NhanSuId) WHERE IsDeleted=0;
END
GO

/* ---- SP Save: upsert QĐ, áp hiệu lực 1 lần (DaApDung) + ghi lịch sử ---- */
CREATE OR ALTER PROCEDURE dbo.sp_HR_QuyetDinhNhanSu_Save
    @Id UNIQUEIDENTIFIER = NULL,
    @NhanSuId UNIQUEIDENTIFIER,
    @LoaiQD INT,
    @SoQuyetDinh NVARCHAR(256) = NULL,
    @NgayQuyetDinh DATE,
    @NgayHieuLuc DATE = NULL,
    @ChucVuMoiId UNIQUEIDENTIFIER = NULL,
    @PhongBanMoiId UNIQUEIDENTIFIER = NULL,
    @DonViMoiId UNIQUEIDENTIFIER = NULL,
    @LyDo NVARCHAR(MAX) = NULL,
    @BanGiao NVARCHAR(MAX) = NULL,
    @NguoiKy NVARCHAR(256) = NULL,
    @GhiChu NVARCHAR(MAX) = NULL,
    @NguoiThaoTac NVARCHAR(256) = N'system'
AS
BEGIN
  SET NOCOUNT ON;
  BEGIN TRY
    BEGIN TRAN;
    DECLARE @now DATETIME = GETDATE();
    DECLARE @cvCu UNIQUEIDENTIFIER, @pbCu UNIQUEIDENTIFIER, @dvCu UNIQUEIDENTIFIER;
    SELECT @cvCu=ChucVuId, @pbCu=PhongBanId, @dvCu=DonViId FROM dbo.THONGTINNHANSU WHERE Id=@NhanSuId;

    IF @Id IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.HR_QUYETDINH_NHANSU WHERE Id=@Id)
    BEGIN
      SET @Id = ISNULL(@Id, NEWID());
      INSERT dbo.HR_QUYETDINH_NHANSU
        (Id,NhanSuId,LoaiQD,SoQuyetDinh,NgayQuyetDinh,NgayHieuLuc,
         ChucVuCuId,ChucVuMoiId,PhongBanCuId,PhongBanMoiId,DonViCuId,DonViMoiId,
         LyDo,BanGiao,NguoiKy,GhiChu,DaApDung,NgayTao,NguoiTao,IsActived,IsDeleted)
      VALUES
        (@Id,@NhanSuId,@LoaiQD,@SoQuyetDinh,@NgayQuyetDinh,@NgayHieuLuc,
         @cvCu,@ChucVuMoiId,@pbCu,@PhongBanMoiId,@dvCu,@DonViMoiId,
         @LyDo,@BanGiao,@NguoiKy,@GhiChu,0,@now,@NguoiThaoTac,1,0);
    END
    ELSE
    BEGIN
      UPDATE dbo.HR_QUYETDINH_NHANSU
        SET LoaiQD=@LoaiQD, SoQuyetDinh=@SoQuyetDinh, NgayQuyetDinh=@NgayQuyetDinh, NgayHieuLuc=@NgayHieuLuc,
            ChucVuMoiId=@ChucVuMoiId, PhongBanMoiId=@PhongBanMoiId, DonViMoiId=@DonViMoiId,
            LyDo=@LyDo, BanGiao=@BanGiao, NguoiKy=@NguoiKy, GhiChu=@GhiChu,
            NgaySua=@now, NguoiSua=@NguoiThaoTac
      WHERE Id=@Id;
    END

    -- Áp hiệu lực 1 lần khi đã có ngày hiệu lực <= hôm nay và chưa áp dụng
    DECLARE @daAp BIT = (SELECT DaApDung FROM dbo.HR_QUYETDINH_NHANSU WHERE Id=@Id);
    IF @daAp=0 AND @NgayHieuLuc IS NOT NULL AND @NgayHieuLuc <= CAST(@now AS DATE)
    BEGIN
      DECLARE @ten NVARCHAR(256) = (SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id=@NhanSuId);
      DECLARE @sk NVARCHAR(256) = CASE @LoaiQD WHEN 1 THEN N'Bổ nhiệm' WHEN 2 THEN N'Điều chuyển' WHEN 3 THEN N'Nghỉ việc' ELSE N'Quyết định nhân sự' END;
      DECLARE @mota NVARCHAR(MAX) = @sk + CASE WHEN @SoQuyetDinh IS NOT NULL THEN N' theo QĐ ' + @SoQuyetDinh ELSE N'' END
                                  + CASE WHEN @LyDo IS NOT NULL THEN N'. Lý do: ' + @LyDo ELSE N'' END
                                  + CASE WHEN @LoaiQD=3 AND @BanGiao IS NOT NULL THEN N'. Bàn giao: ' + @BanGiao ELSE N'' END;

      IF @LoaiQD = 3
        UPDATE dbo.THONGTINNHANSU SET IsActived=0, NgaySua=@now, NguoiSua=@NguoiThaoTac WHERE Id=@NhanSuId;
      ELSE
        UPDATE dbo.THONGTINNHANSU
          SET ChucVuId=ISNULL(@ChucVuMoiId,ChucVuId),
              PhongBanId=ISNULL(@PhongBanMoiId,PhongBanId),
              DonViId=ISNULL(@DonViMoiId,DonViId),
              IsActived=1, NgaySua=@now, NguoiSua=@NguoiThaoTac
        WHERE Id=@NhanSuId;

      INSERT dbo.NHANSU_QUATRINH_LICHSU
        (Id,NhanSuId,TuNgay,DenNgay,NoiDungSuKien,MoTa,GhiChu,NgayTao,NguoiTao,IsActived,IsDeleted)
      VALUES
        (NEWID(),@NhanSuId,@NgayHieuLuc,CASE WHEN @LoaiQD=3 THEN @NgayHieuLuc ELSE NULL END,
         @sk,@mota,@GhiChu,@now,@NguoiThaoTac,1,0);

      UPDATE dbo.HR_QUYETDINH_NHANSU SET DaApDung=1 WHERE Id=@Id;
    END
    COMMIT;
    SELECT 1 AS Success, N'Lưu quyết định thành công' AS [Message], @Id AS Id;
  END TRY
  BEGIN CATCH
    IF @@TRANCOUNT>0 ROLLBACK;
    SELECT 0 AS Success, ERROR_MESSAGE() AS [Message], CAST(NULL AS UNIQUEIDENTIFIER) AS Id;
  END CATCH
END
GO

/* ---- SP List phân trang (lọc nhân sự / loại / từ khóa) ---- */
CREATE OR ALTER PROCEDURE dbo.sp_HR_QuyetDinhNhanSu_GetListPaging
    @NhanSuId UNIQUEIDENTIFIER = NULL,
    @LoaiQD INT = NULL,
    @Keyword NVARCHAR(256) = NULL,
    @PageIndex INT = 1,
    @PageSize INT = 20
AS
BEGIN
  SET NOCOUNT ON;
  IF @PageIndex < 1 SET @PageIndex = 1;
  IF @PageSize < 1 SET @PageSize = 20;
  ;WITH q AS (
    SELECT qd.Id, qd.NhanSuId, ns.MaNhanSu, ns.HoTen, qd.LoaiQD,
           qd.SoQuyetDinh, qd.NgayQuyetDinh, qd.NgayHieuLuc,
           qd.ChucVuCuId, cvc.TenChucVu AS TenChucVuCu, qd.ChucVuMoiId, cvm.TenChucVu AS TenChucVuMoi,
           qd.PhongBanMoiId, qd.DonViMoiId, qd.LyDo, qd.BanGiao, qd.NguoiKy, qd.GhiChu, qd.DaApDung, qd.NgayTao
    FROM dbo.HR_QUYETDINH_NHANSU qd
    JOIN dbo.THONGTINNHANSU ns ON ns.Id = qd.NhanSuId
    LEFT JOIN dbo.DM_CHUCVU cvc ON cvc.Id = qd.ChucVuCuId
    LEFT JOIN dbo.DM_CHUCVU cvm ON cvm.Id = qd.ChucVuMoiId
    WHERE qd.IsDeleted=0
      AND (@NhanSuId IS NULL OR qd.NhanSuId=@NhanSuId)
      AND (@LoaiQD IS NULL OR qd.LoaiQD=@LoaiQD)
      AND (@Keyword IS NULL OR ns.HoTen LIKE N'%'+@Keyword+N'%' OR ns.MaNhanSu LIKE N'%'+@Keyword+N'%' OR qd.SoQuyetDinh LIKE N'%'+@Keyword+N'%')
  )
  SELECT *, (SELECT COUNT(*) FROM q) AS TongSo
  FROM q ORDER BY NgayQuyetDinh DESC, NgayTao DESC
  OFFSET (@PageIndex-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY;
END
GO

/* ---- SP GetById ---- */
CREATE OR ALTER PROCEDURE dbo.sp_HR_QuyetDinhNhanSu_GetById
    @Id UNIQUEIDENTIFIER
AS
BEGIN
  SET NOCOUNT ON;
  SELECT qd.*, ns.MaNhanSu, ns.HoTen
  FROM dbo.HR_QUYETDINH_NHANSU qd
  JOIN dbo.THONGTINNHANSU ns ON ns.Id=qd.NhanSuId
  WHERE qd.Id=@Id AND qd.IsDeleted=0;
END
GO

/* ---- SP Delete (soft) — KHÔNG hoàn tác hiệu lực đã áp (tránh phục hồi nhầm trạng thái NS) ---- */
CREATE OR ALTER PROCEDURE dbo.sp_HR_QuyetDinhNhanSu_Delete
    @Id UNIQUEIDENTIFIER,
    @NguoiThaoTac NVARCHAR(256) = N'system'
AS
BEGIN
  SET NOCOUNT ON;
  UPDATE dbo.HR_QUYETDINH_NHANSU
    SET IsDeleted=1, NgayXoa=GETDATE(), NguoiXoa=@NguoiThaoTac
  WHERE Id=@Id;
  SELECT 1 AS Success, N'Đã xóa quyết định' AS [Message];
END
GO

/* ===================================================================
   BỔ SUNG 30/11/2026 — Đính kèm file cho quyết định nhân sự.
   Lưu nội dung file trong DB (varbinary) → gắn liền bản ghi QĐ, sao lưu cùng DB, không phát sinh file rác.
   =================================================================== */
IF OBJECT_ID('dbo.HR_QUYETDINH_NHANSU_DINHKEM','U') IS NULL
BEGIN
  CREATE TABLE dbo.HR_QUYETDINH_NHANSU_DINHKEM (
    Id           UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_QUYETDINH_NHANSU_DINHKEM PRIMARY KEY DEFAULT NEWID(),
    QuyetDinhId  UNIQUEIDENTIFIER NOT NULL,
    TenFile      NVARCHAR(400) NOT NULL,
    LoaiFile     NVARCHAR(200) NULL,         -- content-type
    KichThuoc    BIGINT NULL,                -- byte
    NoiDung      VARBINARY(MAX) NOT NULL,
    NgayTao      DATETIME NOT NULL DEFAULT(GETDATE()),
    NguoiTao     NVARCHAR(256) NULL,
    IsDeleted    BIT NOT NULL DEFAULT(0)
  );
  CREATE INDEX IX_HR_QDNS_DINHKEM_QD ON dbo.HR_QUYETDINH_NHANSU_DINHKEM(QuyetDinhId) WHERE IsDeleted=0;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_QuyetDinhNhanSu_DinhKem_Save
    @QuyetDinhId UNIQUEIDENTIFIER, @TenFile NVARCHAR(400), @LoaiFile NVARCHAR(200)=NULL,
    @KichThuoc BIGINT=NULL, @NoiDung VARBINARY(MAX), @NguoiThaoTac NVARCHAR(256)=N'system'
AS
BEGIN
  SET NOCOUNT ON;
  DECLARE @Id UNIQUEIDENTIFIER = NEWID();
  INSERT dbo.HR_QUYETDINH_NHANSU_DINHKEM (Id,QuyetDinhId,TenFile,LoaiFile,KichThuoc,NoiDung,NgayTao,NguoiTao,IsDeleted)
  VALUES (@Id,@QuyetDinhId,@TenFile,@LoaiFile,@KichThuoc,@NoiDung,GETDATE(),@NguoiThaoTac,0);
  SELECT 1 AS Success, N'Đã lưu tệp đính kèm' AS [Message], @Id AS Id;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_QuyetDinhNhanSu_DinhKem_List
    @QuyetDinhId UNIQUEIDENTIFIER
AS
BEGIN
  SET NOCOUNT ON;
  SELECT Id, QuyetDinhId, TenFile, LoaiFile, KichThuoc, NgayTao
  FROM dbo.HR_QUYETDINH_NHANSU_DINHKEM
  WHERE QuyetDinhId=@QuyetDinhId AND IsDeleted=0
  ORDER BY NgayTao;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_QuyetDinhNhanSu_DinhKem_Get
    @Id UNIQUEIDENTIFIER
AS
BEGIN
  SET NOCOUNT ON;
  SELECT TOP 1 Id, TenFile, LoaiFile, KichThuoc, NoiDung
  FROM dbo.HR_QUYETDINH_NHANSU_DINHKEM
  WHERE Id=@Id AND IsDeleted=0;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_QuyetDinhNhanSu_DinhKem_Delete
    @Id UNIQUEIDENTIFIER, @NguoiThaoTac NVARCHAR(256)=N'system'
AS
BEGIN
  SET NOCOUNT ON;
  UPDATE dbo.HR_QUYETDINH_NHANSU_DINHKEM SET IsDeleted=1 WHERE Id=@Id;
  SELECT 1 AS Success, N'Đã xóa tệp' AS [Message];
END
GO
