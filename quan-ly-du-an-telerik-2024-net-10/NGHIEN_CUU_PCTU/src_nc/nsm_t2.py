"""Independent 26-week trajectories, fixed models and delayed history updates."""
from collections import Counter, defaultdict
from math import exp, log, fsum
from pathlib import Path

import numpy as np
import pandas as pd
from sklearn.ensemble import GradientBoostingRegressor
from .v4_data import model
from ._fit import prepare, features
from .v4_solver import Problem, states

BASE = ('CL2','CL3','CL6','CL7','CL8','CL8+','CL4','CL4R')


def hires(s,w,staff,count):
    """Nested draws for 1, 2 and 4 replacements. Remove old hidden effects."""
    if count == 0:
        return {}, {}
    off = 100 * 'ABC'.index(s) + w
    rng = np.random.default_rng(61000 + off)
    left = Counter(staff.values())
    mapping = {}
    for j in rng.permutation(sorted(staff)):
        if left[staff[j]] > 1:
            mapping[str(j)] = f'P{12+len(mapping)}'
            left[staff[j]] -= 1
        if len(mapping) == count:
            break
    assert min(left.values()) >= 1 and len(mapping) == count
    if s != 'C':
        return mapping,dict.fromkeys(mapping,1.)
    aux = np.random.default_rng(51000 + off)
    ids = aux.permutation(12)
    for _ in range(3):
        aux.permutation(12)
    old = dict(zip((f'P{j:02}' for j in ids),np.exp(.2 * aux.normal(size=12))))
    return mapping,{j:exp(.2 * rng.normal())/old[j] for j in mapping}


def potential(r,s,mult,rho):
    """Hidden quantities enter potential outcomes only, after feature construction."""
    u = min(r['experience'],20)/20
    c,m,lev,load = (r[n] for n in ('complexity','skill','level','load'))
    base = r['estimate']*.76 + .95*c + 3*(1-m) + .14*load - .7*lev - 1.2*u
    if s == 'B':
        base += c*c*(1-m)*.55 + load*(c>2)*.28 - 1.5*u*lev
    effect = 1 + (rho-1)*max(0,1-r['done']/10)
    raw = max(.001,round(max(.5,base)*mult*effect,3))
    return raw,round(raw*1.1,3) if s == 'C' else raw


def path(s,w,weeks,initial,predict,ratios,count=0,rho=1.2):
    """Send (schedule,detail) to resume at next week. No state shared across runs."""
    staff = {r['person']:r['block'] for r in weeks[27]}
    remap,speed = hires(s,w,staff,count)
    new = set(remap.values())
    history = defaultdict(list)
    for r in initial:
        if r['person'] not in remap:
            history[r['person']].append(r)
    queue = defaultdict(list)
    carry = []
    for batch,rows in weeks.items():
        t = rows[0]['start']
        current = {r['person']:r for r in rows}
        features = {}
        for old,emp in current.items():
            j = remap.get(old,old)
            completed = history[j]
            assert all(x['end'] < t for x in completed)
            ratios_j = [x['hours']/x['estimate'] for x in completed]
            debt = round(fsum(x['left'] for x in queue[j]),3)
            n = len(completed)
            features[j] = dict(person=j,level=1 if j in new else emp['level'],
                done=n,ontime=1-sum(x['late'] for x in completed)/n if n else .5,
                ratio=np.median(ratios_j) if n else 1.,
                rj=exp(fsum(map(log,ratios_j))/n) if n else 1.,
                rg=ratios.get(emp['block'],1.),backlog=emp['backlog']+len(queue[j]),
                load=emp['load']+debt,capacity=max(0.,round(emp['capacity']-debt,3)),
                true_cap=max(0.,round(emp['true_cap']-debt,3)),
                leave=emp['leave'],lost=emp['lost'],
                last_end=max((x['end'] for x in completed),default=None))
        exp_count = Counter((j,x['kind']) for j in features for x in history[j])
        original = carry+rows
        records = []
        for src in original:
            old = src['person']
            j = remap.get(old,old)
            r = dict(src)
            r.update(features[j],experience=exp_count[j,r['kind']],batch=batch,start=t,
                     days=src['days']-7*(batch-src['batch']))
            r['mult'] *= speed.get(old,1.)
            r['raw'],r['slow'] = potential(r,s,r['mult'],rho if j in new else 1.)
            records.append(r)
        frame = predict(pd.DataFrame.from_records(records))
        sel,detail = yield frame,new
        carry = [r for r in original if sel[r['job']] is None]
        assert len(carry) == 12*sum(j is None for j in sel.values())
        lookup = {(r['job'],r['person']):r for r in records}
        for i,j in sorted(sel.items()):
            if j is None:
                continue
            h,actual,late = detail[i,j]
            r = lookup[i,j]
            queue[j].append(dict(job=i,kind=r['kind'],estimate=r['estimate'],
                                 hours=actual,left=actual,late=late))
        for old,emp in current.items():
            j = remap.get(old,old)
            capacity = emp['true_cap']
            pending = []
            for task in queue[j]:
                used = min(capacity,task['left'])
                capacity = round(capacity-used,3)
                task['left'] = round(task['left']-used,3)
                if task['left'] > 0:
                    pending.append(task)
                else:
                    task['end'] = t+pd.Timedelta(days=5)
                    history[j].append(task)
            queue[j] = pending


