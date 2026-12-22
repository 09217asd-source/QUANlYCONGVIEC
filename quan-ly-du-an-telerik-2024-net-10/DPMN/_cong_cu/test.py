"""Kiểm tra dữ liệu, BPMN 2.0 và tất cả lựa chọn trên trình xem ngoại tuyến."""
from collections import Counter
import hashlib, json, os, re, tempfile
from pathlib import Path
import xml.etree.ElementTree as ET
from urllib.parse import unquote
from playwright.sync_api import sync_playwright

os.chdir(Path(__file__).resolve().parents[1])
keys = [f'P{n:02}' for n in range(27)]
specs = {k: json.loads(Path('data', k+'.json').read_text('utf-8-sig')) for k in keys}
for pattern in ('data/P*.json','P*.bpmn','P*_so_do.html','P[0-9][0-9].md'):
    assert sorted(f.name[:3] for f in Path().glob(pattern)) == keys, pattern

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
    reviews = [line.split('|') for line in Path('REVIEW.md').read_text('utf-8-sig').splitlines()
               if line.startswith(f'| [{k}](data/{k}.json) |')]
    assert reviews and [x.strip() for x in reviews[-1][3:5]] == [digest, 'Đạt'], (k,digest)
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
    blocks = md.split('## Đối chiếu mã nguồn')[0].split('### ')[1:]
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
    if k in ('P03','P04','P17','P21','P22','P23','P24','P25','P26'):
        assert {f'P{i}_so_do.html' for i in range(21,27)}-{k+'_so_do.html'} <= set(page.locator('aside a').evaluate_all("a=>a.map(e=>e.getAttribute('href'))")),k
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
    lookup = Path('DOI_CHIEU_NGUON.md').read_text('utf-8-sig').split('## Nguồn liên quan')[0]
    paths = re.findall(r'\]\(\.\./(PROJECTBASE/BE/Controllers/[^)]+\.cs)\)',lookup)
    assert Counter((Path('..')/s).resolve() for s in paths)==Counter(f.resolve() for f in Path('../PROJECTBASE/BE/Controllers').rglob('*.cs'))
    for f in Path().glob('*.md'):
        for link in re.findall(r'\]\((<?[^)\n]+>?)\)',f.read_text('utf-8-sig')):
            href=unquote(link.strip('<>').split('#')[0])
            if href and '://' not in href:
                from urllib.parse import urlsplit, parse_qs
                target = urlsplit(href)
                file = Path(target.path)
                assert file.exists(), (f,href)
                for linked_step in parse_qs(target.query).get('step', []):
                    assert linked_step in file.read_text(encoding='utf8'), (f,href,linked_step)
    with sync_playwright() as pw, tempfile.TemporaryDirectory() as temp:
        b=pw.chromium.launch(channel="chrome",headless=True)
        page=b.new_page(viewport={'width':1440,'height':820},offline=True)
        errors=[]
        page.on('pageerror',lambda e:errors.append(str(e)))
        page.on('requestfailed',lambda req:errors.append(req.url))
        page.goto(Path('index.html').resolve().as_uri())
        assert page.locator('article').count()==len(specs)
        assert all(Path(x).is_file() for x in page.locator('a').evaluate_all("els=>els.map(e=>e.getAttribute('href'))"))
        page.get_by_role('searchbox').fill('P18')
        assert page.locator('article:visible a[href="P18_so_do.html"]').count()>=1
        page.locator('nav a[href="P18_so_do.html"]').click()
        page.wait_for_function('window.ready')
        labels = 0
        for k,p in specs.items():
            labels += check_browser(page,k,p,temp)
            print(k,len(p['nodes']),len(p['edges']),hashlib.sha256(Path('data',k+'.json').read_bytes()).hexdigest()[:12],flush=True)
        journeys = [
            '21.10 25.1 25.2 25.3 25.4 25.5 25.6 25.7 25.8 25.9 25.10 25.12 22.1 22.2 22.12 23.1 23.2 23.3 23.4 24.1 24.2 24.3 24.4 24.5 24.16 24.17 23.5 23.6 23.7 23.8 23.15 23.16 22.16',
            '22.12 26.1 26.2 26.3 26.4 26.5 26.6 26.7 26.8 26.12 26.7 26.9 26.10 26.11 26.12 26.13 26.14 26.15 17.1',
            '23.10 24.3 24.4 24.5 24.16 24.17 23.11 23.12 23.13 23.14 23.17 23.16',
            '24.1 24.2 24.6 24.7 24.8 24.9 24.13 24.14 24.16 24.17 23.5']
        for journey in journeys:
            last=None
            for point in journey.split():
                key,n=point.split('.')
                key='P'+key
                step_id=step(int(n)-1)
                if not last:
                    page.goto(Path(key+'_so_do.html').resolve().as_uri()+'?step='+step_id)
                elif last!=key:
                    page.locator(f'#routes [data-to="{key}.{n}"]').click(timeout=3500)
                else:
                    page.locator('#desc button').filter(has_text='→ '+step_id+' ').click(timeout=3500)
                page.wait_for_function("([k,b])=>window.ready && p.id===k && document.querySelector('#desc small').textContent.startsWith(b)",arg=[key,step_id],timeout=5000)
                last=key
        print('Đã đi qua',len(journeys),'kịch bản trên trình xem')
        assert not errors,errors
        print("Nhãn ngoài đã kiểm tra",labels)
        b.close()
    print('OK',len(specs),'sơ đồ,',len(paths),'tệp controller,',len({s for p in specs.values() for s in p['sources']}),'tệp nguồn đối chiếu')

if __name__=='__main__':
    main()
