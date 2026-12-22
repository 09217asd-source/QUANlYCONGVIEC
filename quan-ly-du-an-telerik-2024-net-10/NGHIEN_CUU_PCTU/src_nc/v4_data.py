"""World generation, calibration and forecasts for locked EXP-22."""
import os
for key in ('OMP_NUM_THREADS','OPENBLAS_NUM_THREADS','MKL_NUM_THREADS'):os.environ[key]='1'
import argparse, json, subprocess
from pathlib import Path
from datetime import datetime
from concurrent.futures import ProcessPoolExecutor
from collections import Counter
import numpy as np
import pandas as pd
from sklearn.ensemble import HistGradientBoostingRegressor,RandomForestClassifier
from sklearn.linear_model import LogisticRegression,Ridge
from sklearn.pipeline import make_pipeline
from sklearn.preprocessing import StandardScaler
from ._fit import CAT,NUM,features,prepare
from .v4_common import split,duration,manifest
from .dac_trung import history
from nguon_mo.cong_suc import sip

def anchor():
    valid,counts=sip.dataset()
    d=valid[(valid.EstimateOn<valid.StartedOn)&(valid.CompletedOn<sip.CUTOFF)]
    z=np.log(d.HoursActual/d.HoursEstimate).to_numpy()
    k,n=pd.factorize(d.ProjectCode,sort=True)
    weights=np.random.default_rng(42).multinomial(len(n),np.repeat(1/len(n),len(n)),size=10000)
    tot=weights@np.bincount(k)
    ss=weights@np.bincount(k,weights=z*z)-(weights@np.bincount(k,weights=z))**2/tot
    bounds=np.quantile(np.sqrt(ss/(tot-1)),[.025,.975])
    return dict(sigma=z.std(ddof=1),ci=bounds.tolist(),n=len(z),projects=len(n),input=counts,
                seed=42,source=sip.COMMIT,sha256=sip.DIGEST,credit=sip.ATTRIBUTION)

def world(s,w,sigma):
    seed=41000+100*'ABC'.index(s)+w
    rng=np.random.default_rng(seed)
    aux=np.random.default_rng(seed+10000)
    names=aux.permutation(12)
    block,level,skill=[(aux.permutation(12) if s=='C' else np.arange(12)).tolist() for _ in range(3)]
    speed=np.exp(.2*aux.normal(size=12)) if s=='C' else np.ones(12)
    past=[]; pairs=[]
    for b in range(1,53):
        t=pd.Timestamp('2025-01-06')+pd.Timedelta(weeks=b-1)
        team=[]
        for j in range(12):
            leave=int(rng.choice([0,8,16],p=[.8,.15,.05]))
            backlog=int(rng.integers(0,4))
            load=backlog*int(rng.integers(2,5))
            lost=4 if s=='C' and aux.random()<.2 else 0
            team.append(dict(person=f'P{names[j]:02}',block=['K1','K2','KTXD'][block[j]%3],
                level=1+level[j]%4,leave=leave,load=load,backlog=backlog,
                capacity=40-load-leave,lost=lost,true_cap=40-load-leave-lost))
        hist={(j,k):history(past,p['person'],k,t) for j,p in enumerate(team) for k in range(4)}
        selected=[]
        for i in range(24):
            k,c,sub,proj,days=map(int,rng.integers([0,1,1,0,1],[4,5,6,3,6]))
            est=round((2+2.8*c+sub*.65)*rng.lognormal(0,.20),2)
            change=int(aux.choice([-1,1])) if s=='C' and aux.random()<.15 else 0
            shock=rng.normal()
            candidates=[]
            for j,p in enumerate(team):
                h=hist[j,k]; lev=p['level']; load=p['load']
                m=1 if skill[j]%4==k else .75 if (skill[j]+k)%3 else .5
                member=block[j]%3!=proj
                ok=member and (c<4 or m>=.75)
                u=min(h['experience'],20)/20
                base=est*.76+.95*c+3*(1-m)+.14*load-.7*lev-1.2*u
                if s=='B':base+=c*c*(1-m)*.55+load*(c>2)*.28-1.5*u*lev
                sd={'A':.18,'B':.09+.065*c,'C':sigma}[s]
                mult=np.exp(sd*(.6*shock+.8*rng.normal()))*speed[j]
                raw=max(.001,round(max(.5,base)*mult,3))
                slow=round(raw*1.1,3) if s=='C' else raw
                d=dict(**p,**h,batch=b,job=f'J{b:02}_{i:02}',project=proj,kind=k,skill=m,
                       member=int(member),eligible=int(ok),phase=1+i%3,complexity=c,subtasks=sub,estimate=est,
                       start=t,days=days,change=change,raw=raw,slow=slow,mult=mult,observed=0)
                if ok:candidates.append(d)
                if b>=21:pairs.append(d)
            pick=candidates[rng.integers(len(candidates))]
            pick['observed']=1
            selected.append(pick)
        totals=Counter()
        for a in selected:totals[a['person']]+=round(1000*a['raw'])
        for a in selected:
            hrs=a['slow'] if totals[a['person']]>900*a['true_cap'] else a['raw']
            days=duration(hrs,a['load'],a['lost'])
            past.append(dict(a,hours=hrs,end=t+pd.Timedelta(days=days),late=int(days>a['days']+a['change']),
                             original_late=int(days>a['days'])))
    return split(pd.DataFrame(past)),pd.DataFrame(pairs)

