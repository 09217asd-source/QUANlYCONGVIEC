"""Đối chiếu văn bản, bảng và ảnh Word với nguồn và số liệu hiển thị."""
import re,sys,zipfile,json,ast
if len(sys.argv)==1 or sys.argv[1].endswith(('_v3.docx','_nguon.docx')):
    from kiem_so_v3 import check,report,script,Path
    sys.exit(any(check(p) for p in ([report,script] if len(sys.argv)==1 else [Path(sys.argv[1]).resolve()])))
if len(sys.argv)>1 and sys.argv[1].lower().endswith('.docx'):
    from kiem_so_v2 import check
    sys.exit(check(sys.argv[1]))
from dung_docx import *
errors=[]
def nums(s):
    return re.findall(r'(?<![\w-])(?:-?\d+(?:,\d+)?)(?!\w)',s.replace('−','-'))
con=(S/'KET_LUAN_SO_LIEU.md').read_text('utf-8-sig')
values={}
for path in (S/'bang').glob('*_hien_thi.csv'):
    if int(path.name[5:7])>=10:
        values[path.name[:7]]={n for r in get(int(path.name[5:7])) for v in r.values() for n in nums(v)}
        continue
    values[path.name[:7]]={r[k] for r in get(int(path.name[5:7])) for k in ('gia_tri','ci_duoi','ci_tren','n')}
index=['# Chỉ mục số liệu','Vị trí theo dòng nguồn Markdown. Bảng kết quả dựng trực tiếp từ CSV hiển thị. TAP-S đối chiếu ví dụ ở du_lieu/tap_S/S1.csv, tham số tại src_nc/tap_S.py và cấu hình EXP-13, EXP-14.','']
def generator_values():
    """Đối chiếu tham số mô phỏng với bộ sinh và cấu hình của cả hai lần chạy."""
    root=D.parent
    code=ast.parse((root/'src_nc/tap_S.py').read_text('utf-8-sig'))
    fn=next(n for n in code.body if isinstance(n,ast.FunctionDef) and n.name=='generate')
    seed=ast.literal_eval(fn.args.defaults[-1])
    assignment=next(n for n in ast.walk(fn) if isinstance(n,ast.Assign) and isinstance(n.targets[0],ast.Name) and n.targets[0].id=='duration')
    div=next(n for n in ast.walk(assignment) if isinstance(n,ast.BinOp) and isinstance(n.op,ast.Div))
    hours=ast.literal_eval(div.right)
    if hours!=8:raise ValueError("Quy ước giờ/ngày đã thay đổi. Xem lại công thức 3.2.")
    for exp in ['EXP-13','EXP-14']:
        source=json.loads((root/'thuc_nghiem'/exp/'cau_hinh.json').read_text('utf-8-sig'))['source']
        if seed!=source['seed']:raise ValueError(exp+' sai hạt ngẫu nhiên')
    return str(seed),str(hours)
seed,day_hours=generator_values()
examples={row[0]:row[1:-1] for row in matrix('ex')[1:]}
def check_example(line,raw,pos):
    jobs=re.findall(r'J[0-9]+_[0-9]+',line)
    pool={day_hours,'0','1'}
    if 'Mỗi tuần mô phỏng' in line:
        with (D.parent/'du_lieu/tap_S/S1.csv').open(encoding='utf-8-sig') as f:
            from itertools import takewhile
            first=list(takewhile(lambda r:r['batch']=='1',csv.DictReader(f)))
        pool.add(str(len(first)))
        src=(D.parent/'src_nc/tap_S.py').read_text('utf-8-sig')
        pool.add(re.search(r'for j in range\((\d+)\)',src).group(1))
    if 'hạt ngẫu nhiên' in line:
        pool.add(seed)
        if 'hạt ngẫu nhiên '+seed+' ' not in line:errors.append(pos+' sai hạt mô phỏng')
    for job in jobs:
        if job not in examples:
            errors.append(pos+' thiếu việc '+job)
            continue
        E,t,L,D_,d=examples[job]
        pool.update(examples[job])
        found=nums(line.split(job)[1])
        if found not in ([t,E,L,D_,d],[t,E,L,day_hours,D_,d]):
            errors.append(pos+' sai thứ tự hoặc giá trị E, t, L, D, d của '+job)
    for num in nums(line):
        if num not in pool and num not in raw:errors.append(pos+' thiếu '+num+' trong nguồn mô phỏng')
    return pool
for short in (True,False):
    path=D/((SHORT if short else REPORT)+'.docx')
    doc=Document(path)
    paras=[p.text for p in doc.paragraphs]
    tables=iter(doc.tables)
    files=[N/'chen.md'] if short else sorted(N.glob('[0-9]*.md'))
    checked=0
    for f in files:
        for j,line in enumerate(f.read_text('utf-8-sig').splitlines(),1):
            l=re.sub('<!--.*?-->','',line).strip()
            pos=f'{f.name}:{j}'
            if not l or l=='---':continue
            tags=re.findall(r'(?:BANG|HINH)-\d\d|TAP-S',line)
            if tags:index.append(f'- {pos} → {", ".join(tags)}')
            if l.startswith('@'):
                rows=[[c.text for c in row.cells] for row in next(tables).rows]
                if rows!=matrix(l[1:]):errors.append(pos+' sai bảng')
                checked+=sum(len(nums(c)) for row in rows for c in row)
                continue
            if l.startswith('%'):
                no,l,_=l[1:].split('|')
                with zipfile.ZipFile(path) as z:
                    if (S/'hinh'/f'HINH-{no}.png').read_bytes() not in [z.read(a) for a in z.namelist() if a.startswith('word/media/')]:errors.append(pos+' sai hình')
            v=re.sub(r'^(?:#n |## |# |!|=)','',l).replace('ᵢ','i').replace('ⱼ','j')
            if v not in paras:errors.append(pos+' khác Word '+v[:40])
            if l.startswith(('#','!','=','Hình ')) or (f.name[:2] in ('04','08','09') and not tags):continue
            if short and ('Thí nghiệm cơ sở' in l or 'Biến nhị phân' in l):continue
            pool=set(nums(con)) if 'TAP-S' not in tags else set()
            for t in tags:pool.update(values.get(t,()))
            if 'TAP-S' in tags:pool.update(check_example(l,pool,pos))
            l=re.sub(r'\[\d+\]|mục 2.1|Bảng 5\.9|q − 1','',l)
            for n in nums(re.sub(r'\(\d+(?:\.\d+)?\)','',l)):
                if n in ('80','95') and n+'%' in l:continue
                checked+=1
                if n not in pool and '<'+n not in pool:errors.append(pos+' thiếu '+n)
    if next(tables,None)!=None:errors.append('thừa bảng')
    print(path.name,checked)
print(*errors,sep='\n')
print('Số lỗi',len(errors))
if not errors:(D/'CHI_MUC_SO_LIEU.md').write_text('\n'.join(index),'utf8')
sys.exit(bool(errors))

