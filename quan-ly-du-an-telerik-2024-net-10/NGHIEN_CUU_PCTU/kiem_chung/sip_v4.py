"""Independent SiP reprocessing, no raw data persisted."""
from urllib.request import urlopen
from io import BytesIO
import hashlib,json
from pathlib import Path
import pandas as pd, numpy as np
from sklearn.linear_model import Ridge
from sklearn.preprocessing import StandardScaler
from threadpoolctl import threadpool_limits

def read(file,sha,cols):
    root='https://raw.githubusercontent.com/Derek-Jones/SiP_dataset/fed32c65e974bdcabd417c695508fed05f93c215/'
    raw=urlopen(root+file,timeout=60).read()
    assert hashlib.sha256(raw).hexdigest()==sha
    data=pd.read_csv(BytesIO(raw),encoding='latin1',usecols=['TaskNumber',*cols]).drop_duplicates()
    assert data.TaskNumber.is_unique
    return data
def verify():
    tasks=read('Sip-task-info.csv','28621aa8b0ce05c270085a78e96a4d37f1bb39c1a5d260059ff3c197de961a4a',
        ['StatusCode','HoursEstimate','HoursActual','ProjectCode'])
    dates=read('est-act-dates.csv','4d5a5ea633969dd782ab3d6b2b0c6cf2fcc65d9bb1c22f332ac7d9abf5ead1e9',
        ['EstimateOn','StartedOn','CompletedOn'])
    for c in ['EstimateOn','StartedOn','CompletedOn']:
        dates[c]=pd.to_datetime(dates[c],format='%d-%b-%y')
    d=tasks.merge(dates,validate='one_to_one')
    d=d[d.StatusCode.isin(['RELEASED','FINISHED','COMPLETED']) & (d.HoursEstimate>0)&(d.HoursActual>0)&(d.StartedOn<=d.CompletedOn)]
    report={}
    for rule,ok in [('strict',d.EstimateOn<d.StartedOn),('same_day_allowed',d.EstimateOn<=d.StartedOn)]:
        train=d[ok&(d.CompletedOn<'2007-01-01')]
        test=d[ok&(d.EstimateOn>='2007-01-01')]
        x=StandardScaler()
        ridge=Ridge(alpha=1.,solver='svd').fit(x.fit_transform(np.log1p(train[['HoursEstimate']])),np.log1p(train.HoursActual))
        pred=np.maximum(0,np.expm1(ridge.predict(x.transform(np.log1p(test[['HoursEstimate']])))))
        entry=dict(train=len(train),test=len(test),mae_original=abs(test.HoursActual-test.HoursEstimate).mean(),mae_ridge=abs(pred-test.HoursActual).mean())
        if rule=='strict':
            z=np.log(train.HoursActual/train.HoursEstimate)
            t=z.groupby(train.ProjectCode).agg(['size','sum',lambda q:q@q]).to_numpy()
            m=len(t)
            rng=np.random.default_rng(42)
            counts=rng.multinomial(m,np.full(m,1/m),size=10000)
            n,s1,s2=(counts@t).T
            samples=np.sqrt((s2-s1*s1/n)/(n-1))
            entry.update(projects=m,sigma=z.std(ddof=1),ci=np.quantile(samples,[.025,.975]).tolist())
        report[rule]=entry
    return report
if __name__=='__main__':
    with threadpool_limits(limits=1):
        print(json.dumps(verify(),indent=2))
