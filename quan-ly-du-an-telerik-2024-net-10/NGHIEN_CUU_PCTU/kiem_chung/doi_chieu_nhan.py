"""Kiểm chứng thăm dò nhãn trên 44 tuần đầu. Chạy từ gốc nghiên cứu."""
from pathlib import Path
import argparse
import json
import subprocess
from hashlib import sha256
from importlib.metadata import version
import numpy as np
import pandas as pd
from sklearn.linear_model import Ridge, LogisticRegression
from threadpoolctl import threadpool_limits
from thong_ke import auc_pair, holm, wilcoxon_p
from xuat import Bang

WEEKS=(12,18,24,30,36)
SEEDS=range(42,47)
HOUR=['hours_direct','estimate','hours_residual','hours_ratio','hours_log']
LATE=['late_direct','late_ontime','late_grace','late_over']
CAT=['block','kind','level','phase','skill']
NUM=['complexity','subtasks','estimate','days','experience','ontime','ratio','backlog','load']
ORIGIN=pd.Timestamp('2025-01-06')
DAY=pd.Timedelta(days=1)
def after(week):
    return ORIGIN + week * 7 * DAY

def sample(name):
    d=pd.read_csv(Path('du_lieu/tap_S')/(name+'.csv'),nrows=44*24,
                  parse_dates=['start','end','due','last_end'])
    assert d.job.is_unique and d.batch.tolist()==np.repeat(np.arange(1,45),24).tolist()
    assert (d.start==ORIGIN + pd.to_timedelta(7*(d.batch-1),unit='D')).all()
    assert (d.split==np.where(d.batch<=36,'train','val')).all()
    assert (d.estimate > 0).all() and (d.hours > 0).all()
    assert (d.due==d.start+pd.to_timedelta(d.days,unit='D')).all()
    assert ((d.end>d.due).astype(int)==d.late).all()
    assert (d.end==d.start+pd.to_timedelta(np.ceil((d.hours+d.load)/8),unit='D')).all()
    assert not d[CAT+NUM].isna().any().any()
    for (t,person),a in d.groupby(['start','person']):
        h=d.loc[(d.end<t)&(d.person==person)]
        assert (a.done==len(h)).all()
        assert (a.experience==a.kind.map(h.kind.value_counts()).fillna(0)).all()
        if h.empty:
            assert a.last_end.isna().all()
        else:
            assert (a.last_end==h.end.max()).all()
        np.testing.assert_allclose(a.ontime,1-h.late.mean() if len(h) else .5)
        np.testing.assert_allclose(a.ratio,(h.hours/h.estimate).median() if len(h) else 1.)
    return d

def encode(a,b):
    # Căn chỉnh cột theo miền giá trị của tập học, chuẩn hóa bằng thống kê của riêng tập này.
    levels={c:sorted(a[c].astype(str).unique()) for c in CAT}
    mu=a[NUM].to_numpy().mean(axis=0)
    sd=a[NUM].to_numpy().std(axis=0)
    def matrix(d):
        x=[(d[c].astype(str).to_numpy()[:,None]==np.asarray(choices)[None,:]).astype(float)
           for c,choices in levels.items()]
        x.append((d[NUM].to_numpy()-mu)/np.where(sd==0,1.,sd))
        return np.column_stack(x)
    return matrix(a),matrix(b)

def labels(a):
    return {'late_direct':(a.end>a.due).to_numpy(dtype=int),
            'late_ontime':(a.end<=a.due).to_numpy(dtype=int),
            'late_grace':(a.end>a.due+DAY).to_numpy(dtype=int),
            'late_over':(a.hours>a.estimate).to_numpy(dtype=int)}

def discrepancy(d,key):
    y=d.late.to_numpy()
    z=labels(d)[key]
    if key=='late_ontime':
        z=1-z
    return dict(positives=int(z.sum()),fp=int(((z==1)&(y==0)).sum()),
                fn=int(((z==0)&(y==1)).sum()),mismatch=float(np.mean(y!=z)))

def metric(y,p,hour):
    loss=(y-p)**2
    if hour:
        return dict(mae=float(np.abs(y-p).mean()),rmse=float(np.sqrt(loss.mean())))
    return dict(brier=float(loss.mean()),ap=float(auc_pair(y,p)[1]))

