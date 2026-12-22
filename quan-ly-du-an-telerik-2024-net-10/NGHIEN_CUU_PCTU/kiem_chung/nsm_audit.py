"""KC-NSM-02: read CSV only, never import experiment implementations."""
from pathlib import Path
from concurrent.futures import ProcessPoolExecutor
import sys
import pandas as pd
import numpy as np
out=Path('kiem_tra_v4/nhan_su_moi')
def audit(folder):
 def rd(name):return pd.read_csv(folder/name,float_precision='round_trip',keep_default_na=False)
 m=rd('metrics.csv')
 d=rd('pairs.csv.gz')
 s=rd('schedules.csv.gz')
 assert len(m)==26*((12 if folder.parent.name=='EXP-26' else 20)+((15 if folder.parent.name=='EXP-26' else 9) if folder.name.startswith('C') else 0)) and s.id.nunique()==len(m) and set(s.id)==set(m.index)
 assert not d.duplicated(['id','job','person']).any() and not s.duplicated(['id','job']).any()
 assert set(d.id)<=set(m.index)
 assert d.groupby(['id','person']).cap.nunique().max()==1
 assert np.isfinite(d[['h','prob','cap']]).all().all() and (d.h>0).all() and (d.cap>=0).all() and d.prob.between(0,1).all()
 assert (m.groupby(['strategy','kl','variant']).batch.nunique()==26).all()
 assert not m.duplicated(['strategy','kl','variant','batch']).any()
 assert m.batch.between(27,52).all()
 a=d.merge(m[['kl','batch','variant']],left_on='id',right_index=True,validate='many_to_one')
 target=a.moi.eq(1)&a.kl.eq('KL4')&a.n_truoc.lt(10)
 allowed=~(target & a.n_truoc.lt(5) & a.complexity.eq(4))
 assert (a.allowed==allowed.astype(int)).all()
 assert (a.loc[a.moi.eq(0),'n_truoc']>=0).all()
 if folder.parent.name=='EXP-25':
  assert (s.groupby('id').size()==24).all()
  assert (a.moi==a.person.str[1:].astype(int).eq((a.batch+int(folder.name[1:]))%12)).all()
  assert (a.loc[a.moi.eq(1),'n_truoc']==0).all()
  cap=a.groupby(['person','batch']).cap.transform('max')
  count=np.ones(len(m))
 else:
  h=rd('history.csv.gz')
  assert not h.duplicated(['id','person']).any()
  assert (h.n_truoc>=0).all()
  valid=~h.last_end.isin(['','NaT'])
  assert (pd.to_datetime(h.loc[valid,'last_end'])<pd.to_datetime(h.loc[valid,'start'])).all()
  assert (h.loc[~valid,'n_truoc']==0).all()
  assert (h.groupby('id').size()==12).all()
  times=h.merge(m[['batch','strategy','kl','variant']],left_on='id',right_index=True)
  assert (times.sort_values('batch').groupby(['strategy','kl','variant','person']).n_truoc.diff().dropna()>=0).all()
  assert times.loc[times.batch.eq(27)&times.person.str[1:].astype(int).ge(12),'n_truoc'].eq(0).all()
  joined=a.merge(h[['id','person','n_truoc','capacity']].rename(columns={'n_truoc':'done'}),on=['id','person'],how='left',validate='many_to_one')
  assert (joined.n_truoc==joined.done).all()
  cap=joined.capacity.to_numpy()
  assert (a.moi==a.person.str[1:].astype(int).ge(12)).all()
  check=s.merge(m[['strategy','kl','variant','batch']],left_on='id',right_index=True)
  assert (check.batch>=check.job.str[1:3].astype(int)).all()
  g=check.groupby(['strategy','kl','variant','job'])
  assert g.ngroups==624*m.shape[0]//26
  assert (g.size()==g.batch.max()-g.job.first().str[1:3].astype(int)+1).all()
  assert not check[(check.person!='NONE')&(check.batch!=g.batch.transform('max'))].shape[0]
  assert not check[(check.person=='NONE')&(check.batch==g.batch.transform('max'))&(check.batch!=52)].shape[0]
  count=m.variant.str.extract(r'count=(\d+)',expand=False).fillna('2').astype(int)
 factor=a.variant.str.extract(r'factor=([0-9.]+)',expand=False).fillna('0.7').astype(float)
 protected=target & ((folder.parent.name=='EXP-25') | a.batch.le(30))
 if cap is not None:np.testing.assert_allclose(a.cap,cap*np.where(protected,factor,1),rtol=0,atol=1e-9)
 q=m.variant.str.extract(r'q=(\d+)',expand=False).fillna('20').astype(int)
 assert (m.Q==np.where(m.kl.eq('KL4'),q,0)).all()
 a['cost']=a.h+8*a.prob
 use=s[s.person.ne('NONE')].merge(a[allowed],on=['id','job','person'],how='left',validate='one_to_one')
 assert not use.h.isna().any()
 easy=a[(a.moi==1)&(a.complexity<=3)][['id','person']].drop_duplicates()
 audit_easy=easy.merge(use[['id','person']].drop_duplicates(),how='left',indicator=True)
 rate=audit_easy._merge.eq('left_only').groupby(audit_easy.id).mean().reindex(m.index)
 np.testing.assert_allclose(pd.to_numeric(m.M3.replace('',np.nan)),rate,equal_nan=True)
 delta_jobs=use.moi.groupby(use.id).sum().reindex(m.index,fill_value=0)/count
 np.testing.assert_allclose(delta_jobs,m.jobs)
 eligible=a.groupby(['id','job']).allowed.max()
 np.testing.assert_array_equal((eligible==0).groupby(level=0).sum().reindex(m.index,fill_value=0),m.lost_candidates)
 assert use.cap.gt(0).all()
 use['load']=use.h/use.cap
 peak=use.groupby(['id','person']).load.sum().groupby(level=0).max().reindex(m.index,fill_value=0)
 assert (peak<=1+1e-7).all()
 lack=s[s.person.eq('NONE')].groupby('id').size().reindex(m.index,fill_value=0)
 assert (lack==m.unassigned).all()
 missing=a[target][['id','person']].drop_duplicates().merge(use[['id','person']].drop_duplicates(),how='left',indicator=True)
 soft=missing[missing._merge.eq('left_only')].groupby('id').size().reindex(m.index,fill_value=0)
 obj=use.groupby('id').cost.sum().reindex(m.index,fill_value=0)+m.P*lack+10*peak+m.Q*soft
 delta=(obj-m.objective).abs()
 aggregated_error=delta.max()
 for i in delta[delta>=1e-6].index:
  # Preserve floating point addition order for large integer penalties.
  costs=use[use.id.eq(i)].set_index("job").cost.to_dict()
  total=0.
  for job in s.loc[s.id.eq(i),"job"]: total+=float(costs.get(job,m.P[i]))
  delta[i]=abs(total+10*peak[i]+m.Q[i]*soft[i]-m.objective[i])
 if delta.max()>=1e-6:
  print(folder,m.loc[delta>1e-6].to_string(),delta[delta>1e-6],flush=True)
  assert delta.max()<1e-6
 bound=a[allowed & (a.h<=a.cap)].groupby(['id','job']).cost.max().groupby(level=0).sum().reindex(m.index,fill_value=0)+10+count*m.Q
 assert (bound<=m.bound+1e-7).all() and (m.P>m.bound).all()
 return dict(experiment=folder.parent.name,world=folder.name,rows=len(m),pairs=len(a),assignments=len(s),peak=peak.max(),aggregated_error=aggregated_error,max_error=delta.max(),min_margin=(m.P-m.bound).min(),violations=0)
if __name__=='__main__':
 folders=[Path(f'thuc_nghiem/EXP-{exp}/{tag}{w:02d}') for exp in sys.argv[1:] for tag in 'ABC' for w in range(20)]
 from time import sleep
 def available():
  pending=set(folders)
  while pending:
   ready=[f for f in sorted(pending) if (f/('T1.ok' if f.parent.name=='EXP-25' else 'T2.ok')).is_file()]
   for f in ready:
    yield f
    pending.remove(f)
   if not ready:sleep(8)
 results=[]
 for f in available():
  result=audit(f)
  print(f,result['rows'],flush=True)
  results.append(result)
 result=pd.DataFrame(results).sort_values(['experiment','world'])
 print(result.groupby('experiment').agg({'rows':'sum','pairs':'sum','assignments':'sum','max_error':'max','min_margin':'min','violations':'sum'}).to_string())
 for name,sub in result.groupby('experiment'):sub.to_csv(out/f'KC-NSM-02-{name}.csv',index=False)

