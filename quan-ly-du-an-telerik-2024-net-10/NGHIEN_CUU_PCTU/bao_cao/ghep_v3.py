"""Tạo bộ nguồn, báo cáo và kịch bản PCTU. Chạy từ NGHIEN_CUU_PCTU."""
from pathlib import Path
from docx import Document
from docx.shared import Cm,Pt,RGBColor
from docx.oxml import OxmlElement as E
from docx.oxml.ns import qn
from docx.opc.constants import RELATIONSHIP_TYPE as RT
from PIL import Image
import csv,sys,re,os,hashlib,io
import dung_video_v2 as video
from reference_v2 import math_picture
D=Path(__file__).resolve().parent
B=D.parent/'so_lieu/bang/v3'
os.chdir(D)
report=D/'BAO_CAO_NGHIEN_CUU_PCTU_v3.docx'
script=D/'KICH_BAN_VIDEO_PCTU_v2_nguon.docx'
manifest=D/'NGUON_CONG_THUC.csv'
cols='id type url heading time sha256 html view zoom mapping ref wayback'.split()
ids=['4.'+str(n) for n in range(1,24)]
biblink={1:'31,14',2:'31,14',4:'7,15',5:'1,11',6:'12',7:'28,12',11:'2,41',12:'3,41',13:'4,12',14:'27,11',15:'35,5,40',16:'29,43',17:'30',19:'32,15',22:'33,42'}
def csvread(path):
 with open(path,encoding='utf-8-sig',newline='') as f:return list(csv.DictReader(f))
def src(k):return csvread(B/f'BANG-{k:02}_hien_thi.csv')
def merge():
 pool={}
 for name in ['sk','web','code','doi']:
  for r in csvread(D/(name+'.csv')):
   for key in cols:r[key]=(r.get(key) or '').strip()
   for index in re.findall(r'[34]\.\d+',r['id']):
    id={'3.1':'4.9','3.2':'4.20'}.get(index,index)
    if id not in ids:continue
    tag='credit_' if name=='doi' else 'code_' if name=='code' and id=='4.4' else ''
    v=pool.setdefault(id,{})
    if tag+'view' in v:
     if v[tag+'view']==r['view']:continue
     tag='extra_'+tag
    v.update({tag+k:r[k] for k in cols[1:]})
 data=[]
 for i,id in enumerate(ids,1):
  rec=pool[id]
  rec['id']=id
  rec['refs']=biblink.get(i,'')
  if i==4:rec['type']='b+c'
  data.append(rec)
 with manifest.open('w',encoding='utf-8-sig',newline='') as f:
  w=csv.DictWriter(f,cols+['refs']+sorted(set().union(*(r.keys() for r in data))-set(cols+['refs'])))
  w.writeheader();w.writerows(data)
 return data
def p(d,s='',size=12,bold=False,color='1D3447',space=5):
 a=d.add_paragraph();fmt=a.paragraph_format
 fmt.space_after=Pt(space);fmt.space_before=Pt(0);fmt.line_spacing=1.12
 r=a.add_run(str(s));r.bold=bold;r.font.name='Times New Roman';r.font.size=Pt(size);r.font.color.rgb=RGBColor.from_string(color)
 return a
def head(d,s,size=16,new=True):
 a=p(d,s,size,True,'0B5D61',9);a.paragraph_format.page_break_before=new;a.paragraph_format.keep_with_next=True;return a
def link(d,url):
 if not url:return
 a=p(d,'',9);el=E('w:hyperlink');el.set(qn('r:id'),a.part.relate_to(url,RT.HYPERLINK,is_external=True))
 r=a.add_run(url);r.font.size=Pt(9);r.font.color.rgb=RGBColor.from_string('006B89');r.underline=True
 el.append(r._r);a._p.append(el)
def pic(d,file,w=15.7,h=8.8):
 with Image.open(D/file) as im:x,y=im.size
 a=p(d,'',10);a.alignment=1;a.add_run().add_picture(str(D/file),width=Cm(min(w,h*x/y)))
def table(d,data,widths,size=10):
 video.d=d
 t=video.grid(data,widths,size)
 for row in t.rows:
  for cell in row.cells:
   for a in cell.paragraphs:
    a.paragraph_format.line_spacing=1.04
    a.paragraph_format.space_before=a.paragraph_format.space_after=Pt(3)
 return t
