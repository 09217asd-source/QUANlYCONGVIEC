import sys,pickle,collections; sys.path.insert(0,'/Users/hidayapplestore/rose/quan-ly-du-an/DOCUMENTS/TaiChinh/KeHoachDaDuyet_16-12/thu')
from ktc import *
k=mo('QUANLYDUAN_2024'); c=k.cursor(as_dict=True)
def q(s,*p):
    c.execute(s,p); return c.fetchall()
kh=q("select CAST(h.Id AS VARCHAR(36)) Id, CAST(h.DuAnId AS VARCHAR(36)) DuAnId, d.MaDuAn, h.TongChiPhiKeHoach Tong from DUAN_KEHOACH_CHIPHI h join DUAN_QUANLYDUAN d on d.Id=h.DuAnId where h.IsDeleted=0")
ct=q("select CAST(t.Id AS VARCHAR(36)) Id, CAST(t.KeHoachId AS VARCHAR(36)) KeHoachId, t.NoiDungChi, t.DVT, CAST(t.SoNhanSu as float) NS, CAST(t.KhoiLuong as float) KL, CAST(t.SoLuong as float) SL, CAST(t.ThoiGian as float) TG, CAST(t.DonGia as float) DG, CAST(t.ThanhTien as float) TT from DUAN_KEHOACH_CHIPHI_CHITIET t join DUAN_KEHOACH_CHIPHI h on h.Id=t.KeHoachId where ISNULL(t.IsDeleted,0)=0 and h.IsDeleted=0")
chi=q("select CAST(KeHoachId AS VARCHAR(36)) KeHoachId, CAST(DongKeHoachId AS VARCHAR(36)) Dong, NoiDungChi, NgayChi, CAST(ThanhTienThucTe as float) TT, TrangThaiId from DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI")
pickle.dump((kh,ct,chi),open('/private/tmp/claude-501/s/974738206220/scratchpad/tt/prod.pkl','wb'))
print(len(kh),len(ct),len(chi))
def th(r):
    f=lambda x:x or 0; b=f(r['DG'])
    for ten,v in (('0',0),('DG',b),('KL*DG',f(r['KL'])*b),('SL*DG',f(r['SL'])*b),('NS*DG',f(r['NS'])*b),('NS*KL*DG',f(r['NS'])*f(r['KL'])*b),('SL*TG*DG',f(r['SL'])*f(r['TG'])*b),('NS*TG*DG',f(r['NS'])*f(r['TG'])*b),('NS*SL*TG*DG',f(r['NS'])*f(r['SL'])*f(r['TG'])*b)):
        if abs(v-f(r['TT']))<=1: return ten
    return 'khác'
print(collections.Counter(th(r) for r in ct)); print([ (r['NoiDungChi'],r['NS'],r['KL'],r['SL'],r['TG'],r['DG'],r['TT']) for r in ct if th(r)=='khác'][:8])
print('khoản chi nối đúng dòng đang dùng', sum(1 for x in chi if x['Dong'] in {r['Id'] for r in ct}))
print('trùng tên trong một kế hoạch:')
for h in kh:
    n=collections.Counter((r['NoiDungChi'] or '').strip().lower() for r in ct if r['KeHoachId']==h['Id']); t=[a for a,b in n.items() if b>1]
    if t: print(' ',h['MaDuAn'],t)
print('== tài sản'); 
for r in q("select l.TenGoi, count(*) SoDong, sum(isnull(nullif(s.SoLuong,0),1)) Tong, sum(case when s.DuAnHienTaiId is not null then isnull(nullif(s.SoLuong,0),1) else 0 end) ODuAn, sum(case when isnull(s.TrangThaiId,1)<>1 then isnull(nullif(s.SoLuong,0),1) else 0 end) Hong, sum(case when s.NguyenGia>0 and s.TyLeKhauHao>0 then 1 else 0 end) CoKhauHao from THONGTINTAISAN s left join DM_LOAITAISAN l on l.Id=s.LoaiTaiSanId where isnull(s.IsDeleted,0)=0 group by l.TenGoi order by 3 desc"): print(' ',tuple(r.values()))
print('trạng thái lạ',q("select s.TrangThaiId,t.TenGoi,count(*) n from THONGTINTAISAN s left join SYS_TRANGTHAITAISAN t on t.Id=s.TrangThaiId where isnull(s.IsDeleted,0)=0 group by s.TrangThaiId,t.TenGoi"))
print('cấp bậc',[(r['Ten'],float(r['DonGia']) if r['DonGia'] is not None else None) for r in q("select Ten,DonGia from dbo.fn_DUAN_DonGiaCapBac() order by ThuTu")])
print('vai trò KE_TOAN',q("select Ma,TenGoi from VAITRO where Ma in ('KE_TOAN','ADMIN_TOANQUYEN')") if q("select object_id('VAITRO') o")[0]['o'] else '?')
kt={r['UserName'].lower() for r in q("select UserName from TAIKHOAN where isnull(IsDeleted,0)=0 and dbo.fn_HT_QuyenHieuLuc_Ma(UserName,'ketoan_dinhmucchiphicontroller')&1=1")}
print('người đang có quyền Định mức chi phí (tham khảo)',sorted(kt))
for h in kh:
    a=sorted(r['UserName'].lower() for r in q("select UserName from dbo.fn_DUAN_KHCP_NguoiDuyet(%s)",h['DuAnId'])); print(' duyệt',h['MaDuAn'],a)
k.rollback()
