"""UCI 498. Đối chứng theo thời gian trên các phiếu sự cố có trạng thái đầu chưa xử lý."""
from pathlib import Path
import hashlib, json, platform
import numpy as np
import pandas as pd
import sklearn
from sklearn.preprocessing import OneHotEncoder, StandardScaler
from sklearn.compose import ColumnTransformer
from sklearn.pipeline import make_pipeline
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import brier_score_loss, roc_auc_score
from threadpoolctl import threadpool_limits

D = Path(__file__).resolve().parent
RAW = D/'uci498.zip'
DIGEST = '6294e29a311647306bfdfc85783f7df66517c197b9cd49aa5ee36ba9c525d1d6'
G = dict(loai=['category'], uu_tien=['priority'], lich=['thu','gio'], luong_den=['so_phieu_24h'])
WEEK = pd.Timedelta(days=7)
BEGIN = pd.Timestamp('2016-03-07')
FOLDS = pd.date_range('2016-04-18', periods=6, freq='7D')
FIELDS = 'number sys_mod_count incident_state sys_updated_at category priority closed_at'.split()

def prep():
    if hashlib.sha256(RAW.read_bytes()).hexdigest()!=DIGEST:
        raise ValueError('Tệp khác bản đã kiểm chứng. Xem README.md.')
    raw = pd.read_csv(RAW, usecols=FIELDS, na_values=['?'])
    for c in ['sys_updated_at','closed_at']:
        raw[c] = pd.to_datetime(raw[c], format='%d/%m/%Y %H:%M')
    first = raw.loc[raw.sys_mod_count.eq(0)].set_index('number')
    assert first.index.is_unique
    t = first.sys_updated_at
    assert (t==raw.groupby('number').sys_updated_at.min().reindex(first.index)).all()
    first_close = raw.loc[raw.incident_state=='Closed'].groupby('number').sys_updated_at.min()
    assert len(first_close)==raw.number.nunique()
    # Chỉ dùng lần Closed đầu. Lần đóng cuối có thể được sửa sau mốc dự báo.
    close = first_close.reindex(first.index)
    assert close.ge(t).all()
    eligible = ~first.incident_state.isin(['Resolved','Closed'])
    obs = first[['category','priority']].fillna('unknown').copy()
    obs['thu'], obs['gio'] = t.dt.dayofweek, t.dt.hour
    events = t.sort_values()
    # Cùng phút không được coi là đã biết. Tính mọi phiếu khởi tạo, kể cả phiếu đã xử lý.
    obs['so_phieu_24h'] = events.searchsorted(t,side='left') - events.searchsorted(t-pd.Timedelta(days=1),side='left')
    for stamp in t.iloc[::401]:
        assert obs.loc[t==stamp,'so_phieu_24h'].eq(((t<stamp)&(t>=stamp-pd.Timedelta(days=1))).sum()).all()
    obs['t'] = t
    obs['y'] = (close>t+WEEK).astype(int)
    assert first.sys_updated_at.min() + pd.Timedelta(days=1) <= BEGIN
    assert raw.sys_updated_at.max() >= FOLDS[-1]+2*WEEK
    keep = eligible & t.ge(BEGIN) & t.lt(FOLDS[-1]+WEEK)
    audit=dict(events=len(raw),cases=raw.number.nunique(),mod0=len(first),resolved_at_entry=int((~eligible).sum()),
               missing_mod0=raw.number.nunique()-len(first), outside_window=int((eligible&~keep).sum()),
               first_close_diff=int((first_close!=raw.groupby('number').closed_at.min().reindex(first_close.index)).sum()),
               eligible=int(keep.sum()), missing_category=int(first.loc[keep,'category'].isna().sum()))
    return obs[keep].sort_values('t'), audit

