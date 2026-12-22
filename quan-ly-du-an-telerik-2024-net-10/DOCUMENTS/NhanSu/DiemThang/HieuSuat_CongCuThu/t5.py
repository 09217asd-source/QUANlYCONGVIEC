from hs import *
import statistics
k,c=mo('P')
for u in ('ceo','hieutc','hienltt','longdd','huongttt','vietlq','sontc','hailq','tuantm'):
    for n in (6,0):
        o,e=goi('P',c,u,'bang',None,n); r=o[0]; print(u,n,len(r),'dùng',sum(1 for x in r if x['DangDung']),'%.0f ms'%e,[x['UserName'] for x in r][:12] if n==6 else '')
# khớp thẻ số
o,_=goi('P',c,'ceo','bang',None,6); lech=0
for x in o[0][:20]:
    q,_=goi('P',c,'ceo','tq',str(x['TaiKhoanId']),6); T=q[1]; a=sum(t['TichLuy'] for t in T if t['Ky']==1); b=sum((t['SoViec'] or 0) for t in T if t['Ky']<2)
    if a!=(x['TichLuy'] or 0) or b!=(x['SoViec'] or 0) or q[0][0]['QuaHan']!=x['QuaHan']: lech+=1; print('lệch',x['UserName'],a,x['TichLuy'],b,x['SoViec'],q[0][0]['QuaHan'],x['QuaHan'])
print('lệch',lech,'/20')
for a,b in (('longdd','kiendt'),('longdd','vietlq'),('sontc','nhidh'),('vietlq','tailt')):
    try: q,_=goi('P',c,a,'tq',b,6); print(a,b,q[0][0]['Muc'],q[0][0]['MucTien'],len(q[1]))
    except Exception as x: print(a,b,str(x)[:90])
