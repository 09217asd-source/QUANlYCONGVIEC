"""KC-NSM-01. Transform one fictional person, using only A00 training records."""
import json
from pathlib import Path
import numpy as np
import pandas as pd
from src_nc.dac_trung import history
from src_nc._fit import CAT,NUM,prepare,features
d=pd.read_csv("thuc_nghiem/EXP-22/A00/lich_su.csv.gz")
train=d[d.split.eq("train")].copy()
assert train.batch.max()==20 and 'P14' not in train.person.values
h=history([], 'P14', 1, 0)
assert h==dict(experience=0,done=0,ontime=.5,ratio=1.,last_end=None)
sample=dict(block='K1',kind=1,level=1,phase=1,skill=.75,complexity=2,subtasks=3,estimate=10,days=2,backlog=0,load=0,**h)
x=pd.DataFrame([sample])
# Never expose real validation or test records to this check.
z=pd.concat([train.assign(split='train'),train.iloc[:1].assign(split='val'),train.iloc[:1].assign(split='test')])
_,enc,_,_=prepare(z,'hours')
v=enc.transform(features(x))[0]
assert len(CAT+NUM)==14 and 'person' not in CAT+NUM and np.isfinite(v).all()
manual=np.array([float(str(sample[k])==q) for k,c in zip(CAT,enc.named_transformers_['cat'].categories_) for q in c]+[(sample[k]-train[k].mean())/train[k].std(ddof=0) for k in NUM])
np.testing.assert_allclose(v,manual,atol=1e-12)
res=dict(tag='A00',n_train=len(train),test_person='P14',input=sample,features=enc.get_feature_names_out().tolist(),vector=v.tolist(),check='OK')
s=json.dumps(res,indent=2)
print(s)
Path('kiem_tra_v4/nhan_su_moi').mkdir(parents=True,exist_ok=True)
Path('kiem_tra_v4/nhan_su_moi/KC-NSM-01.json').write_text(s+'\n',encoding='utf8')

