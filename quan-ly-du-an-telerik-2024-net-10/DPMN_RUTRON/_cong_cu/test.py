"""Kiểm tra dữ liệu, BPMN 2.0 và tất cả lựa chọn trên trình xem ngoại tuyến."""
from collections import Counter
import hashlib, json, os, re, tempfile
from pathlib import Path
import xml.etree.ElementTree as ET
from urllib.parse import unquote
from playwright.sync_api import sync_playwright

os.chdir(Path(__file__).resolve().parents[1])
keys = [f'P{n:02}' for n in [2,3,4,5,6,8,9,10,11,12,15,16,17,18,19,20]]
baseline_count=len(keys)
keys += ['W01','W02','W03','W04']
specs = {k: json.loads(Path('data', k+'.json').read_text('utf-8-sig')) for k in keys}
for pattern in ('data/P*.json','P*.bpmn','P*_so_do.html','P[0-9][0-9].md'):
    assert sorted(f.name[:3] for f in Path().glob(pattern)) == keys[:baseline_count], pattern

def step(i):
    return f'B{i+1:02}'


def check_viewer_link(href):
    from urllib.parse import urlsplit
    link = urlsplit(href)
    assert not link.scheme and not link.netloc, href
    target = Path(unquote(link.path))
    assert target.is_file(), href
    if target.name == 'Xem90.html':
        code = unquote(link.fragment)
        catalog = json.loads(target.with_name('DanhSach90.json').read_text('utf-8-sig'))
        record = [row for row in catalog if row['id'] == code]
        assert len(record) == 1, href
        assert (target.parent / record[0]['file']).is_file(), href
        assert (target.parent / record[0]['sub']).is_file(), href
        assert code in target.read_text('utf-8-sig'), href
    return True

def check_files(k, p):
    nodes, edges, lanes = p['nodes'], p['edges'], p['lanes']
    assert p['id'] == k and len(nodes) >= 2 and len(lanes) == len(set(lanes))
    assert all(Path('..',s).is_file() for s in p['sources']), k
    digest = hashlib.sha256(Path('data',k+'.json').read_bytes()).hexdigest()[:12]
    assert set(re.findall(r'\bP[0-9]{2}\b', str(p['nodes'])+p['scope'])) <= set(keys), k
    md = Path(k+'.md').read_text('utf8')
    assert p['scope'] in md and p['title'] in md
    assert [a for a in re.findall(r'\]\(<\.\./(.*?)>\)', md)] == p['sources']
    assert all(0 <= s < len(nodes)-1 and 0 < t < len(nodes) for s,t,_ in edges), k
    for primary in (0,1):
        reached = {0 if primary==0 else len(nodes)-1}
        for _ in nodes:
            reached.update(e[1-primary] for e in edges if e[primary] in reached)
        assert reached == set(range(len(nodes))), (k,primary,reached)
    xml = ET.parse(k+'.bpmn')
    ids = [e.get('id') for e in xml.iter() if 'id' in e.attrib]
    assert len(ids) == len(set(ids)), k
    assert len(xml.findall('.//{*}startEvent')) == len(xml.findall('.//{*}endEvent')) == 1
    roles = xml.findall('.//{*}lane')
    assert [r.get('name') for r in roles] == lanes
    incoming = Counter(t for _,t,_ in edges)
    def dest(j):
        return 'M'+str(j) if incoming[j]>1 else step(j)
    expected = [(step(s),dest(t),label) for s,t,label in edges]
    expected.extend((dest(i),step(i),'') for i,n in incoming.items() if n>1)
    flows = xml.findall('.//{*}sequenceFlow')
    assert Counter((e.get('sourceRef'),e.get('targetRef'),e.get('name','')) for e in flows) == Counter(expected), k
    assert Counter(e.get('bpmnElement') for e in xml.findall('.//{*}BPMNEdge')) == Counter(e.get('id') for e in flows), k
    bpmn_ids = {step(i) for i in range(len(nodes))} | {dest(i) for i in incoming}
    assert Counter(a.text for role in roles for a in role.findall('{*}flowNodeRef')) == Counter(bpmn_ids), k
    shapes = {e.get('bpmnElement') for e in xml.findall('.//{*}BPMNShape')}
    assert bpmn_ids <= shapes, (k,bpmn_ids-shapes)
    blocks = md.replace('## Đối chiếu hiện trạng','## Đối chiếu mã nguồn').split('## Đối chiếu mã nguồn')[0].split('### ')[1:]
    assert len(blocks) == len(nodes)
    for i,(l,name,detail) in enumerate(nodes):
        choices = [(t,v) for s,t,v in edges if s==i]
        if len(choices)>1:
            assert all(v.strip() for t,v in choices) and len({v for t,v in choices}) == len(choices), (k,i,choices)
        refs = {a.text for a in roles[l].findall('{*}flowNodeRef')}
        assert {step(i),dest(i)} <= refs
        e = xml.find(".//*[@id='%s']" % step(i))
        kind = 'startEvent' if i==0 else 'endEvent' if i==len(nodes)-1 else 'exclusiveGateway' if len(choices)>1 else 'task'
        assert e.tag.endswith('}'+kind) and e.get('name') == name and e.find('{*}documentation').text == detail, (k,i)
        assert blocks[i].startswith(step(i)+' · '+name+'\n\n**'+lanes[l]+'** — '+detail)
        expected_md = [(v+' ' if v else '')+'→ '+step(t)+' '+nodes[t][1] for t,v in choices]
        assert [s.rstrip() for s in blocks[i].splitlines()[3:] if s.strip()] == expected_md, (k,i,blocks[i])
    return len(nodes), len(edges), len(flows)

