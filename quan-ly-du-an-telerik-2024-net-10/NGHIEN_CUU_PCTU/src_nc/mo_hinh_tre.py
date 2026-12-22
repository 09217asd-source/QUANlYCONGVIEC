"""NC2. Risk scoring, Platt calibration, validation-selected F1 threshold."""
from pathlib import Path
import joblib
import numpy as np
import pandas as pd
from sklearn.ensemble import HistGradientBoostingClassifier as HGB, RandomForestClassifier
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import average_precision_score,roc_auc_score,f1_score,brier_score_loss,precision_recall_curve
from threadpoolctl import threadpool_limits
from ._fit import prepare,frame,summarize,features

RULE = 'B0 proxy: 0.1 + 0.2 each for estimate>8*days, load>1, backlog>=3, ontime<0.7'

def rule(d):
    x=features(d)
    return .1+.2*((x.estimate>8*x.days).astype(int)+(x.load>1).astype(int)
                  +(x.backlog>=3).astype(int)+(x.ontime<.7).astype(int))

def ece(y,p):
    ix=np.minimum(np.floor(p*10).astype(int),9)
    return float(np.abs(np.bincount(ix,weights=np.asarray(y)-np.asarray(p))).sum()/len(y))

def threshold(y,p):
    if np.unique(y).size<2:
        return .5
    prec,rec,cuts=precision_recall_curve(y,p)
    return float(cuts[np.argmax((2*prec*rec/np.maximum(prec+rec,1e-15))[:-1])])

def scores(y,p,t):
    binary=len(np.unique(y))==2
    return dict(pr_auc=float(average_precision_score(y,p)) if binary else None,
                roc_auc=float(roc_auc_score(y,p)) if binary else None,
                brier=float(brier_score_loss(y,p,pos_label=1)),ece=ece(y,p),
                f1=float(f1_score(y,np.asarray(p)>=t,zero_division=0)))

def run(df,cfg,out):
    with threadpool_limits(limits=1):
        return _run(df,cfg,Path(out))

def _run(df,cfg,out):
    out.mkdir(exist_ok=True,parents=True)
    data,enc,(x,v,t),(y,z,u)=prepare(df,'late')
    train,val,test=data
    if np.unique(y).size<2:
        raise ValueError('Tập huấn luyện thiếu một lớp trễ')
    frames,stats,selected=[],{},{}
    quick=cfg.get('quick',False)
    for seed in cfg['seeds']:
        pred=frame(test,seed,u)
        candidates={
            'B0':[None],
            'B1':[LogisticRegression(C=c,max_iter=1500,random_state=seed) for c in (.1,1.)],
            'M1':[HGB(random_state=seed,max_iter=18 if quick else 70,max_leaf_nodes=15,
                      l2_regularization=a,early_stopping=False) for a in (.1,2.)],
            'M2':[RandomForestClassifier(random_state=seed,n_estimators=15 if quick else 80,
                  min_samples_leaf=leaf,max_features='sqrt',n_jobs=1) for leaf in (2,6)]}
        validation,fitted,calibrators,summary={},{},{},{}
        for key,grid in candidates.items():
            for model in grid:
                if model is not None:
                    model.fit(x,y)
                pv=np.asarray(rule(val)) if model is None else model.predict_proba(v)[:,1]
                loss=float(np.mean((pv-z)**2))
                if key not in validation or loss<validation[key]:
                    validation[key],fitted[key],best=loss,model,pv
            model=fitted[key]
            pt=np.asarray(rule(test)) if model is None else model.predict_proba(t)[:,1]
            cv,ct=best,pt
            calibrators[key]=None
            if len(np.unique(z))==2:
                platt=LogisticRegression(C=1.,max_iter=1000).fit(best[:,None],z)
                cv,ct=[platt.predict_proba(a[:,None])[:,1] for a in (best,pt)]
                calibrators[key]=platt
            for k,pp,qq in [(key+'_raw',best,pt),(key,cv,ct)]:
                cut=threshold(z,pp)
                pred[k]=qq
                pred[k+'_threshold']=cut
                summary[k]=scores(u,qq,cut)
        stats[str(seed)]=summary
        winner=min(('B1','M1','M2'),key=validation.get)
        selected[str(seed)]={'brier_val_raw':validation,'winner':winner,
                             'parameters':{k:m.get_params() for k,m in fitted.items() if m is not None}}
        if not frames:
            joblib.dump(dict(encoder=enc,model=fitted[winner],calibrator=calibrators[winner],
                             threshold=float(pred[winner+'_threshold'].iloc[0]),id=winner,seed=seed),
                        out/'model.joblib',compress=3)
        frames.append(pred)
    pd.concat(frames,ignore_index=True).to_csv(out/'du_doan.csv',index=False)
    return dict(**summarize(stats),selection=selected,n_rows=[len(d) for d in data],
                b0=RULE,calibration='Platt on validation scores' if len(np.unique(z))==2 else 'identity: one class validation',
                threshold_rule='max F1 on validation, smallest optimum or 0.5 for single class')

