import time
from collections import defaultdict
import numpy as np
import pandas as pd
from scipy.optimize import milp,Bounds,LinearConstraint
from scipy.sparse import coo_matrix
from sklearn.ensemble import RandomForestRegressor,RandomForestClassifier
from sklearn.linear_model import LogisticRegression
from sklearn.preprocessing import StandardScaler
from sklearn.pipeline import make_pipeline

def predict(df,pairs,seed):
    train=df[(df.batch<=26)&(df.end<df[df.batch==27].start.min())]
    f=['complexity','estimate','level','subtasks','experience','ratio','skill','kind','load','backlog','days','ontime','done']
    a=pairs.copy()
    for target,out,model in [('hours','pred_hours',RandomForestRegressor),('late','pred_late',RandomForestClassifier)]:
        m=model(n_estimators=80,min_samples_leaf=5,random_state=seed).fit(train[f],train[target])
        a[out]=m.predict(a[f]) if target=='hours' else m.predict_proba(a[f])[:,1]
    x=['backlog','ontime','experience','done']
    a['rank']=make_pipeline(StandardScaler(),LogisticRegression()).fit(train[x],1-train.late).predict_proba(a[x])[:,1]
    return a

def solve(rows,strategy,seed,limit=60,nodes=None):
    start=time.perf_counter()
    jobs=defaultdict(list); workers=defaultdict(list)
    cap={};choice={};used=defaultdict(float)
    for r in rows:
        jobs[r.job];cap[r.person]=r.capacity
        # CT-4.3
        if r.eligible and r.pred_hours<=r.capacity and r.capacity>0:
            jobs[r.job].append(r);workers[r.person].append(r)
    pars=rows[0]
    status='greedy';bound=0
    if strategy in ['S4','S5']:
        oracle=strategy=='S5'
        ix=[];jx=[];val=[];cost=[];lo=[];hi=[];assigned=[]
        def constraint(items,l,h):
            for i,v in items:
                ix.append(len(lo));jx.append(i);val.append(v)
            lo.append(l);hi.append(h)
        # CT-4.21
        def duration(r):return r.hours if oracle else r.pred_hours
        # CT-4.4
        def loss(r):return duration(r)+pars.lam*pars.H_tre*(r.late if oracle else r.pred_late)
        for a in jobs.values():
            startcol=len(cost)
            for r in a:
                cost.append(loss(r));assigned.append(r)
            cost.append(pars.penalty);assigned.append(None)
            # CT-4.1
            constraint(((i,1) for i in range(startcol,len(cost))),1,1)
        loc={(r.job,r.person):i for i,r in enumerate(assigned) if r}
        for j,a in workers.items():
            # CT-4.2
            constraint([(loc[r.job,j],r.pred_hours) for r in a],0,cap[j])
            # CT-4.3
            if pars.mu:constraint([(loc[r.job,j],duration(r)) for r in a]+[(len(cost),-cap[j])],-np.inf,0)
        n=len(cost)
        A=coo_matrix((val,(ix,jx)),shape=(len(lo),n+1)).tocsc()
        options=dict(time_limit=limit,mip_rel_gap=0.)
        if nodes is not None:options['node_limit']=nodes
        # CT-4.4
        result=milp(cost+[pars.mu],integrality=[1]*n+[0],bounds=Bounds(0,[1]*n+[np.inf]),constraints=LinearConstraint(A,lo,hi),options=options)
        if result.x is None:return solve(rows,'Greedy',seed)[0],'fallback',time.perf_counter()-start,None
        status='optimal' if result.success else 'limit'
        bound=result.mip_gap
        for i,r in enumerate(assigned):
            if r and result.x[i]>.5:choice[r.job]=r
    else:
        rng=np.random.default_rng(seed+int(pars.batch))
        # CT-4.18
        for k,a in jobs.items():
            valid=[r for r in a if used[r.person]+r.pred_hours<=cap[r.person]]
            if not valid:continue
            if strategy=='S1':r=valid[int(rng.integers(len(valid)))]
            elif strategy=='S2':r=min(valid,key=lambda x:used[x.person]/cap[x.person])
            elif strategy=='S3':r=max(valid,key=lambda x:x.rank)
            else:r=min(valid,key=lambda x:x.pred_hours+pars.lam*pars.H_tre*x.pred_late+pars.mu*(used[x.person]+x.pred_hours)/cap[x.person])
            choice[k]=r;used[r.person]+=r.pred_hours
    return choice,status,time.perf_counter()-start,bound

