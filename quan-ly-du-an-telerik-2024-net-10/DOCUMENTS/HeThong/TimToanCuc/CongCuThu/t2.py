from do import *
import json,statistics as st
F='/Users/hidayapplestore/rose/quan-ly-du-an/DOCUMENTS/HeThong/TimToanCuc/tim_toancuc_15-12.sql'
sql=open(F,encoding='utf-8').read().split('\nGO')[0].replace('CREATE OR ALTER PROCEDURE dbo.sp_HT_TimToanCuc','CREATE PROCEDURE #ttc')
ALL=dict(DuAn=1,DaHet=1,HopDong=1,QuyThuong=1,QuyMoi=1,CongViec=1,NhanSu=1,HoSo=1,VanBan=1)
NV=dict(DuAn=1,CongViec=1,HoSo=1,VanBan=1)
k=kn('QUANLYDUAN_2024');c=k.cursor()
c.execute("SELECT TOP 3 UserName,CAST(Id AS VARCHAR(36)) FROM TAIKHOAN t WHERE IsActived=1 AND ISNULL(IsDeleted,0)=0 AND NOT EXISTS(SELECT 1 FROM TAIKHOAN x WHERE x.NguoiQuanLyId=t.Id) AND (SELECT COUNT(*) FROM DUAN_QUANLYCONGVIEC v WHERE v.NguoiThucHienId=t.Id)>80")
nv=[(a,b,NV) for a,b in c.fetchall()]
c.execute("SELECT UserName,CAST(Id AS VARCHAR(36)) FROM TAIKHOAN WHERE UserName IN ('ceo','vietlq','huongttt')")
us=[(a,b,ALL if a=='ceo' else dict(NV,NhanSu=1)) for a,b in c.fetchall()]+nv
k.close();allt=[]
for u,i,co in us:
    k=kn('QUANLYDUAN_2024');k.autocommit(True);c=k.cursor();c.execute(sql)
    c.execute("EXEC sp_set_session_context N'UserId', %s, 1",(i,))
    def g(tu,so=5,ex={}):
        t=time.perf_counter();c.execute("EXEC #ttc @iLenh='tim',@iJson=%s,@iNguoi=%s",(json.dumps(dict(Tu=tu,So=so,Co=co,**ex)),u));s=''.join(x[0] for x in c.fetchall());return json.loads(s),(time.perf_counter()-t)*1000
    for tu in (['nong','nghiep'],['104'],['nghiem','thu'],['hieu'],['bao','cao','tuan']):
        a=[g(tu) for _ in range(6)];d=a[-1][0];m=[x[1] for x in a[1:]];allt+=m
        print(u,tu,{q:len(d[q]) for q in d},f'dau {a[0][1]:.0f} giua {st.median(m):.0f} max {max(m):.0f}')
    # doi chieu pham vi viec voi V3 tracuu + toigiao
    c.execute("DECLARE @t BIGINT; EXEC dbo.sp_DUAN_QUANLYCONGVIEC_GetList_PhanViec_Paging_V3 @iUserNameId=%s,@iTextSearch=N'nghiem thu',@iTab='tracuu',@iPageIndex=0,@iRowsPerPage=1,@oTotalRow=@t OUTPUT; SELECT @t",(i,))
    while True:
        try:r=c.fetchall()
        except Exception:r=None
        if not c.nextset():break
    print('   V3 tracuu nghiem thu:',r)
    k.close()
allt.sort();print('p50',allt[len(allt)//2],'p95',allt[int(len(allt)*.95)])
