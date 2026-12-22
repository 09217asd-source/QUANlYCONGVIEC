"""Supplementary checks for NC3 and NC4, always read original runs without overwriting them."""
import argparse, json, datetime, subprocess
from pathlib import Path
import pandas as pd
from sklearn.ensemble import RandomForestRegressor
from .toi_uu import gap_hours_late

BASE=Path('thuc_nghiem')

def run(root):
    out=root/'EXP-19'
    out.mkdir(exist_ok=True,parents=True)
    example=json.loads((BASE/'VD-THUAT-TOAN/ket_qua.json').read_text('utf8'))
    # Choose a demonstrative seed and job with distinct integer leaves. No inference.
    rf=RandomForestRegressor(n_estimators=3,max_depth=2,random_state=49).fit(example['X'],example['hours'])
    target=[example['X'][2]]
    trees=[float(t.predict(target)[0]) for t in rf.estimators_]
    forecast=float(rf.predict(target)[0])
    assert len(set(trees))==3 and sum(trees)/len(trees)==forecast
    (out/'rung.json').write_text(json.dumps(dict(job=3,target=target[0],seed=49,trees=trees,forecast=forecast),indent=2),'utf8')
    gap=[];scaling=[]
    for v in (1,2):
        a=pd.read_csv(BASE/f'EXP-0{v+4}/per_batch.csv')
        ref=a[a.strategy=='S5'].set_index(['seed','batch'])
        assert len(ref)==130 and len(a)==650 and ref.index.is_unique
        t=a.join(ref[['hours','late']],on=['seed','batch'],rsuffix='_cl5')
        t['gap_hours_late']=gap_hours_late(t.hours,t.late,t.hours_cl5,t.late_cl5,8.)
        assert t.gap_hours_late.notna().all()
        gap.append(t.assign(variant=v)[['variant','seed','batch','strategy','gap','gap_hours_late']])
        s=pd.read_csv(BASE/f'EXP-0{v+6}/du_doan.csv',usecols=['scenario','seed','strategy','status','seconds','mip_gap','hours','late','person','job'])
        s=s[(s.strategy=='S4') & s.scenario.str.startswith('N')]
        assert not s.duplicated(['scenario','seed','job']).any()
        for (sc,seed),g in s.groupby(['scenario','seed']):
            assert len(g)==int(sc.split('_K')[1])
            assert g[['status','seconds','mip_gap']].nunique(dropna=False).max()==1
            r=g.iloc[0]
            scaling.append(dict(variant=v,scenario=sc,seed=seed,status=r.status,seconds=r.seconds,mip_gap=r.mip_gap,mip_gap_pct=100*r.mip_gap,hours=g.hours.sum(),late=g.late.sum(),unassigned=int((g.person=='NONE').sum())))
    gaps=pd.concat(gap)
    gaps.to_csv(out/'gap.csv',index=False)
    sc=pd.DataFrame(scaling)
    assert len(sc)==90
    sc.to_csv(out/'quy_mo.csv',index=False)
    print(sc[sc.scenario.isin(['N60_K200','N120_K500'])].to_string(index=False))
    print(gaps.groupby(['variant','strategy']).gap_hours_late.mean())
    (out/'cau_hinh.json').write_text(json.dumps(dict(source=['EXP-05','EXP-06','EXP-07','EXP-08'],late_cost=8,scale_time_limit=60,scale_node_limit=1),indent=2),'utf8')
    (out/'chi_so.json').write_text(json.dumps(dict(working_commit=subprocess.check_output(['git','rev-parse','HEAD']).decode().strip(),n_scale=len(sc),n_gap=len(gaps)),indent=2),'utf8')
    with (out/'nhat_ky.txt').open('a',encoding='utf8') as f:
        print(datetime.datetime.now().isoformat(),'Re-score archived runs without refitting. Solver status limit may be time or node limit. Missing MIP gap remains blank.',file=f)

if __name__=='__main__':
    p=argparse.ArgumentParser()
    p.add_argument('--out',type=Path,default=BASE)
    run(p.parse_args().out)
