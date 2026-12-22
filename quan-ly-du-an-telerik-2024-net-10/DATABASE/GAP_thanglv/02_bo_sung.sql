SET NOCOUNT ON; SET XACT_ABORT ON; SET QUOTED_IDENTIFIER ON; SET ANSI_NULLS ON; SET ANSI_WARNINGS ON; SET ARITHABORT ON;
IF DB_NAME() <> N'QUANLYDUAN_GAP_LOCAL' OR @@SERVERNAME<>N'DESKTOP-SDPCLFQ\SQL2022NEW' THROW 51000,N'Chỉ chạy trên GAP_LOCAL.',1;
BEGIN TRY
BEGIN TRAN;
-- sp_dm_bacluong_delete | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_dm_bacluong_delete') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_DM_BacLuong_Delete
/* người tạo :thanglv */
 @Id uniqueidentifier,@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 UPDATE dbo.DM_BACLUONG SET IsDeleted=1,NgaySua=GETDATE(),NguoiSua=@NguoiThucHien WHERE Id=@Id AND IsDeleted=0 AND NOT EXISTS(SELECT 1 FROM dbo.HR_QUATRINH_BACLUONG WHERE BacLuongId=@Id AND IsDeleted=0);
 IF @@ROWCOUNT=0 BEGIN SELECT CAST(0 AS bit) Success,N''Không tìm thấy bản ghi hoặc trạng thái không cho phép.'' Message; RETURN; END;
 SELECT CAST(1 AS bit) Success,N''Thành công'' Message,@Id Id;
END');
-- sp_dm_ngachluong_delete | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_dm_ngachluong_delete') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_DM_NgachLuong_Delete
/* người tạo :thanglv */
 @Id uniqueidentifier,@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 UPDATE dbo.DM_NGACHLUONG SET IsDeleted=1,NgaySua=GETDATE(),NguoiSua=@NguoiThucHien WHERE Id=@Id AND IsDeleted=0 AND NOT EXISTS(SELECT 1 FROM dbo.DM_BACLUONG WHERE NgachLuongId=@Id AND IsDeleted=0);
 IF @@ROWCOUNT=0 BEGIN SELECT CAST(0 AS bit) Success,N''Không tìm thấy bản ghi hoặc trạng thái không cho phép.'' Message; RETURN; END;
 SELECT CAST(1 AS bit) Success,N''Thành công'' Message,@Id Id;
END');
-- sp_hr_cauhinhbaohiem_delete | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_cauhinhbaohiem_delete') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_CauHinhBaoHiem_Delete
/* người tạo :thanglv */
 @Id uniqueidentifier,@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 UPDATE dbo.HR_CAUHINH_BAOHIEM SET IsDeleted=1,NgaySua=GETDATE(),NguoiSua=@NguoiThucHien WHERE Id=@Id AND IsDeleted=0;
 IF @@ROWCOUNT=0 BEGIN SELECT CAST(0 AS bit) Success,N''Không tìm thấy bản ghi hoặc trạng thái không cho phép.'' Message; RETURN; END;
 SELECT CAST(1 AS bit) Success,N''Thành công'' Message,@Id Id;
END');
-- sp_hr_chitamung_delete | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_chitamung_delete') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_ChiTamUng_Delete
/* người tạo :thanglv */
 @Id uniqueidentifier,@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 UPDATE dbo.HR_CHITAMUNG_NHANSU SET IsDeleted=1,NgaySua=GETDATE(),NguoiSua=@NguoiThucHien,NgayXoa=GETDATE(),NguoiXoa=@NguoiThucHien WHERE Id=@Id AND IsDeleted=0 AND dbo.fn_HR_LUONG_KhoaChiTra(Nam,Thang)=0;
 IF @@ROWCOUNT=0 BEGIN SELECT CAST(0 AS bit) Success,N''Không tìm thấy bản ghi hoặc trạng thái không cho phép.'' Message; RETURN; END;
 SELECT CAST(1 AS bit) Success,N''Thành công'' Message,@Id Id;
END');
-- sp_hr_khoanngaynghitangthem_delete | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_khoanngaynghitangthem_delete') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_KhoanNgayNghiTangThem_Delete
/* người tạo :thanglv */
 @Id uniqueidentifier,@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 UPDATE dbo.HR_KHOAN_NGAYNGHI_TANGTHEM_THANG SET IsDeleted=1,NgaySua=GETDATE(),NguoiSua=@NguoiThucHien WHERE Id=@Id AND IsDeleted=0 AND dbo.fn_HR_LUONG_KhoaChiTra(Nam,Thang)=0;
 IF @@ROWCOUNT=0 BEGIN SELECT CAST(0 AS bit) Success,N''Không tìm thấy bản ghi hoặc trạng thái không cho phép.'' Message; RETURN; END;
 SELECT CAST(1 AS bit) Success,N''Thành công'' Message,@Id Id;
END');
-- sp_hr_mucluongcoso_delete | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_mucluongcoso_delete') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_MucLuongCoSo_Delete
/* người tạo :thanglv */
 @Id uniqueidentifier,@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 UPDATE dbo.HR_DM_MUCLUONG_COSO SET IsDeleted=1,NgaySua=GETDATE(),NguoiSua=@NguoiThucHien WHERE Id=@Id AND IsDeleted=0;
 IF @@ROWCOUNT=0 BEGIN SELECT CAST(0 AS bit) Success,N''Không tìm thấy bản ghi hoặc trạng thái không cho phép.'' Message; RETURN; END;
 SELECT CAST(1 AS bit) Success,N''Thành công'' Message,@Id Id;
END');
-- sp_hr_ngaynghile_delete | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_ngaynghile_delete') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_NgayNghiLe_Delete
/* người tạo :thanglv */
 @Id uniqueidentifier,@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 UPDATE dbo.HR_DM_NGAYNGHI_LE SET IsDeleted=1,NgaySua=GETDATE(),NguoiSua=@NguoiThucHien WHERE Id=@Id AND IsDeleted=0;
 IF @@ROWCOUNT=0 BEGIN SELECT CAST(0 AS bit) Success,N''Không tìm thấy bản ghi hoặc trạng thái không cho phép.'' Message; RETURN; END;
 SELECT CAST(1 AS bit) Success,N''Thành công'' Message,@Id Id;
END');
-- sp_hr_phucap_delete | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_phucap_delete') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_PhuCap_Delete
/* người tạo :thanglv */
 @Id uniqueidentifier,@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 UPDATE dbo.HR_DM_PHUCAP SET IsDeleted=1,NgaySua=GETDATE(),NguoiSua=@NguoiThucHien WHERE Id=@Id AND IsDeleted=0 AND NOT EXISTS(SELECT 1 FROM dbo.HR_DM_PHUCAP_DINHMUC WHERE PhuCapId=@Id AND IsDeleted=0);
 IF @@ROWCOUNT=0 BEGIN SELECT CAST(0 AS bit) Success,N''Không tìm thấy bản ghi hoặc trạng thái không cho phép.'' Message; RETURN; END;
 SELECT CAST(1 AS bit) Success,N''Thành công'' Message,@Id Id;
END');
-- sp_hr_phucapdinhmuc_delete | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_phucapdinhmuc_delete') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_PhuCapDinhMuc_Delete
/* người tạo :thanglv */
 @Id uniqueidentifier,@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 UPDATE dbo.HR_DM_PHUCAP_DINHMUC SET IsDeleted=1,NgaySua=GETDATE(),NguoiSua=@NguoiThucHien WHERE Id=@Id AND IsDeleted=0;
 IF @@ROWCOUNT=0 BEGIN SELECT CAST(0 AS bit) Success,N''Không tìm thấy bản ghi hoặc trạng thái không cho phép.'' Message; RETURN; END;
 SELECT CAST(1 AS bit) Success,N''Thành công'' Message,@Id Id;
END');
-- sp_hr_quatrinhbacluong_delete | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_quatrinhbacluong_delete') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_QuaTrinhBacLuong_Delete
/* người tạo :thanglv */
 @Id uniqueidentifier,@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 UPDATE dbo.HR_QUATRINH_BACLUONG SET IsDeleted=1,NgaySua=GETDATE(),NguoiSua=@NguoiThucHien WHERE Id=@Id AND IsDeleted=0;
 IF @@ROWCOUNT=0 BEGIN SELECT CAST(0 AS bit) Success,N''Không tìm thấy bản ghi hoặc trạng thái không cho phép.'' Message; RETURN; END;
 SELECT CAST(1 AS bit) Success,N''Thành công'' Message,@Id Id;
END');
-- sp_hr_quatrinhluong_delete | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_quatrinhluong_delete') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_QuaTrinhLuong_Delete
/* người tạo :thanglv */
 @Id uniqueidentifier,@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 UPDATE dbo.HR_QUATRINH_BACLUONG SET IsDeleted=1,NgaySua=GETDATE(),NguoiSua=@NguoiThucHien WHERE Id=@Id AND IsDeleted=0;
 IF @@ROWCOUNT=0 BEGIN SELECT CAST(0 AS bit) Success,N''Không tìm thấy bản ghi hoặc trạng thái không cho phép.'' Message; RETURN; END;
 SELECT CAST(1 AS bit) Success,N''Thành công'' Message,@Id Id;
