import json,hmac,hashlib,base64,time,uuid,urllib.request
from q import con
import re
K=re.search(r'"Jwt"\s*:\s*\{\s*"Key"\s*:\s*"([^"]+)"',open('/Users/hidayapplestore/rose/quan-ly-du-an/PROJECTBASE/BE/appsettings.json',encoding='utf-8-sig').read()).group(1).encode(); _id={}
def b(x): return base64.urlsafe_b64encode(x).rstrip(b'=')
def tok(u):
    if u not in _id:
        c=con('QUANLYDUAN_2024_DEV').cursor(); c.execute("select cast(Id as varchar(36)) from TAIKHOAN where UserName=%s",(u,)); _id[u]=c.fetchone()[0]
    n=int(time.time()); p=b(b'{"alg":"HS256","typ":"JWT"}')+b'.'+b(json.dumps(dict(name=_id[u],unique_name=u,jti=str(uuid.uuid4()),iat=n,exp=n+36000,iss='Test.com',aud='Test.com')).encode())
    return (p+b'.'+b(hmac.new(K,p,hashlib.sha256).digest())).decode()
def api(l,o,u):
    t=time.time(); r=urllib.request.Request('http://127.0.0.1:17656/api/quanlycongviec/tuanlamgi-'+l,data=json.dumps(o).encode(),headers={'Content-Type':'application/json','Authorization':'Bearer '+tok(u)})
    j=json.loads(urllib.request.urlopen(r,timeout=120).read()); j={k.lower():v for k,v in j.items()}; j['_s']=round(time.time()-t,2); return j