def group(d,anchor,fn):
 marker=next(a._p for a in d.paragraphs if a.text.strip()==anchor)
 before=list(d._element.body)[-2]
 fn(d)
 for e in list(before.itersiblings()):
  if not e.tag.endswith('sectPr'):marker.addprevious(e)
 marker.getparent().remove(marker)
def first(d):
 head(d,'PCTU    /    NGHIÊN CỨU PHÂN CÔNG NHÂN SỰ',12,False)
 head(d,'Thay đổi so với v2',24,False)
 p(d,'Vì sao một lịch có thể dùng ít giờ hơn mà vẫn bỏ sót việc?',16,True)
 p(d,'Bản này đặt kết quả xếp lịch cạnh số việc chưa giao. Khi một việc bị bỏ lại, giờ thực giảm nhưng điểm phạt tăng mạnh. Để thấy ảnh hưởng của lựa chọn đó, chương 5 so sánh cả điểm đầy đủ và phần chỉ gồm giờ cùng chi phí trễ.',13)
 table(d,[['Vị trí','Nội dung sửa'],['Chương 2–4','Phân biệt công thức có sẵn, phần điều chỉnh và thiết kế riêng. Các số (4.1)–(4.23) dùng chung cho báo cáo và kịch bản.'],['Chương 4','Thêm sơ đồ và hai lịch cho Mai, Nam, Lan. Chỉ rõ quy tắc xếp hạng, biến chưa giao và cách tính điểm lịch.'],['Chương 5','Tách Mô phỏng A, B khỏi chiến lược CL1–CL5. Đối chiếu với tỷ lệ trễ nền, phân rã số giờ, kiểm tra khoảng cách và giới hạn giải.'],['Đối chứng mới','Chạy lại với Ridge cho Mô phỏng A và trung vị của cây tăng cường cho Mô phỏng B. Phân biệt thay cấu hình dự báo với thay chiến lược.'],['Phụ lục','Ghi riêng nguồn công thức, trang ghi công tác giả và mã nghiên cứu. Mã tra cứu khớp với NGUON_CONG_THUC.csv.']],[3.6,12.4],11)
 head(d,'Cách đọc bằng chứng',14,False)
 p(d,'Trang ghi công xác nhận thông tin xuất bản. Ảnh khung đỏ chỉ ra biểu thức, mô tả hoặc đoạn mã thực sự được đối chiếu. Các khoản phạt trong (4.4) do nhóm nghiên cứu chọn. Không có bài báo nào được dùng để thay thế bằng chứng cho thiết kế riêng đó.')
 p(d,'Đây là nghiên cứu độc lập trên dữ liệu mô phỏng và dữ liệu công khai. PCTU chưa tích hợp vào SmartBee.',12,True,'0B5D61')
def formulas(d):
 from refs_v3 import rows
 for n,title,tex,note,demo,source in rows:
  i=int(n)
  if i in (1,4,7,10,13,16,19,21):
   head(d,('4.16. Công thức dùng trong nghiên cứu' if i==1 else 'Chương 4   /   '+{4:'Hàm mục tiêu và dự báo giờ',7:'Đánh giá xác suất và nhãn trễ',10:'Lịch sử và dự báo theo cây',13:'Phân vị và xác suất',16:'Thứ hạng và phân công',19:'Tìm lịch và sinh dữ liệu',21:'Mốc so sánh và độ bất định'}[i]))
  head(d,f'(4.{n})   {title}',13,False)
  math_picture(p(d),tex)
  p(d,note)
  p(d,demo,11.5,False,'0A6463')
  p(d,source,10,False,'495968',10)
  if i==4:p(d,'[7] cung cấp khung ý tưởng dự báo rồi tối ưu. Hàm mục tiêu cụ thể là thiết kế của nghiên cứu này. Ký hiệu L tương ứng đỉnh tải z và M tương ứng mức phạt P trong mô tả bài toán.',11)
  if i==20:
   for t in [r'a_A=0{,}76E+0{,}95c+3(1-m)+0{,}14B-0{,}7\ell-1{,}2v',r'a_B=a_A+0{,}55c^2(1-m)+0{,}28B\,\mathbf{1}\{c>2\}-1{,}5v\ell']:
    math_picture(p(d),t)
   p(d,'E là dự toán, c là độ khó, m là kỹ năng, B là giờ tồn, ℓ là cấp và v là số việc cùng loại đã xong chặn ở 20 rồi chia 20. Mô phỏng A đặt σ = 0,18. Mô phỏng B đặt σ = 0,09 + 0,065c. Nhiễu chuẩn chung theo việc và riêng theo cặp độc lập với nhau.',11)