END');
-- sp_hr_tangca_thang_delete | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_tangca_thang_delete') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_TangCa_Thang_Delete
/* người tạo :thanglv */
 @Id uniqueidentifier,@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 UPDATE dbo.HR_TANGCA_THANG SET IsDeleted=1,NgaySua=GETDATE(),NguoiSua=@NguoiThucHien,NgayXoa=GETDATE(),NguoiXoa=@NguoiThucHien WHERE Id=@Id AND IsDeleted=0 AND TrangThaiDuyet<>2 AND dbo.fn_HR_LUONG_KhoaChiTra(Nam,Thang)=0;
 IF @@ROWCOUNT=0 BEGIN SELECT CAST(0 AS bit) Success,N''Không tìm thấy bản ghi hoặc trạng thái không cho phép.'' Message; RETURN; END;
 SELECT CAST(1 AS bit) Success,N''Thành công'' Message,@Id Id;
END');
-- sp_hr_pccomtrua_delete | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_pccomtrua_delete') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_PCComTrua_Delete
/* người tạo :thanglv */
 @Id uniqueidentifier,@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 UPDATE dbo.HR_DM_PHUCAP_DINHMUC SET IsDeleted=1,NgaySua=GETDATE(),NguoiSua=@NguoiThucHien WHERE Id=@Id AND IsDeleted=0 AND PhuCapId IN(SELECT Id FROM dbo.HR_DM_PHUCAP WHERE MaPhuCap=''PC_COM_TRUA'');
 IF @@ROWCOUNT=0 BEGIN SELECT CAST(0 AS bit) Success,N''Không tìm thấy bản ghi hoặc trạng thái không cho phép.'' Message; RETURN; END;
 SELECT CAST(1 AS bit) Success,N''Thành công'' Message,@Id Id;
END');
-- sp_hr_pcdochai_delete | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_pcdochai_delete') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_PCDocHai_Delete
/* người tạo :thanglv */
 @Id uniqueidentifier,@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 UPDATE dbo.HR_DM_PHUCAP_DINHMUC SET IsDeleted=1,NgaySua=GETDATE(),NguoiSua=@NguoiThucHien WHERE Id=@Id AND IsDeleted=0 AND PhuCapId IN(SELECT Id FROM dbo.HR_DM_PHUCAP WHERE MaPhuCap=''PC_DOC_HAI'');
 IF @@ROWCOUNT=0 BEGIN SELECT CAST(0 AS bit) Success,N''Không tìm thấy bản ghi hoặc trạng thái không cho phép.'' Message; RETURN; END;
 SELECT CAST(1 AS bit) Success,N''Thành công'' Message,@Id Id;
END');
-- sp_dm_ngachluong_save | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_dm_ngachluong_save') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_DM_NgachLuong_Save
/* người tạo :thanglv */
 @Id uniqueidentifier,@MaNgach nvarchar(1000),@TenNgach nvarchar(1000),@GhiChu nvarchar(1000),@ThuTu int,@IsActived bit,@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 IF EXISTS(SELECT 1 FROM dbo.DM_NGACHLUONG WHERE MaNgach=@MaNgach AND IsDeleted=0 AND (@Id IS NULL OR Id<>@Id)) BEGIN SELECT CAST(0 AS bit) Success,N''Trùng mã ngạch.'' Message; RETURN; END;
 IF @Id IS NULL OR @Id=''00000000-0000-0000-0000-000000000000''
 BEGIN
  SET @Id=NEWID();
  INSERT dbo.DM_NGACHLUONG(Id,MaNgach,TenNgach,GhiChu,ThuTu,IsActived,NgayTao,NguoiTao,IsDeleted)
  VALUES(@Id,@MaNgach,@TenNgach,@GhiChu,@ThuTu,@IsActived,GETDATE(),@NguoiThucHien,0);
 END
 ELSE BEGIN
  UPDATE dbo.DM_NGACHLUONG SET MaNgach=@MaNgach,TenNgach=@TenNgach,GhiChu=@GhiChu,ThuTu=@ThuTu,IsActived=@IsActived,NgaySua=GETDATE(),NguoiSua=@NguoiThucHien
  WHERE Id=@Id AND IsDeleted=0;
  IF @@ROWCOUNT=0 BEGIN SELECT CAST(0 AS bit) Success,N''Bản ghi không tồn tại hoặc đã khóa.'' Message; RETURN; END;
 END;
 SELECT CAST(1 AS bit) Success,N''Thành công'' Message,@Id Id;
END');
-- sp_dm_bacluong_save | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_dm_bacluong_save') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_DM_BacLuong_Save
/* người tạo :thanglv */
 @Id uniqueidentifier,@ChucVuId uniqueidentifier,@NgachLuongId uniqueidentifier,@MaBacLuong nvarchar(1000),@TenBacLuong nvarchar(1000),@LoaiLuong int,@BacLuong int,@HeSoLuong decimal(18,6),@SoThangXetNang int,@TuNgay date,@DenNgay date,@ThuTu int,@GhiChu nvarchar(1000),@IsActived bit,@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 IF @DenNgay<@TuNgay BEGIN SELECT CAST(0 AS bit) Success,N''Khoảng ngày không hợp lệ.'' Message; RETURN; END;
 IF @BacLuong<1 OR @HeSoLuong<0 BEGIN SELECT CAST(0 AS bit) Success,N''Bậc hoặc hệ số lương không hợp lệ.'' Message; RETURN; END;
 IF @Id IS NULL OR @Id=''00000000-0000-0000-0000-000000000000''
 BEGIN
  SET @Id=NEWID();
  INSERT dbo.DM_BACLUONG(Id,ChucVuId,NgachLuongId,MaBacLuong,TenBacLuong,LoaiLuong,BacLuong,HeSoLuong,SoThangXetNang,TuNgay,DenNgay,ThuTu,GhiChu,IsActived,NgayTao,NguoiTao,IsDeleted)
  VALUES(@Id,@ChucVuId,@NgachLuongId,@MaBacLuong,@TenBacLuong,@LoaiLuong,@BacLuong,@HeSoLuong,@SoThangXetNang,@TuNgay,@DenNgay,@ThuTu,@GhiChu,@IsActived,GETDATE(),@NguoiThucHien,0);
 END
 ELSE BEGIN
  UPDATE dbo.DM_BACLUONG SET ChucVuId=@ChucVuId,NgachLuongId=@NgachLuongId,MaBacLuong=@MaBacLuong,TenBacLuong=@TenBacLuong,LoaiLuong=@LoaiLuong,BacLuong=@BacLuong,HeSoLuong=@HeSoLuong,SoThangXetNang=@SoThangXetNang,TuNgay=@TuNgay,DenNgay=@DenNgay,ThuTu=@ThuTu,GhiChu=@GhiChu,IsActived=@IsActived,NgaySua=GETDATE(),NguoiSua=@NguoiThucHien
  WHERE Id=@Id AND IsDeleted=0;
  IF @@ROWCOUNT=0 BEGIN SELECT CAST(0 AS bit) Success,N''Bản ghi không tồn tại hoặc đã khóa.'' Message; RETURN; END;
 END;
 SELECT CAST(1 AS bit) Success,N''Thành công'' Message,@Id Id;
END');
-- sp_hr_ngaynghile_save | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_ngaynghile_save') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_NgayNghiLe_Save
/* người tạo :thanglv */
 @Id uniqueidentifier,@Ngay date,@TenNgay nvarchar(1000),@LoaiNgay int,@GhiChu nvarchar(1000),@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 IF EXISTS(SELECT 1 FROM dbo.HR_DM_NGAYNGHI_LE WHERE Ngay=@Ngay AND IsDeleted=0 AND (@Id IS NULL OR Id<>@Id)) BEGIN SELECT CAST(0 AS bit) Success,N''Ngày đã được khai báo.'' Message; RETURN; END;
 IF @Id IS NULL OR @Id=''00000000-0000-0000-0000-000000000000''
 BEGIN
  SET @Id=NEWID();
  INSERT dbo.HR_DM_NGAYNGHI_LE(Id,Ngay,TenNgay,LoaiNgay,GhiChu,Nam,NgayTao,NguoiTao,IsDeleted)
  VALUES(@Id,@Ngay,@TenNgay,@LoaiNgay,@GhiChu,YEAR(@Ngay),GETDATE(),@NguoiThucHien,0);
 END
 ELSE BEGIN
  UPDATE dbo.HR_DM_NGAYNGHI_LE SET Ngay=@Ngay,TenNgay=@TenNgay,LoaiNgay=@LoaiNgay,GhiChu=@GhiChu,Nam=YEAR(@Ngay),NgaySua=GETDATE(),NguoiSua=@NguoiThucHien
  WHERE Id=@Id AND IsDeleted=0;
  IF @@ROWCOUNT=0 BEGIN SELECT CAST(0 AS bit) Success,N''Bản ghi không tồn tại hoặc đã khóa.'' Message; RETURN; END;
 END;
 SELECT CAST(1 AS bit) Success,N''Thành công'' Message,@Id Id;
