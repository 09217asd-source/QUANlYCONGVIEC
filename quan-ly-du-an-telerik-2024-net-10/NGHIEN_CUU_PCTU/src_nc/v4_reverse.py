from pathlib import Path
import numpy as np
import pandas as pd

def world(tag):
    path=Path('thuc_nghiem/EXP-22')/tag
    d=pd.read_csv(path/'lich_su.csv.gz')
    t=d[d.split=='train']
    x=pd.read_csv(path/'du_doan.csv.gz').query('batch>=27 and observed==1')
    y=x.hours.to_numpy()
    def score(a):
        return 1-np.square(y-a).sum()/np.square(y-y.mean()).sum()
    out=dict(n=len(x),late=x.late.sum(),original_late=x.original_late.sum(),changed=(x.change!=0).sum(),flipped=(x.late!=x.original_late).sum(),interrupted=(x.lost>0).sum(),slower=(x.raw!=x.hours).sum())
    for k in ['estimate','complexity','skill','load','level','experience']:
        slope=t[k].cov(t.hours)/t[k].var()
        out['r2_'+k]=score(t.hours.mean()+slope*(x[k]-t[k].mean()))
    for k in ['p50','ridge','estimate']:
        out['mae_'+k]=np.abs(y-x[k]).mean()
        out['oos_'+k]=score(x[k])
    for k in ['rule','prob']:
        p=(x.estimate+x.load>8*x.days).astype(float) if k=='rule' else x.prob
        label=(p>=.5).astype(int)
        out['accuracy_'+k]=(label==x.late).mean()
        out['f1_'+k]=2*(label*x.late).sum()/(label.sum()+x.late.sum())
        out['brier_'+k]=np.square(p-x.late).mean()
        a=x.late.groupby(p).agg(['sum','size']).sort_index(ascending=False)
        out['ap_'+k]=(a['sum']*a['sum'].cumsum()/a['size'].cumsum()).sum()/x.late.sum()
    return out

def reverse():
    ids=np.random.default_rng(42).choice(20,size=(100000,20))
    tables=pd.concat([pd.read_csv(f'so_lieu/bang/BANG-{k}.csv') for k in [15,19]])
    for s in 'ABC':
        w=pd.DataFrame(world(f'{s}{i:02}') for i in range(20))
        rows=tables[tables.variant==s]
        for r in rows.itertuples():
            names=r.metric.split(' - ')
            x=w[names[0]]-(w[names[1]] if len(names)>1 else 0)
            arr=np.sort(x.to_numpy()[ids].mean(axis=1))
            calc=[x.mean(),*np.interp([.025,.975],np.linspace(0,1,len(arr)),arr)]
            assert r.R==20 and np.allclose(calc,[r.mean,r.lo,r.hi],atol=1e-9,rtol=0),(s,r.metric,calc)
        print(s,len(rows),'OK',flush=True)
if __name__=='__main__':reverse()

def verify_schedule():
    d=pd.read_csv('thuc_nghiem/EXP-23/theo_dot.csv',float_precision='round_trip')
    def table(k):return pd.read_csv(f'so_lieu/bang/BANG-{k}.csv',float_precision='round_trip')
    t=table(17)
    expected=d[~d.status.eq('greedy')].reset_index(drop=True)
    cols=['scenario','world','batch','model','strategy']
    pd.testing.assert_frame_equal(expected.sort_values(cols).reset_index(drop=True),t[d.columns].sort_values(cols).reset_index(drop=True))
    assert t.exception.equals(t.status.ne('optimal')|~t.gap.le(.0001))
    idx=np.random.default_rng(42).choice(20,size=(100000,20))
    def close(a,b):assert np.allclose(a,b,rtol=0,atol=1e-9),(a,b)
    f=d[d.model=='p50'].groupby(['scenario','strategy','world']).mean(numeric_only=True)
    tab=table(16)
    assert len(tab)==96 and sum(tab.primary)==60
    for r in tab.itertuples():
        a=f.loc[(r.variant,r.before),r.metric].values
        b=f.loc[(r.variant,r.after),r.metric].values
        diff=b-a
        vals=diff[idx].mean(1)
        close([a.mean(),b.mean(),diff.mean(),*np.percentile(vals,[2.5,97.5])],[r.base,r.value,r.delta,r.lo,r.hi])
        p=min(1,2*(min((vals<=0).sum(),(vals>=0).sum())+1)/100001)
        close(p,r.p)
        assert r.same==(diff*diff.mean()>0).sum()
        if r.primary:
            ps=tab[tab.primary].p
            adj=max(min(1,x*(ps>=x).sum()) for x in ps if x<=r.p)
            alpha=.05/(ps>=r.p).sum()
            close([adj,alpha,*np.quantile(vals,[alpha/2,1-alpha/2])],[r.p_holm,r.alpha,r.lo_holm,r.hi_holm])
    t=table(18)
    assert len(t)==72
    for r in t.itertuples():
        sub=d[d.scenario==r.scenario]
        def series(st,k):
            return sub[(sub.strategy==st)&(sub.model==(r.model if st=='CL4' else 'p50'))].groupby('world')[k].mean().values
        key=r.metric.split('_')[-1]
        x=series('CL4',r.metric) if key not in ['CL5a','CL5b'] else series(key,'unassigned' if r.metric.startswith('skip') else 'narrow')
        if r.metric.startswith('delta'):x=series('CL4','narrow')-x
        close([x.mean(),*np.quantile(x[idx].mean(axis=1),[.025,.975])],[r.mean,r.lo,r.hi])
    print('BANG 16/17/18 OK')
