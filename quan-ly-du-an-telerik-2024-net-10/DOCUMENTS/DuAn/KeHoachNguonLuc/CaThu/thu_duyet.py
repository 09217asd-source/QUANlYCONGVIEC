# Ca thu dot 2: chay trong giao dich roi huy, khong de lai du lieu
exec(open('thu_sql.py').read().split("k=K();truoc=ck(k)")[0])
def goi(k,sp_,l,da,d=None,ng='thu',tk=None,xem=1):
    c=k.cursor(); c.execute("EXEC "+sp_+" %s,%s,%s,%s,%s,0,%s",(l,da,json.dumps(d,ensure_ascii=False) if d is not None else None,ng,tk,xem)); return json.loads(''.join(r[0] for r in c.fetchall()) or 'null')
def duyet(k,l,da,rv,ly=None): return goi(k,'sp_DUAN_KHNL_Duyet',l,da,dict(RowVer=rv,LyDo=ly))
def mot(k,s,a=()): c=k.cursor(); c.execute(s,a); return c.fetchone()
def loi(ten,ma,f):
    try: f(); t(ten,False,'khong chan')
    except Exception as e: t(ten,getattr(e,'args',[0])[0]==ma,e)
k=K(); truoc=ck(k); c=k.cursor()
c.execute("""SELECT TOP 40 CAST(x.DuAnId AS VARCHAR(36)),x.TrangThai,CAST(x.Id AS VARCHAR(36)) FROM (SELECT *,ROW_NUMBER() OVER(PARTITION BY DuAnId ORDER BY PhienBan DESC,NgaySua DESC) r FROM DUAN_KEHOACH_CHIPHI WHERE IsDeleted=0)x WHERE r=1 AND EXISTS(SELECT 1 FROM DUAN_KEHOACH_CHIPHI_CHITIET c WHERE c.KeHoachId=x.Id AND c.IsDeleted=0 AND c.ThanhTien>0)"""); ds=c.fetchall()
S="SELECT CAST(ISNULL(SUM(ThanhTien),0) AS DECIMAL(18,2)),COUNT(*) FROM DUAN_KEHOACH_CHIPHI_CHITIET WHERE KeHoachId=%s AND IsDeleted=0"
def moi(**x): d=dict(DongId=str(uuid.uuid4()).upper(),ThuTu=900,Tab=1,NoiDung='Dong thu',DVT='Mét',KhoiLuong='3',DonGia='1000'); d.update(x); return d
# 1. moi du an: lap/luu -> trinh -> duyet, khong doi so -> tong ke hoach truoc = sau
for da,tt,kh in ds:
    k=K(); s0=mot(k,S,(kh,)); p0=mot(k,"SELECT PhienBan,ChiPhiThuong,PhanTramThuong FROM DUAN_KEHOACH_CHIPHI WHERE Id=%s",(kh,)); r=sp(k,'DOC',da)
    if tt==1: continue
    r=sp(k,'LAP',da) if tt==2 else sp(k,'LUU',da,dict(RowVer=None,TuNgay=r['TuNgay'] or '2026-01-01',DenNgay=r['DenNgay'] if r['TuNgay'] else '2026-12-31',Dong=[],Xoa=[]))
    r=duyet(k,'TRINH',da,r['RowVer']); t('trinh',r['TrangThai']==1 and not r['DuocSua']); t('cho duyet chua doi ke hoach',mot(k,S,(kh,))==s0)
    r=duyet(k,'DUYET',da,r['RowVer']); t('duyet',r['TrangThai']==3 and r['LapDieuChinh'] and not r['DuocSua'] and not r['NguonDaDoi'],r['TrangThai'])
    t('tong truoc=sau '+da,mot(k,S,(kh,))==s0,(s0,mot(k,S,(kh,))))
    h=mot(k,"SELECT TrangThai,PhienBan,CAST(ChiPhiTrienKhai AS DECIMAL(18,2)),CAST(TongChiPhiKeHoach-ISNULL(ChiPhiThuong,0) AS DECIMAL(18,2)) FROM DUAN_KEHOACH_CHIPHI WHERE Id=%s",(kh,))
    t('dau ke hoach',h[0]==2 and h[1]==p0[0]+(1 if tt==2 else 0) and h[2]==s0[0]==h[3],(h,p0))
    l=mot(k,"SELECT TOP 1 CAST(l.Id AS VARCHAR(36)),(SELECT CAST(SUM(ThanhTien) AS DECIMAL(18,2)) FROM DUAN_KEHOACH_CHIPHI_CHITIET WHERE KeHoachId=l.Id) FROM DUAN_KEHOACH_CHIPHI_LICHSU l WHERE DuAnId=%s AND LyDoDieuChinh LIKE N'Duy%%' ORDER BY PhienBan DESC",(da,)); t('lich su du tien',l and l[1]==s0[0])
    k.rollback(); k.close()
