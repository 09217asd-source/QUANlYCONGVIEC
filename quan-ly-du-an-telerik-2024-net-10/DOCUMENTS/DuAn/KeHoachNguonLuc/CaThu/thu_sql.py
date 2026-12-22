import q,json,uuid,hashlib,random
from decimal import Decimal as D, ROUND_HALF_UP
def ck(k):
    c=k.cursor(); c.execute("""SELECT (SELECT CHECKSUM_AGG(BINARY_CHECKSUM(*)) FROM DUAN_KEHOACH_CHIPHI),(SELECT CHECKSUM_AGG(BINARY_CHECKSUM(Id,KeHoachId,SoLuong,ThoiGian,DonGia,ThanhTien,IsDeleted)) FROM DUAN_KEHOACH_CHIPHI_CHITIET),(SELECT COUNT(*) FROM DUAN_KEHOACH_CHIPHI_CHITIET),(SELECT COUNT(*) FROM DUAN_KEHOACH_CHIPHI_CONGVIEC),(SELECT COUNT(*) FROM DUAN_KEHOACH_CHIPHI_DUTRU)"""); return c.fetchone()
def sp(k,l,da,d=None,xem=1):
    c=k.cursor(); c.execute("EXEC sp_DUAN_KeHoachNguonLuc %s,%s,%s,%s,NULL,0,%s",(l,da,json.dumps(d,ensure_ascii=False) if d is not None else None,'thu',xem))
    return json.loads(''.join(r[0] for r in c.fetchall()))
ok=0;sai=0
def t(ten,dk,ct=''):
    global ok,sai
    if dk: ok+=1
    else: sai+=1; print('SAI',ten,ct)
K=lambda:q.ket(q.DB['dev'])
k=K();truoc=ck(k);c=k.cursor()
c.execute("""SELECT CAST(x.DuAnId AS VARCHAR(36)),x.TrangThai,(SELECT COUNT(*) FROM DUAN_KEHOACH_CHIPHI_CHITIET c WHERE c.KeHoachId=x.Id AND c.IsDeleted=0),(SELECT CAST(ISNULL(SUM(ThanhTien),0) AS DECIMAL(18,2)) FROM DUAN_KEHOACH_CHIPHI_CHITIET c WHERE c.KeHoachId=x.Id AND c.IsDeleted=0)
 FROM (SELECT *,ROW_NUMBER() OVER(PARTITION BY DuAnId ORDER BY PhienBan DESC,NgaySua DESC) r FROM DUAN_KEHOACH_CHIPHI WHERE IsDeleted=0)x WHERE r=1""")
for da,tt,n,s in c.fetchall():
    r=sp(k,'DOC',da); t('cu so dong '+da,len(r['Dong'])==n,(len(r['Dong']),n)); t('cu tong '+da,sum(D(str(x['ThanhTien'])) for x in r['Dong'])==s,(s,)); t('cu tonghop',sum(D(str(x['Tong'])) for x in r['TongHop'])==s)
    if tt==2 and n: duyet=da
    if tt==0 and n: nhap=da
k.rollback()
# cong thuc
from itertools import count
def tien(tab,dvt,kl,tg,dg,dv=''):
    d=dvt.lower().replace(' ',''); u=next((x for x in('tháng','tuần','ngày','giờ') if d.endswith('/'+x)),None) or (dv if tab>1 and dv in('tháng','tuần','ngày','giờ') else None)
    return (D(kl)*(D(tg) if u else 1)*D(dg)).quantize(D(1),ROUND_HALF_UP)