def model(d):
    data,enc,(X,_,_),(y,_,_)=prepare(d,'hours')
    train=data[0]
    assert len(X)==len(train)
    assert not set(CAT+NUM)&{'hours','raw','slow','end','late','change','mult','lost','true_cap'}
    x=['backlog','ontime','experience','done']
    rank=make_pipeline(StandardScaler(),LogisticRegression()).fit(train[x],1-train.late)
    p50=HistGradientBoostingRegressor(random_state=42,max_iter=70,max_leaf_nodes=15,
            early_stopping=False,loss='quantile',quantile=.5,l2_regularization=1.).fit(X,y)
    ridge=Ridge(alpha=10).fit(X,y)
    forest=RandomForestClassifier(n_estimators=80,min_samples_leaf=5,random_state=42).fit(X,train.late)
    def predict(p):
        T=enc.transform(features(p))
        p=p.copy()
        p['p50']=np.maximum(.001,p50.predict(T).round(3))
        p['ridge']=np.maximum(.001,ridge.predict(T).round(3))
        p['prob']=forest.predict_proba(T)[:,1].round(6)
        p['rank']=rank.predict_proba(p[x])[:,1]
        p['rule']=(p.estimate+p.load>8*p.days).astype(int)
        return p
    return predict

def run(task):
    s,w,sigma,out=task
    root=out/f'{s}{w:02}'
    root.mkdir()
    d,p=world(s,w,sigma)
    assert len(d)==1248 and d.job.is_unique and len(p)==32*24*12
    assert (d.last_end.isna()|(d.last_end<d.start)).all()
    assert (d.late==(d.end>d.start+pd.to_timedelta(d.days+d.change,unit='D'))).all()
    predict=model(d)
    (root/'nhat_ky.txt').write_text(f'{datetime.now().isoformat()} TEST_ONCE {s} {w} seed={41000+100*"ABC".index(s)+w} fixed model\n','utf8')
    p=predict(p)
    obs=p[p.observed.eq(1)].merge(d[['job','hours','late','original_late','split','end']],on='job',validate='one_to_one')
    assert len(obs)==32*24
    for name,frame in [('lich_su',d),('pairs',p),('du_doan',obs)]:
        frame.to_csv(root/(name+'.csv.gz'),compression={'method':'gzip','mtime':0,'compresslevel':2},index=False,lineterminator='\n')
    print(s,w,flush=True)
    rows=[]
    for step,n,reason in [('generated',len(d),'52x24'),('filtered',len(d)-sum(d.split=='crossing'),'remove crossing'),
          ('crossing',sum(d.split=='crossing'),'end >= next start'),('train',sum(d.split=='train'),'weeks 1-20'),
          ('val',sum(d.split=='val'),'weeks 21-26'),('test',sum(d.split=='test'),'weeks 27-52'),
          ('evaluation',sum(obs.split=='test'),'observed jobs'),('evaluation_pairs',sum(p.batch>26),'all candidates'),
          ('eligible',sum((p.batch>26)&p.eligible.eq(1)),'project and skill')]:
        rows.append(dict(scenario=s,world=w,step=step,n=n,reason=reason))
    return rows

if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--root',type=Path,default=Path('.'))
    parser.add_argument('--workers',type=int,default=5)
    parser.add_argument('--exp',default='EXP-22')
    args=parser.parse_args()
    out=args.root/'thuc_nghiem'/args.exp
    trace=args.root/'du_lieu/TRUY_VET.csv'
    if trace.exists():raise FileExistsError(trace)
    out.mkdir(parents=True)
    a=anchor()
    (out/'sigma.json').write_text(json.dumps(a,indent=2),'utf8')
    print(a['n'],a['sigma'],flush=True)
    with ProcessPoolExecutor(args.workers) as pool:
        rows=[i for result in pool.map(run,[(s,w,a['sigma'],out) for s in 'ABC' for w in range(20)]) for i in result]
    trace.parent.mkdir(exist_ok=True,parents=True)
    pd.DataFrame(rows).to_csv(trace,index=False,lineterminator='\n')
    manifest(out,[trace])
