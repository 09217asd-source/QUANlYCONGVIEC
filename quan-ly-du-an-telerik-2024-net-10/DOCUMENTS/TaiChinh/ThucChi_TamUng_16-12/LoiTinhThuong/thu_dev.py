"""DEV: dựng lại lỗi (bỏ phân bổ 1 tháng có bảng lương, trong giao dịch HOÀN TÁC) + so kết quả trước/sau."""
import sys; sys.dont_write_bytecode=True
sys.path.insert(0,'DOCUMENTS/TaiChinh/KeHoachDaDuyet_16-12/thu')
from ktc import *
cn=mo(); c=cn.cursor()
def tc():
    c.execute("select cast(Id as varchar(36)),MaDuAn from DUAN_QUANLYDUAN where IsDeleted=0"); r={}
    for i,m in c.fetchall():
        for n,q,p in(('ss',"exec sp_DUAN_ChiPhiSoSanh 'DOC',%s,'ceo',1,2",(i,)),('nc',"exec sp_DUAN_KHCP_NhomChi @iLenh='CT_LUONG',@iDuAnId=%s,@iChiDuAnDuocPhanCong=0,@iMucXem=2",(i,))):
            try: r[m,n]=js(c,q,p)
            except Exception as e: r[m,n]='LOI '+str(e)[:40]; cn.rollback()
    return r
def dung_loi():
    c.execute("select top 1 p.Nam,p.Thang,cast(p.DuAnId as varchar(36)) from DUAN_PHANBO_CHIPHINHANSU p join HR_BANGLUONG_THANG b on b.Nam=p.Nam and b.Thang=p.Thang and b.IsDeleted=0 where p.IsDeleted=0 and p.Loai='DUAN' and p.DuAnId is not null and p.SoGio>0 order by p.Nam desc,p.Thang desc"); n,t,da=c.fetchone()
    c.execute("update DUAN_PHANBO_CHIPHINHANSU set IsDeleted=1 where Nam=%s and Thang=%s",(n,t))
    try: x=js(c,"exec sp_DUAN_ChiPhiSoSanh 'DOC',%s,'ceo',1,2",(da,)); kq='OK thực tế %s'%x['Tong']['ThucTe']
    except Exception as e: kq='LỖI '+str(e)[:70]
    cn.rollback(); return f'{t}/{n}',kq
a=tc(); cn.rollback(); print('trước:',dung_loi(), sum(isinstance(x,str) for x in a.values()),'lỗi')
chay('QUANLYDUAN_2024_DEV','DOCUMENTS/TaiChinh/ThucChi_TamUng_16-12/LoiTinhThuong/sua_QUANLYDUAN_2024_DEV.sql')
b=tc(); cn.rollback(); print('sau:',dung_loi(), sum(isinstance(x,str) for x in b.values()),'lỗi')
d=[(k,lech(a[k],b[k])[:3]) for k in a if k in b and a[k]!=b[k]]; print('khác',len(d),'/',len(a),d[:5])
# dựng đúng điều kiện lỗi PROD: người khoán / CTV có chấm công dự án trong tháng có bảng lương chưa ghi phân bổ
def dk(cu):
    if cu:
        for lo in re.split(r'^\s*GO\s*$',open('DOCUMENTS/TaiChinh/ThucChi_TamUng_16-12/LoiTinhThuong/phuchoi_QUANLYDUAN_2024_DEV.sql').read(),flags=re.M):
            if lo.strip(): c.execute(lo)
    c.execute("select top 1 cast(DuAnId as varchar(36)) from DUAN_PHANBO_CHIPHINHANSU where Nam=2026 and Thang=11 and IsDeleted=0 and Loai='DUAN' and DuAnId is not null and SoGio>0"); da=c.fetchone()[0]
    c.execute("select top 1 cast(NhanSuId as varchar(36)) from HR_BANGLUONG_THANG where Nam=2026 and Thang=11 and IsDeleted=0"); ns=c.fetchone()[0]
    c.execute("update THONGTINNHANSU set LoaiNhanVienId=3 where Id=%s",(ns,))
    c.execute("update HR_NHANSU_DIENBIEN_LOAI set LoaiNhanVienId=3 where NhanSuId=%s",(ns,))
    c.execute("if object_id('HR_LUONGKHOAN_THANG') is not null and not exists(select 1 from HR_LUONGKHOAN_THANG where NhanSuId=%s and Nam=2026 and Thang=11 and IsDeleted=0) begin declare @x uniqueidentifier=(select top 1 Id from HR_LUONGKHOAN_THANG where IsDeleted=0); if @x is not null update HR_LUONGKHOAN_THANG set NhanSuId=%s,Nam=2026,Thang=11 where Id=@x end",(ns,ns))
    c.execute("declare @y uniqueidentifier=(select top 1 Id from CHAMCONGNHANSUCHINHLY where isnull(IsDeleted,0)=0 and DuAnId is not null); update CHAMCONGNHANSUCHINHLY set NhanSuId=%s,NgayChamCong='2026-11-10' where Id=@y",(ns,))
    c.execute("update DUAN_PHANBO_CHIPHINHANSU set IsDeleted=1 where Nam=2026 and Thang=11")
    try: kq=js(c,"exec sp_DUAN_ChiPhiSoSanh 'DOC',%s,'ceo',1,2",(da,))['Tong']['ThucTe']
    except Exception as e: kq='LỖI '+str(e)[:70]
    cn.rollback(); return kq
print('đúng điều kiện PROD — bản cũ:',dk(1)); print('đúng điều kiện PROD — bản mới:',dk(0))
