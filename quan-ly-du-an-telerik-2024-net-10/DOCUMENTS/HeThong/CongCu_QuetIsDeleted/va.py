# sinh ban va tu dinh nghia DANG SONG cua tung CSDL
import sys,re,os
from q import *
ND="N"
XC="EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cvx WHERE cvx.Id = %s.CongViecId AND ISNULL(cvx.IsDeleted, 0) = 0)"
DNTT=(r"(ctdn\.QuanLyDeNghiThanhToanId\s*=\s*dn\.Id)(?!\s+AND\s+ctdn\.IsDeleted)", r"\1 AND ISNULL(ctdn.IsDeleted, 0) = 0",1)
LOIEX=lambda a:(r"(WHERE\s+%s\.CongViecId = C\.Id(?:\s+AND|\s+AND))(\s*ISNULL\(%s\.TrangThaiId, 0\) <> 6)"%(a,a), r"\1 ISNULL(%s.IsDeleted, 0) = 0 AND\2"%a,1)
def giocv(a,so=1): # them dieu kien cong viec con song ngay sau ISNULL(a.IsDeleted,0)=0 … SoGioCong
    return a
B={
'sp_DUAN_Timeline_GroupNgay_ByDuAn':[(r"(RefId      = CT\.Id\s+FROM dbo\.DUAN_QUANLYCONGVIEC_CHITIET CT)",r"\1\n        WHERE ISNULL(CT.IsDeleted, 0) = 0",1)],
'sp_DUAN_QUANLYDUAN_GetList_Folder':[(r"(WHERE\s+)(\(\s+ISNULL\(@iTextSearch)",r"\1ISNULL(DA.IsDeleted, 0) = 0 AND\n       \2",1)],
'sp_DUAN_QUANLYCONGVIEC_CHITIET_GetListPaging':[(r"where isnull\(cv\.IsDeleted,0\) <> 1",r"where isnull(cv.IsDeleted,0) <> 1 AND ISNULL(CT.IsDeleted, 0) = 0",1)],
'sp_DUAN_QUANLYCONGVIEC_CHITIET_GetPaging_Duyet':[(r"(WHERE l\.ChiTietCongViecId = ct\.Id)",r"\1 AND ISNULL(l.IsDeleted, 0) = 0",1)],
'sp_DUAN_DuAn_Theo_Buoc':[(r"(LEFT JOIN dbo\.DUAN_QUANLYCONGVIEC CV ON CV\.DuAnId = DA\.Id)(?!\s+AND)",r"\1 AND ISNULL(CV.IsDeleted, 0) = 0",1),(r"(ISNULL\(CVHT\.TrangThaiId, 0\) = 6)",r"\1 AND ISNULL(CVHT.IsDeleted, 0) = 0",1),(r"(WHERE NguoiThucHienId IS NOT NULL)",r"\1 AND ISNULL(IsDeleted, 0) = 0",1)],
'sp_DUAN_REMINDER_DASHBOARD_ADVANCED':[LOIEX('X')],
'sp_DUAN_REMINDER_TOPBAR':[LOIEX('L')],
'sp_DUAN_REMINDER_CHART_SUMMARY':[LOIEX('L')],
'sp_DUAN_REMINDER_LEADER_WIDGETS':[LOIEX('L')],
'sp_GetTaiKhoanNguoiThucHienFromDuAn':[(r"(\(@iDuAnId IS NULL OR cv\.DuAnId = @iDuAnId\))",r"\1\n        AND ISNULL(cv.IsDeleted, 0) = 0",1)],
'sp_GetTaiKhoanNguoiKiemTraFromDuAn':[(r"(\(@iDuAnId IS NULL OR cv\.DuAnId = @iDuAnId\))",r"\1\n        AND ISNULL(cv.IsDeleted, 0) = 0",1)],
'sp_GetTaiKhoanAssignToFromDuAn':[(r"(\(@iDuAnId IS NULL OR cv\.DuAnId = @iDuAnId\))",r"\1\n        AND ISNULL(cv.IsDeleted, 0) = 0",1)],
'sp_QCV_MoveStatusLoi':[(r"(WHERE (L[23])\.CongViecId = C\.Id)",r"\1 AND ISNULL(\2.IsDeleted, 0) = 0",2)],
'sp_DUAN_QUANLYCONGVIEC_LOI_thongke_GetListPaging':[(r"(where CVL\.IsDeleted = 0)",r"\1 AND ISNULL(CT.IsDeleted, 0) = 0 AND ISNULL(CV.IsDeleted, 0) = 0",1)],
'sp_DUAN_QUANLYCONGVIEC_LOI_test_thongke_GetListPaging':[(r"(where CVL\.IsDeleted = 0)",r"\1 AND ISNULL(CT.IsDeleted, 0) = 0 AND ISNULL(CV.IsDeleted, 0) = 0",1)],
'sp_DUAN_BaoCaoNhanh':[(r"(WHERE c\.DuAnId = d\.Id AND b\.IsDeleted = 0)( AND b\.Nhap = 0 AND b\.Loai IN \('TIENDO', 'HOANTHANH'\) AND b\.NgayTao >= @Monday)",r"\1 AND ISNULL(c.IsDeleted, 0) = 0\2",1)],
'sp_DUAN_QUANLYCONGVIEC_GetTreeLuanChuyen_DuAn':[(r"(LEFT JOIN DUAN_QUANLYCONGVIEC CV ON CV\.DuAnId=B\.DuAnId)",r"\1 AND ISNULL(CV.IsDeleted, 0) = 0",1),
   (r"(LEFT JOIN TaiKhoan TK2 ON TK2\.Id=CV\.AssignTo\s+WHERE CV\.DuAnId=@iDuAnId)",r"\1 AND ISNULL(CV.IsDeleted, 0) = 0",1),
   (r"(SELECT Id FROM DUAN_QUANLYCONGVIEC WHERE DuAnId=@iDuAnId)",r"\1 AND ISNULL(IsDeleted, 0) = 0",1),
   (r"(JOIN DUAN_QUANLYCONGVIEC CV ON CV\.Id=CT\.CongViecId\s+WHERE CV\.DuAnId=@iDuAnId)",r"\1 AND ISNULL(CV.IsDeleted, 0) = 0 AND ISNULL(CT.IsDeleted, 0) = 0",1),
   (r"(FROM DUAN_QUANLYCONGVIEC_LOI L)(?=\s+----)",r"\1\nWHERE ISNULL(L.IsDeleted, 0) = 0",2)],
}
A1={
'fn_DUAN_QUANLYDUAN_GetListPaging':[DNTT],'sp_DUAN_QUANLYDUAN_GetListPagingLapKeHoach':[DNTT],
'sp_ThongKe_SoGioCongTheoDuAn':[(r"(ON CT\.CongViecId = CV\.Id)",r"\1 AND ISNULL(CT.IsDeleted, 0) = 0",1),(r"(ON CVL\.ChiTietCongViecId = CT\.Id)",r"\1 AND ISNULL(CVL.IsDeleted, 0) = 0",1)],
'sp_BangChamCongTheoGio_ChiTiet':[(r"(ON cc\.NhanVienId = tk\.Id)",r"\1 AND ISNULL(cc.IsDeleted, 0) = 0",1)],
'sp_HR_NHANSU_Luong':[(r"(WHERE b\.NhanSuId = @Ns)( AND ISNULL\(b\.LuongTinhLuong, 0\) > 0 ORDER BY)",r"\1 AND ISNULL(b.IsDeleted, 0) = 0\2",1)],
'sp_HR_LuongKhoan_Save':[(r"(SELECT TOP 1 @CurrentId = Id\s+FROM dbo\.HR_LUONGKHOAN_THANG\s+WHERE NhanSuId = @NhanSuId\s+AND Nam = @Nam\s+AND Thang = @Thang)(;)",r"\1\n      AND ISNULL(IsDeleted, 0) = 0\2",1)],
}
CC=lambda a:XC%a
A2={
'sp_HR_HieuSuat':[(r"(WHERE ct\.NguoiTao = @user AND ct\.NgayHoanThanh >= @tuNgay AND ct\.NgayHoanThanh < @denEx AND ISNULL\(ct\.IsDeleted, 0\) = 0)",r"\1 AND ISNULL(c.IsDeleted, 0) = 0",1),
   (r"(WHERE ct\.NguoiTao = @user AND ISNULL\(ct\.IsDeleted, 0\) = 0)( AND ct\.NgayTao >= @tuNgay)",r"\1 AND "+CC('ct')+r"\2",1)],
'sp_HR_HieuSuat_GuiNhac':[(r"(ct\.NgayHoanThanh < @ngay AND ISNULL\(ct\.IsDeleted, 0\) = 0)",r"\1 AND "+CC('ct'),1)],
'sp_QCV_BanTin_Sang':[(r"(WHERE ISNULL\(c\.IsDeleted, 0\) = 0)( AND c\.NguoiTao = t\.UserName AND c\.NgayHoanThanh >= @DauTuan)",r"\1 AND "+CC('c')+r"\2",1)],
'sp_VB_SoanBaoCao':[(r"(JOIN #ng n ON n\.UserName = c\.NguoiTao\s+WHERE ISNULL\(c\.IsDeleted, 0\) = 0)",r"\1 AND "+CC('c'),1)],
'sp_QCV_TinhTrangPhongBan':[(r"(WHERE ISNULL\(ct\.IsDeleted, 0\) = 0)( AND ISNULL\(ct\.SoGioCong, 0\) > 0 AND ct\.NgayHoanThanh >= @Tu)",r"\1 AND "+CC('ct')+r"\2",1)],
'sp_QCV_TomTatTuan':[(r"(FROM dbo\.DUAN_QUANLYCONGVIEC_CHITIET)(\s+WHERE NguoiTao = @u AND ISNULL\(IsDeleted, 0\) = 0)",r"\1 cx\2 AND "+CC('cx'),1),
   (r"(WHERE c\.NguoiTao = t\.UserName AND ISNULL\(c\.IsDeleted, 0\) = 0)(\s+AND c\.NgayHoanThanh >= @DauTuan)",r"\1 AND "+CC('c')+r"\2",1),
   (r"(JOIN #ng n ON n\.UserName = c\.NguoiTao\s+WHERE ISNULL\(c\.IsDeleted, 0\) = 0)",r"\1 AND "+CC('c'),1)],
'sp_QCV_ConLai':[(r"(WHERE ISNULL\(c\.IsDeleted, 0\) = 0)( AND c\.NgayHoanThanh >= @DauTuan AND c\.NgayHoanThanh < DATEADD\(DAY, 1, @CuoiTuan\)\s+AND c\.NguoiTao IN)",r"\1 AND "+CC('c')+r"\2",1)],
'sp_QCV_DuBao':[(r"(WHERE ISNULL\(c\.IsDeleted, 0\) = 0)( AND c\.NgayHoanThanh >= DATEADD\(WEEK, -(?:16|8), @DauTuan\))",r"\1 AND ISNULL(v.IsDeleted, 0) = 0\2",2)],
'sp_AI_CongViec':[(r"(WHERE ISNULL\(c\.IsDeleted, 0\) = 0)( AND (?:c\.NguoiTao = @u AND )?c\.NgayHoanThanh >= (?:@Tu|@Tu2|@Tuan|DATEADD\(DAY, -7, @DauTuanH\))\s)",r"\1 AND "+CC('c')+r"\2",4)],
'sp_ThongKe_BaoCaoCongViecCaNhan':[(r"(JOIN DUAN_QUANLYCONGVIEC_CHITIET CT ON CT\.Id = CVL\.ChiTietCongViecId)(\s+JOIN DUAN_QUANLYCONGVIEC CV ON CV\.Id = CVL\.CongViecId)(\s+AND \(@iTaiKhoanDangNhap)",r"\1 AND ISNULL(CT.IsDeleted, 0) = 0\2 AND ISNULL(CV.IsDeleted, 0) = 0\3",1)],
'sp_QCV_DongGopThem':[(r"(WHERE ISNULL\(ct\.IsDeleted, 0\) = 0)( AND ISNULL\(ct\.SoGioCong, 0\) > 0 AND ct\.NgayHoanThanh >= @Tu)",r"\1 AND ISNULL(c.IsDeleted, 0) = 0\2",1)],
'sp_DUAN_CongViecMau':[(r"(ct\.CongViecId = c\.Id AND )ct\.IsDeleted = 0",r"\1ISNULL(ct.IsDeleted, 0) = 0",1)],
'sp_DUAN_CongViecMau_GanMa':[(r"(x\.CongViecId = c\.Id AND )x\.IsDeleted = 0",r"\1ISNULL(x.IsDeleted, 0) = 0",1)],
'sp_QCV_XL_ThemChiTiet':[(r"(WHERE CongViecId = @iCongViecId AND TrangThaiId = 6)(\);)",r"\1 AND ISNULL(IsDeleted, 0) = 0\2",1),(r"(c\.CongViecId = @iCongViecId AND c\.TrangThaiId = 6)( WHERE ISNULL\(l\.IsDeleted)",r"\1 AND ISNULL(c.IsDeleted, 0) = 0\2",1)],
'sp_DUAN_QUANLYCONGVIEC_GetList_PhanViec_ChuDauTu':[(r"(ON CVC\.CongViecId = CV\.Id)",r"\1 AND ISNULL(CVC.IsDeleted, 0) = 0",1),(r"(ON CVCT\.CongViecId = CV\.Id)",r"\1 AND ISNULL(CVCT.IsDeleted, 0) = 0",1)],
'sp_DUAN_QUANLYCONGVIEC_GetList_PhanViec_Paging_FromChuDauTu':[(r"(ON CVC\.CongViecId = CV\.Id)",r"\1 AND ISNULL(CVC.IsDeleted, 0) = 0",1)],
}
for n in ('CaNhan','Phong','DonVi','DuAn','QLDA','CongTy'):
    A2['sp_QCV_TongQuan_'+n]=[(r"(ISNULL\(ct\.IsDeleted, 0\) = 0)( AND ct\.SoGioCong > 0 AND ISNULL\(ct\.DuyetGio, 0\) <> 2 AND NOT EXISTS)",r"\1 AND "+CC('ct')+r"\2",2 if n in ('DuAn','CaNhan') else 1)]