END');
-- sp_hr_mucluongcoso_save | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_mucluongcoso_save') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_MucLuongCoSo_Save
/* người tạo :thanglv */
 @Id uniqueidentifier,@TuNgay date,@DenNgay date,@MucLuongCoSo decimal(18,6),@CanCuPhapLy nvarchar(1000),@GhiChu nvarchar(1000),@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 IF @DenNgay<@TuNgay BEGIN SELECT CAST(0 AS bit) Success,N''Khoảng ngày không hợp lệ.'' Message; RETURN; END;
 IF @MucLuongCoSo<=0 OR EXISTS(SELECT 1 FROM dbo.HR_DM_MUCLUONG_COSO WHERE IsDeleted=0 AND (@Id IS NULL OR Id<>@Id) AND TuNgay<=ISNULL(@DenNgay,''99991231'') AND ISNULL(DenNgay,''99991231'')>=@TuNgay) BEGIN SELECT CAST(0 AS bit) Success,N''Kiểm tra số tiền và thời gian áp dụng.'' Message; RETURN; END;
 IF @Id IS NULL OR @Id=''00000000-0000-0000-0000-000000000000''
 BEGIN
  SET @Id=NEWID();
  INSERT dbo.HR_DM_MUCLUONG_COSO(Id,TuNgay,DenNgay,MucLuongCoSo,CanCuPhapLy,GhiChu,NgayTao,NguoiTao,IsDeleted)
  VALUES(@Id,@TuNgay,@DenNgay,@MucLuongCoSo,@CanCuPhapLy,@GhiChu,GETDATE(),@NguoiThucHien,0);
 END
 ELSE BEGIN
  UPDATE dbo.HR_DM_MUCLUONG_COSO SET TuNgay=@TuNgay,DenNgay=@DenNgay,MucLuongCoSo=@MucLuongCoSo,CanCuPhapLy=@CanCuPhapLy,GhiChu=@GhiChu,NgaySua=GETDATE(),NguoiSua=@NguoiThucHien
  WHERE Id=@Id AND IsDeleted=0;
  IF @@ROWCOUNT=0 BEGIN SELECT CAST(0 AS bit) Success,N''Bản ghi không tồn tại hoặc đã khóa.'' Message; RETURN; END;
 END;
 SELECT CAST(1 AS bit) Success,N''Thành công'' Message,@Id Id;
END');
-- sp_hr_khoanngaynghitangthem_save | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_khoanngaynghitangthem_save') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_KhoanNgayNghiTangThem_Save
/* người tạo :thanglv */
 @Id uniqueidentifier,@NhanSuId uniqueidentifier,@Nam int,@Thang int,@SoTien decimal(18,6),@GhiChu nvarchar(1000),@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 IF @Thang NOT BETWEEN 1 AND 12 OR dbo.fn_HR_LUONG_KhoaChiTra(@Nam,@Thang)=1 BEGIN SELECT CAST(0 AS bit) Success,N''Tháng không hợp lệ hoặc đã khóa.'' Message; RETURN; END;
 IF @Id IS NULL OR @Id=''00000000-0000-0000-0000-000000000000''
 BEGIN
  SET @Id=NEWID();
  INSERT dbo.HR_KHOAN_NGAYNGHI_TANGTHEM_THANG(Id,NhanSuId,Nam,Thang,SoTien,GhiChu,NgayTao,NguoiTao,IsDeleted)
  VALUES(@Id,@NhanSuId,@Nam,@Thang,@SoTien,@GhiChu,GETDATE(),@NguoiThucHien,0);
 END
 ELSE BEGIN
  UPDATE dbo.HR_KHOAN_NGAYNGHI_TANGTHEM_THANG SET NhanSuId=@NhanSuId,Nam=@Nam,Thang=@Thang,SoTien=@SoTien,GhiChu=@GhiChu,NgaySua=GETDATE(),NguoiSua=@NguoiThucHien
  WHERE Id=@Id AND IsDeleted=0 AND dbo.fn_HR_LUONG_KhoaChiTra(Nam,Thang)=0;
  IF @@ROWCOUNT=0 BEGIN SELECT CAST(0 AS bit) Success,N''Bản ghi không tồn tại hoặc đã khóa.'' Message; RETURN; END;
 END;
 SELECT CAST(1 AS bit) Success,N''Thành công'' Message,@Id Id;
END');
-- sp_hr_quatrinhbacluong_save | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_quatrinhbacluong_save') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_QuaTrinhBacLuong_Save
/* người tạo :thanglv */
 @Id uniqueidentifier,@NhanSuId uniqueidentifier,@TuNgay date,@DenNgay date,@BacSo int,@TongBac int,@HeSoLuong decimal(18,6),@LyDo nvarchar(1000),@IsActived bit,@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 IF @DenNgay<@TuNgay BEGIN SELECT CAST(0 AS bit) Success,N''Khoảng ngày không hợp lệ.'' Message; RETURN; END;
 IF @BacSo NOT BETWEEN 1 AND @TongBac BEGIN SELECT CAST(0 AS bit) Success,N''Bậc không hợp lệ.'' Message; RETURN; END;
 IF @Id IS NULL OR @Id=''00000000-0000-0000-0000-000000000000''
 BEGIN
  SET @Id=NEWID();
  INSERT dbo.HR_QUATRINH_BACLUONG(Id,NhanSuId,TuNgay,DenNgay,BacSo,TongBac,HeSoLuong,LyDo,IsActived,BacLuong,BacLuongText,TuDongTang,NgayTao,NguoiTao,IsDeleted)
  VALUES(@Id,@NhanSuId,@TuNgay,@DenNgay,@BacSo,@TongBac,@HeSoLuong,@LyDo,@IsActived,@BacSo,CONCAT(@BacSo,''/'',@TongBac),0,GETDATE(),@NguoiThucHien,0);
 END
 ELSE BEGIN
  UPDATE dbo.HR_QUATRINH_BACLUONG SET NhanSuId=@NhanSuId,TuNgay=@TuNgay,DenNgay=@DenNgay,BacSo=@BacSo,TongBac=@TongBac,HeSoLuong=@HeSoLuong,LyDo=@LyDo,IsActived=@IsActived,BacLuong=@BacSo,BacLuongText=CONCAT(@BacSo,''/'',@TongBac),TuDongTang=0,NgaySua=GETDATE(),NguoiSua=@NguoiThucHien
  WHERE Id=@Id AND IsDeleted=0;
  IF @@ROWCOUNT=0 BEGIN SELECT CAST(0 AS bit) Success,N''Bản ghi không tồn tại hoặc đã khóa.'' Message; RETURN; END;
 END;
 SELECT CAST(1 AS bit) Success,N''Thành công'' Message,@Id Id;
END');
-- sp_hr_quatrinhluong_save | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_quatrinhluong_save') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_QuaTrinhLuong_Save
/* người tạo :thanglv */
 @NhanSuId uniqueidentifier,@TuNgay date,@DenNgay date,@BacLuong int,@HeSoLuong decimal(18,6),@MucLuongCoSo decimal(18,6),@MucLuongApDung decimal(18,6),@CongThucLuongId uniqueidentifier,@LoaiCongThuc int,@LoaiDieuChinh int,@LyDo nvarchar(1000),@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @Id uniqueidentifier;
 IF @DenNgay<@TuNgay BEGIN SELECT CAST(0 AS bit) Success,N''Khoảng ngày không hợp lệ.'' Message; RETURN; END;
 IF @Id IS NULL OR @Id=''00000000-0000-0000-0000-000000000000''
 BEGIN
  SET @Id=NEWID();
  INSERT dbo.HR_QUATRINH_BACLUONG(Id,NhanSuId,TuNgay,DenNgay,BacLuong,HeSoLuong,MucLuongCoSo,MucLuongApDung,CongThucLuongId,LoaiCongThuc,LoaiDieuChinh,LyDo,TuDongTang,BacSo,NgayTao,NguoiTao,IsDeleted)
  VALUES(@Id,@NhanSuId,@TuNgay,@DenNgay,@BacLuong,@HeSoLuong,@MucLuongCoSo,@MucLuongApDung,@CongThucLuongId,@LoaiCongThuc,@LoaiDieuChinh,@LyDo,0,@BacLuong,GETDATE(),@NguoiThucHien,0);
 END
 SELECT CAST(1 AS bit) Success,N''Thành công'' Message,@Id Id;
END');
-- sp_hr_quatrinhluong_update | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_quatrinhluong_update') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_QuaTrinhLuong_Update
/* người tạo :thanglv */
 @Id uniqueidentifier,@TuNgay date,@DenNgay date,@BacLuong int,@HeSoLuong decimal(18,6),@MucLuongCoSo decimal(18,6),@MucLuongApDung decimal(18,6),@LoaiDieuChinh int,@LyDo nvarchar(1000),@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 IF @DenNgay<@TuNgay BEGIN SELECT CAST(0 AS bit) Success,N''Khoảng ngày không hợp lệ.'' Message; RETURN; END;
 BEGIN
  UPDATE dbo.HR_QUATRINH_BACLUONG SET TuNgay=@TuNgay,DenNgay=@DenNgay,BacLuong=@BacLuong,HeSoLuong=@HeSoLuong,MucLuongCoSo=@MucLuongCoSo,MucLuongApDung=@MucLuongApDung,LoaiDieuChinh=@LoaiDieuChinh,LyDo=@LyDo,BacSo=@BacLuong,NgaySua=GETDATE(),NguoiSua=@NguoiThucHien
  WHERE Id=@Id AND IsDeleted=0;
  IF @@ROWCOUNT=0 BEGIN SELECT CAST(0 AS bit) Success,N''Bản ghi không tồn tại hoặc đã khóa.'' Message; RETURN; END;
 END;
 SELECT CAST(1 AS bit) Success,N''Thành công'' Message,@Id Id;
END');
-- sp_hr_pccomtrua_getbyid | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_pccomtrua_getbyid') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_PCComTrua_GetById
/* người tạo :thanglv */
 @Id uniqueidentifier
