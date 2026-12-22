"""Thử DEV các mục bổ sung KHTH 16/12 trên dự án thử «Test PCDA 02»; ghi thật trên DEV rồi trả về đúng trạng thái cũ (cuối tệp)."""
import sys, json; sys.dont_write_bytecode = True; sys.path.insert(0, 'DOCUMENTS/DuAn/CongCuThu_CapNhat4Tab')
from t1 import *
k = kn(); c = k.cursor()
def q(s, *p):
    c.execute(s, p)
    return c.fetchall() if c.description else None
def dd(): return goi(c, 'sp_DUAN_KHTH_Duyet', 'DOC', iNguoi='ceo')
kh = q("SELECT TOP 1 CAST(Id AS VARCHAR(36)), TrangThai, NguoiDuyet, NgayDuyet, LyDoKhongDuyet FROM DUAN_KEHOACH_CHIPHI WHERE DuAnId=%s AND IsDeleted=0 ORDER BY PhienBan DESC, NgaySua DESC", D)[0]
ls0 = q("SELECT ISNULL(MAX(Id),0) FROM DUAN_KHTH_DUYET_LS")[0][0]; pb0 = q("SELECT CAST(Id AS VARCHAR(36)) FROM DUAN_KHTH_PHIENBAN WHERE DuAnId=%s", D)
nh0 = q("SELECT GETDATE()")[0][0]
print('kế hoạch', kh[1:], 'trạng thái', dd()['TrangThai'])
kt = [r[0] for r in q("SELECT TOP 3 UserName FROM TAIKHOAN WHERE ISNULL(IsDeleted,0)=0 AND LOWER(UserName)<>'admin' AND dbo.fn_HT_QuyenHieuLuc_Ma(UserName,'duan_ketoankiemkhcontroller')&1=1")]
khong = q("SELECT TOP 1 UserName FROM TAIKHOAN WHERE ISNULL(IsDeleted,0)=0 AND UserName NOT IN ('admin','ceo') AND dbo.fn_HT_QuyenHieuLuc_Ma(UserName,'duan_ketoankiemkhcontroller')&1=0")[0][0]
print('người có chức năng kế toán kiểm:', kt, '· không có:', khong)
kq = []
def ok(ten, dk): kq.append((ten, dk)); print(('ĐẠT ' if dk else 'SAI ') + ten)
try:
    r = goi(c, 'sp_DUAN_KHTH_NguonLuc', 'DOC', iNguoi='ceo', iXemHD=1)
    ok('cấp bậc có đơn giá giờ', all('DonGiaGio' in x for x in r['CapBac']) and any(x.get('DonGiaGio') for x in r['CapBac']))
    ok('tài sản có Hong + danh sách', all('Hong' in x for x in r['TaiSan']) and isinstance(r.get('TaiSanCt'), list))
    ok('dòng có CamKet', all('CamKet' in x for x in r['Dong']) or not r['Dong'])
    print('  ', len(r['Dong']), 'dòng ·', len(r['TaiSan']), 'loại TS ·', len(r['TaiSanCt']), 'tài sản')
    if dd()['TrangThai'] == 'DADUYET': goi(c, 'sp_DUAN_KHTH_Duyet', 'DIEUCHINH', {'LyDo': 'thử Kế toán kiểm tra'}, iNguoi='ceo', iSuaDuoc=1); k.commit()
    r = goi(c, 'sp_DUAN_KHTH_NguonLuc', 'DOC', iNguoi='ceo', iXemHD=1); dong = r['Dong']; ns = [x for x in dong if x['Nhom'] == 'NS']
    if ns:
        ck = dict(ns[0]); ck.update(Id=None, Nhom='CK', NoiDung='  ' + ns[0]['NoiDung'].upper() + ' ')
        e = loi(lambda: goi(c, 'sp_DUAN_KHTH_NguonLuc', 'LUU', {'PhienLuu': r['PhienLuu'], 'Dong': dong + [ck]}, iNguoi='ceo', iXemHD=1)); k.rollback()
        ok('CK trùng NS bị chặn: ' + e.strip()[:90], 'trùng khoản đã lập' in e)
        ck['NoiDung'] = 'Chi phí in ấn hồ sơ'; r2 = goi(c, 'sp_DUAN_KHTH_NguonLuc', 'LUU', {'PhienLuu': r['PhienLuu'], 'Dong': dong + [ck]}, iNguoi='ceo', iXemHD=1); k.rollback()
        ok('CK khác nội dung lưu được', len(r2['Dong']) == len(dong) + 1)
    st = dd()['TrangThai']
    if st in ('NHAP', 'YEUCAUDC', 'DIEUCHINH'):
        goi(c, 'sp_DUAN_KHTH_Duyet', 'TRINH', iNguoi='ceo', iSuaDuoc=1); k.commit()
        n = q("SELECT COUNT(*) FROM DUAN_THONGBAO_NHACVIEC WHERE NguoiTao='he-thong:nhacbs-khth-ketoan' AND NgayTao>=%s", nh0)[0][0]
        ok(f'trình → chuông Kế toán ({n})', n >= len(kt) and dd()['TrangThai'] == 'CHODUYET')
        e = loi(lambda: goi(c, 'sp_DUAN_KHTH_Duyet', 'KTKIEM', {'Dat': True}, iNguoi=khong)); k.rollback(); ok('người không có chức năng bị chặn', 'chưa được giao' in e)
        n0 = q("SELECT COUNT(*) FROM DUAN_THONGBAO_NHACVIEC WHERE (TieuDe LIKE N'%%chờ bạn duyệt%%' OR NguoiTao='he-thong:nhacbs-khcp-duyet') AND NgayTao>=%s", nh0)[0][0]; ok(f'trình → người duyệt CHƯA nhận chuông ({n0})', n0 == 0)
        e = loi(lambda: goi(c, 'sp_DUAN_KHTH_Duyet', 'DUYET', iNguoi='ceo', iLaAdmin=1)); k.rollback(); ok('duyệt khi Kế toán chưa kiểm bị chặn', 'Kế toán chưa kiểm' in e)
        e = loi(lambda: goi(c, 'sp_DUAN_KHTH_Duyet', 'KTKIEM', {'Dat': False}, iNguoi=kt[0])); k.rollback(); ok('Cần sửa thiếu lý do bị chặn', 'Ghi nội dung' in e)
        d = goi(c, 'sp_DUAN_KHTH_Duyet', 'KTKIEM', {'Dat': True, 'LyDo': 'Đơn giá khớp bảng lương'}, iNguoi=kt[0]); k.commit()
        ok('Kế toán Đạt: vẫn chờ duyệt + hiện người kiểm', d['TrangThai'] == 'CHODUYET' and (d.get('KeToanKiem') or {}).get('Nguoi') == kt[0])
        n2 = q("SELECT COUNT(*) FROM DUAN_THONGBAO_NHACVIEC WHERE NguoiTao='he-thong:nhacbs-khth-ketoan' AND TieuDe LIKE N'Kế toán đã kiểm%%' AND NgayTao>=%s", nh0)[0][0]
        ok(f'Đạt → chuông người duyệt ({n2})', n2 >= 1)
        d = goi(c, 'sp_DUAN_KHTH_Duyet', 'DUYET', iNguoi='ceo', iLaAdmin=1); ok('sau khi Kế toán đạt, duyệt được (thử rồi hoàn tác)', d['TrangThai'] == 'DADUYET'); k.rollback()
        d = goi(c, 'sp_DUAN_KHTH_Duyet', 'KTKIEM', {'Dat': False, 'LyDo': 'Thiếu báo giá thuê'}, iNguoi=kt[0]); k.commit()
        ok('Kế toán Cần sửa → yêu cầu điều chỉnh + lý do', d['TrangThai'] == 'YEUCAUDC' and (d.get('LyDoTraLai') or '').startswith('Kế toán:'))
        d = goi(c, 'sp_DUAN_KHTH_Duyet', 'HUYDC', iNguoi='ceo', iSuaDuoc=1); k.commit(); ok('bỏ điều chỉnh → về đã duyệt', d['TrangThai'] == 'DADUYET')
    else: print('  bỏ qua luồng duyệt: trạng thái', st)
finally:
    k.rollback()
    q("DELETE DUAN_KHTH_DUYET_LS WHERE Id>%s AND DuAnId=%s", ls0, D)
    q("DELETE DUAN_KHTH_PHIENBAN WHERE DuAnId=%s" + ("" if not pb0 else " AND CAST(Id AS VARCHAR(36)) NOT IN (" + ",".join("'%s'" % x[0] for x in pb0) + ")"), D)
    q("UPDATE DUAN_KEHOACH_CHIPHI SET TrangThai=%s, NguoiDuyet=%s, NgayDuyet=%s, LyDoKhongDuyet=%s WHERE Id=%s", kh[1], kh[2], kh[3], kh[4], kh[0])
    q("DELETE DUAN_THONGBAO_NHACVIEC WHERE NgayTao>=%s AND (NguoiTao IN ('he-thong:nhacbs-khth-ketoan','he-thong:nhacbs-khcp-duyet') OR Url LIKE %s)", nh0, '%' + D + '%')
    k.commit(); print('đã trả DEV về như cũ; trạng thái', dd()['TrangThai'])
print(sum(1 for _, d in kq if d), '/', len(kq), 'đạt')
