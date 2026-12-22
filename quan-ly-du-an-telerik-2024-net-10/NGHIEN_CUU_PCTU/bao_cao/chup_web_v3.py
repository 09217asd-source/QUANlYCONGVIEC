import asyncio,re,csv,hashlib,json,sys
from pathlib import Path
from datetime import datetime
from playwright.async_api import async_playwright
D=Path(__file__).resolve().parent
P=Path('hinh/nguon_web')
(D/P).mkdir(parents=True,exist_ok=True)
urls={'ortools':'https://developers.google.com/optimization/assignment/assignment_cp','milp':'https://docs.scipy.org/doc/scipy-1.17.0/reference/generated/scipy.optimize.milp.html','bootstrap':'https://docs.scipy.org/doc/scipy-1.17.0/reference/generated/scipy.stats.bootstrap.html','credibility':'https://openacttexts.github.io/Loss-Data-Analytics/ChapCredibility.html','mosek':'https://docs.mosek.com/11.0/toolbox/mip-optimizer.html'}
async def main():
 async with async_playwright() as p:
  b=await p.chromium.launch(executable_path=str(next((Path.home()/'AppData/Local/ms-playwright').glob('chromium-*/**/chrome.exe'))))
  async def work(k):
   pg=await b.new_page(viewport={'width':1600,'height':900},device_scale_factor=1,locale='en-US')
   try:
    r=await pg.goto(urls[k],wait_until='domcontentloaded',timeout=45000)
    await pg.wait_for_timeout(3500)
    print(k,pg.url,r.status,await pg.title(),flush=True)
    await act(pg,k)
   except Exception as e:print(k,repr(e),flush=True)
   finally:await pg.close()
  await asyncio.gather(*(work(k) for k in (sys.argv[1:] or urls)))
  await b.close()
