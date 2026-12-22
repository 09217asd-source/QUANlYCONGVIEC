from pathlib import Path
import numpy as np
import pandas as pd
from .dac_trung import history
from .danh_gia import check

def generate(variant,folder,seed=42):
    rng=np.random.default_rng(seed)
    past=[]; pairs=[]
    for b in range(1,53):
        t=pd.Timestamp('2025-01-06')+pd.Timedelta(weeks=b-1)
        team=[]
        for j in range(12):
            person=f'P{j:02}'
            leave=int(rng.choice([0,8,16],p=[.8,.15,.05]))
            backlog=int(rng.integers(0,4))
            load=backlog*int(rng.integers(2,5))
            team.append(dict(person=person,block=['K1','K2','KTXD'][j%3],level=1+j%4,leave=leave,load=load,backlog=backlog,capacity=40-load-leave))
        hist={(j,k):history(past,p['person'],k,t) for j,p in enumerate(team) for k in range(4)}
        for i in range(24):
            k,c,sub,proj,days=map(int,rng.integers([0,1,1,0,1],[4,5,6,3,6]))
            est=round((2+2.8*c+sub*.65)*rng.lognormal(0,.20),2)
            candidates=[]
            shock=rng.normal()
            for j,p in enumerate(team):
                h=hist[j,k]; level=p['level']; load=p['load']
                skill=1 if j%4==k else .75 if (j+k)%3 else .5
                member=j%3!=proj
                ok=member and (c<4 or skill>=.75)
                # CT-4.20
                u=min(h['experience'],20)/20
                base=est*.76+.95*c+3*(1-skill)+.14*load-.7*level-1.2*u
                if variant=='S2':base+=c*c*(1-skill)*.55+load*(c>2)*.28-1.5*u*level
                sigma=.18 if variant=='S1' else .09+.065*c
                hours=round(max(.5,base)*np.exp(sigma*(.6*shock+.8*rng.normal())),3)
                # CT-3.2
                duration=int(np.ceil((hours+load)/8))
                d=dict(**p,**h,batch=b,job=f'J{b:02}_{i:02}',project=proj,kind=k,skill=skill,
                  member=int(member),eligible=int(ok),phase=1+i%3,complexity=c,subtasks=sub,estimate=est,
                  start=t,due=t+pd.Timedelta(days=days),days=days,end=t+pd.Timedelta(days=duration),
                  # CT-4.9
                  hours=hours,late=int(duration>days),split='train' if b<=36 else 'val' if b<=44 else 'test')
                if ok:candidates.append(d)
                if b>26:pairs.append(d)
            past.append(candidates[rng.integers(len(candidates))])
    df=pd.DataFrame(past)
    check(df)
    folder=Path(folder);folder.mkdir(exist_ok=True,parents=True)
    df.to_csv(folder/(variant+'.csv'),index=False)
    pd.DataFrame(pairs).to_csv(folder/(variant+'_pairs.csv'),index=False)
    return df
