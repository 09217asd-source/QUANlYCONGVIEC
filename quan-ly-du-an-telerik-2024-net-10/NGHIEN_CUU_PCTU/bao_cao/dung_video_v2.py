from pathlib import Path
import csv,json,io,sys
from docx import Document
from docx.shared import Cm,Pt,RGBColor
from docx.oxml import OxmlElement as E
from docx.oxml.ns import qn
D=Path(__file__).resolve().parent
R=D.parent
B=R/'so_lieu/bang'
V=R/'thuc_nghiem'
def rows(p):return list(csv.reader(p.read_text('utf-8-sig').splitlines()))
def read(p):return json.loads(p.read_text('utf-8-sig'))
def clock(t):return f'{t//60:02}:{t%60:02}'
def scenes():
 return [l.replace('@','Lan').replace('\\n','\n').split('|') for l in (D/'canh_v2.txt').read_text('utf-8-sig').splitlines()]
tex={
2:r'j^*=\arg\max_{j\in A_i} r_{ij}',
5:r'y_i=\mathbf{1}\{t_i>d_i\}',
6:r'\hat\beta=\arg\min_{\beta}\left[\sum_i(y_i-\beta_0-x_i^T\beta)^2+\alpha\|\beta\|^2\right]',
7:r'\hat h(x)=\frac{1}{B}\sum_{b=1}^B T_b(x)',
8:r'F_m(x)=F_{m-1}(x)+\nu h_m(x)',
9:r'\rho_\tau(u)=u(\tau-\mathbf{1}\{u<0\})',
10:r'\hat p=\frac{1}{1+\exp[-(\beta_0+\beta^Tx)]}',
11:r'\mathrm{MAE}=\frac{1}{n}\sum_i |y_i-\hat y_i|',
12:r'\min\;\sum_{ij}(\hat h_{ij}+\lambda H\hat p_{ij})x_{ij}+\mu L+M\sum_i u_i',
13:r'J=H_{\mathrm{tot}}+P_{\mathrm{late}}+\mu L+M U',
14:r'LB_{\mathrm{relax}}\geq J_{\mathrm{best}}\ \Rightarrow\ \mathrm{prune}',
15:r'w=\frac{n}{n+k}',
16:r'h=\max(0.5,a)e^{\sigma(0.6Z_i+0.8Z_{ij})},\quad y=\mathbf{1}\{h+B>8d\}',
17:r'CI_{95\%}=[Q_{0.025}(\Delta^*),Q_{0.975}(\Delta^*)]',
18:r'G=\frac{J_{\mathrm{PCTU}}-J_{\mathrm{oracle}}}{J_{\mathrm{oracle}}}'}
ex={2:'Giao diện • Nam dẫn đầu với 0,9. Nhận 4 giờ thì chỉ còn 4 giờ, thiếu chỗ cho lỗi cần 8 giờ.',
5:'Xong đúng hạn → nhãn 0. Xong sau hạn → nhãn 1. Xem thêm (4.10) về lịch sử.',
6:'Việc cuối • 2,156 + 1,065 × 4 − 0,160 × 2 ≈ 6,09 giờ. Tăng mức phạt từ 1 lên 10, dự báo còn 5,18 giờ.',
7:'Độ khó vượt 3 → lá 6 giờ. Rừng nhỏ cho (6 + 6 + 6) / 3 = 6 giờ.',
8:'Thực 6 giờ, khởi đầu 4 giờ. Vòng đầu 4 + 0,5 × 2 = 5. Vòng sau 5 + 0,5 × 0,5 = 5,25 giờ.',
9:'Thiếu 1 giờ chịu 0,9 điểm, thừa 1 giờ chịu 0,1. Việc cuối có ba mốc 2,875 • 3,875 • 6 giờ.',
10:'Điểm 0,764 + 0,575 × 4 − 0,823 × 2 cho khoảng 0,805. Sau phép chỉnh (4.15) còn 0,540. Đây là minh họa, chưa chứng minh cải thiện.',
11:'Dự báo 4, 6, 3. Thực tế 5, 8, 3. MAE = (1 + 2 + 0) / 3 = 1 giờ. Đổi thẻ sau khi ẩn công thức. Báo 0,8 và trễ thật, Brier = (0,8 − 1)² = 0,04.',
12:'Giao diện cho Mai có điểm 4 + 1 × 8 × 0,125 = 5. Chặn theo (4.1)–(4.3). Phạt tải 10 × L, mỗi việc chưa giao chịu 10.000 điểm.',
13:'Lần lượt • 12 + 3 + 5 + 10.000 = 10.020 điểm.\nCả đợt • 20 + 4 + 10 + 0 = 34 điểm.',
14:'Với lịch 34 điểm, nhánh có cận dưới 34 cũng có thể bỏ. Đây là ví dụ về điều kiện cắt, không phải nhật ký bộ giải.',
15:'Chọn k = 10. Khi n lần lượt là 0, 10 và 30, trọng số cá nhân là 0%, 50% và 75%.',
16:'B là giờ tồn trong cảnh này. Với hạn một ngày, tổng giờ đúng 8 vẫn kịp. Mở lần lượt a và σ cho A, B theo (4.20), rồi chuyển sang lịch biết trước (4.21).',
17:'Lấy mẫu lại 1.000 lần theo đơn vị của từng bảng. Giữ hai đầu phân vị 2,5% và 97,5%. Nếu khoảng đi qua 0, chưa xác định được chiều chênh lệch.',
18:'So điểm mục tiêu, không chia riêng số giờ. Dùng khoảng cách ở thẻ kết quả. Lịch biết trước vẫn bị chặn công suất theo giờ dự báo.'}
out=D/'KICH_BAN_VIDEO_PCTU_v2.docx'
ink='143350'
teal='006E70'
def shade(c,color):
 e=E('w:shd');e.set(qn('w:fill'),color);c._tc.get_or_add_tcPr().append(e)
