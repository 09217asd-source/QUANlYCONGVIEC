-- Run with sqlcmd -b -I -f 65001. Install before enabling W01.
SET XACT_ABORT ON;
BEGIN TRAN;
GO
IF OBJECT_ID('dbo.QTD_PhienBan') IS NULL
BEGIN
 CREATE TABLE dbo.QTD_PhienBan(
 Id uniqueidentifier PRIMARY KEY, DonViId uniqueidentifier NOT NULL, DuAnId uniqueidentifier NOT NULL,
 LoaiCongViecId uniqueidentifier NULL, Ma nvarchar(80) NOT NULL, Ten nvarchar(250) NOT NULL,
 PhienBan int NOT NULL, TrangThai varchar(20) NOT NULL CHECK(TrangThai in ('NHAP','CHO','DUYET','TRA')),
 HieuLuc datetime2 NOT NULL, Khoa bit NOT NULL, TuChot bit NOT NULL,
 CapJson nvarchar(max) NOT NULL CHECK(ISJSON(CapJson)=1), GocId uniqueidentifier NULL REFERENCES dbo.QTD_PhienBan(Id),
 NguoiTao uniqueidentifier NOT NULL, NgayTao datetime2 NOT NULL DEFAULT SYSDATETIME(),
 NguoiDuyet uniqueidentifier NULL, NgayDuyet datetime2 NULL,LyDo nvarchar(1000) NULL,
 CHECK(TrangThai<>'DUYET' OR (NguoiDuyet IS NOT NULL AND NguoiDuyet<>NguoiTao AND NgayDuyet IS NOT NULL)));
 CREATE UNIQUE INDEX UX_QTD_Lich ON dbo.QTD_PhienBan(DuAnId,LoaiCongViecId,HieuLuc) WHERE TrangThai='DUYET';
 CREATE TABLE dbo.QTD_Viec(
 CongViecId uniqueidentifier PRIMARY KEY REFERENCES dbo.DUAN_QUANLYCONGVIEC(Id),
 PhienBanId uniqueidentifier NOT NULL REFERENCES dbo.QTD_PhienBan(Id),
 Cap int NOT NULL DEFAULT 0, Luot int NOT NULL DEFAULT 0, Revision int NOT NULL DEFAULT 0,
 TrangThai varchar(10) NOT NULL DEFAULT 'LAM' CHECK(TrangThai IN('LAM','CHO','THIEU','GIO','XONG')),
 NguoiNhan uniqueidentifier NULL, NgayGan datetime2 NOT NULL DEFAULT SYSDATETIME());
 CREATE TABLE dbo.QTD_LichSu(
 YeuCauId uniqueidentifier PRIMARY KEY,CongViecId uniqueidentifier NOT NULL REFERENCES dbo.QTD_Viec(CongViecId),
 Revision int NOT NULL,Luot int NOT NULL,Cap int NOT NULL,Lenh varchar(20) NOT NULL,
 NguoiId uniqueidentifier NOT NULL,Ngay datetime2 NOT NULL DEFAULT SYSDATETIME(),
 NoiDung nvarchar(2000) NULL, SoGio decimal(9,2) NOT NULL DEFAULT 0, NguoiNhan uniqueidentifier NULL,
 KetQua nvarchar(400) NOT NULL, UNIQUE(CongViecId,Revision));
 CREATE TABLE dbo.QTD_GioDuyet(
 CongViecId uniqueidentifier NOT NULL REFERENCES dbo.QTD_Viec(CongViecId),
 Luot int NOT NULL,Cap int NOT NULL,NguoiId uniqueidentifier NOT NULL,
 SoGio decimal(9,2) NOT NULL,NgayDuyet datetime2 NOT NULL,NgayGhi datetime2 NULL,
 PRIMARY KEY(CongViecId,Luot,Cap),UNIQUE(CongViecId,Luot,NguoiId));
