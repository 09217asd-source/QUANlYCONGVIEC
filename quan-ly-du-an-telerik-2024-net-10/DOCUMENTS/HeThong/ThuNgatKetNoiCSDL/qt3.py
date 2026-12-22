from qthu import *
M={'sontc':(126,1),'kimnta':(75,0),'hienltt':(179,68),'thaoltt88':(73,0)}
sai=0
for lan,tre in enumerate((.12,.2,.28)):
    time.sleep(63)
    with cf.ThreadPoolExecutor(8) as x:
        r={u:x.submit(quyen,7522,u) for u in NG}; n=[]
        for _ in range(1): time.sleep(tre); n.append(dk('cat'))
        for u in NG:
            v=r[u].result(); ok=v[1:3]==M[u] or v[1] is None; sai+=not ok; print('dut giua chung',tre,n,u,v)
    time.sleep(6)
    for u in NG: v=quyen(7522,u); sai+=v[1:3]!=M[u]; print('   sau 6s',u,v)
time.sleep(63); dk('dong'); quyen(7522,'sontc'); man(7522,'sontc'); dk('mo'); t=time.time()
while time.time()-t<90:
    v=quyen(7522,'sontc')
    if v[1:3]==M['sontc']: break
    time.sleep(.5)
print('hoi phuc sau',round(time.time()-t,1),'giay; sai so voi moc:',sai)