def run(p,v,size=12,b=False,color=ink):
 r=p.add_run(str(v));r.bold=b;r.font.name='Arial';r.font.size=Pt(size);r.font.color.rgb=RGBColor.from_string(color);return r
def para(v,size=12,b=False,color=ink):run(d.add_paragraph(),v,size,b,color)
def page(title,tag='TRA CỨU   /   KHÔNG ĐỌC',first=False):
 if not first:d.add_page_break()
 para(tag,10,True,teal);para(title,21,True)
def grid(data,widths=None,size=10):
 t=d.add_table(rows=0,cols=len(data[0]));t.autofit=False
 for col,w in zip(t.columns,widths or [16/len(t.columns)]*len(t.columns)):col.width=Cm(w)
 for i,a in enumerate(data):
  row=t.add_row();pr=row._tr.get_or_add_trPr();pr.append(E('w:cantSplit'))
  if not i:pr.append(E('w:tblHeader'))
  for c,v in zip(row.cells,a):
   shade(c,ink if not i else ('E9F4F3' if i%2 else 'F3F6FA'))
   p=c.paragraphs[0];p.paragraph_format.space_before=Pt(4);p.paragraph_format.space_after=Pt(4)
   run(p,v,size,not i,'FFFFFF' if not i else ink)
 d.add_paragraph().paragraph_format.space_after=Pt(0)
 return t
def picture(p,i):
 from matplotlib.mathtext import math_to_image
 buf=io.BytesIO();math_to_image('$'+tex[i]+'$',buf,dpi=420,format='png',color='#006E70')
 from PIL import Image
 buf.seek(0);w,h=Image.open(buf).size;buf.seek(0);p.add_run().add_picture(buf,width=Cm(min(11.6,1.05*w/h)))