def independent(name):
    d=sample(name)
    val=d.loc[(d.start>=after(36))&(d.end<after(44))].reset_index(drop=True)
    predictions,curve,scores=[],[],[]
    details={}
    for w in WEEKS:
        train=d.loc[d.end<after(w)].reset_index(drop=True)
        assert (train.batch<=w).all() and set(train.job).isdisjoint(val.job)
        x,v=encode(train,val)
        q=np.vstack((x,v))
        t=train.hours.to_numpy()
        est=train.estimate.to_numpy()
        forecast=val.estimate.to_numpy()
        ly=labels(train)
        details[w]=dict(n=len(train),removed=w*24-len(train),positives=int(train.late.sum()))
        for seed in SEEDS:
            def hours(y,design):
                return Ridge(alpha=1.).fit(x,y).predict(design)
            def risk(y,design):
                return LogisticRegression(C=1,max_iter=1500,random_state=seed).fit(x,y).predict_proba(design)[:,1]
            ph=hours(t,q).clip(min=0)
            pl=risk(ly['late_direct'],q)
            pred=val[['job','hours','late','estimate']].copy()
            pred['seed'],pred['weeks']=seed,w
            pred['hours_direct']=ph[len(x):]
            pred['late_direct']=pl[len(x):]
            for tag,s,dset in [('train',slice(0,len(x)),train),('val',slice(len(x),None),val)]:
                curve.append(dict(seed=seed,weeks=w,split=tag,n=len(dset),
                    **metric(dset.hours.to_numpy(),ph[s],True),
                    **metric(dset.late.to_numpy(),pl[s],False)))
            if w==36:
                pred['hours_log']=np.expm1(hours(np.log1p(t),v)).clip(min=0)
                pred['hours_residual']=(forecast+hours(t-est,v)).clip(min=0)
                pred['hours_ratio']=(forecast*hours(t/est,v)).clip(min=0)
                pred['late_ontime']=1-risk(ly['late_ontime'],v)
                pred['late_over']=risk(ly['late_over'],v)
                pred['late_grace']=risk(ly['late_grace'],v)
                np.testing.assert_allclose(pred.late_direct,pred.late_ontime,atol=1e-8,rtol=0)
                for key in HOUR+LATE:
                    target='hours' if key in HOUR else 'late'
                    scores.append(dict(seed=seed,target=target,method=key,
                        **metric(pred[target].to_numpy(),pred[key].to_numpy(),key in HOUR),
                        **(discrepancy(val,key) if key in LATE else {})))
            predictions.append(pred)
    evidence=dict(source=f'du_lieu/tap_S/{name}.csv',n_rows_checked=len(d),train=details,
                  val=dict(n=len(val),removed=8*24-len(val),positives=int(val.late.sum())),
                  train_labels={k:discrepancy(train,k) for k in LATE},test_rows=0,
                  max_abs_complement=float(np.abs(pred.late_ontime-pred.late_direct).max()))
    return val,pd.concat(predictions,ignore_index=True),pd.DataFrame(curve),pd.DataFrame(scores),evidence

def digest(path):
    return sha256(path.read_bytes()).hexdigest()

def replay(rev,py):
    import os
    import tempfile
    work=Path('kiem_chung/_tam')/('src_'+rev[:8])
    if not work.exists():
        subprocess.run(['git','worktree','add','--detach',str(work.resolve()),rev],check=True)
    assert subprocess.check_output(['git','-C',str(work),'rev-parse','HEAD'],text=True).strip()==rev
    assert not subprocess.check_output(['git','-C',str(work),'status','--porcelain','--untracked-files=no'])
    out=Path(tempfile.mkdtemp(prefix='labels_',dir=work.parent)).resolve()
    env={**os.environ,'PYTHONUTF8':'1','OMP_NUM_THREADS':'1',
         'MKL_NUM_THREADS':'1','OPENBLAS_NUM_THREADS':'1'}
    env.pop('SMARTBEE_SQL_CONN',None)
    subprocess.run([py,'-m','src_nc.doi_chieu_nhan','--out',str(out)],check=True,cwd=work,env=env)
    return out

