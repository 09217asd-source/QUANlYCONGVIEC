# so truoc/sau bang thu tuc TAM (#) — khong dung toi doi tuong that
import sys,re,time
import pymssql
from va import *
from collections import Counter
def tam(s,n,moi):
    return re.sub(r"\bCREATE(?:\s+OR\s+ALTER)?\s+(?:PROCEDURE|PROC)\s+(?:\[?dbo\]?\.)?\[?"+n+r"\]?",lambda m:"CREATE PROCEDURE #"+moi,s,count=1,flags=re.I)
def chay(c,sql,a=()):
    t=time.time(); c.execute(sql,a); bo=[]
    while True:
        if c.description: bo.append([tuple(str(v) for v in r) for r in c.fetchall()])
        if not c.nextset(): break
    return bo,time.time()-t
def ss(c,n,g,calls,im=3):
    r=song(c,n); s=r[0]; t=s
    for a,b,so in g[n]: t=re.sub(a,b,t,flags=re.I)
    c.execute("IF OBJECT_ID('tempdb..#cu') IS NOT NULL DROP PROCEDURE #cu; IF OBJECT_ID('tempdb..#moi') IS NOT NULL DROP PROCEDURE #moi")
    c.execute(f"SET QUOTED_IDENTIFIER {'ON' if r[2] else 'OFF'}"); 
    c.execute(tam(s,n,'cu').replace('%','%%') if 0 else tam(s,n,'cu')); c.execute(tam(t,n,'moi'))
    for ts in calls:
        o=''; pre=''
        if '@o' in ts: pre='DECLARE @o BIGINT; '; o='; SELECT @o'
        try:
            chay(c,pre+'EXEC #cu '+ts+o); A,ta=chay(c,pre+'EXEC #cu '+ts+o); B_,tb=chay(c,pre+'EXEC #moi '+ts+o); B_,tb=chay(c,pre+'EXEC #moi '+ts+o)
        except Exception as e:
            print(f'  {n[3:]} | {ts[:70]} LỖI {str(e)[:170]}'); continue
        bot=[];them=[]
        for i in range(max(len(A),len(B_))):
            x=Counter(A[i]) if i<len(A) else Counter(); y=Counter(B_[i]) if i<len(B_) else Counter()
            bot+=list((x-y).elements()); them+=list((y-x).elements())
        print(f"  {n[3:]} | {ts[:60]} | dong {sum(map(len,A))}→{sum(map(len,B_))} bot {len(bot)} them {len(them)} | {ta*1000:.0f}→{tb*1000:.0f} ms")
        for z in bot[:im]: print('     -',' | '.join(z)[:200])
        for z in them[:im]: print('     +',' | '.join(z)[:200])
def mo(ten):
    k=pymssql_ket(ten); c=k.cursor(); return k,c
def pymssql_ket(ten):
    k=pymssql.connect(**kn({'PROD':PROD,'DEV':DEV}[ten],40)); k.autocommit(True); return k
