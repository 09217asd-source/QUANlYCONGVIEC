"""MILP and non-MILP policies for the locked plan. Keys are (job, person)."""
from collections import defaultdict,Counter
from itertools import combinations
import time, math
import numpy as np
from scipy.optimize import Bounds, LinearConstraint
from scipy.sparse import coo_matrix
from .v4_common import highs,duration
from kiem_chung.kha_thi_v4 import check

def truth(r,slow):
    h=r.slow if slow else r.raw
    return h,int(duration(h,r.load,r.lost)>r.days+r.change)

def states(sel,pairs):
    totals=Counter()
    for i,j in sel.items():
        if j is not None:totals[j]+=round(1000*pairs[i,j].raw)
    return {k:truth(r,totals[k[1]]>900*r.true_cap) for k,r in pairs.items()}

def penalty(pairs):
    # Uniform over models, true/predicted domains and the P1 grid.
    a=defaultdict(float)
    for (i,j),r in pairs.items():
        a[i]=max(a[i],r.slow,r.p50,r.ridge,r.estimate,getattr(r,'p80',0))
    bound=sum(a.values())+16*len(a)+100*sum(a.values())/min((c for r in pairs.values()
          for c in (r.capacity,r.true_cap) if c>0),default=1)
    return math.ceil(bound)+1,bound

