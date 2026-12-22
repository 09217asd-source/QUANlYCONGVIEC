import sys,json
from api import *
ids=json.load(open('seed.json'))
q="DELETE x FROM dbo.HR_DIEMTHANG_DUAN x WHERE x.DiemThangId=CAST(%s AS uniqueidentifier)"
if sys.argv[1]=='xoa':
    n=0
    for i in ids: c.execute(q,i); n+=c.rowcount
    k.commit(); print('xoá da',n)
else:
    c.execute("SELECT COLUMN_NAME,DATA_TYPE,IS_NULLABLE,COLUMN_DEFAULT FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_NAME='HR_DIEMTHANG_DUAN'"); print(c.fetchall())
    c.execute("SELECT TOP 9 LOWER(CAST(DuAnId AS varchar(36))) FROM dbo.DUAN_QUANLYCONGVIEC WHERE NguoiThucHienId=CAST(%s AS uniqueidentifier) AND DuAnId IS NOT NULL GROUP BY DuAnId ORDER BY COUNT(*) DESC",U['nhidh']); da=[r[0] for r in c.fetchall()]; print(len(da))
    s=json.dumps(dict(SoLieu=dict(SoViec=12,SoCoHan=10,DungHan=8,SomHan=1,SoXetKL=10,KhongLoi=9,TraVe=1,Loi1=1)))
    for t,i in enumerate(ids):
        c.execute("UPDATE dbo.HR_DIEMTHANG SET ChiTietJson=%s WHERE Id=CAST(%s AS uniqueidentifier)",(s,i))
        for j,x in enumerate(da):
            if (t+j)%3==0: c.execute("INSERT dbo.HR_DIEMTHANG_DUAN(DiemThangId,DuAnId,GioCong,DiemTichLuy) SELECT CAST(%s AS uniqueidentifier),CAST(%s AS uniqueidentifier),%s,%s",(i,x,20.5+j,15.25+j))
    k.commit()
    c.execute("SELECT COUNT(*) FROM dbo.HR_DIEMTHANG_DUAN"); print(c.fetchone())
