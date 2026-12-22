"""16/12/2026 — thử luồng theo hình «Kế hoạch thực hiện dự án» (DEV, một giao dịch, HOÀN TÁC):
3 nhóm nhập tại nguồn → Tổng dự toán (định phí / biến phí) → (duyệt) → Quản lý tài chính (KH duyệt · thực chi · chênh lệch) → Hiệu quả (tiết kiệm · thưởng).
Số theo ví dụ đặc tả: NS 1.246 tr (NS01 312 + thuê ngoài 934) · Máy 375 tr (công ty 75 + thuê 300) · Chi phí khác 81,05 tr."""
import sys;sys.dont_write_bytecode=True
from t1 import *
k=kn();c=k.cursor();NL='sp_DUAN_KHTH_NguonLuc';P='sp_DUAN_KHTH_Duyet'
def hl():
    c.execute("select Tong,DinhPhi,BienPhi,PhienBan from dbo.fn_DUAN_KeHoachHieuLuc(%s)",(D,));return c.fetchone()
def ss(u='ceo'):
    c.execute("exec sp_DUAN_ChiPhiSoSanh 'DOC',%s,%s,1,2",(D,u));s=''.join(r[0] or '' for r in c.fetchall());x=json.loads(s);t,ch=x['Tong'],x['Chia']
    return {'KH':t.get('KeHoach'),'KH_trừ_thưởng':t.get('KeHoachTK'),'TT':t.get('ThucTe'),'chênh_TT−KH':(t.get('ThucTe') or 0)-(t.get('KeHoachTK') or 0),'tiết_kiệm':ch.get('TietKiem'),'thưởng':ch.get('Thuong'),'công_ty':ch.get('CongTy'),'lý_do':ch.get('LyDoChua')}
print('Dự án thử DEV: Test PCDA 02 (GiaTriHD 3.350.840.000 như ví dụ)')
print('0. hiệu lực trước khi lập:',hl())
c.execute("UPDATE dbo.DUAN_KEHOACH_CHIPHI SET TrangThai=0 WHERE IsDeleted=0 AND DuAnId=%s",(D,))
n=goi(c,NL,'DOC',iXemHD=1)
ds=[{'Nhom':'NS','NoiDung':'Nhân sự công ty (lương)','DVT':'Người/tháng','KhoiLuong':26,'CachTinh':'THOIGIAN','ThoiGian':1,'DvThoiGian':'THANG','DonGia':12000000,'NhomNS':'NS01'},
    {'Nhom':'NS','NoiDung':'Chỉnh lý tài liệu (thuê ngoài)','DVT':'Mét','KhoiLuong':156,'CachTinh':'SANPHAM','ThoiGian':3,'DvThoiGian':'THANG','DonGia':2500000,'NhomNS':'NS04'},
    {'Nhom':'NS','NoiDung':'Số hoá (thuê ngoài)','DVT':'Trang','KhoiLuong':460000,'CachTinh':'SANPHAM','DonGia':1183.0434782608696,'NhomNS':'NS04'},
    {'Nhom':'MM','NoiDung':'Máy tính chỉnh lý','DVT':'Máy','KhoiLuong':5,'CachTinh':'THOIGIAN','ThoiGian':3,'DvThoiGian':'THANG','DonGia':1000000,'Thue':False},
    {'Nhom':'MM','NoiDung':'Máy scan A3','DVT':'Máy','KhoiLuong':5,'CachTinh':'THOIGIAN','ThoiGian':3,'DvThoiGian':'THANG','DonGia':8000000,'Thue':True},
    {'Nhom':'MM','NoiDung':'Máy scan A4','DVT':'Máy','KhoiLuong':15,'CachTinh':'THOIGIAN','ThoiGian':3,'DvThoiGian':'THANG','DonGia':4000000,'Thue':True},
    {'Nhom':'MM','NoiDung':'Máy tính số hoá','DVT':'Máy','KhoiLuong':20,'CachTinh':'THOIGIAN','ThoiGian':3,'DvThoiGian':'THANG','DonGia':1000000,'Thue':False},
    {'Nhom':'CK','NoiDung':'Vật tư, dịch vụ','DVT':'Gói','KhoiLuong':1,'CachTinh':'SANPHAM','DonGia':81050000}]
n=goi(c,NL,'LUU',{'Dong':ds,'PhienLuu':n['PhienLuu']},iXemHD=1,iNguoi='hienltt')
tg={}
for x in n['Dong']: tg[x['Nhom']]=tg.get(x['Nhom'],0)+x['ThanhTien']
print('1. nhập 3 nhóm, máy chủ tính:',{k_:f"{v:,.0f}" for k_,v in tg.items()},'tổng',f"{sum(tg.values()):,.0f}")
print('   từng dòng:',[f"{x['NoiDung'][:14]}={x['ThanhTien']:,.0f}" for x in n['Dong']])
c.execute("SELECT TOP 1 TongChiPhiKeHoach,TrangThai FROM DUAN_KEHOACH_CHIPHI WHERE DuAnId=%s AND IsDeleted=0 ORDER BY PhienBan DESC,NgaySua DESC",(D,));print('2. tổng dự toán ghi sang Kế hoạch chi phí (nháp):',c.fetchone())
print('   Tài chính đang nhận (bản đã duyệt trước):',hl())
print('   thưởng khi chưa duyệt:',ss())
q=goi(c,P,'TRINH',{'LyDo':''},iNguoi='hienltt',iSuaDuoc=1,iLaAdmin=1);print('3. trình:',q['TrangThai'],'| Tài chính vẫn nhận bản cũ:',hl())
q=goi(c,P,'DUYET',{'LyDo':''},iNguoi='ceo',iSuaDuoc=1,iLaAdmin=1);print('   duyệt:',q['TrangThai'])
t=hl();print('4. Tài chính nhận (Tong, Định phí, Biến phí, Phiên):',[f"{v:,.0f}" if isinstance(v,(int,float)) or hasattr(v,'as_tuple') else v for v in t])
print(f"   định phí {t[1]/t[0]*100:.1f}% · biến phí {t[2]/t[0]*100:.1f}%")
print('5. Quản lý tài chính → hiệu quả (dự án đang thực hiện):',ss())
c.execute("UPDATE DUAN_QUANLYDUAN SET TrangThaiDuAnId=6,HoanThanh_NgayNghiemThu=CAST(GETDATE() AS date) WHERE Id=%s",(D,))
print('6. đánh dấu Đã hoàn thành + ngày nghiệm thu:',ss())
c.execute("exec sp_DUAN_ChiPhiSoSanh 'CHIA_TRINH',%s,'hienltt',1,2",(D,));c.fetchall()
c.execute("exec sp_DUAN_ChiPhiSoSanh 'CHIA_DUYET',%s,'ceo',1,2",(D,));c.fetchall()
c.execute("select TrangThai,Thuong,CongTy,NguoiTrinh,NguoiDuyet from DUAN_CHIA_TIETKIEM where DuAnId=%s",(D,));print('7. trình (hienltt) → duyệt (ceo):',c.fetchall())
c.execute("exec sp_DUAN_ChiPhiSoSanh 'CHIA_MOLAI',%s,'ceo',1,2,@iLyDo=N'thử'",(D,));c.fetchall()
c.execute("UPDATE DUAN_QUANLYDUAN SET TrangThaiDuAnId=9 WHERE Id=%s",(D,));print('8. dự án Đã huỷ:',ss()['lý_do'])
k.rollback();print('ĐÃ HOÀN TÁC; hiệu lực sau:',hl())
