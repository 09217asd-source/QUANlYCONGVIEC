from pathlib import Path
import pandas as pd,hashlib,subprocess,zipfile,datetime,re,os,sys
from docx import Document
from docx.shared import Cm,Pt,RGBColor
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
import a1_doc as a
D=Path(__file__).resolve().parent
os.chdir(D.parent)
Z=D/'data'
def read(f):return Path(f).read_text(encoding='utf-8-sig')
def csv(f):return pd.read_csv(Z/(f+'.csv'),float_precision='round_trip')
def b(i):return csv('BANG-'+str(i))
def sha(f):return hashlib.sha256(f.read_bytes()).hexdigest()
def n(x,k=3):return f'{x:.{k}f}'.replace('.',',')
def ci(r):return '['+n(r.lo)+'; '+n(r.hi)+']'
doc=Document()
s=doc.sections[0];s.page_width=Cm(21);s.page_height=Cm(29.7)
s.left_margin=s.right_margin=Cm(1.65);s.top_margin=s.bottom_margin=Cm(1.7)
s.header_distance=s.footer_distance=Cm(.75)
normal=doc.styles['Normal'];normal.font.name='Times New Roman';normal.font.size=Pt(12)
normal.paragraph_format.space_after=Pt(5);normal.paragraph_format.line_spacing=1.03
def styl(r,size=12,col='163B54',bold=False,name='Times New Roman'):
 r.font.name=name;r.font.size=Pt(size);r.bold=bold;r.font.color.rgb=RGBColor.from_string(col)
styl(s.header.paragraphs[0].add_run('PCTU    /    KIỂM TRA THUẬT TOÁN VÀ DỮ LIỆU                                      HỒ SƠ ĐỐI CHIẾU     •     V4'),9,'166664',True)
f=s.footer.paragraphs[0];f.alignment=2;styl(f.add_run('CHƯA CHỐT V4       /       '),9,'923D21',True)
field=OxmlElement('w:fldSimple');field.set(qn('w:instr'),'PAGE');f._p.append(field)
def p(x):return doc.add_paragraph(str(x))
def h(x,main=False):
 q=doc.add_heading('',level=1 if main else 2);q.paragraph_format.page_break_before=main
 q.paragraph_format.space_before=Pt(0 if main else 9);q.paragraph_format.space_after=Pt(5)
 styl(q.add_run(x),17 if main else 13,'123D56' if main else '116663',True)
def H(x):h(x,True)
def t(rows,size=9,width=None):
 rows=list(rows);m=len(rows[0]);tab=doc.add_table(rows=0,cols=m);tab.autofit=False
 w=width or [1]*m
 for c,v in zip(tab.columns,w):c.width=Cm(17.65*v/sum(w))
 for i,row in enumerate(rows):
  tr=tab.add_row();pr=tr._tr.get_or_add_trPr();pr.append(OxmlElement('w:cantSplit'))
  if i==0:pr.append(OxmlElement('w:tblHeader'))
  assert len(row)==m
  for j,(c,x) in enumerate(zip(tr.cells,row)):
   bg=OxmlElement('w:shd');bg.set(qn('w:fill'),'16485B' if not i else ('E6F2F1' if i%2 else 'F4F7F9'));c._tc.get_or_add_tcPr().append(bg)
   q=c.paragraphs[0];q.paragraph_format.space_after=q.paragraph_format.space_before=Pt(1.4 if size>=9 else .6)
   q.paragraph_format.line_spacing=1
   styl(q.add_run(str(x)),size,'FFFFFF' if i==0 else '172F40',i==0)
def code(x,start=1):
 import textwrap
 for i,l in enumerate(x.splitlines(),start):
  q=doc.add_paragraph();q.paragraph_format.space_after=Pt(0);q.paragraph_format.line_spacing=Pt(11);q.paragraph_format.keep_together=True
  styl(q.add_run(f'{i:4}  '+('\n      '.join(textwrap.wrap(l,83,drop_whitespace=False,replace_whitespace=False)) if l else '')),9,'17394B',False,'Courier New')
args=h,p,t,code
files=sorted(f for f in Z.iterdir() if f.suffix in ['.txt','.csv'])
with zipfile.ZipFile(D/'PHU_LUC_SO_LIEU_V4.zip','w',8) as z:
 for f in files:z.write(f,f.name)