CA=[(1,'Người/tháng','3','4','20000000','',240000000),(1,'Người / ngày','5','18','300000','',27000000),(1,'Giờ công','120','5','57501','',6900120),(1,'Mét','156','67','5000000','',780000000),(1,'Trang','460000','2','350.5','',161230000),(1,'Khoán','1','3','90000000','',90000000),(1,'Mét','10','2','1000','tháng',10000),
(2,'Máy','5','3','1000000','tháng',15000000),(2,'Máy','5','3','8000000','tháng',120000000),(2,'Máy','15','3','4000000','tháng',180000000),(2,'Máy','20','3','1000000','tháng',60000000),(3,'Gói','2','9','1500000','',3000000),(3,'Phòng','2','3','5000000','tháng',30000000),(3,'Cái','0.5','','1','',1),(3,'Cái','','','1000','',0)]
rd=random.Random(7)
for _ in range(400):
    tab=rd.choice([1,2,3]); CA.append((tab,rd.choice(['Người/tháng','Người/ngày','Mét','Trang','Máy','Gói']),str(D(rd.randint(0,10**rd.randint(1,8)))/1000),str(D(rd.randint(0,9999))/100),str(D(rd.randint(0,10**rd.randint(1,10)))/100),rd.choice(['','tháng','ngày']),None))
k=K();r0=sp(k,'DOC',nhap); dong=[];mong={}
for i,(tab,dvt,kl,tg,dg,dv,m) in enumerate(CA):
    g=str(uuid.uuid4()).upper(); e=tien(tab,dvt,kl or 0,tg or 0,dg,dv)
    if m is not None: assert e==m,(CA[i],e)
    mong[g]=e; dong.append(dict(DongId=g,ThuTu=1000+i,Tab=tab,Nhom='Thử',NoiDung='ca %d'%i,DVT=dvt,KhoiLuong=kl,ThoiGian=tg,DonGia=dg,DonViTG=dv,VAT='8',Thue=1,NhomNS='NS02'))
r=sp(k,'LUU',nhap,dict(RowVer=None,TuNgay='2026-12-01',DenNgay='2027-01-31',Dong=dong,Xoa=[]))
m2={x['DongId']:x for x in r['Dong']}
for i,g in enumerate(mong): t('tien %s'%(CA[i],),D(str(m2[g]['ThanhTien']))==mong[g],m2[g]['ThanhTien'])
t('khong VAT luong',all(x['VAT'] is None for x in r['Dong'] if x['Tab']==1)); t('thue chi tab 2',not any(x['Thue'] for x in r['Dong'] if x['Tab']!=2))
t('giu dong cu',all(x['DongId'] in m2 and D(str(m2[x['DongId']]['ThanhTien']))==D(str(x['ThanhTien'])) for x in r0['Dong'])); t('trang thai nhap',r['TrangThai']==0 and r['DuocSua'])
# doc lai, sua 1 dong, xoa 1 dong, hai nguoi cung sua
r=sp(k,'DOC',nhap); rv=r['RowVer']; a=dict(dong[0]); a['KhoiLuong']='4'
r=sp(k,'LUU',nhap,dict(RowVer=rv,TuNgay='2026-12-01',DenNgay='2027-01-31',Dong=[a],Xoa=[dong[1]['DongId']]))
m3={x['DongId']:x for x in r['Dong']}; t('sua',m3[a['DongId']]['ThanhTien']==320000000); t('xoa',dong[1]['DongId'] not in m3); t('con lai',len(m3)==len(m2)-1); t('rowver doi',rv!=r['RowVer']); t('lich su',len(sp(k,'LICHSU',nhap))>=3)
def loi(ten,ma,f):
    try: f(); t(ten,False,'khong chan')
    except Exception as e: t(ten,getattr(e,'args',[0])[0]==ma,e)