AS
BEGIN
 SET NOCOUNT ON;
 SELECT d.*,p.TenPhuCap,p.LoaiPhuCap FROM dbo.HR_DM_PHUCAP_DINHMUC d JOIN dbo.HR_DM_PHUCAP p ON p.Id=d.PhuCapId WHERE d.IsDeleted=0 AND p.IsDeleted=0 AND p.MaPhuCap=''PC_COM_TRUA'' AND d.Id=@Id;
END');
-- sp_hr_pccomtrua_getlist | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_pccomtrua_getlist') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_PCComTrua_GetList
/* người tạo :thanglv */
 @iPageIndex int,@iRowsPerPage int,@oTotalRow bigint OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 SELECT ROW_NUMBER() OVER(ORDER BY d.ThuTu,d.TuThang,d.NgayApDung DESC,d.Id) STT,d.*,p.TenPhuCap,p.LoaiPhuCap INTO #d FROM dbo.HR_DM_PHUCAP_DINHMUC d JOIN dbo.HR_DM_PHUCAP p ON p.Id=d.PhuCapId WHERE d.IsDeleted=0 AND p.IsDeleted=0 AND p.MaPhuCap=''PC_COM_TRUA'';
 SET @oTotalRow=@@ROWCOUNT;
 SELECT * FROM #d ORDER BY STT OFFSET (IIF(@iPageIndex>0,@iPageIndex,1)-1)*@iRowsPerPage ROWS FETCH NEXT @iRowsPerPage ROWS ONLY;
END');
-- sp_hr_pccomtrua_save | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_pccomtrua_save') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_PCComTrua_Save
/* người tạo :thanglv */
 @Id uniqueidentifier,@TuThang int,@DenThang int,@SoTien decimal(18,6),@IsTinhTheoNgayCong bit,@GhiChu nvarchar(1000),@ThuTu int,@IsActived bit,@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @pc uniqueidentifier=(SELECT TOP(1) Id FROM dbo.HR_DM_PHUCAP WHERE MaPhuCap=''PC_COM_TRUA'' AND IsDeleted=0 ORDER BY Id);
 IF @pc IS NULL BEGIN SELECT CAST(0 AS bit) Success,N''Chưa khai báo phụ cấp PC_COM_TRUA.'' Message; RETURN; END;
 IF @TuThang<0 OR @DenThang<=@TuThang BEGIN SELECT CAST(0 AS bit) Success,N''Khoảng tháng không hợp lệ.'' Message; RETURN; END;
 IF @Id IS NULL OR @Id=''00000000-0000-0000-0000-000000000000''
 BEGIN
  SET @Id=NEWID();
  INSERT dbo.HR_DM_PHUCAP_DINHMUC(Id,TuThang,DenThang,SoTien,IsTinhTheoNgayCong,GhiChu,ThuTu,IsActived,PhuCapId,KieuTinh,IsMacDinh,NgayTao,NguoiTao,IsDeleted)
  VALUES(@Id,@TuThang,@DenThang,@SoTien,@IsTinhTheoNgayCong,@GhiChu,@ThuTu,@IsActived,@pc,1,0,GETDATE(),@NguoiThucHien,0);
 END
 ELSE BEGIN
  UPDATE dbo.HR_DM_PHUCAP_DINHMUC SET TuThang=@TuThang,DenThang=@DenThang,SoTien=@SoTien,IsTinhTheoNgayCong=@IsTinhTheoNgayCong,GhiChu=@GhiChu,ThuTu=@ThuTu,IsActived=@IsActived,PhuCapId=@pc,KieuTinh=1,IsMacDinh=0,NgaySua=GETDATE(),NguoiSua=@NguoiThucHien
  WHERE Id=@Id AND IsDeleted=0 AND PhuCapId=@pc;
  IF @@ROWCOUNT=0 BEGIN SELECT CAST(0 AS bit) Success,N''Bản ghi không tồn tại hoặc đã khóa.'' Message; RETURN; END;
 END;
 SELECT CAST(1 AS bit) Success,N''Thành công'' Message,@Id Id;
END');
-- sp_hr_pcdochai_getbyid | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_pcdochai_getbyid') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_PCDocHai_GetById
/* người tạo :thanglv */
 @Id uniqueidentifier
AS
BEGIN
 SET NOCOUNT ON;
 SELECT d.*,p.TenPhuCap,p.LoaiPhuCap FROM dbo.HR_DM_PHUCAP_DINHMUC d JOIN dbo.HR_DM_PHUCAP p ON p.Id=d.PhuCapId WHERE d.IsDeleted=0 AND p.IsDeleted=0 AND p.MaPhuCap=''PC_DOC_HAI'' AND d.Id=@Id;
END');
-- sp_hr_pcdochai_getlist | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_pcdochai_getlist') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_PCDocHai_GetList
/* người tạo :thanglv */
 @iPageIndex int,@iRowsPerPage int,@oTotalRow bigint OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 SELECT ROW_NUMBER() OVER(ORDER BY d.ThuTu,d.TuThang,d.NgayApDung DESC,d.Id) STT,d.*,p.TenPhuCap,p.LoaiPhuCap INTO #d FROM dbo.HR_DM_PHUCAP_DINHMUC d JOIN dbo.HR_DM_PHUCAP p ON p.Id=d.PhuCapId WHERE d.IsDeleted=0 AND p.IsDeleted=0 AND p.MaPhuCap=''PC_DOC_HAI'';
 SET @oTotalRow=@@ROWCOUNT;
 SELECT * FROM #d ORDER BY STT OFFSET (IIF(@iPageIndex>0,@iPageIndex,1)-1)*@iRowsPerPage ROWS FETCH NEXT @iRowsPerPage ROWS ONLY;
END');
-- sp_hr_pcdochai_save | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_pcdochai_save') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_PCDocHai_Save
/* người tạo :thanglv */
 @Id uniqueidentifier,@TenGoi nvarchar(1000),@NgayApDung date,@SoTien decimal(18,6),@TyLe decimal(18,6),@DonViTinh int,@IsTinhTheoNgayCong bit,@GhiChu nvarchar(1000),@ThuTu int,@IsActived bit,@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @pc uniqueidentifier=(SELECT TOP(1) Id FROM dbo.HR_DM_PHUCAP WHERE MaPhuCap=''PC_DOC_HAI'' AND IsDeleted=0 ORDER BY Id);
 IF @pc IS NULL BEGIN SELECT CAST(0 AS bit) Success,N''Chưa khai báo phụ cấp PC_DOC_HAI.'' Message; RETURN; END;
 IF @Id IS NULL OR @Id=''00000000-0000-0000-0000-000000000000''
 BEGIN
  SET @Id=NEWID();
  INSERT dbo.HR_DM_PHUCAP_DINHMUC(Id,TenGoi,NgayApDung,SoTien,TyLe,DonViTinh,IsTinhTheoNgayCong,GhiChu,ThuTu,IsActived,PhuCapId,KieuTinh,IsMacDinh,NgayTao,NguoiTao,IsDeleted)
  VALUES(@Id,@TenGoi,@NgayApDung,@SoTien,@TyLe,@DonViTinh,@IsTinhTheoNgayCong,@GhiChu,@ThuTu,@IsActived,@pc,3,0,GETDATE(),@NguoiThucHien,0);
 END
 ELSE BEGIN
  UPDATE dbo.HR_DM_PHUCAP_DINHMUC SET TenGoi=@TenGoi,NgayApDung=@NgayApDung,SoTien=@SoTien,TyLe=@TyLe,DonViTinh=@DonViTinh,IsTinhTheoNgayCong=@IsTinhTheoNgayCong,GhiChu=@GhiChu,ThuTu=@ThuTu,IsActived=@IsActived,PhuCapId=@pc,KieuTinh=3,IsMacDinh=0,NgaySua=GETDATE(),NguoiSua=@NguoiThucHien
  WHERE Id=@Id AND IsDeleted=0 AND PhuCapId=@pc;
  IF @@ROWCOUNT=0 BEGIN SELECT CAST(0 AS bit) Success,N''Bản ghi không tồn tại hoặc đã khóa.'' Message; RETURN; END;
 END;
 SELECT CAST(1 AS bit) Success,N''Thành công'' Message,@Id Id;
END');
-- sp_hr_tangca_thang_approve | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_tangca_thang_approve') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_TangCa_Thang_Approve
/* người tạo :thanglv */
 @Id uniqueidentifier,@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 UPDATE dbo.HR_TANGCA_THANG SET TrangThaiDuyet=2,NgayDuyet=GETDATE(),NguoiDuyet=@NguoiThucHien WHERE Id=@Id AND IsDeleted=0 AND TrangThaiDuyet<>2 AND dbo.fn_HR_LUONG_KhoaChiTra(Nam,Thang)=0;
 IF @@ROWCOUNT=0 BEGIN SELECT CAST(0 AS bit) Success,N''Không tìm thấy bản ghi hoặc trạng thái không cho phép.'' Message; RETURN; END;
 SELECT CAST(1 AS bit) Success,N''Thành công'' Message,@Id Id;
END');
-- sp_hr_thangcong_lock | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_thangcong_lock') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_ThangCong_Lock
/* người tạo :thanglv */
 @Id uniqueidentifier,@IsKhoa bit,@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 UPDATE dbo.HR_CAUHINH_THANGCONG SET IsKhoa=@IsKhoa,NgaySua=GETDATE(),NguoiSua=@NguoiThucHien WHERE Id=@Id AND IsDeleted=0 AND (@IsKhoa=1 OR dbo.fn_HR_LUONG_KhoaChiTra(Nam,Thang)=0);
 IF @@ROWCOUNT=0 BEGIN SELECT CAST(0 AS bit) Success,N''Không tìm thấy bản ghi hoặc trạng thái không cho phép.'' Message; RETURN; END;
 SELECT CAST(1 AS bit) Success,N''Thành công'' Message,@Id Id;
