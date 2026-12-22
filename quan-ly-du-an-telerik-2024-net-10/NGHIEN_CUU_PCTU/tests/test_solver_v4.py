"""Validate real v4 implementation on a tiny problem with endogenous slowdown."""
from itertools import product
from pathlib import Path
import pandas as pd
import numpy as np
import pytest
from src_nc.v4_run import STRATS
from src_nc.v4_solver import Problem

def mini(cap=8):
    return pd.DataFrame([dict(job=i,person=j,capacity=cap,true_cap=cap,days=1,eligible=True,
        raw=h,slow=round(1.1*h,3),p50=h,estimate=h,ridge=h,prob=.1,rank=.9,
        load=0,lost=0,change=0) for i,hs in enumerate([(3,5),(3,4),(5,4),(2,2)]) for j,h in enumerate(hs)])

@pytest.mark.parametrize('strategy',STRATS)
def test_real_solver(strategy):
    p=Problem(mini())
    if strategy.startswith(('CL4','CL5')):
        scores=[]
        for x in product([0,1,None],repeat=4):
            try:scores.append(p.verify(strategy,dict(enumerate(x))))
            except ValueError:continue
        sel,stats=p.milp(strategy)
        assert abs(min(scores)-stats['objective'])<1e-6
        assert p.verify(strategy,sel)==pytest.approx(stats['objective'])
    else:
        p.verify(strategy,p.greedy(strategy))

def test_permutation_penalty_monotone():
    missing=[]
    for c in (5,6,7,8,9):
        p=Problem(mini(c))
        a,stats=p.milp('CL4')
        assert p.P>p.bound
        assert a==Problem(mini(c).iloc[::-1]).milp('CL4')[0]
        missing.append(list(a.values()).count(None))
    assert missing==sorted(missing,reverse=True) and missing[-1]==0

def test_cbc():
    p=Problem(mini())
    status,score=p.cbc()
    assert status==1 and abs(score-p.milp('CL4')[1]['objective'])<=1e-6

