"""Thân báo cáo, ghép bằng hai đoạn đánh dấu công thức và kết quả."""
from pathlib import Path
import csv,re
from docx import Document
from docx.shared import Cm, Pt, RGBColor
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from PIL import Image, ImageDraw, ImageFont
from io import BytesIO
B=Path(__file__).resolve().parent
V=B.parent/'so_lieu/bang/v3'
def data(k):
    with (V/f'BANG-{k:02}_hien_thi.csv').open(encoding='utf-8-sig') as f:
        return list(csv.DictReader(f))
def fix(s,cl=False):
    s=s.replace('du_lieu/tap_S/S1.csv và S2.csv','hai tệp CSV thuộc du_lieu/tap_S').replace('du_lieu/tap_S/S1.csv','Mô phỏng A').replace('cân bằng tải S2','cân bằng tải CL2')
    s=re.sub(r'\bS([1-5])\b',lambda m:'CL'+m[1] if cl or int(m[1])>2 else 'Mô phỏng '+'AB'[int(m[1])-1],s)
    s=s.replace('tập Mô phỏng','Mô phỏng').replace('KC-14','KC‑14')
    return re.sub(r'(?<!py )(?<![\w.])-\s*(?=\d)','−',s)
def replace(p,s):
    if p.text==s:return
    if not p.runs:p.add_run()
    p.runs[0].text=s
    for r in p.runs[1:]:r._r.getparent().remove(r._r)