END');
-- sp_hr_nhansu_ngaylamviec_chotcong | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_nhansu_ngaylamviec_chotcong') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_NhanSu_NgayLamViec_ChotCong
/* người tạo :thanglv */
 @Id uniqueidentifier,@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 UPDATE dbo.HR_NHANSU_NGAYLAMVIEC_THANG SET TrangThaiChot=1,NgayChotCong=GETDATE(),NguoiChotCong=@NguoiThucHien,NgaySua=GETDATE(),NguoiSua=@NguoiThucHien WHERE Id=@Id AND IsDeleted=0 AND IsKhoa=0 AND TrangThaiChot=0 AND dbo.fn_HR_LUONG_KhoaChiTra(Nam,Thang)=0;
 IF @@ROWCOUNT=0 BEGIN SELECT CAST(0 AS bit) Success,N''Không tìm thấy bản ghi hoặc trạng thái không cho phép.'' Message; RETURN; END;
 SELECT CAST(1 AS bit) Success,N''Thành công'' Message,@Id Id;
END');
-- sp_hr_nhansu_ngaylamviec_chotluong | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_nhansu_ngaylamviec_chotluong') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_NhanSu_NgayLamViec_ChotLuong
/* người tạo :thanglv */
 @Id uniqueidentifier,@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 UPDATE dbo.HR_NHANSU_NGAYLAMVIEC_THANG SET TrangThaiChot=2,IsKhoa=1,NgayChotLuong=GETDATE(),NguoiChotLuong=@NguoiThucHien,NgaySua=GETDATE(),NguoiSua=@NguoiThucHien WHERE Id=@Id AND IsDeleted=0 AND IsKhoa=0 AND TrangThaiChot=1 AND dbo.fn_HR_LUONG_KhoaChiTra(Nam,Thang)=0;
 IF @@ROWCOUNT=0 BEGIN SELECT CAST(0 AS bit) Success,N''Không tìm thấy bản ghi hoặc trạng thái không cho phép.'' Message; RETURN; END;
 SELECT CAST(1 AS bit) Success,N''Thành công'' Message,@Id Id;
END');
-- sp_hr_nhansu_ngaylamviec_update | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_nhansu_ngaylamviec_update') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_NhanSu_NgayLamViec_Update
/* người tạo :thanglv */
 @Id uniqueidentifier,@SoNgayDieuChinh decimal(9,2),@LyDoDieuChinh nvarchar(500),@GhiChu nvarchar(1000),@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 UPDATE dbo.HR_NHANSU_NGAYLAMVIEC_THANG SET SoNgayDieuChinh=@SoNgayDieuChinh,LyDoDieuChinh=@LyDoDieuChinh,GhiChu=@GhiChu,NgaySua=GETDATE(),NguoiSua=@NguoiThucHien WHERE Id=@Id AND IsDeleted=0 AND IsKhoa=0 AND TrangThaiChot=0 AND dbo.fn_HR_LUONG_KhoaChiTra(Nam,Thang)=0;
 IF @@ROWCOUNT=0 BEGIN SELECT CAST(0 AS bit) Success,N''Không tìm thấy bản ghi hoặc trạng thái không cho phép.'' Message; RETURN; END;
 SELECT CAST(1 AS bit) Success,N''Thành công'' Message,@Id Id;
END');
-- sp_hr_bacluong_timeline | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_bacluong_timeline') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_BacLuong_Timeline
/* người tạo :thanglv */
 @NhanSuId uniqueidentifier
AS
BEGIN
 SET NOCOUNT ON;
 SELECT q.*,n.HoTen,n.MaNhanSu FROM dbo.HR_QUATRINH_BACLUONG q JOIN dbo.THONGTINNHANSU n ON n.Id=q.NhanSuId WHERE q.NhanSuId=@NhanSuId AND q.IsDeleted=0 ORDER BY TuNgay DESC,q.Id;
END');
-- sp_dm_bacluong_getdefaultbychucvu | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_dm_bacluong_getdefaultbychucvu') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_DM_BacLuong_GetDefaultByChucVu
/* người tạo :thanglv */
 @ChucVuId uniqueidentifier
AS
BEGIN
 SET NOCOUNT ON;
 SELECT TOP(1) b.*,v.TenChucVu,g.TenNgach,m.MucLuongCoSo,b.HeSoLuong*m.MucLuongCoSo MucLuongApDung
 FROM dbo.DM_BACLUONG b JOIN dbo.DM_CHUCVU v ON v.Id=b.ChucVuId LEFT JOIN dbo.DM_NGACHLUONG g ON g.Id=b.NgachLuongId AND g.IsDeleted=0
 OUTER APPLY(SELECT TOP(1) MucLuongCoSo FROM dbo.HR_DM_MUCLUONG_COSO WHERE IsDeleted=0 AND IsActived=1 AND TuNgay<=GETDATE() AND (DenNgay IS NULL OR DenNgay>=CAST(GETDATE() AS date)) ORDER BY TuNgay DESC) m
 WHERE b.ChucVuId=@ChucVuId AND b.IsDeleted=0 AND b.IsActived=1 AND (b.TuNgay IS NULL OR b.TuNgay<=GETDATE()) AND (b.DenNgay IS NULL OR b.DenNgay>=CAST(GETDATE() AS date)) ORDER BY b.BacLuong,b.ThuTu,b.Id;
END');
-- sp_thongtinnhansuchinhly_congviec_getlistpaging | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_thongtinnhansuchinhly_congviec_getlistpaging') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_THONGTINNHANSUCHINHLY_CONGVIEC_GetListPaging
/* người tạo :thanglv */
 @iPageIndex int,@iRowsPerPage int,@oTotalRow bigint OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 SELECT c.* INTO #ds FROM dbo.DM_CONGVIEC c WHERE c.IsDeleted=0;
 SET @oTotalRow=@@ROWCOUNT;
 SELECT * FROM #ds ORDER BY TenGoi,Id OFFSET (CASE WHEN @iPageIndex>0 THEN CONVERT(bigint,@iPageIndex)-1 ELSE 0 END)*@iRowsPerPage ROWS FETCH NEXT @iRowsPerPage ROWS ONLY;
END');
-- sp_duan_ghinhanchiphithucteduan_chitiet_getlistpaging | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_duan_ghinhanchiphithucteduan_chitiet_getlistpaging') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_DUAN_GHINHANCHIPHITHUCTEDUAN_CHITIET_GetListPaging
/* người tạo :thanglv */
 @iKeHoachId uniqueidentifier,@iPageIndex int,@iRowsPerPage int,@oTotalRow bigint OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 SELECT k.* INTO #ds FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k WHERE k.KeHoachId=@iKeHoachId;
 SET @oTotalRow=@@ROWCOUNT;
 SELECT * FROM #ds ORDER BY NgayChi DESC,Id OFFSET (CASE WHEN @iPageIndex>0 THEN CONVERT(bigint,@iPageIndex)-1 ELSE 0 END)*@iRowsPerPage ROWS FETCH NEXT @iRowsPerPage ROWS ONLY;
END');
-- sp_chamcongnhansuchinhly_getlistpaging | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_chamcongnhansuchinhly_getlistpaging') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_CHAMCONGNHANSUCHINHLY_GetListPaging
/* người tạo :thanglv */
 @iNgayChamCong date,@iPhongBanId uniqueidentifier,@iNoiLamViecId uniqueidentifier,@iDuAnId uniqueidentifier,@iPageIndex int,@iRowsPerPage int,@oTotalRow bigint OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 SELECT c.Id,h.DuAnId,h.PhongBanId,h.NhanSuId,@iNgayChamCong NgayChamCong,n.MaNhanSu,n.HoTen,ISNULL(z.hh,0) TongTGian,ISNULL(z.ot,0) OT_TongTGian INTO #ds FROM dbo.NHANSUCHINHLY h JOIN dbo.THONGTINNHANSU n ON n.Id=h.NhanSuId AND n.IsDeleted=0
 LEFT JOIN dbo.CHAMCONGNHANSUCHINHLY c ON c.NhanSuId=h.NhanSuId AND c.DuAnId=h.DuAnId AND c.PhongBanId=h.PhongBanId AND c.IsDeleted=0 AND CAST(c.NgayChamCong AS date)=@iNgayChamCong AND (@iNoiLamViecId IS NULL OR c.NoiLamViecId=@iNoiLamViecId)
 OUTER APPLY(SELECT SUM(TGian) hh,SUM(OT_TGian) ot FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC WHERE ChamCongId=c.Id AND IsDeleted=0) z
 WHERE h.IsDeleted=0 AND h.DuAnId=@iDuAnId AND (@iPhongBanId IS NULL OR h.PhongBanId=@iPhongBanId);
 SET @oTotalRow=@@ROWCOUNT;
 SELECT * FROM #ds ORDER BY HoTen,NhanSuId OFFSET (CASE WHEN @iPageIndex>0 THEN CONVERT(bigint,@iPageIndex)-1 ELSE 0 END)*@iRowsPerPage ROWS FETCH NEXT @iRowsPerPage ROWS ONLY;
