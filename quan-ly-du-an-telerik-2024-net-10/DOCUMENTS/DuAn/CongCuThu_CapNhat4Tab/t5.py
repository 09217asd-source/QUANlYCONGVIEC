from t1 import *
k=kn();c=k.cursor()
c.execute("UPDATE dbo.DUAN_KEHOACH_CHIPHI SET TrangThai=0 WHERE IsDeleted=0 AND DuAnId=%s",(D,))   # --nhap: thử từ bản nháp, hoàn tác cùng giao dịch
NL='sp_DUAN_KHTH_NguonLuc';P='sp_DUAN_KHTH_Duyet';KT='sp_DUAN_KeHoachThucHien'
def hl():
    c.execute("SELECT TOP 1 Id,TongChiPhiKeHoach,TrangThai FROM DUAN_KEHOACH_CHIPHI WHERE DuAnId=%s AND IsDeleted=0 ORDER BY PhienBan DESC,NgaySua DESC",(D,)); r=c.fetchone()
    c.execute("SELECT COUNT(*),SUM(ThanhTien),SUM(CHECKSUM(NoiDungChi,ThanhTien,KhoiLuong)*1.0) FROM DUAN_KEHOACH_CHIPHI_CHITIET WHERE KeHoachId=CAST(%s AS UNIQUEIDENTIFIER) AND IsDeleted=0",(str(uuid.UUID(bytes=r[0].bytes)),)); a=c.fetchone()
    c.execute("SELECT SUM(ThanhTien) FROM DUAN_KEHOACH_CHIPHI_DUTRU WHERE DuAnId=%s",(D,)); return (r[1],r[2],a,c.fetchone()[0])
def dy(l,ld='',u='hienltt'):
    q=goi(c,P,l,{'LyDo':ld},iNguoi=u,iSuaDuoc=1,iLaAdmin=1); print(l,q['TrangThai'],'ban sua',q['Tong'],'hieu luc',q['TongHieuLuc'],q['DangDieuChinh'],'|',hl()[:2]); return q
def khoa_cv(): return [(x['Id'],x['ChiPhi'],x['TuNgay'],x.get('DongKeHoachId')) for x in goi(c,KT,'DOC')['Dong']]
def nl(): return [(x['Id'],x['ThanhTien'],x['KhthId']) for x in goi(c,NL,'DOC',iXemHD=1)['Dong']]
print(dy('DOC')['TrangThai']); dy('TRINH'); dy('DUYET',u='ceo'); g0=hl(); cv0,nl0=khoa_cv(),nl()
dy('DIEUCHINH','Phụ lục 02'); print('giu nguyen',hl()==g0)
n=goi(c,NL,'DOC',iXemHD=1); ds=n['Dong']; ds[0]['DonGia']=(ds[0]['DonGia'] or 0)*2; ds=ds[:-1]+[{'Nhom':'CK','NoiDung':'Thêm mới','DVT':'Gói','KhoiLuong':1,'CachTinh':'SANPHAM','DonGia':7000000}]
goi(c,NL,'LUU',{'Dong':ds,'PhienLuu':n['PhienLuu']},iXemHD=1,iNguoi='thu'); print('NL luu, hieu luc giu',hl()==g0)
t=goi(c,KT,'DOC'); dg=[x for x in t['Dong']]; la=[x for x in dg if x['ChaId'] and not x['ThucTe']][-1]; la['TenGoi']+=' sửa'; la['KhoiLuong']=(la['KhoiLuong'] or 0)+5
dg.append({'Id':str(uuid.uuid4()),'ChaId':la['ChaId'],'TenGoi':'Việc mới điều chỉnh','DVT':'Gói','KhoiLuong':1})
goi(c,KT,'LUU',{'Dong':dg,'PhienLuu':t['PhienLuu']},iNguoi='thu'); print('KHTH luu, hieu luc giu',hl()==g0)
dy('TRINH'); dy('TRALAI','Giảm giá',u='ceo')
dy('HUYDC'); print('bo dieu chinh: hl',hl()==g0,'cv',khoa_cv()==cv0,'nl',nl()==nl0)
dy('DIEUCHINH','Phụ lục 03'); n=goi(c,NL,'DOC',iXemHD=1); goi(c,NL,'LUU',{'Dong':ds and [dict(x) for x in n['Dong']]+[{'Nhom':'CK','NoiDung':'Thêm mới','DVT':'Gói','KhoiLuong':1,'CachTinh':'SANPHAM','DonGia':7000000}],'PhienLuu':n['PhienLuu']},iXemHD=1,iNguoi='thu')
t=goi(c,KT,'DOC'); dg=t['Dong']; dg.append({'Id':str(uuid.uuid4()),'ChaId':la['ChaId'],'TenGoi':'Việc mới điều chỉnh','DVT':'Gói','KhoiLuong':1}); goi(c,KT,'LUU',{'Dong':dg,'PhienLuu':t['PhienLuu']},iNguoi='thu')
q=dy('TRINH'); q2=dy('DUYET',u='ceo'); print('sau duyet',hl(),'truoc',g0,'khop tong', abs(q['Tong']-q2['TongHieuLuc'])<1)
print([(x['HanhDong'],x['TongTruoc'],x['TongSau']) for x in q2['LichSu'][:6]])
c.execute("SELECT Ten,GhiChu,TongChiPhi FROM DUAN_KHTH_PHIENBAN WHERE DuAnId=%s AND IsDelete=0 ORDER BY NgayTao",(D,)); print(c.fetchall())
c.execute("SELECT TOP 4 NoiDung FROM DUAN_THONGBAO_NHACVIEC WHERE NgayTao>DATEADD(minute,-3,GETDATE()) ORDER BY NgayTao DESC"); print([str(x[0])[:170] for x in c.fetchall()])
print(loi(lambda: goi(c,NL,'LUU',{'Dong':[],'PhienLuu':0},iXemHD=1,iNguoi='thu')))
k.rollback(); print('rollback')