def render():
 global d
 d=Document();s=d.sections[0];s.page_width=Cm(21);s.page_height=Cm(29.7);s.left_margin=Cm(3);s.right_margin=s.top_margin=s.bottom_margin=Cm(2)
 st=d.styles['Normal'];st.font.name='Times New Roman';st.font.size=Pt(13);st.paragraph_format.line_spacing=1.15;st.paragraph_format.space_after=Pt(7)
 run(s.header.paragraphs[0],'PCTU     /     NGHIÊN CỨU PHÂN CÔNG NHÂN SỰ                                         VIDEO     02',9,True,teal)
 f=s.footer.paragraphs[0];run(f,'KỊCH BẢN DỰNG HÌNH     •     15 PHÚT                                                                  ',9,True)
 e=E('w:fldSimple');e.set(qn('w:instr'),'PAGE');f._p.append(e)
 page('Thay đổi so với bản 1','KỊCH BẢN VIDEO     /     20 CẢNH     /     15 PHÚT',True)
 para('Vì sao Nam không nên nhận việc đầu tiên?',16,True,teal)
 para('Lịch ít giờ nhất có thể là lịch bỏ sót việc khó nhất. Theo chân Mai, Nam và Lan, người xem tự chấm hai lịch trước khi xem máy tìm lời giải.')
 grid([['Cảnh mới','Nội dung và lý do chỉnh'],['01–04','Mở rộng ví dụ cũ thành ba người và bốn việc. Đưa sơ đồ lên trước phút thứ ba để người xem định vị từng bước.'],['05–11','Tách cảnh 13 cũ thành từng mô hình. Gộp hai ví dụ tính sai số ở cảnh 14–15 cũ.'],['12–15','Thêm bảng điểm, ràng buộc, nhánh và cận. Gom phần người mới vào một cảnh thử nghiệm.'],['16–19','Thay phần liệt kê nguồn dữ liệu bằng cách tạo dữ liệu, khoảng tin cậy, mốc so sánh và kiểm tra cơ chế. Giữ đối chứng giờ trên SiP.'],['20','Bỏ các cảnh 26–29 cũ và phiếu quyết định. Kết bằng phạm vi nghiên cứu và quyền duyệt lịch.']],[3,13],11)
 para('Đọc lại các con số',14,True,teal)
 para('Bản đầu có 30 cảnh × 30 giây. Bản này dùng 20 cảnh × 45 giây, dành 8 phút 15 giây cho cảnh 05–15. Các mức giảm 17,8 và 47,5 giờ được biểu diễn theo chiều lịch mới trừ lịch cũ nên mang dấu âm (−17,832 và −47,541 giờ). Điểm 0,028 và 0,989 cần đọc cùng tỷ lệ nền và độ bất định ở thẻ 17.',11)
 para('Hiệu đính theo mã thực nghiệm',14,True,teal)
 para('Giữ thứ tự đầu vào, dùng điểm xếp hạng riêng, giải bằng HiGHS. Không áp dụng làm trơn lịch sử ngoài mã. Ví dụ nhỏ và 26 đợt cùng kiểm tra một câu hỏi, không lặp nguyên bốn thẻ việc.',11)
 page('Chỉ dẫn cho agent dựng video','SẢN XUẤT   /   KHÔNG ĐỌC')
 para('Khung 16:9 • 1920 × 1080 • 120 âm tiết/phút',13,True,teal)
 para('Mỗi cảnh 45 giây. Dẫn nhập bằng hình trong 3 giây, đọc tự nhiên và ngắt ở từng phép tính. Ngừng lời trước giây 40. Giữ bảng cuối ít nhất 5 giây. Hạ nhạc khi đọc số, phụ đề tối đa hai dòng.')
 para('Bản đồ xuyên suốt',14,True,teal)
 grid([['Đầu vào','Hai dự báo','Quyết định','Kiểm tra'],['Cặp việc và người →','Giờ công ↘\nNguy cơ trễ ↗','Xếp cả đợt → Lịch đề xuất →','Trưởng nhóm duyệt']])
 para('Tô sáng khối hiện hành. Dùng nhãn Minh họa, Mô phỏng hoặc Dữ liệu thật. Ghi nguồn nhỏ góc dưới. Các bảng tra cứu dành cho người dựng, chỉ mở ô được nhắc đến, tối đa ba số mới mỗi lượt. Nguồn, số công thức và mã tệp không đọc.',11)
 para('Dựng công thức',14,True,teal)
 para('Dùng ảnh công thức trong từng cảnh hoặc xuất LaTeX từ biến tex. Mỗi lần chỉ hiện một công thức. Mở từng hạng theo lời, tô giờ xanh lam, nguy cơ cam, tải tím, chưa giao đỏ sẫm. Chú giải đồng màu ngay dưới ký hiệu. Giữ dòng thay số ít nhất 5 giây.',11)
 grid([['Chữ hiện lần đầu','Cách đọc'],['PCTU • MAE • AP','Pê xê tê u • em ây i • ây pi'],['Ridge • logistic • Brier','Rít-giơ • lô-gít-tích • brai-ơ'],['Random Forest','Rừng ngẫu nhiên'],['Gradient Boosting','Cây tăng cường'],['SmartBee • SiP','Smát Bi • Síp']],[7,9],11)
 for i,(title,voice,visual,caption,formula,source) in enumerate(scenes(),1):
  page(title,f'CẢNH   {i:02}      /      {clock(45*i-45)} – {clock(45*i)}      /      45 GIÂY')
  para(['Bài toán','Đầu vào','Dự báo giờ','Dự báo trễ','Chấm dự báo','Xếp cả đợt','Người mới','Kiểm chứng','Tổng kết'][sum(i>=j for j in [5,6,10,11,12,15,16,20])].upper(),10,True,teal)
  t=d.add_table(rows=5,cols=2);t.autofit=False;t.columns[0].width=Cm(3.25);t.columns[1].width=Cm(12.75)
  for j,(row,label,v) in enumerate(zip(t.rows,['Lời đọc','Hình ảnh','Chữ trên hình','Công thức','Nguồn'],[voice,visual,caption,formula,source])):
   a,c=row.cells;shade(a,teal if j==0 else ink);shade(c,['E4F4F1','F1F5FA','E4F4F1','F1F5FA','E9EDF3'][j])
   run(a.paragraphs[0],label,10,True,'FFFFFF')
   p=c.paragraphs[0]
   for x in [a.paragraphs[0],p]:x.paragraph_format.space_before=Pt(7)
   if i in tex and j==3:
    run(p,'('+formula+')',10,True,teal);picture(c.add_paragraph(),i);run(c.add_paragraph(),ex[i],11)
   else:run(p,v,[13,11.5,12,11,10][j],j==2)
  if i in (1,2,13,20):
   grid([['Việc','Giao diện','Báo cáo','Tài liệu','Thanh toán'],['Lần lượt','Nam','Lan','Mai','Chưa giao']]+([['Cả đợt','Mai','Lan','Mai','Nam']] if i>=13 else [])) if i>1 else grid([['Giao diện','Báo cáo','Tài liệu','Thanh toán'],['Ai nhận?','Ai nhận?','Ai nhận?','Chỉ Nam']])
  if i in (4,5,6,10,12,16,20):
   g=grid([['Đầu vào','Dự báo giờ','Nguy cơ trễ','Xếp cả đợt','Duyệt lịch'],['Việc + người','Bao lâu?','Có kịp?','Ai làm?','Trưởng nhóm']],size=9)
   for z in ({5:[0],6:[1],10:[2],12:[3],16:[1,2,3]}.get(i,range(5))):shade(g.cell(1,z),'B6E5DF')
  para('Giữ hình cuối ít nhất 5 giây.  •  '+('Mở thẻ số liệu cùng số cảnh ở phần tra cứu.' if i in [17,18,19] else 'Không đọc dòng nguồn.'),9,True,teal)
 details()
 from reference_v2 import append_reference
 append_reference(d)
 d.save(out)