nhap=[d for d in ds if d[1]==0]; dd=[d for d in ds if d[1]==2]
# 2. ban dieu chinh: them 1, sua 1, bo 1
da,tt,kh=dd[0]; k=K(); r=sp(k,'LAP',da); s0=mot(k,S,(kh,)); a=r['Dong'][0]; m=moi()
x=dict(a); x['KhoiLuong']='7'; x['ThoiGian']='2'; x['DonGia']='1000000'; x['VAT']=None
bo=[y for y in r['Dong'][1:] if not y['ThucTe']][:1]
r=sp(k,'LUU',da,dict(RowVer=r['RowVer'],TuNgay='2026-01-01',DenNgay='2026-12-31',Dong=[x,m],Xoa=[y['DongId'] for y in bo]))
tong=sum(D(str(y['ThanhTien'])) for y in r['Dong']); t('trong luc cho: ke hoach cu con hieu luc',mot(k,S,(kh,))==s0); t('tong dang dung',D(str(r['TongDangDung']))==s0[0].quantize(D(1)),(r['TongDangDung'],s0))
r=duyet(k,'TRINH',da,r['RowVer']); rv=r['RowVer']; r=duyet(k,'TRALAI',da,rv,'Giảm đơn giá'); t('tra lai',r['TrangThai']==2 and r['LyDo']=='Giảm đơn giá' and r['DuocSua'])
r=duyet(k,'TRINH',da,r['RowVer']); r=duyet(k,'DUYET',da,r['RowVer']); t('duyet dieu chinh',mot(k,S,(kh,))[0]==tong); t('dong moi giu Id',mot(k,"SELECT COUNT(*) FROM DUAN_KEHOACH_CHIPHI_CHITIET WHERE Id=%s AND KeHoachId=%s AND IsDeleted=0",(m['DongId'],kh))[0]==1)
t('dong bo xoa mem',not bo or mot(k,"SELECT IsDeleted FROM DUAN_KEHOACH_CHIPHI_CHITIET WHERE Id=%s",(bo[0]['DongId'],))[0]); t('chuong',mot(k,"SELECT COUNT(*) FROM DUAN_THONGBAO_NHACVIEC WHERE NguoiTao='he-thong:nhacbs-khnl'")[0]>0)
t('lich su',[y['HanhDong'] for y in sp(k,'LICHSU',da)][:5]==['DUYET','TRINH','TRALAI','TRINH','LUU'])
r2=sp(k,'LAP',da); t('lap ban 3',r2['TrangThai']==4 and r2['PhienBan']==r['PhienBan']+1 and sum(D(str(y['ThanhTien'])) for y in r2['Dong'])==tong); k.rollback()
# 3. chan
def tao(k,da,tt,**kw): r=sp(k,'LAP',da) if tt==2 else sp(k,'DOC',da); return sp(k,'LUU',da,dict(dict(RowVer=r['RowVer'],TuNgay='2026-01-01',DenNgay='2026-12-31',Dong=[],Xoa=[]),**kw))
def c1(): k=K(); r=tao(k,da,tt); duyet(k,'DUYET',da,r['RowVer'])
def c2(): k=K(); tao(k,da,tt); duyet(k,'TRINH',da,'0x0000000000000001')
def c3(): k=K(); r=tao(k,da,tt); r=duyet(k,'TRINH',da,r['RowVer']); duyet(k,'TRALAI',da,r['RowVer'],' ')
def c4(): k=K(); r=tao(k,da,tt); duyet(k,'TRINH',da,r['RowVer']); sp(k,'LUU',da,dict(RowVer=r['RowVer'],Dong=[],Xoa=[]))
def c5(): k=K(); r=tao(k,da,tt); r=duyet(k,'TRINH',da,r['RowVer']); sp(k,'LUU',da,dict(RowVer=r['RowVer'],Dong=[],Xoa=[]))
loi('duyet khi chua trinh',52133,c1); loi('trinh rowver cu',52104,c2); loi('tra lai khong ly do',52130,c3); loi('luu ban cu sau trinh',52104,c4); loi('sua khi cho duyet',52107,c5)
k=K(); z=mot(k,"""SELECT TOP 1 CAST(h.DuAnId AS VARCHAR(36)),CAST(c.Id AS VARCHAR(36)),h.TrangThai,CAST(c.KeHoachId AS VARCHAR(36)) FROM DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI g JOIN DUAN_KEHOACH_CHIPHI_CHITIET c ON c.Id=g.DongKeHoachId AND c.IsDeleted=0 JOIN DUAN_KEHOACH_CHIPHI h ON h.Id=c.KeHoachId AND h.IsDeleted=0 WHERE g.ThanhTienThucTe>0 AND h.TrangThai IN(0,2) AND (SELECT COUNT(*) FROM DUAN_KEHOACH_CHIPHI_CHITIET y WHERE y.KeHoachId=h.Id AND y.IsDeleted=0 AND y.ThanhTien>0)>1"""); k.close(); print('du an co thuc chi',z is not None)
if z:
    def c6(): k=K(); r=tao(k,z[0],z[2],Xoa=[z[1]]); duyet(k,'TRINH',z[0],r['RowVer'])
    loi('bo dong da chi',52135,c6)
    k=K(); r=sp(k,'DOC',z[0]); t('thuc te theo dong',any((y['ThucTe'] or 0)>0 for y in r['Dong'])); k.close()
