from pathlib import Path
from docx import Document
from PIL import Image
import fitz, re
root=Path(__file__).resolve().parent
d=Document(root/'BAO_CAO_NHAN_SU_MOI.docx')
pdf=fitz.open(root/'BAO_CAO_NHAN_SU_MOI.pdf')
print(len(d.tables),len(pdf))
for table in d.tables:
 for row in table.rows[1:]:
  for cell in row.cells:
   if re.search(r'(?<![\w.])\d+\.\d+',cell.text):print('CHECK',cell.text)
assert len(d.tables[0].rows)==6
assert len(d.tables[1].rows)==8
assert 'Q5' in pdf[0].get_text()
im=Image.new('RGB',(1250,364*((len(pdf)+4)//5)),'#ccc')
for i,p in enumerate(pdf):
 s=p.get_text()
 print(i+1,len(s),s[:44],s[-64:])
 assert all(x[0]>15 and x[2]<p.rect.width-15 for x in p.get_text('words'))
 pix=p.get_pixmap(matrix=fitz.Matrix(.41,.41))
 im.paste(Image.frombytes('RGB',(pix.width,pix.height),pix.samples),(250*(i%5),364*(i//5)))
im.save(root/'kiem_nsm.jpg',quality=90)
