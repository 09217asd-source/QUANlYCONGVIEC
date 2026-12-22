"""Kiểm tra bổ sung trên tập phát triển. Không chạm vào nhãn kiểm thử."""
from pathlib import Path
import numpy as np
import pandas as pd
from sklearn.model_selection import TimeSeriesSplit
from sklearn.linear_model import Ridge
from sklearn.compose import TransformedTargetRegressor
from sklearn.metrics import mean_absolute_error
from ._fit import features,CAT,NUM
from sklearn.preprocessing import OneHotEncoder,StandardScaler
from sklearn.compose import ColumnTransformer
from sklearn.pipeline import make_pipeline
from sklearn.impute import SimpleImputer

def validate(d):
    d=d[d.split!='test'].sort_values('start')
    times=d.start.unique()
    rows=[]
    for fold,(i,j) in enumerate(TimeSeriesSplit(n_splits=4).split(times)):
        a=d[d.start.isin(times[i])&(d.end<times[j[0]])]
        b=d[d.start.isin(times[j])]
        assert a.end.max()<b.start.min()
        enc=ColumnTransformer([('cat',OneHotEncoder(handle_unknown='ignore',max_categories=24,sparse_output=False),CAT),
            ('num',make_pipeline(SimpleImputer(strategy='median'),StandardScaler()),NUM)])
        x=enc.fit_transform(features(a))
        v=enc.transform(features(b))
        for alpha in [1.,10.]:
            for log in [False,True]:
                m=Ridge(alpha=alpha)
                if log:m=TransformedTargetRegressor(regressor=m,func=np.log1p,inverse_func=np.expm1)
                p=m.fit(x,a.hours).predict(v)
                rows.append(dict(fold=fold,train=len(a),validation=len(b),alpha=alpha,log=log,mae=mean_absolute_error(b.hours,p.clip(0))))
    return pd.DataFrame(rows)

if __name__=='__main__':
    for name in ('S1','S2'):
        d=pd.read_csv('du_lieu/tap_S/'+name+'.csv')
        d=d[d.end<d.loc[d.split=='test','start'].min()]
        scores=validate(d)
        scores.to_csv('mo_hinh/pctu/'+name+'_cv.csv',index=False)
        print(name,scores.groupby(['alpha','log']).mae.mean())
