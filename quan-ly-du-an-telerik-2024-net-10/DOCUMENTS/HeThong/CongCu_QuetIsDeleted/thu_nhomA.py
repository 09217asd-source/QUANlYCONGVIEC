from sosanh import *
from va import A1,A2
ten=sys.argv[1]; k,c=mo(ten); print('==',ten); c.execute('SET LOCK_TIMEOUT 5000')
def q1(s): c.execute(s); r=c.fetchone(); return r[0] if r else None
tt=q1("select cast(Id as varchar(36)) from TAIKHOAN where UserName='tramttb'") or q1("select cast(Id as varchar(36)) from TAIKHOAN where UserName='ceo'")
R={
'sp_DUAN_QUANLYDUAN_GetListPagingLapKeHoach':["@iNam=NULL,@iNguoiChuTriId=NULL,@iUserName=N'ceo',@iPageIndex=1,@iTextSearch=N'',@iRowsPerPage=500,@oTotalRow=@o OUTPUT","@iNam=2026,@iNguoiChuTriId=NULL,@iUserName=N'ceo',@iPageIndex=0,@iTextSearch=N'',@iRowsPerPage=500,@oTotalRow=@o OUTPUT"],
'sp_ThongKe_SoGioCongTheoDuAn':["NULL"],
'sp_BangChamCongTheoGio_ChiTiet':["'2026-09-01','2026-09-30'","'2026-08-01','2026-08-31'"],
'sp_HR_HieuSuat':[f"'ceo','ct','{tt}',NULL,12"],
'sp_QCV_TinhTrangPhongBan':["'ceo',N'{\"Tu\":\"2026-09-01\",\"Den\":\"2026-09-30\"}'","'ceo',NULL"],
'sp_QCV_ConLai':["'tramttb','toi',NULL"],
'sp_ThongKe_BaoCaoCongViecCaNhan':[f"'2026-09-01','2026-09-30','{tt}',N'tramttb',0"],
'sp_DUAN_CongViecMau':["'ceo','thongke',1,NULL,NULL"],
'sp_DUAN_QUANLYCONGVIEC_GetList_PhanViec_ChuDauTu':["N''"],
'sp_QCV_TongQuan_CaNhan':["'tramttb','2026-09-01'"],
'sp_QCV_TongQuan_Phong':["'ceo','2026-09-01','2026-09-30',NULL"],
'sp_QCV_TongQuan_CongTy':["'ceo','2026-09-01','2026-09-30',1"],
'sp_QCV_TongQuan_QLDA':["'ceo','2026-09-01','2026-09-30',1,NULL,NULL,NULL"],
}
G={**A1,**A2}
for n in R: ss(c,n,G,R[n],3); sys.stdout.flush()
# ham: so bang cach tinh thang
c.execute("""select count(*),sum(isnull(ctdn.SoLuong,0)*isnull(ctdn.DonGia,0)) from DM_QUANLYDENGHITHANHTOAN dn join DM_QUANLYDENGHITHANHTOAN_CHITIET ctdn on ctdn.QuanLyDeNghiThanhToanId=dn.Id join DUAN_QUANLYDUAN d on d.Id=dn.DuAnId and d.IsDeleted=0 where dn.IsDeleted=0 and dn.IsActived=1 and ctdn.IsDeleted=1"""); print('DNTT xoa dang cong',c.fetchall())
