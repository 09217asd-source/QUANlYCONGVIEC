from pathlib import Path
import json,pandas as pd,numpy as np

def kiem_tra_chia_tap(df,subsets):
    seen=set()
    high=-np.inf
    for g in subsets:
        assert len(g)>0 and g.job.is_unique
        assert g.batch.min()>high and not seen.intersection(g.job)
        seen.update(g.job)
        high=g.batch.max()
    assert len(seen)==len(df)

def kiem_nhat_ky(exp):
    text=(Path('thuc_nghiem')/exp/'nhat_ky.txt').read_text('utf-8-sig')
    assert text.count('TEST_ONCE')==1


