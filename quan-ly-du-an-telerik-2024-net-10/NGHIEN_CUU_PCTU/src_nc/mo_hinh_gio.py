"""NC1. Median, initial estimate, Ridge, tree ensembles and quantiles."""
from pathlib import Path
import joblib
import numpy as np
import pandas as pd
from sklearn.ensemble import HistGradientBoostingRegressor as HGB, RandomForestRegressor
from sklearn.linear_model import Ridge
from sklearn.metrics import mean_absolute_error, mean_squared_error, r2_score
from threadpoolctl import threadpool_limits
from ._fit import prepare,frame,summarize

def scores(y,p):
    return dict(mae=float(mean_absolute_error(y,p)),rmse=float(np.sqrt(mean_squared_error(y,p))),
                r2=float(r2_score(y,p)) if len(y)>1 and np.ptp(y)>0 else None)

def run(df,cfg,out):
    with threadpool_limits(limits=1):
        return _run(df,cfg,Path(out))

def _run(df,cfg,out):
    out.mkdir(exist_ok=True,parents=True)
    data,enc,(x,v,t),(y,z,u) = prepare(df,'hours')
    train,val,test=data
    if test.estimate.isna().any():
        raise ValueError('Cần loại dòng thiếu ước lượng trước khi so sánh B1')
    frames,stats,selected=[],{},{}
    quick=cfg.get('quick',False)
    for seed in cfg['seeds']:
        pred=frame(test,seed,u)
        pred['B0']=np.median(y)
        pred['B1']=test.estimate.astype(float)
        common=dict(random_state=seed,max_iter=18 if quick else 70,max_leaf_nodes=15,early_stopping=False)
        candidates={
            'B2':[Ridge(alpha=a) for a in (1.,10.)],
            'M1':[HGB(**common,l2_regularization=a) for a in (0.1,2.)],
            'M2':[RandomForestRegressor(n_estimators=15 if quick else 80,random_state=seed,
                   min_samples_leaf=leaf,max_features=.8,n_jobs=1) for leaf in (2,6)],
            'M3':[HGB(**common,loss='quantile',quantile=.5,l2_regularization=1.)]}
        validation={}
        fitted={}
        for key,grid in candidates.items():
            for model in grid:
                model.fit(x,y)
                loss=float(mean_absolute_error(z,np.maximum(0,model.predict(v))))
                if key not in validation or loss<validation[key]:
                    validation[key],fitted[key]=loss,model
            pred[key]=np.maximum(0,fitted[key].predict(t))
        # Quantile crossing: widen the interval to include the median.
        qlo,qhi=[np.maximum(0,HGB(**common,loss='quantile',quantile=q,l2_regularization=1.).fit(x,y).predict(t)) for q in (.1,.9)]
        pred['P10']=np.minimum.reduce([qlo,qhi,pred.M3.to_numpy()])
        pred['P90']=np.maximum.reduce([qlo,qhi,pred.M3.to_numpy()])
        stats[str(seed)]={k:scores(u,pred[k]) for k in ('B0','B1','B2','M1','M2','M3')}
        stats[str(seed)]['M3']['coverage']=float(((u>=pred.P10)&(u<=pred.P90)).mean())
        winner=min(validation,key=validation.get)
        selected[str(seed)]={'mae_val':validation,'winner':winner,
                             'parameters':{k:m.get_params() for k,m in fitted.items()}}
        if not frames:
            joblib.dump(dict(encoder=enc,model=fitted[winner],id=winner,seed=seed),out/'model.joblib',compress=3)
        frames.append(pred)
    pd.concat(frames,ignore_index=True).to_csv(out/'du_doan.csv',index=False)
    return dict(**summarize(stats),selection=selected,n_rows=[len(d) for d in data],
                b0='train median',interval='P10–P90 including median')

