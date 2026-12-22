import sys,pickle,json,re,uuid; sys.path.insert(0,'DOCUMENTS/DuAn/CongCuThu_CapNhat4Tab')
from t1 import *
from decimal import Decimal as X, ROUND_HALF_UP
import unicodedata
kh,ct,chi=pickle.load(open('/private/tmp/claude-501/s/974738206220/scratchpad/tt/prod.pkl','rb'))
k=kn(); c=k.cursor()
def q(s,*p):
    c.execute(s,p); return c.fetchall() if c.description else c.rowcount
TB=['DUAN_KHTH_NGUONLUC','DUAN_KHTH_NGUONLUC_LS','DUAN_KHTH_DUYET_LS','DUAN_KHTH_PHIENBAN','DUAN_KEHOACH_THUCHIEN','DUAN_KEHOACH_THUCHIEN_LS','DUAN_KEHOACH_CHIPHI','DUAN_KEHOACH_CHIPHI_CHITIET','DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI']
def anh():
    r={t:q(f"select count(*), checksum_agg(binary_checksum(*)) from {t} with(nolock)")[0] for t in TB}; r['cfg']=q("select GiaTri from HT_CAUHINH_CHUNG where Khoa='KHTH_KETOAN_KIEM'"); return r
truoc=anh(); k.rollback()
NL=lambda l,j=None,**a: goi(c,'sp_DUAN_KHTH_NguonLuc',l,j,iNguoi='ceo',iXemHD=1,**a)
DU=lambda l,j=None,ng='ceo',**a: goi(c,'sp_DUAN_KHTH_Duyet',l,j,iNguoi=ng,**a)
kt=[r[0] for r in q("SELECT UserName FROM TAIKHOAN WHERE ISNULL(IsDeleted,0)=0 AND LOWER(UserName) not in('admin','ceo') AND dbo.fn_HT_QuyenHieuLuc_Ma(UserName,'duan_ketoankiemkhcontroller')&1=1")]; k.rollback()
print('Kế toán DEV',kt)
def nhom(t):
    t=t.lower()
    if re.search('thuê|máy|thiết bị',t) and 'khoán' not in t: return 'MM'
    return 'CK' if re.search('chi phí|mua sắm|vật tư|công tác|khách sạn|xe|ăn|điện|vận chuyển|khác',t) else 'NS'
def dong(r):
    sl,tg,dg,tt=[float(r[x] or 0) for x in('SL','TG','DG','TT')]; g=nhom(r['NoiDungChi'] or ''); o=dict(Nhom=g,NoiDung=r['NoiDungChi'],DVT=r['DVT'],CachTinh='SANPHAM',KhoiLuong=sl,DonGia=dg,Thue=g=='MM')
    if tt and abs(sl*dg-tt)>1:
        if tg and abs(sl*tg*dg-tt)<=1: o.update(CachTinh='THOIGIAN',ThoiGian=tg,DvThoiGian='NGAY')
        elif sl: o['DonGia']=round(tt/sl,4)
        else: o.update(KhoiLuong=1,DonGia=tt)
    return o
def tinh(o): return int((X(str(round(o['KhoiLuong'],4)))*(X(str(o['ThoiGian'])) if o['CachTinh']=='THOIGIAN' else 1)*X(str(round(o['DonGia'],4)))).quantize(X(1),ROUND_HALF_UP))
kq=[];
def ok(m,t,d,g=''):
    kq.append((m,t,bool(d)));
    if not d: print('SAI',m,t,g)