def evaluate(rows,strategy,seed,limit,nodes):
    chosen,status,seconds,bound=solve(rows,strategy,seed,limit,nodes)
    cap={r.person:r.capacity for r in rows};jobs={r.job:r for r in rows}
    p=rows[0]
    used=defaultdict(float);real=defaultdict(float)
    top={}
    for r in rows:
        if r.eligible and (r.job not in top or top[r.job].rank<r.rank):top[r.job]=r
    for r in chosen.values():
        used[r.person]+=r.pred_hours;real[r.person]+=r.hours
    assert all(used[j]<=cap[j]+1e-5 for j in cap)
    loads=np.array([real[j]/cap[j] for j in cap])
    h=sum(real.values());late=sum(r.late for r in chosen.values())
    missing=len(jobs)-len(chosen)
    stats=dict(hours=h,late=late,overloaded=int(sum(loads>1)),max_load=max(loads),sd_load=loads.std(),
        unassigned=missing,seconds=seconds,objective=h+p.lam*p.H_tre*late+p.mu*max(loads)+p.penalty*missing)
    ans=[]
    for k,r in jobs.items():
        a=chosen.get(k);t=top.get(k)
        row=(a or r)._asdict()
        if not a:row.update(person='NONE',hours=0,late=0,pred_hours=0,pred_late=0,eligible=0)
        reason='Chưa giao do giới hạn nguồn lực'
        if a:
            reason=f'{a.pred_hours:.2f} h, trễ {a.pred_late:.1%}, tải {used[a.person]/cap[a.person]:.1%}'
            if a!=t:reason+=f'. Hạng đầu {t.person} ' + ('không đủ giờ còn lại' if used[t.person]+t.pred_hours>cap[t.person] else 'khác lựa chọn theo chiến lược '+strategy)
        row.update(strategy=strategy,seconds=seconds,objective=stats['objective'],status=status,mip_gap=bound,reason=reason)
        ans.append(row)
    return ans,stats

def gap_hours_late(hours,late,oracle_hours,oracle_late,weight):
    """Compare hours plus late penalty on assigned jobs only."""
    return 100*((hours+weight*late)/(oracle_hours+weight*oracle_late)-1)

def task(args):
    frame,strategies,limit,nodes=args
    rows=list(frame.itertuples(index=False))
    results={};out=[]
    for s in strategies:
        a,stats=evaluate(rows,s,int(frame.seed.iloc[0]),limit,nodes)
        results[s]=stats;out.extend(a)
    # CT-4.23
    if 'S5' in results:
        for stat in results.values():stat['gap']=100*(stat['objective']/results['S5']['objective']-1)
    return out,results

def frames(df,pairs,cfg,nc):
    for seed in cfg['seeds']:
        a=predict(df,pairs,seed).assign(seed=seed,lam=float(cfg['lambda']),mu=float(cfg['mu']),H_tre=cfg['H_tre'],penalty=cfg['penalty'],scenario='base')
        cols='seed batch scenario job person project level member eligible capacity load backlog pred_hours pred_late rank hours late lam mu H_tre penalty'.split()
        a=a[cols]
        for b,g in a.groupby('batch'):
            if nc==3:
                yield g,['S1','S2','S3','S4','S5'],60,None
            elif b==27:
                for l in [0,.5,1,2]:
                    for m in [0,10,50]:
                        yield g.assign(lam=l,mu=m,scenario=f'L{l}_M{m}'),['S4'],60,150
                for c in [.7,.9,1.1]:
                    factor=c*g[g.eligible==1].groupby('job').pred_hours.mean().sum()/g.drop_duplicates('person').capacity.sum()
                    yield g.assign(capacity=g.capacity*factor,scenario=f'C{c}'),['S4'],60,100
                for z in [.1,.25]:
                    noise=np.random.default_rng(seed).normal(size=len(g))
                    yield g.assign(pred_hours=g.pred_hours*np.maximum(.1,1+noise*z),scenario=f'E{z}'),['S4'],60,150
                for n in [20,60,120]:
                    for k in [50,200,500]:
                        jobs=np.arange(k)
                        if cfg.get('fallback_only'):
                            if f'N{n}_K{k}' not in cfg['fallback_only']:continue
                        elif cfg['quick'] and (n,k)!=(20,50):continue
                        pick=np.tile(np.arange(n),k)
                        ix=(np.repeat(jobs, n)%24)*12+pick%12
                        f=g.iloc[ix].reset_index(drop=True)
                        f['person']='P'+pd.Series(pick).astype(str)
                        f['job']='J'+pd.Series(np.repeat(jobs,n)).astype(str)
                        yield f.assign(scenario=f'N{n}_K{k}'),['S4','Greedy'],60,1
            if cfg['quick']:break

def run(df,pairs,cfg,out,nc):
    from concurrent.futures import ProcessPoolExecutor
    data=[];stats=[]
    def generate():
        wrote=False
        for i,item in enumerate(frames(df,pairs,cfg,nc)):
            g=item[0]
            if cfg.get('fallback_only'):
                if g.scenario.iloc[0] not in cfg['fallback_only']:continue
                item=(*item[:3],cfg['node_limit'])
            g.to_csv(out/'pairs.csv',index=False,mode='a' if wrote else 'w',header=not wrote)
            wrote=True
            yield item
    with ProcessPoolExecutor(max_workers=4) as pool:
        for ans,values in pool.map(task,generate()):
            data.extend(ans)
            for s,d in values.items():stats.append(dict(strategy=s,scenario=ans[0]['scenario'],batch=ans[0]['batch'],seed=ans[0]['seed'],**d))
    pd.DataFrame(data).to_csv(out/'du_doan.csv',index=False)
    table=pd.DataFrame(stats)
    table.to_csv(out/'per_batch.csv',index=False)
    result={}
    for (scenario,s),part in table.groupby(['scenario','strategy']):
        result[s if nc==3 else scenario+'_'+s]={k:dict(mean=float(part[k].mean()),std=float(part[k].std()) if len(part)>1 else 0) for k in part.columns[4:]}
    return dict(metrics=result)
