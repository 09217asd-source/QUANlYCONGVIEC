"""Dựng hai bản Word từ Markdown và CSV đã chốt. Python 3.11, python-docx, Pillow."""
import csv,re,shutil
from pathlib import Path
from docx import Document
from docx.shared import Cm,Pt,RGBColor
from docx.oxml import OxmlElement as E
from docx.oxml.ns import qn
from PIL import Image
D=Path(__file__).resolve().parent
S=D.parent/'so_lieu'
N=D/'nguon'
REPORT='BAO_CAO_NGHIEN_CUU_PCTU'
SHORT='CHEN_VAO_DO_AN'
def get(n):
    return list(csv.DictReader((S/'bang'/f'BANG-{n:02}_hien_thi.csv').open(encoding='utf-8-sig')))
def matrix(i):
    if i in ('10','11'):
        data=get(int(i))
        return [list(data[0])] + [list(r.values()) for r in data]
    if i=='ex':
        from itertools import islice
        from math import ceil
        with (D.parent/'du_lieu/tap_S/S1.csv').open(encoding='utf-8-sig') as fh:
            rows=[r for r in islice(csv.DictReader(fh),1056) if r['job'] in {'J37_08','J37_12'}]
        assert len(rows)==2
        table=[['Việc','E','t','L','D','d','Trễ']]
        for r in rows:
            days=ceil((float(r['hours'])+float(r['load']))/8)
            assert r['split']=='val' and int(r['late'])==int(days>int(r['days']))
            table.append([r['job'],r['estimate'].replace('.',','),r['hours'].replace('.',','),r['load'],str(days),r['days'],'Có' if int(r['late']) else 'Không'])
        return table
    n=int(i[0])
    data={(x['tap'],x['nhom'],x['mo_hinh'],x['chi_so']):x for x in get(n)}
    def cell(t,m,k,g='chinh',ci=False):
        r=data[t,g,m,k]
        return r['gia_tri']+(f" [{r['ci_duoi']} đến {r['ci_tren']}]" if ci else '')
    taps=['S1','S2']
    if i=='7':
        labels=[('hours_direct','Giờ thực hiện'),('estimate','Giữ dự toán'),('hours_residual','Chênh lệch'),('hours_ratio','Tỷ số'),('hours_log','Loga')]
        return [['Đích / mốc','MAE S1','p S1','MAE S2','p S2']]+[[name]+[cell(t,m,k,'val') if m!='hours_direct' or k=='mae' else '—' for t in taps for k in ['mae','p_holm']] for m,name in labels]
    if i=='8':
        labels=[('late_direct','Trễ hạn'),('late_ontime','Đảo đúng hạn'),('late_grace','Trễ > 1 ngày'),('late_over','Vượt dự toán')]
        return [['Đích học','S1 Brier','FP','FN','S2 Brier','FP','FN']]+[[name]+[cell(t,m,k,'val') for t in taps for k in ['brier','fp','fn']] for m,name in labels]
    if i=='1':return [['Tập','Học','Kiểm định','Kiểm tra','Trễ (%)']]+[[t]+[cell(t,m,'n_jobs') for m in ['train','val','test']]+[cell(t,'test','late_pct')] for t in taps]
    if i=='2':return [['Tập','Mã','MAE [KTC]','RMSE','R²']]+[[t,m,cell(t,m,'mae',ci=True),cell(t,m,'rmse'),cell(t,m,'r2')] for t in taps for m in 'B0 B1 B2 M1 M2 M3'.split()]
    if i=='3':return [['Tập','Mã','AP','ROC','F1','Brier','ECE']]+[[t,m]+[cell(t,m,k) for k in 'pr_auc roc_auc f1 brier ece'.split()] for t in taps for m in 'B0 B1 M1 M2'.split()]
    if i in ('4','4s'):return [['Tập','Mã','Giờ','Trễ','Quá tải','Còn lại','Gap (%)']]+[[t,m]+[cell(t,m,k) for k in 'hours late overloaded unassigned gap'.split()] for t in taps for m in ('S1 S2 S3 S4 S5' if i=='4' else 'S2 S3 S4').split()]
    if i=='4c':return [['Tập','So với','Δ giờ','Δ trễ','Δ quá tải','p quá tải']]+[[t,m]+[cell(t,'S4-'+m,k,'chenh_lech') for k in ['hours','late','overloaded']]+[cell(t,'S4-'+m,'overloaded_holm','kiem_dinh')] for t in taps for m in ['S2','S3']]
    if i=='5':return [['Tập','Kịch bản','Trễ','Quá tải','Còn lại']]+[[t,g]+[cell(t,'S4',k,g) for k in ['late','overloaded','unassigned']] for t in taps for g in ['L1_M10','L1_M50','C0.7','C1.1','E0.25']]
    if i=='6':return [['Tập','Người','Việc','S4 (s)','Greedy (s)','Dự phòng']]+[[t,str(n),str(j),cell(t,'S4','seconds',g),cell(t,'Greedy','seconds',g),cell(t,'S4','n_fallback',g)] for t in taps for n,j in [(20,50),(60,50),(120,500)] for g in [f'N{n}_K{j}']]
    raise ValueError(i)
