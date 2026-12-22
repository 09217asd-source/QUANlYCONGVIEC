import os,re,json,glob
FE='/Users/hidayapplestore/rose/quan-ly-du-an/PROJECTBASE/FE'
MENU='/Users/hidayapplestore/Library/Application Support/Claude/side-session-notes/local_0da1d952-5ec3-4b7c-bc11-6bc871d7e2c6/menu_prod_hien_1212.txt'
rows=[]
for ln in open(MENU,encoding='utf-8').read().splitlines()[1:]:
    p=[x.strip() for x in ln.split('|')]
    if len(p)>=6 and p[3]: rows.append(dict(goc=p[0],nhom=p[1],ten=p[2],ctl=p[3],act=p[4],cn=p[5]))
# extra screens
extra=[('Trang chủ','home','index'),('Popup công việc','quanlycongviec','popupview'),('Popup dự án','quanlyduan','showupdatepopup'),('Popup nhân sự','thongtinnhansu','xemnhanh'),('Trang QR chấm công','chamcongnhanvien','chamnhanh')]
for t,c,a in extra: rows.append(dict(goc='(ngoài menu)',nhom='Màn chính',ten=t,ctl=c,act=a,cn=''))
ctlfiles={}
for f in glob.glob(FE+'/Controllers/**/*.cs',recursive=True):
    b=os.path.basename(f)
    m=re.match(r'(\w+?)Controller(\..*)?\.cs$',b)
    if m: ctlfiles.setdefault(m.group(1).lower(),[]).append(f)
allviews=glob.glob(FE+'/Views/**/*.cshtml',recursive=True)
def find_action_view(c,a):
    files=ctlfiles.get(c,[])
    views=[]
    for f in files:
        s=open(f,encoding='utf-8',errors='ignore').read()
        for m in re.finditer(r'public\s+(?:async\s+)?[\w<>\.]+\s+'+a+r'\s*\(',s,re.I):
            body=s[m.end():m.end()+3000]
            # cut at next 'public '
            nx=body.find('\n        public ')
            if nx>0: body=body[:nx]
            for v in re.findall(r'View\(\s*"([^"]+)"',body):
                views.append(v)
            if re.search(r'View\(\s*\)|View\(\s*[a-z]\w*\s*\)',body): views.append('@default')
    out=[]
    for v in views:
        if v=='@default' or not v.startswith('~'):
            name=a if v=='@default' else v
            if name.endswith('.cshtml'): name=name[:-7]
            cand=[x for x in allviews if os.path.basename(x).lower()==name.lower()+'.cshtml' and os.path.basename(os.path.dirname(x)).lower()==c]
            out+=cand
        else:
            p=FE+v[1:]
            if os.path.exists(p): out.append(p)
    if not out:
        out=[x for x in allviews if os.path.basename(x).lower()==a+'.cshtml' and os.path.basename(os.path.dirname(x)).lower()==c]
    return files,sorted(set(out))
def deps(view,depth=0,seen=None):
    seen=seen if seen is not None else set()
    if view in seen or not os.path.exists(view): return seen
    seen.add(view)
    s=open(view,encoding='utf-8',errors='ignore').read()
    for r in re.findall(r'(?:src|href)="~?(/(?:js|css)/[^"?]+)',s):
        seen.add(FE+'/wwwroot'+r)
    if depth<2:
        for pn in re.findall(r'(?:Partial(?:Async)?\(\s*|<partial\s+name=)"([^"]+)"',s):
            if pn.startswith('~'): p=FE+pn[1:]
            else:
                p=os.path.join(os.path.dirname(view),pn+('' if pn.endswith('.cshtml') else '.cshtml'))
                if not os.path.exists(p):
                    c=[x for x in allviews if os.path.basename(x).lower()==os.path.basename(pn).lower()+('.cshtml' if not pn.endswith('.cshtml') else '')]
                    p=c[0] if len(c)==1 else p
            deps(p,depth+1,seen)
    return seen
COMMON={'site.js','layout-2.js','sb-chuan-giao-dien.css','sb-theme-chuan.css'}
OV={('xulycongviec','menubaocaonhanh'):['Views/NghiepVu/XuLyCongViec/BaoCaoNhanh.cshtml'],
('nhansuchinhly','index'):['Views/NhanSuDuAn/Index.cshtml'],
('chamcongnhansuchinhly','index'):['Views/ChamCongNhanSuDuAn/IndexNew.cshtml'],
('kehoach','lapmoi'):['@chiphiduan/indexnew'],
('chiphiduan','congno'):['@dashboardtaichinh/index'],
('thongtintaisan','khauhao'):['Views/QuanLyTaiSan/ThongTinTaiSan/PhanHe/KhauHao.cshtml'],
('thongtintaisan','baocao'):['@thongtintaisan/index'],
('tinhthanh','index'):['Views/DanhMuc/_DiaGioi.cshtml'],
('chamcongnhanvien','chamnhanh'):['Views/ChamCongNhanVien/ChamNhanhQr.cshtml'],
('quanlycongviec','popupview'):['Views/DuAn/QuanLyCongViec/PopupView.cshtml','Views/DuAn/QuanLyCongViec/PopupDetail.cshtml'],
('quanlyduan','showupdatepopup'):['Views/DuAn/QuanLyDuAn/PopupAddNew.cshtml','Views/DuAn/QuanLyDuAn/PopupView.cshtml','Views/DuAn/QuanLyDuAn/PopupDetail.cshtml'],
('thongtinnhansu','xemnhanh'):['Views/QuanLyNhanSu/ThongTinNhanSu/PopupView.cshtml','Views/QuanLyNhanSu/ThongTinNhanSu/PopupDetail.cshtml'],
}
res=[]
for r in rows:
    k=(r['ctl'],r['act'].lower())
    if k in OV:
        views=[];files=ctlfiles.get(r['ctl'],[]) or ctlfiles.get(r['ctl'].replace('chinhly','duan'),[])
        for v in OV[k]:
            if v.startswith('@'):
                c,a=v[1:].split('/'); f2,v2=find_action_view(c,a); views+=v2; files=files+f2
            else: views.append(FE+'/'+v)
    else:
        files,views=find_action_view(r['ctl'],r['act'].lower())
    sib=[]
    for v in views:
        dd=os.path.dirname(v)
        if not os.path.basename(v).lower().startswith('index'): continue
        if not dd.endswith('/Views/Shared') and not dd.endswith('/Views/Home'):
            sib+=[x for x in glob.glob(dd+'/Popup*.cshtml') if 'bk' not in x.lower() and 'old' not in x.lower() and '-v1' not in x]
    views=sorted(set(views)|set(sib))
    d=set()
    for v in views: deps(v,0,d)
    d={x for x in d if os.path.exists(x) and os.path.basename(x) not in COMMON and '/lib/' not in x}
    r['ctlfiles']=[os.path.relpath(f,FE) for f in files]
    r['views']=[os.path.relpath(v,FE) for v in views]
    r['files']=sorted(os.path.relpath(x,FE) for x in d)
    res.append(r)
json.dump(res,open('/private/tmp/claude-501/s/702988175482/scratchpad/rs/map.json','w'),ensure_ascii=False,indent=1)
miss=[r for r in res if not r['views']]
print(len(res),'missing views',len(miss))
for r in miss: print(' ',r['ten'],r['ctl'],r['act'],r['ctlfiles'][:2])
