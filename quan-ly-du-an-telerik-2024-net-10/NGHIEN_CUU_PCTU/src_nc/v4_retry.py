"""Supplemental rerun on the union of timeout cases. Never edit the main run."""
from .v4_run import *

def replay(src,main,other,out):
    keys=['scenario','world','batch','model','strategy']
    def limited(root):
        x=pd.read_csv(root/'theo_dot.csv')
        return x.loc[x.status.isin(['limit','mismatch']),keys]
    cases=pd.concat([limited(main),limited(other)]).drop_duplicates().sort_values(keys)
    out.mkdir(parents=True,exist_ok=False)
    cases.to_csv(out/'cases.csv',index=False)
    records=[]
    for (s,w),rows in cases.groupby(['scenario','world']):
        data=pd.read_csv(src/f'{s}{w:02}'/'pairs.csv.gz',float_precision='round_trip')
        for k in rows.to_dict('records'):
            p=Problem(data[data.batch==k['batch']],k['model'])
            sel,stats=p.milp(k['strategy'],nodes=100)
            records.append(dict(**k,**stats,**evaluate(p,k['strategy'],sel),schedule=repr(sorted(sel.items()))))
    pd.DataFrame(records).to_csv(out/'retry.csv',index=False)
    manifest(out)
if __name__=='__main__':
    import sys
    replay(*(Path(a) for a in sys.argv[1:]))
