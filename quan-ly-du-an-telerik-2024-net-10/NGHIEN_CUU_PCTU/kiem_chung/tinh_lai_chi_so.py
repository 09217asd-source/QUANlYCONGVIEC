"""Bộ chỉ số độc lập. Không nhập thư viện của A1."""
import numpy as np,pandas as pd
from pathlib import Path
import json
from thong_ke import auc_pair

def reg(y,p,lo=None,hi=None):
    e=y-p
    r=dict(mae=np.mean(abs(e)),rmse=np.sqrt(np.mean(e**2)),r2=1-np.sum(e**2)/np.sum((y-y.mean())**2))
    if lo is not None:r['coverage']=np.mean((y>=lo)&(y<=hi))
    return r

def clf(y,p,t):
    assert np.all((p>=0)&(p<=1))
    pred=p>=t
    roc,pr=auc_pair(y,p)
    den=pred.sum()+y.sum()
    bins=np.minimum((p*10).astype(int),9)
    return dict(roc_auc=roc,pr_auc=pr,brier=np.mean((y-p)**2),
                f1=2*(y*pred).sum()/den if den else 0.,
                ece=np.abs(np.bincount(bins,weights=y-p)).sum()/len(y))

def check_nc12(exp,nc):
    path=Path('thuc_nghiem')/exp
    d=pd.read_csv(path/'du_doan.csv',float_precision='round_trip')
    assert sorted(d.seed.unique())==[42,43,44,45,46] and not d.duplicated(['job','seed']).any()
    original=json.loads((path/'chi_so.json').read_text('utf-8-sig'))
    rows=[]
    for seed,part in d.groupby('seed'):
        y=part.y_true.values
        for model in original['metrics']:
            p=part[model].values
            if nc==1:
                result=reg(y,p,part.P10.values,part.P90.values) if model=='M3' else reg(y,p)
            else:result=clf(y,p,part[model+'_threshold'].values)
            for k,val in result.items():
                gold=original['by_seed'][str(seed)][model][k]
                rows.append(dict(seed=seed,model=model,metric=k,original=gold,replica=val,delta=abs(val-gold)))
    stats=pd.DataFrame(rows)
    folder=Path('kiem_chung')/exp.replace('EXP','KC')
    folder.mkdir(exist_ok=True)
    stats.to_csv(folder/'tinh_lai.csv',index=False)
    assert stats.delta.max()<1e-6,stats.loc[stats.delta.idxmax()].to_dict()
    for (model,k),grp in stats.groupby(['model','metric']):
        for what in ['mean','std']:
            val=original['metrics'][model][k][what]
            assert abs(getattr(grp.replica,what)()-val)<1e-6,(model,k,what)
    return d,stats


