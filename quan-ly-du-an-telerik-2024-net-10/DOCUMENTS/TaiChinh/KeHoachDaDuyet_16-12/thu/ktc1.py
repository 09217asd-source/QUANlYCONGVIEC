import sys;sys.path.insert(0,'/Users/hidayapplestore/rose/quan-ly-du-an/DOCUMENTS/TaiChinh/KeHoachDaDuyet_16-12/thu')
from ktc import *
D='DOCUMENTS/TaiChinh/KeHoachDaDuyet_16-12/'
k=mo();c=k.cursor()
c.execute("select name,object_definition(object_id) from sys.objects where name in('sp_TC_PhanBoCP','sp_HT_BanLamViec_TongHop')")
for n,d in c: print(n,re.search(r'PROCEDURE(.*?)\bAS\b',d[d.index('CREATE'):],re.S).group(1)[:500])
t=doc(c);k.rollback();k.close()
chay('QUANLYDUAN_2024_DEV',D+'sua_QUANLYDUAN_2024_DEV.sql')
k=mo();c=k.cursor();s=doc(c);k.rollback();k.close()
for n in t:
    l=lech(t[n],s[n]);print('==',n,len(l));[print('  ',str(x)[:260]) for x in l if 'ChuaDuyet' not in x[0] or x[2] not in(0,'∅')][:0]
    for x in l:
        if x[0].endswith('.ChuaDuyet') and x[2]==0 or x[0].endswith('DinhPhiDuToan') and not x[2]: continue
        print('  ',str(x)[:230])
