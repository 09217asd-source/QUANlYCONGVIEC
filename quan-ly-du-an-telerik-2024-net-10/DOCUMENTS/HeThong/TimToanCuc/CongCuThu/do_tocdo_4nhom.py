exec(open('t2.py').read().split("allt=[]")[0])
allt={}
for u,i,co in us:
    k=kn('QUANLYDUAN_2024');k.autocommit(True);c=k.cursor();c.execute(sql);c.execute("EXEC sp_set_session_context N'UserId', %s, 1",(i,))
    for nh in ('da','cv','ns','hs'):
        for tu in (['nong','nghiep'],['104'],['nghiem','thu'],['hieu']):
            js=json.dumps(dict(Tu=tu,So=5,Co=co,Nhom=nh))
            for n in range(5):
                c.execute("DECLARE @a DATETIME2=SYSDATETIME(); EXEC #ttc @iLenh='tim',@iJson=%s,@iNguoi=%s; SELECT DATEDIFF(MICROSECOND,@a,SYSDATETIME())/1000.0",(js,u))
                c.fetchall();c.nextset();ms=float(c.fetchone()[0])
                if n: allt.setdefault((u,nh),[]).append(ms)
    k.close()
for q,v in allt.items(): v.sort();print(q,f'p50 {v[len(v)//2]:.0f} max {v[-1]:.0f}')
