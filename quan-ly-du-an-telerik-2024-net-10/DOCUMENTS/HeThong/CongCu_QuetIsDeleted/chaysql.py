import sys,re,hashlib
from q import *
def lo(p): return [x for x in re.split(r'^\s*GO\s*$',open(p,encoding='utf-8-sig').read(),flags=re.M|re.I) if x.strip()]
def md5(c,ns):
    o={}
    for n in ns:
        c.execute("select definition from sys.sql_modules where object_id=object_id(%s)",('dbo.'+n,)); s=c.fetchone()[0]
        s=re.sub(r"\bCREATE(\s+OR\s+ALTER)?\s+(PROCEDURE|PROC|FUNCTION)\b","CREATE X",s,count=1,flags=re.I).replace('\r\n','\n').strip(); o[n]=hashlib.md5(s.encode()).hexdigest()[:8]
    return o
def chay(c,p):
    for x in lo(p): c.execute(x)
