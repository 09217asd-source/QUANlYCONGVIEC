"""NC5 - shared code for masked and simulated staff."""
from .v4_data import model, duration
from .v4_common import highs
from .v4_solver import Problem,states
import os,sys,math,itertools,json,time,hashlib,csv,gzip
import pandas as pd
import numpy as np
from pathlib import Path
from collections import Counter
from concurrent.futures import ProcessPoolExecutor
from scipy.optimize import Bounds,LinearConstraint
from scipy.sparse import coo_matrix
N=Path('kiem_tra_v4/nhan_su_moi')
D=N/'data'
E=Path('thuc_nghiem')
T1=E/'EXP-25'
T2=E/'EXP-26'
worlds=[f'{s}{w:02}' for w in range(20) for s in 'CAB']
def write(rows,path):
    path=Path(path)
    if isinstance(rows,pd.DataFrame):
        rows.to_csv(path,index=False)
        return
    with (gzip.open(path,'wt',newline='',encoding='utf8',compresslevel=1) if path.suffix=='.gz' else path.open('w',newline='',encoding='utf8')) as f:
        if rows:
            w=csv.DictWriter(f,fieldnames=list(rows[0]))
            w.writeheader()
            w.writerows(rows)
def read(tag):
    root=E/'EXP-22'/tag
    d=pd.read_csv(root/'lich_su.csv.gz',parse_dates=['start','end'],float_precision='round_trip')
    p=pd.read_csv(root/'pairs.csv.gz',parse_dates=['start'],float_precision='round_trip')
    return p,d
def gm(rows):
    return float(np.exp(np.log(rows.hours/rows.estimate).mean())) if len(rows) else 1.
def groups(train,block,level):
    assert train.split.eq('train').all()
    g=train[(train.block==block)&(train.level==level)]
    for key,sub in [('low',g[g.experience<=5]),('block_level',g),('level',train[train.level==level]),('all',train)]:
        if len(sub)>=30 or key=='all':return gm(sub),key,len(sub)
def blend(E,rg,rj,n,k):
    w=n/(n+k)
    return E*(w*rj+(1-w)*rg)
def masked(p):
    q=p.copy()
    q['experience']=q['done']=0
    q['ratio']=1.
    q['ontime']=.5
    return q
def previous(log,t):
    return log[log.end<t].sort_values(['end','job'])
def validate(tag):
    p,d=read(tag)
    p=p[(p.batch<27)&(p.eligible==1)]
    d=d[d.batch<27]
    rows=[]
    for j,x in p.groupby('person'):
        train=d[(d.split=='train')&(d.person!=j)]
        rg,source,size=groups(train,x.block.iloc[0],x.level.iloc[0])
        for b,z in x.groupby('batch'):
            before=previous(d[d.person==j],z.start.iloc[0])
            for n in (1,3,5):
                r=before.tail(n)
                for k in (5,10,20):
                    error=blend(z.estimate,rg,gm(r),len(r),k)-z.raw
                    rows.append(dict(tag=tag,j=j,b=b,n=n,k=k,total=float(error.abs().sum()),count=len(z)))
    return rows
def pick(pool):
    rows=list(itertools.chain.from_iterable(pool.map(validate,worlds)))
    write(rows,T1/'validation.csv.gz')
    v=pd.DataFrame(rows).groupby(['k','n'])[['total','count']].sum()
    scores=(v.total/v['count']).groupby(level=0).mean().to_dict()
    k=min((10,5,20),key=scores.get)
    path=N/'k.json'
    path.write_text(json.dumps(dict(k=k,scores=scores),indent=2),encoding='utf8')
    print(path.read_text(),hashlib.sha256(path.read_bytes()).hexdigest())

def options(d,new,kl,k,factor,Q,t1):
    targets=set()
    rows=[]
    for r in d:
        if not r.eligible:continue
        flag=r.person in new
        cold=flag and r.done<10
        protect=cold and kl=='KL4'
        cap=r.capacity
        if protect and (t1 or r.batch<=30):cap*=factor
        if protect:targets.add(r.person)
        h=r.p50
        if cold:
            if kl=='KL1':h=r.estimate
            elif kl=='KL2':h=r.estimate*r.rg
            elif kl in ('KL3','KL4'):h=blend(r.estimate,r.rg,r.rj,r.done,k)
        rows.append(dict(job=r.job,person=r.person,h=float(h),prob=(int(math.ceil((h+r.load)/8)>r.days) if cold and kl!="KL0" else r.prob),cap=cap,
                        complexity=r.complexity,moi=int(flag),n_truoc=r.done,
                        allowed=int(not(protect and r.done<5 and r.complexity==4))))
    return rows,targets
