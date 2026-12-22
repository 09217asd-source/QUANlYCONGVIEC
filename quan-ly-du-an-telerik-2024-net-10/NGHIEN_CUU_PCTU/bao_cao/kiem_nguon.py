from ghep_v3 import *
from refs_v3 import REFS
import fitz,zipfile
def check(path):
 d=Document(path)
 text='\n'.join(a.text for a in d.paragraphs)
 rows=csvread(manifest)
 assert [r['id'] for r in rows]==ids
 assert set(re.findall(r'\(([34]\.\d+)\)',text))==set(ids)
 for i,s in enumerate(REFS,1):assert f'[{i}] {s}' in text,i
 with zipfile.ZipFile(path) as z:
  hashes={hashlib.sha256(z.read(f)).hexdigest() for f in z.namelist() if f.startswith('word/media/')}
 for r in rows:
  assert r['type'] in ['a','b','b+c','c']
  assert r['mapping'] and r['time']
  for n in filter(None,r['refs'].split(',')):assert 0<int(n)<=len(REFS)
  for k in ('','code_','extra_','credit_'):
   if k and not r.get(k+'view'):continue
   for x in ['view','zoom']:
    f=D/r[k+x];assert hashlib.sha256(f.read_bytes()).hexdigest() in hashes,f
   if r[k+'url'] or (not k and r['type']!='c'):
    assert r[k+'url'].startswith('https://') and r[k+'heading'] and r[k+'time']
    assert hashlib.sha256((D/r[k+'html']).read_bytes()).hexdigest()==r[k+'sha256'],r['id']
 pdf=fitz.open(path.with_suffix('.pdf'))
 assert all(len(p.get_text())>100 for p in pdf)
 print(path.name,len(pdf),'trang, 23 công thức, ảnh nhúng và HTML khớp')
if __name__=='__main__':
 for path in (report,script):check(path)

