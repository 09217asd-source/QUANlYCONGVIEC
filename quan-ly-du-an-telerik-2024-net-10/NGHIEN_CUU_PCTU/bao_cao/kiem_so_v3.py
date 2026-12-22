from ghep_v3 import *
def check(path):
 d=Document(path)
 actual=[tuple(c.text for c in row.cells) for t in d.tables for row in t.rows]
 temp=Document();results(temp)
 expected=[tuple(c.text for c in row.cells) for t in temp.tables for row in t.rows]
 errors=[r for r in expected if r not in actual]
 for k in (3,4,6,13,14):
  assert src(k)
  if not any(f'BANG-{k:02}' in p.text for p in d.paragraphs):errors.append(k)
 print(path.name,len(expected),'dòng bảng từ CSV, lỗi',errors)
 return bool(errors)

