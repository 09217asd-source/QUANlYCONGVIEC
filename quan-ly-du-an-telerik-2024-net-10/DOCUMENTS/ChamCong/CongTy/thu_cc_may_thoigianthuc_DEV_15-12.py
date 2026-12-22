# Chay: can q.py (ket noi DEV, doc mat khau tu CLAUDE.local.md) cung thu muc; CHI chay DEV; "python3 tep don" = don du lieu thu
import q,json,threading,sys
DB='QUANLYDUAN_2024_DEV'
k=q.con(DB);c=k.cursor()
T='3DC62C7F-6D0C-4A2F-9FCF-48EE051F8376'
HC='B8773D4F-CB6D-4D55-8BDA-7E628705AE26'
def ex(s,a=None):
    c.execute(s,a) if a else c.execute(s)
    return c.fetchall() if c.description else None
def don():
    ex("DELETE CC_MAY_LUOTCHAM WHERE MaMay LIKE 'TST%'")
    ex("DELETE CC_CONGTY_SUAGIO WHERE TaiKhoanId='%s' AND LyDo=N'TST'"%T)
    ex("DELETE CHAMCONG WHERE NhanVienId='%s' AND NgayThang>='2026-11-29'"%T)
    ex("DELETE CC_MAY_MA WHERE MaMay LIKE 'TST%'"); ex("DELETE CC_MAY_MA_HIEULUC WHERE MaMay LIKE 'TST%'"); ex("DELETE CC_MAY_MA_LS WHERE MaMay LIKE 'TST%'")
    ex("DELETE HR_CC_DOICA WHERE LyDo=N'TST'"); ex("DELETE DM_CALAMVIEC WHERE KyHieu='TST'")
    ex("DELETE DUAN_THONGBAO_NHACVIEC WHERE TieuDe LIKE N'%TST%'")
if sys.argv[1:]==['don']: don(); print('da don'); sys.exit()
don()
ex("INSERT CC_MAY_MA(MaMay,TaiKhoanId,NguoiGan,NgayGan) VALUES('TST01','%s','tst',GETDATE())"%T)
print('hieu luc',ex("SELECT MaMay,TuLuc,DenLuc FROM CC_MAY_MA_HIEULUC WHERE MaMay='TST01'"))
def lo(ds,ma='TST01'):
    r=ex("EXEC sp_CC_May_NhanLo %s,'ZK','TST'",(json.dumps([{"Id":i+1,"Ma":ma,"Tg":t,"Serial":"S"} for i,t in enumerate(ds)]),)); return json.loads(r[0][0])
def dong(ng):
    r=ex("SELECT CONVERT(varchar(19),GioVao,120),CONVERT(varchar(19),GioRa,120) FROM CHAMCONG WHERE NhanVienId='%s' AND CAST(NgayThang AS DATE)='%s' AND ISNULL(IsDeleted,0)=0"%(T,ng)); return r
def dd(ng,v,r=None,lat=True):
    ex("INSERT CHAMCONG(Id,NhanVienId,NgayThang,CaLamViecId,GioVao,GioRa,LAT,LAT_RA,NgayTao,NguoiTao,IsDeleted,IsChamCongTaiHienTruong) VALUES(NEWID(),'%s','%s','%s','%s %s',%s,10.9,%s,GETDATE(),'tst',0,1)"%(T,ng,HC,ng,v,"'%s %s'"%(ng,r) if r else 'NULL','10.9' if r else 'NULL'))
ok=0;bad=0
def kt(ten,co,mong):
    global ok,bad
    if co==mong: ok+=1; print('DAT ',ten)
    else: bad+=1; print('HONG',ten,'co',co,'mong',mong)
