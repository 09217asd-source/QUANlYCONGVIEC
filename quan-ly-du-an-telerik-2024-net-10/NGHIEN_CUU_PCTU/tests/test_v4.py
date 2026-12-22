from pathlib import Path
import itertools,json
import pytest
import pandas as pd
from src_nc.dac_trung import history,transform
from src_nc.lam_sach import clean
from src_nc.v4_common import highs,split,duration,sha,SHA
from src_nc.vi_du_video import example
from kiem_chung.kha_thi_v4 import check
from scipy.optimize import Bounds,LinearConstraint

def test_lock():
    assert sha('KE_HOACH_PHAN_TICH_V4.md').upper()==SHA

def test_cold():
    d=history([],0,1,10)
    assert (d['ontime'],d['ratio'])==(.5,1)

def test_positive_only_and_experience():
    rows=[dict(person=1,kind=k,start=1,end=e,estimate=x,hours=8,late=0)
          for k,e,x in [(1,2,4),(0,2,0),(0,2,-1),(1,4,4),(1,5,4)]]
    h=history(rows,1,1,4)
    assert h['ratio']==2 and h['experience']==1 and h['done']==3

def test_future_and_open():
    df=pd.DataFrame([dict(job=i,person=1,kind=1,start=pd.Timestamp('2020-01-01')+pd.Timedelta(days=i),
                      end=pd.Timestamp('2020-01-01')+pd.Timedelta(days=i+2),due='2020-01-15',
                      estimate=i+1,hours=i+2,late=0) for i in range(10)])
    def row(d):
        a=transform(d)
        return a.loc[a.job.eq(5),['experience','done','ontime','ratio','backlog','load','last_end']].iloc[0]
    t=row(df)
    assert t['backlog']==2 and t['load']==9
    pd.testing.assert_series_equal(t,row(df.iloc[:6]))
    z=df.copy()
    z.loc[5:,['hours','late']]=[900,1]
    z.loc[6:,['hours','estimate','kind','late']]=[900,700,3,1]
    pd.testing.assert_series_equal(t,row(z.sample(frac=1,random_state=9)))

def test_round_and_due_date():
    assert duration(8.0001,0)==1 and duration(8.001,0)==2
    d=pd.DataFrame([dict(job='j',person='p',project='k',phase=1,start='2025-01-01',end='2025-01-02 23:00',
                         due='2025-01-02 00:00',estimate=8,hours=8)])
    assert clean(d,{})[0].late.tolist()==[0]

def test_split():
    d=pd.DataFrame(dict(job=range(5),batch=[1,20,21,26,27],start=[1,20,21,26,27],end=[2,21,22,28,29]))
    assert split(d).split.tolist()==['train','crossing','val','crossing','test']

def test_example_and_replay(tmp_path):
    for n in ('a','b'):
        import subprocess,sys
        subprocess.run([sys.executable,'-c','from src_nc.vi_du_video import example;from pathlib import Path;import sys;example(Path(sys.argv[1]))',str(tmp_path/n)],check=True)
    for f in (tmp_path/'a').glob('*'):
        assert sha(f)==sha(tmp_path/'b'/f.name)
    original=json.loads(Path('thuc_nghiem/VD-MINH-HOA/tong_diem.json').read_text('utf8'))
    assert json.loads((tmp_path/'a/tong_diem.json').read_text('utf8'))==original

def test_independent():
    assert check([1],{1:2},{(1,1):1},{(1,1):2},[(1,1)],100,10)==11
    with pytest.raises(ValueError):
        check([1],{1:1},{(1,1):1},{(1,1):2},[(1,1)],100,10)

def test_minimal_milp():
    # Single worker, a variable per job and a penalty for each unassigned job.
    def run(d,cap):
        z=highs([v-100 for v in d],integrality=1,bounds=Bounds(0,1),constraints=LinearConstraint([d],0,cap))
        assert z.success
        return int(round(sum(z.x))),round(z.fun,6)
    assert run([1,2,3],3)==run([3,2,1],3)==run([1,2,3],3)
    assert run([1,2,3],3)[0]<=run([1,2,3],6)[0]==3

def test_observed_oracles():
    # Activate for every archived primary run. Literal requirement, including incompatible domains.
    for path in Path('thuc_nghiem').glob('EXP-*/oracle_v4.csv'):
        d=pd.read_csv(path)
        bad=d[(d.CL5a>d.CL4+1e-6)|(d.CL5b>d.CL4+1e-6)]
        assert bad.empty, f'{len(bad)} violations in {path}'

def test_transformer_train_only():
    from src_nc.v4_data import world
    from src_nc._fit import prepare,features
    from sklearn.base import clone
    d,_=world('A',0,.9)
    _,enc,_,_=prepare(d,'hours')
    full=clone(enc).fit(features(d))
    train=clone(enc).fit(features(d[d.split.eq('train')]))
    import numpy as np
    def means(e):return e.named_transformers_['num'][-1].mean_
    assert np.array_equal(means(enc),means(train)) and not np.array_equal(means(enc),means(full))
    assert np.array_equal(enc.transform(features(d)),train.transform(features(d)))

@pytest.mark.parametrize('s',['A','B'])
def test_generator_preserved(tmp_path,s):
    from src_nc.tap_S import generate
    from src_nc.v4_data import world
    d,p=world(s,0,.9)
    old=generate('S1' if s=='A' else 'S2',tmp_path,41000+100*'AB'.index(s))
    for k in set(old.columns)-{'person','split','due'}:
        pd.testing.assert_series_equal(old[k],d[k],check_dtype=False,check_exact=True)
