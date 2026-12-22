from docx import Document
import re,hashlib,zipfile,fitz
from pathlib import Path
d=Path(__file__).resolve().parent
f=d/'BAO_CAO_KIEM_TRA_V4.docx'
doc=Document(f)
hs=[p.text for p in doc.paragraphs if p.style.name.startswith('Heading')]
assert all(any(x.startswith(k) for x in hs) for k in [str(i)+'. ' for i in range(7)]+['Phụ lục '+i+' ' for i in 'ABC'])
assert [r.cells[0].text for r in doc.tables[1].rows[1:]]==[f'{i}.{j}' for i,m in [(2,6),(3,10)] for j in range(1,m+1)]
assert not doc.inline_shapes and not any('word/media/' in x for x in zipfile.ZipFile(f).namelist())
with zipfile.ZipFile(d/'PHU_LUC_SO_LIEU_V4.zip') as z:
 rows=doc.tables[0].rows[1:]
 assert len(rows)==len(z.namelist())
 for r in rows:
  name,digest=[c.text for c in r.cells]
  assert hashlib.sha256(z.read(name)).hexdigest()==digest
for t in doc.tables:
 for tr in t.rows:
  for c in tr.cells:assert not re.search(r'(?<!\w)\d{1,3}\.\d{3}(?!\w)',c.text),c.text
pdf=fitz.open(f.with_suffix('.pdf'))
assert '0. Tóm' in pdf[1].get_text()
assert all(len(p.get_text())>180 and all(x[0]>15 and x[2]<p.rect.width-15 for x in p.get_text('words')) for p in pdf)
print('OK',len(rows),'SHA',len(doc.tables),'tables',len(pdf),'pages')
from PIL import Image
im=Image.new('RGB',(1200,350*((len(pdf)+4)//5)),'#ccc')
for i,p in enumerate(pdf):
 pix=p.get_pixmap(matrix=fitz.Matrix(.397,.397))
 im.paste(Image.frombytes('RGB',(pix.width,pix.height),pix.samples),(240*(i%5),350*(i//5)))
im.save(d/'pages.jpg')
