"""Independent schedule verifier. No imports from scheduling or experiment modules."""
from collections import Counter, defaultdict
from math import fsum, isfinite

def check(jobs, capacities, costs, durations, selected, penalty, mu, objective=None, load_hours=None):
    """All maps use valid pairs only. selected is an iterable of (job, person or None)."""
    jobs=list(jobs)
    rows=list(selected)
    if not jobs or len(set(jobs))!=len(jobs) or Counter(j for j,p in rows)!=Counter(jobs):
        raise ValueError("Missing, duplicate or unknown job")
    if not isfinite(penalty) or penalty<=0 or not isfinite(mu) or mu<0:
        raise ValueError("Invalid weights")
    if any(not isfinite(c) or c<0 for c in capacities.values()):
        raise ValueError("Invalid capacity")
    loads=durations if load_hours is None else load_hours
    used=defaultdict(list)
    burden=defaultdict(list)
    loss=[]
    for job,person in rows:
        if person is None:
            loss.append(penalty)
            continue
        key=job,person
        if capacities.get(person,0)<=0 or any(key not in a for a in (costs,durations,loads)):
            raise ValueError("Ineligible pair")
        if any(not isfinite(a[key]) or a[key]<0 for a in (costs,durations,loads)):
            raise ValueError("Invalid cost, load or duration")
        used[person].append(durations[key])
        burden[person].append(loads[key])
        loss.append(costs[key])
    if any(fsum(h)>capacities[j]+1e-6 for j,h in used.items()):
        raise ValueError("Capacity exceeded")
    peak=max((fsum(h)/capacities[j] for j,h in burden.items()),default=0.)
    value=fsum(loss)+mu*peak
    if objective is not None and (not isfinite(objective) or abs(value-objective)>1e-6):
        raise ValueError("Objective mismatch")
    return value

def test_independent():
    import pytest
    d={(1,'a'):2,(2,'a'):3,(2,'b'):4}
    def run(rows,score=None):
        return check([1,2],{'a':4,'b':8},d,d,rows,100,10,score)
    assert run([(1,'a'),(2,'b')],11)==11
    assert run([(1,None),(2,'a')])==110.5
    assert run([(1,None),(2,None)])==200
    for bad in [[(1,'a')],[(1,'a'),(1,'a')],[(1,'b'),(2,'a')],[(1,'a'),(2,'a')],[(3,None),(2,None)]]:
        with pytest.raises(ValueError):run(bad)
    with pytest.raises(ValueError):run([(1,'a'),(2,'b')],12)
    with pytest.raises(ValueError):run([(1,'a'),(2,'b')],float('nan'))