plan=Path('KE_HOACH_PHAN_TICH_V4.md')
head=subprocess.check_output(['git','rev-parse','HEAD'],text=True).strip()
styl(doc.add_paragraph().add_run('Báo cáo kiểm tra PCTU v4'),21,'123D56',True)
p(f'Ngày lập {datetime.date.today():%d/%m/%Y}   •   Commit {head}')
p('SHA-256 kế hoạch phân tích hiện hành\n'+sha(plan))
h('Danh mục PHU_LUC_SO_LIEU_V4.zip')
t([['Tệp','SHA-256']]+[[f.name,sha(f)] for f in files],8,[32,68])
H('0. Tóm tắt một trang')
status=['Đạt','Đạt','Còn hạn chế','Đạt','Còn hạn chế','Còn hạn chế','Còn hạn chế','Đạt','Còn hạn chế','Đạt','Còn hạn chế','Còn hạn chế','Chưa làm','Chưa làm','Đạt','Đã sửa']
titles=re.findall(r'^### ([23]\.\d+)\. (.*?) \((P.*?)\)',read('YEU_CAU_KIEM_TRA_ON_DINH_V4.md'),re.M)
tab=[['Mục','Nội dung','Ưu tiên','Trạng thái','Bằng chứng','Commit']]
for i,(idx,title,priority) in enumerate(titles):
 ref,rev=('KC-V4-22','b1ea171') if i<5 else ('KC-V4-23','7ccf8f6')
 if i in (12,13):ref,rev='Chờ P0','Không có'
 if i==15:ref,rev='pytest.txt','4b97b83'
 tab.append([idx,title,priority[:2]+('/P1' if 'P1' in priority else ''),status[i],ref,rev])
t(tab,8,[9,34,11,17,15,14])
h('Điều kiện CHỐT • Chưa đạt toàn bộ')
t([['Mục','Điều kiện','Kết quả','Bằng chứng']]+[[f'7.{i}',title,state,reason] for i,(title,state,reason) in enumerate([
('Khóa kế hoạch','Đạt','Hai bên xác nhận trước EXP-22 và lưu phụ lục.'),
('Tái lập và pytest','Chưa','Kiểm thử đạt nhưng EXP-23 khác nghiệm.'),
('Rò rỉ và truy vết','Đạt','A2 xác nhận trên phạm vi thử. Xem giới hạn tại 2.3.'),
('Giải và kiểm chéo','Đạt','CBC khớp trong dung sai. BANG-17 liệt kê ngoại lệ.'),
('Đối chứng','Đạt','BANG-16 có đủ ba kịch bản và thang phân rã.'),
('Quy tắc trễ','Đạt','BANG-19 so với luật đơn giản.'),
('Mốc biết trước','Đạt','BANG-18 tách điểm hẹp và việc bỏ.'),
('Cận phạt','Đạt','Mọi dòng kiem_P.csv đạt cận.'),
('Kết luận','Đạt' if Path('so_lieu/KET_LUAN_V4.md').exists() or (D/'KET_LUAN_V4.md').exists() else 'Chưa','Đối chiếu với v3 ở mục 5.')],1)],8,[8,24,12,56])
p('Có cơ sở • CL4 giảm giờ so với CL3 ở A (BANG-16).')
p('Không có cơ sở • Chưa xác nhận CL4 giảm giờ so với CL8+ ở A, B hoặc C.')
p('Mô tả • Dự toán có sai số giờ thấp hơn Ridge ở C (BANG-15).')
H('1. Kế hoạch phân tích và các lần lệch')
p('Khóa ngày 20/12/2026 lúc 01:22:49 (UTC−08), commit 38eea99. A2 xác nhận tại 817e899. SHA-256 ban đầu theo EXP-22.')
p('2FE895474FFB3F6BF18025B754CC741DDF9DC1127F60EFE872B34F72F78D6935')
t([['Thời điểm','Thay đổi','Lý do','Kết quả gốc'],['20/12 01:38:28','a963f32, CBC tuần tự','Tiến trình CBC treo trên Windows','Giữ các thế giới đã xong, tiếp tục phần còn lại.'],['Cùng phụ lục','EXP-24, giới hạn 100 nút','Hết giờ hoặc lệch mục tiêu','EXP-23 vẫn là phân tích chính. Có khác biệt khi chạy lại.']])
h('Phụ lục chữ • Toàn văn kế hoạch hiện hành')
for l in read(plan).splitlines():
 if l.strip():p(l)
