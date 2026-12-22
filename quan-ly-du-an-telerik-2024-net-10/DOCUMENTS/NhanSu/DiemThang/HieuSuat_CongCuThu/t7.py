from api import *
def g(u,route,**p):
    r=urllib.request.Request('http://127.0.0.1:7571/api/diemthang/'+route,json.dumps(p).encode(),{'Content-Type':'application/json','Authorization':'Bearer '+tok(u)}); t=time.time()
    try: j=json.loads(urllib.request.urlopen(r,timeout=90).read())
    except urllib.error.HTTPError as e: return e.code,e.read()[:200],0
    return j,round((time.time()-t)*1000)
def d(j): return j.get('Data') or j.get('Result') or {}
for u in ('ceo','admin','hienltt','hieutc','vietlq','hailq','tuantm'):
    if u in U: x=g(u,'hieu-suat',Loai='bang',SoThang=6); print(u,'bang',len(d(x[0]).get('Dong',[])),x[1],'ms',x[0].get('Message') or '')
for u,a in (('tuantm','tuantm'),('tuantm','vietlq'),('ceo','tuantm'),('hailq','taintk')):
    x=g(u,'hieu-suat-ai',TaiKhoanId=U[a]); print('AI',u,'→',a,x[1],json.dumps(x[0],ensure_ascii=False)[:900])
x=g('ceo','hieu-suat-ai',Loai='nhom',SoThang=6); print('AI nhóm ceo',x[1],json.dumps(x[0],ensure_ascii=False)[:1200])
x=g('tuantm','hieu-suat-ai',Loai='nhom',SoThang=6); print('AI nhóm tuantm',x[1],json.dumps(x[0],ensure_ascii=False)[:300])
