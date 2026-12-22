"""Thử DEV sp_TS_NHUCAU + lệnh NHANSU trong một giao dịch rồi HOÀN TÁC (chạy ở gốc repo: python3 -B …)."""
import sys, json; sys.path.insert(0, 'DOCUMENTS/DuAn/CongCuThu_CapNhat4Tab')
from t1 import *
k = kn(); c = k.cursor(); kq = []
def ok(t, d): kq.append(d); print(('ĐẠT ' if d else 'SAI ') + t)
def ts(l, j, u='ceo'):
    c.execute("EXEC dbo.sp_TS_NHUCAU @iLenh=%s, @iJson=%s, @iNguoi=%s", (l, json.dumps(j), u)); return json.loads(''.join(r[0] for r in c.fetchall()))
def cua(d): return [x for x in d['Ds'] if x['DuAnId'].upper() == D]
def dung():  # lập + trình + kiểm + duyệt dự án thử có 2 dòng máy
    L = 'sp_DUAN_KHTH_Duyet'
    if goi(c, L, 'DOC', iNguoi='ceo')['TrangThai'] == 'DADUYET': goi(c, L, 'DIEUCHINH', {'LyDo': 'thử'}, iNguoi='ceo', iSuaDuoc=1)
    r = goi(c, 'sp_DUAN_KHTH_NguonLuc', 'DOC', iNguoi='ceo', iXemHD=1); loai = r['TaiSan'][0]['Id']
    may = lambda n, thue, kl, dg: dict(Id=str(uuid.uuid4()), Nhom='MM', NoiDung=n, DVT='Máy', KhoiLuong=kl, CachTinh='THOIGIAN', DvThoiGian='THANG', ThoiGian=3, DonGia=dg, Thue=thue, LoaiTaiSanId=None if thue else loai, TuNgay='2026-12-20', DenNgay='2027-03-20')
    a, b = may('Máy tính thử 8.6', False, 5, 1000000), may('Máy scan A3 thử 8.6', True, 5, 8000000)
    goi(c, 'sp_DUAN_KHTH_NguonLuc', 'LUU', {'PhienLuu': r['PhienLuu'], 'Dong': r['Dong'] + [a, b]}, iNguoi='ceo', iXemHD=1)
    ok('chưa duyệt → Quản lý tài sản chưa nhận', not any('8.6' in x['NoiDung'] for x in cua(ts('nhucau-ds', {}))))
    goi(c, L, 'TRINH', iNguoi='ceo', iSuaDuoc=1); goi(c, L, 'KTKIEM', {'Dat': True}, iNguoi='ceo', iLaAdmin=1); goi(c, L, 'DUYET', iNguoi='ceo', iLaAdmin=1)
    return a, b
try:
    a, b = dung(); d = cua(ts('nhucau-ds', {})); m = {x['NoiDung']: x for x in d}
    ok('duyệt xong → nhận 2 dòng đúng ID', {a['Id'].upper(), b['Id'].upper()} <= {x['DongId'].upper() for x in d})
    ok('duyệt không tự cấp phát / thuê', all(not x['DeNghi'] for x in d if '8.6' in x['NoiDung']))
    x = m[a['NoiDung']]; ok(f"máy công ty có tình trạng: tại dự án {x['TaiDuAn']}, sẵn sàng {x['SanSang']}, dự án khác {x['DuAnKhac']}", x['SanSang'] is not None)
    ts('nhucau-denghi', {'DongId': a['Id'], 'Loai': 'CAPPHAT', 'SoLuong': '3'}); ts('nhucau-denghi', {'DongId': a['Id'], 'Loai': 'DIEUCHUYEN', 'SoLuong': '2'})
    r = cua(ts('nhucau-denghi', {'DongId': b['Id'], 'Loai': 'THUE', 'SoLuong': '5', 'BenChoThue': 'Cty thử'})); g = [x for x in r if x['NoiDung'] == b['NoiDung']][0]['DeNghi'][0]
    ok('lập đề nghị cấp phát / điều chuyển / thuê', len([x for x in r if x['NoiDung'] == a['NoiDung']][0]['DeNghi']) == 2 and g['TrangThai'] == 'DENGHI')
    r = cua(ts('nhucau-xong', {'Id': g['Id'], 'DonGia': '7500000', 'DenNgay': '2027-03-20'})); g = [x for x in r if x['NoiDung'] == b['NoiDung']][0]
    ok('thuê xong: giá thực tế 7,5 tr đối chiếu kế hoạch 8 tr, có hạn thuê', g['DeNghi'][0]['DonGia'] == 7500000 and g['DonGia'] == 8000000 and g['DeNghi'][0]['ConNgay'] > 0)
finally: k.rollback()
# các ca bị chặn (mỗi ca THROW huỷ giao dịch → dựng lại)
for ten, l, j, u, chu in [('vượt số lượng kế hoạch', 'nhucau-denghi', {'Loai': 'CAPPHAT', 'SoLuong': '9'}, 'ceo', 'vượt số lượng'), ('người không quản lý tài sản', 'nhucau-denghi', {'Loai': 'CAPPHAT', 'SoLuong': '1'}, 'khong-co', 'Chỉ người quản lý'), ('số lượng 0', 'nhucau-denghi', {'Loai': 'THUE', 'SoLuong': '0'}, 'ceo', 'lớn hơn 0')]:
    n = len(kq); a, b = dung(); del kq[n:]; j['DongId'] = a['Id']; e = loi(lambda: ts(l, j, u)); k.rollback(); ok('chặn: ' + ten, chu in e)
n = goi(c, 'sp_DUAN_KHTH_NguonLuc', 'NHANSU', iNguoi='ceo'); ok(f'danh mục nhân sự {len(n)} người, không có lương', len(n) > 0 and not any(re.search('luong|gia', ''.join(x).lower()) for x in n))
c.execute("SELECT COUNT(*) FROM TS_NHUCAU_DENGHI"); ok('DEV không còn dữ liệu thử', c.fetchone()[0] == 0)
print(sum(kq), '/', len(kq))