def check_layout(page, k, p):
    """Đo chữ sau khi bpmn-js dàn dòng. Quy đổi về hệ tọa độ của sơ đồ."""
    labels, paths, shapes = page.evaluate(r"""() => {
        const m = document.querySelector('.viewport').getScreenCTM();
        const registry = v.get('elementRegistry'), items = registry.getAll();
        const labels = items.filter(e => e.type === 'label').map(e => {
            const r = registry.getGraphics(e).querySelector('text').getBoundingClientRect();
            return [e.id, (r.left-m.e)/m.a, (r.top-m.f)/m.d, (r.right-m.e)/m.a, (r.bottom-m.f)/m.d];
        });
        const paths = items.filter(e => e.waypoints).map(e => [e.id, e.waypoints.map(p => [p.x, p.y])]);
        const boxes = items.filter(e => /^(B|M)\d+$/.test(e.id)).map(e => [e.id, e.x, e.y, e.x+e.width, e.y+e.height]);
        return [labels, paths, boxes];
    }""")
    outgoing = Counter(s for s, _, _ in p['edges'])
    expected = 2 + sum(c > 1 for c in outgoing.values()) + sum(bool(name) for _, _, name in p['edges'])
    assert len(labels) == expected, (k, len(labels), expected)
    for i, (label, left, top, right, bottom) in enumerate(labels):
        assert right > left and bottom > top, (k, label)
        for other, x, y, r, b in labels[i+1:] + shapes:
            assert x >= right or y >= bottom or r <= left or b <= top, (k, label, other)
        for flow, path in paths:
            for (x, y), (u, v) in zip(path, path[1:]):
                # Các đường đi của bộ sơ đồ này chỉ gồm đoạn ngang và dọc.
                assert x == u or y == v, (k, flow, x, y, u, v)
                assert (min(x,u) >= right+1 or max(x,u) <= left-1 or
                        min(y,v) >= bottom+1 or max(y,v) <= top-1), (k, label, flow)
    return len(labels)

