# 16/12/2026 — sinh tệp vá các thủ tục đang so TrangThaiDuAnId để hiểu 8 Tạm dừng / 9 Đã huỷ, từ định nghĩa SỐNG của từng CSDL (không chạy gì lên CSDL).
#   9 Đã huỷ  = kết thúc (như 6) · 8 Tạm dừng = vẫn là dự án đang mở, riêng 4 thủ tục nhắc hạn / báo cáo tuần thì thôi nhắc.
# Chạy: PYTHONPATH=<nơi có kp.py> python3 sinh_va_trangthai.py DEV|PROD
import sys
from kp import *
db={'DEV':D,'PROD':P}[sys.argv[1]]; here='DOCUMENTS/DuAn/VongDoi_16-12/'
ds=[x[0] for x in q(db,"SELECT DISTINCT o.name FROM sys.sql_modules m JOIN sys.objects o ON o.object_id=m.object_id WHERE m.definition LIKE N'%%TrangThaiDuAnId%%' AND o.name NOT IN ('sp_DUAN_VongDoi','fn_DUAN_VongDoi_Tinh') AND 1=%d",1)]
THOINHAC={'sp_DUAN_HanDuAn_GuiNhac','sp_DUAN_QuaHanThieuTT_GuiNhac','sp_DUAN_BaoCao_NhacTuan','sp_DUAN_BaoCaoTuan_NhacGoc'}
sua=[];cu=[]
for n in sorted(ds):
    a=q(db,"SELECT OBJECT_DEFINITION(OBJECT_ID(%s))",'dbo.'+n)[0][0]; b=a
    dong='6, 8, 9' if n in THOINHAC else '6, 9'
    X=r'((?:ISNULL\()?\w+\.TrangThaiDuAnId(?:, 0\))?)'
    b=re.sub(X+r' <> 6(?!\d)',rf'\1 NOT IN ({dong})',b); b=re.sub(X+r' = 6(?!\d)',rf'\1 IN ({dong})',b)
    b=re.sub(X+r' BETWEEN 1 AND 7(?!\d)',r'\1 BETWEEN 1 AND 9',b); b=re.sub(X+r' NOT BETWEEN 1 AND 7(?!\d)',r'\1 NOT BETWEEN 1 AND 9',b); b=re.sub(r'(\w+\.TrangThaiDuAnId) > 7(?!\d)',r'\1 > 9',b)
    if n=='sp_DUAN_CanhBao_Tinh': b=b.replace('p.TT NOT IN (3, 4, 6)','p.TT NOT IN (3, 4, 6, 8, 9)').replace('p.TT = 6 OR','p.TT IN (6, 9) OR')
    if n=='sp_VB_SoanBaoCao': b=b.replace('ISNULL(d.TrangThaiDuAnId, 0) IN (3, 4, 6)','ISNULL(d.TrangThaiDuAnId, 0) IN (3, 4, 6, 9)')
    if n=='sp_QCV_GiaoViec': b=b.replace("CASE a.TrangThaiDuAnId WHEN 1 THEN N'Đang lập hồ sơ'","CASE a.TrangThaiDuAnId WHEN 1 THEN N'Chưa thực hiện' WHEN 8 THEN N'Tạm dừng'")
    if b==a: print('  giu nguyen',n); continue
    # mọi chỗ so 6 / 7 còn sót phải được nhìn thấy
    for m in re.finditer(r'.{0,40}TrangThaiDuAnId.{0,40}',b):
        if re.search(r'(= ?6|<> ?6|AND 7|> ?7)\b',m.group(0)): print('  CON SOT',n,m.group(0))
    f=lambda s: re.sub(r'(?i)\bCREATE(\s+OR\s+ALTER)?(\s+)(PROCEDURE|PROC|FUNCTION)\b',r'CREATE OR ALTER\2\3',s,count=1)
    sua.append(f(b)); cu.append(f(a)); print('  va',n,sum(1 for x,y in zip(a.split('\n'),b.split('\n')) if x!=y))
if not sua: raise SystemExit('Đã vá rồi — không ghi đè tệp phục hồi')
open(f'{here}2_va_trangthai_{db}.sql','w',encoding='utf-8').write('\nGO\n'.join(sua)+'\nGO\n'); open(f'{here}2_phuchoi_trangthai_{db}.sql','w',encoding='utf-8').write('\nGO\n'.join(cu)+'\nGO\n'); print(len(sua),'doi tuong')
