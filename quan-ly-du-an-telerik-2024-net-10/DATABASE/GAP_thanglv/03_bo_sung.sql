SET NOCOUNT ON; SET XACT_ABORT ON; SET QUOTED_IDENTIFIER ON; SET ANSI_NULLS ON; SET ANSI_WARNINGS ON; SET ARITHABORT ON;
IF DB_NAME() <> N'QUANLYDUAN_GAP_LOCAL' OR @@SERVERNAME<>N'DESKTOP-SDPCLFQ\SQL2022NEW' THROW 51000,N'Chỉ chạy trên GAP_LOCAL.',1;
BEGIN TRY
BEGIN TRAN;
-- sp_chamcong_ketquachamcong_getallforcombobox | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_chamcong_ketquachamcong_getallforcombobox') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_ChamCong_KetQuaChamCong_GetAllForCombobox
/* người tạo :thanglv */
 @iDonViId uniqueidentifier,@iDonViVanTaiId uniqueidentifier
AS
BEGIN
 SET NOCOUNT ON;
 SELECT CONVERT(nvarchar(36),a.Id) Value,CONCAT_WS('' '',a.HoLot,a.Ten) [Text],a.MaNV Ma FROM dbo.TAIKHOAN a WHERE a.IsDeleted=0 AND (@iDonViId IS NULL OR a.DonViId=@iDonViId) AND (@iDonViVanTaiId IS NULL OR a.DonViId=@iDonViVanTaiId) ORDER BY [Text];