def recheck(name,i,rev,replica):
    exp=f'EXP-{i}'
    original=Path('thuc_nghiem')/exp
    actual=replica/exp
    cfg=json.loads((original/'cau_hinh.json').read_text(encoding='utf8'))
    info=json.loads((original/'chi_so.json').read_text(encoding='utf8'))
    reinfo=json.loads((actual/'chi_so.json').read_text(encoding='utf8'))
    assert info['commit']==rev
    for key in ('metrics','by_seed','seeds','versions','sizes','test_used','variant'):
        assert info[key]==reinfo[key],key
    assert cfg['variant']==name and cfg['test_used'] is False and cfg['calibrated'] is False
    assert list(SEEDS)==cfg['seeds'] and cfg['weeks']==list(WEEKS)
    assert digest(original/'cau_hinh.json')==digest(actual/'cau_hinh.json')
    with Path(cfg['source']['csv']).open(encoding='utf8') as f:
        from itertools import islice
        assert sha256(''.join(islice(f,1057)).encode()).hexdigest()==cfg['source']['sha256_utf8_lf']
    val,p,c,s,record=independent(name)
    for w,v in record['train'].items():
        assert info['sizes'][str(w)]==dict(train=v['n'],val=len(val),excluded_train=v['removed'],
                       excluded_val=192-len(val),late_train=v['positives'],late_val=int(val.late.sum()))
    record.update(exp=exp,commit=rev,versions=info['versions'],system_site_packages=False,
                  test_used=False,source_sha256=cfg['source']['sha256_utf8_lf'],
                  command='python -m src_nc.doi_chieu_nhan --out <thu_muc_moi>',atol=1.e-8,files={})
    for x,filename,keys in [(p,'du_doan.csv',['weeks','seed','job']),
                             (c,'duong_hoc.csv',['weeks','seed','split']),
                             (s,'so_sanh.csv',['seed','target','method'])]:
        src=original/filename
        dup=actual/filename
        assert digest(src)==digest(dup),filename
        frame=pd.read_csv(src)
        assert set(frame)==set(x) and len(frame)==len(x) and not frame.duplicated(keys).any()
        a=frame.set_index(keys).sort_index()
        b=x.set_index(keys).sort_index().reindex(columns=a.columns)
        assert a.index.equals(b.index)
        np.testing.assert_allclose(a.to_numpy(),b.to_numpy(),atol=1.e-8,rtol=0,equal_nan=True)
        record['files'][filename]=dict(source_sha256=digest(src),replica_sha256=digest(dup),rows=len(x),
                     checked=int(a.notna().sum().sum()),failed=0,
                     max_abs_error={k:float((a[k]-b[k]).abs().max()) for k in a})
        if filename=='du_doan.csv':
            data=frame
        if filename=='duong_hoc.csv':
            learn=frame
    for col in HOUR+LATE:
        assert data.groupby(['weeks','job'])[col].nunique().max()==1
    record['unique_predictions_across_seeds_per_job_week']=1
    record['checked']=sum(d['checked'] for d in record['files'].values())
    record['failed']=[]
    output=Path('kiem_chung')/f'KC-{i}'
    output.mkdir(exist_ok=True)
    (output/'tai_lap.json').write_text(json.dumps(record,ensure_ascii=False,indent=2)+'\n',encoding='utf8')
    print(name, record['checked'], 'đạt')
    return val,data.query('weeks==36 and seed==42').set_index('job').loc[val.job],learn

