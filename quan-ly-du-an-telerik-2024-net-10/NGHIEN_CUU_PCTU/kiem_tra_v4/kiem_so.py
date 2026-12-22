"""Check displayed numeric values in the Word body, headers, footers and tables."""
import csv, re, sys, math
from pathlib import Path
from zipfile import ZipFile
from xml.etree import ElementTree as ET
base=Path(__file__).resolve().parent
doc=Path(sys.argv[1]) if len(sys.argv)>1 else base/'BAO_CAO_KIEM_TRA_V4.docx'
ns='{http://schemas.openxmlformats.org/wordprocessingml/2006/main}'
pattern=re.compile(r'(?<![\w.])[-−+]?\d+(?:[.,]\d+)?(?:[Ee][-+]?\d+)?%?(?!\w)')
def parse(t):
    return float(t.replace(',','.').replace('−','-').rstrip('%'))/(100 if t.endswith('%') else 1)
def lines():
    with ZipFile(doc) as z:
        for name in z.namelist():
            if not re.match(r'word/(document|header\d+|footer\d+|footnotes|endnotes).xml$',name):continue
            for node in ET.fromstring(z.read(name)).iter(ns+'p'):
                yield ''.join(i.text or '' for i in node.iter(ns+'t'))
seen=set()
for src in (base/'data').glob('*.csv'):
    with src.open(encoding='utf-8-sig',newline='') as fh:
        for row in csv.reader(fh):
            for val in row:
                try:v=float(val)
                except ValueError:continue
                if math.isfinite(v):seen.add(v)
for t in pattern.findall((base/'data'/'pytest.txt').read_text(encoding='utf-8-sig')):seen.add(parse(t))
import bisect
values=sorted(seen)
missing=[];count=0
for line in lines():
    if re.match(r'^\s*\d+\s{2,}',line):line=line.replace(',',' ')
    for m in pattern.finditer(re.sub(r"\b[a-fA-F0-9]{7,64}\b","",line)):
        t=m.group()
        if not math.isfinite(parse(t)):continue
        v=parse(t)
        idx=bisect.bisect_left(values,v)
        candidates=values[max(0,idx-1):idx+1]
        fmt=t.strip('%').lower().replace(',','.')
        dec=len(fmt.split('e')[0].partition('.')[2])
        power=int(fmt.partition('e')[2] or 0)
        tol=.50000001*10**(power-dec)/(100 if t.endswith('%') else 1) if dec or 'e' in fmt else 1e-10
        count+=1
        if not any(abs(v-x)<=tol for x in candidates):
            missing.append([t,line])
with (base/'kiem_so_loi.csv').open('w',encoding='utf-8-sig',newline='') as f:
    csv.writer(f).writerows([['number','context']]+missing)
print('Số đã dò',count,'Không khớp',len(missing))
for e in missing[:15]:print(*e)
sys.exit(1 if missing or not count else 0)

