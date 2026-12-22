"""Thử trên DEV, mỗi ca trong giao dịch HOÀN TÁC. Chạy tại gốc repo."""
import sys; sys.dont_write_bytecode=True
sys.path.insert(0,'DOCUMENTS/TaiChinh/KeHoachDaDuyet_16-12/thu')
from ktc import *
ok=sai=0
def k(ten,dk,ct=''):
    global ok,sai
    ok+=bool(dk); sai+=not dk; print('ĐẠT ' if dk else 'SAI ',ten,ct)
def dong(c,bang,nguon,doi):
    c.execute("select name from sys.columns where object_id=object_id(%s) and is_computed=0 and is_identity=0",(bang,)); cot=[x[0] for x in c.fetchall()]
    c.execute(f"insert {bang} ({','.join('['+x+']' for x in cot)}) select {','.join(doi.get(x,'['+x+']') for x in cot)} from {bang} where Id={nguon}")
cn=mo(); c=cn.cursor()
c.execute("select top 1 cast(d.Id as varchar(36)),d.MaDuAn from DUAN_QUANLYDUAN d cross apply dbo.fn_DUAN_KeHoachHieuLuc(d.Id) h join DUAN_KEHOACH_CHIPHI p on p.DuAnId=d.Id and isnull(p.IsDeleted,0)=0 where h.Tong>50000000 and p.TrangThai=2 and d.IsDeleted=0 and not exists(select 1 from DM_QUANLYTAMUNG u where u.DuAnId=d.Id) and not exists(select 1 from DUAN_CHIA_TIETKIEM t where t.DuAnId=d.Id) and (select isnull(sum(f.SoTien),0) from dbo.fn_DUAN_ChiPhiThucTe('2025-01-01',cast(getdate() as date)) f where f.DuAnId=d.Id and f.TinhVao=1)<h.Tong option(maxrecursion 1000)")
da,ma=c.fetchone(); print('dự án thử',ma)
c.execute("select top 1 cast(Id as varchar(36)) from DM_QUANLYTAMUNG where IsDuyet=1 and TrangThaiChiId=1"); mau=c.fetchone()[0]
c.execute("select top 1 cast(Id as varchar(36)) from DM_QUANLYTHANHTOANTAMUNG order by NgayTao desc"); mauTT=c.fetchone()[0]
T='11111111-2222-4333-8444-555555551612'
def ss(lenh='DOC'): return js(c,"exec sp_DUAN_ChiPhiSoSanh %s,%s,'ceo',1,2",(lenh,da))
def loi(lenh):
    try: ss(lenh); return ''
    except Exception as e: return str(e)
def kho():
    c.execute("select TinhVao,cast(SoTien as bigint),TrangThai from dbo.fn_DUAN_ChiPhiThucTe('2025-01-01',cast(getdate() as date)) where Nguon='CONGTAC' and DuAnId=%s order by TinhVao desc option(maxrecursion 1000)",(da,)); return c.fetchall()
def them(): dong(c,'DM_QUANLYTAMUNG',f"'{mau}'",{'Id':f"'{T}'",'DuAnId':f"'{da}'",'SoTienTamUng':'10000000','isDeleted':'0','IsDuyet':'1','TrangThaiChiId':'1','IsTamUngLuong':'0','NgayTamUng':'getdate()','NgayTao':'getdate()'})
c.execute("select name,is_nullable,default_object_id,type_name(user_type_id) from sys.columns where object_id=object_id('TC_TAMUNG_THUHOI') order by column_id"); CT=c.fetchall()
def thu(kieu,tien,tt=1):
    c.execute(f"insert TC_TAMUNG_THUHOI (TamUngId,Kieu,SoTien,TrangThai{''.join(','+x[0] for x in CT if x[0] not in('TamUngId','Kieu','SoTien','TrangThai','Id') and not x[1] and not x[2])}) values(%s,%s,%s,%s{''.join(',getdate()' if 'date' in x[3] else ',N'+chr(39)+'ceo'+chr(39) if 'char' in x[3] else ',0' for x in CT if x[0] not in('TamUngId','Kieu','SoTien','TrangThai','Id') and not x[1] and not x[2])})",(T,kieu,tien,tt))