def details():
 page('Từ dữ liệu đến từng câu đọc')
 grid([['Cảnh','Câu hoặc số đọc','Nguồn • dòng và trường'],['01–03, 13, 20','Ba người, bốn việc, một việc bỏ lại','VD-MINH-HOA/dau_vao.json • people, jobs. Hai lịch, dòng thanh toán • person. tong_diem.json • missing, total.'],['05','Thông tin sẵn có','src_nc/_fit.py • CAT và NUM. dac_trung.py • history.'],['06–09','Sáu việc, phân vị chín mươi, phạt gấp chín','VD-THUAT-TOAN/ket_qua.json • X, hours, quantiles[0.9]. Tỷ số phạt 0,9 / 0,1 theo (4.13).'],['10','Tám trong mười ở mức tám mươi phần trăm','Ví dụ định nghĩa hiệu chuẩn (4.15), không phải số quan sát.'],['11','Ba sai số một, hai, không. Bình quân một giờ.','Bản đầu, cảnh 14–15. Ba cặp giờ và phép tính giữ ở cảnh 11.'],['12, 14','Ba khoản phạt, hai nhánh','src_nc/toi_uu.py • solve. Biến nhị phân của cặp việc và người.'],['15','Mười và ba mươi việc, ba phần tư','khoi_dau.py • trọng số với k = 10, công thức (4.17).'],['16–19','Hai kịch bản, hai mươi sáu đợt mỗi kịch bản','BANG-04 • chenh_lech, cột n. MO_TA_TAP_S.md • lịch tuần. Các thẻ sau ghi rõ cột và đơn vị.']],[2.4,5.1,8.5],10)
 para('Cảnh 05   /   Mười bốn đầu vào dự báo',13,True,teal)
 para('Việc • Loại việc, giai đoạn, độ khó, số việc con, dự toán và số ngày đến hạn. Người • Khối, cấp, kỹ năng, kinh nghiệm cùng loại, tỷ lệ đúng hạn, tỷ số giờ, số việc tồn và tải tồn. Bộ xếp lịch dùng danh sách riêng gồm 13 biến.',11)
 page('Tính thử trên sáu việc','CẢNH 06–10   /   MINH HỌA')
 q=read(V/'VD-THUAT-TOAN/ket_qua.json')
 def fmt(x):return f'{x:.4f}'.rstrip('0').rstrip('.').replace('.',',')
 grid([['Việc','Độ khó','Kinh nghiệm','Giờ thật','Trễ','Dư vòng 1','Dư vòng 2']]+[[j+1,*a,q['hours'][j],q['late'][j],*[fmt(z['residual'][j]) for z in q['boost']['stages']]] for j,a in enumerate(q['X'])],[1.4,2,3,2.1,1.3,3.1,3.1])
 grid([['Phạt α','Hằng số','Độ khó','Kinh nghiệm','Giờ việc cuối']]+[[k,*map(fmt,[q['ridge'+k]['intercept'],*q['ridge'+k]['beta'],q['ridge'+k]['forecast']])] for k in ['1','10']])
 para('Một cây đơn và một rừng nhỏ',13,True,teal)
 para('Nếu độ khó trên 3, cây đơn trả 6 giờ. Nếu không, xét kinh nghiệm. Tối đa 4 việc cho lá 3,5 giờ, cao hơn cho lá 2,5 giờ. Rừng học riêng. Cả ba cây cùng cho 6 giờ ở việc cuối.',11)
 para('Hiệu chuẩn trên tập giả định riêng',13,True,teal)
 a=q['logistic']
 grid([['Việc','Trước chỉnh','Sau chỉnh']]+[[j,fmt(x),fmt(y)] for j,x,y in zip(a['jobs'],a['before'],a['after'])])
 para('Các điểm này chỉ để minh họa phép biến đổi. Dùng HINH-02 cho đường thực nghiệm. Nguồn VD-THUAT-TOAN/ket_qua.json • X, hours, late, ridge1, ridge10, tree, forest, boost.stages, quantiles, logistic.',10)
 page('Hai cách giao cùng bốn việc','CẢNH 02, 12–14   /   MINH HỌA   /   ĐẦU VÀO GIẢ ĐỊNH')
 v=V/'VD-MINH-HOA'
 a=rows(v/'bang_diem.csv')[1:]
 jobs=list(dict.fromkeys(r[0] for r in a))
 names=['Mai','Nam','Lan']
 plans=[rows(v/f'lich_{k}.csv')[1:] for k in ('giao_lan_luot','pctu')]
 grid([['Việc',*names,'Lần lượt','Cả đợt']]+[[j,*[next(fmt(float(r[-1])) if r[-1] else '×' for r in a if r[:2]==[j,n]) for n in names],*[p[i][1] or 'Chưa giao' for p in plans]] for i,j in enumerate(jobs)],[4,1.8,1.8,1.8,3.4,3.2])
 para('Mỗi ô là giờ dự báo cộng phạt trễ. Dấu × chỉ cặp bị cấm. Mỗi người trống 8 giờ. Nguy cơ trễ giả định bằng nhau nên mỗi cặp hợp lệ cộng 1 điểm. Điểm xếp hạng là thông tin riêng.',11)
 para('Chấm lịch, từ trái sang phải',13,True,teal)
 grid([['Lịch','Giờ','Trễ quy đổi','Phạt tải','Bỏ việc','Điểm'],['Lần lượt','12','3','5','10.000','10.020'],['Cả đợt','20','4','10','0','34']],[3.2,1.6,3,2.7,2.8,2.7])
 para('Lịch đầu dùng nửa công suất mỗi người. Lịch sau dùng hết giờ của Mai và Nam, còn Lan dùng một nửa. Thêm giờ vì hoàn thành thêm việc. Không lấy chênh lệch điểm làm số giờ tiết kiệm.',11)
 para('Nhánh và cận ở quy mô lớn hơn',13,True,teal)
 para('12 người và 24 việc cho 13²⁴ ≈ 5,43 × 10²⁶ cách trước khi lọc, kể cả chưa giao. Ở phép thử riêng với 20 người và 50 việc, Mô phỏng A mất trung bình 3,282 giây qua 5 lần [2,828 đến 3,750]. Đây không phải thời gian của ví dụ nhỏ.',11)
 para('Nguồn • VD-MINH-HOA, cột score, person và tong_diem.json. BANG-06 • N20_K50, seconds, gia_tri và ci_duoi, ci_tren.',10)
 results()

