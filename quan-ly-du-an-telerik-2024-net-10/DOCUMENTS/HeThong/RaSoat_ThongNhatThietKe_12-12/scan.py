import json,re,os,collections
FE='/Users/hidayapplestore/rose/quan-ly-du-an/PROJECTBASE/FE'
d=json.load(open('/private/tmp/claude-501/s/702988175482/scratchpad/rs/map.json'))
HEX=re.compile(r'#[0-9a-fA-F]{3}(?:[0-9a-fA-F]{3})?(?:[0-9a-fA-F]{2})?\b')
COLPROP=re.compile(r'(?:color|background(?:-color)?|border(?:-[a-z]+)?|fill|stroke|box-shadow|outline|stop-color)\s*:\s*([^;"\'}{]*)',re.I)
JSCOL=re.compile(r'''['"](#[0-9a-fA-F]{6}|#[0-9a-fA-F]{3}|rgba?\([^)]*\))['"]''')
def hardcolors(line):
    n=0
    for m in COLPROP.finditer(line):
        v=m.group(1)
        v2=re.sub(r'var\(--[\w-]+\s*,[^()]*(?:\([^)]*\))?[^()]*\)','',v)  # strip var fallback
        if HEX.search(v2) or re.search(r'rgba?\(',v2): n+=1
    n+=len([x for x in JSCOL.findall(line)])
    return n
PAT={
 'has':re.compile(r':has\('),
 'fa6':re.compile(r'\bfa-(?:solid|regular|light|thin|duotone|sharp|xmark|magnifying-glass|pen-to-square|trash-can|circle-check|circle-xmark|floppy-disk|arrow-rotate|gear\b|house\b|file-pdf\b)'),
 'otherIcon':re.compile(r'\b(?:bi bi-|material-icons|ki-(?:duotone|outline|solid)|glyphicon)'),
 'btnDanger':re.compile(r'\bbtn-(?:danger|warning)\b'),
 'gridH':re.compile(r'(?:kendoGrid|Grid<|\.Grid\().{0,0}|height\s*:\s*(\d{2,3})\s*(?:px)?\s*,'),
 'fixH':re.compile(r'(?:max-)?height\s*:\s*(\d{3})px'),
 'nho':re.compile(r'localStorage|sessionStorage|sbNho\b|SBNho'),
 'suaTaiCho':re.compile(r'editable\s*:|contenteditable|inCell|incell|sb-cc-suanhanh|sbBangExcel|SBBangExcel|sb-bang-excel|sb-kh-excel|dblclick|sửa tại chỗ|suaTaiCho',re.I),
 'hangLoat':re.compile(r'selectable|hàng loạt|hangloat|chọn tất cả|checkAll|chkAll|chk-all|chon-tat-ca|ChonTatCa|persistSelection',re.I),
 'phim':re.compile(r'ctrlKey|metaKey|key\s*===?\s*[\'"](?:Enter|Escape|s|k)[\'"]|keyCode\s*===?\s*(?:13|27)'),
 'popup':re.compile(r'kendoWindow\(|\.modal\(\s*[\'"]show|sbPopup\(|SBMau\.mo|openPopup\(',re.I),
 'thuGon':re.compile(r'fa-ellipsis|⋯|Xem thêm|dropdown-menu'),
 'theSo':re.compile(r'sb-the-so|the-so|sbm-the|sbm-so|kpi|thẻ số|stat-card|card-so|sb-dem|so-tong|tong-so|badge',re.I),
 'ngoaiLe':re.compile(r'chờ duyệt|cho-duyet|choDuyet|chờ bạn|chờ tôi|cho-ban|quá hạn|quahan|qua-han|sắp hết hạn|sắp đến hạn|sap-han|ngoại lệ|cảnh báo|canhbao|canh-bao|sai sót|saisot|thiếu|chưa duyệt|chưa xử lý|cần xử lý',re.I),
 'kendo':re.compile(r'kendoGrid|Kendo\(\)\.Grid|SBMau|sbm-|sb-bang-excel|SBBangExcel'),
 'tuVeBang':re.compile(r'[\'"`]<table'),
 'media':re.compile(r'@media[^{]*max-width'),
 'style':re.compile(r'<style'),
 'sbNhac':re.compile(r'sbNhac|THONGBAO_NHACVIEC|thongbao-nhac|chuông|sbChuong|NhacCuaToi',re.I),
 'emptyMsg':re.compile(r'Không có dữ liệu|noRecords|sbRong'),
}
out=[]
for r in d:
    st=collections.Counter(); ev=collections.defaultdict(list); css_lines=0; own_lines=0
    for f in r['files']+[v for v in r['views'] if v not in r['files']]:
        p=FE+'/'+f
        if not os.path.exists(p) or 'ErrorPartial' in f or 'UploadFileBase' in f or '_TepDaXoa' in f: continue
        lines=open(p,encoding='utf-8',errors='ignore').read().split('\n')
        own_lines+=len(lines)
        incss=f.endswith('.css'); instyle=False
        for i,l in enumerate(lines,1):
            if '<style' in l: instyle=True
            if '</style' in l: instyle=False
            if incss or instyle: css_lines+=1
            h=hardcolors(l)
            if h:
                st['mau']+=h
                if len(ev['mau'])<3: ev['mau'].append(f'{f}:{i}')
            for k,pt in PAT.items():
                if k=='gridH': continue
                if k in('has',) and not (incss or instyle): continue
                if pt.search(l):
                    st[k]+=1
                    if len(ev[k])<2: ev[k].append(f'{f}:{i}')
    r2=dict(r); r2['st']=dict(st); r2['ev']=dict(ev); r2['css_lines']=css_lines; r2['own_lines']=own_lines
    out.append(r2)
json.dump(out,open('/private/tmp/claude-501/s/702988175482/scratchpad/rs/scan.json','w'),ensure_ascii=False,indent=1)
print('%-34s %5s %5s %4s %3s %3s %3s %3s %3s %3s %3s %3s %3s'%('ten','lines','css','mau','has','fa6','nho','sua','hl','the','ngl','nha','kdo'))
for r in out:
    s=r['st'];print('%-34s %5d %5d %4d %3d %3d %3d %3d %3d %3d %3d %3d %3d'%(r['ten'][:34],r['own_lines'],r['css_lines'],s.get('mau',0),s.get('has',0),s.get('fa6',0),s.get('nho',0),s.get('suaTaiCho',0),s.get('hangLoat',0),s.get('theSo',0),s.get('ngoaiLe',0),s.get('sbNhac',0),s.get('kendo',0)))