class BangNhan(Bang):
    def add(self,tap,nhom,key,metric,unit,n,value,bs=None):
        ci=(np.nan,np.nan) if bs is None else np.nanpercentile(bs,[2.5,97.5])
        self.them(tap,nhom,key,metric,value,unit,n,ci)

    def save(self):
        self.xuat()
        # Hiển thị 3 số lẻ cho MAE để tránh hai cách học bị hiển thị bằng nhau.
        path=Path("so_lieu/bang")/f"BANG-{self.i:02}"
        frame=pd.read_csv(str(path)+".csv")
        for k in ['gia_tri','ci_duoi','ci_tren']:
            frame[k]=['' if pd.isna(v) else f"{v:.{digits}f}".replace('.',',')
                      for v,digits in zip(frame[k],[{'%':1,'việc':0,'p':5}.get(u,3) for u in frame.don_vi])]
        # Làm tròn không được che mất dấu của cận rất sát 0 hay biến p dương thành 0.
        raw=pd.read_csv(str(path)+".csv")
        for k in ['gia_tri','ci_duoi','ci_tren']:
            for j,v in enumerate(raw[k]):
                if pd.isna(v) or v==0:
                    continue
                if raw.don_vi.iloc[j]=='p' and v<.00001:
                    frame.loc[j,k]='<0,00001'
                elif frame.loc[j,k] in ['-0,000','0,000']:
                    frame.loc[j,k]=f"{v:.6f}".replace('.',',')
        frame.to_csv(str(path)+"_hien_thi.csv",index=False,encoding="utf-8-sig")

def results(records):
    b7,b8,b9=BangNhan(7),BangNhan(8),BangNhan(9)
    tests=[]
    for name,(val,data,learn) in records.items():
        size=len(val)
        rows=np.random.default_rng(42).integers(size,size=(1000,size))
        for methods,target,score,table,unit in [(HOUR,'hours','mae',b7,'giờ'),(LATE,'late','brier',b8,'điểm')]:
            y=val[target].to_numpy()
            def loss(k):
                err=y-data[k].to_numpy()
                return np.abs(err) if target=='hours' else err**2
            base=loss(methods[0])
            for key in methods:
                prob=data[key].to_numpy()
                errors=loss(key)
                table.add(name,'val',key,score,unit,size,errors.mean(),errors[rows].mean(axis=1))
                if target=='hours':
                    table.add(name,'val',key,'rmse',unit,size,np.sqrt((errors**2).mean()),
                              np.sqrt((errors[rows]**2).mean(axis=1)))
                else:
                    table.add(name,'val',key,'ap',unit,size,auc_pair(y,prob)[1],
                              [auc_pair(y[idx],prob[idx])[1] for idx in rows])
                    for field,val_raw in discrepancy(val,key).items():
                        if field=='mismatch':
                            z=labels(val)[key]
                            v=1-z if key=='late_ontime' else z
                            table.add(name,'val',key,field,'%',size,val_raw*100,(v!=y)[rows].mean(axis=1)*100)
                        else:
                            table.add(name,'val',key,field,'việc',size,val_raw)
                delta=errors-base
                delta[np.abs(delta)<1.e-12]=0
                if key!=methods[0]:
                    tests.append((table,name,key,size,wilcoxon_p(delta,np.zeros(size))))
                table.add(name,'val',key,'delta_'+score,unit,size,delta.mean(),delta[rows].mean(axis=1))
        for (w,part),g in learn.groupby(['weeks','split']):
            assert sorted(g.seed)==list(SEEDS)
            for met in ['mae','rmse','brier','ap']:
                b9.add(name,part,str(w),met,'giờ' if met in ('mae','rmse') else 'điểm',
                       int(g.n.iloc[0]),g[met].mean())
    for (table,name,key,n,_),p in zip(tests,holm([t[-1] for t in tests])):
        table.add(name,'val',key,'p_holm','p',n,p)
    for table in (b7,b8,b9):
        table.save()
    return b7,b8,b9

def main():
    import sys
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--revision',default='7294d20')
    args=parser.parse_args()
    py=Path(sys.executable).resolve()
    cfg=(Path(sys.prefix)/'pyvenv.cfg').read_text(encoding='utf8')
    assert 'include-system-site-packages = false' in cfg.lower()
    for line in Path('requirements.txt').read_text(encoding='utf-8-sig').splitlines():
        if '==' in line:
            pkg,v=line.split('==')
            assert version(pkg)==v
    rev=subprocess.check_output(['git','rev-parse',args.revision+'^{commit}'],text=True).strip()
    replica=replay(rev,py)
    with threadpool_limits(1):
        records={name:recheck(name,i,rev,replica) for name,i in [('S1',13),('S2',14)]}
        results(records)

if __name__=='__main__':
    main()
