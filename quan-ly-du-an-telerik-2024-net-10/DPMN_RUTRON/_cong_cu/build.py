from pathlib import Path
from html import escape as h
import json,re,os,collections,sys
import xml.etree.ElementTree as ET
import bpmnlib as b
os.chdir(Path(__file__).resolve().parents[1])
b.GAP=118
b.RH=170
b.STATUS['work']=('#eaf4ff','#205380')
b.STATUS['finish']=('#f3eeff','#55449b')
def put(name,s):Path(name).write_text(s,encoding='utf8')
def render(p):
 k=p['id']
 nodes,edges,lanes=p['nodes'],p['edges'],p['lanes']
 n=len(nodes)
 title=k+' · '+p['title']
 diagram=b.Diagram(k,title)
 diagram.pool('GAP','GAP',[(f'L{i}',s) for i,s in enumerate(lanes)])
 inc,out=[collections.Counter(e[j] for e in edges) for j in (1,0)]
 for j in (0,1):
  seen={0 if j==0 else n-1}
  for _ in nodes:seen.update(e[1-j] for e in edges if e[j] in seen)
  assert seen==set(range(n)),(k,j,seen)
 def step(i):return f'B{i+1:02}'
 def dest(i):return 'M'+str(i) if inc[i]>1 else step(i)
 col=0
 md=[f'# {title}',p['scope'],f'[Sơ đồ tương tác]({k}_so_do.html) · [BPMN 2.0]({k}.bpmn) · [Mục lục](index.html)','## Vai trò và đường đi']
 related={'P04':'Tổng quan','P17':'Quản lý công việc','P19':'Thực hiện','P18':'Duyệt việc','P20':'Việc con và lỗi'}
 links=''
 if k not in related: related={}
 related.update({t['id']:t['title'] for t in items if t['id'] in p['scope']+str(nodes) and t['id'] not in related})
 if related:
  links=''.join(f'<a href="{key}_so_do.html">{key} · {name}</a>' for key,name in related.items() if key!=k)
  md.insert(3,' · '.join(f'[{key} · {name}]({key}_so_do.html)' for key,name in related.items() if key!=k))
 if k=='P05':
  md.insert(3,'[Xem xuất hồ sơ và lỗi thiếu mẫu · D28](../../BAOCAO/Video/DPMN/Bo90/Xem90.html#D28)')
  links+='<a href="../../BAOCAO/Video/DPMN/Bo90/Xem90.html#D28">D28 · Video xuất hồ sơ</a>'
 for i,(l,label,detail) in enumerate(nodes):
  if inc[i]>1:
   diagram.n(dest(i),'exclusiveGateway','',f'L{l}',col)

   col+=1
  typ='startEvent' if not i else 'endEvent' if i==n-1 else 'exclusiveGateway' if out[i]>1 else 'task'
  diagram.n(step(i),typ,label,f'L{l}',col,st={'task':'work','exclusiveGateway':'sua','startEvent':'co','endEvent':'finish'}[typ])
  col+=1
  if inc[i]>1:diagram.f(dest(i),step(i))
  md.extend([f'### {step(i)} · {label}',f'**{lanes[l]}** — {detail}'])
  jumps=[(name+' → ' if name else '→ ')+step(t)+' '+nodes[t][1] for s,t,name in edges if s==i]
  if jumps:md.append('  \n'.join(jumps))
 for s,t,label in edges:diagram.f(step(s),dest(t),label)
 xml=diagram.to_xml()
 for i,(_,_,detail) in enumerate(nodes):
  xml=re.sub(r'(<bpmn:\w+ id="'+step(i)+'"[^>]*>)',lambda m:m[1]+'<bpmn:documentation>'+h(detail)+'</bpmn:documentation>',xml,count=1)
 ET.fromstring(xml)
 issues=diagram.check()
 print(k,n,len(edges),issues)
 md.append('## Đối chiếu mã nguồn')
 for src in p['sources']:
  if not Path('..',src).exists():print('MISSING',src)
  md.append(f'- [{src}](<../{src}>)')
 put(k+'.md','\n\n'.join(md))
 put(k+'.bpmn',xml)
 template=Path('_cong_cu/view.html').read_text('utf8')
 if k.startswith("W"):
  template=template.replace('href="index.html">← Mục lục','href="CHOT_LUONG.html">← Chốt luồng')
  put(k+'.md',Path(k+'.md').read_text('utf8').replace('## Đối chiếu mã nguồn','## Đối chiếu hiện trạng').replace('[Mục lục](index.html)','[Chốt luồng](CHOT_LUONG.html)'))
 if links:template=template.replace('<div id="scope"></div>', '<div id="scope"></div><div style="display:flex;flex-wrap:wrap;gap:4px;font-size:12px;margin-top:8px">'+links+'</div>')
 if k in ('P03','P04','P17'):template=template.replace('<div id="scope"></div>', '<div id="scope"></div>'+ '<div style="display:flex;flex-wrap:wrap;gap:5px;font-size:12px;background:#e2f2ee;padding:16px;border-radius:10px"><strong>Từ dự án đến giao việc</strong><a href="../DPMN/P21_so_do.html">P21 · Tạo dự án</a> · <a href="../DPMN/P25_so_do.html">P25 · Đội dự án</a> → <a href="../DPMN/P22_so_do.html">P22 · Sơ đồ dự án</a> · <a href="../DPMN/P26_so_do.html">P26 · Kế hoạch nhiều việc</a> → <a href="../DPMN/P23_so_do.html">P23 · Tạo công việc</a> → <a href="../DPMN/P24_so_do.html">P24 · Gợi ý nhân sự</a></div>')
 put(k+'_so_do.html',template.replace('%%TITLE%%',h(title)).replace('%%DATA%%',json.dumps(p,ensure_ascii=False).replace('</','<\\/')).replace('%%XML%%',json.dumps(xml)))
 return title
items=[json.loads(f.read_text('utf-8-sig')) for f in sorted(Path('data').glob('P*.json'))]
for p in items:render(p)

baseline=items
drafts=[json.loads(f.read_text('utf-8-sig')) for f in sorted(Path('data').glob('W*.json'))]
items=baseline+drafts
for p in drafts:render(p)
items=baseline
exec(Path('_cong_cu/index.py').read_text('utf-8-sig'))