for h in kh:
    m=h['MaDuAn']; R=[r for r in ct if r['KeHoachId']==h['Id'] and (r['NoiDungChi'] or '').strip()]; O=[dong(r) for r in R]
    if not O or not sum(tinh(o) for o in O): print(m,'bỏ qua: tổng 0đ'); continue
    try:
        q("UPDATE HT_CAUHINH_CHUNG SET GiaTri=N'{\"BatBuoc\":true}' WHERE Khoa='KHTH_KETOAN_KIEM'")
        DU('DIEUCHINH',{'LyDo':'thử số thật'},iSuaDuoc=1)
        p=NL('DOC')['PhienLuu']; d=NL('LUU',{'PhienLuu':p,'Dong':O}); g=d['Dong']
        ok(m,'lưu đủ dòng',len(g)==len(O),(len(g),len(O)))
        ok(m,'thành tiền từng dòng',all(int(a['ThanhTien'])==tinh(b) for a,b in zip(g,O)),[(a['NoiDung'],a['ThanhTien'],tinh(b)) for a,b in zip(g,O) if int(a['ThanhTien'])!=tinh(b)][:3])
        tp=sum(r['TT'] or 0 for r in R); tm=sum(a['ThanhTien'] for a in g); tp2=sum(b['TT'] or 0 for b in R if b['TT']); du=sum(a['ThanhTien'] for a,b in zip(g,R) if not b['TT'])
        ok(m,'tổng khớp PROD',abs(tm-du-tp2)<=60*len(R),(tm,du,tp2))
        n0=q("select count(*) from DUAN_THONGBAO_NHACVIEC where NguoiTao='he-thong:nhacbs-khth-ketoan'")[0][0]
        e=DU('TRINH',iSuaDuoc=1); n1=q("select count(*) from DUAN_THONGBAO_NHACVIEC where NguoiTao='he-thong:nhacbs-khth-ketoan'")[0][0]
        ok(m,'trình → chờ duyệt + chuông Kế toán',e['TrangThai']=='CHODUYET' and n1>n0,(e['TrangThai'],n0,n1))
        e=DU('KTKIEM',{'Dat':False,'LyDo':'Thiếu báo giá'},kt[0]); ok(m,'Cần sửa → trả lại',e['TrangThai']=='YEUCAUDC' and e['LyDoTraLai'].startswith('Kế toán:'),e.get('LyDoTraLai'))
        p=NL('DOC')['PhienLuu']; g=NL('DOC')['Dong']; d=NL('LUU',{'PhienLuu':p,'Dong':g}); ok(m,'sửa lại sau trả: tổng giữ nguyên',sum(a['ThanhTien'] for a in d['Dong'])==tm)
        e=DU('TRINH',iSuaDuoc=1); ok(m,'trình lại: phải kiểm lại',not e.get('KeToanKiem'),e.get('KeToanKiem'))
        e=DU('KTKIEM',{'Dat':True},kt[0]); ok(m,'Đạt: hiện người kiểm, vẫn chờ',e['TrangThai']=='CHODUYET' and e['KeToanKiem']['Nguoi']==kt[0])
        e=DU('DUYET',iLaAdmin=1); ok(m,'duyệt sau Đạt',e['TrangThai']=='DADUYET')
        t=q("select CAST(TongChiPhiKeHoach as float) from DUAN_KEHOACH_CHIPHI where DuAnId=%s and IsDeleted=0",D); ok(m,'tổng kế hoạch chi phí = tổng tab 04',abs(t[0][0]-tm)<=1,(t,tm))
        # khoản chi thật gắn đúng dòng
        mp={str(b['Id']).upper():r for b,r in zip(R,[x for x in q("select CAST(DongKeHoachId AS VARCHAR(36)),CAST(Id AS VARCHAR(36)) from DUAN_KHTH_NGUONLUC where DuAnId=%s order by ThuTu",D)])}
        C=[x for x in chi if str(x['Dong']).upper() in mp]; dachi={};ck={}
        ok(m,'mọi dòng có dòng kế hoạch chi phí',all(v[0] for v in mp.values()))
        for i,x in enumerate(C):
            t=1 if i%3 else 0; v=mp[str(x['Dong']).upper()]
            q("INSERT DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI(Id,DongKeHoachId,NoiDungChi,ThanhTienThucTe,TrangThaiId) VALUES(%s,%s,%s,%s,%s)",str(uuid.uuid4()),v[0],x['NoiDungChi'],x['TT'],t)
            z=dachi if t else ck; z[v[1].upper()]=z.get(v[1].upper(),0)+x['TT']
        g=NL('DOC')['Dong']; ok(m,f'đã chi / chờ duyệt theo dòng',all(abs((a['ThucTe'] or 0)-dachi.get(a['Id'].upper(),0))<1 and abs((a['CamKet'] or 0)-ck.get(a['Id'].upper(),0))<1 for a in g))
        k.rollback()
        # hai ca bị chặn, mỗi ca một giao dịch
        DU('DIEUCHINH',{'LyDo':'thử'},iSuaDuoc=1); p=NL('DOC')['PhienLuu']
        x=next((a for a in O if a['Nhom']!='CK'),None)
        if x:
            bd=unicodedata.normalize('NFD',x['NoiDung']); bd=''.join(z for z in bd if not unicodedata.combining(z)).replace('Đ','D').replace('đ','d').upper()
            e=loi(lambda: NL('LUU',{'PhienLuu':p,'Dong':[a for a in O if a['Nhom']!='CK']+[dict(x,Nhom='CK',NoiDung=' '+bd+' ')]})); ok(m,f'chặn trùng «{bd.strip()}»','trùng khoản đã lập' in e,e[:120])
        k.rollback()
        q("UPDATE HT_CAUHINH_CHUNG SET GiaTri=N'{\"BatBuoc\":true}' WHERE Khoa='KHTH_KETOAN_KIEM'"); DU('DIEUCHINH',{'LyDo':'thử'},iSuaDuoc=1); p=NL('DOC')['PhienLuu']; NL('LUU',{'PhienLuu':p,'Dong':O}); DU('TRINH',iSuaDuoc=1)
        e=loi(lambda: DU('DUYET',iLaAdmin=1)); ok(m,'chặn duyệt khi Kế toán chưa kiểm','Kế toán chưa kiểm' in e,e[:120]); k.rollback()
        print(m,len(O),'dòng',{z:sum(1 for a in O if a['Nhom']==z) for z in('NS','MM','CK')},f'{tm:,.0f}','khoản chi',len(C))
    except Exception as e: ok(m,'chạy hết luồng',False,str(e)[:300]); k.rollback()
k.rollback(); sau=anh(); print('DEV không đổi:',truoc==sau,[t for t in truoc if truoc[t]!=sau[t]]); k.rollback()
print(sum(d for *_,d in kq),'/',len(kq),'đạt')