END');
-- sp_chamcongnhansuchinhly_congviec_getbyid | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_chamcongnhansuchinhly_congviec_getbyid') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_CHAMCONGNHANSUCHINHLY_CONGVIEC_GetById
/* người tạo :thanglv */
 @iChamCongId uniqueidentifier,@iNhanSuId uniqueidentifier,@iDuAnId uniqueidentifier,@iPhongBanId uniqueidentifier,@iNoiLamViecId uniqueidentifier
AS
BEGIN
 SET NOCOUNT ON;
 SELECT x.Id,@iChamCongId ChamCongId,v.CongViecId,c.TenGoi CongViec,x.TGian,x.Loai,x.NoiDung,x.KLuong,x.OT_TGian,x.OT_Loai,x.OT_NoiDung,x.OT_KLuong,v.DinhMuc,v.DonVi,v.DonVi_GioCong,v.MucCong,x.TienThuongThem
 FROM dbo.NHANSUCHINHLY h JOIN dbo.NHANSUCHINHLY_CONGVIEC v ON v.NhanSuChinhLyId=h.Id AND v.IsDeleted=0 JOIN dbo.DM_CONGVIEC c ON c.Id=v.CongViecId
 LEFT JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC x ON x.CongViecId=c.Id AND x.ChamCongId=@iChamCongId AND x.IsDeleted=0
 WHERE h.IsDeleted=0 AND h.NhanSuId=@iNhanSuId AND h.DuAnId=@iDuAnId AND h.PhongBanId=@iPhongBanId AND (@iChamCongId IS NULL OR EXISTS(SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY a WHERE a.Id=@iChamCongId AND a.NhanSuId=h.NhanSuId AND a.DuAnId=h.DuAnId AND (@iNoiLamViecId IS NULL OR a.NoiLamViecId=@iNoiLamViecId))) ORDER BY c.TenGoi;
END');
-- sp_vanban_luanchuyen_insert | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_vanban_luanchuyen_insert') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_VanBan_LuanChuyen_Insert
/* người tạo :thanglv */
 @VanBanId uniqueidentifier,@NguoiGuiId uniqueidentifier,@NguoiNhanId uniqueidentifier,@NoiDungChuyen nvarchar(max),@NguoiTao nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 SET XACT_ABORT ON;
 IF @NguoiGuiId IS NULL OR NOT EXISTS(SELECT 1 FROM dbo.TAIKHOAN WHERE Id=@NguoiNhanId AND IsDeleted=0 AND IsActived=1) THROW 51000,N''Kiểm tra người gửi và người nhận.'',1;
 BEGIN TRAN;
 INSERT dbo.DUAN_QUANLYVANBAN_LUANCHUYEN(Id,VanBanId,NguoiGuiId,NguoiNhanId,NoiDungChuyen,TrangThai,ThuTu,NgayChuyen,NguoiTao,NgayTao,IsDeleted)
 SELECT NEWID(),@VanBanId,@NguoiGuiId,@NguoiNhanId,@NoiDungChuyen,0,ISNULL(MAX(ThuTu),0)+1,GETDATE(),@NguoiTao,GETDATE(),0 FROM dbo.DUAN_QUANLYVANBAN_LUANCHUYEN WITH(UPDLOCK,HOLDLOCK) WHERE VanBanId=@VanBanId;
 COMMIT;
END');
-- sp_vanban_luanchuyen_capnhat | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_vanban_luanchuyen_capnhat') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_VanBan_LuanChuyen_CapNhat
/* người tạo :thanglv */
 @Id uniqueidentifier,@TrangThai int,@YKienXuLy nvarchar(max)
AS
BEGIN
 SET NOCOUNT ON;
 UPDATE dbo.DUAN_QUANLYVANBAN_LUANCHUYEN SET TrangThai=@TrangThai,YKienXuLy=@YKienXuLy,NgayNhan=COALESCE(NgayNhan,GETDATE()),NgayXuLy=CASE WHEN @TrangThai=2 THEN GETDATE() ELSE NgayXuLy END WHERE Id=@Id AND IsDeleted=0 AND @TrangThai IN(1,2) AND TrangThai<=@TrangThai;
 IF @@ROWCOUNT=0 THROW 51000,N''Không thể cập nhật lượt chuyển.'',1;
END');
-- sp_taikhoan_kiemtralanhdaonhieucap | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_taikhoan_kiemtralanhdaonhieucap') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_TAIKHOAN_KiemTraLanhDaoNhieuCap
/* người tạo :thanglv */
 @iUserId uniqueidentifier,@iNguoiThucHienId uniqueidentifier,@oIsLanhDaoNhieuCap bit OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 SET @oIsLanhDaoNhieuCap=ISNULL((SELECT dbo.fn_HR_LaQuanLyCua(UserName,@iNguoiThucHienId) FROM dbo.TAIKHOAN WHERE Id=@iUserId AND IsActived=1 AND IsDeleted=0),0);
END');
-- sp_duan_canhan_getnhansuduocquanly | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_duan_canhan_getnhansuduocquanly') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_DUAN_CaNhan_GetNhanSuDuocQuanLy
/* người tạo :thanglv */
 @iUserId uniqueidentifier
AS
BEGIN
 SET NOCOUNT ON;
 SELECT a.Id,CONCAT_WS('' '',a.HoLot,a.Ten) HoTen FROM dbo.TAIKHOAN m JOIN dbo.TAIKHOAN a ON (a.Id=m.Id OR dbo.fn_HR_LaQuanLyCua(m.UserName,a.Id)=1) WHERE m.Id=@iUserId AND m.IsActived=1 AND m.IsDeleted=0 AND a.IsActived=1 AND a.IsDeleted=0 ORDER BY a.Ten,a.Id;
END');
-- sp_duan_quanlycongviec_getlichsutonghop | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_duan_quanlycongviec_getlichsutonghop') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_DUAN_QUANLYCONGVIEC_GetLichSuTongHop
/* người tạo :thanglv */
 @iCongViecId uniqueidentifier
AS
BEGIN
 SET NOCOUNT ON;
 SELECT h.Id EventId,h.CongViecId,h.CongViecId DoiTuongId,N''CongViec'' LoaiDoiTuong,N''TrangThai'' LoaiSuKien,t.TenGoi TieuDe,h.NoiDung,COALESCE(CONCAT_WS('' '',a.HoLot,a.Ten),CONVERT(nvarchar(256),h.CreatedBy)) TenNguoiThucHien,h.CreatedDate FROM dbo.DUAN_QUANLYCONGVIEC_LICHSU h LEFT JOIN dbo.SYS_TRANGTHAICONGVIEC t ON t.Id=h.TrangThaiMoi LEFT JOIN dbo.TAIKHOAN a ON a.Id=TRY_CONVERT(uniqueidentifier,h.CreatedBy) WHERE h.CongViecId=@iCongViecId ORDER BY h.CreatedDate DESC,h.Id;
END');
-- sp_hr_bacluong_dashboardsummary | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_bacluong_dashboardsummary') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_BacLuong_DashboardSummary
/* người tạo :thanglv */
 
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @today date=GETDATE();
 SELECT COUNT(*) TongNhanSu,COUNT(b.Id) DaCoBacLuong,COUNT(*)-COUNT(b.Id) ChuaCoBacLuong,COUNT(CASE WHEN b.NgayDuKienTangBac>@today AND b.NgayDuKienTangBac<=DATEADD(day,30,@today) THEN 1 END) SapDenHan,COUNT(CASE WHEN b.NgayDuKienTangBac<=@today THEN 1 END) DenHan,COUNT(CASE WHEN b.BacSo>=b.TongBac THEN 1 END) DaDatBacCuoi
 FROM dbo.THONGTINNHANSU n OUTER APPLY(SELECT TOP(1) * FROM dbo.HR_QUATRINH_BACLUONG WHERE NhanSuId=n.Id AND IsDeleted=0 AND IsActived=1 AND TuNgay<=@today AND (DenNgay IS NULL OR DenNgay>=@today) ORDER BY TuNgay DESC,Id) b WHERE n.IsDeleted=0 AND n.IsActived=1;
END');
-- sp_duan_nhacviec_cuatoi | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_duan_nhacviec_cuatoi') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_DUAN_NHACVIEC_CuaToi
/* người tạo :thanglv */
 @NguoiDungId uniqueidentifier,@TuNgay date,@DenNgay date
AS
BEGIN
 SET NOCOUNT ON;
 SELECT c.Id,c.TenCongViec,d.TenDuAn DuAn,c.DuKienDenNgay,c.TrangThaiId,ISNULL(c.TienDo,0) TienDo,CONVERT(int,ISNULL(c.MucUuTien,0)) Priority,ISNULL(z.BlockedFlag,0) BlockedFlag,CAST(IIF(x.CongViecId IS NULL,0,1) AS bit) DaXem
 FROM dbo.DUAN_QUANLYCONGVIEC c LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id=c.DuAnId
 LEFT JOIN dbo.DUAN_NHACVIEC_DAXEM x ON x.CongViecId=c.Id AND x.NguoiDungId=@NguoiDungId AND x.NgayDuKien=CONVERT(date,c.DuKienDenNgay)
 OUTER APPLY(SELECT TOP(1) BlockedFlag FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET WHERE CongViecId=c.Id AND IsDeleted=0 ORDER BY BlockedFlag DESC) z
 WHERE c.IsDeleted=0 AND c.TrangThaiId<>6 AND c.DuKienDenNgay>=@TuNgay AND c.DuKienDenNgay<DATEADD(day,1,@DenNgay) AND @NguoiDungId IN(c.NguoiThucHienId,c.NguoiKiemTraId,c.AssignTo) ORDER BY c.DuKienDenNgay,c.Id;
