from q import *
import json,sys,hashlib
for db,f in((PROD,'prod'),(DEV,'dev')):
    k=ket(db);c=k.cursor()
    c.execute("select s.name+'.'+o.name,rtrim(o.type),m.definition from sys.sql_modules m join sys.objects o on o.object_id=m.object_id join sys.schemas s on s.schema_id=o.schema_id")
    d={r[0]:{'t':r[1],'d':r[2]} for r in c.fetchall()}
    c.execute("""select s.name+'.'+t.name,c.name,ty.name,c.is_nullable,c.is_computed from sys.columns c join sys.objects t on t.object_id=c.object_id and t.type in('U','V') join sys.schemas s on s.schema_id=t.schema_id join sys.types ty on ty.user_type_id=c.user_type_id order by t.name,c.column_id""")
    cols={}
    for t,n,ty,nu,cp in c.fetchall(): cols.setdefault(t,[]).append([n,ty,bool(nu)])
    json.dump(d,open(f'{f}_mod.json','w'),ensure_ascii=False);json.dump(cols,open(f'{f}_col.json','w'),ensure_ascii=False)
    print(db,len(d),len(cols),sum(len(x['d'] or '') for x in d.values()))
    k.rollback()
