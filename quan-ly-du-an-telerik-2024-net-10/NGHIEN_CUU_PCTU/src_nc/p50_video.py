"""R10. Replay NC3 replacing only hours with P50, fixed pre-week-27 fit."""
import argparse, json, sys, subprocess, platform, datetime
from pathlib import Path
import numpy as np, pandas as pd, sklearn, scipy
from sklearn.ensemble import HistGradientBoostingRegressor
from threadpoolctl import threadpool_limits
from ._fit import features, prepare
from .toi_uu import predict, task

def run(v,root):
    cfg=json.loads(Path(f'thuc_nghiem/EXP-0{4+v}/cau_hinh.json').read_text('utf8'))
    out=root/f'EXP-{14+v}'
    out.mkdir(exist_ok=True,parents=True)
    df=pd.read_csv(f'du_lieu/tap_S/S{v}.csv')
    pairs=pd.read_csv(f'du_lieu/tap_S/S{v}_pairs.csv')
    assert set(pairs.batch)==set(range(27,53))
    train=df[(df.batch<=26)&(df.end<df[df.batch==27].start.min())]
    # Reuse the NC1 encoder with only pre-cutoff records; dummy copies for unused transforms.
    _,enc,(X,_,_),(y,_,_)=prepare(pd.concat([train.assign(split=s) for s in ('train','val','test')]),'hours')
    T=enc.transform(features(pairs))
    params=dict(max_iter=70,max_leaf_nodes=15,early_stopping=False,loss='quantile',quantile=.5,l2_regularization=1.)
    cfg.update(p50=params)
    (out/'cau_hinh.json').write_text(json.dumps(cfg,indent=2),'utf8')
    with (out/'nhat_ky.txt').open('a',encoding='utf8') as log:
        print(datetime.datetime.now().isoformat(),'NC3 P50 fit weeks 1–26, observed completions only. Replay weeks 27–52. No tuning.',file=log)
    results=[]; metrics=[]
    for seed in cfg['seeds']:
        a=predict(df,pairs,seed).assign(seed=seed,lam=cfg['lambda'],mu=cfg['mu'],H_tre=cfg['H_tre'],penalty=cfg['penalty'],scenario='P50')
        a['pred_hours']=np.maximum(0,HistGradientBoostingRegressor(random_state=seed,**params).fit(X,y).predict(T))
        for b,g in a.groupby('batch'):
            rows,stats=task((g,['S3','S4','S5'],60,None))
            results.extend(rows)
            for k,s in stats.items():
                metrics.append(dict(seed=seed,batch=b,strategy=k,**s))
        print(v,seed,flush=True)
    cols='seed batch strategy job person pred_hours pred_late rank hours late capacity objective status seconds mip_gap'.split()
    pd.DataFrame(results)[cols].to_csv(out/'du_doan.csv',index=False)
    pd.DataFrame(metrics).to_csv(out/'theo_dot.csv',index=False)
    info=dict(n_train=len(train),n_pairs=len(T),seeds=cfg['seeds'],commit=subprocess.check_output(['git','rev-parse','HEAD']).decode().strip(),python=platform.python_version(),sklearn=sklearn.__version__,scipy=scipy.__version__,pandas=pd.__version__,numpy=np.__version__,time=datetime.datetime.now().isoformat(),means=pd.DataFrame(metrics).groupby('strategy').mean().to_dict('index'))
    (out/'chi_so.json').write_text(json.dumps(info,indent=2),'utf8')

if __name__=='__main__':
    p=argparse.ArgumentParser()
    p.add_argument('--out',type=Path,default=Path('thuc_nghiem'))
    root=p.parse_args().out
    with threadpool_limits(limits=1):
        for v in (1,2): run(v,root)