END');
-- sp_chamcong_ketquachamcong_getlistpaging_test | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_chamcong_ketquachamcong_getlistpaging_test') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_ChamCong_KetQuaChamCong_GetListPaging_TEST
/* người tạo :thanglv */
 @iDonViId uniqueidentifier,@iDonViVanTaiId uniqueidentifier,@iPhongBanId uniqueidentifier,@iNam int,@iThang int,@iTextSearch nvarchar(250),@iPageIndex int,@iRowsPerPage int,@oTotalRow bigint OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 SELECT a.Id,a.Id NhanVienId,CONCAT_WS('' '',a.HoLot,a.Ten) HoTen,a.MaNV SoThe,MAX(CASE WHEN DAY(c.NgayThang)=1 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_01,MAX(CASE WHEN DAY(c.NgayThang)=2 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_02,MAX(CASE WHEN DAY(c.NgayThang)=3 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_03,MAX(CASE WHEN DAY(c.NgayThang)=4 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_04,MAX(CASE WHEN DAY(c.NgayThang)=5 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_05,MAX(CASE WHEN DAY(c.NgayThang)=6 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_06,MAX(CASE WHEN DAY(c.NgayThang)=7 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_07,MAX(CASE WHEN DAY(c.NgayThang)=8 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_08,MAX(CASE WHEN DAY(c.NgayThang)=9 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_09,MAX(CASE WHEN DAY(c.NgayThang)=10 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_10,MAX(CASE WHEN DAY(c.NgayThang)=11 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_11,MAX(CASE WHEN DAY(c.NgayThang)=12 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_12,MAX(CASE WHEN DAY(c.NgayThang)=13 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_13,MAX(CASE WHEN DAY(c.NgayThang)=14 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_14,MAX(CASE WHEN DAY(c.NgayThang)=15 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_15,MAX(CASE WHEN DAY(c.NgayThang)=16 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_16,MAX(CASE WHEN DAY(c.NgayThang)=17 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_17,MAX(CASE WHEN DAY(c.NgayThang)=18 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_18,MAX(CASE WHEN DAY(c.NgayThang)=19 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_19,MAX(CASE WHEN DAY(c.NgayThang)=20 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_20,MAX(CASE WHEN DAY(c.NgayThang)=21 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_21,MAX(CASE WHEN DAY(c.NgayThang)=22 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_22,MAX(CASE WHEN DAY(c.NgayThang)=23 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_23,MAX(CASE WHEN DAY(c.NgayThang)=24 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_24,MAX(CASE WHEN DAY(c.NgayThang)=25 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_25,MAX(CASE WHEN DAY(c.NgayThang)=26 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_26,MAX(CASE WHEN DAY(c.NgayThang)=27 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_27,MAX(CASE WHEN DAY(c.NgayThang)=28 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_28,MAX(CASE WHEN DAY(c.NgayThang)=29 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_29,MAX(CASE WHEN DAY(c.NgayThang)=30 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_30,MAX(CASE WHEN DAY(c.NgayThang)=31 THEN COALESCE(k.KyHieu,k.TenCa,N''X'') END) NGAY_31,COUNT(DISTINCT CAST(c.NgayThang AS date)) TongCong INTO #ds FROM dbo.TAIKHOAN a JOIN dbo.CHAMCONG c ON c.NhanVienId=a.Id AND c.IsDeleted=0 AND c.NgayThang>=DATEFROMPARTS(@iNam,@iThang,1) AND c.NgayThang<DATEADD(month,1,DATEFROMPARTS(@iNam,@iThang,1)) LEFT JOIN dbo.DM_CALAMVIEC k ON k.Id=c.CaLamViecId WHERE a.IsDeleted=0 AND (@iDonViId IS NULL OR a.DonViId=@iDonViId) AND (@iDonViVanTaiId IS NULL OR a.DonViId=@iDonViVanTaiId) AND (@iPhongBanId IS NULL OR a.PhongBanId=@iPhongBanId) AND CONCAT_WS('' '',a.HoLot,a.Ten,a.MaNV) LIKE CONCAT(''%'',@iTextSearch,''%'') GROUP BY a.Id,a.HoLot,a.Ten,a.MaNV;
 SET @oTotalRow=@@ROWCOUNT;
 SELECT * FROM #ds ORDER BY HoTen,Id OFFSET (CASE WHEN @iPageIndex>0 THEN CONVERT(bigint,@iPageIndex)-1 ELSE 0 END)*@iRowsPerPage ROWS FETCH NEXT @iRowsPerPage ROWS ONLY;
END');
-- sp_duan_chiphiduan_getdataexport | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_duan_chiphiduan_getdataexport') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_DUAN_CHIPHIDUAN_GetDataExport
/* người tạo :thanglv */
 @iDuAnId uniqueidentifier,@iTuNgay date,@iDenNgay date
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @k uniqueidentifier=(SELECT TOP 1 Id FROM dbo.DUAN_KEHOACH_CHIPHI WHERE DuAnId=@iDuAnId AND IsDeleted=0 ORDER BY NgayDuyet DESC,PhienBan DESC,Id);
 SELECT * INTO #x FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI WHERE KeHoachId=@k AND (@iTuNgay IS NULL OR NgayChi>=@iTuNgay) AND (@iDenNgay IS NULL OR NgayChi<DATEADD(day,1,@iDenNgay));
 SELECT h.*,z.* INTO #ct FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET h OUTER APPLY(SELECT SUM(ThanhTienThucTe) tt,SUM(KhoiLuongDat) kl,MAX(TenNhomViec) nhom FROM #x WHERE DongKeHoachId=h.Id) z WHERE h.KeHoachId=@k AND h.IsDeleted=0;
 SELECT d.TenDuAn,d.MaDuAn,d.ChuDauTu,CONVERT(varchar(10),k.NgayDuyet,103) NgayDuyet,k.NguoiTao NguoiLap,CONCAT_WS('' '',a.HoLot,a.Ten) GiamDocDuAn,CONCAT(CONVERT(varchar(10),@iTuNgay,103),'' - '',CONVERT(varchar(10),@iDenNgay,103)) ThoiGianBaoCao,
 FORMAT(k.TongChiPhiKeHoach,''N0'',''vi-VN'') TongChiPhiKeHoach,FORMAT(s.tt,''N0'',''vi-VN'') TongChiPhiThucTe,FORMAT(k.TongChiPhiKeHoach-s.tt,''N0'',''vi-VN'') NganSachConLai,FORMAT(1.0*s.tt/NULLIF(k.TongChiPhiKeHoach,0),''P2'',''vi-VN'') TyLeSuDungChiPhi,FORMAT(s.ps,''N0'',''vi-VN'') ChiPhiPhatSinh,FORMAT(s.kl,''N2'',''vi-VN'') TongKhoiLuongHoanThanh,FORMAT((SELECT SUM(KhoiLuong) FROM #ct),''N2'',''vi-VN'') TongKhoiLuongKeHoach,
 (SELECT ROW_NUMBER() OVER(ORDER BY Id) STT,ISNULL(nhom,NoiDungChi) TenNhomViec,FORMAT(ThanhTien,''N0'',''vi-VN'') ChiPhiKeHoach,FORMAT(ISNULL(tt,0),''N0'',''vi-VN'') ChiPhiThucTe,FORMAT(ThanhTien-ISNULL(tt,0),''N0'',''vi-VN'') ChenhLech,FORMAT(KhoiLuong,''N2'',''vi-VN'') KhoiLuongKeHoach,FORMAT(ISNULL(kl,0),''N2'',''vi-VN'') KhoiLuongHoanThanh,FORMAT(1.0*tt/NULLIF(ThanhTien,0),''P2'',''vi-VN'') TyLeSuDung FROM #ct ORDER BY Id FOR JSON PATH) JsonBangChiTiet,
 (SELECT ROW_NUMBER() OVER(ORDER BY NgayChi,Id) STT,CONVERT(varchar(10),NgayChi,103) NgayChi,NoiDungChi,FORMAT(ThanhTienThucTe,''N0'',''vi-VN'') SoTien,GhiChu FROM #x WHERE DongKeHoachId IS NULL ORDER BY NgayChi,Id FOR JSON PATH) JsonKhoanChiPhatSinh
 FROM dbo.DUAN_QUANLYDUAN d JOIN dbo.DUAN_KEHOACH_CHIPHI k ON k.Id=@k AND k.DuAnId=d.Id LEFT JOIN dbo.TAIKHOAN a ON a.Id=d.NguoiChuTriId CROSS APPLY(SELECT ISNULL(SUM(ThanhTienThucTe),0) tt,ISNULL(SUM(IIF(DongKeHoachId IS NULL,ThanhTienThucTe,0)),0) ps,SUM(KhoiLuongDat) kl FROM #x) s WHERE d.IsDeleted=0;
END');
-- sp_hr_chitamung_generatefromnhansu | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_chitamung_generatefromnhansu') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_ChiTamUng_GenerateFromNhanSu
/* người tạo :thanglv */
 @iNam int,@iThang int,@iNguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 IF dbo.fn_HR_LUONG_KhoaChiTra(@iNam,@iThang)=1 THROW 51001,N''Kỳ đã khóa.'',1;
 INSERT dbo.HR_CHITAMUNG_NHANSU(Id,NhanSuId,Nam,Thang,SoTaiKhoan,TenDonViThuHuong,NganHangThuHuong,SoTien,NgayTao,NguoiTao,IsActived,IsDeleted)
 SELECT NEWID(),n.Id,@iNam,@iThang,n.SoTaiKhoan,COALESCE(n.ChuTaiKhoan,n.HoTen),n.NganHang,0,GETDATE(),@iNguoiThucHien,1,0 FROM dbo.THONGTINNHANSU n WHERE n.IsDeleted=0 AND n.IsActived=1 AND (n.NgayVaoCty IS NULL OR n.NgayVaoCty<=EOMONTH(DATEFROMPARTS(@iNam,@iThang,1))) AND NOT EXISTS(SELECT 1 FROM dbo.HR_CHITAMUNG_NHANSU WITH(UPDLOCK,HOLDLOCK) WHERE NhanSuId=n.Id AND Nam=@iNam AND Thang=@iThang AND IsDeleted=0);
 SELECT CAST(1 AS bit) Success,CONCAT(N''Đã thêm '',@@ROWCOUNT,N'' dòng.'') Message;
END');
-- sp_hr_generatethangcong | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_generatethangcong') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_GenerateThangCong
/* người tạo :thanglv */
 @TuNam int,@DenNam int,@ChinhSachNgayCongId uniqueidentifier,@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 IF @DenNam<@TuNam OR @DenNam>9998 THROW 51001,N''Năm không hợp lệ.'',1;
 SELECT TOP 1 * INTO #cs FROM dbo.HR_DM_CHINHSACH_NGAYCONG WHERE IsDeleted=0 AND IsActived=1 AND (@ChinhSachNgayCongId IS NULL OR Id=@ChinhSachNgayCongId) ORDER BY IsDefault DESC,NgayTao DESC,Id;
 IF @@ROWCOUNT=0 THROW 51001,N''Thiếu chính sách.'',1;
 ;WITH dates AS(SELECT DATEFROMPARTS(@TuNam,1,1) d UNION ALL SELECT DATEADD(day,1,d) FROM dates WHERE d<DATEFROMPARTS(@DenNam,12,31)),
 ds AS(SELECT YEAR(d) y,MONTH(d) m,d,w,CHOOSE(w,Thu2,Thu3,Thu4,Thu5,Thu6,Thu7,ChuNhat) v,l.t FROM dates CROSS JOIN #cs CROSS APPLY(VALUES(1+(DATEDIFF(day,''19000101'',d)%7+7)%7)) z(w) OUTER APPLY(SELECT MAX(LoaiNgay) t FROM dbo.HR_DM_NGAYNGHI_LE WHERE Ngay=d AND IsDeleted=0 AND IsActived=1) l),
 g AS(SELECT y,m,MIN(d) bd,MAX(d) kt,COUNT(*) cnt,SUM(IIF(w=6,1,0)) sb,SUM(IIF(w=7,1,0)) cn,SUM(v) lich,SUM(IIF(t=1,1,0)) le,SUM(IIF(t=2,1,0)) bu,SUM(IIF(t=3,1,0)) lb,SUM(CASE WHEN t=3 THEN 1 WHEN t IS NULL THEN v ELSE 0 END) chuan FROM ds GROUP BY y,m)
 INSERT dbo.HR_CAUHINH_THANGCONG(Id,Nam,Thang,TuNgay,DenNgay,ChinhSachNgayCongId,MaChinhSach,TenChinhSach,TongNgayTrongThang,SoNgayThuBay,SoNgayChuNhat,SoCongTheoLich,SoNgayNghiLe,SoNgayNghiBu,SoNgayLamBu,SoNgayCongChuan,IsKhoa,IsDeleted,NgayTao,NguoiTao)
 SELECT NEWID(),y,m,bd,kt,c.Id,c.MaChinhSach,c.TenChinhSach,cnt,sb,cn,lich,le,bu,lb,chuan,0,0,GETDATE(),@NguoiThucHien FROM g CROSS JOIN #cs c WHERE NOT EXISTS(SELECT 1 FROM dbo.HR_CAUHINH_THANGCONG WITH(UPDLOCK,HOLDLOCK) WHERE Nam=y AND Thang=m AND ChinhSachNgayCongId=c.Id AND IsDeleted=0) OPTION(MAXRECURSION 0);
 SELECT CAST(1 AS bit) Success,CONCAT(N''Đã thêm '',@@ROWCOUNT,N'' dòng.'') Message;
END');
-- sp_hr_nhansu_ngaylamviec_generateone | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_nhansu_ngaylamviec_generateone') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_NhanSu_NgayLamViec_GenerateOne
/* người tạo :thanglv */
 @NhanSuId uniqueidentifier,@Nam int,@Thang int,@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 IF @NhanSuId IS NULL THROW 51001,N''Thiếu nhân sự.'',1;
DECLARE @so decimal(9,2)=dbo.fn_HR_GetSoNgayCongChuan(@Nam,@Thang,NULL);
 IF @so IS NULL OR dbo.fn_HR_LUONG_KhoaChiTra(@Nam,@Thang)=1 THROW 51001,N''Thiếu lịch công hoặc kỳ đã khóa.'',1;
 INSERT dbo.HR_NHANSU_NGAYLAMVIEC_THANG(Id,NhanSuId,Nam,Thang,SoNgayLamViecQuyDinh,SoNgayLamViecNhanSu,SoNgayDieuChinh,SoGioTieuChuan,TrangThaiChot,IsKhoa,IsDeleted,NgayTao,NguoiTao)
 SELECT NEWID(),n.Id,@Nam,@Thang,@so,@so,0,@so*8,0,0,0,GETDATE(),@NguoiThucHien FROM dbo.THONGTINNHANSU n WHERE n.IsDeleted=0 AND n.IsActived=1 AND (@NhanSuId IS NULL OR n.Id=@NhanSuId) AND (n.NgayVaoCty IS NULL OR n.NgayVaoCty<=EOMONTH(DATEFROMPARTS(@Nam,@Thang,1))) AND NOT EXISTS(SELECT 1 FROM dbo.HR_NHANSU_NGAYLAMVIEC_THANG WITH(UPDLOCK,HOLDLOCK) WHERE NhanSuId=n.Id AND Nam=@Nam AND Thang=@Thang AND IsDeleted=0);
 SELECT CAST(1 AS bit) Success,CONCAT(N''Đã thêm '',@@ROWCOUNT,N'' dòng.'') Message;
END');
-- sp_hr_nhansu_ngaylamviec_generateall | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_nhansu_ngaylamviec_generateall') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_NhanSu_NgayLamViec_GenerateAll
/* người tạo :thanglv */
 @Nam int,@Thang int,@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @NhanSuId uniqueidentifier=NULL;
DECLARE @so decimal(9,2)=dbo.fn_HR_GetSoNgayCongChuan(@Nam,@Thang,NULL);
 IF @so IS NULL OR dbo.fn_HR_LUONG_KhoaChiTra(@Nam,@Thang)=1 THROW 51001,N''Thiếu lịch công hoặc kỳ đã khóa.'',1;
 INSERT dbo.HR_NHANSU_NGAYLAMVIEC_THANG(Id,NhanSuId,Nam,Thang,SoNgayLamViecQuyDinh,SoNgayLamViecNhanSu,SoNgayDieuChinh,SoGioTieuChuan,TrangThaiChot,IsKhoa,IsDeleted,NgayTao,NguoiTao)
 SELECT NEWID(),n.Id,@Nam,@Thang,@so,@so,0,@so*8,0,0,0,GETDATE(),@NguoiThucHien FROM dbo.THONGTINNHANSU n WHERE n.IsDeleted=0 AND n.IsActived=1 AND (@NhanSuId IS NULL OR n.Id=@NhanSuId) AND (n.NgayVaoCty IS NULL OR n.NgayVaoCty<=EOMONTH(DATEFROMPARTS(@Nam,@Thang,1))) AND NOT EXISTS(SELECT 1 FROM dbo.HR_NHANSU_NGAYLAMVIEC_THANG WITH(UPDLOCK,HOLDLOCK) WHERE NhanSuId=n.Id AND Nam=@Nam AND Thang=@Thang AND IsDeleted=0);
 SELECT CAST(1 AS bit) Success,CONCAT(N''Đã thêm '',@@ROWCOUNT,N'' dòng.'') Message;
END');
-- sp_hr_thangbangluong_vtvl_save | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_thangbangluong_vtvl_save') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_ThangBangLuong_VTVL_Save
/* người tạo :thanglv */
 @Id uniqueidentifier,@MaVTVL nvarchar(100),@TenVTVL nvarchar(250),@Bac1 decimal(18,4),@MucTangMoiBac decimal(18,4),@SoBacLuong int,@ThuTu int,@GhiChu nvarchar(max),@ChucVuIds nvarchar(max),@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 SET XACT_ABORT ON;
 IF ISNULL(@Bac1,0)<=0 OR ISNULL(@SoBacLuong,0) NOT BETWEEN 1 AND 100 OR @MucTangMoiBac<0 THROW 51001,N''Thang lương không hợp lệ.'',1;
 BEGIN TRAN;
 IF EXISTS(SELECT 1 FROM dbo.HR_DM_THANGBANG_LUONG_VTVL WITH(UPDLOCK,HOLDLOCK) WHERE MaVTVL=@MaVTVL AND IsDeleted=0 AND (@Id IS NULL OR Id<>@Id)) THROW 51001,N''Trùng mã vị trí.'',1;
 IF @Id IS NULL BEGIN
 SET @Id=NEWID();
 INSERT dbo.HR_DM_THANGBANG_LUONG_VTVL(Id,MaVTVL,TenVTVL,Bac1,MucTangMoiBac,SoBacLuong,ThuTu,GhiChu,IsActived,IsDeleted,NgayTao,NguoiTao) VALUES(@Id,@MaVTVL,@TenVTVL,@Bac1,@MucTangMoiBac,@SoBacLuong,@ThuTu,@GhiChu,1,0,GETDATE(),@NguoiThucHien);
 END ELSE BEGIN
 UPDATE dbo.HR_DM_THANGBANG_LUONG_VTVL SET MaVTVL=@MaVTVL,TenVTVL=@TenVTVL,Bac1=@Bac1,MucTangMoiBac=@MucTangMoiBac,SoBacLuong=@SoBacLuong,ThuTu=@ThuTu,GhiChu=@GhiChu,NgaySua=GETDATE(),NguoiSua=@NguoiThucHien WHERE Id=@Id AND IsDeleted=0;
 IF @@ROWCOUNT=0 THROW 51001,N''Không có vị trí.'',1;
 END;
 SELECT DISTINCT TRY_CONVERT(uniqueidentifier,value) Id INTO #cv FROM STRING_SPLIT(@ChucVuIds,'','') WHERE value<>'''';
 IF EXISTS(SELECT 1 FROM #cv c LEFT JOIN dbo.DM_CHUCVU v ON v.Id=c.Id AND v.IsDeleted=0 WHERE v.Id IS NULL OR v.ThangBangLuongVTVLId<>@Id) THROW 51001,N''Kiểm tra liên kết chức vụ.'',1;
 UPDATE v SET ThangBangLuongVTVLId=IIF(c.Id IS NULL,NULL,@Id) FROM dbo.DM_CHUCVU v LEFT JOIN #cv c ON c.Id=v.Id WHERE v.IsDeleted=0 AND (v.ThangBangLuongVTVLId=@Id OR c.Id IS NOT NULL);
 DECLARE @i int=1;
 WHILE @i<=@SoBacLuong BEGIN
 UPDATE dbo.HR_DM_THANGBANG_LUONG_BAC SET GiaTriBac=dbo.fn_HR_HeSoThang(@Bac1,@MucTangMoiBac,NULL,@i),IsActived=1 WHERE VTVLId=@Id AND ThuTuBac=@i AND IsDeleted=0;
 IF @@ROWCOUNT=0 INSERT dbo.HR_DM_THANGBANG_LUONG_BAC(Id,VTVLId,TenBac,ThuTuBac,GiaTriBac,IsActived,IsDeleted,NgayTao,NguoiTao) VALUES(NEWID(),@Id,CONCAT(N''Bậc '',@i),@i,dbo.fn_HR_HeSoThang(@Bac1,@MucTangMoiBac,NULL,@i),1,0,GETDATE(),@NguoiThucHien);
 SET @i+=1;
 END;
 UPDATE dbo.HR_DM_THANGBANG_LUONG_BAC SET IsActived=0 WHERE VTVLId=@Id AND ThuTuBac>@SoBacLuong AND IsDeleted=0;
 COMMIT;
 SELECT CAST(1 AS bit) Success,@Id Id,N''Đã lưu vị trí.'' Message;
END');
-- sp_hr_khoitaobacluongnhansu | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_khoitaobacluongnhansu') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_KhoiTaoBacLuongNhanSu
/* người tạo :thanglv */
 @NhanSuId uniqueidentifier,@TuNgay date,@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 SET XACT_ABORT ON;
 DECLARE @d date=@TuNgay;
 IF @d IS NULL OR dbo.fn_HR_LUONG_KhoaChiTra(YEAR(@d),MONTH(@d))=1 THROW 51001,N''Kiểm tra kỳ lương.'',1;
 BEGIN TRAN;
 SELECT n.Id ns,n.ChucVuId,n.PhongBanId,b.Id oldid,v.Id vid,v.SoNamXetNangBac years,ISNULL(b.TuDongTang,0) autoFlag,t.* INTO #bac
 FROM dbo.THONGTINNHANSU n JOIN dbo.DM_CHUCVU c ON c.Id=n.ChucVuId AND c.IsDeleted=0 JOIN dbo.HR_DM_THANGBANG_LUONG_VTVL v ON v.Id=c.ThangBangLuongVTVLId AND v.IsDeleted=0 AND v.IsActived=1
 OUTER APPLY(SELECT TOP 1 * FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN WHERE VTVLId=v.Id AND IsDeleted=0 AND TuNgay<=@d AND (DenNgay IS NULL OR DenNgay>=@d) ORDER BY TuNgay DESC,Id) p
 CROSS APPLY(VALUES(COALESCE(p.Bac1,v.Bac1),COALESCE(p.MucTangMoiBac,v.MucTangMoiBac),p.MucTangTuBac3,COALESCE(p.SoBacLuong,v.SoBacLuong))) sc(base,r,r3,cnt)
 LEFT JOIN dbo.HR_QUATRINH_BACLUONG b WITH(UPDLOCK,HOLDLOCK) ON b.NhanSuId=n.Id AND b.IsDeleted=0 AND b.IsActived=1 AND (b.DenNgay IS NULL OR b.DenNgay>=@d)
 CROSS APPLY(VALUES(1,sc.cnt,dbo.fn_HR_HeSoThang(sc.base,sc.r,sc.r3,1),N''Khởi tạo'')) t(bac,tong,hs,lydo)
 WHERE n.IsActived=1 AND n.IsDeleted=0 AND n.Id=@NhanSuId AND b.Id IS NULL AND t.hs>0 AND t.bac<=t.tong AND (b.Id IS NULL OR b.TuNgay<@d)
 AND NOT EXISTS(SELECT 1 FROM dbo.HR_QUATRINH_BACLUONG WITH(UPDLOCK,HOLDLOCK) WHERE NhanSuId=n.Id AND IsDeleted=0 );
 IF EXISTS(SELECT ns FROM #bac GROUP BY ns HAVING COUNT(*)>1) THROW 51001,N''Trùng kỳ lương.'',1;
 UPDATE b SET DenNgay=DATEADD(day,-1,@d),NgaySua=GETDATE(),NguoiSua=@NguoiThucHien FROM dbo.HR_QUATRINH_BACLUONG b JOIN #bac x ON x.oldid=b.Id;
 INSERT dbo.HR_QUATRINH_BACLUONG(Id,NhanSuId,TuNgay,BacLuong,HeSoLuong,BacSo,TongBac,LyDo,ThangBangLuongVTVLId,ChucVuId,PhongBanId,NgayDuKienTangBac,TuDongTang,IsActived,IsDeleted,NgayTao,NguoiTao)
 SELECT NEWID(),ns,@d,bac,hs,bac,tong,lydo,vid,ChucVuId,PhongBanId,IIF(years>0 AND bac<tong,DATEADD(year,years,@d),NULL),autoFlag,1,0,GETDATE(),@NguoiThucHien FROM #bac;
 DECLARE @cnt int=@@ROWCOUNT;
 COMMIT;
 SELECT CAST(IIF(@cnt>0,1,0) AS bit) Success,CONCAT(N''Số nhân sự cập nhật bậc lương: '',@cnt) Message;
END');
-- sp_hr_bacluong_duyetnangbac | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_bacluong_duyetnangbac') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_BacLuong_DuyetNangBac
/* người tạo :thanglv */
 @NhanSuId uniqueidentifier,@NgayApDung date,@BacSoMoi int,@TongBac int,@HeSoLuongMoi decimal(18,6),@LyDo nvarchar(max),@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 SET XACT_ABORT ON;
 DECLARE @d date=@NgayApDung;
 IF @d IS NULL OR dbo.fn_HR_LUONG_KhoaChiTra(YEAR(@d),MONTH(@d))=1 THROW 51001,N''Kiểm tra kỳ lương.'',1;
 BEGIN TRAN;
 SELECT n.Id ns,n.ChucVuId,n.PhongBanId,b.Id oldid,v.Id vid,v.SoNamXetNangBac years,ISNULL(b.TuDongTang,0) autoFlag,t.* INTO #bac
 FROM dbo.THONGTINNHANSU n JOIN dbo.DM_CHUCVU c ON c.Id=n.ChucVuId AND c.IsDeleted=0 JOIN dbo.HR_DM_THANGBANG_LUONG_VTVL v ON v.Id=c.ThangBangLuongVTVLId AND v.IsDeleted=0 AND v.IsActived=1
 OUTER APPLY(SELECT TOP 1 * FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN WHERE VTVLId=v.Id AND IsDeleted=0 AND TuNgay<=@d AND (DenNgay IS NULL OR DenNgay>=@d) ORDER BY TuNgay DESC,Id) p
 CROSS APPLY(VALUES(COALESCE(p.Bac1,v.Bac1),COALESCE(p.MucTangMoiBac,v.MucTangMoiBac),p.MucTangTuBac3,COALESCE(p.SoBacLuong,v.SoBacLuong))) sc(base,r,r3,cnt)
 LEFT JOIN dbo.HR_QUATRINH_BACLUONG b WITH(UPDLOCK,HOLDLOCK) ON b.NhanSuId=n.Id AND b.IsDeleted=0 AND b.IsActived=1 AND (b.DenNgay IS NULL OR b.DenNgay>=@d)
 CROSS APPLY(VALUES(@BacSoMoi,@TongBac,@HeSoLuongMoi,@LyDo)) t(bac,tong,hs,lydo)
 WHERE n.IsActived=1 AND n.IsDeleted=0 AND n.Id=@NhanSuId AND b.Id IS NOT NULL AND @BacSoMoi>b.BacSo AND @TongBac>=@BacSoMoi AND @HeSoLuongMoi>0 AND t.hs>0 AND t.bac<=t.tong AND (b.Id IS NULL OR b.TuNgay<@d)
 AND NOT EXISTS(SELECT 1 FROM dbo.HR_QUATRINH_BACLUONG WITH(UPDLOCK,HOLDLOCK) WHERE NhanSuId=n.Id AND IsDeleted=0 AND TuNgay>=@d);
 IF EXISTS(SELECT ns FROM #bac GROUP BY ns HAVING COUNT(*)>1) THROW 51001,N''Trùng kỳ lương.'',1;
 UPDATE b SET DenNgay=DATEADD(day,-1,@d),NgaySua=GETDATE(),NguoiSua=@NguoiThucHien FROM dbo.HR_QUATRINH_BACLUONG b JOIN #bac x ON x.oldid=b.Id;
 INSERT dbo.HR_QUATRINH_BACLUONG(Id,NhanSuId,TuNgay,BacLuong,HeSoLuong,BacSo,TongBac,LyDo,ThangBangLuongVTVLId,ChucVuId,PhongBanId,NgayDuKienTangBac,TuDongTang,IsActived,IsDeleted,NgayTao,NguoiTao)
 SELECT NEWID(),ns,@d,bac,hs,bac,tong,lydo,vid,ChucVuId,PhongBanId,IIF(years>0 AND bac<tong,DATEADD(year,years,@d),NULL),autoFlag,1,0,GETDATE(),@NguoiThucHien FROM #bac;
 DECLARE @cnt int=@@ROWCOUNT;
 COMMIT;
 SELECT CAST(IIF(@cnt>0,1,0) AS bit) Success,CONCAT(N''Số nhân sự cập nhật bậc lương: '',@cnt) Message;
END');
-- sp_hr_nangbacluongdinhky | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_nangbacluongdinhky') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_NangBacLuongDinhKy
/* người tạo :thanglv */
 @NhanSuId uniqueidentifier,@TuNgayMoi date,@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 SET XACT_ABORT ON;
 DECLARE @d date=@TuNgayMoi;
 IF @d IS NULL OR dbo.fn_HR_LUONG_KhoaChiTra(YEAR(@d),MONTH(@d))=1 THROW 51001,N''Kiểm tra kỳ lương.'',1;
 BEGIN TRAN;
 SELECT n.Id ns,n.ChucVuId,n.PhongBanId,b.Id oldid,v.Id vid,v.SoNamXetNangBac years,ISNULL(b.TuDongTang,0) autoFlag,t.* INTO #bac
 FROM dbo.THONGTINNHANSU n JOIN dbo.DM_CHUCVU c ON c.Id=n.ChucVuId AND c.IsDeleted=0 JOIN dbo.HR_DM_THANGBANG_LUONG_VTVL v ON v.Id=c.ThangBangLuongVTVLId AND v.IsDeleted=0 AND v.IsActived=1
 OUTER APPLY(SELECT TOP 1 * FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN WHERE VTVLId=v.Id AND IsDeleted=0 AND TuNgay<=@d AND (DenNgay IS NULL OR DenNgay>=@d) ORDER BY TuNgay DESC,Id) p
 CROSS APPLY(VALUES(COALESCE(p.Bac1,v.Bac1),COALESCE(p.MucTangMoiBac,v.MucTangMoiBac),p.MucTangTuBac3,COALESCE(p.SoBacLuong,v.SoBacLuong))) sc(base,r,r3,cnt)
 LEFT JOIN dbo.HR_QUATRINH_BACLUONG b WITH(UPDLOCK,HOLDLOCK) ON b.NhanSuId=n.Id AND b.IsDeleted=0 AND b.IsActived=1 AND (b.DenNgay IS NULL OR b.DenNgay>=@d)
 CROSS APPLY(VALUES(b.BacSo+1,sc.cnt,dbo.fn_HR_HeSoThang(sc.base,sc.r,sc.r3,b.BacSo+1),N''Nâng bậc định kỳ'')) t(bac,tong,hs,lydo)
 WHERE n.IsActived=1 AND n.IsDeleted=0 AND n.Id=@NhanSuId AND b.TuDongTang=1 AND b.NgayDuKienTangBac<=@d AND b.BacSo<b.TongBac AND t.hs>0 AND t.bac<=t.tong AND (b.Id IS NULL OR b.TuNgay<@d)
 AND NOT EXISTS(SELECT 1 FROM dbo.HR_QUATRINH_BACLUONG WITH(UPDLOCK,HOLDLOCK) WHERE NhanSuId=n.Id AND IsDeleted=0 AND TuNgay>=@d);
 IF EXISTS(SELECT ns FROM #bac GROUP BY ns HAVING COUNT(*)>1) THROW 51001,N''Trùng kỳ lương.'',1;
 UPDATE b SET DenNgay=DATEADD(day,-1,@d),NgaySua=GETDATE(),NguoiSua=@NguoiThucHien FROM dbo.HR_QUATRINH_BACLUONG b JOIN #bac x ON x.oldid=b.Id;
 INSERT dbo.HR_QUATRINH_BACLUONG(Id,NhanSuId,TuNgay,BacLuong,HeSoLuong,BacSo,TongBac,LyDo,ThangBangLuongVTVLId,ChucVuId,PhongBanId,NgayDuKienTangBac,TuDongTang,IsActived,IsDeleted,NgayTao,NguoiTao)
 SELECT NEWID(),ns,@d,bac,hs,bac,tong,lydo,vid,ChucVuId,PhongBanId,IIF(years>0 AND bac<tong,DATEADD(year,years,@d),NULL),autoFlag,1,0,GETDATE(),@NguoiThucHien FROM #bac;
 DECLARE @cnt int=@@ROWCOUNT;
 COMMIT;
 SELECT CAST(IIF(@cnt>0,1,0) AS bit) Success,CONCAT(N''Số nhân sự cập nhật bậc lương: '',@cnt) Message;
END');
-- sp_hr_nangbacluongdinhky_all | GAP_LOCAL - service / model
IF OBJECT_ID('dbo.sp_hr_nangbacluongdinhky_all') IS NULL EXEC(N'CREATE PROCEDURE dbo.sp_HR_NangBacLuongDinhKy_All
/* người tạo :thanglv */
 @TuNgayMoi date,@NguoiThucHien nvarchar(256)
AS
BEGIN
 SET NOCOUNT ON;
 SET XACT_ABORT ON;
 DECLARE @d date=@TuNgayMoi;
 IF @d IS NULL OR dbo.fn_HR_LUONG_KhoaChiTra(YEAR(@d),MONTH(@d))=1 THROW 51001,N''Kiểm tra kỳ lương.'',1;
 BEGIN TRAN;
 SELECT n.Id ns,n.ChucVuId,n.PhongBanId,b.Id oldid,v.Id vid,v.SoNamXetNangBac years,ISNULL(b.TuDongTang,0) autoFlag,t.* INTO #bac
 FROM dbo.THONGTINNHANSU n JOIN dbo.DM_CHUCVU c ON c.Id=n.ChucVuId AND c.IsDeleted=0 JOIN dbo.HR_DM_THANGBANG_LUONG_VTVL v ON v.Id=c.ThangBangLuongVTVLId AND v.IsDeleted=0 AND v.IsActived=1
 OUTER APPLY(SELECT TOP 1 * FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN WHERE VTVLId=v.Id AND IsDeleted=0 AND TuNgay<=@d AND (DenNgay IS NULL OR DenNgay>=@d) ORDER BY TuNgay DESC,Id) p
 CROSS APPLY(VALUES(COALESCE(p.Bac1,v.Bac1),COALESCE(p.MucTangMoiBac,v.MucTangMoiBac),p.MucTangTuBac3,COALESCE(p.SoBacLuong,v.SoBacLuong))) sc(base,r,r3,cnt)
 LEFT JOIN dbo.HR_QUATRINH_BACLUONG b WITH(UPDLOCK,HOLDLOCK) ON b.NhanSuId=n.Id AND b.IsDeleted=0 AND b.IsActived=1 AND (b.DenNgay IS NULL OR b.DenNgay>=@d)
 CROSS APPLY(VALUES(b.BacSo+1,sc.cnt,dbo.fn_HR_HeSoThang(sc.base,sc.r,sc.r3,b.BacSo+1),N''Nâng bậc định kỳ'')) t(bac,tong,hs,lydo)
 WHERE n.IsActived=1 AND n.IsDeleted=0 AND 1=1 AND b.TuDongTang=1 AND b.NgayDuKienTangBac<=@d AND b.BacSo<b.TongBac AND t.hs>0 AND t.bac<=t.tong AND (b.Id IS NULL OR b.TuNgay<@d)
 AND NOT EXISTS(SELECT 1 FROM dbo.HR_QUATRINH_BACLUONG WITH(UPDLOCK,HOLDLOCK) WHERE NhanSuId=n.Id AND IsDeleted=0 AND TuNgay>=@d);
 IF EXISTS(SELECT ns FROM #bac GROUP BY ns HAVING COUNT(*)>1) THROW 51001,N''Trùng kỳ lương.'',1;
 UPDATE b SET DenNgay=DATEADD(day,-1,@d),NgaySua=GETDATE(),NguoiSua=@NguoiThucHien FROM dbo.HR_QUATRINH_BACLUONG b JOIN #bac x ON x.oldid=b.Id;
 INSERT dbo.HR_QUATRINH_BACLUONG(Id,NhanSuId,TuNgay,BacLuong,HeSoLuong,BacSo,TongBac,LyDo,ThangBangLuongVTVLId,ChucVuId,PhongBanId,NgayDuKienTangBac,TuDongTang,IsActived,IsDeleted,NgayTao,NguoiTao)
 SELECT NEWID(),ns,@d,bac,hs,bac,tong,lydo,vid,ChucVuId,PhongBanId,IIF(years>0 AND bac<tong,DATEADD(year,years,@d),NULL),autoFlag,1,0,GETDATE(),@NguoiThucHien FROM #bac;
 DECLARE @cnt int=@@ROWCOUNT;
 COMMIT;
 SELECT CAST(IIF(@cnt>0,1,0) AS bit) Success,CONCAT(N''Số nhân sự cập nhật bậc lương: '',@cnt) Message;
END');
COMMIT;
END TRY
BEGIN CATCH
 IF @@TRANCOUNT>0 ROLLBACK;
 THROW;
END CATCH;