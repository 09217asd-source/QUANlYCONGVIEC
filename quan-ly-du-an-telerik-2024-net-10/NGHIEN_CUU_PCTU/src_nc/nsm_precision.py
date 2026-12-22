"""Separate numerical audit. Keep original runs unmodified."""
from .nsm_export import *
from . import nsm
from scipy.optimize import milp as run_highs
from warnings import catch_warnings,simplefilter

def strict(c,limit,**kw):
    with catch_warnings():
        simplefilter('ignore',RuntimeWarning)
        return run_highs(c,**kw,options=dict(time_limit=limit,mip_rel_gap=0.,mip_feasibility_tolerance=1e-9,threads=1,random_seed=42))

if __name__=='__main__':
    nsm.highs=strict
    issues=pd.read_csv(D/'bo_giai_nsm.csv',float_precision='round_trip')
    rows=[]
    for r in issues[issues.status=='mismatch'].itertuples():
        tag=f'{r.scenario}{r.world:02}'
        p=restore(tag)
        j=f'P{(r.batch+r.world)%12:02}'
        y,sel,*_=solve(p[p.batch==r.batch],{j},'CL4',r.kl,20,t1=True)
        df=pd.read_csv(T1/tag/'schedules.csv.gz',keep_default_na=False)
        data=df[df.id==r.id]
        old={a.job:a.person if a.person!='NONE' else None for a in data.itertuples()}
        rows.append(dict(tag=tag,id=r.id,batch=r.batch,kl=r.kl,old_solver=r.solver_obj,old_score=r.objective,
                      status=y['status'],strict_solver=y['solver_obj'],strict_score=y['objective'],
                      count_diff=sum(old[i]!=sel[i] for i in old)))
        print(rows[-1],flush=True)
    write(rows,D/'nsm_sai_lech_solver.csv')

