"""Inference from trusted, locally trained joblib files."""
from pathlib import Path
from functools import lru_cache
import shutil
import joblib
import pandas as pd
from threadpoolctl import threadpool_limits
from src_nc._fit import features

BASE=Path(__file__).resolve().parent

def build(hour_path,late_path,cfg):
    for target,src in [('gio',hour_path),('tre',late_path)]:
        shutil.copyfile(Path(src)/'model.joblib',BASE/(target+'.joblib'))
    _load.cache_clear()

@lru_cache(maxsize=2)
def _load(target):
    return joblib.load(BASE/(target+'.joblib'))

def _prepare(target,viec,nguoi):
    d={**viec,**nguoi}
    if 'estimate' not in d or 'days' not in d:
        raise ValueError('Cần estimate và days tại thời điểm giao việc')
    bundle=_load(target)
    return bundle,bundle['encoder'].transform(features(pd.DataFrame([d])))

def du_bao_gio(viec,nguoi):
    with threadpool_limits(limits=1):
        model,x=_prepare('gio',viec,nguoi)
        return max(0.,float(model['model'].predict(x)[0]))

def du_bao_tre(viec,nguoi):
    with threadpool_limits(limits=1):
        model,x=_prepare('tre',viec,nguoi)
        p=model['model'].predict_proba(x)[:,1]
        if model['calibrator'] is not None:
            p=model['calibrator'].predict_proba(p[:,None])[:,1]
        return float(p[0])

