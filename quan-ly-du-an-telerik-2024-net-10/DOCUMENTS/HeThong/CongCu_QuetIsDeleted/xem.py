import json,sys,re
r=json.load(open('prod_ra.json'))['ra'];st=json.load(open('stat.json'));S={k[4:].lower():v for k,v in st.items()}
def co(x): return S.get(x['bang'].lower(),{}).get('xoa',0)>0
def loc(f): return [x for x in r if not x['loc'] and co(x) and f(x)]
def inr(xs,m=330):
    for x in xs:
        d=re.sub(r'--[^\n]*','',x['doan']);d=re.sub(r'\s+',' ',d)
        i=d.upper().find(x['bang'].upper()); 
        if len(d)>m: d=d[:90]+' … '+d[max(90,i-60):i+m-150]
        print(f"• {x['ten'][4:]}:{x['dongBang']} [{x['bang']} {x['alias']}{' L' if x['outer'] else ''}] {d} || W: {re.sub(chr(92)+'s+',' ',x['where'])[:200]}")
g=loc(lambda x: not x['khoaId'] and not x['whereId'] and not x['sel'] and x['kieu']=='SELECT')
