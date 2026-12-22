from pathlib import Path
import hashlib,json
import numpy as np
import pandas as pd
d=Path('kiem_tra_v4/nhan_su_moi/data')
checks=pd.read_csv(d/'nsm_tai_lap.csv')
assert set(checks.tag)=={f'{s}{w:02d}' for s in 'ABC' for w in range(20)} and len(checks)==60
for x in checks.itertuples():
 folder=Path('thuc_nghiem/EXP-25')/x.tag
 m=pd.read_csv(folder/'metrics.csv',float_precision='round_trip')
 s=pd.read_csv(folder/'schedules.csv.gz',keep_default_na=False)
 s['person']=s.person.astype(object)
 s.loc[s.person=='NONE','person']=None
 a=s.groupby('id')
 replay=[]
 for row in m[m.strategy.eq('CL8+')].itertuples():
  group=a.get_group(row.id)
  replay.append((row.id,sorted(zip(group.job,group.person)),row.objective))
 assert x.n==len(replay)==(364 if x.tag[0]=='C' else 130)
 assert hashlib.sha256(json.dumps(replay).encode()).hexdigest()==x.sha256,x.tag
print('T1',checks.n.sum(),'schedules match all hashes')

