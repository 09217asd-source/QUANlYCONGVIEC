"""Common train-only encoders and validation-based selection."""
import numpy as np
import pandas as pd
from sklearn.compose import ColumnTransformer
from sklearn.preprocessing import OneHotEncoder, StandardScaler
from sklearn.impute import SimpleImputer
from sklearn.pipeline import make_pipeline

CAT = ['block','kind','level','phase','skill']
NUM = ['complexity','subtasks','estimate','days','experience','ontime','ratio','backlog','load']

def features(df):
    x = df.reindex(columns=CAT+NUM).copy()
    for k in CAT:
        x[k] = x[k].astype('string').fillna('UNKNOWN').astype(str)
    for k in NUM:
        x[k] = pd.to_numeric(x[k], errors='coerce').replace([np.inf,-np.inf],np.nan)
    return x

def prepare(df, label):
    df = df.loc[df[label].notna()].copy()
    parts = [df.loc[df.split.eq(k)].reset_index(drop=True) for k in ('train','val','test')]
    if any(x.empty for x in parts):
        raise ValueError('Không đủ mẫu ở một phần train, val hoặc test')
    enc = ColumnTransformer([
        ('cat',OneHotEncoder(handle_unknown='ignore',max_categories=24,sparse_output=False),CAT),
        ('num',make_pipeline(SimpleImputer(strategy='median',keep_empty_features=True),StandardScaler()),NUM)])
    enc.fit(features(parts[0]))
    xs = [enc.transform(features(x)) for x in parts]
    ys = [x[label].astype(float).to_numpy() for x in parts]
    return parts,enc,xs,ys

def frame(test,seed,target):
    result = test[['job','block','level','kind']].copy()
    result['seed'] = seed
    result['y_true'] = target
    return result

def summarize(results):
    out = {}
    for model in next(iter(results.values())):
        out[model] = {}
        for metric in next(iter(results.values()))[model]:
            vals = [v[model][metric] for v in results.values() if v[model][metric] is not None]
            out[model][metric] = dict(mean=float(np.mean(vals)) if vals else None,
                                      std=float(np.std(vals,ddof=1)) if len(vals)>1 else None)
    return dict(metrics=out, by_seed=results)