END
GO
CREATE OR ALTER VIEW dbo.QTD_PhamViDuAn AS
 SELECT d.Id DuAnId,COALESCE(d.DonViId,u.DonViId) DonViId
 FROM dbo.DUAN_QUANLYDUAN d
 OUTER APPLY (SELECT TOP(1) a.DonViId FROM dbo.TAIKHOAN a
 WHERE a.UserName=d.NguoiTao AND a.IsDeleted=0 AND NOT EXISTS
 (SELECT 1 FROM dbo.TAIKHOAN b WHERE b.UserName=d.NguoiTao AND b.IsDeleted=0 AND b.Id<>a.Id)) u
 WHERE d.IsDeleted=0 AND COALESCE(d.DonViId,u.DonViId) IS NOT NULL;
GO
CREATE OR ALTER FUNCTION dbo.fn_QTD_Quyen(@UserName varchar(256))
RETURNS int AS
BEGIN
 IF @UserName='admin' OR dbo.fn_HT_QuyenHieuLuc_Ma_Mot(@UserName,'hethong_toanquyencontroller') & 1=1 RETURN 21;
 DECLARE @cv int=dbo.fn_HT_QuyenHieuLuc_Ma_Mot(@UserName,'quanlycongvieccontroller'),
         @xl int=dbo.fn_HT_QuyenHieuLuc_Ma_Mot(@UserName,'xulycongvieccontroller');
 RETURN ((@cv | @xl) & 1) | IIF(@cv & 5=5,4,0) | IIF(@xl & 17=17,16,0);
END
GO
CREATE OR ALTER VIEW dbo.QTD_TongGioDuyet AS
 SELECT g.NguoiId,CONVERT(date,g.NgayDuyet) Ngay,p.DuAnId,SUM(g.SoGio) SoGio,COUNT(*) SoCap
 FROM dbo.QTD_GioDuyet g JOIN dbo.QTD_Viec v ON v.CongViecId=g.CongViecId AND v.Luot=g.Luot
 JOIN dbo.QTD_PhienBan p ON p.Id=v.PhienBanId
 WHERE g.NgayGhi IS NOT NULL
 GROUP BY g.NguoiId,CONVERT(date,g.NgayDuyet),p.DuAnId;
GO
CREATE OR ALTER TRIGGER dbo.QTD_KhoaBan ON dbo.QTD_PhienBan AFTER UPDATE,DELETE AS
BEGIN
 SET NOCOUNT ON;
 IF EXISTS(SELECT 1 FROM deleted WHERE TrangThai='DUYET')
 THROW 51000,N'Bản đã duyệt chỉ được sao chép sang phiên bản mới.',1;
