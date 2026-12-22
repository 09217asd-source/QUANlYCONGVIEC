from q import *
db=DB[sys.argv[1]]
k=ket(db);c=k.cursor()
c.execute("""SELECT CAST(Id AS VARCHAR(36)),TenGoi FROM DM_DONVI"""); dv={a:b.split()[-1] if 'VIỆT NAM' not in b else 'O2' for a,b in c.fetchall()}
c.execute("""SELECT CAST(Id AS VARCHAR(36)),MaDuAn,CAST(DonViId AS VARCHAR(36)),CAST(NguoiChuTriId AS VARCHAR(36)) FROM DUAN_QUANLYDUAN WHERE ISNULL(IsDeleted,0)=0""");da={r[0]:r for r in c.fetchall()}
def s(q): c.execute(q); return set(c.fetchall())
pc=s("SELECT CAST(DuAnId AS VARCHAR(36)),CAST(NhanSuId AS VARCHAR(36)) FROM DUAN_QUANLYDUAN_PHANCONGNHANSU WHERE ISNULL(IsDeleted,0)=0")
ch=s("SELECT CAST(DuAnId AS VARCHAR(36)),CAST(TaiKhoanId AS VARCHAR(36)) FROM CL_DUAN_CC_CHINH")
ql=s("SELECT CAST(q.DuAnId AS VARCHAR(36)),CAST(t.Id AS VARCHAR(36)) FROM CL_CHAMNHANH_QUANLY q JOIN TAIKHOAN t ON t.NhanSuId=q.NhanSuId WHERE q.TrangThai=1")
dt=s("SELECT CAST(q.DuAnId AS VARCHAR(36)),CAST(t.Id AS VARCHAR(36)) FROM DUAN_DOITAC q JOIN TAIKHOAN t ON t.NhanSuId=q.NhanSuId WHERE q.TrangThai=1")
c.execute("""SELECT CAST(t.Id AS VARCHAR(36)),t.UserName,CAST(m.DonViId AS VARCHAR(36)),m.IsXemTatCa FROM TAIKHOAN t LEFT JOIN TAIKHOAN_DONVI m ON m.TaiKhoanId=t.Id AND m.IsDangChon=1 AND m.IsActived=1 WHERE t.IsActived=1 AND ISNULL(t.IsDeleted,0)=0 ORDER BY 3,2""")
us=c.fetchall(); k.close()
from collections import Counter
for u,n,d,x in us:
    k=ket(db);c=k.cursor();c.execute("EXEC sys.sp_set_session_context N'UserId',%s,1",(u,))
    c.execute("SELECT CAST(Id AS VARCHAR(36)) FROM DUAN_QUANLYDUAN WHERE ISNULL(IsDeleted,0)=0"); t=[r[0] for r in c.fetchall()]
    # cong viec don vi khac thay duoc, va du an an ma thay viec
    c.execute("SELECT COUNT(*) FROM DUAN_QUANLYCONGVIEC c WHERE c.IsDeleted=0 AND c.DonViId<>%s",(d,)); cv=c.fetchone()[0]
    k.close()
    cnt=Counter(dv.get(da[i][2]) for i in t)
    cheo=[]
    if not x:
        for i in t:
            if da[i][2]!=d:
                l=[('chutri',da[i][3]==u),('pc',(i,u) in pc),('ccchinh',(i,u) in ch),('qlcc',(i,u) in ql),('doitac',(i,u) in dt)]
                cheo.append(da[i][1]+':'+'+'.join(a for a,b in l if b))
    if x or cheo or cv or dv.get(d)!='HINOVA': print(n,dv.get(d),'XTC' if x else '',dict(cnt),'cv khac dv',cv,cheo)
    else: print(n,dict(cnt))