class Problem:
    def __init__(self,frame,model='p50',lam=1,mu=10,safe=False):
        rows=list(frame.itertuples(index=False))
        self.jobs=list(dict.fromkeys(r.job for r in rows))
        self.cap={r.person:r.capacity for r in rows}
        self.true={r.person:r.true_cap for r in rows}
        self.r={(r.job,r.person):r for r in rows if r.eligible}
        self.slow=any(r.slow!=r.raw for r in rows)
        self.d={k:getattr(r,model) for k,r in self.r.items()}
        self.c={k:v+8*lam*self.r[k].prob for k,v in self.d.items()}
        self.dur={k:max(v,self.r[k].p80) if safe else v for k,v in self.d.items()}
        self.P,self.bound=penalty(self.r)
        self.mu=mu
        self.lam=lam
        self.opts={i:[] for i in self.jobs}
        self.days={r.job:r.days for r in rows}
        for (i,j),v in self.dur.items():
            if v<=self.cap[j] and self.cap[j]>0:self.opts[i].append(j)

    def greedy(self,strategy):
        # Regret construction adapted from Martello & Toth, Knapsack Problems (1990), GAP.
        used=Counter()
        left=self.jobs.copy()
        if strategy=='CL7':left.sort(key=lambda i:(len(self.opts[i]),self.days[i]))
        sel={}
        def feasible(i):
            return [j for j in self.opts[i] if used[j]+self.dur[i,j]<=self.cap[j]+1e-9]
        def regret(i):
            costs=sorted(self.c[i,j] for j in feasible(i))
            if len(costs)<2:return math.inf if costs else -math.inf
            return costs[1]-costs[0]
        while left:
            i=max(left,key=regret) if strategy.startswith('CL8') else left[0]
            left.remove(i)
            def key(j):
                if strategy=='CL3':return -self.r[i,j].rank
                if strategy=='CL2':return used[j]/self.cap[j]
                if strategy=='CL6':return self.d[i,j]
                return self.c[i,j]
            j=min(feasible(i),key=key,default=None)
            sel[i]=j
            if j is not None:used[j]+=self.dur[i,j]
        if strategy=='CL8+':self.improve(sel,used)
        return sel

    def improve(self,sel,used):
        def cost(i,j):return self.P if j is None else self.c[i,j]
        while True:
            best=-1e-8
            move=None
            prev=max((v/self.cap[j] for j,v in used.items()),default=0.)
            def moves():
                for i in self.jobs:
                    for j in self.opts[i]:
                        if sel[i]!=j:yield [(i,j)]
                for i,k in combinations(self.jobs,2):
                    a,b=sel[i],sel[k]
                    if a!=b and (a is None or a in self.opts[k]) and (b is None or b in self.opts[i]):
                        yield [(i,b),(k,a)]
            for m in moves():
                delta=0;load=used.copy()
                for i,j in m:
                    a=sel[i]
                    if a is not None:load[a]-=self.dur[i,a]
                    if j is not None:load[j]+=self.dur[i,j]
                    delta+=cost(i,j)-cost(i,a)
                if any(v>self.cap[j]+1e-9 for j,v in load.items()):continue
                delta+=self.mu*(max((v/self.cap[j] for j,v in load.items()),default=0.)-prev)
                if delta<best:best=delta;move=(m,load)
            if move is None:return
            m,used=move
            sel.update(m)

    def arrays(self,strategy,sel):
        if strategy not in ('CL5a','CL5b'):return self.cap,self.c,self.dur,self.d
        real=states(sel,self.r)
        c={k:h+8*self.lam*y for k,(h,y) in real.items()}
        h={k:v[0] for k,v in real.items()}
        return (self.true,c,h,h) if strategy=='CL5b' else (self.cap,c,self.dur,h)

    def verify(self,strategy,sel,objective=None):
        cap,c,d,h=self.arrays(strategy,sel)
        return check(self.jobs,cap,c,d,sel.items(),self.P,self.mu,objective,h)

    def milp(self,strategy,limit=60,nodes=None):
        t0=time.perf_counter()
        oracle=strategy in ('CL5a','CL5b')
        exact=strategy=='CL5b'
        switch=oracle and self.slow
        cap=self.true if exact else self.cap
        obj=[];lo=[];hi=[];ix=[];jx=[];vx=[]
        def var(c):
            obj.append(c)
            return len(obj)-1
        def con(v,l=-np.inf,h=np.inf):
            for a,b in v:
                ix.append(len(lo));jx.append(a);vx.append(b)
            lo.append(l);hi.append(h)
        by_job=defaultdict(list)
        by_worker=defaultdict(list)
        keys={}
        for k,r in sorted(self.r.items()):
            i,j=k
            for slow in range(1+int(switch)):
                h,y=truth(r,slow) if oracle else (self.d[k],r.prob)
                d=h if exact else self.dur[k]
                if d>cap[j] or cap[j]<=0:continue
                col=var(h+8*self.lam*y)
                keys[col]=k
                by_job[i].append((col,1))
                by_worker[j].append((col,d,h,r.raw,slow))
        for i in sorted(self.jobs):
            con(by_job[i]+[(var(self.P),1)],1,1)
        for j,a in by_worker.items():
            if not switch:con([(k,d) for k,d,*_ in a],h=cap[j])
            else:
                # Disjoint normal / slow load polyhedra. Hours are in 0.001 h ticks.
                z=var(0)
                cut=round(900*self.true[j])
                con([(k,d) for k,d,h,r,b in a if b]+[(z,-cap[j])],h=0)
                con([(k,d) for k,d,h,r,b in a if not b]+[(z,cap[j])],h=cap[j])
                con([(k,round(1000*r)) for k,d,h,r,b in a if b]+[(z,-cut-1)],l=0)
                con([(k,round(1000*r)) for k,d,h,r,b in a if not b]+[(z,cut)],h=cut)
        L=var(self.mu)
        if self.mu:
            for j,a in by_worker.items():con([(k,h) for k,d,h,*_ in a]+[(L,-cap[j])],h=0)
        A=coo_matrix((vx,(ix,jx)),shape=(len(lo),len(obj))).tocsc()
        res=highs(obj,integrality=[1]*L+[0],bounds=Bounds(0,[1]*L+[np.inf]),constraints=LinearConstraint(A,lo,hi),limit=limit,nodes=nodes)
        if res.x is None:raise RuntimeError(str(res))
        sel=dict.fromkeys(self.jobs)
        for k,(i,j) in keys.items():
            if res.x[k]>.5:sel[i]=j
        stats=dict(status='optimal' if res.success else 'limit',nodes=res.mip_node_count,
                   seconds=time.perf_counter()-t0,gap=res.mip_gap,objective=res.fun)
        # Project the solver's near-integer vector to the returned schedule.
        # Recompute the continuous peak at its minimum. Never certify a
        # mismatched objective as optimal, even at small numerical tolerances.
        value=self.verify(strategy,sel)
        if abs(value-res.fun)>1e-6:
            stats.update(status="mismatch",raw_objective=res.fun,objective=value,
                         raw_peak=res.x[L],integrality_error=max(abs(res.x[:L]-np.rint(res.x[:L]))),
                         raw_status=res.status,dual_bound=res.mip_dual_bound)
        self.verify(strategy,sel,value)
        return sel,stats

    def cbc(self):
        import pulp as lp
        p=lp.LpProblem('alternative',lp.LpMinimize)
        x={k:lp.LpVariable(f'x{n}',cat='Binary') for n,k in enumerate(self.dur)}
        u={i:lp.LpVariable(f'u{n}',cat='Binary') for n,i in enumerate(self.jobs)}
        L=lp.LpVariable('peak',lowBound=0)
        p+=lp.lpSum(self.c[k]*v for k,v in x.items())+self.P*lp.lpSum(u.values())+self.mu*L
        for i in self.jobs:p+=u[i]+lp.lpSum(v for k,v in x.items() if k[0]==i)==1
        for j,c in self.cap.items():
            p+=lp.lpSum(self.dur[k]*v for k,v in x.items() if k[1]==j)<=c
            p+=lp.lpSum(self.d[k]*v for k,v in x.items() if k[1]==j)<=c*L
        p.solve(lp.PULP_CBC_CMD(msg=False,timeLimit=60,gapRel=0,threads=0,options=['randomSeed 42']))
        sel=dict.fromkeys(self.jobs)
        for (i,j),v in x.items():
            if v.value()>.5:sel[i]=j
        return p.sol_status,self.verify('CL4',sel)

