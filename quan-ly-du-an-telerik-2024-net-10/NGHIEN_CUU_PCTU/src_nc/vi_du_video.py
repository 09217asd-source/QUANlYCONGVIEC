"""Reproducible teaching examples. Input forecasts are hypothetical."""
from pathlib import Path
from unittest.mock import patch
import argparse, json
import pandas as pd
import numpy as np
from sklearn.linear_model import Ridge, LogisticRegression
from sklearn.tree import DecisionTreeRegressor, export_text
from sklearn.ensemble import RandomForestRegressor, GradientBoostingRegressor
from threadpoolctl import threadpool_limits
from mo_hinh import pctu

def save(f,d):
    f.write_text(json.dumps(d,ensure_ascii=False,indent=2),'utf8')

def example(out):
    out.mkdir(exist_ok=True,parents=True)
    people=[dict(person=n,capacity=8,projects=['Web'],skills=['web']+(['pay'] if n=='Nam' else []),new=n=='Mai') for n in ('Mai','Nam','Lan')]
    jobs=[]
    matrix=[]
    for job,hours,ranks in [('Giao diện',[4,4,6],[.8,.9,.7]),('Báo cáo',[6,6,4],[.7,.8,.9]),('Tài liệu',[4,5,6],[.9,.8,.7]),('Lỗi thanh toán',[None,8,None],[None,.9,None])]:
        pairs={}
        for p,h,r in zip(people,hours,ranks):
            prob=.125 if h else None
            pairs[p['person']]=dict(rank=r,pred_hours=h,pred_late=prob)
            matrix.append(dict(job=job,person=p['person'],hours=h,p=prob,rank=r,score=h+8*prob if h else None))
        jobs.append(dict(job=job,project='Web',required=['pay' if job=='Lỗi thanh toán' else 'web'],pairs=pairs))
    cfg=dict(H_tre=8,mu=10,penalty=10000)
    cfg['lambda']=1
    save(out/'dau_vao.json',dict(label='Đầu vào giả định',jobs=jobs,people=people,config=cfg))
    pd.DataFrame(matrix).to_csv(out/'bang_diem.csv',index=False)
    summary={}
    solve=pctu.solve
    for strategy,label in [('S3','giao_lan_luot'),('S4','pctu')]:
        # Public API hardcodes S4. Route the baseline to the original S3 solver.
        with patch.object(pctu,'du_bao_gio',lambda v,p:p['pred_hours']),patch.object(pctu,'du_bao_tre',lambda v,p:p['pred_late']),patch.object(pctu,'solve',lambda rows,_,seed:solve(rows,strategy,seed)):
            plan=pctu.phan_cong(jobs,people,cfg)
        loads={p['person']:0 for p in people}
        risk=0
        for v,r in zip(jobs,plan):
            if r['person']:
                a=v['pairs'][r['person']]
                loads[r['person']]+=a['pred_hours']
                risk+=a['pred_late']*8
        missing=sum(r['person'] is None for r in plan)
        assert missing==int(strategy=='S3') and plan[-1]['person']==(None if missing else 'Nam')
        pd.DataFrame(plan).to_csv(out/f'lich_{label}.csv',index=False)
        load=max(loads.values())/8
        summary[label]=dict(loads=loads,hours=sum(loads.values()),risk_cost=risk,L=load,missing=missing,total=sum(loads.values())+risk+10*load+10000*missing)
    save(out/'tong_diem.json',summary)

def teach(out):
    out.mkdir(exist_ok=True,parents=True)
    X=np.array([[1,6],[1,2],[2,6],[2,2],[4,6],[4,2]])
    y=np.array([2,3,3,4,6,6])
    late=[0,0,0,1,0,1]
    z=X[-1:]
    d=dict(X=X.tolist(),features=['độ khó','kinh nghiệm'],hours=y.tolist(),late=late,target=z.tolist())
    for a in (1,10):
        m=Ridge(alpha=a).fit(X,y)
        d[f'ridge{a}']=dict(intercept=m.intercept_,beta=m.coef_.tolist(),forecast=m.predict(z)[0])
    tree=DecisionTreeRegressor(max_depth=2,random_state=42).fit(X,y)
    d['tree']=export_text(tree,feature_names=d['features'])
    rf=RandomForestRegressor(n_estimators=3,max_depth=2,random_state=42).fit(X,y)
    d['forest']=dict(trees=[t.predict(z)[0] for t in rf.estimators_],forecast=rf.predict(z)[0])
    m=GradientBoostingRegressor(n_estimators=2,max_depth=1,learning_rate=.5,random_state=42).fit(X,y)
    d['boost']=dict(initial=y.mean(),rate=.5,stages=[dict(residual=(y-p).tolist(),forecast=p.tolist()) for p in m.staged_predict(X)])
    d['quantiles']={str(q):GradientBoostingRegressor(loss='quantile',alpha=q,n_estimators=2,max_depth=1,learning_rate=.5,random_state=42).fit(X,y).predict(z)[0] for q in (.1,.5,.9)}
    m=LogisticRegression().fit(X,late)
    # Independent hypothetical calibration scores. No performance claim.
    val=np.array([.1,.2,.4,.6,.8,.9])[:,None]
    labels=[0,0,1,0,1,1]
    g=LogisticRegression().fit(val,labels)
    P=m.predict_proba(X[-3:])[:,1]
    d['logistic']=dict(beta=m.coef_.tolist(),intercept=m.intercept_[0],validation=val.ravel().tolist(),labels=labels,calibration_slope=g.coef_[0,0],calibration_intercept=g.intercept_[0],jobs=[4,5,6],before=P.tolist(),after=g.predict_proba(P[:,None])[:,1].tolist())
    save(out/'ket_qua.json',d)

if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--out',type=Path,default=Path('thuc_nghiem'))
    root=parser.parse_args().out
    with threadpool_limits(limits=1):
        teach(root/'VD-THUAT-TOAN')
        example(root/'VD-MINH-HOA')
