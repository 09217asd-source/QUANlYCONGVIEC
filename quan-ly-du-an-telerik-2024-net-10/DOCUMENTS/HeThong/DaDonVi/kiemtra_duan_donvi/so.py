import sys,pickle,time
from q import ket,DB
k=ket(DB['P']);c=k.cursor();c.execute('SET LOCK_TIMEOUT 20000')
def x(s,a=None):
    c.execute(s,a) if a else c.execute(s)
    o=[];h=None
    while True:
        if c.description: h=[d[0] for d in c.description]; o=c.fetchall()
        if not c.nextset(): break
    return h,o
R={}
for u in (None,'ceo','hienltt','vietlq'):
    x("EXEC sp_set_session_context N'UserId',NULL")
    if u: x("DECLARE @i uniqueidentifier=(SELECT Id FROM TAIKHOAN WHERE UserName=%s); EXEC sp_set_session_context N'UserId',@i",(u,))
    for t in (11,12):
        for sp in ('sp_DIEMTHANG_Tinh','sp_DUAN_PhanBoChiPhiNhanSu_Tinh'):
            s=time.time()
            try:
                h,o=x(f"EXEC {sp} @iNam=2026,@iThang={t},@iGhi=0")
                bo={'MaDuAn','TenDuAn','HoTen','Id','NgayTinh','ChiTietJson'}
                R[u,t,sp]=(h,sorted(tuple(str(v) for n,v in zip(h,r) if n not in bo) for r in o))
                print(u,t,sp,len(o),round(time.time()-s,1),flush=True)
            except Exception as e: print(u,t,sp,'LOI',str(e)[:200],flush=True); k.rollback()
k.rollback(); pickle.dump(R,open(sys.argv[1],'wb'))
