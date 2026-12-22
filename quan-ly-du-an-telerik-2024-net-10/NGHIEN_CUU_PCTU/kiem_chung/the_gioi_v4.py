"""Independent world-level inference following locked plan 38eea99."""
import numpy as np
import pandas as pd
from scipy.stats import rankdata

METRICS=('hours','late','overloaded','unassigned')
LADDER=[('CL3','CL6'),('CL6','CL7'),('CL7','CL8+'),('CL8+','CL4')]
PRIMARY=[(c,'CL4') for c in ('CL3','CL6','CL7','CL8+','CL5b')]
def world_ci(frame,reps=100000):
    cases=sorted(frame.variant.unique())
    assert cases==['A','B','C']
    R=frame.world.nunique()
    assert R in (10,20)
    assert frame.groupby(['variant','strategy','world']).size().eq(26).all()
    assert not frame.duplicated(['variant','strategy','world','batch']).any()
    assert frame[list(METRICS)].notna().all().all()
    weeks=frame.groupby(['variant','strategy','world'])[list(METRICS)].mean()
    idx=np.random.default_rng(42).integers(0,R,(reps,R))
    rows=[];boots=[]
    for v in cases:
        for before,after in dict.fromkeys(PRIMARY+LADDER):
            for metric in METRICS:
                a=weeks.loc[(v,before),metric].sort_index()
                b=weeks.loc[(v,after),metric].sort_index()
                assert a.index.equals(b.index) and len(a)==R
                delta=(b-a).to_numpy()
                mean=delta.mean()
                same=int(np.count_nonzero(delta*np.sign(mean)>0))
                bs=delta[idx].mean(1)
                p=min(1.,2*(1+min(np.count_nonzero(bs<=0),np.count_nonzero(bs>=0)))/(reps+1))
                rows.append(dict(variant=v,before=before,after=after,metric=metric,R=R,base=a.mean(),value=b.mean(),delta=mean,same=same,p=p,primary=(before,after) in PRIMARY,ladder=(before,after) in LADDER,zero=bool((a==0).all() and (b==0).all())))
                boots.append(np.sort(bs))
    df=pd.DataFrame(rows)
    sub=df[df.primary].sort_values('p',kind='stable')
    assert len(sub)==60
    factor=61-rankdata(sub.p,method='min')
    df.loc[sub.index,'p_holm']=np.minimum(1,np.maximum.accumulate(sub.p.to_numpy()*factor))
    df.loc[sub.index,'alpha']=.05/factor
    for i,r in df.iterrows():
        lo,hi=np.quantile(boots[i],[.025,.975],method='linear')
        df.loc[i,['lo','hi']]=lo,hi
        if r.primary:
            lower,upper=np.quantile(boots[i],[r.alpha/2,1-r.alpha/2],method='linear')
            df.loc[i,['lo_holm','hi_holm']]=lower,upper
            score=int(r.p_holm<=.05 and (lower>0 or upper<0))+int(r.same/R>=.9)
            label='Không khác biệt' if r.zero else ['Không có cơ sở','Gợi ý','Có cơ sở'][score]
        else:
            label='Mô tả'
        df.loc[i,'label']=label
    return df

def test_world():
    rows=[]
    for v in 'ABC':
        for i in range(10):
            for w in range(26):
                for c in ('CL3','CL6','CL7','CL8+','CL4','CL5b'):
                    rows.append(dict(variant=v,world=i,batch=w,strategy=c,hours=int(c!='CL4'),late=int(c=='CL4'),overloaded=1,unassigned=0))
    f=world_ci(pd.DataFrame(rows),10000)
    assert len(f[f.ladder])==48
    assert len(f[f.primary])==60
    assert f[f.primary & (f.metric=='hours')].label.eq('Có cơ sở').all()
    assert f[f.primary & (f.metric=='unassigned')].label.eq('Không khác biệt').all()
    assert f[f.primary & (f.metric=='overloaded')].label.eq('Không có cơ sở').all()
    assert np.isclose(f.p_holm.min(),120/10001)
