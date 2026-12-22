SET XACT_ABORT ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_QTD_XuLy
 @Id uniqueidentifier,@Revision int,@Lenh varchar(20),@YeuCauId uniqueidentifier,
 @NoiDung nvarchar(2000),@NguoiId uniqueidentifier,@SoGio decimal(9,2),
 @UserName nvarchar(256),@QuanTri bit
AS
BEGIN
 SET NOCOUNT ON;
 SET XACT_ABORT ON;
 DECLARE @me uniqueidentifier,@dv uniqueidentifier,@lam uniqueidentifier,@nhan uniqueidentifier,
 @trang varchar(10),@cap int,@luot int,@rev int,@tt int,@json nvarchar(max),@tu bit,
 @cu int,@ngay datetime2=SYSDATETIME(),@msg nvarchar(400),@chot bit=0,@doi bit=0,@quyet int;
 BEGIN TRAN;
 SELECT @me=Id,@dv=DonViId FROM dbo.TAIKHOAN WITH(HOLDLOCK)
 WHERE UserName=@UserName AND IsDeleted=0 AND IsActived=1;
 IF @@ROWCOUNT<>1 OR @dv IS NULL THROW 51100,N'Không xác định được tài khoản và đơn vị.',1;
 IF @Revision IS NULL OR @YeuCauId IS NULL OR @Lenh IS NULL THROW 51101,N'Thiếu dữ liệu yêu cầu xử lý.',1;
 SELECT @lam=c.NguoiThucHienId,@nhan=v.NguoiNhan,@trang=v.TrangThai,@cap=v.Cap,@luot=v.Luot,
 @rev=v.Revision,@tt=c.TrangThaiId,@json=p.CapJson,@tu=p.TuChot
 FROM dbo.DUAN_QUANLYCONGVIEC c WITH(UPDLOCK,HOLDLOCK)
 JOIN dbo.QTD_Viec v WITH(UPDLOCK,HOLDLOCK) ON v.CongViecId=c.Id
 JOIN dbo.QTD_PhienBan p ON p.Id=v.PhienBanId AND p.DonViId=@dv AND p.DuAnId=c.DuAnId
 WHERE c.Id=@Id AND c.IsDeleted=0 AND c.ParentId IS NULL;
 IF @rev IS NULL OR @lam IS NULL THROW 51100,N'Không tìm thấy việc trong phạm vi được phép.',1;
 SELECT @msg=KetQua FROM dbo.QTD_LichSu WHERE YeuCauId=@YeuCauId AND CongViecId=@Id AND NguoiId=@me AND Lenh=@Lenh;
 IF @msg IS NOT NULL BEGIN COMMIT; SELECT @msg AS KetQua; RETURN; END;
 DECLARE @quyen int=ISNULL(dbo.fn_QTD_Quyen(@UserName),0);
 SET @QuanTri=ISNULL(@QuanTri,0);
 IF (@Lenh='GUI' AND @quyen & 4<>4) OR (@Lenh='TUCHOT' AND @quyen & 20<>20)
    OR (@Lenh IN ('DUYET','TRA') AND @quyen & 16<>16)
    THROW 51106,N'Không còn quyền xử lý công việc.',1;
 IF @rev<>@Revision THROW 51101,N'Hồ sơ đã thay đổi. Hãy tải lại.',1;
 SET @cu=@tt;
 SET @quyet=@cap;
 DECLARE @n int=(SELECT COUNT(*) FROM OPENJSON(@json));
 IF @Lenh='DOISOAT'
 BEGIN
  IF @trang<>'GIO' OR @QuanTri=0 THROW 51102,N'Không có quyền hoặc không có giờ cần đối soát.',1;
  SET @doi=1;
 END
 ELSE IF @Lenh='PHANCONG'
 BEGIN
  IF @QuanTri=0 OR @trang NOT IN('THIEU','CHO') OR NULLIF(TRIM(@NoiDung),'') IS NULL
    OR @NguoiId IS NULL OR @NguoiId=@lam OR @NguoiId=@me OR @NguoiId=@nhan
    OR NOT EXISTS(SELECT 1 FROM dbo.TAIKHOAN WHERE Id=@NguoiId AND DonViId=@dv AND IsActived=1 AND IsDeleted=0
        AND dbo.fn_QTD_Quyen(UserName) & 16=16)
    OR EXISTS(SELECT 1 FROM dbo.QTD_LichSu WHERE CongViecId=@Id AND Luot=@luot AND Lenh='DUYET' AND NguoiId=@NguoiId)
    THROW 51103,N'Phân công không hợp lệ. Kiểm tra quyền, người nhận và lý do.',1;
  SELECT @nhan=@NguoiId,@trang='CHO';
 END
 ELSE
 BEGIN
  IF @nhan IS NULL OR @nhan<>@me OR @tt=6 OR NOT EXISTS(
    SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id=@Id AND AssignTo=@me AND IsXacNhan=1)
    THROW 51104,N'Không đúng người đang giữ việc hoặc việc chưa được xác nhận.',1;
  IF @Lenh IN('GUI','TUCHOT')
  BEGIN
   IF @trang<>'LAM' OR @lam<>@me OR NULLIF(TRIM(@NoiDung),'') IS NULL
    OR (@Lenh='TUCHOT' AND (@n<>0 OR @tu=0)) OR (@Lenh='GUI' AND @n=0)
    THROW 51105,N'Kiểm tra kết quả và quyền tự hoàn thành của phiên bản.',1;
   SELECT @luot+=1,@cap=0;
  END
  ELSE IF @Lenh IN('DUYET','TRA')
  BEGIN
   IF @trang<>'CHO' OR @lam=@me OR @cap NOT BETWEEN 1 AND @n OR @tt<>4
    OR EXISTS(SELECT 1 FROM dbo.QTD_LichSu WHERE CongViecId=@Id AND Luot=@luot AND Lenh='DUYET' AND NguoiId=@me)
    THROW 51106,N'Không có quyền xử lý cấp này.',1;
   IF @Lenh='TRA'
   BEGIN
    IF NULLIF(TRIM(@NoiDung),'') IS NULL THROW 51107,N'Cần lý do trả lại.',1;
    SELECT @trang='LAM',@nhan=@lam,@cap=0,@tt=3;
   END
   ELSE IF @SoGio IS NULL OR @SoGio<0 OR @SoGio>24 THROW 51108,N'Giờ duyệt phải từ 0 đến 24.',1;
  END
  ELSE THROW 51109,N'Lệnh không hỗ trợ.',1;
  IF @Lenh<>'TRA'
  BEGIN
   IF NOT EXISTS(SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET WITH(HOLDLOCK) WHERE CongViecId=@Id AND ISNULL(IsDeleted,0)=0)
    OR EXISTS(SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET WITH(HOLDLOCK) WHERE CongViecId=@Id AND ISNULL(IsDeleted,0)=0 AND ISNULL(TrangThaiId,0)<>6)
    OR EXISTS(SELECT 1 FROM dbo.fn_QCV_TinhTrangDuyet(@Id) WHERE ChuaSanSang IS NOT NULL)
    OR (@Lenh='DUYET' AND NOT EXISTS(SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id=@Id AND NULLIF(TRIM(KetQuaCongViec),'') IS NOT NULL))
    THROW 51110,N'Chưa đủ kết quả, chi tiết hoàn tất hoặc còn lỗi và kiểm thử chưa đạt.',1;
   IF @cap=@n
   BEGIN
    IF NOT EXISTS(SELECT 1 FROM dbo.TAIKHOAN WITH(HOLDLOCK) WHERE Id=@lam AND IsActived=1 AND IsDeleted=0 AND DonViId=@dv)
     THROW 51106,N'Tài khoản người thực hiện không còn hợp lệ.',1;
    IF @n>0 AND (SELECT COUNT(DISTINCT Cap) FROM dbo.QTD_LichSu WHERE CongViecId=@Id AND Luot=@luot AND Lenh='DUYET')<>@n-1
     THROW 51111,N'Thiếu quyết định duyệt trước.',1;
    SELECT @chot=1,@doi=IIF(@n>0,1,0),@trang=IIF(@n>0,'GIO','XONG'),@nhan=@lam,@tt=6;
   END
   ELSE
   BEGIN
    SELECT @cap+=1,@tt=4,@nhan=NULL;
    SELECT @nhan=a.Id FROM OPENJSON(@json) j JOIN dbo.TAIKHOAN a ON a.Id=TRY_CONVERT(uniqueidentifier,JSON_VALUE(j.value,'$.NguoiId'))
    WHERE CONVERT(int,j.[key])=@cap-1 AND a.DonViId=@dv AND a.IsActived=1 AND a.IsDeleted=0
     AND dbo.fn_QTD_Quyen(a.UserName) & 16=16 AND a.Id<>@lam AND a.Id<>@me AND NOT EXISTS(SELECT 1 FROM dbo.QTD_LichSu h WHERE h.CongViecId=@Id AND h.Luot=@luot AND h.Lenh='DUYET' AND h.NguoiId=a.Id);
    SET @trang=IIF(@nhan IS NULL,'THIEU','CHO');
   END
  END
 END
 SET @msg=CASE @trang WHEN 'LAM' THEN N'Đã trả người làm' WHEN 'CHO' THEN CONCAT(N'Chờ cấp ',@cap)
  WHEN 'THIEU' THEN CONCAT(N'Chờ phân công cấp ',@cap) WHEN 'GIO' THEN N'Đã hoàn thành · Chờ đối soát giờ' ELSE N'Đã hoàn thành' END;
 IF @Lenh<>'DOISOAT'
 BEGIN
  CREATE TABLE #QTD_XuLy(Id uniqueidentifier PRIMARY KEY);
  INSERT #QTD_XuLy VALUES(@Id);
  UPDATE dbo.DUAN_QUANLYCONGVIEC SET AssignTo=@nhan,TrangThaiId=@tt,
   NguoiKiemTraId=CASE WHEN @tt=4 THEN @nhan WHEN @chot=1 AND @n>0 THEN @me ELSE NULL END,
   KetQuaCongViec=IIF(@Lenh IN('GUI','TUCHOT'),@NoiDung,KetQuaCongViec),
   NgayHoanThanh=IIF(@chot=1,@ngay,NgayHoanThanh),ThucTeDenNgay=IIF(@chot=1,@ngay,ThucTeDenNgay),
   TienDo=IIF(@chot=1,1,TienDo),NgaySua=@ngay,NguoiSua=@UserName WHERE Id=@Id;
  INSERT dbo.DUAN_QUANLYCONGVIEC_LICHSU(Id,CongViecId,TrangThaiCu,TrangThaiMoi,NguoiThucHienId,NguoiKiemTraId,NoiDung,CreatedBy,CreatedDate)
   VALUES(NEWID(),@Id,@cu,@tt,@lam,CASE WHEN @chot=1 AND @n>0 THEN @me WHEN @chot=1 THEN NULL ELSE @nhan END,@msg,@me,@ngay);
 END
 UPDATE dbo.QTD_Viec SET Revision+=1,Cap=@cap,Luot=@luot,NguoiNhan=@nhan,TrangThai=@trang WHERE CongViecId=@Id;
 INSERT dbo.QTD_LichSu(YeuCauId,CongViecId,Revision,Luot,Cap,Lenh,NguoiId,Ngay,NoiDung,SoGio,NguoiNhan,KetQua)
 VALUES(@YeuCauId,@Id,@rev+1,@luot,@quyet,@Lenh,@me,@ngay,@NoiDung,IIF(@Lenh='DUYET',@SoGio,0),@nhan,@msg);
 IF @chot=1 AND @doi=1
 INSERT dbo.QTD_GioDuyet(CongViecId,Luot,Cap,NguoiId,SoGio,NgayDuyet)
 SELECT CongViecId,Luot,Cap,NguoiId,SoGio,Ngay FROM dbo.QTD_LichSu WHERE CongViecId=@Id AND Luot=@luot AND Lenh='DUYET';
 COMMIT;
 -- The close is durable even if reconciliation fails.
 IF @doi=1
 BEGIN
  -- Khóa theo người/ngày. Giao dịch độc lập giữ phần đã ghi nếu một cấp khác lỗi.
  DECLARE @i int=0,@nguoi uniqueidentifier,@ngayD date,@gio decimal(9,2),@tran decimal(9,2),
   @khoa nvarchar(150),@kq int,@con decimal(9,2),@khoan decimal(9,2);
  WHILE @i<@n
  BEGIN
   SET @i+=1;
   BEGIN TRY
    BEGIN TRAN;
    SET @nguoi=NULL;
    SELECT @nguoi=g.NguoiId,@ngayD=CONVERT(date,g.NgayDuyet),@gio=g.SoGio
    FROM dbo.QTD_GioDuyet g WITH(UPDLOCK,HOLDLOCK)
    JOIN dbo.TAIKHOAN a ON a.Id=g.NguoiId AND a.DonViId=@dv AND a.IsDeleted=0 AND a.IsActived=1
    JOIN dbo.QTD_LichSu l ON l.CongViecId=g.CongViecId AND l.Luot=g.Luot AND l.Cap=g.Cap
     AND l.NguoiId=g.NguoiId AND l.SoGio=g.SoGio AND l.Ngay=g.NgayDuyet AND l.Lenh='DUYET'
    WHERE g.CongViecId=@Id AND g.Luot=@luot AND g.Cap=@i AND g.NgayGhi IS NULL
      AND g.NgayDuyet<=SYSDATETIME() AND g.SoGio BETWEEN 0 AND 24;
    IF @nguoi IS NOT NULL
    BEGIN
     SET @khoa=CONCAT('QTD_Gio:',@nguoi,':',CONVERT(char(8),@ngayD,112));
     EXEC @kq=sys.sp_getapplock @Resource=@khoa,@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=3000;
     IF @kq<0 THROW 51112,N'Đang ghi giờ.',1;
     SELECT @tran=ISNULL(NULLIF((SELECT TOP(1) COALESCE(TRY_CAST(JSON_VALUE(GiaTri,'$.GioNgayQuanLy') AS decimal(9,2)),
       TRY_CAST(JSON_VALUE(GiaTri,'$.GioNgay') AS decimal(9,2))) FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa='NHAC_THIEUGIO'),0),8);
     IF @gio+ISNULL((SELECT SUM(SoGio) FROM dbo.QTD_TongGioDuyet WHERE NguoiId=@nguoi AND Ngay=@ngayD),0)>@tran
      THROW 51113,N'Vượt hạn mức ngày.',1;
     SELECT @con=GioConLai,@khoan=GioKhoan FROM dbo.fn_QCV_GioKhoan(@Id);
     -- fn_QCV_GioKhoan chỉ trừ chi tiết và lỗi, cần trừ thêm phần đã ghi.
     IF @khoan>0 AND ISNULL(@con,0)<@gio+ISNULL((SELECT SUM(SoGio) FROM dbo.QTD_GioDuyet
       WHERE CongViecId=@Id AND Luot=@luot AND NgayGhi IS NOT NULL),0)
      THROW 51112,N'Vượt giờ khoán.',1;
     UPDATE dbo.QTD_GioDuyet SET NgayGhi=SYSDATETIME() WHERE CongViecId=@Id AND Luot=@luot AND Cap=@i AND NgayGhi IS NULL;
    END
    COMMIT;
   END TRY
   BEGIN CATCH
    IF @@TRANCOUNT>0 ROLLBACK;
   END CATCH;
  END
  BEGIN TRY
   BEGIN TRAN;
   IF (SELECT COUNT(*) FROM dbo.QTD_GioDuyet WHERE CongViecId=@Id AND Luot=@luot AND NgayGhi IS NOT NULL)=@n
   BEGIN
    SET @msg=N'Đã hoàn thành và đối soát giờ';
    UPDATE dbo.QTD_Viec SET TrangThai='XONG' WHERE CongViecId=@Id AND TrangThai='GIO';
    UPDATE dbo.QTD_LichSu SET KetQua=@msg WHERE YeuCauId=@YeuCauId;
   END
   COMMIT;
  END TRY
  BEGIN CATCH
   IF @@TRANCOUNT>0 ROLLBACK;
   SET @msg=N'Đã hoàn thành · Chờ đối soát giờ';
  END CATCH;
 END
 SELECT @msg AS KetQua;
END
GO
