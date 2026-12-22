"""Regression tests NC5. Use EXP-22 world C01 as the fixed fixture."""
from src_nc.nsm import read, solve, previous, groups, gm, masked, blend, T1,D,pd,np
from src_nc.v4_data import CAT,NUM
import pytest

@pytest.fixture(scope='module')
def data():
    p,d=read('C01')
    x=p[p.batch==27].copy()
    ii=x.person=='P04'
    x.loc[ii,:]=masked(x[ii])
    x['rg']=x['rj']=1.
    return x,d
def test_nsm_rong(data):
    x,d=data
    y=x[x.person=='P04']
    assert set(CAT+NUM)==set(pd.read_csv(D/'BANG-24.csv').ten)
    assert y.experience.eq(0).all() and y.done.eq(0).all() and y.ontime.eq(.5).all() and y.ratio.eq(1.).all()
    assert blend(10,1.2,2,0,20)==12
def test_nsm_z():
    assert round(blend(1,1.1,1.3,3,10),4)==1.1462
    assert round(blend(10,1.1,1.3,3,10),3)==11.462
def test_nsm_khong_tuong_lai(data):
    x,d=data
    t=x.start.iloc[0];d=d[d.person=='P04'].copy()
    assert len(d)>2
    d.loc[d.index[:2],'end']=[t,pd.NaT]
    a=gm(previous(d,t))
    d.loc[~(d.end<t),'hours']=1e7
    assert gm(previous(d,t))==a
def test_nsm_khong_ro_ri(data):
    x,_=data
    y=x.assign(Z_nguoi=np.arange(len(x)),rho=np.linspace(1,1.4,len(x)))
    z=y.copy()
    z[['Z_nguoi','rho','raw','slow']]=y.iloc[::-1][['Z_nguoi','rho','raw','slow']].to_numpy()
    pd.testing.assert_frame_equal(masked(y)[CAT+NUM],masked(z)[CAT+NUM])
    assert solve(y,{'P04'},'CL8+','KL4',20,t1=True)[1]==solve(z,{'P04'},'CL8+','KL4',20,t1=True)[1]
def test_nsm_lopo(data):
    x,d=data
    for j in x.person.unique():
        train=d[(d.person!=j)&(d.split=='train')]
        assert not train.person.eq(j).any()
        a=x[x.person==j].iloc[0]
        rg=groups(train,a.block,a.level)
        f=d.copy()
        f.loc[f.person==j,'hours']*=100
        assert groups(f[(f.person!=j)&(f.split=='train')],a.block,a.level)==rg
def test_nsm_kl4(data):
    x,_=data
    y=x[(x.person=='P04')&(x.eligible==1)].head(2).copy()
    assert len(y)==2
    y['capacity']=40;y['complexity']=[2,4];y['estimate']=5
    a,b=[solve(y,{'P04'},st,'KL4',20,t1=True) for st in ['CL4','CL8+']]
    assert a[1]==b[1]==dict(zip(y.job,['P04',None]))
    assert abs(a[0]['solver_obj']-b[0]['objective'])<=1e-6
def test_nsm_P():
    fs=list(T1.glob('*/metrics.csv'))
    assert len(fs)>0
    for f in fs:
        d=pd.read_csv(f,float_precision='round_trip')
        assert (d.P>(d.bound-d.Q)+d.Q).all()
def test_nsm_tai_lap(data):
    x,d=data
    for kl in ('KL0','KL1','KL2','KL3','KL4'):
        a,b=[solve(x,{'P04'},'CL8+',kl,20,t1=True) for _ in range(2)]
        assert a[1]==b[1] and a[0]['objective']==b[0]['objective'] and a[2]==b[2]

