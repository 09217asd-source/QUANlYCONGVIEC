# PROD: chỉ chạy phần SELECT của lệnh DOC (bản mới lấy từ DEV) — không tạo đối tượng, không ghi
import sys,pickle,json,time; sys.path.insert(0,'/Users/hidayapplestore/rose/quan-ly-du-an/DOCUMENTS/TaiChinh/KeHoachDaDuyet_16-12/thu')
from ktc import *
d=mo(); cd=d.cursor(); cd.execute("select OBJECT_DEFINITION(object_id('sp_DUAN_KHTH_NguonLuc'))"); s=cd.fetchall()[0][0]
i=s.index("DECLARE @bd DATE, @kt DATE;"); j=s.index("AS Json;",i)+len("AS Json;"); lenh=s[i:j]
assert not re.search(r'\b(INSERT|UPDATE|DELETE|MERGE|EXEC)\b',lenh,re.I)
k=mo('QUANLYDUAN_2024'); c=k.cursor()
def q(s,*p): c.execute(s,p); return c.fetchall()
D=q("select CAST(Id AS VARCHAR(36)),MaDuAn from DUAN_QUANLYDUAN where isnull(IsDeleted,0)=0")
ts=q("select CAST(LoaiTaiSanId AS VARCHAR(36)),CAST(DuAnHienTaiId AS VARCHAR(36)),isnull(TrangThaiId,1),SoLuong from THONGTINTAISAN where isnull(IsDeleted,0)=0 and LoaiTaiSanId is not null")
loaixoa={r[0] for r in q("select CAST(Id AS VARCHAR(36)) from DM_LOAITAISAN where isnull(IsDeleted,0)=0")}
sai=0;am=0;tg=[];n=0
for i,m in D:
    a=time.time(); c.execute("DECLARE @iDuAnId UNIQUEIDENTIFIER=%s,@iXemHD BIT=1; "+lenh,(i,)); r=json.loads(''.join(x[0] for x in c.fetchall())); tg.append(time.time()-a); n+=1
    cal={}
    for l,da,tt,sl in ts:
        if l not in loaixoa: continue
        v=sl or 1; o=cal.setdefault(l.upper(),[0,0,0]); o[0]+=v
        if da and da.upper()!=i.upper(): o[1]+=v
        elif tt!=1: o[2]+=v
    got={x['Id'].upper():[x['Tong'],x['Ban'] or 0,x['Hong'] or 0] for x in r['TaiSan']}
    if {a:b for a,b in cal.items() if b[0]>0}!=got: sai+=1; print('LỆCH',m)
    am+=sum(1 for t,b,h in got.values() if t-b-h<0)
    if len(r['TaiSanCt'])!=len(ts): print('thiếu chi tiết',m,len(r['TaiSanCt']),len(ts))
    if any(x.get('DonGiaGio') in (None,0) for x in r['CapBac']): print('cấp bậc trống',m)
print(n,'dự án · lệch',sai,'· số còn lại âm',am,'· giây TB/max',round(sum(tg)/n,3),round(max(tg),3),'· KB',round(len(json.dumps(r))/1024))
print('tài sản hỏng đang ở dự án', sum(1 for l,da,tt,sl in ts if tt!=1 and da),'/',sum(1 for x in ts if x[2]!=1))
f=q("select OBJECT_DEFINITION(object_id('fn_HT_QuyenHieuLuc_Ma'))")[0][0]; print(f[:2600])
k.rollback()