END');
-- sp_duan_nhacviec_danhdaudaxem | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_duan_nhacviec_danhdaudaxem') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_DUAN_NHACVIEC_DanhDauDaXem
/* người tạo :thanglv */
 @NguoiDungId uniqueidentifier,@CongViecId uniqueidentifier
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @ngay date=(SELECT c.DuKienDenNgay FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.Id=@CongViecId AND c.IsDeleted=0 AND @NguoiDungId IN(c.NguoiThucHienId,c.NguoiKiemTraId,c.AssignTo));
 IF @ngay IS NOT NULL INSERT dbo.DUAN_NHACVIEC_DAXEM(CongViecId,NguoiDungId,NgayDuKien,XemLuc)
 SELECT @CongViecId,@NguoiDungId,@ngay,SYSDATETIME() WHERE NOT EXISTS(SELECT 1 FROM dbo.DUAN_NHACVIEC_DAXEM WITH(UPDLOCK,HOLDLOCK) WHERE CongViecId=@CongViecId AND NguoiDungId=@NguoiDungId AND NgayDuKien=@ngay);
 SELECT CAST(IIF(@ngay IS NULL,0,1) AS bit) Success;
END');
-- sp_duan_canhan_getduanthamgia | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_duan_canhan_getduanthamgia') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_DUAN_CaNhan_GetDuAnThamGia
/* người tạo :thanglv */
 @iUserId uniqueidentifier,@iTaiKhoanId uniqueidentifier
AS
BEGIN
 SET NOCOUNT ON;
 IF NOT EXISTS(SELECT 1 FROM dbo.TAIKHOAN a WHERE a.Id=@iUserId AND a.IsDeleted=0 AND a.IsActived=1 AND (@iTaiKhoanId=a.Id OR dbo.fn_HR_LaQuanLyCua(a.UserName,@iTaiKhoanId)=1)) THROW 51001,N''Ngoài phạm vi quản lý.'',1;
 SELECT d.Id,d.TenDuAn,CAST(MAX(IIF(c.NguoiThucHienId=@iTaiKhoanId,1,0)) AS bit) LaNguoiThucHien,CAST(MAX(IIF(c.NguoiKiemTraId=@iTaiKhoanId,1,0)) AS bit) LaNguoiKiemTra,CAST(MAX(IIF(c.AssignTo=@iTaiKhoanId,1,0)) AS bit) LaAssignTo FROM dbo.DUAN_QUANLYCONGVIEC c JOIN dbo.DUAN_QUANLYDUAN d ON d.Id=c.DuAnId AND d.IsDeleted=0  WHERE c.IsDeleted=0 AND @iTaiKhoanId IN(c.NguoiThucHienId,c.NguoiKiemTraId,c.AssignTo) GROUP BY d.Id,d.TenDuAn ORDER BY d.TenDuAn;
END');
-- sp_duan_canhan_getcongviec | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_duan_canhan_getcongviec') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_DUAN_CaNhan_GetCongViec
/* người tạo :thanglv */
 @iUserId uniqueidentifier,@iTaiKhoanId uniqueidentifier
AS
BEGIN
 SET NOCOUNT ON;
 IF NOT EXISTS(SELECT 1 FROM dbo.TAIKHOAN a WHERE a.Id=@iUserId AND a.IsDeleted=0 AND a.IsActived=1 AND (@iTaiKhoanId=a.Id OR dbo.fn_HR_LaQuanLyCua(a.UserName,@iTaiKhoanId)=1)) THROW 51001,N''Ngoài phạm vi quản lý.'',1;
 SELECT v.Id,v.ParentId,c.DuAnId,v.TenCongViec,d.TenDuAn,c.NguoiThucHienId,c.NguoiKiemTraId,CASE WHEN c.AssignTo IS NULL THEN ''[]'' ELSE CONCAT(''["'',c.AssignTo,''"]'') END AssignToIdsJson,v.TrangThaiId,t.TenGoi TrangThai,ISNULL(c.IsXacNhan,0) IsXacNhan,CAST(IIF(v.TrangThaiId=1,1,0) AS bit) IsMoiDangKy,CAST(IIF(v.TrangThaiId=2 AND ISNULL(c.IsXacNhan,0)=0,1,0) AS bit) IsChoDuyetMoi,CAST(IIF(v.TrangThaiId=4,1,0) AS bit) IsChoDuyetHoanThanh,CAST(IIF(c.MucUuTien>=2,1,0) AS bit) IsImportant,CAST(IIF(c.MucUuTien>=3,1,0) AS bit) IsUrgent,v.NgayTao,c.DuKienTuNgay,c.DuKienDenNgay,v.ThucTeDenNgay,CAST(ISNULL(v.SoGioCong,0) AS decimal(18,2)) SoGioCong,v.IsOT
 FROM dbo.DUAN_QUANLYCONGVIEC c JOIN dbo.DUAN_QUANLYDUAN d ON d.Id=c.DuAnId AND d.IsDeleted=0  CROSS APPLY(SELECT c.Id,c.ParentId,c.TenCongViec,c.TrangThaiId,c.NgayTao,c.ThucTeDenNgay,c.SoGioCong,CAST(0 AS bit) IsOT UNION ALL SELECT x.Id,c.Id,x.TenCongViecCon,x.TrangThaiId,x.NgayTao,x.NgayHoanThanh,x.SoGioCong,ISNULL(x.IsOT,0) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET x WHERE x.CongViecId=c.Id AND x.IsDeleted=0) v LEFT JOIN dbo.SYS_TRANGTHAICONGVIEC t ON t.Id=v.TrangThaiId WHERE c.IsDeleted=0 AND @iTaiKhoanId IN(c.NguoiThucHienId,c.NguoiKiemTraId,c.AssignTo);
END');
-- sp_duan_canhan_getgiocongtheonam | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_duan_canhan_getgiocongtheonam') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_DUAN_CaNhan_GetGioCongTheoNam
/* người tạo :thanglv */
 @iUserId uniqueidentifier,@iTaiKhoanId uniqueidentifier,@iNam int,@iThangDen int
AS
BEGIN
 SET NOCOUNT ON;
 IF NOT EXISTS(SELECT 1 FROM dbo.TAIKHOAN a WHERE a.Id=@iUserId AND a.IsDeleted=0 AND a.IsActived=1 AND (@iTaiKhoanId=a.Id OR dbo.fn_HR_LaQuanLyCua(a.UserName,@iTaiKhoanId)=1)) THROW 51001,N''Ngoài phạm vi quản lý.'',1;
 SELECT MONTH(x.NgayHoanThanh) Thang,SUM(CAST(ISNULL(x.SoGioCong,0) AS decimal(18,2))) SoGioCong,SUM(IIF(x.IsOT=1,CAST(x.SoGioCong AS decimal(18,2)),0)) SoGioOT,SUM(IIF(x.IsOT=1 AND DATEDIFF(day,''19000101'',x.NgayHoanThanh)%7>=5,CAST(x.SoGioCong AS decimal(18,2)),0)) SoGioCongOTWeekend FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET x JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id=x.CongViecId WHERE x.IsDeleted=0 AND c.IsDeleted=0 AND c.NguoiThucHienId=@iTaiKhoanId AND YEAR(x.NgayHoanThanh)=@iNam AND MONTH(x.NgayHoanThanh)<=@iThangDen GROUP BY MONTH(x.NgayHoanThanh) ORDER BY Thang;
END');
-- sp_duan_canhan_getxephang | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_duan_canhan_getxephang') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_DUAN_CaNhan_GetXepHang
/* người tạo :thanglv */
 @iUserId uniqueidentifier,@iTaiKhoanId uniqueidentifier,@iTuNgay date,@iDenNgay date,@iQuickFilter varchar(20),@oComparisonScope nvarchar(250) OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 IF NOT EXISTS(SELECT 1 FROM dbo.TAIKHOAN a WHERE a.Id=@iUserId AND a.IsDeleted=0 AND a.IsActived=1 AND (@iTaiKhoanId=a.Id OR dbo.fn_HR_LaQuanLyCua(a.UserName,@iTaiKhoanId)=1)) THROW 51001,N''Ngoài phạm vi quản lý.'',1;
 SET @oComparisonScope=N''Bản thân và nhân sự được quản lý'';
 SELECT a.Id TaiKhoanId,CONCAT_WS('' '',a.HoLot,a.Ten) HoTen,COUNT(CASE WHEN c.TrangThaiId=6 AND c.ParentId IS NULL AND COALESCE(c.NgayHoanThanh,c.ThucTeDenNgay)>=@iTuNgay AND COALESCE(c.NgayHoanThanh,c.ThucTeDenNgay)<DATEADD(day,1,@iDenNgay) THEN 1 END) CompletedMainTasks,ISNULL(SUM(h.Gio),0) TotalHours
 FROM dbo.TAIKHOAN m JOIN dbo.TAIKHOAN a ON a.Id=m.Id OR dbo.fn_HR_LaQuanLyCua(m.UserName,a.Id)=1 LEFT JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.NguoiThucHienId=a.Id AND c.IsDeleted=0 OUTER APPLY(SELECT SUM(CAST(SoGioCong AS decimal(18,2))) Gio FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET WHERE CongViecId=c.Id AND IsDeleted=0 AND NgayHoanThanh>=@iTuNgay AND NgayHoanThanh<DATEADD(day,1,@iDenNgay)) h WHERE m.Id=@iUserId AND a.IsDeleted=0 AND a.IsActived=1 GROUP BY a.Id,a.HoLot,a.Ten ORDER BY CompletedMainTasks DESC,TotalHours DESC;
