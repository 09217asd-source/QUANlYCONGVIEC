"""Bằng chứng ghi công. Chạy py -3.11 bao_cao/chup_ghi_cong.py trong thư mục nghiên cứu."""
import asyncio,csv,hashlib,json,os,sys,urllib.request,urllib.parse,re
from datetime import datetime
from pathlib import Path
from playwright.async_api import async_playwright
from reference_v2 import REFS
REFS=[x for x in REFS if not x.startswith("Pedregosa")]
os.chdir(Path(__file__).resolve().parent)
web=Path('hinh/nguon_web')
web.mkdir(parents=True,exist_ok=True)
fields='id,type,url,heading,time,sha256,html,view,zoom,mapping,ref,wayback'.split(',')
items={1:10,2:10,4:11,5:1,7:7,11:2,12:3,13:4,14:5,15:0,16:8,17:9,19:12,22:13}
names=['Platt (1999)','Hoerl & Kennard (1970)','Breiman (2001)','Friedman (2001)','Koenker & Bassett (1978)','Cox (1958)','','Brier (1950)','Davis & Goadrich (2006)','Bühlmann (1967)','Ross & Soland (1975)','Elmachtoub & Grigas (2022)','Land & Doig (1960)','Efron & Tibshirani (1993)']
def resolve(k):
 if not k:return 'W1618905105'
 doi=REFS[k-1].split('DOI ')[1]
 url='https://api.openalex.org/works/https://doi.org/'+urllib.parse.quote(doi,safe='/:;()')+'?select=id,title,doi'
 with urllib.request.urlopen(url,timeout=30) as rsp:obj=json.load(rsp)
 assert obj['doi'].lower().endswith(doi.lower())
 return obj['id'].split('/')[-1]
js="""([url,stamp,heading,withDOI])=>{
 const title=document.querySelector('h1'), author=document.querySelector('a[href^="/authors/"]')?.closest('div.px-4')||document.querySelector('a[href^="/authors/"]')?.parentElement;
 const doi=[...document.querySelectorAll('a[href^="https://doi.org/"]')].find(a=>a.innerText.trim().startsWith('10.'))?.parentElement;
 const targets=withDOI?[title,doi,author]:[title,author];
 if(targets.some(e=>!e))throw Error('Thiếu tiêu đề, tác giả hoặc DOI');
 document.body.style.padding="30px";const top=title.getBoundingClientRect().top;
 window.scrollBy(0,top-158);
 const bar=document.createElement('div');
 bar.style.cssText='position:fixed;left:0;top:0;right:0;background:#222;color:white;z-index:2147483647;font:16px/1.45 Arial;padding:10px 18px';
 bar.innerText=url+'   ·   '+stamp+'   ·   '+heading;
 document.body.appendChild(bar);
 const rr=targets.map(e=>{const r=document.createRange();r.selectNodeContents(e);return r.getBoundingClientRect()});
 const x=Math.min(...rr.map(r=>r.x))-7,y=Math.min(...rr.map(r=>r.y))-8;
 const width=Math.max(...rr.map(r=>r.right))-x+8,height=Math.max(...rr.map(r=>r.bottom))-y+9;
 const border=document.createElement('div');
 border.style.cssText='position:absolute;z-index:9999;pointer-events:none;outline:4px solid #E00000;outline-offset:6px;left:'+(x+scrollX)+'px;top:'+(y+scrollY)+'px;width:'+width+'px;height:'+height+'px';
 document.body.appendChild(border);
 return {x:x-16,y:y-16,width:width+32,height:height+32};
}"""
async def main():
 output={}
 if Path('doi.csv').exists() and len(sys.argv)>1:
  with open('doi.csv',encoding='utf-8-sig') as f:output={int(r['id'].split('.')[1]):r for r in csv.DictReader(f)}
 async with async_playwright() as p:
  b=await p.chromium.launch(channel='chrome')
  lock=asyncio.Semaphore(2)
  async def grab(n):
   k=items[n]
   async with lock:
    pg=await b.new_page(viewport={'width':1600,'height':900},device_scale_factor=1)
    try:
     oid=await asyncio.to_thread(resolve,k)
     url='https://openalex.org/works/'+oid
     for attempt in range(4):
      rsp=await pg.goto(url,wait_until='domcontentloaded',timeout=45000)
      assert rsp.ok, rsp.status
      if await pg.locator('h1').count():break
      await pg.wait_for_timeout(1700)
     await pg.locator('h1').first.wait_for(timeout=5500)
     print(n,'load',url,await pg.title(),flush=True)
     await pg.locator('a[href^="/authors/"]').first.wait_for(timeout=5000)
     await pg.evaluate('document.fonts.ready')
     await pg.wait_for_timeout(1200)
     heading=await pg.locator('h1').first.inner_text()
     body=await pg.locator('body').inner_text()
     if k:assert REFS[k-1].split('DOI ')[1].lower() in body.lower(),body[:700]
     else:assert 'Platt' in body and '1999' in body
     now=datetime.now().astimezone()
     stamp=now.isoformat(timespec='seconds')
     area=await pg.evaluate(js,[pg.url,stamp,heading,k!=0])
     assert area['y']>30 and area['height']+area['y']<900,area
     stem=f'CT-4.{n}_OpenAlex_{now:%Y%m%d}'
     view=web/(stem+'_vung_nhin.png')
     zoom=web/(stem+'_phong_to.png')
     html=web/(stem+'.html')
     await pg.screenshot(path=str(view))
     await pg.screenshot(path=str(zoom),clip=area)
     html.write_bytes((await pg.content()).encode())
     hint='Trang ghi công, không phải nguồn trực tiếp của công thức.'
     if n==4:hint='OpenAlex ghi năm đăng trực tuyến 2021, số tạp chí phát hành năm 2022. Chỉ ghi công khung ý tưởng dự báo rồi tối ưu. Hàm mục tiêu do nghiên cứu thiết kế.'
     if n==15:hint='Hồ sơ Platt (1999) không ghi DOI. Dạng sigmoid đối chiếu ở tài liệu scikit-learn.'
     output[n]=dict(zip(fields,[f'4.{n}','credit',pg.url,heading,stamp,hashlib.sha256(html.read_bytes()).hexdigest(),html.as_posix(),view.as_posix(),zoom.as_posix(),hint,names[k],'']))
     print(n,heading,pg.url,area,flush=True)
    except Exception as e:print(n,'FAIL',pg.url,repr(e)[:230],(await pg.locator('body').inner_text(timeout=2000))[:220],flush=True)
    finally:await pg.close()
  await asyncio.gather(*[grab(n) for n in (list(map(int,sys.argv[1:])) or list(items))])
  await b.close()
 with open('doi.csv','w',encoding='utf-8-sig',newline='') as f:
  w=csv.DictWriter(f,fieldnames=fields);w.writeheader();w.writerows(output[n] for n in sorted(output))
 print('Thiếu',items.keys()-output.keys())
if __name__=='__main__':asyncio.run(main())

