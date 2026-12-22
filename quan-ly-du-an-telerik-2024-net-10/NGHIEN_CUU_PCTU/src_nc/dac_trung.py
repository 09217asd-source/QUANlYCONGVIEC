import pandas as pd
import numpy as np

def history(past,person,kind,start):
    # CT-4.10
    done=[d for d in past if d['person']==person and d['end']<start and d['start']<start]
    ratios=[d['hours']/d['estimate'] for d in done if d['estimate']>0]
    rates=[1-d['late'] for d in done if pd.notna(d['late'])]
    return dict(experience=sum(d['kind']==kind for d in done),done=len(done),
        ontime=np.mean(rates) if rates else .5,ratio=np.median(ratios) if ratios else 1.,
        last_end=max((d['end'] for d in done),default=None))

def transform(df):
    df=df.sort_values('start').copy()
    for k in ['start','end','due']:df[k]=pd.to_datetime(df[k])
    past=[]
    for d in df.to_dict('records'):
        p,t=d['person'],d['start']
        active=[r for r in past if r['person']==p and r['start']<t and not r['end']<t]
        d.update(history(past,p,d['kind'],t),days=(d['due']-t).days,
          backlog=len(active),load=sum(r['estimate'] for r in active))
        past.append(d)
    a=pd.DataFrame(past)
    dates=np.sort(a.start.unique())
    a['split']=np.where(a.start<dates[int(len(dates)*.7)],'train',np.where(a.start<dates[int(len(dates)*.85)],'val','test'))
    return a
