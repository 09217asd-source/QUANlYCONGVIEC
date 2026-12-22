import json,sys,time,urllib.request
from jwtx import jwt
def hoi(t,cau,phien='p1',im=False,**k):
    r=urllib.request.Request('http://127.0.0.1:17632/api/cauhinhhethong/trolyai-hoidap',data=json.dumps({"Cau":cau,"Phien":phien,"Trang":"Trang chủ",**k}).encode(),headers={'Content-Type':'application/json','Authorization':'Bearer '+t})
    t0=time.time();o=[];ch='';moc=[]
    with urllib.request.urlopen(r,timeout=120) as f:
        for kh in f.read().decode().split('\n\n') if im else iter(lambda:b''.join(iter(lambda:f.readline(),b'\n')) if False else docsk(f),None):
            if not kh:continue
            a,b=kh.split('\n',1);e=a[7:];d=json.loads(b[6:]);moc.append(time.time()-t0)
            if e=='chu':ch+=d['T']
            elif e=='xoachu':ch=''
            else:o.append((e,d))
    return o,ch,moc
def docsk(f):
    s=b''
    while True:
        l=f.readline()
        if not l:return None
        if l==b'\n':return s.decode().rstrip('\n')
        s+=l
if __name__=='__main__':
    for u in sys.argv[1].split(','):
        t,_=jwt(u)
        for q in sys.argv[2].split('|'):
            o,ch,m=hoi(t,q);print('=====',u,'|',q,'| %.1fs, sự kiện đầu %.1fs, %d'%(m[-1],m[0],len(m)))
            for e,d in o:print('  ',e,json.dumps(d,ensure_ascii=False)[:900])
            print('  CHU:',ch[:420].replace('\n',' / '))
