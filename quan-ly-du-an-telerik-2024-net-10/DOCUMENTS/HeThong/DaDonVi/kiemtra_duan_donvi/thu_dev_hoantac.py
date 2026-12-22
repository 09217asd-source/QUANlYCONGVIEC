from q import ket,DB
k=ket(DB['D']);c=k.cursor()
def x(s,a=None,r=True):
    c.execute(s,a) if a else c.execute(s)
    o=[]
    while True:
        if c.description: o+=c.fetchall()
        if not c.nextset(): break
    return o
O2='2F0EB54E-3FE2-4AD7-A6C8-9F35D4A1A55B';DND='DA90BCED-D5BB-4B69-BDE7-0CBE4F1FF00C'
def ctx(u):
    x("EXEC sp_set_session_context N'UserId',NULL")
    if u: x("DECLARE @i uniqueidentifier=(SELECT Id FROM TAIKHOAN WHERE UserName=%s AND ISNULL(IsDeleted,0)=0); IF @i IS NULL THROW 50001,'x',1; EXEC sp_set_session_context N'UserId',@i",(u,))
A=x("""SELECT TOP 1 CAST(d.Id AS varchar(36)),d.MaDuAn FROM DUAN_QUANLYDUAN d WHERE ISNULL(d.IsDeleted,0)=0 ORDER BY (SELECT COUNT(*) FROM DUAN_QUANLYCONGVIEC_LOI l JOIN DUAN_QUANLYCONGVIEC v ON v.Id=l.CongViecId WHERE v.DuAnId=d.Id) DESC""")[0];print(A)
for u,d in (('anlv1',O2),('anlv2',O2),('tdn',DND),('annv1',DND)):
    x("UPDATE TAIKHOAN SET DonViId=DonViId WHERE 1=0; UPDATE m SET DonViId=%s FROM TAIKHOAN_DONVI m JOIN TAIKHOAN t ON t.Id=m.TaiKhoanId WHERE t.UserName=%s",(d,u))
x("UPDATE DUAN_QUANLYDUAN SET DonViId=%s, NguoiChuTriId=(SELECT Id FROM TAIKHOAN WHERE UserName='anlv2') WHERE Id=%s",(O2,A[0]))
x("UPDATE DUAN_QUANLYCONGVIEC SET DonViId=%s,NguoiThucHienId=(SELECT Id FROM TAIKHOAN WHERE UserName='anlv2'),NguoiKiemTraId=NULL WHERE DuAnId=%s",(O2,A[0]))
x("DELETE DUAN_QUANLYDUAN_PHANCONGNHANSU WHERE DuAnId=%s; DELETE CL_DUAN_CC_CHINH WHERE DuAnId=%s; UPDATE CL_CHAMNHANH_QUANLY SET TrangThai=0 WHERE DuAnId=%s",(A[0],A[0],A[0]))
x("INSERT DUAN_CANHBAO SELECT TOP 0 * FROM DUAN_CANHBAO") if False else None
x("UPDATE TOP (3) DUAN_CANHBAO SET DuAnId=%s",(A[0],)); x("UPDATE TOP (5) HR_HOSO_CCCD SET DuAnId=%s",(A[0],)); x("UPDATE DUAN_KEHOACH_CHIPHI SET DonViId=%s WHERE DuAnId=%s",(O2,A[0]))
V=x("SELECT TOP 1 CAST(v.Id AS varchar(36)) FROM DUAN_QUANLYCONGVIEC v WHERE DuAnId=%s AND EXISTS(SELECT 1 FROM DUAN_QUANLYCONGVIEC_CHITIET t WHERE t.CongViecId=v.Id AND ISNULL(t.IsDeleted,0)=0)",(A[0],))[0][0]
def dem(u):
    ctx(u); o={}
    for n,q in {'duan':"SELECT COUNT(*) FROM DUAN_QUANLYDUAN WHERE Id='%s'"%A[0],'viec':"SELECT COUNT(*) FROM DUAN_QUANLYCONGVIEC WHERE DuAnId='%s'"%A[0],
      'canhbao':"SELECT COUNT(*) FROM DUAN_CANHBAO WHERE DuAnId='%s'"%A[0],'cccd':"SELECT COUNT(*) FROM HR_HOSO_CCCD WHERE DuAnId='%s'"%A[0],'khoan':"SELECT COUNT(*) FROM DUAN_KHOAN_LOAI WHERE DuAnId='%s'"%A[0],
      'loi':"SELECT COUNT(*) FROM DUAN_QUANLYCONGVIEC_LOI",'tep':"SELECT COUNT(*) FROM DUAN_QUANLYCONGVIEC_TEPDINHKEM",'khct':"SELECT COUNT(*) FROM DUAN_KEHOACH_CHIPHI_CHITIET"}.items(): o[n]=x(q)[0][0]
    o['gio theo ma']=len(x("EXEC sp_QCVPRO_GetChiTietByCongViec %s",(V,)));o['gio2']=len(x("DECLARE @t bigint; EXEC sp_DUAN_QUANLYCONGVIEC_GetList_ChiTiet %s,0,50,@t OUTPUT",(V,)))
    print(u,o); ctx(None)
for u in (None,'admin','sontc','anlv1','tdn'): dem(u)
x("INSERT DUAN_QUANLYDUAN_PHANCONGNHANSU(Id,DuAnId,NhanSuId,IsDeleted,IsActived,NgayTao,NguoiTao,NgaySua,NguoiSua) SELECT NEWID(),%s,Id,0,1,GETDATE(),'thu',GETDATE(),'thu' FROM TAIKHOAN WHERE UserName='tdn'",(A[0],))
print('tdn duoc phan cong cheo:');dem('tdn')

print('admin chuyen sang O2:')
x("UPDATE m SET IsDangChon=CASE WHEN m.DonViId=%s THEN 1 ELSE 0 END,IsActived=1 FROM TAIKHOAN_DONVI m JOIN TAIKHOAN t ON t.Id=m.TaiKhoanId WHERE t.UserName='ceo'",(O2,))
print(x("SELECT CAST(m.DonViId AS varchar(36)),m.IsDangChon,m.IsXemTatCa FROM TAIKHOAN_DONVI m JOIN TAIKHOAN t ON t.Id=m.TaiKhoanId WHERE t.UserName='ceo' AND IsDangChon=1"))
dem('ceo')
ctx('ceo');print('ceo o O2 tong du an',x("SELECT COUNT(*) FROM DUAN_QUANLYDUAN")[0]);ctx(None)
ctx('admin');print('admin o HINOVA tong du an',x("SELECT COUNT(*) FROM DUAN_QUANLYDUAN")[0]);ctx(None)
x("UPDATE DUAN_QUANLYDUAN SET NguoiChuTriId=(SELECT TOP 1 Id FROM TAIKHOAN WHERE NhanSuId IS NOT NULL AND IsDeleted=0 AND UserName<>'ceo' AND EXISTS(SELECT 1 FROM THONGTINNHANSU n WHERE n.Id=NhanSuId)) WHERE DonViId<>%s",(O2,))
q="SELECT COUNT(*) FROM CL_CHAMNHANH_QUANLY WHERE NguoiCap=N'he-thong:chutri' AND TrangThai=1"
x("EXEC sp_CL_CHAMNHANH_DongBoChuTri");a=x(q)[0][0]
ctx('tdn');x("EXEC sp_CL_CHAMNHANH_DongBoChuTri");print('chu tri truoc/sau khi nguoi DND chay',a,x(q)[0][0],'con TinhToan?',x("SELECT CAST(SESSION_CONTEXT(N'TinhToan') AS int)"));
ctx(None)
k.rollback()