H('2. Quy trình dữ liệu')
h('2.1. Bộ sinh mô phỏng')
p('KC-V4-01 đối chiếu tap_S.py với MO_TA_TAP_S.md. A và B giữ nguyên khi tái tạo mẫu. Tên S1 và S2 trong mã tương ứng với A và B.')
t([['Thành phần','Công thức trong mã','Đối chiếu']]+[[i,line.strip(),'Khớp'] for i,line in enumerate(read('src_nc/tap_S.py').splitlines(),1) if 21<=i<=37 and '=' in line],9,[12,72,16])
p('SiP • Lọc dự toán trước khi bắt đầu và hoàn thành trước mốc chia. Từ 358 việc thuộc 8 dự án, độ lệch chuẩn log tỷ số giờ thực tế trên dự toán là 0,919 với CI [0,770; 0,969]. Chỉ chuyển mức nhiễu sang mô phỏng.')
a.model(*args)
def summary(i):
 h('BANG-'+str(i)+' • Trung bình và CI theo thế giới')
 data=b(i)
 for v,d in data.groupby('variant'):
  t([['Tập '+v,'Trung bình','CI 95%']]+[[r.metric,n(r.mean),ci(r)] for r in d.itertuples()],9,[42,20,38])
p('Mỗi tập gồm 20 thế giới. BANG-15 ghi sai số tuyệt đối trung bình (mae), R² ngoài mẫu (oos) và R² đơn biến. Độ chính xác của luật trễ xem BANG-19. Nhiễu C không chứng minh độ sát thực tế.')
summary(15)
h('2.2. Làm sạch và chia tập')
tr=pd.read_csv('du_lieu/TRUY_VET.csv')
t([['Bước','A00','B00','C00','Điều kiện']]+[[step,*list(d.sort_values('scenario').n),d.reason.iloc[0]] for step,d in tr[tr.world==0].groupby('step',sort=False)],9,[24,11,11,11,43])
p('Đếm theo mã việc trong từng thế giới. Loại việc vắt qua mốc chia trước khi học. Dòng cặp ứng viên khác đơn vị với dòng việc. Nhật ký TEST_ONCE ghi lần mở tập đánh giá, không tự loại trừ được mọi truy cập khác.')
h('2.3. Đặc trưng và chống rò rỉ')
p('test_future_and_open so sánh việc ở vị trí 5 giữa chuỗi gốc, chuỗi cắt ngắn và chuỗi thay giờ cùng nhãn từ việc đang xét. Bảy trường experience, done, ontime, ratio, backlog, load và last_end giữ nguyên. Đã sửa cách giữ loại việc đích ở EXP-21. Đây là kiểm tra bất biến trên mẫu, chưa phải phép hoán vị mọi cột của mọi thế giới.')
h('2.4. Nhãn')
t([['Nguồn','Quy ước','Nhận xét'],['tap_S.py','Làm tròn lên (giờ + tải) / 8 rồi so với hạn','Trễ khi vượt hạn.'],['v4_data.py','Lưu original_late và late','C có thay đổi hạn, xem changed và flipped.'],['tests/test_v4.py','test_round_and_due_date','Đạt trên các ca biên được thử.']])
h('2.5. Nguồn công khai')
p('A2 kiểm bổ sung SiP. Cho phép dự toán cùng ngày làm đổi nhóm việc và đảo thứ tự sai số. Chưa hoàn tất phần P2 vì P0 còn vướng tái lập.')
t([['Thời điểm dự toán','Học','Thử','MAE dự toán','MAE Ridge'],['Trước ngày bắt đầu','358','279','4,908','5,047'],['Cho phép cùng ngày','2652','5053','4,349','3,988']])
h('2.6. Tái lập từ bản sao sạch')
code('python -m pip check\npython -m pytest -q tests\npython -m src_nc.v4_data --root ../v4r22 --workers 4\npython -m kiem_chung.audit_22 kiem_chung/_tam/v4r22\npython -m src_nc.v4_run --out ../v4r23 --workers 6\npython -m kiem_chung.audit_23')
p('KC-V4-22 đối chiếu 182 tệp. EXP-23 khác 14 lịch CL4, liên quan 98 lượt giao. EXP-24 khớp 57/57 bài ngoài thời gian. Không thay lịch gốc.')
diff=pd.read_csv(D/'KC-V4-23/diff.csv')
p('Chênh lớn nhất 103,276 giờ và 0,227 điểm mục tiêu. Chỉ CL4 dùng dự toán đổi kết quả.')

