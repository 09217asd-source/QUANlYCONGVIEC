from t1 import *
k=kn();c=k.cursor()
c.execute("UPDATE dbo.DUAN_KEHOACH_CHIPHI SET TrangThai=0 WHERE IsDeleted=0 AND DuAnId=%s",(D,))   # --nhap: thử từ bản nháp, hoàn tác cùng giao dịch
d=goi(c,'sp_DUAN_HopDongGiaTri','DOC',iXemHD=1)
print('DOC',{x:(len(v) if isinstance(v,list) else v) for x,v in d.items()})
hd=d['HopDong'][0]['Id'] if d.get('HopDong') else None
print(hd, [ (h['NoiDung'],h['Id']) for h in d['HangMuc'] or []][:4])
A,B=str(uuid.uuid4()),str(uuid.uuid4())
hm=[{'Id':A,'ThuTu':1,'NoiDung':'Chỉnh lý tài liệu','DVT':'Mét','SoLuong':156,'DonGia':8815000,'VAT':8,'HopDongId':hd,'MaDichVu':'CL'},
    {'Id':B,'ThuTu':2,'NoiDung':'Số hóa tài liệu','DVT':'Trang','SoLuong':460000,'DonGia':4295,'VAT':8,'HopDongId':hd,'MaDichVu':'SH'}]
def goi2(hm,dots,tu,th,phien,**x):
    return dict({'DieuKhoan':{'SoDot':2,'TyLeTamUng':tu,'DonGiaGomVAT':True,'PhuongThuc':'TYLE','VATChung':8},'DieuKhoanHd':[{'HopDongId':hd,'SoDot':2,'TyLeTamUng':tu,'PhuongThuc':'TYLE','TyLeGiuLai':0,'ThuHoiTU':th}],
      'HopDong':[{'Id':hd,'TenHopDong':'HĐ thử','SoHopDong':'T','GiaTriHopDong':None,'GiaTri':None}],'HangMuc':hm,'Dot':dots,'PhienLuu':phien},**x)
dot=[{'HopDongId':hd,'SoDot':0,'TenDot':'Tạm ứng','TyLe':30,'CoNgay':True,'CoNt':True},
 {'HopDongId':hd,'SoDot':1,'TenDot':'Đợt 1','TyLe':70,'CoNgay':True,'NgayDuKien':'2026-12-31','CoNt':True,'NgayNghiemThuDuKien':'2026-12-20','TyLeToiThieu':70,'TyLeThuHoi':100},
 {'HopDongId':hd,'SoDot':2,'TenDot':'Đợt 2','TyLe':30,'CoNgay':True,'CoNt':True}]
j=goi2(hm,dot,30,'RIENG',d['PhienLuu'],XacNhanXoa=1)
r=goi(c,'sp_DUAN_HopDongGiaTri','LUU',j,iXemHD=1,iNguoi='thu')
print('GiaTriHD',r['DuAn']['GiaTriHD'],r['DieuKhoan']); 
for x in r['Dot']: print({a:x.get(a) for a in('SoDot','TyLe','SoTien','NgayNghiemThuDuKien','TyLeToiThieu','TyLeThuHoi','SoDaThu')}, x.get('KL'))
# thu hồi 50/50
dot[1]['TyLeThuHoi']=50; r2=goi(c,'sp_DUAN_HopDongGiaTri','LUU',goi2(hm,dot,30,'RIENG',r['PhienLuu']),iXemHD=1,iNguoi='thu'); print('50/50',[x['SoTien'] for x in r2['Dot']])
goc=r2['PhienLuu']
NL='sp_DUAN_KHTH_NguonLuc'
n=goi(c,NL,'DOC',iXemHD=1); print('NL DOC',{x:(len(v) if isinstance(v,list) else v) for x,v in n.items()})
ds=[{'Nhom':'NS','NoiDung':'Chỉnh lý','DVT':'Mét','KhoiLuong':156,'CachTinh':'SANPHAM','DonGia':2000000,'NhomNS':'NS02','HangMucHdId':A},
 {'Nhom':'MM','NoiDung':'Scan thuê','DVT':'Máy','KhoiLuong':20,'CachTinh':'THOIGIAN','ThoiGian':3,'DvThoiGian':'THANG','DonGia':5000000,'Thue':True,'VAT':8,'VatKhauTru':True},
 {'Nhom':'MM','NoiDung':'Scan công ty','DVT':'Máy','KhoiLuong':25,'CachTinh':'THOIGIAN','ThoiGian':3,'DvThoiGian':'THANG','DonGia':1000000,'Thue':False},
 {'Nhom':'CK','NoiDung':'Vận chuyển','DVT':'Chuyến','KhoiLuong':2,'CachTinh':'SANPHAM','DonGia':1500000}]
n=goi(c,NL,'LUU',{'Dong':ds,'PhienLuu':n['PhienLuu']},iXemHD=1,iNguoi='thu'); print([x['ThanhTien'] for x in n['Dong']],n['PhienLuu'])
c.execute("SELECT TOP 1 TongChiPhiKeHoach,TrangThai FROM DUAN_KEHOACH_CHIPHI WHERE DuAnId=%s AND IsDeleted=0 ORDER BY PhienBan DESC,NgaySua DESC",(D,)); print('KHCP',c.fetchall())
P='sp_DUAN_KHTH_Duyet'
for l,dd in(('DOC',None),('TRINH',None)):
    q=goi(c,P,l,dd,iNguoi='hienltt',iSuaDuoc=1,iLaAdmin=1); print(l,q['TrangThai'],q['Tong'],q['DuyetDuoc'])
q=goi(c,P,'DUYET',iNguoi='ceo',iSuaDuoc=1,iLaAdmin=1); print('DUYET',q['TrangThai'],q['LichSu'][:2])
k.commit if 0 else None
# các ca lỗi: mỗi ca savepoint không dùng được (XACT_ABORT) -> dồn cuối bằng cách commit? chỉ chạy ca đầu
print(loi(lambda: goi(c,'sp_DUAN_HopDongGiaTri','LUU',goi2([dict(hm[0],SoLuong=200),hm[1]],dot,30,'RIENG',goc),iXemHD=1,iNguoi='thu')))
k.rollback();print('rollback')