def results(d):
 head(d,'5.13. Khi luôn báo cùng một xác suất')
 p(d,'Tỷ lệ trễ quan sát trên kỳ kiểm tra là mốc mô tả. Nếu mọi việc cùng một điểm, AP bằng tỷ lệ trễ. Giá trị Brier tối thiểu của dự báo hằng là q(1 − q), theo phép khai triển ở mục 4.10.2.')
 head(d,'Bảng 5.11. Mốc hằng và logistic sau hiệu chuẩn trên kỳ kiểm tra',12,False)
 def ci(r):return f"{r['chenh']} [{r['ci_duoi']} đến {r['ci_tren']}]"
 table(d,[['Tập','Trễ / n','Chỉ số','Mốc','Logistic','Δ và KTC 95%']]+[[r['tap'],r['so_tre']+'/'+r['n'],r['chi_so'],r['gia_tri_moc'],r['gia_tri'],ci(r)] for r in src(3)],[2.8,2,1.8,1.6,1.9,5.9],9)
 p(d,'Nguồn BANG-03. Δ là logistic trừ mốc. Brier thấp hơn và AP cao hơn là thuận lợi. Dữ liệu do nhóm tạo có quy tắc trễ rất gần với dấu hiệu sẵn có, nên kết quả này chưa cho biết chất lượng trên dữ liệu vận hành.',11)
 head(d,'5.14. Khoảng cách thay đổi thế nào khi bỏ phạt?',14,False)
 head(d,'Bảng 5.12. So với lịch biết trước trên cùng 26 đợt mỗi tập',12,False)
 table(d,[['Tập','Cách','Giờ','Trễ','Vượt giờ','Chưa giao','Đủ (%)','Giờ và trễ (%)']]+[[r[k] for k in 'tap cl hours late overloaded unassigned gap gap_gio_tre'.split()] for r in src(4)],[2.65,1.25,1.85,1.45,1.8,2,1.95,3.05],9)
 p(d,'Nguồn BANG-04. Trễ và chưa giao tính theo việc, vượt giờ tính theo người. Hai cột cuối so cùng lịch biết trước. Cột phải bỏ cả phạt tải và phạt chưa giao. Chỉ số này có thể ưu ái lịch bỏ việc, vì vậy phải đọc cùng số việc chưa giao. CL3 ở B giảm từ 321,967% xuống 83,411% dù trung bình chỉ bỏ 0,031 việc.',10.5)
 head(d,'5.15. Quy mô và giới hạn của bộ giải')
 p(d,'Khoảng cách MIP là khoảng cách giữa nghiệm hiện có và cận của bộ giải trên cùng bài toán. Khoảng cách ở Bảng 5.12 dùng kết quả thực so với lịch biết trước. Hai đại lượng trả lời hai câu hỏi khác nhau.')
 head(d,'Bảng 5.13. HiGHS qua SciPy, thời hạn 60 giây mỗi lần giải',12,False)
 table(d,[['Tập','Người × việc','Lần','Giây','Dừng do giới hạn','Dự phòng','MIP TB (%)','MIP lớn nhất (%)']]+[[r['tap'],r['nguoi']+' × '+r['viec'],*[r[k] or '—' for k in 'n giay so_lan_limit so_lan_fallback mip_gap_tb_pct mip_gap_max_pct'.split()]] for r in src(6)],[2.55,2.4,1,1.7,1.6,1.8,2.15,2.8],9)
 p(d,'Nguồn BANG-06. Đặt đồng thời một nút và 60 giây. Không thể quy mọi lần dừng cho thời gian. Dấu gạch biểu thị không có giá trị báo cáo. Không thể suy ra tối ưu chỉ vì đã tìm được lịch hợp lệ. Thời gian đo có thể gồm chi phí trước và sau lời gọi bộ giải.',11)
 head(d,'5.16. Phân rã số giờ giảm theo người nhận cũ')
 a=src(13)
 table(d,[['Bảng 5.14. Đối chiếu CL3 với CL4',*[r['tap'] for r in a]]]+[[label,*[r[key] for r in a]] for key,label in zip('thieu_dot qua_dot doi_nguoi_pct gio_doi_nguoi_binh_thuong gio_doi_nguoi_qua_tai gio_viec_moi gio_giam'.split(),['CL3 có việc chưa giao (đợt)','CL3 có người vượt giờ (đợt)','CL4 chọn khác người đứng đầu (%)','Giờ giảm khi người cũ không vượt tải','Giờ giảm khi người cũ vượt tải','Đóng góp của việc được giao thêm (giờ)','Tổng giờ giảm mỗi đợt'])],[9.6,3.2,3.2])
 p(d,'Nguồn BANG-13. Đếm đợt có hiện tượng ở ít nhất một lần chạy. Tỷ lệ đổi người so với ứng viên đứng đầu hợp lệ, không phải tỷ lệ khác lịch CL3. Cả hai tập đều giảm nhiều giờ hơn ở nhóm người cũ không vượt tải. Phân nhóm mô tả này không tách được tác động nhân quả của phạt tải.',11)
 head(d,'5.17. Đổi cấu hình dự báo giờ',14,False)
 p(d,'Thí nghiệm gốc dùng hai rừng chọn trước. Lần chạy bổ sung chọn Ridge ở A và cây tăng cường phân vị ở B, lấy mức giữa. Giữ cách dự báo trễ và quy tắc giao việc. Không dùng dữ liệu tương lai để khớp mô hình ở thời điểm xếp lịch.',11)
 for k,r in enumerate([x for x in src(14) if x['chi_so']=='hours' and 'Rừng' in x['moc']]):
  p(d,f"{r['tap']} • {r['mo_hinh']} so với {r['moc']}, chênh lệch {ci(r)} giờ mỗi đợt. {r['nhan']}.",11,True,'0B5D61')
 head(d,'Bảng 5.15. Thay dự báo và thay cách giao')
 p(d,'Mỗi tập có 26 đợt. Nhóm đầu so với CL4 dùng rừng. Nhóm tiếp so với CL3 dùng cùng dự báo mới. Δ là CL4 mới trừ mốc. Các khoảng tin cậy 95% lấy mẫu lại theo đợt ghép cặp.',11)
 names={'hours':'Giờ','late':'Việc trễ','overloaded':'Người vượt giờ','unassigned':'Chưa giao','max_load':'Tải cao nhất','gap':'Cách mốc (%)'}
 for tag in ('Mô phỏng A','Mô phỏng B'):
  head(d,tag,12,False)
  table(d,[['Mốc','Chỉ số','Mốc','CL4 mới','Δ và KTC 95%','Bằng chứng']]+[[r['moc'],names[r['chi_so']],r['gia_tri_moc'],r['gia_tri'],ci(r),r['nhan']] for r in src(14) if r['tap']==tag and r['chi_so'] in list(names)[:4]],[2.25,2.35,1.8,1.9,5.2,2.5],8.5)
 p(d,'Nguồn BANG-14. So với rừng, Ridge ở A giảm 0,338 việc trễ nhưng tăng 0,392 người vượt giờ. Ở B chưa đủ bằng chứng về thay đổi trễ hoặc quá tải. Khoảng tin cậy chưa hiệu chỉnh đa so sánh. Việc chọn cấu hình theo kết quả dự báo đã biết khiến đây là phân tích bổ sung, không phải một lần xác nhận độc lập trên dữ liệu mới.',10)

