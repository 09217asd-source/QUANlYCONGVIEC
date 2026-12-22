/* =====================================================================
   ĐÍNH KÈM HỒ SƠ SCAN ĐÃ KÝ cho gói thầu / hợp đồng (QLDA 360 - Phase 2)
   Bảng + 5 SP (đa hình RefId/RefType). Đã tạo trên QUANLYDUAN_2024 (PROD)
   và QUANLYDUAN_2024_DEV. Chạy demo qua demo.py: duan-dauthau-tep-*.
   File vật lý lưu ở FE/wwwroot/uploads/dauthau/<uuid>.<ext> (FE phục vụ tĩnh),
   DuongDan = URL servable. Upload = base64 (data URL) qua JSON, giới hạn 12MB.
   RefType: 'GoiThau' | 'HopDong' (có thể mở rộng 'PhuLuc' | 'DotThanhToan').
   ===================================================================== */

IF OBJECT_ID('dbo.DUAN_DAUTHAU_TEP') IS NULL
CREATE TABLE dbo.DUAN_DAUTHAU_TEP(
  Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_DAUTHAU_TEP PRIMARY KEY DEFAULT NEWID(),
  RefId UNIQUEIDENTIFIER NOT NULL,
  RefType NVARCHAR(30) NOT NULL,
  TenTep NVARCHAR(300) NULL,
  LoaiTep NVARCHAR(120) NULL,
  KichThuoc BIGINT NULL,
  DuongDan NVARCHAR(600) NULL,
  GhiChu NVARCHAR(400) NULL,
  NgayTao DATETIME NOT NULL DEFAULT(GETDATE()),
  NguoiTao VARCHAR(100) NULL,
  IsDeleted BIT NOT NULL DEFAULT(0)
);
GO

CREATE OR ALTER PROCEDURE dbo.sp_DUAN_DauThauTep_GetList @RefId UNIQUEIDENTIFIER
AS BEGIN SET NOCOUNT ON;
  SELECT Id,RefId,RefType,TenTep,LoaiTep,KichThuoc,DuongDan,GhiChu,NgayTao,NguoiTao
  FROM DUAN_DAUTHAU_TEP WHERE RefId=@RefId AND ISNULL(IsDeleted,0)=0 ORDER BY NgayTao DESC;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_DUAN_DauThauTep_Save
  @RefId UNIQUEIDENTIFIER,@RefType NVARCHAR(30),@TenTep NVARCHAR(300),
  @LoaiTep NVARCHAR(120)=NULL,@KichThuoc BIGINT=NULL,@DuongDan NVARCHAR(600)=NULL,
  @GhiChu NVARCHAR(400)=NULL,@NguoiTao VARCHAR(100)=NULL
AS BEGIN SET NOCOUNT ON; DECLARE @Id UNIQUEIDENTIFIER=NEWID();
  INSERT DUAN_DAUTHAU_TEP(Id,RefId,RefType,TenTep,LoaiTep,KichThuoc,DuongDan,GhiChu,NgayTao,NguoiTao,IsDeleted)
  VALUES(@Id,@RefId,@RefType,@TenTep,@LoaiTep,@KichThuoc,@DuongDan,@GhiChu,GETDATE(),@NguoiTao,0);
  SELECT @Id AS Id;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_DUAN_DauThauTep_Delete @Id UNIQUEIDENTIFIER
AS BEGIN SET NOCOUNT ON; UPDATE DUAN_DAUTHAU_TEP SET IsDeleted=1 WHERE Id=@Id; SELECT 1 AS Success; END
GO

CREATE OR ALTER PROCEDURE dbo.sp_DUAN_DauThauTep_Count @RefIds NVARCHAR(MAX)
AS BEGIN SET NOCOUNT ON;
  SELECT CAST(RefId AS NVARCHAR(50)) RefId, COUNT(*) SoTep
  FROM DUAN_DAUTHAU_TEP
  WHERE ISNULL(IsDeleted,0)=0
    AND RefId IN (SELECT TRY_CONVERT(UNIQUEIDENTIFIER,value) FROM STRING_SPLIT(@RefIds,','))
  GROUP BY RefId;
END
GO
