"""A2 independent reconstruction using raw assignments, predicted pairs and integer hours."""
from pathlib import Path
import numpy as np
import pandas as pd
from .the_gioi_v4 import world_ci
from collections import Counter,defaultdict
from math import fsum
root=Path('thuc_nghiem/EXP-23')
out=Path('kiem_tra_v4/KC-V4-23')
tables=Path('so_lieu/bang')
replay=Path('kiem_chung/_tam/v4r23')
def read(path):return pd.read_csv(path,float_precision='round_trip')
def audit(tag):
    d=read(root/(tag+'.csv'))
    a=read(root/(tag+'.csv.gz'))
    pairs=read(root.parent/'EXP-22'/tag/'pairs.csv.gz')
    assert len(d)==286 and len(a)==286*24 and d.scenario.eq(tag[0]).all() and d.world.eq(int(tag[1:])).all()
    keys=['batch','model','strategy']
    assert not d.duplicated(keys).any() and not a.duplicated(keys+['job']).any()
    selections={k:dict(zip(g.job,g.person)) for k,g in a.groupby(keys)}
    for b,g in pairs[pairs.batch>=27].groupby('batch'):
        cap=dict(zip(g.person,g.capacity))
        true=dict(zip(g.person,g.true_cap))
        valid={(r.job,r.person):r for r in g.itertuples() if r.eligible}
        mx=defaultdict(float)
        for (i,j),r in valid.items():mx[i]=max(mx[i],r.slow,r.estimate,r.ridge,r.p50,getattr(r,'p80',0))
        bound=sum(mx.values())*(1+100/min(c for c in list(true.values())+list(cap.values()) if c>0))+16*len(mx)
        for row in d[d.batch==b].itertuples():
            st=row.strategy
            sel=selections[b,row.model,st]
            assert set(sel)==set(g.job)
            assert row.penalty>bound and abs(row.bound-bound)<1e-6
            total=Counter()
            workers=[valid[i,j] for i,j in sel.items() if j!='NONE']
            for r in workers:total[r.person]+=round(1000*r.raw)
            actual=Counter();pred=Counter()
            cost=[];late=0
            for r in workers:
                j=r.person
                h=r.slow if total[j]>900*true[j] else r.raw
                actual[j]+=h
                pred[j]+=getattr(r,row.model)
                late+=int(round(h*1000)+1000*(r.load+r.lost)>8000*(r.days+r.change))
                cost.append(getattr(r,row.model)+8*r.prob)
            c=true if st=='CL5b' else cap
            used=actual if st=='CL5b' else pred
            assert all(used[j]<=c[j]+1e-6 for j in c)
            n=24-len(workers)
            narrow=fsum(actual.values())+8*late
            oracle=st.startswith('CL5')
            load=actual if oracle else pred
            score=(narrow if oracle else fsum(cost))+row.penalty*n+10*max(load[j]/c[j] for j in c)
            assert abs(score-row.objective)<1e-6,(tag,b,st,score,row.objective)
            assert abs(narrow-row.narrow)<1e-6 and abs(row.hours-sum(actual.values()))<1e-6 and late==row.late and n==row.unassigned
            assert row.overloaded==sum(actual[j]>true[j]+1e-8 for j in true)
    return d
def compare(tag):
    a,b=[read(x/(tag+'.csv')).sort_values(['batch','strategy','model']) for x in (root,replay)]
    assert a.shape==b.shape
    r=[]
    for c in a.columns:
        if c=='seconds':continue
        same=np.isclose(a[c],b[c],rtol=0,atol=1e-6,equal_nan=True) if a[c].dtype.kind in 'fi' else a[c]==b[c]
        for ix in a.index[~same]:r.append((tag,ix,c,a.loc[ix,c],b.loc[ix,c]))
    sort=['batch','model','strategy','job']
    a,b=[read(x/(tag+'.csv.gz')).sort_values(sort).reset_index(drop=True) for x in (root,replay)]
    assert a[sort].equals(b[sort])
    for ix in a.index[a.person!=b.person]:r.append((tag,ix,'person',a.loc[ix,'person'],b.loc[ix,'person']))
    return r
def finish(d):
    f=d[d.model.eq('p50')].rename(columns={'scenario':'variant'})
    world_ci(f).to_csv(tables/'BANG-16.csv',index=False,encoding='utf-8-sig')
    t=d[d.strategy.isin(['CL4','CL5a','CL5b'])].copy()
    t['exception']=(t.status!='optimal')|t.gap.isna()|(t.gap>1e-4)
    t.to_csv(tables/'BANG-17.csv',index=False)
    assert len(t)==7800 and t.cbc_status.notna().sum()==30
    idx=['scenario','world','batch']
    m=t[t.strategy=='CL4'][idx+['model','narrow','unassigned']]
    for st in ['CL5a','CL5b']:
        c=t[t.strategy==st][idx+['narrow','unassigned']].rename(columns={'narrow':st,'unassigned':'skip_'+st})
        m=m.merge(c,on=idx,validate='many_to_one')
        m['delta_'+st]=m.narrow-m[st]
    m[(m.delta_CL5b< -1e-6)|((m.delta_CL5a< -1e-6)&m.model.eq('p50'))].to_csv(out/'counterexamples.csv',index=False)
    m.to_csv(out/'regret.csv',index=False)
    w=m.groupby(['scenario','model','world']).mean(numeric_only=True).drop(columns='batch')
    rows=[]
    for (s,model),g in w.groupby(level=[0,1]):
        ids=np.random.default_rng(42).integers(0,20,(100000,20))
        for col in g:
            x=g[col].to_numpy()
            lo,hi=np.quantile(x[ids].mean(1),[.025,.975])
            rows.append([s,model,col,x.mean(),lo,hi])
    pd.DataFrame(rows,columns=['scenario','model','metric','mean','lo','hi']).to_csv(tables/'BANG-18.csv',index=False)
if __name__=='__main__':
    out.mkdir(parents=True,exist_ok=True)
    runs=[];diff=[]
    for p in sorted(root.glob('[ABC]??.csv.gz')):
        tag=p.name[:3]
        runs.append(audit(tag))
        if (replay/p.name).exists():diff.extend(compare(tag))
        print(tag,len(diff),flush=True)
    pd.DataFrame(diff,columns=['tag','row','field','official','replay']).to_csv(out/'diff.csv',index=False)
    if len(runs)==60:finish(pd.concat(runs,ignore_index=True))
