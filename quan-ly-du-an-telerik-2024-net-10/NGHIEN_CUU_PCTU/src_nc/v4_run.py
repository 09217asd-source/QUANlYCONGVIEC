"""EXP-23. Evaluate all scheduled policies, store individual assignments and batch statistics."""
import os
for key in ('OMP_NUM_THREADS','OPENBLAS_NUM_THREADS','MKL_NUM_THREADS'):os.environ[key]='1'
from pathlib import Path
from concurrent.futures import ProcessPoolExecutor,as_completed
import time,argparse
import numpy as np
import pandas as pd
from .v4_solver import Problem,states
from .v4_common import manifest

CROSS=set(np.random.default_rng(42).choice(60*26,30,replace=False))
STRATS=['CL2','CL3','CL6','CL7','CL8','CL8+','CL4','CL5a','CL5b']

def evaluate(p,strategy,sel):
    real=states(sel,p.r)
    h={j:0 for j in p.cap}
    late=0
    for i,j in sel.items():
        if j is not None:
            d,l=real[i,j]
            h[j]+=d
            late+=l
    ratios=np.array([h[j]/p.true[j] for j in h])
    return dict(hours=sum(h.values()),late=late,overloaded=sum(h[j]>p.true[j]+1e-8 for j in h),
        max_load=ratios.max(),unassigned=sum(j is None for j in sel.values()),
        narrow=sum(h.values())+8*late,cv=ratios.std()/ratios.mean() if ratios.mean() else 0,
        excess=max(0,max(h[j]-p.true[j] for j in h)))

def batch(s,w,b,g):
    records=[]; schedules=[]
    for model in ('p50','ridge','estimate'):
        p=Problem(g,model)
        for st in (STRATS if model=='p50' else ['CL4']):
            k=dict(scenario=s,world=w,batch=b,model=model,strategy=st)
            if st in ('CL4','CL5a','CL5b'):
                sel,stats=p.milp(st)
            else:
                start=time.perf_counter()
                sel=p.greedy(st)
                stats=dict(status='greedy',seconds=time.perf_counter()-start,objective=p.verify(st,sel))
            if model=='p50' and st=='CL4' and (20*'ABC'.index(s)+w)*26+b-27 in CROSS:
                status,value=p.cbc()
                stats.update(cbc_status=status,cbc_objective=value,cbc_diff=abs(value-stats['objective']))
            result=evaluate(p,st,sel)
            records.append(dict(**k,**stats,**result,penalty=p.P,bound=p.bound))
            for i,j in sel.items():
                schedules.append(dict(**k,job=i,person=j or 'NONE'))
    return records,schedules

def run(task):
    src,out,tag=task
    if (out/f"{tag}.csv").exists() and (out/f"{tag}.csv.gz").exists():
        assert len(pd.read_csv(out/f"{tag}.csv"))==286 and len(pd.read_csv(out/f"{tag}.csv.gz"))>0
        return
    s,w=tag[0],int(tag[1:])
    data=pd.read_csv(src/tag/'pairs.csv.gz',float_precision='round_trip')
    records=[]; schedules=[]
    for b,g in data[data.batch>=27].groupby('batch'):
        r,h=batch(s,w,b,g)
        records.extend(r)
        schedules.extend(h)
    d=pd.DataFrame(records)
    d.to_csv(out/f'{tag}.csv',index=False)
    pd.DataFrame(schedules).to_csv(out/f'{tag}.csv.gz',index=False,compression={'method':'gzip','mtime':0})
    print(tag,round(d.seconds.sum(),2),flush=True)

def summarize(out):
    d=pd.concat([pd.read_csv(path) for path in sorted(out.glob('[ABC]??.csv'))],ignore_index=True)
    assert len(d)==60*26*11 and d.cbc_status.notna().sum()==30
    d.to_csv(out/'theo_dot.csv',index=False)
    v=d[d.strategy.isin(['CL4','CL5a','CL5b'])&d.model.eq('p50')].pivot(index=['scenario','world','batch'],columns='strategy',values='narrow')
    v.to_csv(out/'oracle_v4.csv')
    v[(v.CL5a>v.CL4+1e-6)|(v.CL5b>v.CL4+1e-6)].to_csv(out/'oracle_violations.csv')
    d[(d.status.isin(['limit','mismatch']))|(d.gap>.0001)|(d.cbc_diff>1e-6)].to_csv(out/'exceptions.csv',index=False)
    manifest(out)
if __name__=='__main__':
    ap=argparse.ArgumentParser()
    ap.add_argument('--src',type=Path,default=Path('thuc_nghiem/EXP-22'))
    ap.add_argument('--out',type=Path,default=Path('thuc_nghiem/EXP-23'))
    ap.add_argument('--workers',type=int,default=8)
    args=ap.parse_args()
    args.out.mkdir(parents=True,exist_ok=True)
    with ProcessPoolExecutor(args.workers) as pool:
        tasks=[pool.submit(run,(args.src,args.out,f'{s}{w:02}')) for w in range(20) for s in 'ABC']
        for t in as_completed(tasks):t.result()
    summarize(args.out)
