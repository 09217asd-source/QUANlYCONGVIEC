import ghep_v3 as g, bien_tap as bt,reference_v2,sys,re
from pathlib import Path
target=g.D/'KICH_BAN_VIDEO_PCTU_v3.docx'
def build():
 old=g.prepare
 def prepare():
  sc=old()
  bt.edit(sc)
  return sc
 g.prepare=prepare
 g.script=target
 bib=g.bib
 def finish(d):
  bib(d)
  if hasattr(bt,'finish'):bt.finish(d)
 g.bib=finish
 g.makevideo()
def verify():
 import kiem_so_v3,kiem_nguon,kiem_kich_ban,fitz
 assert not kiem_so_v3.check(target)
 kiem_nguon.check(target)
 kiem_kich_ban.scenes=g.video.scenes
 assert not kiem_kich_ban.check(target)
 pdf=fitz.open(target.with_suffix('.pdf'))
 assert all('Lời đọc' in pdf[i].get_text() and 'Nguồn' in pdf[i].get_text() for i in range(2,22))
 print(len(pdf),'trang, 20 cảnh đủ lời và nguồn')
if __name__=='__main__':
 build()
 if 'pdf' in sys.argv:
  g.export(target)
  verify()

