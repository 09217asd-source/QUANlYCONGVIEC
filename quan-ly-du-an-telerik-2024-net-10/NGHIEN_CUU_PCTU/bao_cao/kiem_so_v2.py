from dung_video_v2 import *
def check(path):
 doc=Document(path)
 tables=[[[c.text for c in row.cells] for row in t.rows] for t in doc.tables]
 err=[];n=0
 def test(ok,label):
  nonlocal n
  n+=1
  if not ok:err.append(label)
 def table(label):return next(t for t in tables if t[0][0]==label)[1:]
 for k,actual in [(2,table('Tập • n')[:len(data(2))]),(3,table('Tập • n')[len(data(2)):]),(4,[r for t in tables if t[0][0]=='Mỗi đợt' for r in t[1:]]),(14,table('Tập'))]:
  src=[r for r in data(k) if k!=14 or (r['moc']=='Rừng PCTU' and r['chi_so'] in ('hours','late','overloaded','unassigned'))]
  test(len(actual)==len(src),k)
  for j,(r,row) in enumerate(zip(src,actual)):
   vals=[r['lan_luot'],r['pctu'],r['biet_truoc']] if k==4 else [r['gia_tri_moc'],r['gia_tri']]
   test(row[-len(vals)-2:]==vals+[bounds(r),r['nhan']],(k,j))
   if k in (2,3):test(row[0].endswith(r['n']),('n',j))
 for j,row in enumerate(table('Giao lần lượt và lựa chọn của PCTU')):
  test(row[1:]==[list(r.values())[3+j] for r in data(13)],('13',j))
 for j,row in enumerate(table('Điều kiện')):
  k=['L1_M10','L0_M10','L1_M50','C0.7','E0.25'][j]
  m={r[3]:r for r in rows(B/'BANG-05_hien_thi.csv') if r[:3]==['S1',k,'S4']}
  x=m['hours'];test(row[1:]==[x[4],x[5]+' đến '+x[6],m['unassigned'][4]],('05',j))
 for r,x in zip(table('Lịch'),read(V/'VD-MINH-HOA/tong_diem.json').values()):
  test([float(y.replace('.','')) for y in r[1:]]==[x['hours'],x['risk_cost'],10*x['L'],10000*x['missing'],x['total']],r)
 for i,t in enumerate([t for t in tables if t[0][0]=='Lời đọc'],1):
  if i in ex:test(t[3][1].endswith(ex[i]),i)
 q=read(V/'VD-THUAT-TOAN/ket_qua.json')
 for i,r in enumerate(next(t[1:] for t in tables if t[0][1]=='Độ khó')):
  test(list(map(float,[v.replace(',','.') for v in r[1:]]))==[*q['X'][i],q['hours'][i],q['late'][i],*[z['residual'][i] for z in q['boost']['stages']]],i)
 print('Đối chiếu',n,'nhóm số. Số lỗi',len(err),err)
 return bool(err)
