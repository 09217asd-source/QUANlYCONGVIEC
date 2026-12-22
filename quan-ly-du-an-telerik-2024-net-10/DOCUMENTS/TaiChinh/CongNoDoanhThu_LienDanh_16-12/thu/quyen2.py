from be import *
import json
I='A4FCC005-1AEB-402F-9C2B-28B90CB68179'
def ok(r):
    r=json.loads(r) if isinstance(r,str) and r[:1]=='{' else r
    r={k.lower():v for k,v in (r if isinstance(r,dict) else {'x':r}).items()}
    m=r.get('message') or ''
    return ('OK ' if r.get('success') or r.get('issuccess') else 'CHAN ')+str(m or r)[:110],r.get('result') or r.get('data')
for u in ['ceo','hienltt','tramttb','sontc','nhidh','caotvt','vietlq','hieuhh','kimnta','hieutc']:
    try:
        t=tok(u); print('==',u)
        for p,b in [('hopdong-giatri-doc',{'DuAnId':I}),('khth-nl-doc',{'DuAnId':I}),('khth-duyet',{'DuAnId':I,'Lenh':'DOC'}),
                    ('hopdong-giatri-luu',{'DuAnId':I,'DanhSach':'{}'}),('khth-nl-luu',{'DuAnId':I,'DanhSach':'{"PhienLuu":-1,"Dong":[]}'}),('khth-duyet',{'DuAnId':I,'Lenh':'TRALAI','DanhSach':'{"LyDo":"thu"}'})]:
            try: s,d=ok(g(t,'quanlyduan/'+p,b))
            except Exception as e: s,d='LOI '+str(e)[:80],None
            x=''
            if p=='khth-duyet' and b['Lenh']=='DOC' and isinstance(d,dict): x={k:d.get(k) for k in('TrangThai','DuyetDuoc','SuaDuoc','Tong')}
            if p=='khth-nl-doc' and isinstance(d,dict): x='dong=%s don gia dau=%s'%(len(d.get('Dong') or []),((d.get('Dong') or [{}])[0] or {}).get('DonGia'))
            if p=='hopdong-giatri-doc' and isinstance(d,dict): x='hm=%s'%len(d.get('HangMuc') or [])
            print('  ',p,b.get('Lenh',''),s,x)
    except Exception as e: print(u,'LOI',str(e)[:120])
