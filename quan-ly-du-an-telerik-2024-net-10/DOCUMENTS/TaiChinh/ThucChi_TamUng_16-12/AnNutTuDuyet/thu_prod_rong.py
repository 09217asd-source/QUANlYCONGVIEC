"""16/12/2026 — thử rộng trên PROD (chủ dự án «Cho chạy»). Mỗi dự án một giao dịch, HOÀN TÁC; cuối kiểm bảng chia không đổi.
A. đọc mọi dự án dưới hienltt: công thức thưởng / công ty / lý do; B. dự án đủ điều kiện: hienltt Trình → tự Duyệt bị chặn →
TuTrinh 1 (hienltt) / 0 (ceo) → Trả lại thiếu lý do bị chặn → Trả lại → Trình lại → ceo Duyệt → Trình khi đã duyệt bị chặn → Mở lại → lịch sử;
C. dự án có lý do: Trình bị chặn; D. kimnta bị chặn đọc."""
import sys,time; sys.dont_write_bytecode=True; sys.path.insert(0,'DOCUMENTS/TaiChinh/KeHoachDaDuyet_16-12/thu')
from ktc import *
cn=mo('QUANLYDUAN_2024'); c=cn.cursor()
def dem():
    c.execute("select (select count(*) from DUAN_CHIA_TIETKIEM),(select count(*) from DUAN_CHIA_TIETKIEM_LS)"); r=c.fetchone(); cn.rollback(); return r
truoc=dem()
c.execute("select cast(Id as varchar(36)),MaDuAn from DUAN_QUANLYDUAN where isnull(IsDeleted,0)=0"); ds=c.fetchall(); cn.rollback()
def L(lenh,i,u,ly=None):
    q="exec sp_DUAN_ChiPhiSoSanh %s,%s,%s,1,2"+(",@iLyDo=%s" if ly else ""); return js(c,q,(lenh,i,u)+((ly,) if ly else ()))
def loi(f):
    try: f(); return None
    except Exception as e:
        if '1205' in str(e): raise
        return str(e)[:90]
def lap(f):
    for k in range(5):
        try: r=f(); cn.rollback(); return r
        except Exception as e:
            cn.rollback()
            if '1205' not in str(e): raise
            time.sleep(3+k*3)
    raise Exception('khoá 5 lần')
sai=[];B=[];Cc=[]
for i,m in ds:
    x=lap(lambda: L('DOC',i,'hienltt')); ch=x['Chia']; t=x['Tong']
    tk,th,ct,ly=ch.get('TietKiem') or 0,ch.get('Thuong') or 0,ch.get('CongTy') or 0,ch.get('LyDoChua')
    if not ly and tk>0 and th!=round(tk*ch['TyLe']/100): sai.append((m,'thưởng',tk,th))
    if not ly and tk>0 and ct!=tk-th: sai.append((m,'công ty',ct))
    if (ly or tk<=0) and (th or ct): sai.append((m,'có tiền khi không được',th,ct))
    if (t.get('KeHoach') or 0)<=0 and not ly: sai.append((m,'chưa KH mà không lý do'))
    if ly: Cc.append((i,m))
    else: B.append((i,m,th))
print('A đọc',len(ds),'dự án; tính được',len(B),'; có lý do',len(Cc),'; sai:',sai,flush=True)
def luong(i,th):
    r={}
    L('CHIA_TRINH',i,'hienltt'); r['tu_duyet_chan']=loi(lambda: L('CHIA_DUYET',i,'hienltt')) is not None
    cn.rollback(); L('CHIA_TRINH',i,'hienltt')
    g=L('DOC',i,'hienltt')['Chia'].get('BanGhi') or {}; r['TT']=g.get('TrangThai'); r['tu']=g.get('TuTrinh'); r['so']=g.get('Thuong')==th
    r['ceo_tu']=(L('DOC',i,'ceo')['Chia'].get('BanGhi') or {}).get('TuTrinh')
    r['tl_thieu_lydo_chan']=loi(lambda: L('CHIA_TRALAI',i,'ceo')) is not None
    cn.rollback(); L('CHIA_TRINH',i,'hienltt'); L('CHIA_TRALAI',i,'ceo','thử'); r['sau_tl']=(L('DOC',i,'hienltt')['Chia'].get('BanGhi') or {}).get('TrangThai')
    L('CHIA_TRINH',i,'hienltt'); L('CHIA_DUYET',i,'ceo'); r['sau_duyet']=(L('DOC',i,'hienltt')['Chia'].get('BanGhi') or {}).get('TrangThai')
    r['trinh_da_duyet_chan']=loi(lambda: L('CHIA_TRINH',i,'hienltt')) is not None
    cn.rollback(); L('CHIA_TRINH',i,'hienltt'); L('CHIA_DUYET',i,'ceo'); L('CHIA_MOLAI',i,'ceo','thử'); r['sau_ml']=(L('DOC',i,'hienltt')['Chia'].get('BanGhi') or {}).get('TrangThai')
    r['ls']=len(L('CHIA_LS',i,'hienltt') or []); return r
kq=[]
for i,m,th in B:
    try: kq.append((m,lap(lambda: luong(i,th))))
    except Exception as e: kq.append((m,{'loi':str(e)[:100]}))
ok=lambda r: r.get('tu_duyet_chan') and r.get('TT')==1 and r.get('tu')==1 and r.get('ceo_tu')==0 and r.get('so') and r.get('tl_thieu_lydo_chan') and r.get('sau_tl')==3 and r.get('sau_duyet')==2 and r.get('trinh_da_duyet_chan') and r.get('sau_ml') in (0,1,3)
print('B luồng',len(kq),'dự án; đạt',sum(1 for m,r in kq if ok(r)),flush=True)
for m,r in kq:
    if not ok(r): print('  KHÔNG ĐẠT',m,r)
if kq: print('  mẫu',kq[0])
cc=[(m,lap(lambda: loi(lambda: L('CHIA_TRINH',i,'hienltt')))) for i,m in Cc]
print('C có lý do',len(cc),'; trình bị chặn',sum(1 for m,e in cc if e),'; lọt:',[m for m,e in cc if not e])
d=lap(lambda: loi(lambda: L('DOC',ds[0][0],'kimnta'))); print('D kimnta:', 'bị chặn' if d else 'LỌT')
sau=dem(); print('bảng chia trước',truoc,'sau',sau,'KHÔNG ĐỔI' if truoc==sau else 'ĐỔI!!')
