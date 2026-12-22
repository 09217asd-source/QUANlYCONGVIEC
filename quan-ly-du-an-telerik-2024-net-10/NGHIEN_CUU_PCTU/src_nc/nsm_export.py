from .nsm import *

def restore(tag):
    p,d=read(tag)
    out=T1/tag
    w=int(tag[1:])
    model_rows=[]
    for j,x in p[p.batch>=27].groupby('person'):
        x=x[(x.batch+w)%12==int(j[1:])]
        train=d[d.person!=j]
        g=groups(train[train.split=='train'],x.block.iloc[0],x.level.iloc[0])[0]
        q=model(train)(masked(x))
        q['rg']=g;q['rj']=1.
        model_rows.append(q)
    test=p[p.batch>=27].copy()
    test['rg']=test['rj']=1.
    pred=pd.concat(model_rows)
    test.loc[pred.index,:]=pred[test.columns]
    return test

def replay(tag):
    folder=T1/tag
    log=folder/'replay.json'
    if log.exists():return
    p=restore(tag)
    m=pd.read_csv(folder/'metrics.csv',float_precision='round_trip')
    schedules=pd.read_csv(folder/'schedules.csv.gz',keep_default_na=False)
    expected={i:dict(zip(r.job,(None if x=='NONE' else x for x in r.person))) for i,r in schedules.groupby('id')}
    check=[]
    for b,x in p.groupby('batch'):
        j=f'P{(b+int(tag[1:]))%12:02}'
        frame=list(x.itertuples(index=False))
        for r in m[(m.batch==b)&(m.strategy=='CL8+')].itertuples():
            params={}
            if '=' in r.variant:
                key,value=r.variant.split('=')
                params[key]=float(value)
            y,sel,*_=solve(frame,{j},'CL8+',r.kl,params.get('k',20),r.variant,params.get('factor',.7),params.get('q',20),True)
            if sel!=expected[r.id] or y['objective']!=r.objective:raise ValueError((tag,b,r.id,sel,expected[r.id],y['objective'],r.objective))
            check.append((r.id,sorted(sel.items()),y['objective']))
    log.write_text(json.dumps(dict(tag=tag,n=len(check),sha256=hashlib.sha256(json.dumps(check).encode()).hexdigest())))
    print('replay',tag,flush=True)
def sample():
    tag='C01';folder=T1/tag
    p=restore(tag);x=p[(p.batch==27)]
    metrics=pd.read_csv(folder/'metrics.csv',float_precision='round_trip')
    schedules=pd.read_csv(folder/'schedules.csv.gz',keep_default_na=False)
    ins=[];outs=[]
    rr=list(x.itertuples(index=False))
    opts=[{(q['job'],q['person']):q for q in options(rr,{'P04'},'KL'+str(i),20,.7,20,True)[0]} for i in range(5)]
    for r in rr:
        if not r.eligible:continue
        v={k:getattr(r,k) for k in 'job person block level load leave capacity project kind complexity subtasks days estimate skill rank p50 ridge prob raw slow true_cap lost change'.split()}
        e=r.job,r.person
        v.update(late=int(duration(r.raw,r.load,r.lost)>r.days+r.change),lam=1,H=8,mu=10,
            P=metrics.P.iloc[0],moi=int(r.person=='P04'),n_truoc=r.done,r_g=r.rg if r.person=='P04' else None,
            r_j=r.rj if r.person=='P04' else None,Z=r.done/(r.done+20) if r.person=='P04' else None)
        for i,q in enumerate(opts):v.update({f'{key}_KL{i}':q[e][key] for key in ['h','prob','cap','allowed']})
        ins.append(v)
    for m in metrics[(metrics.batch==27)&(metrics.variant=='base')].itertuples():
        schedule=schedules[schedules.id==m.id]
        sel=dict(zip(schedule.job,(None if x=='NONE' else x for x in schedule.person)))
        a={(r.job,r.person):r for r in rr if r.eligible}
        obs=states(sel,a)
        hours=Counter();late=0
        for i,j in sel.items():
            if j is not None:
                h,y=obs[i,j];hours[j]+=h;late+=y
        for i,j in sel.items():
            h,y=obs.get((i,j),(0,0))
            outs.append(dict(job=i,person=j or 'NONE',model=m.kl,strategy=m.strategy,hours=sum(hours.values()),
                late=late,overloaded=m.overloaded,unassigned=m.unassigned,pred=m.objective,actual=m.M4,
                h_actual=h,late_actual=y,moi=int(j=='P04'),n_truoc=a[i,j].done if j else None,P=m.P,Q=m.Q))
    write(ins,D/'nsm_dot_mau_dau_vao.csv')
    write(outs,D/'nsm_dot_mau_lich.csv')
def audit():
    allframes=[]
    for t in (T1,T2):
        for tag in worlds:
            f=t/tag/'metrics.csv'
            if not f.exists():
                assert t==T2
                continue
            m=pd.read_csv(f,float_precision='round_trip')
            if t==T1:
                assert len(m)==(754 if tag[0]=='C' else 520)
                m['n_new']=1
            else:
                m['n_new']=m.variant.map({'count=1':1,'count=4':4}).fillna(2)
            allframes.append(m)
    df=pd.concat(allframes,ignore_index=True)
    df['bound_v4']=df.bound-df.Q*df.n_new
    df['pass']=df.P>df.bound
    assert df['pass'].all()
    keys='scenario world batch id strategy kl variant'.split()
    write(df[keys+'n_new Q bound_v4 bound P pass'.split()],D/'kiem_P_nsm.csv')
    write(df[df.strategy=='CL4'][keys+'P status gap limit seconds nodes solver_obj objective lost_candidates'.split()],D/'bo_giai_nsm.csv')
    write([json.loads((T1/t/'replay.json').read_text()) for t in worlds],D/'nsm_tai_lap.csv')
    print(df.shape,df.status.value_counts(),df.lost_candidates.sum(),df['pass'].sum(),df.groupby('strategy').size())
if __name__=='__main__':
    if sys.argv[1]=='sample':sample()
    if sys.argv[1]=='audit':audit()
    if sys.argv[1]=='replay':
        with ProcessPoolExecutor(int(sys.argv[2])) as pool:
            list(pool.map(replay,[t for t in worlds if (T1/t/'T1.ok').exists()]))

