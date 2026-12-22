# 15/12/2026 — CHỈ ĐỌC: liệt kê lượt máy chấm công còn trong bảng Log PROD (CheckInRequest) mà CC_MAY_LUOTCHAM chưa có → tunhatky.json
# Bước ghi (CHƯA viết, CHƯA chạy): sau khi chủ dự án duyệt «chạy PROD lấy lại 259 lượt» → sao lưu CHAMCONG 27/11–09/12, gọi sp_CC_May_NhanLo từng lô.
import q,re,json,collections
c=q.con('QUANLYDUAN_2024').cursor(as_dict=True)
c.execute("SELECT Exception e FROM Log WHERE Logger LIKE '%LienThongMayChamCong%' AND Message LIKE '%CheckInRequest%' AND Date>'2025-01-01'")
s={}
for r in c.fetchall():
    j=json.loads(re.search(r'\{.*\}',r['e'],re.S).group(0))
    if j.get('MaNhanVien'): s[(j['MaNhanVien'],j['ThoiGianChamCong'])]=j['SerialMayChamCong']
c.execute("SELECT MaMay m,FORMAT(ThoiGian,'yyyyMMddHHmmss') t FROM CC_MAY_LUOTCHAM"); co={(r['m'],r['t']) for r in c.fetchall()}
t=sorted((k for k in s if k not in co),key=lambda k:k[1])
json.dump([{'Ma':k[0],'Tg':k[1],'Serial':s[k]} for k in t],open('tunhatky.json','w'))
print(len(t),sorted(collections.Counter(k[1][:8] for k in t).items()))