def proofs(d):
 from refs_v3 import rows
 for r,(_,title,tex,*_) in zip(csvread(manifest),rows):
  id=r['id']
  head(d,f'Đối chiếu ({id})   /   {title}',15)
  pic(d,r['view'],15,8)
  p(d,r['ref']+' • '+r['heading']+' • '+r['time']+' • Loại '+r['type'],10,True)
  link(d,r['url'])
  pic(d,r['zoom'],15,4.5)
  math_picture(p(d),tex)
  if id in ['4.1','4.2','4.4']:p(d,'PCTU bổ sung   '+{'4.1':'uᵢ  •  cho phép chưa giao','4.2':'ĥᵢⱼ  •  thời gian theo từng cặp và Cⱼ theo người','4.4':'λH p̂ᵢⱼ   +   μz   +   PΣuᵢ'}[id],13,True,'B2411F')
  p(d,r['mapping'],11)
  for tag in ['code_','extra_','credit_']:
   if not r.get(tag+'view'):continue
   credit=tag=='credit_'
   head(d,('Ghi công tác giả' if credit else 'Thiết kế của nghiên cứu này')+'   /   ('+id+')')
   pic(d,r[tag+'view'])
   p(d,r[tag+'ref']+' • '+r[tag+'heading']+' • '+r[tag+'time'],11,True)
   link(d,r[tag+'url'])
   pic(d,r[tag+'zoom'],15,6)
   p(d,r[tag+'mapping'],11)
   if credit:p(d,'Trang này dùng để ghi công tác giả. Xem trang đối chiếu công thức để biết biểu thức thực sự được sử dụng.',11)