fields='id,type,url,heading,time,sha256,html,view,zoom,mapping,ref,wayback'.split(',')
spec={
'ortools':[(1,'b','pre','model.add_exactly_one','task → i, worker → j. PCTU thêm uᵢ để cho phép chưa giao. OR-Tools chỉ minh họa ràng buộc.','OR-Tools'),(2,'b','pre','sum(task_sizes[task]','task_sizes[task] → ĥᵢⱼ theo cặp, total_size_max → Cⱼ theo người.','OR-Tools')],
'milp':[(4,'b+c','div.math','b_l','SciPy chỉ nêu min cᵀx. Thiết kế của nghiên cứu này gồm phạt trễ λH p̂, tải μL và bỏ việc MΣu. Tài liệu 1.17.0, máy chạy 1.17.1.','SciPy 1.17.0')],
'credibility':[(17,'a','p',r'Z=\frac{n}{n+K}','Z → w, K → k. PCTU chọn k = 10 việc tương đương, không ước lượng EPV/VHM.','Loss Data Analytics')],
'mosek':[(19,'a','p','A relaxation has a solution value that exceeds','Giá trị nới lỏng là cận dưới, z̄ là điểm tốt nhất đã có. Trang nêu dấu >. PCTU minh họa cả dấu bằng vì chỉ cần một nghiệm. Đây là nguyên lý chung, bộ giải chạy là HiGHS.','MOSEK 11.0')],
'bootstrap':[(22,'a','ol','bootstrap distribution','Khoảng phân vị hai phía 95% lấy hai đầu 2,5% và 97,5%. PCTU tự lấy mẫu theo cặp. Tài liệu 1.17.0, máy chạy 1.17.1.','SciPy 1.17.0')]}
records=[]
async def act(pg,k):
 await pg.evaluate("""async()=>{if(window.MathJax?.Hub)await new Promise(r=>MathJax.Hub.Queue(r));if(window.MathJax?.startup?.promise)await MathJax.startup.promise;await document.fonts.ready}""")
 for n,ty,selector,needle,mapping,ref in spec[k]:
  idx=await pg.locator(selector).evaluate_all('(els,t)=>els.findIndex(x=>x.offsetWidth&&x.textContent.includes(t))',needle)
  assert idx>=0
  e=pg.locator(selector).nth(idx)
  await e.wait_for(state='visible',timeout=9000)
  head=await e.evaluate("""e=>[...document.querySelectorAll('h1,h2,h3,h4,h5,h6')].filter(h=>h.offsetWidth&&(h.compareDocumentPosition(e)&4)).map(h=>h.innerText.trim().replace(/[¶#]/g,'')).slice(-3).join(' / ')""")
  print(n,head,flush=True)
  assert head
  await e.evaluate("e=>e.scrollIntoView({block:'center',behavior:'instant'})")
  await pg.wait_for_timeout(800)
  now=datetime.now().astimezone()
  date=now.isoformat(timespec='seconds')
  ident=f'4.{n}'
  base=(P/f'CT-{ident}_{k}_{now:%Y%m%d}').as_posix()
  html=base+'.html';view=base+'_vung_nhin.png';zoom=base+'_phong_to.png'
  pos=await e.evaluate(r"""(e,[head,t,n])=>{
  const bar=document.createElement('div');bar.id='pctu_bar';
  bar.style.cssText='position:fixed;top:0;left:0;right:0;z-index:2147483647;background:#17293c;color:white;font:18px/1.5 Arial,sans-serif;padding:10px 20px;white-space:pre-line';
  bar.textContent=location.href+'   ·   '+t+'\n'+document.title+'   |   '+head;document.body.appendChild(bar);
  let target=e;
  if(n===1||n===2){
   let nodes=[],walker=document.createTreeWalker(e,NodeFilter.SHOW_TEXT);while(walker.nextNode())nodes.push(walker.currentNode);
   const a=e.textContent.indexOf(n===1?'model.add_exactly_one':'sum(task_sizes[task]'),b=n===1?e.textContent.trimEnd().length:e.textContent.indexOf('total_size_max')+'total_size_max'.length;
   let range=document.createRange(),s=0;
   for(let p of nodes){let end=s+p.length;if(s<=a&&a<end)range.setStart(p,a-s);if(s<b&&b<=end){range.setEnd(p,b-s);break} s=end}
   let rc=range.getBoundingClientRect();
   target=document.createElement('div');target.id='pctu_outline';target.style.cssText='position:fixed;pointer-events:none;z-index:2147483646;top:'+rc.top+'px;left:'+rc.left+'px;width:'+rc.width+'px;height:'+rc.height+'px;';document.body.appendChild(target)
  }
  target.style.outline='4px solid #E00000';target.style.outlineOffset='6px';
  const z=target.getBoundingClientRect();
  return {x:Math.floor(z.left-15),y:Math.floor(z.top-15),width:Math.ceil(z.width+30),height:Math.ceil(z.height+30)}
  }""",[head,date,n])
  print(n,pos,flush=True)
  assert pos['x']>=0 and pos['y']>70 and pos['width']+pos['x']<=1600 and pos['height']+pos['y']<=900
  blob=(await pg.content()).encode()
  (D/html).write_bytes(blob)
  await pg.screenshot(path=D/view,animations='disabled')
  await pg.screenshot(path=D/zoom,clip=pos,animations='disabled')
  records.append([ident,ty,pg.url,head,date,hashlib.sha256(blob).hexdigest(),html,view,zoom,mapping,ref,''])
  await pg.evaluate("()=>{document.querySelector('#pctu_bar').remove();document.querySelector('#pctu_outline')?.remove()}")
if __name__=='__main__':
 asyncio.run(main())
 if len(records)==6:
  with (D/'web.csv').open('w',encoding='utf-8-sig',newline='') as f:
   w=csv.writer(f);w.writerow(fields);w.writerows(sorted(records,key=lambda r:int(r[0][2:])))