def font(r,size=13,color='162831',bold=False):
    r.font.name='Times New Roman'
    r.font.size=Pt(size)
    r.font.bold=bold
    r.font.color.rgb=RGBColor.from_string(color)
    return r
def write(short=False):
    d=Document()
    d.core_properties.author='PCTU'
    d.core_properties.title='Phân công nhân sự tối ưu dựa trên dự báo'
    s=d.sections[0]
    s.page_width=Cm(21)
    s.page_height=Cm(29.7)
    s.top_margin=s.bottom_margin=s.right_margin=Cm(2)
    s.left_margin=Cm(3)
    s.header_distance=s.footer_distance=Cm(1)
    a=d.styles['Normal']
    font(a)
    a.paragraph_format.line_spacing=1.3
    a.paragraph_format.space_after=Pt(6)
    for idx in [1,2]:
        st=d.styles['Heading '+str(idx)]
        font(st,18 if idx==1 else 15,'123950' if idx==1 else '116358',True)
        st.paragraph_format.space_before=Pt(5)
        st.paragraph_format.space_after=Pt(7)
        st.paragraph_format.line_spacing=1.15
    font(s.header.paragraphs[0].add_run('P C T U      /      NGHIÊN CỨU PHÂN CÔNG NHÂN SỰ'),10,'106459',True)
    p=s.footer.paragraphs[0];p.alignment=2
    font(p.add_run('PCTU     •     '),11,'53636B')
    b=E('w:fldSimple');b.set(qn('w:instr'),'PAGE');p._p.append(b)
    def para(text,size=13,align=3,color='162831',bold=False):
        p=d.add_paragraph()
        p.alignment=align
        font(p.add_run(text),size,color,bold)
        return p
    def table(i):
        rows=matrix(i);c=len(rows[0])
        tb=d.add_table(rows=0,cols=c)
        tb.autofit=False
        widths={'10':[6,2.5,2.5,2.5,2.5],'11':[2.5,7.5,3,3],'2':[1.8,1.9,6.5,3,2.8],'3':[1.6,1.7,2.5,2.7,2.4,2.6,2.5],'4':[1.5,1.5,2.4,2.4,2.7,2.7,2.8],'4c':[1.6,2,2.3,2.5,3.4,4.2]}.get(i.rstrip('s'),[16/c]*c)
        for col,w in zip(tb.columns,widths):col.width=Cm(w)
        for j,row in enumerate(rows):
            rr=tb.add_row()
            tr=rr._tr.get_or_add_trPr();tr.append(E('w:cantSplit'))
            if j==0:tr.append(E('w:tblHeader'))
            for k,(cell,v) in enumerate(zip(rr.cells,row)):
                cell.width=Cm(widths[k])
                p=cell.paragraphs[0];p.alignment=1;p.paragraph_format.space_after=Pt(2)
                p.paragraph_format.space_before=Pt(2)
                font(p.add_run(v),13,'FFFFFF' if j==0 else '162831',j==0)
                h=E('w:shd');h.set(qn('w:fill'),'134F58' if j==0 else ('E8F2F1' if j%2 else 'F6F9F9'));cell._tc.get_or_add_tcPr().append(h)
    if not short:
        para('SMARTBEE    /    NGHIÊN CỨU ĐỘC LẬP',13,0,'136459',True).paragraph_format.space_before=Pt(90)
        para('Phân công nhân sự tối ưu\ndựa trên dự báo',29,0,'123950',True)
        para('Đánh giá PCTU trong lập kế hoạch kiểm toán',16,0,'116358')
        para('Phạm vi nghiên cứu',15,0,'116358',True).paragraph_format.space_before=Pt(75)
        para('Hai cơ chế mô phỏng giờ công và trễ hạn\nSo sánh chiến lược phân công theo đợt\nĐối chứng trên SiP, UCI và OSF',14,0)
        para('Chưa kiểm chứng trên dữ liệu vận hành SmartBee.',13,0,'6F4822',True).paragraph_format.space_before=Pt(55)
    files=[N/'chen.md'] if short else sorted(N.glob('[0-9]*.md'))
    blocks=[]
    for f in files:
        for r in f.read_text('utf-8-sig').splitlines():
            l=re.sub(r'<!--.*?-->','',r).strip()
            if l:blocks.append(l)
    if not short:
        d.add_page_break();d.add_heading('Mục lục',1)
        def items(ls):
            for title,pg in ls:
                p=para(title+'\t'+str(pg),12,0); p.paragraph_format.line_spacing=1.05
                p.paragraph_format.tab_stops.add_tab_stop(Cm(15.8),2,1)
                p.paragraph_format.space_after=Pt(1)
        page=3;heads=[];tables=[];figs=[]
        for l in blocks:
            if l.startswith('# '):
                heads.append((l[2:],page));page+=1
            if l=='---':page+=1
            if l.startswith('#n '):tables.append((l[3:],page-1))
            if l.startswith('%'):figs.append((l.split('|')[1],page-1))
        items(heads)
        for label,ix in [('Danh mục bảng',tables),('Danh mục hình',figs)]:
            if ix:d.add_heading(label,2);items(ix)
    for idx,l in enumerate(blocks):
        if l=='---':d.add_page_break()
        elif l.startswith('# '):
            if not short or idx:d.add_page_break()
            d.add_heading(l[2:],1)
        elif l.startswith('## '):d.add_heading(l[3:],2)
        elif l.startswith('#n '):para(l[3:],13,0,'134F58',True).paragraph_format.keep_with_next=True
        elif l.startswith('@'):table(l[1:])
        elif l.startswith('!'):para(l[1:],12,0,'435963')
        elif l.startswith('='):
            p=para('',13,1)
            for t in re.split('([ᵢⱼ]+)',l[1:]):
                if t and t[0] in 'ᵢⱼ':font(p.add_run(t.replace('ᵢ','i').replace('ⱼ','j'))).font.subscript=True
                else:font(p.add_run(t))
        elif l.startswith('%'):
            no,cap,h=l[1:].split('|')
            src=S/'hinh'/('HINH-'+no+'.png')
            (D/'hinh').mkdir(exist_ok=True)
            shutil.copy2(src,D/'hinh'/src.name)
            w,ht=Image.open(src).size
            p=d.add_paragraph();p.alignment=1
            p.add_run().add_picture(str(src),width=Cm(min(16,w/ht*float(h))))
            p.paragraph_format.keep_with_next=True
            para(cap,13,1,'134F58',True)
        else:
            p=para('',13,0 if l.startswith('[') else 3)
            for t in re.split('([ᵢⱼ]+)',l):
                if t and t[0] in 'ᵢⱼ':font(p.add_run(t.replace('ᵢ','i').replace('ⱼ','j'))).font.subscript=True
                else:font(p.add_run(t))
    d.save(D/((SHORT if short else REPORT)+'.docx'))
if __name__=='__main__':
    write()
    if (N/'chen.md').exists():write(True)
