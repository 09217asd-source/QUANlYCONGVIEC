import json,time,urllib.request,sys
from jwtx import jwt
def goi(t,chu,raw=False):
    t0=time.time()
    r=urllib.request.Request('http://127.0.0.1:17632/api/cauhinhhethong/tim-toancuc',data=json.dumps({"Chu":chu}).encode(),headers={'Content-Type':'application/json','Authorization':'Bearer '+t})
    o=json.loads(urllib.request.urlopen(r,timeout=60).read());return o,(time.time()-t0)*1000
if __name__=='__main__':
    for u in sys.argv[1].split(','):
        t,r=jwt(u)
        for q in sys.argv[2].split('|'):
            ds=[];o=None
            for i in range(4):
                o,m=goi(t,q);ds.append(int(m))
            d=o.get('Data') or {}
            print(u,'|',q,'|',ds,'|',{k:(len(v) if isinstance(v,list) else v) for k,v in d.items()} or o)
            for k in('DuAn','CongViec','NhanSu','Tep'):
                for x in (d.get(k) or [])[:1]:print('    ',k,json.dumps(x,ensure_ascii=False)[:420])
