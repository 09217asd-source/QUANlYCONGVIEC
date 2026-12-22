import pandas as pd
from .dac_trung import history
def check(df):
    assert not df.job.duplicated().any()
    assert (df.last_end.isna() | (pd.to_datetime(df.last_end)<pd.to_datetime(df.start))).all()
    assert df[df.split=='train'].start.max()<df[df.split=='val'].start.min()
    assert df[df.split=='val'].start.max()<df[df.split=='test'].start.min()
    for row in df.iloc[::23].itertuples():
        hist=df[(df.person==row.person)&(df.end<row.start)]
        assert len(hist)==row.done and (hist.kind==row.kind).sum()==row.experience
    assert history([dict(person='a',start=1,end=3)],'a','k',3)['done']==0
