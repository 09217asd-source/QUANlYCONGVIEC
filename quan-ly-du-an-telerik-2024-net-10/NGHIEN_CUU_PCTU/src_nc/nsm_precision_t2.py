from .nsm_precision import strict
from . import nsm
from .nsm import *
from types import SimpleNamespace

def replay(tag,r,pairs,sched):
    data=pairs[pairs.id==r.id]
    jobs=sched[sched.id==r.id]
    original={z.job:None if z.person=='NONE' else z.person for z in jobs.itertuples()}
    cap=dict(zip(data.person,data.cap))
    allowed=data[data.allowed==1]
    h={(z.job,z.person):z.h for z in allowed.itertuples()}
    c={(z.job,z.person):z.h+8*z.prob for z in allowed.itertuples()}
    targets=set(data[(data.moi==1)&(data.n_truoc<10)].person) if r.kl=='KL4' else set()
    def score(sel):
        use=Counter()
        terms=[]
        for i,j in sel.items():
            if j is not None:use[j]+=h[i,j]
            terms.append(c[i,j] if j is not None else r.P)
        assert all(use[j]<=cap[j]+1e-7 for j in use)
        return math.fsum(terms)+10*max((v/cap[j] for j,v in use.items()),default=0.)+20*len(targets-use.keys())
    actual=score(original)
    result=dict(tag=tag,id=r.id,batch=r.batch,kl=r.kl,limit=r.limit,solver=r.solver_obj,score=r.objective,fsum=actual,relative=abs(actual-r.solver_obj)/max(1,abs(actual)))
    if tag=='C15' and r.id==300:
        a=SimpleNamespace(c=c,d=h,cap=cap,P=r.P,jobs=sorted(original))
        nsm.highs=strict
        sel,stats=milp(a,targets,20)
        result.update(strict_status=stats['status'],strict_score=score(sel),count_diff=sum(original[i]!=j for i,j in sel.items()))
        print(result)
    return result

if __name__=='__main__':
    df=pd.read_csv(D/'bo_giai_nsm.csv',float_precision='round_trip')
    rows=[]
    for (s,w),g in df[df.scenario.str.endswith('-NM')&(df.status=='mismatch')].groupby(['scenario','world']):
        tag=f'{s[0]}{w:02}'
        pairs=pd.read_csv(T2/tag/'pairs.csv.gz',float_precision='round_trip')
        sched=pd.read_csv(T2/tag/'schedules.csv.gz',keep_default_na=False)
        rows.extend(replay(tag,r,pairs,sched) for r in g.itertuples())
    assert len(rows)==53
    out=pd.DataFrame(rows)
    print(out.relative.max())
    out.to_csv(D/'kiem_sai_lech_t2.csv',index=False)

