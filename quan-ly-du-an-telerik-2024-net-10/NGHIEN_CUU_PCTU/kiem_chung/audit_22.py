"""Independent audit of EXP-22. Run at repository root after clean replay."""
from pathlib import Path
import sys,json,hashlib
import pandas as pd,numpy as np
from sklearn.metrics import average_precision_score,f1_score,brier_score_loss,r2_score
from sklearn.linear_model import LinearRegression
from threadpoolctl import threadpool_limits

source=Path('thuc_nghiem/EXP-22')
output=Path('kiem_tra_v4/KC-V4-22')
def digest(p):return hashlib.sha256(Path(p).read_bytes()).hexdigest()
def replay(root):
    meta=json.loads((source/'chi_so.json').read_text())
    assert meta['plan']==digest('KE_HOACH_PHAN_TICH_V4.md').upper()
    counts=0
    for file,h in meta['sha256'].items():
        assert digest(file)==h
        if file.endswith('nhat_ky.txt'):continue
        if digest(root/file)!=h:
            if not file.endswith('.csv.gz'):raise ValueError(file)
            pd.testing.assert_frame_equal(pd.read_csv(file),pd.read_csv(root/file),rtol=0,atol=1e-6)
        counts+=1
    assert counts>=182
    print('Checked',counts)

def validate(folder):
    s=folder.name[0]; w=int(folder.name[1:])
    assert (folder/'nhat_ky.txt').read_text().count('TEST_ONCE')==1
    jobs=pd.read_csv(folder/'lich_su.csv.gz',parse_dates=['start','end'])
    pred=pd.read_csv(folder/'du_doan.csv.gz')
    pairs=pd.read_csv(folder/'pairs.csv.gz')
    assert jobs.job.is_unique and len(jobs)==1248
    assert not pairs.duplicated(['job','person']).any() and len(pairs)==9216
    assert set(jobs.person)==set(pairs.person) and jobs.person.nunique()==12
    assert jobs.groupby('batch').size().eq(24).all()
    assert np.array_equal(pairs.eligible,pairs.member & ((pairs.complexity<4)|(pairs.skill>=.75)))
    assert pairs.groupby('job')['observed'].sum().eq(1).all()
    assert np.array_equal(pairs.rule,(pairs.estimate+pairs.load>8*pairs.days))
    assert np.array_equal(pairs.capacity,40-pairs.leave-pairs.load)
    assert np.array_equal(jobs.true_cap,jobs.capacity-jobs.lost)
    expected=np.select([jobs.batch<=20,jobs.batch<=26],['train','val'],'test').astype('U10')
    expected[(jobs.batch<=20)&(jobs.end>=jobs[jobs.batch==21].start.min())]='crossing'
    expected[(jobs.batch.between(21,26))&(jobs.end>=jobs[jobs.batch==27].start.min())]='crossing'
    assert np.array_equal(expected,jobs.split)
    h=jobs.raw.mul(1000).round().astype(int)
    total=h.groupby([jobs.batch,jobs.person]).transform('sum')
    assert np.array_equal(jobs.hours,np.where(total>900*jobs.true_cap,jobs.slow,jobs.raw))
    assert np.array_equal(((h*0+jobs.hours*1000).round().astype(int)+1000*(jobs.load+jobs.lost)+7999)//8000,(jobs.end-jobs.start).dt.days)
    days=(jobs.end-jobs.start).dt.days
    assert np.array_equal(days>jobs.days,jobs.original_late)
    assert np.array_equal(days>jobs.days+jobs.change,jobs.late)
    assert pd.to_datetime(jobs.last_end).dropna().lt(jobs.start[jobs.last_end.notna()]).all()
    trace=pd.read_csv('du_lieu/TRUY_VET.csv')
    recorded=trace.loc[(trace.scenario==s)&(trace.world==w)].set_index('step').n
    for key in ['train','val','test','crossing']:
        assert recorded[key]==sum(expected==key)
    assert recorded.generated==1248 and recorded.filtered==1248-recorded.crossing
    assert recorded.evaluation==624 and recorded.evaluation_pairs==7488
    assert recorded.eligible==sum((pairs.batch>26)&pairs.eligible.eq(1))
    observed=pairs.query('observed==1').set_index('job').sort_index()
    pd.testing.assert_frame_equal(pred.set_index('job').sort_index()[observed.columns],observed)
    test=pred.query('split=="test"')
    assert len(test)==624
    train=jobs[jobs.split.eq('train')]
    tab=dict(variant=s,world=w,n=len(test),late=int(test.late.sum()),original_late=int(test.original_late.sum()),changed=int(test.change.ne(0).sum()),flipped=int((test.original_late!=test.late).sum()),interrupted=int((test.lost>0).sum()),slower=int((test.raw!=test.hours).sum()))
    for k in ['estimate','ridge','p50']:
        tab['oos_'+k]=r2_score(test.hours,test[k])
        tab['mae_'+k]=abs(test.hours-test[k]).mean()
    for k in ['rule','prob']:
        y=test.late
        tab['ap_'+k]=average_precision_score(y,test[k])
        tab['brier_'+k]=brier_score_loss(y,test[k])
        tab['f1_'+k]=f1_score(y,test[k]>=.5)
        tab['accuracy_'+k]=(y==(test[k]>=.5)).mean()
    cols=['estimate','complexity','skill','load','level','experience']
    for k in cols:
        model=LinearRegression().fit(train[[k]],train.hours)
        tab['r2_'+k]=r2_score(test.hours,model.predict(test[[k]]))
    return tab
def aggregate():
    output.mkdir(parents=True,exist_ok=True)
    worlds=[validate(source/f'{s}{w:02}') for s in 'ABC' for w in range(20)]
    frame=pd.DataFrame(worlds)
    frame.to_csv(output/'worlds.csv',index=False)
    summary=[]
    for v,g in frame.groupby('variant'):
        ids=np.random.default_rng(42).integers(0,len(g),(100000,len(g)))
        for k in g.columns[2:]:
            x=g[k].to_numpy()
            lo,hi=np.quantile(x[ids].mean(axis=1),[.025,.975])
            summary.append(dict(variant=v,metric=k,mean=x.mean(),lo=lo,hi=hi))
        for k,j in [('mae_ridge','mae_estimate'),('mae_p50','mae_estimate'),('ap_prob','ap_rule'),('f1_prob','f1_rule'),('brier_prob','brier_rule')]:
            x=(g[k]-g[j]).to_numpy()
            lo,hi=np.quantile(x[ids].mean(axis=1),[.025,.975])
            summary.append(dict(variant=v,metric=k+' - '+j,mean=x.mean(),lo=lo,hi=hi))
    pd.DataFrame(summary).to_csv(output/'summary.csv',index=False)
if __name__=='__main__':
    with threadpool_limits(limits=1):
        if len(sys.argv)>1:replay(Path(sys.argv[1]))
        else:aggregate()


