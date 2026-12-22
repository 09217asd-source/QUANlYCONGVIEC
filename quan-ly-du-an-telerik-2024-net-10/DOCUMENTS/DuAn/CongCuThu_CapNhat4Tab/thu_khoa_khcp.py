import json,subprocess,urllib.request,copy
from sql import q,mo
U={u:i for i,u in q("SELECT CAST(Id AS VARCHAR(36)),UserName FROM TAIKHOAN WHERE UserName IN('hienltt','ceo')")}
tk=subprocess.check_output(['python3','kt2/jwt.py',U['hienltt']+':hienltt']).decode().split()[1]
def api(p,b):
    r=urllib.request.Request('http://127.0.0.1:17497/api/KeHoachChiPhi/'+p,data=json.dumps(b).encode(),headers={'Content-Type':'application/json','Authorization':'Bearer '+tk})
    d=json.load(urllib.request.urlopen(r,timeout=90)); d={k.lower():v for k,v in d.items()}; return d
def td(x): return dict((k[0].upper()+k[1:],v) for k,v in x.items())
A='5943708A-4313-4466-A70D-2BE026DDAB9D'; B='9DBE30A8-1374-4F5B-B1B6-123FA0E73E9E'
TB=['DUAN_KEHOACH_CHIPHI','DUAN_KEHOACH_CHIPHI_CHITIET','DUAN_KEHOACH_TIENDO','DUAN_KEHOACH_CHIPHI_LICHSU']
# sao luu
for i,t in enumerate(TB): q(f"IF OBJECT_ID('dbo._thu1612_{i}') IS NOT NULL DROP TABLE dbo._thu1612_{i}")
DA="(SELECT DuAnId FROM DUAN_KEHOACH_CHIPHI WHERE Id IN('%s','%s'))"%(A,B)
for i,t in enumerate(TB):
    dk=f"DuAnId IN {DA}" if i in(0,3) else f"KeHoachId IN('{A}','{B}')"
    q(f"SELECT * INTO dbo._thu1612_{i} FROM {t} WHERE {dk}")
def st(id): return q("SELECT TrangThai,PhienBan,TongChiPhiKeHoach,(SELECT COUNT(*) FROM DUAN_KEHOACH_CHIPHI_CHITIET d WHERE d.KeHoachId=k.Id AND d.IsDeleted=0),(SELECT CHECKSUM_AGG(CHECKSUM(CAST(Id AS VARCHAR(36)),ThanhTien,NoiDungChi,GhiChu)) FROM DUAN_KEHOACH_CHIPHI_CHITIET d WHERE d.KeHoachId=k.Id AND d.IsDeleted=0 AND d.GhiChu LIKE N'[[]KH[TN][TL]]%') FROM DUAN_KEHOACH_CHIPHI k WHERE Id=%s",id)[0]
def lay(id):
    d=api('get-by-post',{'Id':id}); assert d['success'],d; return td(d['result'] if 'result' in d else d['data'])
