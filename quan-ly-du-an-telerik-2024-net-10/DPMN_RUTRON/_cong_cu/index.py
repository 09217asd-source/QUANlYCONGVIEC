
groups={'Nhân sự':[2,8,9,10,11,12],'Công việc':[4,17,18,19,20,16],'Dự án':[3,5,6,15]}
db={int(p['id'][1:]):p for p in items}
title='Nhân sự, công việc và dự án'
body="""<!doctype html><html lang="vi"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Quy trình GAP</title>
<style>*{box-sizing:border-box}body{font:16px/1.55 'Segoe UI',sans-serif;margin:auto;max-width:1200px;padding:4vw;color:#153648;background:#f3f7f8}a{color:#096e68;text-decoration:none}a:hover{text-decoration:underline}nav{display:flex;gap:14px;flex-wrap:wrap}h1{line-height:1.2}input{margin:24px 0 4px;padding:14px;border:1px solid #bbd2d5;border-radius:8px;font:inherit;width:100%}section{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(295px,100%),1fr));gap:14px}article{background:white;border:1px solid #dce7eb;border-radius:12px;padding:20px;display:flex;flex-direction:column}article[hidden]{display:none}strong{font-size:18px}p{font-size:15px;color:#425868}footer{margin-top:auto;font-size:14px}small{color:#237677;font-weight:bold;letter-spacing:1px}</style>
<small>GAP &nbsp; / &nbsp; 16 QUY TRÌNH</small><h1>Nhân sự, công việc và dự án</h1><p style="display:flex;flex-wrap:wrap;gap:10px;margin:16px 0"><a style="color:#095348;background:#ecfff8;padding:8px 12px;border-radius:6px" href="../../BAOCAO/Video/DPMN/index.html">Kiểm tra 90 mục</a><a style="color:white;background:#066757;padding:8px 12px;border-radius:6px" href="../../BAOCAO/Video/DPMN/Bo90/Xem90.html">▶ Xem 90 video</a><a style="color:#095348;background:#ecfff8;padding:8px 12px;border-radius:6px" href="../../BAOCAO/Video/DPMN/Bo90/Xem57.html">57 video bổ sung</a></p><nav style="display:flex;flex-wrap:wrap;gap:14px;background:#e2f2ee;padding:16px;border-radius:10px"><strong>Từ dự án đến giao việc</strong><a href="../DPMN/P21_so_do.html">P21 · Tạo dự án</a> · <a href="../DPMN/P25_so_do.html">P25 · Đội dự án</a> → <a href="../DPMN/P22_so_do.html">P22 · Sơ đồ dự án</a> · <a href="../DPMN/P26_so_do.html">P26 · Kế hoạch nhiều việc</a> → <a href="../DPMN/P23_so_do.html">P23 · Tạo công việc</a> → <a href="../DPMN/P24_so_do.html">P24 · Gợi ý nhân sự</a></nav>
<p>Chọn một quy trình hoặc theo dõi từ hồ sơ nhân viên đến bàn giao dự án.</p><nav>"""
md=['# '+title,'[Mở mục lục ngoại tuyến](index.html)','Giữ nguyên thư mục _cong_cu để xem sơ đồ. Mã P tương ứng với bộ đầy đủ. Số bước có thể thay đổi ở các quy trình đã rút gọn.','Lộ trình tham khảo từ hồ sơ đến bàn giao gồm P08 → P03 → P17 → P18 → P19 → P20 khi có việc con hoặc lỗi → P05. Có thể vào thẳng bước tương ứng với trạng thái hiện tại.']
body+=' → '.join(f'<a href="P{i:02}_so_do.html">P{i:02} {s}</a>' for i,s in [(8,'Hồ sơ'),(3,'Dự án'),(17,'Giao việc'),(18,'Duyệt'),(19,'Thực hiện'),(20,'Kiểm thử'),(5,'Bàn giao')])+'</nav><input type="search" placeholder="Tìm theo mã hoặc tên quy trình" aria-label="Tìm quy trình"><div id="empty" hidden>Không tìm thấy quy trình phù hợp.</div>'
for group,ids in groups.items():
 body+=f'<div class="group"><h2>{group}</h2><section>'
 md.append('## '+group)
 for i in ids:
  p=db[i];k=p['id'];name=h(p['title'])
  body+=f'<article><small>{k} · {len(p["nodes"])} bước</small><strong><a href="{k}_so_do.html">{name}</a></strong><p>{h(p["scope"])}</p><footer><a href="{k}.md">Mô tả</a> &nbsp; · &nbsp; <a href="{k}.bpmn" download>Tải BPMN</a></footer></article>'
  md.append(f'- [{k} · {name}]({k}_so_do.html) · [Mô tả]({k}.md) · [BPMN]({k}.bpmn)')
 body+='</section></div>'
if drafts:
 body=body.replace('<p>Chọn một','<p style="background:#deefeb;padding:18px;border-radius:10px"><a href="CHOT_LUONG.html"><b>Chờ chốt · Quy trình động W01–W04 →</b></a><br>Thêm hoặc bớt quy trình, giữ phiên bản cũ và thay đổi cấp duyệt công việc.</p><p>Chọn một')
 md.insert(1,'[Chờ chốt · Quy trình động W01–W04](CHOT_LUONG.html) · [Quyết định đề xuất](CHOT_LUONG.md)')
md.insert(1,'[Kết quả đối chiếu](../DPMN/KET_QUA_DOI_CHIEU.md) · [90 mục kiểm tra](../../BAOCAO/Video/DPMN/index.html) · [Xem 90 video](../../BAOCAO/Video/DPMN/Bo90/Xem90.html) · [57 video bổ sung](../../BAOCAO/Video/DPMN/Bo90/Xem57.html)')
put('README.md','\n\n'.join(md))
put('index.html',body+"""<script>const norm=s=>s.normalize('NFD').replace(/[\\u0300-\\u036f]/g,'').toLowerCase().replaceAll('đ','d');document.querySelector('input').oninput=e=>{for(let a of document.querySelectorAll('article'))a.hidden=!norm(a.querySelector('small').textContent+' '+a.querySelector('strong').textContent).includes(norm(e.target.value.trim()));for(let g of document.querySelectorAll('.group'))g.hidden=!g.querySelector('article:not([hidden])');document.getElementById('empty').hidden=!!document.querySelector('article:not([hidden])')}</script></html>""")
