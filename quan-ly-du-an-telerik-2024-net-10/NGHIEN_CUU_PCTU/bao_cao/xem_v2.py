from pathlib import Path
import win32com.client,fitz,pywintypes
from PIL import Image
f=Path(__file__).resolve().parent/'KICH_BAN_VIDEO_PCTU_v2.docx'
app=win32com.client.DispatchEx('Word.Application')
app.Visible=False
try:
 doc=app.Documents.Open(str(f),ReadOnly=True)
 doc.ExportAsFixedFormat(str(f.with_suffix('.pdf')),17)
 doc.Close(False)
finally:
 try:app.Quit()
 except (AttributeError,pywintypes.com_error):pass
pdf=fitz.open(f.with_suffix('.pdf'))
canvas=Image.new('RGB',(960,177*((len(pdf)+7)//8)),'#cccccc')
for i,p in enumerate(pdf):
 pix=p.get_pixmap(matrix=fitz.Matrix(.195,.195))
 canvas.paste(Image.frombytes('RGB',(pix.width,pix.height),pix.samples),(i%8*120,i//8*177))
 print(i+1,len(p.get_text()),p.get_text().splitlines()[1][:30] if len(p.get_text().splitlines())>1 else '-')
canvas.save(f.with_name('preview_v2.jpg'))