def c7(v): 
    k=K(); r=tao(k,da,tt); g=str(uuid.uuid4()); c=k.cursor(); c.execute("INSERT DUAN_KEHOACH_CHIPHI_CHITIET(Id,KeHoachId,NhomViecId,NoiDungChi,CachTinhId,ThanhTien,NgayTao,NguoiTao,NgaySua,NguoiSua,IsActived,IsDeleted,IsDauRa,HeSoQuyDoi) SELECT TOP 1 %s,KeHoachId,NhomViecId,N'them sau',0,%s,DATEADD(MINUTE,5,GETDATE()),'thu',GETDATE(),'thu',1,0,0,1 FROM DUAN_KEHOACH_CHIPHI_CHITIET WHERE KeHoachId=%s",(g,v,kh)); r=duyet(k,'TRINH',da,r['RowVer']); r=duyet(k,'DUYET',da,r['RowVer'])
    t('dong 0d them sau con',mot(k,"SELECT IsDeleted FROM DUAN_KEHOACH_CHIPHI_CHITIET WHERE Id=%s",(g,))[0]==False); r=sp(k,'LAP',da); t('lap gom dong 0d',any(y['DongId']==g.upper() for y in r['Dong'])); k.rollback()
c7(0); loi('dong co tien them sau',52136,lambda:c7(5000))
# 4. nguon luc + nhu cau thiet bi
k=K(); ts=goi(k,'sp_DUAN_KHNL_Nguon','TAISAN',da,dict(TuNgay='2026-12-01',DenNgay='2027-02-28')); ns=goi(k,'sp_DUAN_KHNL_Nguon','NHANSU',da,dict(TuNgay='2026-12-01',DenNgay='2027-02-28'))
print('tai san',len(ts),ts[:2]); print('nguoi',len(ns['Nguoi']),'vi tri',len(ns['ViTri']),[x for x in ns['ViTri'] if x['DonGiaGio']][:2],ns['DaPhanBo'],[ {k2:v for k2,v in x.items() if k2 not in('Ten','Id')} for x in ns['Nguoi'] if x['SoDuAnKhac']][:2])
t('khong lo nguyen gia / luong',not any('NguyenGia' in x for x in ts) and not any('Luong' in y for x in ns['Nguoi'] for y in x)); t('an phan bo',goi(k,'sp_DUAN_KHNL_Nguon','NHANSU',da,{},xem=0)['DaPhanBo'] is None)
may=[moi(Tab=2,NoiDung='Máy quét',DVT='Máy',DonViTG='tháng',ThoiGian='3',TaiSanDs=json.dumps([ts[0]['Id']])),moi(Tab=2,NoiDung='Máy thuê',DVT='Máy',Thue=1,BenChoThue='Cty A',TaiSanDs=json.dumps([ts[0]['Id']]),DenNgay='2026-12-20')]
r=tao(k,da,tt,Dong=may+[moi(NoiDung='Chủ trì',NhanSuId=ns['Nguoi'][0]['Id'],ChucVuId=ns['ViTri'][0]['Id'])]); o={y['DongId']:y for y in r['Dong']}
t('luu tai san',o[may[0]['DongId']]['TaiSanDs'] and o[may[1]['DongId']]['TaiSanDs'] is None); t('luu nguoi',any(y['TenNhanSu']==ns['Nguoi'][0]['Ten'] for y in r['Dong']))
t('chua duyet chua chuyen',not [x for x in json.loads(''.join(q_[0] for q_ in (lambda c:(c.execute("EXEC sp_TS_NhuCauKeHoach"),c.fetchall())[1])(k.cursor()))) if x['DuAnId']==da.upper()])
r=duyet(k,'TRINH',da,r['RowVer']); r=duyet(k,'DUYET',da,r['RowVer']); c=k.cursor(); c.execute("EXEC sp_TS_NhuCauKeHoach"); nc=json.loads(''.join(x[0] for x in c.fetchall())); nc=[x for x in nc if x['DongId'] in o]; t('nhu cau sau duyet',len([x for x in nc if x['DongId'] in (may[0]['DongId'],may[1]['DongId'])])==2 and any(x['TaiSan'] for x in nc),nc); t('may ban o du an khac',any(x['KeHoachKhac'] for x in goi(k,'sp_DUAN_KHNL_Nguon','TAISAN',ds[1][0] if ds[1][0]!=da else ds[2][0],dict(TuNgay='2026-02-01',DenNgay='2026-03-01'))))
k.rollback()
loi('tai san la',52120,lambda:tao(K(),da,tt,Dong=[moi(Tab=2,TaiSanDs=json.dumps([str(uuid.uuid4())]))])); loi('nguoi la',52119,lambda:tao(K(),da,tt,Dong=[moi(NhanSuId=str(uuid.uuid4()))]))
k.rollback(); k=K(); t('du lieu DEV khong doi',ck(k)==truoc); print('dat',ok,'sai',sai)
