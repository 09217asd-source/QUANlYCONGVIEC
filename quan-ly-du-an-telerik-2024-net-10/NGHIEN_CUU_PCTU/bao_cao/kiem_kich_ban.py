import re,sys
from dung_video_v2 import Document,out,scenes,clock,tex
def check(path):
 if str(path).endswith('_nguon.docx'):
  from ghep_v3 import prepare
  expected=prepare()
 else:expected=scenes()
 doc=Document(path)
 tables=[t for t in doc.tables if t.cell(0,0).text=='Lời đọc']
 bib=[p.text for p in doc.paragraphs if re.match(r'^(?:\d\d|\[\d+\])\s+',p.text)]
 errors=[];total=0
 if len(tables)!=20:errors.append('Số cảnh')
 for i,(t,a) in enumerate(zip(tables,expected),1):
  v,h,c,f,s=[r.cells[1].text for r in t.rows]
  count=sum({'pctu':4,'smartbee':2,'ridge':2,'logistic':3,'brier':2}.get(w,1) for w in re.findall(r'\w+',v.lower()))
  total+=count
  text=(v+' '+c).lower()
  # Loại mạo từ trong cụm danh từ chỉ khái niệm, không chỉ số đo.
  text=re.sub(r'\bmột (?=phép chỉnh|câu hỏi|phần mức sửa)', '',text)
  num=set(re.findall(r'\b(?:\d+(?:[.,]\d+)?|ba phần tư|tám mươi|ba mươi|hai mươi sáu|hai mươi|chín mươi|một|hai|ba|bốn|năm|sáu|bảy|tám|chín|mười|không giờ)\b',text))
  codes=re.findall(r'\b(?:S[1-5]|B1|M3|BANG|phương pháp C)\b',v+' '+c,re.I)
  missing=[]
  for ref in s.split('•'):
   if '(' not in ref:continue
   names,year=ref.strip().split('(')
   if not any(all(x.strip() in b for x in names.split('&')) and '('+year in b for b in bib):missing.append(ref)
  print(f'{i:02} | {count} âm tiết | {len(num)} số {sorted(num)} | mã {codes} | thiếu {missing}')
  if count>80 or len(num)>3 or codes or missing or [v,h,c,s]!=[a[1],a[2],a[3],a[5]]:errors.append(i)
  if i in tex and ('('+a[4]+')' not in f or not t.cell(3,1)._tc.xpath('.//w:drawing')):errors.append('CT '+str(i))
 if total>1600:errors.append('Tổng')
 print('Tổng',total,'Lỗi',errors)
 return bool(errors)
if __name__=='__main__':sys.exit(check(sys.argv[1] if len(sys.argv)>1 else out.with_name('KICH_BAN_VIDEO_PCTU_v2_nguon.docx')))