for n in ('sp_DUAN_DuAn_Theo_Buoc','sp_DUAN_QUANLYCONGVIEC_GetTreeLuanChuyen_DuAn'): A2[n]=B.pop(n)
B.pop('sp_DUAN_REMINDER_LEADER_WIDGETS')
NHOM={'B':B,'A1':A1,'A2':A2}
def song(c,n):
    c.execute("select m.definition,m.uses_ansi_nulls,m.uses_quoted_identifier from sys.sql_modules m where m.object_id=object_id(%s)",('dbo.'+n,)); return c.fetchone()
def alter(s):
    r,k=re.subn(r"\bCREATE(?:\s+OR\s+ALTER)?(\s+)(PROCEDURE|PROC|FUNCTION|VIEW)\b",r"CREATE OR ALTER \2",s,count=1,flags=re.I); assert k; return r
def go(x,q,s): return f"SET ANSI_NULLS {'ON' if x else 'OFF'}\nGO\nSET QUOTED_IDENTIFIER {'ON' if q else 'OFF'}\nGO\n"+s.replace('\r\n','\n').rstrip()+"\nGO\n"
def chot(ten,bam):   # dung neu sai CSDL hoac thu tuc da bi sua sau khi sinh ban va
    ds=',\n'.join(f"(N'{n}','{h}')" for n,h in bam)
    return f'''SET NOEXEC OFF
GO
DECLARE @sai nvarchar(max) = (SELECT STRING_AGG(CAST(x.Ten AS nvarchar(max)), N', ') FROM (VALUES
{ds}) x(Ten, Bam) LEFT JOIN sys.sql_modules m ON m.object_id = OBJECT_ID(N'dbo.' + x.Ten)
  WHERE m.object_id IS NULL OR CONVERT(varchar(64), HASHBYTES('SHA2_256', m.definition), 2) <> x.Bam);
IF DB_NAME() <> N'{dict(PROD=PROD,DEV=DEV)[ten]}' SET @sai = N'SAI CSDL ' + DB_NAME();
IF @sai IS NOT NULL BEGIN RAISERROR(N'DỪNG, không vá gì — sinh lại bản vá bằng va.py. Đã đổi: %s', 10, 1, @sai) WITH NOWAIT; SET NOEXEC ON; END
GO
'''
if __name__=='__main__':
    ten,nh,out=sys.argv[1:4]; DB={'PROD':PROD,'DEV':DEV}[ten]; k=ket(DB);c=k.cursor(); os.makedirs(out,exist_ok=True)
    moi=[];cu=[];bad=0;bam=[]
    for n,ds in NHOM[nh].items():
        r=song(c,n)
        if not r: print('THIEU',n);bad+=1;continue
        s=r[0]; t=s
        for a,b,so in ds:
            t,kq=re.subn(a,b,t,flags=re.I)
            if kq!=so: print('LECH',n,a[:60],kq,'/',so);bad+=1
        c.execute("select convert(varchar(64),hashbytes('SHA2_256',definition),2) from sys.sql_modules where object_id=object_id(%s)",('dbo.'+n,)); bam.append((n,c.fetchone()[0]))
        moi.append(go(r[1],r[2],alter(t)));cu.append(go(r[1],r[2],alter(s)))
    print(ten,nh,len(moi),'doi tuong, loi',bad)
    if not bad:
        open(f'{out}/{nh}_{ten}.sql','w').write(f"/* Rà soát IsDeleted 16/12/2026 — nhóm {nh}, sinh từ định nghĩa đang sống trên {ten}. Chỉ chạy trên {ten}. Phục hồi: {nh}_{ten}_phuchoi.sql */\nGO\n"+chot(ten,bam)+''.join(moi)+'SET NOEXEC OFF\nGO\n')
        open(f'{out}/{nh}_{ten}_phuchoi.sql','w').write(f"/* PHỤC HỒI nhóm {nh} trên {ten} (định nghĩa trước khi vá, 16/12/2026) */\nGO\n"+''.join(cu))