def diagram():
    im=Image.new('RGB',(1680,530),'white')
    g=ImageDraw.Draw(im)
    def text(x,y,s,size=34,strong=False,c='#153451'):
        font=ImageFont.truetype('C:/Windows/Fonts/arial'+('bd' if strong else '')+'.ttf',size)
        g.text((x,y),s,font=font,fill=c,anchor='mm')
    for x,y,w,h,title,body,dark in [
        (10,25,370,456,'Lọc cặp',['Cùng dự án','Đủ kỹ năng','Còn giờ trống'],False),
        (450,25,375,207,'Dự báo giờ',['Thời lượng dự kiến'],False),
        (450,274,375,207,'Dự báo trễ',['Xác suất trễ hạn'],False),
        (895,25,365,456,'Xếp cả đợt',['HiGHS','Xét giới hạn giờ','Giảm tổng điểm'],True),
        (1330,25,340,456,'Duyệt lịch',['Xem tải','Xử lý việc','chưa giao'],False)]:
        g.rounded_rectangle((x,y,x+w,y+h),22,fill='#0C6470' if dark else '#EAF3F5')
        text(x+w//2,y+65,title,38,True,'white' if dark else '#0C6470')
        for i,a in enumerate(body):text(x+w//2,y+(144 if len(body)==1 else 190+80*i),a,33,False,'white' if dark else '#153451')
    for x,y in [(380,129),(380,377),(825,129),(825,377),(1260,251)]:
        g.line((x,y,x+48,y),fill='#0C6470',width=7)
        g.polygon([(x+45,y-15),(x+45,y+15),(x+67,y)],fill='#0C6470')
    buf=BytesIO()
    im.save(buf,'PNG')
    buf.seek(0)
    return buf
def grid(d,before,rows,widths,fs=9):
    t=d.add_table(rows=len(rows),cols=len(widths))
    t.autofit=False
    t.alignment=1
    before.addprevious(t._tbl)
    for col,w in zip(t.columns,widths):col.width=Cm(w)
    for i,(r,values) in enumerate(zip(t.rows,rows)):
        prop=r._tr.get_or_add_trPr()
        prop.append(OxmlElement('w:cantSplit'))
        if i==0:prop.append(OxmlElement('w:tblHeader'))
        for j,(c,w,v) in enumerate(zip(r.cells,widths,values)):
            c.width=Cm(w)
            sh=OxmlElement('w:shd')
            sh.set(qn('w:fill'),'143C58' if not i else ('E7F3F4' if i%2 else 'F5F8FA'))
            c._tc.get_or_add_tcPr().append(sh)
            c.vertical_alignment=1
            p=c.paragraphs[0];p.alignment=0 if not j else 1
            pf=p.paragraph_format
            pf.first_line_indent=Cm(0);pf.line_spacing=1.04
            pf.space_before=pf.space_after=Pt(4)
            pf.keep_with_next=not i
            run=p.add_run(v);run.font.size=Pt(fs);run.font.name='Arial'
            run.bold=not i
            run.font.color.rgb=RGBColor.from_string('FFFFFF' if not i else '153451')
    return t
def illustration(d,a):
    def p(s,caption=False):
        z=a.insert_paragraph_before(s)
        if caption:
            r=z.runs[0];r.bold=True;r.font.size=Pt(11);r.font.color.rgb=RGBColor.from_string('0C6470')
            z.paragraph_format.keep_with_next=True
        return z
    p('4.15. Xếp bốn việc cho ba người').style='Heading 2'
    p('Hình 4.1. Từ danh sách cặp hợp lệ đến lịch trình duyệt',True)
    pic=p('');pic.add_run().add_picture(diagram(),width=Cm(15.8))
    pic.alignment=1;pic.paragraph_format.first_line_indent=Cm(0)
    p('Mỗi người còn tám giờ. Với đầu vào giả định, mọi cặp hợp lệ có xác suất trễ 12,5%. Mỗi việc được giao vì thế chịu thêm 8 × 0,125 = 1 giờ quy đổi. Chỉ Nam đủ điều kiện sửa lỗi thanh toán.')
    p('Bảng 4.1. Điểm từng cặp trước khi phạt tải và việc chưa giao',True)
    grid(d,a._p,[['Việc','Mai','Nam','Lan','CL3','CL4'],['Giao diện','5','5','7','Nam','Mai'],['Báo cáo','7','7','5','Lan','Lan'],['Tài liệu','5','6','7','Mai','Mai'],['Lỗi thanh toán','—','9','—','Chưa giao','Nam']],[3.9,2,2,2,3,3],10)
    p('CL3 xét từ trên xuống. Nam đứng đầu việc giao diện với điểm xếp hạng 0,90, cao hơn Mai (0,80). Sau khi nhận việc, Nam chỉ còn bốn giờ. CL4 giao giao diện cho Mai với cùng chi phí, giữ đủ tám giờ cho Nam. Mai làm thêm tài liệu, Lan làm báo cáo.')
    p('Bảng 4.2. Tính tổng theo (4.4), đơn vị giờ quy đổi',True)
    grid(d,a._p,[['Lịch','Giờ','Phạt trễ','Phạt tải','Chưa giao','Tổng'],['CL3','12','3 × 1','10 × 0,5','1 × 10.000','10.020'],['CL4','20','4 × 1','10 × 1','0','34']],[2,1.7,2.9,3,3.5,2.9],10)
    p('Giao đủ việc buộc Nam nhận lỗi thanh toán, nên tải lớn nhất ít nhất bằng 1. Tổng điểm cặp nhỏ nhất là 5 + 5 + 5 + 9 = 24. CL4 đạt cả hai cận. Bất kỳ lịch bỏ việc nào cũng chịu ít nhất 10.000 điểm. Ví dụ này dùng bộ giải thật với dữ liệu giả định trong thuc_nghiem/VD-MINH-HOA.')
    p('[[FORMULAS]]')
def build():
    d=Document(B/'BAO_CAO_NGHIEN_CUU_PCTU.docx')
    q=d.paragraphs
    assert len(q)==431 and q[213].text.startswith('Chương 5')
    for i,im in enumerate(list(d.inline_shapes),1):
        old=im._inline.graphic.graphicData.pic.blipFill.blip
        rid,part=d.part.get_or_add_image(str(B/f'hinh/v3/HINH-{i:02}.png'))
        old.embed=rid
        im.height=int(im.width*part.px_height/part.px_width)
    changes={
        104:'y = 1 nếu end > due, ngược lại y = 0.     (4.9)',
        106:'D = ⌈(t + L) / 8⌉. Trễ khi D > d.     (3.2)',
        158:'Hai tập dữ liệu là Mô phỏng A và Mô phỏng B. Các chiến lược dưới đây được ký hiệu CL1 đến CL5.',
        159:'Chưa có lịch sử vận hành đủ điều kiện đối chứng. CL1 chọn ngẫu nhiên trong số người đủ điều kiện và còn đủ giờ. CL2 chọn người có tỷ lệ tải dự báo đã giao thấp nhất. Cả hai xét tuần tự nên phụ thuộc thứ tự việc.',
        153:'HiGHS qua scipy.optimize.milp [15] nhận hàm tuyến tính, cận biến, điều kiện nguyên và các bất đẳng thức. Nền tảng chia nhánh và giới hạn được trình bày trong [32].',
        169:'Ridge [1] tối thiểu hóa sai số bình phương có phạt (4.5). Khi đã định tâm dữ liệu, phương trình chuẩn là (XᵀX + αI)β = Xᵀr, tương đương dạng ước lượng trong [1]. Đổi dự báo về giờ trước khi tính MAE (4.6).',
        174:'Hồi quy logistic [27] cho xác suất trễ p. Brier (4.7) dùng một lớp. Bản gốc [28] cộng cả hai lớp nên cho giá trị gấp đôi. Với tần suất trễ q và dự báo hằng p, nhóm nghiên cứu tự khai triển trung bình sai số bình phương như sau.',
        176:'q(1 − p)² + (1 − q)p² = q − 2pq + p² = (p − q)² + q(1 − q).   (4.8)',
        228:'Bảng 5.2. Kỳ kiểm tra sau hiệu chỉnh xác suất của B1, M1 và M2',
        229:'Nguồn BANG-03, gồm mốc bản 3. ROC là ROC-AUC. B0 là quy tắc cơ sở. Mốc hằng dùng tỷ lệ trễ của kỳ kiểm tra để mô tả. Dấu gạch ngang chỉ ô không báo cáo.',
        245:'Nguồn BANG-04 bản 3. Hai cột cuối là chênh lệch phần trăm so với CL5. Cột tổng tính đủ chi phí. Cột giờ + trễ chỉ tính giờ thực cộng 8 lần số việc trễ, giữ nguyên lịch từng bên và lấy trung bình tỷ lệ từng lượt.',
        266:'Bảng 5.6. Thời gian và khoảng cách tối ưu của CL4 theo quy mô',
        267:'Nguồn BANG-06 bản 3. Mỗi dòng gồm năm lần chạy. Cột ≥ 60 đếm lượt đo từ 60 giây. Hai cột cuối là MIP gap trung bình và lớn nhất (%), so nghiệm với cận của HiGHS. Cả 90 lượt dừng ở giới hạn tìm kiếm, không lượt nào chuyển sang phương án dự phòng.',
        270:'Nguồn HINH-06. Lặp mẫu người và việc của cùng một tuần. Giới hạn một nút có thể kết thúc tìm kiếm trước mốc 60 giây.',
        271:'Với 120 người và 500 việc, cả mười lượt đo đều đạt ít nhất 60 giây tính cả chi phí ngoài bộ giải. MIP gap trung bình là 56,991% ở Mô phỏng A và 94,536% ở Mô phỏng B. Ở 60 người và 200 việc, mức tương ứng là 39,990% và 17,165%. Còn nhiều bất định về chất lượng nghiệm.',
        283:'Bảng 5.8. Kỳ kiểm định trước hiệu chỉnh xác suất, Brier và số nhãn khác trễ hạn',
        411:'Đối chiếu hồ sơ gốc qua bao_cao/CHI_MUC_SO_LIEU.md. Các bảng bổ sung lấy từ so_lieu/bang/v3. Chạy py -3.11 -m kiem_chung.bang_v3 từ thư mục nghiên cứu sau khi tạo kết quả thực nghiệm và bản tái lập độc lập.'}
    for i in [*range(43),*range(368,401)]:
        q[i]._p.getparent().remove(q[i]._p)
    q[401]._p.getparent().remove(q[401]._p)
    for i,p in enumerate(q):
        if p._p.getparent() is None or not p.text.strip():continue
        s=changes.get(i,p.text)
        for x,y in [('[14]','[31]'),('[16]','[36]'),('[18]','[37]'),('[13]','[39]'),('McNemar cho','McNemar [38] cho'),('Hiệu chỉnh Holm theo','Hiệu chỉnh Holm [36] theo'),('Hồi quy logistic có','Hồi quy logistic [27] có'),('tương ứng không [5]','tương ứng không [5, 35]'),('Nghiên cứu dùng AP để tính PR-AUC.','AP theo (4.16) dùng tổng có trọng số, không nội suy hình thang trên đường PR [29].'),('Rừng ngẫu nhiên [2]','Rừng ngẫu nhiên [2] theo (4.11)'),('Brier đo','Brier (4.7) đo'),('Tăng cường theo gradient [3]','Tăng cường theo gradient [3, 30] theo (4.12)'),('trung vị giờ công','trung vị giờ công'),('mất mát của','mất mát của'),('Hàm hiệu chỉnh logistic','Hàm hiệu chỉnh sigmoid [35]'),('McNemar và','McNemar [38] và')]:
            s=s.replace(x,y)
        if i==148:s='Thiết kế của PCTU     •     '+s
        if '322,0%' in s:s+=' Khi chỉ chấm giờ và trễ, khoảng cách còn 83,411%.'
        if i==70:s=s.replace('Tăng cường theo gradient [3, 30] theo (4.12)','Phương pháp tăng cường gradient (4.12) [3, 30]')
        if i==71:s+=' Xem (4.13).'
        if i==133:s=s.replace('Wilcoxon gh?p','Wilcoxon [37] gh?p')
        if i==74:s+=' Xem (4.14) v? (4.15).'
        if i==177:s+=' Trong 192 vi?c ki?m tra c?a M? ph?ng A c? 57 vi?c tr?. D?ng q = 57/192 ? 0,297 th? m?c h?ng q(1 ? q) ? 0,209.'
        if i==230:s+=' ?i?m Brier 0,028 c?a B1 ? M? ph?ng A d?ng k? ki?m tra sau hi?u ch?nh. M?c 0,017 trong B?ng 5.8 d?ng k? ki?m ??nh tr??c hi?u ch?nh.'
        replace(p,fix(s))
    tables=d.tables
    for i,t in enumerate(tables):
        rows=[[fix(c.text,i==5 and j==1) for j,c in enumerate(r.cells)] for r in t.rows]
        widths=[[3.1,3,3.3,3.3,3.3],[3,2,2,2,2,2,3],[3.1,1.7,5.5,2.8,2.9],[3.2,2,2,2,2,2.4,2.4],[3,1.3,2,1.8,1.9,1.8,2,2.2],[3.1,1.9,2.4,2.4,3.1,3.1],[3.2,4,2.8,3,3],[3,1.7,1.5,2.2,1.7,1.8,2,2.1],[4.2,3,2.9,3,2.9],[4,3,1.5,1.5,3,1.5,1.5],[4,3,3,3,3],[3.1,5.7,4,3.2]][i]
        if i==3:
            m={(r['tap'],r['chi_so']):r['gia_tri_moc'] for r in data(3)}
            for j in (5,1):
                k=rows[j][0]
                rows.insert(j,[k,'Hằng',m[k,'AP'],'—','—',m[k,'Brier'],'—'])
        if i==4:
            rows=[['Tập','Mã','Giờ','Trễ','Quá tải','Còn lại','Tổng %','Giờ + trễ %']]+[[r[x] for x in 'tap cl hours late overloaded unassigned gap gap_gio_tre'.split()] for r in data(4)]
        if i==7:
            rows=[['Tập','Người','Việc','Giây','≥ 60','Dự phòng','TB %','Max %']]+[[r[x] for x in 'tap nguoi viec giay giay_tu_60 so_lan_fallback mip_gap_tb_pct mip_gap_max_pct'.split()] for r in data(6)]
        grid(d,t._tbl,rows,widths,8.5 if i in (4,7) else 9.5)
        t._tbl.getparent().remove(t._tbl)
    illustration(d,q[212])
    k=next(i for i,p in enumerate(q) if i>213 and p.text.startswith('Chương 6'))
    q[k-1].insert_paragraph_before('[[RESULTS]]')
    return d
if __name__=='__main__':
    d=build()
    txt='\n'.join([p.text for p in d.paragraphs]+[c.text for t in d.tables for r in t.rows for c in r.cells])
    print(len(d.paragraphs),len(d.tables),len(d.inline_shapes),re.findall(r'.{0,45}\bS[0-5]\b.{0,50}',txt))
    print([p.text for p in d.paragraphs if '[[' in p.text or p.text.startswith('4.1') or 'CL' in p.text])
    d.save(BytesIO())




