"""Ảnh chụp đoạn mã Git của PCTU, không tải mã hoặc dữ liệu lên mạng."""
from pathlib import Path
from datetime import datetime
from html import escape
from hashlib import sha256
import subprocess,csv
from playwright.sync_api import sync_playwright
from pygments import highlight
from pygments.lexers.python import PythonLexer
from pygments.formatters import HtmlFormatter
from PIL import Image
D=Path(__file__).resolve().parent
T='src_nc/toi_uu.py'
S='src_nc/tap_S.py'
A='src_nc/dac_trung.py'
M='bao_cao/nguon/04_phuong_phap.md'
spec=[
('3.2',S,[(36,42)],'Số ngày cần để hoàn thành','duration là số ngày D, hours là giờ t, load là tải tồn B. Nếu D vượt days thì trễ.'),
('4.3',T,[(29,31),(53,57)],'Điều kiện nhận việc và giới hạn tải','eligible lọc cặp, cap là công suất. Biến cuối biểu diễn L. Chỉ thêm ràng buộc đỉnh tải khi μ khác 0.'),
('4.4',T,[(41,49),(62,63)],'Điểm của lịch','Khi oracle tắt, loss cộng giờ dự báo và phạt trễ. penalty phạt bỏ việc, mu là hệ số của biến tải cuối cùng.'),
('4.8',M,[(57,58)],'Phân rã kỳ vọng điểm Brier','Nhóm tự suy ra tại mục 4.10.2 bằng cách xét hai giá trị nhãn. q là tỷ lệ trễ, p là dự báo hằng.'),
('4.9','src_nc/lam_sach.py',[(30,31)],'Nhãn trễ theo ngày','Ngày hoàn thành end sau ngày hạn due mới được gắn nhãn late bằng 1.'),
('4.10',A,[(4,11),(19,21)],'Lịch sử người nhận trước lúc giao','ontime là tỷ lệ đúng hạn, ratio là trung vị tỷ số giờ. load cộng dự toán đang mở ngoài mô phỏng.'),
('4.18',T,[(19,20),(71,78)],'Giao lần lượt','rank là điểm đúng hạn riêng. Duyệt theo đầu vào, lọc giờ còn trống rồi chọn điểm cao nhất ở nhánh CL3.'),
('4.20',S,[(30,42)],'Sinh giờ thực và nhãn trễ','base là mức nền a. Mô phỏng B bổ sung tương tác và tăng sigma theo độ khó. Giờ được làm tròn trước khi tính ngày.'),
('4.21',T,[(35,35),(41,44),(53,57)],'Lịch biết trước kết quả','oracle dùng giờ và nhãn thực để tính điểm, dùng giờ thực cho tải phạt. Ràng buộc công suất vẫn dùng pred_hours.'),
('4.23',T,[(92,97),(118,120)],'Khoảng cách theo điểm toàn lịch','objective là điểm chấm trên kết quả thực. So với lịch biết trước CL5 trong cùng đợt rồi nhân 100.')]
fmt=HtmlFormatter(nowrap=True,style='friendly')
css=fmt.get_style_defs('.code')+"""
body{margin:0;background:#f2f6fa;color:#15354b;font:24px Arial}
header{background:#15354b;color:white;padding:24px 52px;font-weight:600;display:flex;justify-content:space-between}
main{margin:34px 54px}h1{font-size:38px;margin:8px 0 14px}
section{background:white;padding:20px 23px;outline:4px solid #E00000;outline-offset:6px}
article{padding:22px 13px;margin:15px 0 2px}
.line{display:flex;padding:2px 0}
.no{width:64px;flex:none;text-align:right;margin-right:17px;padding-right:16px;color:#586e81;border-right:2px solid #d4dfe6;font:21px Consolas}
.code{font:23px/1.34 Consolas;white-space:pre-wrap;overflow-wrap:anywhere;flex:1;min-width:0}
.proof .code{font:29px/1.45 'Cambria Math',Arial}
.code .c1{color:#006a60;font-weight:bold;font-style:normal}
hr{border:0;border-top:2px dashed #c1cdda;margin:10px 0}
footer{font:24px/1.35 Arial;color:#244b63}
"""
def build(page,entry):
 id,path,region,title,note=entry
 commit='fe59e05' if path!=M else '82e1ca2'
 raw=subprocess.check_output(['git','show',commit+':'+path],cwd=D.parent)
 lines=raw.decode('utf-8-sig').splitlines()
 parts=[]
 for start,end in region:
  excerpt=lines[start-1:end]
  assert len(excerpt)==end-start+1
  pad=min(len(s)-len(s.lstrip()) for s in excerpt if s.strip())
  snippet=[]
  for num,line in enumerate(excerpt,start):
   code=escape(line) if path==M else highlight(line[pad:],PythonLexer(),fmt).rstrip()
   snippet.append(f'<div class="line"><div class="no">{num}</div><div class="code">{code}</div></div>')
  parts.append(''.join(snippet))
 assert path==M or any('# CT-'+id in l for a,b in region for l in lines[a-1:b])
 ref=path+' · dòng '+', '.join(str(a) if a==b else f'{a}–{b}' for a,b in region)+' · commit '+commit
 now=datetime.now().astimezone()
 dt=now.isoformat(timespec='seconds')
 data=f'''<!doctype html><meta charset="utf-8"><style>{css}</style>
 <body class="{'proof' if path==M else 'python'}"><header><span>PCTU　/　Thiết kế của nghiên cứu này</span><span>{dt}</span></header>
 <main><h1>({id})　{escape(title)}</h1><div>{ref}</div>
 <article><section>{'<hr>'.join(parts)}</section></article>
 <footer>{escape(note)}</footer></main></body>'''
 page.set_content(data)
 page.evaluate('document.fonts.ready')
 for sz in range(25,15,-1):
  if path!=M:page.evaluate('(n)=>document.querySelectorAll(".code").forEach(x=>x.style.fontSize=n+"px")',sz)
  if page.locator('footer').bounding_box()['y']+page.locator('footer').bounding_box()['height']<=870:break
 else:raise ValueError(id)
 base=f'hinh/nguon_web/CT-{id}_code_{now:%Y%m%d}'
 view,zoom=(base+s+'.png' for s in ('_vung_nhin','_phong_to'))
 (D/view).parent.mkdir(parents=True,exist_ok=True)
 page.screenshot(path=D/view)
 page.locator('article').screenshot(path=D/zoom)
 print(id,sz,Image.open(D/zoom).size,ref)
 return [id,'c','',title,dt,sha256(raw).hexdigest(),'',view,zoom,note,ref,'']
if __name__=='__main__':
 with sync_playwright() as p:
  local=list((Path.home()/'AppData/Local/ms-playwright').glob('chromium_headless_shell-*/**/chrome-headless-shell.exe'))
  b=p.chromium.launch(**({'executable_path':str(local[-1])} if local else {'channel':'chrome'}))
  page=b.new_page(viewport={'width':1600,'height':900},device_scale_factor=1,offline=True)
  rows=[build(page,x) for x in spec]
  b.close()
 with (D/'code.csv').open('w',encoding='utf-8-sig',newline='') as f:
  w=csv.writer(f);w.writerow('id,type,url,heading,time,sha256,html,view,zoom,mapping,ref,wayback'.split(','));w.writerows(rows)
 board=Image.new('RGB',(1280,5*360),'#fff')
 for i,r in enumerate(rows):
  board.paste(Image.open(D/r[7]).resize((640,360)),(i%2*640,i//2*360))
 board.save(D/'preview_code.jpg',quality=93)