def bib(d):
 from refs_v3 import REFS
 head(d,'Tài liệu tham khảo')
 for i,s in enumerate(REFS,1):
  a=p(d,f'[{i}] {s}',11);a.paragraph_format.keep_together=True
def prepare():
 import reference_v2,refs_v3
 records={r['id']:r for r in csvread(manifest)}
 sc=video.scenes()
 for i,a in enumerate(sc,1):
  if i==18:a[2]=a[2].replace('bằng trung vị','bằng Ridge ở A và trung vị ở B')
  if i==7:a[5]='Breiman (2001) • EXP-19/rung.json'
  if i not in video.tex:continue
  id=a[4];r=records[id]
  video.tex[i]=refs_v3.MATH[id]
  a[2]+=f"\n0–2 giây • {Path(r['view']).name} (khung đỏ). 2–3 giây • {Path(r['zoom']).name}. 3–5 giây • chuyển sang ({id}), tô xanh ký hiệu tương ứng, cam cho phần thêm. Góc dưới ghi {r['ref']} · {r['heading']}."
  if id=='4.4':a[2]+=' Tiếp theo dùng ảnh mã CT-4.4, tô cam các khoản phạt.'
 video.scenes=lambda:sc
 video.ex[7]='Việc thứ ba • Ba cây cho 3, 4 và 2 giờ. Trung bình (3 + 4 + 2) / 3 = 3 giờ.'
 video.ex[8]+=' Lá ở vòng hai lấy trung bình phần dư của nhiều việc.'
 return sc
def makevideo():
 import reference_v2
 prepare()
 video.out=script
 video.comparison=lambda:results(video.d)
 def finish(d):
  for a in d.paragraphs:
   for run in a.runs:
    if 'Cả ba cây cùng' in run.text:run.text=run.text.replace('Cả ba cây cùng cho 6 giờ ở việc cuối.',video.ex[7])
  proofs(d);bib(d)
 reference_v2.append_reference=finish
 video.render()
def assemble():
 from body_v3 import build
 d=build()
 for para in d.paragraphs:
  if '(3.2)' in para.text:para.text=para.text.replace('(3.2)','(4.20)')
 a=d.paragraphs[0];a.paragraph_format.page_break_before=True
 a.insert_paragraph_before('[[FIRST]]')
 group(d,'[[FIRST]]',first)
 group(d,'[[FORMULAS]]',formulas)
 group(d,'[[RESULTS]]',results)
 proofs(d);bib(d);d.save(report)
def export(path):
 import win32com.client
 app=win32com.client.DispatchEx('Word.Application')
 try:
  doc=app.Documents.Open(str(path),ReadOnly=True)
  doc.ExportAsFixedFormat(str(path.with_suffix('.pdf')),17)
  doc.Close(False)
 finally:
  try:app.Quit()
  except Exception:pass
if __name__=='__main__':
 merge()
 for arg in sys.argv[1:]:
  if arg=='report':assemble()
  if arg=='video':makevideo()
  if arg=='pdf':export(report)
  if arg=='clip':export(script)

