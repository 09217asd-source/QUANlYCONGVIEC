from sosanh import *
ten=sys.argv[1]; k,c=mo(ten); print('==',ten)
def q1(s): c.execute(s); r=c.fetchone(); return r[0] if r else None
q=lambda s:"'"+str(s)+"'"
ceo=q1("select cast(Id as varchar(36)) from TAIKHOAN where UserName='ceo'")
da=q1("select top 1 cast(cv.DuAnId as varchar(36)) from DUAN_QUANLYCONGVIEC cv join DUAN_QUANLYDUAN d on d.Id=cv.DuAnId and d.IsDeleted=0 join DUAN_QUANLYCONGVIEC_CHITIET ct on ct.CongViecId=cv.Id and ct.IsDeleted=1 group by cv.DuAnId order by count(*) desc")
dax=q1("select top 1 cast(DuAnId as varchar(36)) from DUAN_QUANLYCONGVIEC where IsDeleted=1 and DuAnId in (select Id from DUAN_QUANLYDUAN where IsDeleted=0) group by DuAnId order by count(*) desc")
cvl=q1("select top 1 cast(l.CongViecId as varchar(36)) from DUAN_QUANLYCONGVIEC_LOI l join DUAN_QUANLYCONGVIEC c on c.Id=l.CongViecId and c.IsDeleted=0 where l.IsDeleted=1")
Z='0'
R={
'sp_DUAN_Timeline_GroupNgay_ByDuAn':[f"@iDuAnId={q(da)},@iRowsPerPage=5000,@iPageIndex=1,@oTotalRow=@o OUTPUT"],
'sp_DUAN_QUANLYDUAN_GetList_Folder':["NULL,NULL,NULL,N''"],
'sp_DUAN_QUANLYCONGVIEC_CHITIET_GetListPaging':["@iTaiKhoanId=NULL,@iTextSearch=N'',@iIsHoanThanh=0,@iTuNgay=NULL,@iDenNgay=NULL,@iPageIndex=0,@iRowsPerPage=100000,@oTotalRow=@o OUTPUT"],
'sp_DUAN_QUANLYCONGVIEC_CHITIET_GetPaging_Duyet':[f"@iCongViecId={q(cvl)},@iUserNameId={q(ceo)},@iPageIndex=0,@iRowsPerPage=500,@oTotalRow=@o OUTPUT",f"@iCongViecId={q(cvl)},@iUserNameId={q(ceo)},@iPageIndex=1,@iRowsPerPage=500,@oTotalRow=@o OUTPUT"],
'sp_DUAN_DuAn_Theo_Buoc':["@iGiaiDoanId=NULL,@iNguoiChuTriId=NULL,@iChuDauTu=N'',@iTrangThai=N'',@iTextSearch=N'',@oTotalRow=@o OUTPUT"],
'sp_DUAN_REMINDER_DASHBOARD_ADVANCED':[f"{q(ceo)},1"],'sp_DUAN_REMINDER_TOPBAR':[f"{q(ceo)},1"],'sp_DUAN_REMINDER_CHART_SUMMARY':[f"{q(ceo)},1"],'sp_DUAN_REMINDER_LEADER_WIDGETS':[q(ceo)],
'sp_GetTaiKhoanNguoiThucHienFromDuAn':["NULL,N'ceo'",f"{q(dax)},N'ceo'"],'sp_GetTaiKhoanNguoiKiemTraFromDuAn':["NULL,N'ceo'",f"{q(dax)},N'ceo'"],'sp_GetTaiKhoanAssignToFromDuAn':["NULL,N'ceo'",f"{q(dax)},N'ceo'"],
'sp_DUAN_QUANLYCONGVIEC_LOI_thongke_GetListPaging':["@iCongViecId=NULL,@iTaiKhoanId=NULL,@iTuNgay=NULL,@iDenNgay=NULL,@iTextSearch=N'',@iPageIndex=0,@iRowsPerPage=100000,@oTotalRow=@o OUTPUT"],
'sp_DUAN_QUANLYCONGVIEC_LOI_test_thongke_GetListPaging':["@iCongViecId=NULL,@iTaiKhoanId=NULL,@iTuNgay=NULL,@iDenNgay=NULL,@iUserName=N'nhidh',@iTextSearch=N'',@iPageIndex=0,@iRowsPerPage=100000,@oTotalRow=@o OUTPUT"],
'sp_DUAN_BaoCaoNhanh':["'ceo','bcn-da',NULL,NULL"],
'sp_DUAN_QUANLYCONGVIEC_GetTreeLuanChuyen_DuAn':[f"{q(ceo)},{q(dax)}",f"{q(ceo)},{q(da)}"],
}
c.execute('SET LOCK_TIMEOUT 5000')
for n in R:
    if n in B: ss(c,n,B,R[n],2)
    sys.stdout.flush()