goc=ss(); tt0=goc['Tong']['ThucTe']; th0=goc['Chia']['Thuong']; kh0=goc['Tong']['KeHoachTK']; cn.rollback()
k('KH đã duyệt, không treo: có thưởng',th0>0 and 'LyDoChua' not in goc['Chia'],f"KH {kh0:,} − TT {tt0:,} → thưởng {th0:,}")
k('trình được',loi('CHIA_TRINH')==''); k('CEO duyệt được',loi('CHIA_DUYET')==''); cn.rollback()
for tt,ten in((0,'nháp'),(1,'chờ duyệt'),(3,'trả lại')):
    c.execute("update DUAN_KEHOACH_CHIPHI set TrangThai=%s where DuAnId=%s",(tt,da)); r=ss()
    k(f'KH {ten}: thưởng 0 + lý do',r['Chia']['Thuong']==0 and r['Chia']['CongTy']==0 and 'uyệt' in r['Chia'].get('LyDoChua',''),r['Chia'].get('LyDoChua')); k(f'KH {ten}: chặn trình','51999' in loi('CHIA_TRINH')); cn.rollback()
ss('CHIA_TRINH'); c.execute("update DUAN_KEHOACH_CHIPHI set TrangThai=0 where DuAnId=%s",(da,)); k('đã trình rồi KH bị sửa: chặn duyệt','51999' in loi('CHIA_DUYET')); cn.rollback()
ss('CHIA_TRINH'); c.execute("update DUAN_KEHOACH_CHIPHI set TrangThai=0 where DuAnId=%s",(da,)); ss('CHIA_TRALAI') if False else None
c.execute("exec sp_DUAN_ChiPhiSoSanh 'CHIA_TRALAI',%s,'ceo',1,2,N'thử'",(da,)); k('KH chưa duyệt: vẫn trả lại được',True); cn.rollback()
them(); r=ss(); k('tạm ứng 10tr chưa quyết toán: chi phí không đổi',r['Tong']['ThucTe']==tt0 and r['Tong']['TamUngChuaQT']==10000000,kho()); k('  còn treo: chặn trình','51999' in loi('CHIA_TRINH')); cn.rollback()
them(); thu('HD',4000000,0); k('hoá đơn chờ xác nhận: chưa tính',ss()['Tong']['ThucTe']==tt0,kho()); cn.rollback()
them(); thu('HD',4000000); r=ss(); k('quyết toán một phần 4tr: +4tr, treo 6tr',r['Tong']['ThucTe']==tt0+4000000 and r['Tong']['TamUngChuaQT']==6000000,kho()); cn.rollback()
them(); thu('HD',7000000); thu('NOP',3000000); r=ss(); k('hoá đơn 7tr + nộp lại 3tr: +7tr, hết treo, có thưởng',r['Tong']['ThucTe']==tt0+7000000 and r['Tong']['TamUngChuaQT']==0 and r['Chia']['Thuong']>0,kho()); cn.rollback()
them(); thu('NOP',10000000); r=ss(); k('nộp lại hết: chi phí 0',r['Tong']['ThucTe']==tt0 and r['Tong']['TamUngChuaQT']==0,kho()); cn.rollback()
them(); dong(c,'DM_QUANLYTHANHTOANTAMUNG',f"'{mauTT}'",{'Id':'newid()','TamUngId':f"'{T}'",'isDeleted':'0','IsDuyet':'1','SoTienThanhToanTamUngDeNghi':'0','SoTienThanhToanTamUngThua':'2000000'})
r=ss(); k('phiếu hoàn ứng cũ, thừa 2tr: +8tr',r['Tong']['ThucTe']==tt0+8000000 and r['Tong']['TamUngChuaQT']==0,kho()); cn.rollback()
print('ĐẠT',ok,'SAI',sai)
