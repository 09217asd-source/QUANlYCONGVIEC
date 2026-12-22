import json,base64,hmac,hashlib,time,uuid,re,sys
txt=open('/Users/hidayapplestore/rose/quan-ly-du-an/CLAUDE.local.md').read()
key=re.search(r'"Key": "(WrRY[^"]+)"',txt).group(1)
b=lambda x: base64.urlsafe_b64encode(x).rstrip(b'=').decode()
def tao(uid,user):
    h=b(json.dumps({"alg":"HS256","typ":"JWT"}).encode()); now=int(time.time())
    p=b(json.dumps({"name":uid,"unique_name":user,"jti":str(uuid.uuid4()),"iat":now,"exp":now+3600,"iss":"Test.com","aud":"Test.com"}).encode())
    s=b(hmac.new(key.encode(),(h+'.'+p).encode(),hashlib.sha256).digest()); return h+'.'+p+'.'+s
for a in sys.argv[1:]:
    uid,user=a.split(':'); print(user, tao(uid,user))