def milp(a,targets,Q):
    t=time.perf_counter()
    edges=[e for e in a.c if a.d[e]<=a.cap[e[1]] and a.cap[e[1]]>0]
    obj=[a.c[e] for e in edges]+[a.P]*len(a.jobs)+[Q]*len(targets)+[10]
    peak=len(obj)-1
    ix=[];jx=[];vx=[];lo=[];hi=[]
    def con(v,l=-np.inf,h=np.inf):
        for j,x in v:
            ix.append(len(lo));jx.append(j);vx.append(x)
        lo.append(l);hi.append(h)
    for n,i in enumerate(a.jobs):
        con([(k,1) for k,e in enumerate(edges) if e[0]==i]+[(len(edges)+n,1)],1,1)
    for j,c in a.cap.items():
        if c<=0:continue
        v=[(k,a.d[e]) for k,e in enumerate(edges) if e[1]==j]
        if v:
            con(v,h=c)
            con(v+[(peak,-c)],h=0)
    for n,j in enumerate(sorted(targets)):
        con([(k,1) for k,e in enumerate(edges) if e[1]==j]+[(len(edges)+len(a.jobs)+n,1)],l=1)
    A=coo_matrix((vx,(ix,jx)),shape=(len(lo),len(obj))).tocsc()
    res=highs(obj,integrality=[1]*peak+[0],bounds=Bounds(0,[1]*len(obj)),constraints=LinearConstraint(A,lo,hi),limit=60)
    if res.x is None:raise RuntimeError(res.message)
    sel=dict.fromkeys(a.jobs)
    for k,(i,j) in enumerate(edges):
        if res.x[k]>.5:sel[i]=j
    return sel,dict(status='optimal' if res.success else 'limit',nodes=res.mip_node_count,
        seconds=time.perf_counter()-t,gap=res.mip_gap,solver_obj=res.fun,limit=int(res.status==1))
def refine(a,sel,targets,Q,score):
    while True:
        best=score(sel)-1e-8
        winner=None
        for i in a.jobs:
            for j in a.opts[i]:
                if sel[i]!=j:
                    tmp=sel.copy();tmp[i]=j
                    v=score(tmp)
                    if v<best:best=v;winner=tmp
        for i,l in itertools.combinations(a.jobs,2):
            u,v=sel[i],sel[l]
            if u!=v and (u is None or u in a.opts[l]) and (v is None or v in a.opts[i]):
                tmp=sel.copy();tmp[i]=v;tmp[l]=u
                z=score(tmp)
                if z<best:best=z;winner=tmp
        if winner is None:return sel
        sel=winner
def solve(frame,new,strategy,kl,k,variant='base',factor=.7,Q=20,t1=False):
    d=frame if isinstance(frame,list) else list(frame.itertuples(index=False))
    rows,targets=options(d,new,kl,k,factor,Q,t1)
    if kl!='KL4':Q=0
    a=object.__new__(Problem)
    a.cap={r.person:r.capacity for r in d}
    a.cap.update({r['person']:r['cap'] for r in rows})
    a.jobs=sorted({r.job for r in d})
    a.days={r.job:r.days for r in d}
    a.r={(r.job,r.person):r for r in d if r.eligible}
    a.d={(r['job'],r['person']):r['h'] for r in rows if r['allowed']}
    a.c={e:r['h']+8*r['prob'] for r in rows if r['allowed'] for e in [(r['job'],r['person'])]}
    a.dur=a.d
    a.mu=10
    a.opts={i:[] for i in a.jobs}
    for i,j in a.d:
        if a.d[i,j]<=a.cap[j]:a.opts[i].append(j)
    from .v4_solver import penalty
    _,v4bound=penalty(a.r)
    bound=max(v4bound,sum(max((a.c[i,j] for j in a.opts[i]),default=0.) for i in a.jobs)+10)+Q*len(new)
    a.P=math.floor(bound)+1
    def score(sel):
        used=Counter();value=0
        for i,j in sel.items():
            if j is None:value+=a.P
            else:
                used[j]+=a.d[i,j]
                if used[j]>a.cap[j]+1e-7:return math.inf
                value+=a.c[i,j]
        return value+10*max((h/a.cap[j] for j,h in used.items()),default=0.)+Q*len(targets-used.keys())
    stats=dict(status='heuristic',nodes=0,seconds=0.,gap=None,solver_obj=None,limit=0)
    if strategy=='CL4':sel,stats=milp(a,targets,Q)
    elif strategy=='CL8+' and targets:
        initial={}
        for j in sorted(targets):
            eligible=[i for i in a.jobs if i not in initial and (i,j) in a.d and a.r[i,j].complexity<=3 and a.d[i,j]<=a.cap[j]]
            if eligible:initial[min(eligible,key=lambda i:a.c[i,j])]=j
        orig=a.jobs
        a.jobs=[i for i in orig if i not in initial]
        for i,j in initial.items():a.cap[j]-=a.d[i,j]
        initial.update(a.greedy('CL8'))
        a.jobs=orig
        for r in rows:a.cap[r['person']]=r['cap']
        sel=refine(a,initial,targets,Q,score)
    else:sel=a.greedy(strategy)
    value=score(sel)
    assert math.isfinite(value)
    if strategy=='CL4' and abs(value-stats['solver_obj'])>1e-6:stats.update(status='mismatch')
    raw=Counter();count=Counter();hours=Counter();late=Counter();hard=0
    tc={r.person:r.true_cap for r in d}
    pred={(r['job'],r['person']):r['h'] for r in rows}
    for i,j in sel.items():
        if j is not None:raw[j]+=round(1000*a.r[i,j].raw)
    detail={};errors=[];easy=set()
    for (i,j),h in pred.items():
        r=a.r[i,j]
        if j in new:
            errors.append(h-r.raw)
            if r.complexity<=3:easy.add(j)
        actual=r.slow if raw[j]>900*tc[j] else r.raw
        y=int(duration(actual,r.load,r.lost)>r.days+r.change)
        detail[i,j]=(h,actual,y)
        if sel[i]==j:
            hours[j]+=actual;count[j]+=1;late[j]+=y
            hard+=int(j in new and r.complexity==4)
    loads={j:hours[j]/max(.001,c) for j,c in tc.items()}
    old=[loads[j] for j in tc if j not in new]
    gap={j:max(0,hours[j]-tc[j]) for j in tc}
    jobs=sum(count[j] for j in new)
    m=max(1,len(new))
    metrics=dict(strategy=strategy,kl=kl,variant=variant,M1=np.mean(np.abs(errors)) if errors else np.nan,
            M1b=np.mean(errors) if errors else np.nan,M2=sum(gap[j] for j in new)/m,
            M3=sum(count[j]==0 for j in easy)/len(easy) if easy else np.nan,
            M4=sum(hours.values())+8*sum(late.values()),jobs=jobs/m,hours=sum(hours[j] for j in new)/m,
            load=sum(loads[j] for j in new)/m,late=sum(late[j] for j in new)/m,hard=hard/jobs if jobs else np.nan,
            unassigned=len(sel)-sum(count.values()),overloaded=sum(v>1e-8 for v in gap.values()),
            cv=np.std(old)/np.mean(old) if sum(old)>0 else 0,max_over=max((gap[j] for j in tc if j not in new),default=0),
            lost_candidates=sum(not [j for x,j in a.d if x==i] and any(u==i for u,v in a.r) for i in a.jobs),objective=value,Q=Q,P=a.P,bound=bound,**stats)
    return metrics,sel,rows,detail

