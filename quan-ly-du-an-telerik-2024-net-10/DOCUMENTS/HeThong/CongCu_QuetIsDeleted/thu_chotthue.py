# Thử chốt / mở chốt thuế TNCN trên DEV, hoàn tác hết (16/12/2026)
import re,json; from q import *; from va import song
from chaysql import lo
assert 'DEV' in DEV
k=ket(DEV); c=k.cursor()
TB=['HR_THUETNCN_THANG','HR_BANGLUONG_THANG','HR_LUONG_DIEUCHINH','KT_BUTTOAN_CHITIET']
def dau():
    o=[]
    x=ket(DEV).cursor()
    for t in TB: x.execute(f"select count(*),checksum_agg(binary_checksum(*)) from {t}"); o.append(x.fetchone())
    return o
D0=dau(); print('truoc',D0)
def ch(s):
    c.execute(s); o=None
    while True:
        if c.description: o=c.fetchall()
        if not c.nextset(): break
    return o
def js(r): return json.loads(r[0][0])
def luong(t): return {r[0]:r[1:] for r in ch(f"select cast(b.Id as varchar(36)),cast(b.IsDeleted as int),b.TrangThaiDuyet,cast(isnull(b.ThueTncn,0) as float),cast(isnull(b.ThucLinh,0) as float),cast(isnull(b.ThuNhapTinhThue,0) as float) from HR_BANGLUONG_THANG b where Nam=2026 and Thang={t}")}
cu=[x for x in lo('../IsDeleted_16-12/C_PROD_phuchoi.sql') if 'sp_HR_TNCN_Chot' in x][0]
def kb(ten,t,duyet=None,xoa=False,ban='moi'):
    try:
        P='@ThamSo=N\'{"Nam":2026,"Thang":%d}\',@Nguoi=N\'claude-thu\''%t
        print('-----',ten,'| ban',ban); r=ch('exec sp_HR_TNCN_Tinh '+P); print(' Tinh',js(r))
        if duyet is not None: c.execute(f"update HR_BANGLUONG_THANG set TrangThaiDuyet={duyet} where Nam=2026 and Thang={t} and IsDeleted=0")
        # ep thue de thu: dong i thue 100.000*(i)
        c.execute(f"with x as(select *,row_number() over(order by Id) rn from HR_THUETNCN_THANG where Nam=2026 and Thang={t}) update x set ThueTNCN=100000*rn,ThuNhapTinhThue=2000000*rn")
        xid=None
        if xoa:
            xid=ch(f"select top 1 cast(BangLuongId as varchar(36)) from HR_THUETNCN_THANG where Nam=2026 and Thang={t} order by Id")[0][0]; c.execute(f"update HR_BANGLUONG_THANG set IsDeleted=1 where Id='{xid}'")
        a=luong(t); bt=lambda:ch(f"select count(*),cast(isnull(sum(ct.SoTien),0) as float) from KT_BUTTOAN_CHITIET ct join KT_BUTTOAN b on b.Id=ct.ButToanId and b.ChungTuGocType='LUONG' join HR_BANGLUONG_THANG l on l.Id=b.ChungTuGocId where l.Nam=2026 and l.Thang={t} and ct.TaiKhoanCo='3335'")
        b0=bt(); n='sp_HR_TNCN_Chot'
        if ban=='cu':
            c.execute("if object_id('tempdb..#chotcu') is not null drop procedure #chotcu"); c.execute(re.sub(r"CREATE OR ALTER PROCEDURE\s+dbo\.sp_HR_TNCN_Chot","CREATE PROCEDURE #chotcu",cu,count=1)); n='#chotcu'
        r=js(ch(f'exec {n} {P}')); print(' Chot',r); b=luong(t)
        th={x[0]:(float(x[1]),float(x[2]),x[3],x[4]) for x in ch(f"select cast(BangLuongId as varchar(36)),ThueTNCN,ThuNhapTinhThue,cast(DaApBangLuong as int),TrangThai from HR_THUETNCN_THANG where Nam=2026 and Thang={t}")}
        ok=sum(1 for i,x in th.items() if a[i][0]==0 and a[i][1]<3 and abs(b[i][2]-x[0])<.01 and abs(b[i][3]-(a[i][3]+a[i][2]-x[0]))<.01 and abs(b[i][4]-x[1])<.01 and x[2]==1)
        print(' dong ap dung dung cong thuc',ok,'/',sum(1 for i in th if a[i][0]==0 and a[i][1]<3),'| luong khong doi',sum(a[i]==b[i] for i in a),'| nhap con',sum(x[3]==0 for x in th.values()),'| dieu chinh',ch(f"select count(*) from HR_LUONG_DIEUCHINH where Nam=2026 and Thang={t} and IsDeleted=0 and LyDo like N'TNCN:%'")[0][0],'| but toan 3335',b0,'->',bt())
        if xid: print(' dong bang luong DA XOA: thue, thuc linh',a[xid][2:4],'->',b[xid][2:4],'DaAp',th[xid][2])
        r=js(ch('exec sp_HR_TNCN_MoChot '+P)); d=luong(t); print(' MoChot',r,'| luong ve nhu truoc',all(abs(a[i][3]-d[i][3])<.01 and abs(a[i][2]-d[i][2])<.01 for i in a if not(ban=='cu' and i==xid)))
    except Exception as e: print(' LOI',str(e)[:400])
    finally: k.rollback()
kb('T11 da duyet, chua chi',11); kb('T11 da duyet, chua chi',11,ban='cu')
kb('T11 chua duyet',11,duyet=1); kb('T8 da chi',8)
kb('T11 co 1 dong bang luong da xoa',11,xoa=True); kb('T11 co 1 dong bang luong da xoa',11,xoa=True,ban='cu')
D1=dau(); print('sau',D1,'DU LIEU NGUYEN' if D0==D1 else 'DA DOI!!')
d=lambda x:(lambda c:(c.execute("select definition from sys.sql_modules where object_id=object_id('dbo.sp_HR_TNCN_Chot')"),c.fetchone()[0])[1])(ket(x).cursor())
print('DEV=PROD',d(DEV).replace('\r','').strip()==d(PROD).replace('\r','').strip())