END
GO
-- Capture the route before INSERT returns. Only primary work within published scopes is bound.
CREATE OR ALTER TRIGGER dbo.QTD_GanViec ON dbo.DUAN_QUANLYCONGVIEC AFTER INSERT,UPDATE AS
BEGIN
 SET NOCOUNT ON;
 IF OBJECT_ID('tempdb..#QTD_XuLy') IS NOT NULL
 BEGIN
  IF NOT EXISTS(SELECT Id FROM inserted EXCEPT SELECT Id FROM #QTD_XuLy) RETURN;
 END
 IF EXISTS(SELECT 1 FROM deleted d JOIN inserted i ON d.Id=i.Id JOIN dbo.QTD_Viec v ON v.CongViecId=d.Id
 WHERE v.TrangThai IN ('XONG','GIO') OR EXISTS(SELECT i.DuAnId,i.ParentId,i.NguoiThucHienId,i.NgayHoanThanh,i.IsDeleted
 EXCEPT SELECT d.DuAnId,d.ParentId,d.NguoiThucHienId,d.NgayHoanThanh,d.IsDeleted)
 OR (i.TrangThaiId IN (4,6) AND i.TrangThaiId<>ISNULL(d.TrangThaiId,-1))
 OR (d.IsXacNhan=1 AND ISNULL(i.IsXacNhan,0)=0)
 OR (v.TrangThai<>'LAM' AND EXISTS(SELECT i.ThucTeDenNgay EXCEPT SELECT d.ThucTeDenNgay))
 OR (v.TrangThai='LAM' AND i.IsXacNhan=1 AND (i.AssignTo IS NULL OR i.AssignTo<>i.NguoiThucHienId))
 OR (v.TrangThai<>'LAM' AND EXISTS(SELECT i.AssignTo,i.NguoiKiemTraId,i.TrangThaiId,i.KetQuaCongViec,i.IsXacNhan,i.TienDo
 EXCEPT SELECT d.AssignTo,d.NguoiKiemTraId,d.TrangThaiId,d.KetQuaCongViec,d.IsXacNhan,d.TienDo)))
 THROW 51001,N'Việc đã gắn quy trình. Hãy dùng chức năng xử lý theo cấp duyệt.',1;
 -- W02: không gắn lại việc cũ, chặn chuyển việc ngoài phạm vi vào dự án đã phát hành.
 IF EXISTS(SELECT 1 FROM inserted i JOIN deleted d ON d.Id=i.Id
 WHERE i.ParentId IS NULL AND (d.ParentId IS NOT NULL OR d.DuAnId IS NULL OR d.DuAnId<>i.DuAnId)
 AND EXISTS(SELECT 1 FROM dbo.QTD_PhienBan p WITH(HOLDLOCK)
 WHERE p.DuAnId=i.DuAnId AND p.TrangThai='DUYET' AND p.HieuLuc<=SYSDATETIME()))
 THROW 51005,N'Dự án có quy trình duyệt. Hãy tạo công việc chính mới để xác định đúng phiên bản.',1;
 IF NOT EXISTS(SELECT 1 FROM inserted i LEFT JOIN deleted d ON i.Id=d.Id WHERE d.Id IS NULL AND i.ParentId IS NULL) RETURN;
 DECLARE @now datetime2=SYSDATETIME();
 DECLARE @gan TABLE(id uniqueidentifier PRIMARY KEY,pb uniqueidentifier,loi bit);
 INSERT @gan
 SELECT i.Id,p.Id,CASE WHEN p.Khoa=1 OR p.DonViId<>dv.DonViId OR dv.DonViId IS NULL
 OR i.TrangThaiId IN(4,6) OR i.NgayHoanThanh IS NOT NULL OR i.IsDeleted=1
 OR (i.IsXacNhan=1 AND (i.AssignTo IS NULL OR i.AssignTo<>i.NguoiThucHienId))
 OR NOT EXISTS(SELECT 1 FROM dbo.TAIKHOAN a WHERE a.Id=i.NguoiThucHienId AND a.DonViId=p.DonViId AND a.IsActived=1 AND a.IsDeleted=0)
 OR loai.Sai=1 OR (p.LoaiCongViecId IS NOT NULL AND (loai.Id IS NULL OR loai.n>1))
 OR EXISTS(SELECT 1 FROM dbo.QTD_PhienBan z WHERE z.DuAnId=i.DuAnId AND z.TrangThai='DUYET' AND z.HieuLuc<=@now AND
 ((p.LoaiCongViecId IS NULL AND z.LoaiCongViecId IS NOT NULL) OR (p.LoaiCongViecId IS NOT NULL AND z.LoaiCongViecId IS NULL)))
 THEN 1 ELSE 0 END
 FROM inserted i LEFT JOIN deleted d ON d.Id=i.Id LEFT JOIN dbo.QTD_PhamViDuAn dv ON dv.DuAnId=i.DuAnId
 OUTER APPLY(SELECT TOP(1) t.LoaiCongViecId Id,COUNT(*) OVER() n FROM dbo.TAIKHOAN_LOAICONGVIEC t
 WHERE t.TaiKhoanId=i.NguoiThucHienId) macdinh
 CROSS APPLY(SELECT CASE WHEN TRY_CONVERT(uniqueidentifier,SESSION_CONTEXT(N'QTD_Id'))=i.Id
 THEN TRY_CONVERT(uniqueidentifier,SESSION_CONTEXT(N'QTD_Loai')) END id) chon
 CROSS APPLY(SELECT COALESCE(chon.id,macdinh.Id) Id,IIF(chon.id IS NULL,macdinh.n,1) n,
 IIF(COALESCE(chon.id,macdinh.Id) IS NOT NULL AND NOT EXISTS(
 SELECT 1 FROM dbo.DM_LOAICONGVIEC l WHERE l.Id=COALESCE(chon.id,macdinh.Id) AND l.IsDeleted=0 AND l.IsActived=1),1,0) Sai) loai
 CROSS APPLY(SELECT TOP(1) * FROM dbo.QTD_PhienBan p WITH(HOLDLOCK)
 WHERE p.DuAnId=i.DuAnId AND p.TrangThai='DUYET' AND p.HieuLuc<=@now AND
 (p.LoaiCongViecId IS NULL OR p.LoaiCongViecId=loai.Id OR loai.Id IS NULL OR loai.n>1 OR loai.Sai=1)
 ORDER BY p.HieuLuc DESC) p
 WHERE d.Id IS NULL AND i.ParentId IS NULL;
 IF EXISTS(SELECT 1 FROM @gan WHERE loi=1)
 THROW 51002,N'Phạm vi bị khóa hoặc chưa xác định được tuyến, loại việc, người làm hay trạng thái đầu hợp lệ.',1;
 INSERT dbo.QTD_Viec(CongViecId,PhienBanId,NguoiNhan)
 SELECT i.Id,g.pb,i.NguoiThucHienId FROM @gan g JOIN inserted i ON i.Id=g.id;
 INSERT dbo.QTD_LichSu(YeuCauId,CongViecId,Revision,Luot,Cap,Lenh,NguoiId,NguoiNhan,KetQua)
 SELECT NEWID(),i.Id,0,0,0,'TAO',a.Id,i.NguoiThucHienId,N'Gắn phiên bản'
 FROM @gan g JOIN inserted i ON i.Id=g.id JOIN dbo.TAIKHOAN a ON a.UserName=i.NguoiTao AND a.IsDeleted=0;
 IF @@ROWCOUNT<>(SELECT COUNT(*) FROM @gan) THROW 51003,N'Không xác định được người tạo.',1;
END
GO
CREATE OR ALTER TRIGGER dbo.QTD_KhoaChiTiet ON dbo.DUAN_QUANLYCONGVIEC_CHITIET AFTER INSERT,UPDATE,DELETE AS
BEGIN
 SET NOCOUNT ON;
 IF EXISTS(SELECT 1 FROM (SELECT CongViecId FROM inserted UNION SELECT CongViecId FROM deleted) c
 JOIN dbo.QTD_Viec v WITH(UPDLOCK,HOLDLOCK) ON v.CongViecId=c.CongViecId
 WHERE v.TrangThai<>'LAM')
 THROW 51006,N'Chi tiết đã gửi duyệt. Chỉ được sửa khi việc đang làm hoặc đã trả lại.',1;
END
GO
CREATE OR ALTER TRIGGER dbo.QTD_ChanGioCu ON dbo.DUAN_QUANLYCONGVIEC_DUYETHT AFTER INSERT,UPDATE,DELETE AS
BEGIN
 SET NOCOUNT ON;
 IF EXISTS(SELECT 1 FROM dbo.QTD_Viec v JOIN (SELECT CongViecId FROM inserted UNION SELECT CongViecId FROM deleted) c ON v.CongViecId=c.CongViecId)
 THROW 51004,N'Việc này dùng sổ giờ duyệt theo cấp. Hãy mở Quy trình động.',1;
END
GO
COMMIT;
GO