loi('hai nguoi',52104,lambda:sp(k,'LUU',nhap,dict(RowVer=rv,Dong=[a],Xoa=[])))
k.close()
def moi(**x): d=dict(DongId=str(uuid.uuid4()),ThuTu=1,Tab=1,NoiDung='x',DVT='Mét',KhoiLuong='1',DonGia='1'); d.update(x); return d
def ghi(da,*ds,**kw): k=K(); return sp(k,'LUU',da,dict(dict(RowVer=None,Dong=list(ds),Xoa=[]),**kw))
k=K();c=k.cursor(); cv=lambda m:(c.execute("SELECT CAST(Id AS VARCHAR(36)) FROM DM_CONGVIEC WHERE Ma=%s",(m,)),c.fetchone()[0])[1]
loi('am',52111,lambda:ghi(nhap,moi(KhoiLuong='-1'))); loi('chu',52111,lambda:ghi(nhap,moi(DonGia='abc'))); loi('rong',52110,lambda:ghi(nhap,moi(NoiDung=' ')))
loi('sai tab',52114,lambda:ghi(nhap,moi(CongViecId=cv('cp-thuethietbi'),Tab=3))); loi('sai tab2',52114,lambda:ghi(nhap,moi(CongViecId=cv('cp-luutru'),Tab=1)))
loi('trung tab',52117,lambda:ghi(nhap,moi(CongViecId=cv('cp-quanly'),Tab=1,NoiDung='QL'),moi(CongViecId=cv('cp-quanly'),Tab=3,NoiDung='QL')))
loi('ngay',52108,lambda:ghi(nhap,TuNgay='2026-12-05',DenNgay='2026-12-01')); loi('vuot',52116,lambda:ghi(nhap,moi(KhoiLuong='99999999999',DonGia='999999999999')))
loi('da duyet',52105,lambda:ghi(duyet,moi())); loi('du an sai',52100,lambda:ghi(str(uuid.uuid4()),moi()))
rd_=sp(K(),'DOC',duyet); loi('dong du an khac',52115,lambda:ghi(nhap,moi(DongId=rd_['Dong'][0]['DongId'])))
k=K(); x=sp(k,'DOC',duyet); t('duyet chi doc',not x['DuocSua'] and x['LapDieuChinh']); y=sp(k,'LAP',duyet); t('lap dc',y['TrangThai']==4 and y['DuocSua'] and y['PhienBan']==x['PhienBan']+1 and [(d['DongId'],d['ThanhTien']) for d in y['Dong']]==[(d['DongId'],d['ThanhTien']) for d in x['Dong']])
gt=[d for d in y['Dong'] if d['GiuTien']]
if gt:
    d=dict(gt[0],GhiChu='sua ghi chu'); z=sp(k,'LUU',duyet,dict(RowVer=y['RowVer'],Dong=[d],Xoa=[])); e=[q_ for q_ in z['Dong'] if q_['DongId']==d['DongId']][0]; t('giu tien khi sua ghi chu',e['ThanhTien']==gt[0]['ThanhTien'] and e['GiuTien'] and e['GhiChu']=='sua ghi chu')
    d['DonGia']='1000'; z=sp(k,'LUU',duyet,dict(RowVer=z['RowVer'],Dong=[d],Xoa=[])); e=[q_ for q_ in z['Dong'] if q_['DongId']==d['DongId']][0]; t('sua gia thi tinh lai',not e['GiuTien']); y=z
h=sp(k,'HUY',duyet,dict(RowVer=y['RowVer'])); t('huy ve cu',h['BanId'] is None and [d['ThanhTien'] for d in h['Dong']]==[d['ThanhTien'] for d in x['Dong']]); t('an HD',sp(k,'DOC',duyet,xem=0)['DuAn']['GiaTriHD'] is None); k.rollback()
k=K(); t('ke hoach cu khong doi',ck(k)==truoc); c=k.cursor(); c.execute("SELECT COUNT(*) FROM DUAN_KHNL_BAN WHERE NguoiTao='thu'"); t('khong con rac',c.fetchone()[0]==0)
print('dat',ok,'sai',sai,'| nhap',nhap,'duyet',duyet,'dong giu tien',len(gt))
json.dump([[*x[:6],int(tien(x[0],x[1],x[2] or 0,x[3] or 0,x[4],x[5]))] for x in CA],open('ca_congthuc.json','w'),ensure_ascii=False)