def predict(train, test, groups):
    if not groups:
        return np.full(len(test),train.y.mean())
    cat=[j for k in groups if k!='luong_den' for j in G[k]]
    trans=[]
    if cat:
        trans.append(('cat',OneHotEncoder(handle_unknown='ignore'),cat))
    if 'luong_den' in groups:
        trans.append(('num', StandardScaler(),G['luong_den']))
    features = cat + (G['luong_den'] if 'luong_den' in groups else [])
    model=make_pipeline(ColumnTransformer(trans), LogisticRegression(C=1.,max_iter=1500, tol=1e-8,solver='lbfgs'))
    model.fit(train[features],train.y)
    assert (model[-1].n_iter_ < model[-1].max_iter).all()
    return model.predict_proba(test[features])[:,1]

def main():
    obs, audit = prep()
    groups = {'day_du':list(G), **{'bo_'+g:[j for j in G if j!=g] for g in G}, 'tan_suat':[], 'tuan_gan_nhat':[]}
    all_rows=[]
    fold_rows=[]
    for left in FOLDS:
        train=obs[obs.t+WEEK<left]
        test=obs[(obs.t>=left)&(obs.t<left+WEEK)]
        assert train.index.intersection(test.index).empty and train.t.max()+WEEK<left
        pred = test[['y']].copy()
        pred['week'] = left.date().isoformat()
        for model, cols in groups.items():
            if model=='tuan_gan_nhat':
                recent = train[train.t>=left-2*WEEK]
                assert len(recent)>0
                pred[model] = predict(recent,test,cols)
            else:
                pred[model] = predict(train,test,cols)
        all_rows.append(pred)
        for model in groups:
            loss = brier_score_loss(pred.y,pred[model])
            base = brier_score_loss(pred.y,pred.day_du)
            fold_rows.append(dict(tuan=left.date().isoformat(),cau_hinh=model,n_hoc=len(recent) if model=='tuan_gan_nhat' else len(train),
                                  qua_7ngay_hoc=int(recent.y.sum() if model=='tuan_gan_nhat' else train.y.sum()),n_danh_gia=len(pred),
                                  qua_7ngay=int(pred.y.sum()),brier=loss,delta_brier=loss-base,auc=roc_auc_score(pred.y,pred[model])))
    rows=pd.concat(all_rows, verify_integrity=True)
    audit.update(test=len(rows),positive=int(rows.y.sum()), begin_fit=BEGIN.date().isoformat(),
                 end_eval_exclusive=(FOLDS[-1]+WEEK).date().isoformat(),doi='10.24432/C57S4H',sha256=DIGEST,
                 python=platform.python_version(),pandas=pd.__version__,numpy=np.__version__,sklearn=sklearn.__version__)
    detail=pd.DataFrame(fold_rows)
    detail.to_csv(D/'theo_tuan.csv',index=False,float_format='%.9f',lineterminator='\n')
    out=[]
    rng=np.random.default_rng(42)
    sampled=rng.integers(0,len(FOLDS),size=(10000,len(FOLDS)))
    for model in groups:
        result=detail.loc[detail.cau_hinh==model]
        n=result.n_danh_gia.to_numpy()
        delta=result.delta_brier.to_numpy()
        bs=(delta*n)[sampled].sum(axis=1)/n[sampled].sum(axis=1)
        pooled=brier_score_loss(rows.y,rows[model])
        assert np.isclose(pooled,np.average(result.brier,weights=n))
        lo,hi=np.quantile(bs,[.025,.975])
        out.append(dict(cau_hinh=model,so_phieu=len(rows),brier=pooled,
                        delta_brier=pooled-brier_score_loss(rows.y,rows.day_du),q025=lo,q975=hi,
                        tuan_delta_duong=int((delta>0).sum()),auc=roc_auc_score(rows.y,rows[model])))
    final=pd.DataFrame(out)
    final.to_csv(D/'ket_qua.csv',index=False,float_format='%.9f',lineterminator='\n')
    (D/'xac_minh.json').write_text(json.dumps(audit,indent=2)+'\n',encoding='utf8')
    print(audit)
    print(final.to_string(index=False))

if __name__=='__main__':
    with threadpool_limits(1):
        main()