def check_browser(page, k, p, temp):
    page.goto(Path(k+'_so_do.html').resolve().as_uri())
    page.wait_for_function('window.ready', timeout=12000)
    assert not page.evaluate('window.warnings'), (k,page.evaluate('window.warnings'))
    assert page.evaluate('p') == p and page.evaluate('xml') == Path(k+'.bpmn').read_text('utf8')
    assert all(check_viewer_link(v) for v in page.locator('header a,nav a,aside a').evaluate_all("a=>a.map(e=>e.getAttribute('href'))"))
    if k in ('P04','P17','P18','P19','P20'):
        assert set(page.locator('aside a').evaluate_all("a=>a.map(e=>e.getAttribute('href').slice(0,3))")) >= {'P04','P17','P18','P19','P20'}-{k}
    count = check_layout(page, k, p)
    actual = page.evaluate("""() => {
        const list = [...document.querySelectorAll('#list button')];
        const detail = sel => document.querySelector('#desc '+sel).textContent;
        return list.map(btn => {
            btn.click();
            const info = [detail('small'), detail('strong'), detail('p')];
            const paths = Array.from(document.querySelectorAll('#desc button'), x => x.textContent);
            info.push(paths.map((name, i) => {
                btn.click();
                document.querySelectorAll('#desc button')[i].click();
                return [name, detail('small'), detail('strong')];
            }));
            return info;
        });
    }""")
    def label(i):
        return step(i)+' · '+p['lanes'][p['nodes'][i][0]]
    assert len(actual)==len(p['nodes'])
    for i,(_,name,detail) in enumerate(p['nodes']):
        paths = [[(v or 'Tiếp')+' → '+step(t)+' '+p['nodes'][t][1], label(t),p['nodes'][t][1]] for s,t,v in p['edges'] if s==i]
        assert actual[i]==[label(i),name,detail,paths], (k,step(i),actual[i])
    page.locator('#list button').last.click()
    page.get_by_role('button',name='Vừa khung').click()
    with page.expect_download(timeout=10000) as event:
        page.get_by_role('button',name='Tải SVG').click()
    file = Path(temp,k+'.svg')
    event.value.save_as(file)
    assert event.value.suggested_filename==file.name and ET.parse(file).getroot().tag.endswith('}svg')

    return count

def main():
    totals = [check_files(k,p) for k,p in specs.items()]
    print('JSON, Markdown, BPMN',tuple(map(sum,zip(*totals))),flush=True)
    paths = list(Path().glob('[PW]*.bpmn'))
    for f in Path().glob('*.md'):
        for link in re.findall(r'\]\((<?[^)\n]+>?)\)',f.read_text('utf-8-sig')):
            href=unquote(link.strip('<>').split('#')[0])
            if href and '://' not in href:
                assert Path(href).exists(), (f,href)
    with sync_playwright() as pw, tempfile.TemporaryDirectory() as temp:
        b=pw.chromium.launch(channel="chrome",headless=True)
        page=b.new_page(viewport={'width':1440,'height':820},offline=True)
        errors=[]
        page.on('pageerror',lambda e:errors.append(str(e)))
        page.on('requestfailed',lambda req:errors.append(req.url))
        page.goto(Path('index.html').resolve().as_uri())
        assert page.locator('article').count()==baseline_count
        assert all(Path(x).is_file() for x in page.locator('a').evaluate_all("els=>els.map(e=>e.getAttribute('href'))"))
        page.get_by_role('searchbox').fill('P18')
        assert page.locator('article:visible a[href="P18_so_do.html"]').count()>=1
        page.locator('nav a[href="P18_so_do.html"]').click()
        page.wait_for_function('window.ready')
        labels = 0
        for k,p in specs.items():
            labels += check_browser(page,k,p,temp)
            print(k,len(p['nodes']),len(p['edges']),hashlib.sha256(Path('data',k+'.json').read_bytes()).hexdigest()[:12],flush=True)
        assert not errors,errors
        print("Nhãn ngoài đã kiểm tra",labels)
        b.close()
    print('OK',len(specs),'sơ đồ,',len(paths),'tệp BPMN,',len({s for p in specs.values() for s in p['sources']}),'tệp nguồn đối chiếu')

if __name__=='__main__':
    main()
