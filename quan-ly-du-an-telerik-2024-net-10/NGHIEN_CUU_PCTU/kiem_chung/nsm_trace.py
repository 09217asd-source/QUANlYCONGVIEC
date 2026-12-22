"""Check all LOPO and KL group sources against original records."""
import pandas as pd
import numpy as np
from pathlib import Path
from math import exp,log,fsum
def audit(tag):
 root=Path('thuc_nghiem')
 raw=root/'EXP-22'/tag
 folder=root/'EXP-25'/tag
 tr=pd.read_csv(folder/'trace.csv',parse_dates=['start','last_end'])
 data=pd.read_csv(raw/'lich_su.csv.gz',parse_dates=['start','end'])
 train=data[data.split.eq('train')]
 old=data.sort_values('end')
 assert tr.person.nunique()==12 and not tr.duplicated(['batch','person']).any()
 assert (tr.last_end.isna()|(tr.last_end<tr.start)).all()
 assert (train.end<tr.start.min()).all()
 assert (train.split=='train').all() and train.shape[0]==(data.split=='train').sum()
 for j,x in tr.groupby('person'):
  rows=train[train.person!=j]
  assert (x.train==len(rows)).all()
  who=old[old.person==j]
  dates=who.end.to_numpy()
  start=x.start.to_numpy()
  idx=np.searchsorted(dates,start)-1
  expected=np.where(idx>=0,dates[idx],np.datetime64('NaT'))
  assert np.all((x.last_end==expected)|(x.last_end.isna()&pd.isna(expected)))
  lev=rows[rows.level==who.level.iloc[0]]
  both=lev[lev.block==who.block.iloc[0]]
  for source,d in [('low',both[both.experience<=5]),('block_level',both),('level',lev),('all',rows)]:
   if len(d)>=30 or source=='all':break
  assert (x.source==source).all() and (x['size']==len(d)).all()
  rg=exp(fsum(log(r) for r in d.hours/d.estimate)/len(d))
  np.testing.assert_allclose(x.rg,rg,atol=1e-12,rtol=0)
 return tr.drop_duplicates('person')[['person','train','source','size','rg']].assign(scenario=tag[0],world=int(tag[1:]))
if __name__=='__main__':
 result=pd.concat([audit(f'{s}{i:02d}') for s in 'ABC' for i in range(20)])
 result.to_csv('kiem_tra_v4/nhan_su_moi/data/nhom_t1.csv',index=False)
 print(result.groupby(['scenario','source']).size())

