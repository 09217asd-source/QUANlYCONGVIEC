exec(open('quyen.py').read().split("DA='F1")[0])
def df(n,a=0,b=9000): 
    r=hoi("SELECT OBJECT_DEFINITION(OBJECT_ID(%s)) d",(n,)); print('#####',n); print((r[0]['d'] or 'KHONG CO')[a:b])
def cot(t): print('##',t,', '.join('%s %s%s'%(x['n'],x['t'],'' if x['nl'] else ' NN') for x in hoi("SELECT c.name n,ty.name t,c.is_nullable nl FROM sys.columns c JOIN sys.types ty ON ty.user_type_id=c.user_type_id WHERE object_id=OBJECT_ID(%s) ORDER BY column_id",(t,))))
for t in ('DUAN_KEHOACH_CHIPHI','DUAN_KEHOACH_CHIPHI_CHITIET','DUAN_KEHOACH_CHIPHI_CONGVIEC','DUAN_KEHOACH_CHIPHI_LICHSU','THONGTINTAISAN','DUAN_DONGIA_CAPBAC','HR_NHANSU_DUAN','DUAN_GHINHANCHIPHITHUCTEDUAN','TS_LUANCHUYEN','TC_KEHOACH_CHI_DUAN','DUAN_KHTH_NGUONLUC'): cot(t)
print(hoi("SELECT * FROM SYS_TRANGTHAITAISAN"))
print(hoi("SELECT name,modify_date FROM sys.objects WHERE type in ('U','P','FN','IF','TF') AND (name LIKE '%%KHTH%%' OR name LIKE '%%KHNL%%' OR name LIKE '%%NguonLuc%%')"))
df('sp_DUAN_KHTH_NguonLuc_Duyet')
