# DEV: thêm 11 tháng điểm thử, ghi Id để xoá lại (seed.py xoa)
import sys,json,random,uuid
from api import *
if sys.argv[1]=='xoa':
    ids=json.load(open('seed.json')); n=0
    for i in ids: c.execute("DELETE dbo.HR_DIEMTHANG WHERE Id=CAST(%s AS uniqueidentifier)",i); n+=c.rowcount
    k.commit(); print('xoá',n,'/',len(ids)); c.execute("SELECT COUNT(*) FROM dbo.HR_DIEMTHANG"); print('còn',c.fetchone())
else:
    random.seed(7); ids=[]
    for j,u in enumerate(['tuantm','vietlq','quypx','nhidh','hieuhh']):
        if u not in U: continue
        for t in range(1,12):
            i=str(uuid.uuid4()); d=round(98+random.uniform(-6,12)+(t-6)*(1 if j%2 else -.8),1); tl=round(110+random.uniform(-30,60)+t*(4 if j%2 else -5),1)
            c.execute("IF NOT EXISTS(SELECT 1 FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId=%s AND Nam=2026 AND Thang=%d) INSERT dbo.HR_DIEMTHANG(Id,TaiKhoanId,Nam,Thang,Diem,XepLoai,DiemTichLuy,SoViecHT,GioCong,NgayTinh) VALUES(%s,%s,2026,%d,%s,%s,%s,12,150,GETDATE())",(U[u],t,i,U[u],t,d,'A' if d>=105 else 'B',tl))
            if c.rowcount==1: ids.append(i)
    k.commit(); json.dump(ids,open('seed.json','w')); print('thêm',len(ids))