def r(t,d): print(t,'=>',d.get('success'),d.get('message'))
try:
    print('A',st(A)); a=lay(A); print(' khoa:',a['LyDoKhoa'],'| tab04:',a['SoDongKeHoachThucHien'])
    a['IsEdit']=True
    r('A luu khong ly do',api('update',a)); a['LyDoDieuChinh']='thu'; r('A luu co ly do',api('update',a))
    r('A de-nghi-dieu-chinh',api('de-nghi-dieu-chinh',{'Id':A,'LyDoDieuChinh':'thu'}))
    r('A duyet de',api('duyet',{'Id':A,'TrangThai':2,'ChiTiet':[]})); r('A tra lai',api('duyet',{'Id':A,'TrangThai':3,'LyDoKhongDuyet':'x'}))
    print('A sau',st(A))
    print('B',st(B)); b=lay(B); b['IsEdit']=True; print(' khoa:',b['LyDoKhoa'],b['SoDongKeHoachThucHien'])
    r('B khong ly do',api('update',b)); print(' ',st(B)); b['LyDoDieuChinh']='Thu dieu chinh 16/12'; r('B co ly do',api('update',b)); print('B sau',st(B))
    print(' lich su',q("SELECT PhienBan,TrangThai,LyDoDieuChinh FROM DUAN_KEHOACH_CHIPHI_LICHSU WHERE DuAnId=(SELECT DuAnId FROM DUAN_KEHOACH_CHIPHI WHERE Id=%s) AND IsDeleted=0",B))
    # hon hop: them dong rieng vao A
    q("""INSERT DUAN_KEHOACH_CHIPHI_CHITIET(Id,KeHoachId,NhomViecId,NoiDungChi,CachTinhId,SoLuong,KhoiLuong,DonGia,ThanhTien,GhiChu,NgayTao,NguoiTao,NgaySua,NguoiSua,IsActived,IsDeleted,IsDauRa,HeSoQuyDoi)
      SELECT TOP 1 NEWID(),KeHoachId,NhomViecId,N'Dong rieng thu',0,1,1,1000000,1000000,N'rieng',GETDATE(),'thu',GETDATE(),'thu',1,0,0,1 FROM DUAN_KEHOACH_CHIPHI_CHITIET WHERE KeHoachId=%s AND IsDeleted=0""",A)
    print('A hon hop',st(A)); a=lay(A); a['IsEdit']=True; print(' khoa:',a['LyDoKhoa'],a['SoDongKeHoachThucHien'])
    ct=[td(x) for x in a['ChiTiet']]
    g=[]
    for x in ct:
        if (x['GhiChu'] or '').startswith('[KH'):
            if x['GhiChu'].startswith('[KHNL]'): x['GhiChu']='da sua'; x['ThanhTien']=1   # co pha dong tab 04
            else: continue                                                              # co xoa dong [KHTT]
        else: x['ThanhTien']=2000000
        g.append(x)
    a['ChiTiet']=g; a['LyDoDieuChinh']='thu hon hop'; r('A hon hop luu',api('update',a)); print('A sau',st(A))
    def th(): return q("SELECT ChiPhiTrienKhai,PhanTramThuong,ChiPhiThuong,TongChiPhiKeHoach FROM DUAN_KEHOACH_CHIPHI WHERE Id=%s",A)[0]
    gia=sum(x['ThanhTien'] for x in g)
    a.update(PhanTramThuong=5,ChiPhiTrienKhai=gia,ChiPhiThuong=round(gia*.05,2)); r('A thuong theo % (so gui lech)',api('update',a)); t=th(); print('  ',t,'DAT' if abs(t[2]-t[0]*.05)<1 and t[0]==544000000 else 'SAI')
    a['ChiPhiThuong']=7000000; r('A thuong giu tay',api('update',a)); t=th(); print('  ',t,'DAT' if t[2]==7000000 else 'SAI')
    q("UPDATE DUAN_KEHOACH_CHIPHI SET TrangThai=1 WHERE Id=%s",A)
    r('A cho duyet, duyet kem dong',api('duyet',{'Id':A,'TrangThai':2,'ChiTiet':g,'PhanTramThuong':5,'ChiPhiTrienKhai':gia,'ChiPhiThuong':round(gia*.05,2)})); print('A sau duyet',st(A));t=th(); print('  ',t,'DAT' if abs(t[2]-t[0]*.05)<1 else 'SAI')
finally:
    for i in(1,2):
        c=[x[0] for x in q("SELECT name FROM sys.columns WHERE object_id=OBJECT_ID(%s) AND is_computed=0 AND is_identity=0",'dbo.'+TB[i])]
        q(f"DELETE FROM {TB[i]} WHERE KeHoachId IN('{A}','{B}') OR KeHoachId IN (SELECT Id FROM {TB[3]} l WHERE l.DuAnId IN {DA} AND NOT EXISTS(SELECT 1 FROM dbo._thu1612_3 s WHERE s.Id=l.Id))")
        q(f"INSERT {TB[i]}({','.join(c)}) SELECT {','.join(c)} FROM dbo._thu1612_{i}")
    q(f"DELETE l FROM {TB[3]} l WHERE l.DuAnId IN {DA} AND NOT EXISTS(SELECT 1 FROM dbo._thu1612_3 s WHERE s.Id=l.Id)")
    c=[x[0] for x in q("SELECT name FROM sys.columns WHERE object_id=OBJECT_ID('dbo.DUAN_KEHOACH_CHIPHI') AND is_computed=0 AND is_identity=0 AND name<>'Id'")]
    q(f"UPDATE k SET {','.join(f'k.{x}=s.{x}' for x in c)} FROM {TB[0]} k JOIN dbo._thu1612_0 s ON s.Id=k.Id")
    print('phuc hoi A',st(A),'B',st(B))
    for i in range(4): q(f"DROP TABLE dbo._thu1612_{i}")
