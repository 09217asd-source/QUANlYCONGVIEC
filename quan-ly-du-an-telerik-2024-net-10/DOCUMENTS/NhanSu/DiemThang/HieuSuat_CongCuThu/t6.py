from hs import *
k,c=mo('P')
s=re.split(r'^\s*GO\s*$',open(R.replace('theothoigian','nhac_haichieu'),encoding='utf-8').read(),flags=re.M)[0]
s=s[s.index('CREATE OR ALTER'):].replace('CREATE OR ALTER PROCEDURE dbo.sp_HR_HieuSuat_GuiNhac','CREATE PROCEDURE #nh').replace("OR OBJECT_ID('dbo.sp_HR_HieuSuat') IS NULL","").replace('EXEC dbo.sp_HR_HieuSuat @iNguoi','EXEC #hs @iNguoi').replace("EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'hieusuat';","SELECT t.UserName,g.* FROM #NhacGui g JOIN dbo.TAIKHOAN t ON t.Id=g.UserId;")
c.execute(s); t=time.time(); c.execute("EXEC #nh @iBayGio='2026-12-16T09:00:00'"); r=c.fetchall(); print(len(r),'chuông','%.1f s'%(time.time()-t))
for x in r:
    if 'QL' in x['Khoa'] or x['UserName'] in ('tuantm','vunx','quypx'): print(x['UserName'],x['MucDo'],'|',x['TieuDe'],'|',x['Nd'])
k.rollback()