D='2026-12-0'
r=lo([D+'1T07:58:00']); kt('luot don',dong(D+'1'),[(D+'1 07:58:00',None)])
r=lo([D+'1T17:20:00',D+'1T12:00:00',D+'1T07:58:00']); kt('nhieu dong + trung',(dong(D+'1'),r['Moi'],r['Trung']),([(D+'1 07:58:00',D+'1 17:20:00')],2,1))
r=lo([D+'1T07:45:00']); kt('luot muon som hon',dong(D+'1'),[(D+'1 07:45:00',D+'1 17:20:00')])
lo([D+'2T17:20:00']); lo([D+'2T08:01:00']); kt('ra ve truoc vao',dong(D+'2'),[(D+'2 08:01:00',D+'2 17:20:00')])
dd(D+'3','07:50:00','17:30:00'); lo([D+'3T07:40:00',D+'3T17:45:00']); kt('du di dong -> giu',dong(D+'3'),[(D+'3 07:50:00',D+'3 17:30:00')])
dd(D+'4','07:50:00'); lo([D+'4T07:40:00',D+'4T17:45:00']); kt('di dong vao, may ra',dong(D+'4'),[(D+'4 07:50:00',D+'4 17:45:00')])
dd(D+'5','07:50:00','08:05:00'); lo([D+'5T17:45:00']); kt('di dong ra som, may ra sau',dong(D+'5'),[(D+'5 07:50:00',D+'5 17:45:00')])
# quan ly sua gio ra
lo([D+'6T08:10:00',D+'6T17:00:00'])
ex("UPDATE CHAMCONG SET GioRa='2026-12-06 17:30',GhiChu=N'Sửa giờ (tst): TST' WHERE NhanVienId='%s' AND CAST(NgayThang AS DATE)='2026-12-06'"%T)
ex("INSERT CC_CONGTY_SUAGIO(Id,TaiKhoanId,Ngay,Loai,GioVaoCu,GioRaCu,GioVaoMoi,GioRaMoi,LyDo,SauChi,NguoiSua,NgaySua) VALUES(NEWID(),'%s','2026-12-06','SUA','2026-12-06 08:10','2026-12-06 17:00','2026-12-06 08:10','2026-12-06 17:30',N'TST',0,'tst',GETDATE())"%T)
lo([D+'6T18:40:00',D+'6T07:55:00']); kt('sua tay gio ra giu, vao may cap nhat',dong('2026-12-06'),[('2026-12-06 07:55:00','2026-12-06 17:30:00')])
# qua dem
ca=ex("SELECT CAST(NEWID() AS VARCHAR(36))")[0][0]
cols=[x[0] for x in ex("SELECT name FROM sys.columns WHERE object_id=OBJECT_ID('DM_CALAMVIEC') AND is_computed=0")]
ex("INSERT DM_CALAMVIEC(%s) SELECT %s FROM DM_CALAMVIEC WHERE Id='%s'"%(','.join(cols),','.join("'%s'"%ca if x=='Id' else "'TST'" if x=='KyHieu' else "N'Ca dem TST'" if x=='TenCa' else "'22:00'" if x=='ThoiGianBatDau' else "'06:00'" if x=='ThoiGianKetThuc' else x for x in cols),HC))
ex("INSERT HR_CC_DOICA(Id,TaiKhoanId,Ngay,CaMoiId,LyDo,TrangThai,NgayTao) VALUES(NEWID(),'%s','2026-12-07','%s',N'TST','DUYET',GETDATE())"%(T,ca))
lo(['2026-12-07T21:55:00','2026-12-08T06:05:00']); kt('ca qua dem',(dong('2026-12-07'),dong('2026-12-08')),([('2026-12-07 21:55:00','2026-12-08 06:05:00')],[]))
lo(['2026-12-08T13:00:00']); kt('cung ngay sau ca dem -> ngay moi',dong('2026-12-08'),[('2026-12-08 13:00:00',None)])
r=lo(['2026-11-30T08:00:00']); kt('thang khoa',(r['Khoa'],dong('2026-11-30')),(1,[]))
r=lo(['2026-12-09T08:00:00'],'TST99'); kt('chua gan',r['ChuaGan'],1)
j=ex("EXEC sp_CC_CongTy_TheoDoi 'ctytd-may-gan',%s,'ceo'",(json.dumps({"MaMay":"TST99","TkId":T}),)); kt('gan ma -> vao cong',(json.loads(j[0][0])['SoLuot'],dong('2026-12-09')),(1,[('2026-12-09 08:00:00',None)]))
r=lo(['khong-phai-gio']); kt('gio sai bo qua',(r['BoQua'],r['Moi']),(1,0))
# song song: 8 luong gui trung 30 luot
ds=['2026-12-10T08:%02d:00'%i for i in range(30)]; kq=[]
def lg():
    kk=q.con(DB);cc=kk.cursor(); cc.execute("EXEC sp_CC_May_NhanLo %s,'ZK','TST'",(json.dumps([{"Id":i,"Ma":"TST01","Tg":t} for i,t in enumerate(ds)]),)); kq.append(json.loads(cc.fetchone()[0])); kk.close()
th=[threading.Thread(target=lg) for _ in range(8)]; [t.start() for t in th]; [t.join() for t in th]
n=ex("SELECT COUNT(*) FROM CC_MAY_LUOTCHAM WHERE MaMay='TST01' AND ThoiGian>='2026-12-10' AND ThoiGian<'2026-12-11'")[0][0]
kt('8 luong trung',(n,dong('2026-12-10'),sum(x['ChuaLuu'] for x in kq)),(30,[('2026-12-10 08:00:00','2026-12-10 08:29:00')],0)); print([ (x['Moi'],x['Trung'],x['Loi']) for x in kq])
ex("UPDATE CC_MAY_LUOTCHAM SET TrangThai='LOI',TaiKhoanId=NULL WHERE MaMay='TST01' AND ThoiGian='2026-12-10 08:05'"); print('thu lai',ex("EXEC sp_CC_May_ThuLai"))
x=ex("EXEC sp_CC_CongTy_TheoDoi 'ctytd-tongquan','{\"Ngay\":\"2026-12-04\"}','ceo'")[0][0]; x=json.loads(x); print([y for y in x['Them'] if y['TkId'].upper()==T]); print(x['VuaXayRa'][:3]); 
print('ok',ok,'hong',bad)
