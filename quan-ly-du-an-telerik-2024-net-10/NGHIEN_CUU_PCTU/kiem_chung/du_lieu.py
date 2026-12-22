from xuat import Bang,tien_do,tin
from kiem_ro_ri import kiem_tra_chia_tap
from pathlib import Path
from scipy.stats import ks_2samp
import numpy as np
import pandas as pd
import json

def load(tap,pairs=False):
    return pd.read_csv('du_lieu/tap_S/'+tap+('_pairs' if pairs else '')+'.csv',parse_dates=['start','due','end','last_end'])

def audit(tap):
    df=load(tap)
    pairs=load(tap,True)
    assert not pairs.duplicated(['person','job']).any()
    j=pairs.person.str[1:].astype(int)
    assert np.array_equal(pairs.member,j%3!=pairs.project)
    assert np.array_equal(pairs.eligible,pairs.member.astype(bool)&((pairs.complexity<4)|(pairs.skill>=.75)))
    assert (df.eligible==1).all()
    assert pairs.groupby('job').size().eq(12).all()
    splits=[df[df.split==g] for g in ['train','val','test']]
    kiem_tra_chia_tap(df,splits)
    assert ((splits[0].end>=min(splits[1].start)).sum()==int(tap=="S2"))
    assert max(splits[1].end)<min(splits[2].start)
    assert (df.end.gt(df.due).astype(int)==df.late).all()
    assert df.last_end.isna().where(df.last_end.isna(),df.last_end<df.start).all()
    sample=df.sample(n=200,random_state=42)
    rows=[]
    for item in sample.itertuples():
        hist=df[(df.person==item.person)&(df.end<item.start)]
        checks=dict(done=len(hist),experience=(hist.kind==item.kind).sum(),ontime=1-hist.late.mean() if len(hist) else .5,ratio=(hist.hours/hist.estimate).median() if len(hist) else 1.)
        assert all(np.isclose(getattr(item,k),v) for k,v in checks.items())
        rows.append(dict(job=item.job,person=item.person,start=item.start.date(),last_end=hist.end.max(),**checks))
    p=Path('kiem_chung/KC-00')
    p.mkdir(exist_ok=True)
    pd.DataFrame(rows).to_csv(p/f'{tap}_200.csv',index=False)
    return df
def run():
    b=Bang(1)
    sets={k:audit(k) for k in ('S1','S2')}
    vars={'hours':'giờ','estimate':'giờ','load':'giờ','days':'ngày','experience':'việc','capacity':'giờ','complexity':'bậc','late':'tỷ lệ'}
    for k,df in sets.items():
        for col,unit in vars.items():
            v=df[col]
            for name,x in [('mean',v.mean()),('sd',v.std()),('q05',v.quantile(.05)),('q25',v.quantile(.25)),('q50',v.median()),('q75',v.quantile(.75)),('q95',v.quantile(.95))]:
                b.them(k,'phan_phoi',col,name,x,unit,len(df))
        cut=df.loc[df.split=="val","start"].min(); good=df[(df.split!="train") | (df.end<cut)]; assert good.loc[good.split=="train","end"].max()<cut
        for g,d in [('all',df),*list(good.groupby('split'))]:
            for name,x,unit in [('n_jobs',len(d),'việc'),('n_people',d.person.nunique(),'người'),('n_batches',d.batch.nunique(),'đợt'),('excluded',int(k=='S2' and g=='train'),'dòng'),('late_pct',100*d.late.mean(),'%'),('start',int(d.start.min().strftime('%Y%m%d')),'YYYYMMDD'),('last_start',int(d.start.max().strftime('%Y%m%d')),'YYYYMMDD')]:
                b.them(k,'chinh',g,name,x,unit,len(d))
    for col in vars:
        ks=ks_2samp(sets['S1'][col],sets['S2'][col],method='asymp')
        b.them('S1-S2','mo_ta',col,'ks_D',ks.statistic,'hệ số',len(df))
    b.them('T','chinh','all','n_jobs',np.nan,'chưa tiếp cận',0)
    b.xuat()
if __name__=='__main__':run()