def data(k):
 with (B/'v2'/f'BANG-{k:02}_hien_thi.csv').open(encoding='utf-8-sig') as f:return list(csv.DictReader(f))
def bounds(r):return r['chenh']+'\n['+r['ci_duoi']+' đến '+r['ci_tren']+']'
def results():
 page('Dự báo giờ và nguy cơ trễ','THẺ 17   /   MÔ PHỎNG A VÀ B   •   DỮ LIỆU THẬT SiP')
 models={'B2':'Ridge','M3':'Cây phân vị','estimate':'Ridge dự toán','estimate_category_project':'Ridge mở rộng','Logistic':'Logistic'}
 grid([['Tập • n','Chỉ số','Mô hình','Mốc','Kết quả','Δ và KTC 95%','Mức chứng cứ']]+[[r['tap'].replace('S1','A').replace('S2','B')+' • '+r['n'],r['chi_so'],models[r['mo_hinh']],r['gia_tri_moc'],r['gia_tri'],bounds(r),r['nhan']] for r in data(2)+data(3)],[1.95,1.55,2.35,1.55,1.65,4.35,2.6],9)
 para('Mốc MAE là dự toán của trưởng nhóm hoặc dự toán gốc SiP, đơn vị giờ mỗi việc. Ridge mở rộng dùng cả loại việc và dự án. Dự toán gốc vẫn cạnh tranh trên dữ liệu thật. Δ là mô hình trừ mốc, tính trước làm tròn.',10)
 para('Trễ nền và phép thử đơn giản',13,True,teal)
 for r in data(3):
  if r['chi_so']=='Brier':para(f"Mô phỏng {['A','B'][int(r['tap'][1])-1]} • Trễ {r['so_tre']}/{r['n']}, tỷ lệ {r['ty_le']}. Luôn báo tỷ lệ ấy cho Brier {r['gia_tri_moc']}. Chỉ xét dự toán cộng giờ tồn vượt số giờ đến hạn đã đúng {r['dung_quy_tac']}/{r['n']} việc.",10)
 para('Mốc AP của dự báo hằng bằng tỷ lệ nền. Tỷ lệ lấy ngay trên tập kiểm tra chỉ là mốc mô tả. Nhãn phụ thuộc mạnh vào biến đầu vào, vẫn có nhiễu. AP cao không bảo đảm hiệu chuẩn tốt.',10)
 para('BANG-02, 03 bản 2 • n, gia_tri_moc, gia_tri, chenh, ci_duoi, ci_tren, nhan. BANG-11 • SiP. Lấy mẫu lại theo việc ở mô phỏng, theo cụm dự án với SiP. Brier (1950), Jørgensen (2004).',9)
 page('Giao lần lượt và xếp cả đợt','THẺ 18   /   MÔ PHỎNG   •   26 ĐỢT MỖI KỊCH BẢN')
 labels=dict(hours='Giờ thực',late='Việc trễ',overloaded='Người vượt giờ',unassigned='Việc chưa giao',max_load='Tải cao nhất',gap='Cách mốc (%)')
 for k,h in [('S1','A • Ổn định'),('S2','B • Biến động')]:
  para(h,12,True,teal)
  grid([['Mỗi đợt','Lần lượt','PCTU','Biết trước','Δ và KTC 95%','Mức chứng cứ']]+[[labels[r['chi_so']],r['lan_luot'],r['pctu'],r['biet_truoc'],bounds(r),r['nhan']] for r in data(4) if r['tap']==k],[2.9,1.9,1.75,2.05,4.75,2.65],9)
 para('Δ = PCTU trừ giao lần lượt. Khoảng tin cậy lấy mẫu lại theo cặp đợt. Tải là tỷ số giờ thực trên công suất. Dòng cuối so điểm toàn lịch với lịch tốt nhất có thể khi biết trước kết quả. Δ ở dòng này tính theo điểm phần trăm.',10)
 para('Không có cơ sở kết luận giảm số việc chưa giao. Phạt bỏ việc lớn khiến khoảng cách điểm tăng mạnh, nhất là khi có đợt thiếu người. Nguồn BANG-04 bản 2 • lan_luot, pctu, biet_truoc, chenh và hai cận. Efron & Tibshirani (1993).',10)
 page('Phần giờ chênh lệch đến từ đâu?','THẺ 19   /   MÔ PHỎNG   •   GỢI Ý VỀ CƠ CHẾ')
 a=data(13)
 grid([['Giao lần lượt và lựa chọn của PCTU','A','B']]+[[label,*[r[key] for r in a]] for key,label in zip(list(a[0])[3:10],['Đợt bỏ việc trên 26 đợt','Đợt có người vượt giờ trên 26 đợt','Chọn khác người hạng đầu (%)','Giờ giảm khi người cũ không vượt tải','Giờ giảm khi người cũ vượt tải','Đóng góp của việc mới được giao (giờ)','Tổng giờ giảm mỗi đợt'])],[10,3,3])
 para('Đếm đợt khi sự kiện xảy ra ở ít nhất một lần chạy. Chia nhóm theo tải thực của người nhận cũ chỉ mô tả kết quả. Không thể tách riêng tác động nhân quả của phạt tải. KTC cho tổng chênh lệch nằm ở thẻ 18 với dấu ngược lại.',10)
 para('Thử thay một điều kiện • A, tuần 27',13,True,teal)
 base=rows(B/'BANG-05_hien_thi.csv')
 tab=[['Điều kiện','Giờ thực','KTC 95% của giờ','Việc chưa giao']]
 for key,label in [('L1_M10','Gốc'),('L0_M10','Bỏ phạt trễ'),('L1_M50','Tăng phạt tải lên 50'),('C0.7','Còn 70% công suất'),('E0.25','Nhiễu mức 0,25')]:
  m={r[3]:r for r in base if r[:3]==['S1',key,'S4']}
  x=m['hours'];tab.append([label,x[4],x[5]+' đến '+x[6],m['unassigned'][4]])
 grid(tab,[5.4,2.5,4.3,3.8])
 para('Khoảng ở bảng này chỉ phản ánh năm hạt ngẫu nhiên trong cùng một đợt. Khi công suất giảm, giờ thấp đi cùng việc chưa giao tăng. Chưa có cơ sở ngoại suy độ bền sang đợt khác.',10)
 para('BANG-13 bản 2 • hai dòng theo tập. BANG-05 • hours, unassigned, gia_tri và hai cận. HINH-04_v2 • tải từng người.',9)
 comparison()
