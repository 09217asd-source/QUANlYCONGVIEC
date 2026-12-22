from q import *
import json
cols=json.load(open('prod_col.json'))
k=ket(PROD);c=k.cursor()
c.execute("select 'dbo.'+t.name,sum(p.rows) from sys.tables t join sys.partitions p on p.object_id=t.object_id and p.index_id in(0,1) group by t.name");pr=dict(c.fetchall())
c.execute("select 'dbo.'+name from sys.views");v={x[0] for x in c.fetchall()}
out={}
for t,cs in cols.items():
    m=[x for x in cs if x[0].lower()=='isdeleted']
    if not m or '_bk' in t.lower(): continue
    sch,n=t.split('.',1)
    c.execute(f"select count(*),sum(case when IsDeleted=1 then 1 else 0 end),sum(case when IsDeleted is null then 1 else 0 end) from [{sch}].[{n}] with(nolock)")
    a=c.fetchone();out[t]=dict(tong=a[0],xoa=a[1] or 0,null=a[2] or 0,kieu=m[0][1],nullable=m[0][2],part=pr.get(t),view=t in v)
json.dump(out,open('stat.json','w'),indent=0)
print(len(out),'view',[t for t in out if out[t]['view']])
print('co dong xoa',sum(1 for x in out.values() if x['xoa']),'nullable',[(t,x) for t,x in out.items() if x['nullable']])
print('RLS che',[(t,x['tong'],x['part']) for t,x in out.items() if not x['view'] and x['tong']!=x['part']][:20])
for t,x in sorted(out.items(),key=lambda z:-z[1]['xoa']):
    if x['xoa']: print(t[4:],x['tong'],x['xoa'],end=' | ')
print()
print('khac ten',[(t,[q[0] for q in cs if q[0].lower() in('isdelete','daxoa','deleted','is_deleted','deletedat','isxoa')]) for t,cs in cols.items() if any(q[0].lower() in('isdelete','daxoa','deleted','is_deleted','deletedat','isxoa') for q in cs)])
k.rollback()