def inputs(p,d):
    weeks = {b:g.to_dict('records') for b,g in p[p.batch>=27].groupby('batch')}
    assert list(weeks) == list(range(27,53))
    t = weeks[27][0]['start']
    initial = d[(d.batch<27)&(d.end<t)].to_dict('records')
    return weeks,initial,model(d)


def baseline(s,w,p,d,k,out):
    weeks,initial,predict = inputs(p,d)
    _,enc,(X,_,_),(y,_,_) = prepare(d,'hours')
    q80 = GradientBoostingRegressor(loss='quantile',alpha=.8,n_estimators=60,
             max_depth=2,random_state=42).fit(X,y)
    results,logs = [],[]
    for strategy in BASE:
        safe = strategy == 'CL4R'
        gen = path(s,w,weeks,initial,predict,{})
        frame,_ = next(gen)
        summary = Counter()
        streak = Counter()
        peak = longest = 0
        for b in weeks:
            if safe:
                frame['p80'] = np.maximum(.001,q80.predict(enc.transform(features(frame))))
            prob = Problem(frame,safe=safe)
            if strategy in ('CL4','CL4R'):
                sel,stats = prob.milp('CL4')
            else:
                sel,stats = prob.greedy(strategy),dict(status='greedy')
            value = prob.verify('CL4',sel)
            real = states(sel,prob.r)
            detail = {key:(prob.d[key],*outcome) for key,outcome in real.items()}
            top = set(frame.drop_duplicates('person').sort_values(['ontime','person'],
                ascending=[False,True]).person.head(3))
            work = Counter()
            rec = Counter()
            for i,j in sel.items():
                if j is None:
                    continue
                _,h,late = detail[i,j]
                work[j] += h
                rec.update(hours=h,late=late,jobs=1)
                if prob.r[i,j].complexity == 4:
                    rec.update(hard=1,hard_top3=int(j in top))
            for j,cap in prob.true.items():
                over = work[j]-cap
                peak = max(peak,over)
                streak[j] = streak[j]+1 if over>1e-6 else 0
                longest = max(longest,streak[j])
                rec['overloaded'] += int(over>1e-6)
            loads = [work[j]/max(.001,c) for j,c in prob.true.items()]
            rec['cv'] = float(np.std(loads)/np.mean(loads)) if sum(loads) else 0.
            skipped = sum(v is None for v in sel.values())
            rec['pending_weeks'] = skipped
            summary.update(rec)
            logs.append(dict(scenario=s,world=w,batch=b,strategy=strategy,
                pending=skipped,objective_check=value,**rec,**stats))
            try:
                frame,_ = gen.send((sel,detail))
            except StopIteration:
                assert b == 52
        assert summary['jobs']+skipped == 624
        summary['cv'] /= 26
        results.append(dict(scenario=s,world=w,strategy=strategy,unassigned=skipped,
            max_over=peak,longest=longest,share_top3=summary['hard_top3']/summary['hard']
            if summary['hard'] else np.nan,**summary))
    pd.DataFrame(logs).to_csv(out/'base_weeks.csv',index=False)
    pd.DataFrame(results).to_csv(out/'base.csv',index=False)