H('3. Thuật toán')
h('3.1. Các chiến lược')
a.pseudo(*args)
h('3.2. BANG-16 • Phân rã chênh lệch')
p('Sau trừ trước theo từng đợt, lấy trung bình mỗi thế giới. Âm là giảm. Cùng chiều đếm các thế giới có dấu như trung bình trong 20 thế giới. Cột p đã điều chỉnh Holm. Dấu — dùng cho bước mô tả. Giá trị 0,0000 do làm tròn.')
for v,d in b(16).groupby('variant'):
 h('Mô phỏng '+v)
 t([['Trước','Sau','Đo','Δ','CI 95%','Cùng chiều','p Holm','Nhãn']]+[[r.before,r.after,dict(hours='Giờ',late='Trễ',overloaded='Quá tải',unassigned='Bỏ')[r.metric],n(r.delta),ci(r),r.same,n(r.p_holm,4) if r.primary else '—',r.label] for r in d.itertuples()],8,[10,8,10,10,23,10,10,19])
h('3.3. BANG-17 • Bộ giải và tính khả thi')
g=b(17)
t([['Tập','Mô hình','Lịch','Tối ưu','Tổng','Giới hạn','Lệch','Gap lớn nhất']]+[[*key,sum(d.status=='optimal'),len(d),sum(d.status=='limit'),sum(d.status=='mismatch'),n(100*d.gap.max())+'%'] for key,d in g.groupby(['scenario','model','strategy'])],8)
p('Kiểm chéo 30 bài với CBC. Chênh mục tiêu tuyệt đối lớn nhất 8,595 × 10⁻⁷. Bộ kiểm độc lập xác nhận 17160 lịch khả thi ở KC-V4-23. Ngoại lệ gồm các lần dừng sớm và trường hợp điểm tính lại lệch mục tiêu bộ giải.')
t([['Tập','Thế giới','Tuần','Mô hình','Lịch','Trạng thái','Gap %']]+[[r.scenario,r.world,r.batch,r.model,r.strategy,r.status,n(100*r.gap)] for r in g[g.exception].itertuples()],8)
h('3.4. BANG-18 • Điểm hẹp và khoảng cách')
p('Điểm hẹp bằng giờ thực cộng chi phí trễ. Bỏ phạt chưa giao và tải đỉnh. Δ bằng CL4 trừ mốc. Cột bỏ theo thứ tự CL4, CL5a, CL5b. Đọc cùng số việc bỏ vì lịch thiếu việc có thể giảm giờ.')
e=b(18).pivot(index=['scenario','model'],columns='metric',values='mean')
t([['Tập','Mô hình','CL4','CL5a','Δ a','CL5b','Δ b','Bỏ việc']]+[[*key,*[n(r[x]) for x in ['narrow','CL5a','delta_CL5a','CL5b','delta_CL5b']],' / '.join(n(r[x]) for x in ['unassigned','skip_CL5a','skip_CL5b'])] for key,r in e.iterrows()],8,[6,12,11,10,10,10,10,26])
h('3.5. Trọng số và cận phạt')
g=csv('kiem_P')
t([['Tập','Đợt','Cận lớn nhất','P tại cận','P > cận']]+[[key,len(d),n(d.bound.max()),d.loc[d.bound.idxmax(),'penalty'],sum(d.ok)] for key,d in g.groupby('scenario')])
p('Giữ λ = 1, H = 8, μ = 10 theo kế hoạch. Không chọn lại trên kỳ đánh giá. Chưa làm dò trọng số trên kỳ kiểm định, Pareto và BANG-20 cho CL4R vì P0 chưa đạt.')
h('3.6. Xác suất trễ và hối tiếc quyết định')
p('So sánh mô hình xác suất (prob) với luật (rule). AP cao hơn ở cả ba tập nhưng Brier ở A cao hơn, tức sai số xác suất lớn hơn.')
summary(19)
h('Hối tiếc so với CL5b • Điểm hẹp')
t([['Tập','Mô hình giờ','Trung bình','CI 95%']]+[[r.scenario,r.model,n(r.mean),ci(r)] for r in b(18).query("metric=='delta_CL5b'").itertuples()])
h('3.7. BANG-21 • Giữa các đợt')
p('Chưa làm liên kết các đợt vì P0 chưa đạt. Không suy ra hiệu quả tích lũy từ lịch tĩnh.')
h('3.8. BANG-22 • Quy mô')
p('Chưa làm đo quy mô bổ sung vì P0 chưa đạt. BANG-23 cũng chưa làm vì phần mở rộng phải chờ P0.')
h('3.9. Suy luận theo thế giới')
p('Mỗi dòng có p Holm ở mục 3.2 thuộc một họ duy nhất. CL4 trừ lần lượt CL3, CL6, CL7, CL8+, CL5b cho giờ, trễ, quá tải, chưa giao ở A, B, C. Tổng cộng 60 phép. Ghép cặp theo thế giới, lấy trung bình 26 tuần rồi lấy mẫu lại 100000 lần, hạt 42. CI thường lấy hai phân vị 2,5% và 97,5%.')
p('Xếp p tăng dần, điều chỉnh Holm và tính khoảng theo ngưỡng từng hạng. Hai tiêu chí là p đã chỉnh không quá 0,05 kèm khoảng điều chỉnh loại 0 và ít nhất 90% thế giới cùng chiều. Đủ hai tiêu chí ghi Có cơ sở, một ghi Gợi ý, không tiêu chí ghi Không có cơ sở. Hai chuỗi toàn 0 ghi Không khác biệt.')
h('3.10. Kiểm thử tự động')
p('Toàn văn pytest.txt. PASSED là đạt trên dữ liệu của lượt chạy. Kiểm thử đạt không bảo đảm bộ giải luôn cho cùng nghiệm khi giới hạn thời gian.')
code(read(Z/'pytest.txt'))
H('4. Ví dụ minh họa')
p('VD-MINH-HOA • tong_diem.json. Tên người trong ví dụ là mã giả định. Hai phương án được chấm theo cấu hình cũ của ví dụ.')
t([['Phương án','Giờ','Rủi ro','Tải đỉnh','Bỏ','Điểm'],['Lần lượt','12','3,000','0,500','1','10020,000'],['PCTU','20','4,000','1,000','0','34,000']])
p('Chưa làm chạy riêng CL3, CL6, CL7, CL8, CL8+, CL4, CL4R, CL5a và CL5b trên bộ ví dụ nhỏ hoặc tìm ví dụ thứ hai vì chưa qua P0. Phụ lục B cung cấp một đợt thực nghiệm đầy đủ cho các lịch đã chạy.')
H('5. Kết luận v4 so với v3')
t([['NC','Kết luận v3','Kết luận v4','Quyết định','Bằng chứng','Nhãn'],['NC1','Có thể dự báo giờ từ dữ liệu mô phỏng.','Ridge giảm sai số so với dự toán ở A và B nhưng tăng ở C.','Đổi','BANG-15','Mô tả'],['NC2','Dự báo trễ có tín hiệu.','AP cao hơn luật. Brier không tốt hơn ở A.','Giữ có giới hạn','BANG-19','Mô tả'],['NC3','CL4 giảm giờ so với lịch cơ sở ở A.','Vẫn giảm so với CL3 ở A. Chưa chứng minh giảm so với CL8+.','Giữ','BANG-16','Có cơ sở với CL3'],['NC4','Lặp theo hạt trên cùng một thế giới.','Bỏ suy rộng từ các hạt. Mỗi tập dùng các thế giới độc lập.','Bỏ','BANG-16','Thiết kế']],9,[8,23,30,12,13,14])
H('6. Những điều nhóm chưa chắc')
a.limits(*args)
h('Kiểm tay và giới hạn tái lập • A2')
for l in read(D/'tinh_tay.txt').splitlines():p(l)
H('Phụ lục A – Đoạn code để soát thuật toán')
a.appendix(*args)
H('Phụ lục B – Một đợt đầy đủ để tính tay')
a.sample(*args)
H('Phụ lục C – Bảng theo từng thế giới')
p('CL4 trừ đối chứng. Mỗi hàng là chênh lệch trung bình qua các tuần trong cùng một thế giới. Giờ tính bằng giờ, trễ và bỏ tính theo việc, quá tải tính theo người.')
for (v,k),d in csv('the_gioi_so_sanh').groupby(['scenario','before']):
 h('Mô phỏng '+v+' • CL4 trừ '+k)
 t([['Thế giới','Giờ','Trễ','Quá tải','Chưa giao']]+[[r.world,n(r.hours),n(r.late),n(r.overloaded),n(r.unassigned)] for r in d.itertuples()])
out=D/'BAO_CAO_KIEM_TRA_V4.docx'
doc.save(out)
if 'pdf' in sys.argv:
 import win32com.client
 app=win32com.client.DispatchEx('Word.Application')
 try:
  word=app.Documents.Open(str(out),ReadOnly=True)
  word.ExportAsFixedFormat(str(out.with_suffix('.pdf')),17)
  word.Close(False)
 finally:
  try:app.Quit()
  except Exception:
   if not out.with_suffix('.pdf').exists():raise

