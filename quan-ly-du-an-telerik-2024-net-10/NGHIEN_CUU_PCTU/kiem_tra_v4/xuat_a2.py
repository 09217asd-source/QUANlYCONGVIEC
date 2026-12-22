from pathlib import Path
import pandas as pd,json,shutil
p=Path('kiem_tra_v4/data')
p.mkdir(exist_ok=True)
t=Path('so_lieu/bang')
for i in range(15,24):
    name=f'BANG-{i}'
    if i>19:
        d=pd.DataFrame([['Chưa làm','P0 chưa đạt điều kiện tái lập']],columns=['status','reason'])
        d.to_csv(p/(name+'.csv'),index=False)
    else:
        shutil.copyfile(t/(name+'.csv'),p/(name+'.csv'))
        d=pd.read_csv(p/(name+'.csv'),float_precision='round_trip')
    for c in d.select_dtypes('float'):
        n=4 if c in ('p','p_holm') else 3
        d[c]=d[c].map(lambda v:f'{v:.{n}f}' if pd.notna(v) else '')
    d.to_csv(p/(name+'_hien_thi.csv'),index=False)
d=pd.read_csv('thuc_nghiem/EXP-23/theo_dot.csv')
g=d.query("model=='p50'").groupby(['strategy','scenario','world'])[['hours','late','overloaded','unassigned']].mean()
a=pd.concat([(g.loc['CL4']-g.loc[c]).assign(before=c) for c in ('CL3','CL8+')]).reset_index()
a.insert(2,'before',a.pop('before'))
a.to_csv(p/'the_gioi_so_sanh.csv',index=False)
a=pd.read_csv('kiem_tra_v4/KC-V4-23/diff.csv').query("field!='person'")
m=(a.official.astype(str).pipe(pd.to_numeric,errors='coerce')-pd.to_numeric(a.replay,errors='coerce')).abs().groupby(a.field).max()
print(m)
q={'n_world':60,'n_world_scenario':20,'schedules':len(d),'assignments':len(d)*24,'cbc':d.cbc_diff.count(),'max_cbc':d.cbc_diff.max(),'max_gap':d.gap.max(),'max_bound':d.bound.max(),'max_P':d.penalty.max(),'min_margin':(d.penalty-d.bound).min(),'retry':57,'limit_retry':46,'changed_person':98,'diff':284,'seed':42,'bootstrap':100000,'holm':60,'same':18,'pytest':24,'threshold':0.9,'alpha':0.05,'matches_22':182,'T':26,'jobs':1248,'pairs':9216,'numeric_tolerance':1e-6,'limit_seconds':60,'node_cap':100}
q.update(d.status.value_counts().to_dict())
q.update({'max_diff_'+k:v for k,v in m.items()})
for k,obj in json.loads(Path('kiem_tra_v4/KC-V4-22/sip.json').read_text(encoding="utf-8-sig")).items():
    for l,v in obj.items():
        for i,x in enumerate(v if isinstance(v,list) else [v]):q[f'{k}_{l}_{i}']=x
pd.DataFrame(q.items(),columns=['metric','value']).to_csv(p/'doi_chieu.csv',index=False)
print(q)