END');
-- sp_duan_getcongviectheoduanthamgia | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_duan_getcongviectheoduanthamgia') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_DUAN_GetCongViecTheoDuAnThamGia
/* người tạo :thanglv */
 @iDuAnId uniqueidentifier,@iUserId uniqueidentifier
AS
BEGIN
 SET NOCOUNT ON;
 IF NOT EXISTS(SELECT 1 FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id=@iDuAnId AND d.IsDeleted=0 AND (d.NguoiChuTriId=@iUserId OR EXISTS(SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.DuAnId=d.Id AND c.IsDeleted=0 AND @iUserId IN(c.NguoiThucHienId,c.NguoiKiemTraId,c.AssignTo)))) THROW 51002,N''Không thuộc dự án.'',1;
 SELECT Id,TenCongViec FROM dbo.DUAN_QUANLYCONGVIEC WHERE DuAnId=@iDuAnId AND IsDeleted=0 ORDER BY TenCongViec;
END');
-- sp_duan_getnhansutheoduanthamgia | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_duan_getnhansutheoduanthamgia') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_DUAN_GetNhanSuTheoDuAnThamGia
/* người tạo :thanglv */
 @iDuAnId uniqueidentifier,@iUserId uniqueidentifier
AS
BEGIN
 SET NOCOUNT ON;
 IF NOT EXISTS(SELECT 1 FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id=@iDuAnId AND d.IsDeleted=0 AND (d.NguoiChuTriId=@iUserId OR EXISTS(SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.DuAnId=d.Id AND c.IsDeleted=0 AND @iUserId IN(c.NguoiThucHienId,c.NguoiKiemTraId,c.AssignTo)))) THROW 51002,N''Không thuộc dự án.'',1;
 SELECT DISTINCT a.Id,CONCAT_WS('' '',a.HoLot,a.Ten) HoTen FROM dbo.DUAN_QUANLYDUAN d LEFT JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.DuAnId=d.Id AND c.IsDeleted=0 JOIN dbo.TAIKHOAN a ON a.Id IN(d.NguoiChuTriId,c.NguoiThucHienId,c.NguoiKiemTraId,c.AssignTo) WHERE d.Id=@iDuAnId AND a.IsDeleted=0 ORDER BY HoTen;
END');
-- sp_duan_quanlycongviec_gettepcongviecduan_paging | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_duan_quanlycongviec_gettepcongviecduan_paging') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_DUAN_QUANLYCONGVIEC_GetTepCongViecDuAn_Paging
/* người tạo :thanglv */
 @iDuAnId uniqueidentifier,@iUserId uniqueidentifier,@iPageIndex int,@iRowsPerPage int,@oTotalRow bigint OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 IF NOT EXISTS(SELECT 1
FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id=@iDuAnId AND d.IsDeleted=0 AND (d.NguoiChuTriId=@iUserId OR EXISTS(SELECT 1
FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.DuAnId=d.Id AND c.IsDeleted=0 AND @iUserId IN(c.NguoiThucHienId,c.NguoiKiemTraId,c.AssignTo)))) THROW 51002,N''Không thuộc dự án.'',1;
 SELECT f.Id,c.Id CongViecId,c.TenCongViec,f.TenFile,f.TenMoRong,f.DoLon,f.Url,ISNULL(c.NgaySua,c.NgayTao) NgayCapNhatMoiNhat INTO #ds FROM dbo.DUAN_QUANLYCONGVIEC c JOIN dbo.DUAN_QUANLYCONGVIEC_TEPDINHKEM f ON f.LienKetId=c.Id WHERE c.DuAnId=@iDuAnId AND c.IsDeleted=0;
 SET @oTotalRow=@@ROWCOUNT;
 SELECT * FROM #ds ORDER BY NgayCapNhatMoiNhat DESC,Id OFFSET (CASE WHEN @iPageIndex>0 THEN CONVERT(bigint,@iPageIndex)-1 ELSE 0 END)*@iRowsPerPage ROWS FETCH NEXT @iRowsPerPage ROWS ONLY;
END');
-- sp_duan_tepdinhkem_treemetadata | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_duan_tepdinhkem_treemetadata') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_DUAN_TepDinhKem_TreeMetadata
/* người tạo :thanglv */
 @iDuAnId uniqueidentifier,@iCongViecIdsJson nvarchar(max)
AS
BEGIN
 SET NOCOUNT ON;
 SELECT CONVERT(nvarchar(36),c.Id) [Key],CONVERT(nvarchar(36),c.ParentId) ParentKey,c.TenCongViec [Text] FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.IsDeleted=0 AND c.DuAnId=@iDuAnId AND c.Id IN(SELECT TRY_CONVERT(uniqueidentifier,value) FROM OPENJSON(@iCongViecIdsJson));
END');
-- sp_duan_quanlyduan_gethoverpreview | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_duan_quanlyduan_gethoverpreview') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_DUAN_QUANLYDUAN_GetHoverPreview
/* người tạo :thanglv */
 @iDuAnId uniqueidentifier,@iUserNameId uniqueidentifier
AS
BEGIN
 SET NOCOUNT ON;
 IF NOT EXISTS(SELECT 1 FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id=@iDuAnId AND d.IsDeleted=0 AND (d.NguoiChuTriId=@iUserNameId OR EXISTS(SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.DuAnId=d.Id AND c.IsDeleted=0 AND @iUserNameId IN(c.NguoiThucHienId,c.NguoiKiemTraId,c.AssignTo)))) THROW 51002,N''Không thuộc dự án.'',1;
 SELECT d.Id,d.MaDuAn,d.TenDuAn,d.ChuDauTu,g.TenGoi GiaiDoan,d.ThoiGianBatDau,d.ThoiGianKetThuc,h.*,ISNULL(100.0*h.SoCongViecHoanThanh/NULLIF(h.TongCongViec,0),0) TyLeHoanThanh,v.* FROM dbo.DUAN_QUANLYDUAN d LEFT JOIN dbo.DM_GIAIDOANDUAN g ON g.Id=d.GiaiDoanDuAnId
 CROSS APPLY(SELECT ISNULL(SUM(SoGioCong),0) TongGioCong,COUNT(*) TongCongViec,COUNT(CASE WHEN TrangThaiId=6 THEN 1 END) SoCongViecHoanThanh,COUNT(DISTINCT NguoiThucHienId) SoNguoiThamGia FROM dbo.DUAN_QUANLYCONGVIEC WHERE DuAnId=d.Id AND IsDeleted=0) h
 OUTER APPLY(SELECT TOP(1) c.TenCongViec TenCongViecMoiNhat,CONCAT_WS('' '',a.HoLot,a.Ten) NguoiThucHienMoiNhat,a.AnhDaiDien AvatarNguoiThucHienMoiNhat,t.TenGoi TrangThaiCongViecMoiNhat,ISNULL(c.NgaySua,c.NgayTao) NgayCapNhatCongViecMoiNhat FROM dbo.DUAN_QUANLYCONGVIEC c LEFT JOIN dbo.TAIKHOAN a ON a.Id=c.NguoiThucHienId LEFT JOIN dbo.SYS_TRANGTHAICONGVIEC t ON t.Id=c.TrangThaiId WHERE c.DuAnId=d.Id AND c.IsDeleted=0 ORDER BY ISNULL(c.NgaySua,c.NgayTao) DESC,c.Id) v WHERE d.Id=@iDuAnId;
END');
-- sp_baocao_nhansu_congviec | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_baocao_nhansu_congviec') IS NULL EXEC(N'CREATE PROCEDURE dbo.SP_BaoCao_NhanSu_CongViec
/* người tạo :thanglv */
 @iDonViId uniqueidentifier,@iPhongBanId uniqueidentifier,@iDuAnId uniqueidentifier
AS
BEGIN
 SET NOCOUNT ON;
 SELECT n.Id,n.MaNhanSu,n.HoTen,p.TenGoi TenPhongBan,v.TenChucVu,COUNT(c.Id) TongCongViec,COUNT(CASE WHEN c.TrangThaiId=6 THEN 1 END) SoCongViecHoanThanh,ISNULL(SUM(c.SoGioCong),0) TongGioCong FROM dbo.THONGTINNHANSU n LEFT JOIN dbo.DM_PHONGBAN p ON p.Id=n.PhongBanId LEFT JOIN dbo.DM_CHUCVU v ON v.Id=n.ChucVuId JOIN dbo.TAIKHOAN a ON a.NhanSuId=n.Id AND a.IsDeleted=0 JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.NguoiThucHienId=a.Id AND c.IsDeleted=0 WHERE n.IsDeleted=0 AND (@iDonViId IS NULL OR n.DonViId=@iDonViId) AND (@iPhongBanId IS NULL OR n.PhongBanId=@iPhongBanId) AND (@iDuAnId IS NULL OR c.DuAnId=@iDuAnId) GROUP BY n.Id,n.MaNhanSu,n.HoTen,p.TenGoi,v.TenChucVu;
END');
COMMIT;
END TRY
BEGIN CATCH
 IF @@TRANCOUNT>0 ROLLBACK;
 THROW;
END CATCH;