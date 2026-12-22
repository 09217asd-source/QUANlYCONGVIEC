import pandas as pd
from . import phan_cong
df=pd.read_csv('du_lieu/tap_S/S1_pairs.csv').iloc[:48]
jobs=[]
for j,g in df.groupby('job'):
    jobs.append(dict(job=j,project=g.project.iloc[0],pairs={r.person:r._asdict() for r in g.itertuples() if r.eligible},
                     estimate=g.estimate.iloc[0],days=g.days.iloc[0],required=[j]))
people=[dict(person=k,projects=g.project.tolist(),capacity=g.capacity.iloc[0],skills=g[g.eligible==1].job.tolist()) for k,g in df.groupby('person')]
answer=phan_cong(jobs,people,{})
assert len(answer)==4 and any(a['person'] for a in answer)
for a in answer:print(a)
