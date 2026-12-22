"""Playwright, Chromium, scikit-learn 1.9. Save rendered HTML locally only."""
from pathlib import Path
from datetime import datetime
import csv,re,hashlib,importlib.metadata
from playwright.sync_api import sync_playwright
D=Path(__file__).resolve().parent
OUT=D/'hinh'/'nguon_web'
OUT.mkdir(exist_ok=True,parents=True)
version=importlib.metadata.version('scikit-learn')
assert version.startswith('1.9.')
sources=[
(5,'linear_model','regression','minw', 'w ↔ β, α giữ nguyên. Tách hệ số chặn không phạt. Dạng ước lượng Ridge gốc tương đương sau khi tâm hóa dữ liệu.'),
(14,'linear_model','binary-case','expit','Xᵢw + w₀ ↔ xᵢᵀβ + β₀. Sự kiện dương là trễ hạn.'),
(6,'model_evaluation','mean-absolute-error','MAE','n_samples ↔ n. Đổi chỉ số bắt đầu từ 0 sang 1, giữ trung bình độ lệch tuyệt đối.'),
(7,'model_evaluation','brier-score-loss','BS(y,','Dùng dạng nhị phân cho lớp trễ. Cộng cả hai lớp như công thức gốc cho kết quả gấp đôi.'),
(16,'model_evaluation','precision-recall-and-f-measures','AP=','n ↔ k là bước thay ngưỡng. P là độ chính xác dương, R là độ bao phủ dương.'),
(13,'model_evaluation','pinball-loss','pinball','α ↔ phân vị q. Đặt u = y − ŷ. Trang lấy trung bình, thẻ viết mức phạt từng việc.'),
(15,'calibration','sigmoid','Afi+B','fᵢ ↔ xác suất đầu vào, A = −a và B = −b. Phương pháp sigmoid của Platt.'),
(12,'ensemble','shrinkage-via-learning-rate','Fm(x)=','ν là tốc độ học, hₘ là cây học ở vòng m, Fₘ là dự báo sau khi cộng phần sửa.'),
(11,'generated/sklearn.ensemble.RandomForestRegressor','sklearn.ensemble.RandomForestRegressor.predict','mean predicted regression targets','Mô tả bằng lời. Trung bình dự báo của các cây tương ứng tổng T_b(x) chia số cây B.')]
def capture(page,i,mod,anchor,needle,mapping):
 url=f'https://scikit-learn.org/1.9/modules/{mod}.html#{anchor}'
 r=page.goto(url,wait_until='domcontentloaded',timeout=60000)
 assert (r is None or r.ok) and page.url==url
 page.wait_for_function('()=>!!window.MathJax?.startup?.promise',timeout=20000)
 page.evaluate('()=>MathJax.startup.promise')
 page.evaluate('()=>document.fonts.ready')
 scope=page.locator(f'[id="{anchor}"]').first
 if i==11:
  heading=scope.inner_text().splitlines()[0].replace('#','').strip()
  sel=scope.locator('xpath=following-sibling::dd[1]').locator('p').filter(has_text=needle).first
  sel.wait_for(timeout=5000)
 else:
  heading=scope.locator(':scope > :is(h1,h2,h3,h4,h5,h6)').first.inner_text().replace('#','').strip()
  candidates=scope.locator(':scope > div.math')
  found=[c for c in candidates.all() if needle in re.sub(r'\s+','',c.text_content())]
  assert len(found)==1,(i,candidates.all_text_contents())
  sel=found[0].locator('mjx-math').first
  sel.wait_for()
  if i==7: assert 'yi,k' not in found[0].text_content()
 page.evaluate('()=>document.querySelector("#pctu-meta")?.remove()')
 page.evaluate("""()=>document.querySelectorAll('[data-pctu-outline]').forEach(e=>{
 e.style.removeProperty('outline');e.style.removeProperty('outline-offset');delete e.dataset.pctuOutline})""")
 sel.evaluate("""e=>{let c=e.parentElement;while(c&&c.tagName!=='SECTION'){c.style.overflow='visible';c=c.parentElement}e.style.outline='4px solid #E00000';e.style.outlineOffset='6px';e.dataset.pctuOutline='1';e.scrollIntoView({block:'center',behavior:'instant'})}""")
 t=datetime.now().astimezone()
 stamp=t.isoformat(timespec='seconds')
 page.evaluate("""([stamp,heading])=>{
 const d=document.createElement('div');d.id='pctu-meta';
 d.style.cssText='position:fixed;top:0;left:0;right:0;z-index:2147483647;background:#172839;color:white;font:17px/1.45 Arial,sans-serif;padding:10px 22px;white-space:pre-wrap';
 d.textContent=location.href+'    •    '+stamp+'\\n'+document.title+'    |    '+heading;
 document.body.append(d)}""",[stamp,heading])
 page.evaluate('()=>document.fonts.ready')
 page.wait_for_timeout(600)
 name=OUT/f'CT-4.{i}_scikit-learn_{t:%Y%m%d}'
 v,z,h=[Path(str(name)+suffix) for suffix in ('_vung_nhin.png','_phong_to.png','.html')]
 rect=sel.bounding_box()
 assert rect['y']>=110 and rect['y']+rect['height']<850,rect
 page.screenshot(path=v)
 clip=dict(x=rect['x']-22,y=rect['y']-22,width=rect['width']+44,height=rect['height']+44)
 cdp=page.context.new_cdp_session(page)
 import base64
 clip.update(y=clip['y']+page.evaluate('window.scrollY'),scale=2)
 z.write_bytes(base64.b64decode(cdp.send('Page.captureScreenshot',dict(format='png',clip=clip,captureBeyondViewport=True))['data']))
 cdp.detach()
 h.write_bytes(page.content().encode('utf8'))
 print(i,heading,rect,flush=True)
 return [f'4.{i}','a',page.url,heading,stamp,hashlib.sha256(h.read_bytes()).hexdigest(),*[f.relative_to(D).as_posix() for f in (h,v,z)],mapping,page.title()+' • thư viện '+version,'']
if __name__=='__main__':
 import sys,traceback
 ids=[int(x) for x in sys.argv[1:]]
 file=D/'sk.csv'
 keep={}
 if ids and file.exists():
  keep={r[0]:r for r in list(csv.reader(file.open(encoding='utf-8-sig')))[1:]}
 with sync_playwright() as p:
  b=p.chromium.launch(channel='chrome')
  pg=b.new_page(viewport={'width':1600,'height':900},device_scale_factor=1)
  for source in sources:
   if ids and source[0] not in ids:continue
   try:
    row=capture(pg,*source)
    keep[row[0]]=row
   except Exception:traceback.print_exc()
  b.close()
 with file.open('w',encoding='utf-8-sig',newline='') as f:
  w=csv.writer(f);w.writerow('id,type,url,heading,time,sha256,html,view,zoom,mapping,ref,wayback'.split(','))
  w.writerows(sorted(keep.values(),key=lambda r:int(r[0].split('.')[-1])))
 assert len(keep)==len(sources)
