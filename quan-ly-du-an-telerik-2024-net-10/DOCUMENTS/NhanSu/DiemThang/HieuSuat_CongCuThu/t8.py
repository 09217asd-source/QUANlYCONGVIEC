from t7 import *
c.execute("SELECT t.UserName,COUNT(*) FROM dbo.HR_DIEMTHANG h JOIN dbo.TAIKHOAN t ON t.Id=h.TaiKhoanId GROUP BY t.UserName ORDER BY 2 DESC"); L=c.fetchall(); print(L[:12])
for u,n in L[:3]: x=g('ceo','hieu-suat-ai',TaiKhoanId=U[u]); print(u,n,x[1],json.dumps(x[0],ensure_ascii=False))
# nhắc: 2 lần liên tiếp cùng tuần trong một giao dịch, rồi hoàn lại
for tg in ('2027-01-06T09:00:00','2027-01-06T10:00:00','2027-01-13T09:00:00'):
    c.execute("EXEC dbo.sp_HR_HieuSuat_GuiNhac @iBayGio=%s",tg)
    while True:
        if c.description: print(tg,c.fetchall())
        if not c.nextset(): break
c.execute("SELECT t.UserName,b.* FROM dbo.DUAN_THONGBAO_NHACVIEC b JOIN dbo.TAIKHOAN t ON t.Id=b.UserId WHERE b.NguoiTao LIKE '%hieusuat%'"); r=c.fetchall(); print(len(r)); [print(str(x)[:420]) for x in r[:2]]
k.rollback()