def first(s,w,p,d,k,out):
    forecasts=[];scored=[];traces=[]
    for j,x in p.groupby('person'):
        train=d[d.person!=j]
        assert not train.person.eq(j).any()
        f=model(train)(masked(x))
        rg,source,size=groups(train[train.split=='train'],x.block.iloc[0],x.level.iloc[0])
        f['rg']=rg;f['rj']=1.
        scored.append(f)
        log=d[d.person==j].sort_values(['end','job'])
        for b,z in f[f.eligible==1].groupby('batch'):
            prev=log[log.end<z.start.iloc[0]]
            normal=x[(x.batch==b)&(x.eligible==1)].p50
            methods=[('KL0',0,z.p50),('Ridge',0,z.ridge),('KL1',0,z.estimate),('KL2',0,z.estimate*rg),('v4',0,normal)]
            for n in (1,3,5,10):
                r=prev.tail(n)
                methods.append(('KL3',n,blend(z.estimate,rg,gm(r),len(r),k)))
            for label,n,h in methods:
                err=h-z.raw
                forecasts.append(dict(batch=b,person=j,model=label,n=n,mae=err.abs().mean(),bias=err.mean(),count=len(err)))
            traces.append(dict(person=j,batch=b,source=source,size=size,rg=rg,start=z.start.iloc[0],last_end=prev.end.max(),train=len(train[train.split=='train'])))
    write(forecasts,out/'forecast_all.csv')
    write([r for r in forecasts if r['batch']>=27],out/'forecast.csv')
    write(traces,out/'trace.csv')
    scored=pd.concat(scored)
    metrics=[];pairs=[];schedules=[]
    for b,x in p[p.batch>=27].groupby('batch'):
        j=f'P{(b+w)%12:02}'
        x=x.copy()
        x['rg']=x['rj']=1.
        ii=x.index[x.person==j]
        x.loc[ii,:]=scored.loc[ii,x.columns]
        frame=list(x.itertuples(index=False))
        configs=[(st,'KL'+str(i),'base',{}) for st in ('CL3','CL6','CL8+','CL4') for i in (0,1,2,3,4)]
        if s=='C':
            for key,vals in [('k',[5,10,20]),('factor',[.7,.85,1]),('q',[0,20,50])]:
                for v in vals:configs.append(('CL8+','KL4',f'{key}={v}',{key:v}))
        cache={}
        for st,kl,variant,params in configs:
            ix=len(metrics)
            key=(st,'KL2' if kl=='KL3' else kl,params.get('factor',.7),params.get('q',20))
            if key not in cache:
                cache[key]=solve(frame,{j},st,kl,params.get('k',k),variant,key[2],key[3],True)
            m,sel,r,detail=cache[key]
            metrics.append(dict(m,id=ix,scenario=s,world=w,batch=b,kl=kl,variant=variant))
            pairs.extend(dict(a,id=ix) for a in r)
            schedules.extend(dict(id=ix,job=i,person=v or 'NONE') for i,v in sorted(sel.items()))
    write(pairs,out/'pairs.csv.gz')
    write(schedules,out/'schedules.csv.gz')
    write(metrics,out/'metrics.csv')

