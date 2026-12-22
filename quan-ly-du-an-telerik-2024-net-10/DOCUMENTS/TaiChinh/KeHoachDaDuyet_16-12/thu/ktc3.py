import sys,hashlib;sys.path.insert(0,'/Users/hidayapplestore/rose/quan-ly-du-an/DOCUMENTS/TaiChinh/KeHoachDaDuyet_16-12/thu')
from ktc import *
D='DOCUMENTS/TaiChinh/KeHoachDaDuyet_16-12/';V='QUANLYDUAN_2024_DEV';T=['sp_TC_KeHoachNam_TongHop','sp_TC_KeHoachPhong','sp_TC_KeHoachChi','sp_TC_Chi','sp_TC_PhanBoCP','sp_HT_BanLamViec_TongHop']
def ch():
    c=mo().cursor();o={}
    for t in T:
        c.execute("select object_definition(object_id(%s))",(t,));d=c.fetchone()[0];o[t]=(hashlib.md5(d.strip().encode('utf-16le')).hexdigest()[:8],'fn_DUAN_KeHoachHieuLuc' in d,'fn_TC_TyLeCongTy' in d)
    return o
a=ch();chay(V,D+f'phuchoi_{V}.sql');b=ch();chay(V,D+f'sua_{V}.sql');e=ch()
print('sửa',a);print('phục hồi',b);print('sửa lại trùng',a==e)
r={n:js(mo().cursor(),*Q[n]) for n in('nam','chi')};print('chạy lại ok',[type(x).__name__ for x in r.values()])
# PROD chỉ đọc: kế hoạch nào đổi số nếu áp
c=mo('QUANLYDUAN_2024').cursor()
c.execute("select d.MaDuAn,k.TrangThai,k.TongChiPhiKeHoach from DUAN_KEHOACH_CHIPHI k join DUAN_QUANLYDUAN d on d.Id=k.DuAnId where k.IsDeleted=0 and isnull(k.TrangThai,0)<>2");print('PROD chưa duyệt',c.fetchall())
c.execute("select count(*) from DUAN_KHTH_NGUONLUC");print('PROD dòng dự toán',c.fetchone())
