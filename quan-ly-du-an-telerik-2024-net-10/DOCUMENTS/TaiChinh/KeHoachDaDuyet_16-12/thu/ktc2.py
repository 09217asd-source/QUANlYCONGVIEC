import sys,uuid;sys.path.insert(0,'/Users/hidayapplestore/rose/quan-ly-du-an/DOCUMENTS/TaiChinh/KeHoachDaDuyet_16-12/thu')
from ktc import *
k=mo();c=k.cursor()
c.execute("""select top 1 cast(d.Id as varchar(36)),d.MaDuAn from DUAN_QUANLYDUAN d where isnull(d.IsDeleted,0)=0 and not exists(select 1 from DUAN_KEHOACH_CHIPHI k where k.DuAnId=d.Id) and not exists(select 1 from DUAN_KHTH_NGUONLUC k where k.DuAnId=d.Id) and not exists(select 1 from DUAN_KEHOACH_THUCHIEN k where k.DuAnId=d.Id) and not exists(select 1 from TC_KEHOACH_CHI_DUAN k where k.DuAnId=d.Id) and year(isnull(ThoiGianBatDau,KyNgay))=2026""")
da,ma=c.fetchone()
c.execute("select top 1 cast(t.Id as varchar(36)),cast(n.PhongBanId as varchar(36)) from TAIKHOAN t join THONGTINNHANSU n on n.Id=t.NhanSuId join DM_PHONGBAN p on p.Id=n.PhongBanId and isnull(p.IsDeleted,0)=0 where t.IsDeleted=0 and not exists(select 1 from TC_KEHOACH_PHONG x where x.PhongBanId=p.Id)")
ct,pb=c.fetchone();c.execute("update DUAN_QUANLYDUAN set NguoiChuTriId=%s,ThoiGianKetThuc='2026-12-31' where Id=%s",(ct,da))
print(ma)
def r(n,t,kl,g,tg=None,**o):
    return dict(dict(Id=str(uuid.uuid4()),Nhom=n,NoiDung=t,DVT='x',KhoiLuong=kl,DonGia=g,CachTinh='THOIGIAN' if tg else 'SANPHAM',ThoiGian=tg,DvThoiGian='THANG' if tg else None),**o)
D=[r('NS','Chủ trì',2,26e6,6,NhomNS='NS01'),r('NS','Chỉnh lý',156,2e6,NhomNS='NS04'),r('MM','Máy tính CL',5,1e6,3),r('MM','A3',5,8e6,3,Thue=True),r('MM','A4',15,4e6,3,Thue=True),r('MM','Máy tính SH',20,1e6,3),r('CK','VPP',1,81050000)]
def luu():
    c.execute("select isnull(max(Id),0) from DUAN_KHTH_NGUONLUC_LS where DuAnId=%s",(da,));p=c.fetchone()[0]
    js(c,"exec sp_DUAN_KHTH_NguonLuc @iLenh='LUU',@iDuAnId=%s,@iDanhSach=%s,@iNguoi='ceo'",(da,json.dumps(dict(PhienLuu=p,Dong=D))))
def du(l,ly=''): js(c,"exec sp_DUAN_KHTH_Duyet @iLenh=%s,@iDuAnId=%s,@iDanhSach=%s,@iNguoi='ceo',@iLaAdmin=1,@iSuaDuoc=1",(l,da,json.dumps(dict(LyDo=ly))))
tb=lambda:(c.execute("select (select sum(Tong) from (select distinct DuAnId from DUAN_KEHOACH_CHIPHI) a cross apply fn_DUAN_KeHoachHieuLuc(a.DuAnId))"),c.fetchone()[0])[1]
def xem(n,cp,dp,kh):
    a=[x for x in js(c,*Q['nam'])['DuAn'] if x['Ma']==ma][0]; b=[x for x in js(c,*Q['chi'])['DuAn'] if x['Ma']==ma]; t=[x for x in js(c,*Q['tong'])['DuAn'] if x['Ma']==ma]
    ph=js(c,"exec sp_TC_KeHoachPhong @iLenh='DOC',@iUserName='ceo',@iNam=2026,@iMucXem=3,@iSua=0,@iPhongBanId=%s",(pb,)); s=re.findall(r'"CP": ?([\d.]+)',json.dumps([x for x in (ph.get('DuAn') or []) if x.get('Ma')==ma]))
    v=lambda l,f:float(l[0][f]) if l and l[0].get(f) is not None else None
    ok=a['CP']==cp and a.get('DinhPhi')==dp and v(b,'KeHoach')==kh and (not s or float(s[0])==cp)
    print('ĐẠT' if ok else 'SAI',n,'| năm CP',a['CP'],'ĐP',a.get('DinhPhi'),'chưa duyệt',a['ChuaDuyet'],'| chi',v(b,'KeHoach'),'| tổng quan',v(t,'KeHoach'),'| phòng',s)
BP=693050000
luu();xem('nháp',0,None,None);du('TRINH');xem('chờ duyệt',0,None,None);du('DUYET');xem('đã duyệt',BP,387000000,BP)
c.execute("insert TC_KEHOACH_CHI_DUAN(Nam,DuAnId,DinhPhi,NguoiSua) values(2026,%s,403210000,'ceo')",(da,));xem('có định phí công ty phân bổ',BP,403210000,BP)
c.execute("delete TC_KEHOACH_CHI_DUAN where DuAnId=%s",(da,))
du('DIEUCHINH','tăng');D[0]['DonGia']=50e6;D[-1]['DonGia']=100e6;luu();xem('đang điều chỉnh',BP,387000000,BP);du('TRINH');xem('điều chỉnh chờ duyệt',BP,387000000,BP)
du('DUYET');xem('điều chỉnh đã duyệt',712000000,675000000,712000000)
for q in("exec sp_TC_PhanBoCP 2026,'ceo'","exec sp_HT_BanLamViec_TongHop 'ceo',N'{\"Nam\":2026}'"):
    try: o=js(c,q);print('chạy được',q[:34],str(o)[:80])
    except Exception as e: print('LỖI',q[:30],str(e)[:200])
k.rollback();k.close();k=mo();c=k.cursor();c.execute("select count(*) from DUAN_KHTH_NGUONLUC where DuAnId=%s",(da,));print('còn sót',c.fetchone()[0])
