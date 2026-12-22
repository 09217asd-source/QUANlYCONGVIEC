import json,hmac,hashlib,base64,time,uuid,re
from do import kn
s=open('/Users/hidayapplestore/rose/quan-ly-du-an/PROJECTBASE/BE/appsettings.json',encoding='utf-8-sig').read()
key=re.search(r'"Jwt"\s*:\s*\{\s*"Key"\s*:\s*"([^"]+)"\s*,\s*"Issuer"\s*:\s*"([^"]+)"',s)
b=lambda x: base64.urlsafe_b64encode(x).rstrip(b'=')
def nguoi(u):
    k=kn('QUANLYDUAN_2024_DEV');c=k.cursor(as_dict=True)
    c.execute("SELECT CAST(Id AS VARCHAR(36)) Id,UserName,HoLot,Ten,CAST(VaiTroId AS VARCHAR(36)) VaiTroId,CAST(DonViId AS VARCHAR(36)) DonViId,CAST(PhongBanId AS VARCHAR(36)) PhongBanId,CAST(NhanSuId AS VARCHAR(36)) NhanSuId FROM TAIKHOAN WHERE UserName=%s",(u,));r=c.fetchone();k.close();return r
def jwt(u):
    r=nguoi(u);now=int(time.time())
    h=b(json.dumps({"alg":"HS256","typ":"JWT"}).encode())
    p=b(json.dumps({"name":r['Id'],"unique_name":r['UserName'],"jti":str(uuid.uuid4()),"iat":now,"exp":now+36000,"iss":key.group(2),"aud":key.group(2)}).encode())
    return (h+b'.'+p+b'.'+b(hmac.new(key.group(1).encode(),h+b'.'+p,hashlib.sha256).digest())).decode(),r
