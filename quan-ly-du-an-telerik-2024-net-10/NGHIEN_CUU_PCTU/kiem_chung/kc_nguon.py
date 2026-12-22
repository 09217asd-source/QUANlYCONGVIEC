"""Kiểm độc lập chứng cứ của báo cáo PCTU. Chạy tại gốc kho, không lưu bản sao trang mạng."""
from pathlib import Path
import csv,hashlib,re,asyncio,sys,subprocess,os,json
from datetime import datetime
from playwright.async_api import async_playwright
import numpy as np
from PIL import Image,ImageDraw
R=Path(__file__).resolve().parents[1]
B=R/'bao_cao'
A=R/'kiem_chung/KC-NGUON'
A.mkdir(exist_ok=True)
def sha(x):return hashlib.sha256(x).hexdigest()
def csvdata(name):
 path=B/(name+'.csv')
 if not path.exists():return []
 with path.open(encoding='utf-8-sig',newline='') as f:return list(csv.DictReader(f))
def sources():
 return [(k,r) for k in ('code','sk','web','doi') for r in csvdata(k)]
def contact(group):
 entries=csvdata(group)
 for offset in range(0,len(entries),6):
  pic=Image.new('RGB',(1510,340*min(6,len(entries)-offset)),'white')
  for z,r in enumerate(entries[offset:offset+6]):
   ImageDraw.Draw(pic).text((5,z*340+2),r['id'],fill='black')
   for x,key,w in [(0,'view',565),(570,'zoom',935)]:
    if not r.get(key):continue
    im=Image.open(B/r[key]).convert('RGB');im.thumbnail((w,315))
    pic.paste(im,(x,z*340+20))
  pic.save(Path(os.environ['TEMP'])/f'kc-{group}-{offset}.png')
def saved(k,r):
 if not r.get('view'):return {'note':'Thiếu ảnh'}
 im=Image.open(B/r['view']).convert('RGB')
 a=np.asarray(im);n=int(np.count_nonzero((a[:,:,0]>184)&(a[:,:,1]<58)&(a[:,:,2]<58)))
 record=dict(view_sha=sha((B/r['view']).read_bytes()),zoom_sha=sha((B/r['zoom']).read_bytes()),red_pixels=n,size=str(im.size))
 if k=='code':
  path=r['ref'].split(' · ')[0];commit=r['ref'].split()[-1]
  blob=subprocess.check_output(['git','show',commit+':'+path],cwd=R)
  lines=blob.decode('utf-8-sig').splitlines()
  refs=r['ref'].split(' · ')[1].replace('dòng ','').split(', ')
  src=[]
  for ref in refs:
   span=list(map(int,ref.split('–')));src.extend(lines[span[0]-1:span[-1]])
  record['marker']=('# CT-'+r['id'] in '\n'.join(src) or r['id']=='4.8' and 'q(1 − p)' in '\n'.join(src))
 else:
  blob=(B/r['html']).read_bytes()
  
 record['archive_sha']=sha(blob);record['archive_ok']=record['archive_sha']==r['sha256']
 return record
js=r"""() => {
 const clean=s=>s.normalize('NFKC').replace(/[\s\u200b\u2061-\u2064]/g,'').toLowerCase();
 const arr=Array.from(document.querySelectorAll('.math,pre,code,ol,p,.math-display,.MathJax_Display')).map(e=>clean(e.textContent));
 const labels=Array.from(document.querySelectorAll('h1,h2,h3,h4,dt,.section-title')).map(e=>clean(e.innerText));
 return {arr,labels,body:clean(document.body.innerText),title:document.title}
}"""
keys={'4.1':['add_exactly_one'],'4.2':['task_sizes[task]*x[worker,task]'],'4.4':['b_l','highs'],'4.5':['minw'],'4.6':['mae('],'4.7':['bs(y,'],'4.11':['meanpredictedregressiontargets'],'4.12':['fm(x)='],'4.13':['pinball'],'4.14':['expit'],'4.15':['afi+b'],'4.16':['ap='],'4.17':['credibility'],'4.19':['relaxation'],'4.22':['bootstrapdistribution','percentile']}
async def go(browser,row,sem):
 k,r=row
 async with sem:
  p=await browser.new_page(viewport={'width':1600,'height':900},device_scale_factor=1,locale='en-US')
  try:
   response=await p.goto(r['url'],wait_until='domcontentloaded',timeout=45000)
   await p.wait_for_timeout(1400)
   if k=='sk':await p.evaluate('()=>window.MathJax?.startup?.promise')
   if k=='doi':
    for tries in range(3):
     try:
      await p.get_by_text(r['heading'],exact=False).first.wait_for(timeout=11000,state='attached')
      break
     except Exception:
      if tries==2:raise
      response=await p.reload(wait_until='domcontentloaded')
   content=await p.content()
   data=await p.evaluate(js)
   words=keys.get(r['id'],[]) if k!='doi' else []
   raw=data['body']+' '.join(data['arr'])
   missing=[v for v in words if v not in raw]
   sample=[s[:260] for s in data['arr'] if words and words[0] in s][:2]
   entry=dict(live_url=p.url,status=response.status,title=data['title'],live_sha=sha(content.encode()),equal_html=sha(content.encode())==r['sha256'],time=datetime.now().astimezone().isoformat(timespec='seconds'),missing=missing,sample=sample)
  except Exception as e:entry={'error':str(e)[:180]}
  finally:await p.close()
  return entry
async def main():
 taskset=sys.argv[1:] or ['code','sk','web','doi']
 results=[]
 for k,r in sources():
  if k not in taskset:continue
  if os.environ.get('KC_RETRY'):
   prev=next((v for v in json.loads((A/(k+'.json')).read_text('utf8')) if v['id']==r['id'] and 'error' not in v),None)
   if prev and prev['view_sha']==sha((B/r['view']).read_bytes()):
    results.append((k,dict(r,url=''),prev))
    continue
  e={'id':r['id'],'kind':k,'url':r['url'],**saved(k,r)}
  results.append((k,r,e))
 web=[(k,r) for k,r,e in results if k!='code' and r.get('url') and r.get('view')]
 if web:
  async with async_playwright() as p:
   browser=await p.chromium.launch(executable_path=str(next((Path.home()/'AppData/Local/ms-playwright').glob('chromium_headless_shell-*/**/chrome-headless-shell.exe'))))
   sem=asyncio.Semaphore(4);responses=iter(await asyncio.gather(*(go(browser,t,sem) for t in web)))
   for k,r,e in results:
    if k!='code' and r.get('url') and r.get('view'):e.update(next(responses))
   await browser.close()
 for k in taskset:
  rows=[e for n,r,e in results if n==k]
  if not rows:continue
  (A/(k+'.json')).write_text(json.dumps(rows,ensure_ascii=False,indent=2),'utf8')
  contact(k)
  for e in rows:print(k,e['id'],e.get('archive_ok'),e.get('marker'),e.get('status'),e.get('red_pixels'),e.get('missing'),e.get('error',''))
if __name__=='__main__':asyncio.run(main())