def comparison():
 page('Thay mô hình dự báo giờ','THẺ 18 BỔ SUNG   /   MÔ PHỎNG   •   26 ĐỢT MỖI TẬP')
 para('Thí nghiệm ban đầu chọn trước hai rừng ngẫu nhiên để dự báo giờ và trễ, độc lập với bảng xếp hạng dự báo. Chạy lại trên cùng các đợt, giữ dự báo trễ và thay dự báo giờ bằng trung vị của cây tăng cường.',11)
 names={'hours':'Giờ','late':'Việc trễ','overloaded':'Người vượt giờ','unassigned':'Việc chưa giao'}
 grid([['Tập','Mỗi đợt','Rừng','Trung vị','Δ và KTC 95%','Mức chứng cứ']]+[[{'S1':'A','S2':'B'}[r['tap']],names[r['chi_so']],r['gia_tri_moc'],r['gia_tri'],bounds(r),r['nhan']] for r in data(14) if r['moc']=='Rừng PCTU' and r['chi_so'] in names],[1.1,3.2,1.9,2,4.7,3.1],9)
 para('Có cơ sở về giảm giờ. Chưa có cơ sở kết luận giảm trễ hoặc quá tải khi đổi mô hình. Bộ đặc trưng cũng thay đổi, nên không thể quy hết chênh lệch cho thuật toán. Nguồn BANG-14 bản 2, cột mốc là rừng PCTU.',10)
 page('Đọc biểu đồ tải theo người','THẺ 19   /   MÔ PHỎNG   •   TẢI THỰC TẾ')
 d.add_picture(str(R/'so_lieu/hinh/HINH-04_v2.png'),width=Cm(16))
 para('HINH-04 bản 2. Khi dựng, thay mã tập và chiến lược bằng tên đầy đủ. Giữ nguyên đường công suất.',9)
 para('Đọc theo chiều dọc từng cặp hộp. Đường giữa hộp là trung vị. Hộp trải từ phân vị 25 đến 75. Hệ số trên 1 nghĩa là giờ thực vượt công suất dù máy đã kiểm tra giờ dự báo. Đối chiếu số người vượt giờ ở thẻ 18 trước khi kết luận.',11)
if __name__=='__main__':render()

