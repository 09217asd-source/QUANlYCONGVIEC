from api import *
import base64
D='85d8592b-7004-4210-9a4a-bc8c8d4a19d0'
lay=lambda:(c.execute("SELECT LOWER(CAST(NguoiChuTriId AS varchar(36))) FROM dbo.DUAN_QUANLYDUAN WHERE Id=CAST(%s AS uniqueidentifier)",D),c.fetchone()[0])[1]
dat=lambda v:(c.execute("UPDATE dbo.DUAN_QUANLYDUAN SET NguoiChuTriId=CAST(%s AS uniqueidentifier) WHERE Id=CAST(%s AS uniqueidentifier)",(v,D)),k.commit())
cu=lay(); print('cũ',cu)
try:
    dat(U['hailq'])
    s,j,t=goi_('hailq',Loai='ds'); print([(x['UserName'],x['Nhom']) for x in j['Result']['Dong']])
    r=urllib.request.Request('http://127.0.0.1:7571/api/diemthang/hieu-suat-xuat',json.dumps(dict(TaiKhoanId=U['nhidh'],Loai='pdf',SoThang=6)).encode(),{'Content-Type':'application/json','Authorization':'Bearer '+tok('hailq')})
    j=json.loads(urllib.request.urlopen(r).read()); print(j.get('Message')); open('x_chutri.pdf','wb').write(base64.b64decode(j['Result']['Data']))
finally:
    dat(cu); print('trả lại',lay()==cu)