def make21(root,folder):
    data = pd.concat([pd.read_csv(Path(root)/f'{s}{w:02}'/'base.csv')
                      for s in 'ABC' for w in range(20)],ignore_index=True)
    assert len(data)==60*len(BASE)
    avg = data.groupby(['scenario','strategy'],as_index=False).mean(numeric_only=True)
    avg.drop(columns='world',inplace=True)
    for metric,limit in [('cv',.05),('max_over',1),('longest',1),('share_top3',.05)]:
        ref = avg[avg.strategy=='CL2'].set_index('scenario')[metric]
        avg['violation_'+metric] = avg[metric]-avg.scenario.map(ref)>limit
    avg.to_csv(Path(folder)/'BANG-21.csv',index=False)
    avg.to_csv(Path(folder)/'BANG-21_hien_thi.csv',index=False,float_format='%.3f',decimal=',')
    return avg



def variants(s):
    for strategy in ('CL3','CL8+','CL4'):
        for kl in ('KL0','KL1','KL3','KL4'):
            yield strategy,kl,'base',{}
    if s=='C':
        for key,values in [('k',[5,10,20]),('rho',[1,1.2,1.4]),
                           ('factor',[.7,.85,1]),('q',[0,20,50]),('count',[1,2,4])]:
            for value in values:
                yield 'CL8+','KL4',f'{key}={value}',{key:value}


def run(s,w,p,d,k,out):
    from .nsm import solve,groups,write
    weeks,initial,predict = inputs(p,d)
    train = d[d.split=='train']
    ratios = {b:groups(train,b,1)[0] for b in p.block.unique()}
    metrics,pairs,schedules,weekly,curve,history = [],[],[],[],[],[]
    for strategy,kl,variant,args in variants(s):
        gen = path(s,w,weeks,initial,predict,ratios,args.get('count',2),args.get('rho',1.2))
        frame,new = next(gen)
        order = Counter()
        for b in weeks:
            ix = len(metrics)
            m,sel,rows,detail = solve(frame,new,strategy,kl,args.get('k',k),
                variant=variant,factor=args.get('factor',.7),Q=args.get('q',20),t1=False)
            m.update(id=ix,scenario=s+'-NM',world=w,batch=b)
            metrics.append(m)
            for row in rows:
                row['id'] = ix
            pairs.extend(rows)
            assigned = defaultdict(list)
            for i,j in sorted(sel.items()):
                schedules.append(dict(id=ix,job=i,person='NONE' if j is None else j))
                if j is None:
                    continue
                h,actual,y = detail[i,j]
                order[j] += 1
                assigned[j].append((actual,y))
                curve.append(dict(id=ix,person=j,job=i,moi=int(j in new),error=abs(h-actual),
                                  ordinal=order[j],prediction=h,actual=actual))
            for r in frame.drop_duplicates('person').itertuples(index=False):
                j = r.person
                history.append(dict(id=ix,person=j,start=r.start,last_end=r.last_end,
                    n_truoc=r.done,backlog=r.backlog,load=r.load,capacity=r.capacity,
                    true_cap=r.true_cap,rg=r.rg,rj=r.rj))
                if j in new:
                    hours = fsum(h for h,y in assigned[j])
                    weekly.append(dict(id=ix,person=j,jobs=len(assigned[j]),hours=hours,
                        load=hours/max(.001,r.true_cap),late=sum(y for h,y in assigned[j])))
            try:
                frame,new = gen.send((sel,detail))
            except StopIteration:
                assert b == 52
        assert sum(order.values()) + m['unassigned'] == 624
    for name,items in [('pairs.csv.gz',pairs),('schedules.csv.gz',schedules),
                       ('curve.csv',curve),('weekly.csv',weekly),('history.csv.gz',history),
                       ('metrics.csv',metrics)]:
        write(items,out/name)

