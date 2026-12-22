from kiem_chung.kc_nguon import *
reviews="""b add_exactly_one buộc mỗi việc có đúng một người. PCTU thêm uᵢ cho phép chưa giao. Không dùng chú thích sai ở đoạn trên làm căn cứ.
b Biểu thức tổng task_sizes nhân x bị chặn bởi total_size_max. PCTU thay kích thước cố định bằng giờ theo cặp, sức chứa bằng từng Cⱼ.
c Chỉ tạo biến khi đủ điều kiện và đủ công suất. Tải cực đại chặn tổng giờ bằng công suất nhân biến tải khi μ dương.
b+c min cᵀx là khuôn MILP. Dòng loss cộng giờ với λH nhân nguy cơ, append thêm phạt bỏ việc, ghép μ vào cuối. Elmachtoub và Grigas chỉ cung cấp khung ý tưởng.
a w là β, α giữ nguyên. Tài liệu viết bình phương chuẩn, tương đương tổng bình phương, hệ số chặn tách riêng.
a Đổi chỉ số tính từ 0 thành từ 1 và đổi n_samples thành n, vẫn lấy trung bình trị tuyệt đối.
a Khung bao tổng bình phương sai khác cho một lớp dương. Bản cộng cả hai lớp gấp đôi do hai sai khác đối dấu.
c Khai triển hai vế cùng cho p² − 2pq + q. Với q cố định, cực tiểu tại p = q. Đây là phép suy ra tại mục 4.10.2.
c So sánh hai ngày sau normalize dùng dấu lớn hơn nghiêm ngặt. Đây cũng là quy tắc nhãn ở (3.1).
c Việc hoàn tất trước lúc giao làm lịch sử. ontime lấy trung bình 1 − late, ratio lấy trung vị, load cộng dự toán còn mở.
a Dòng mô tả predict ghi rõ trung bình kết quả các cây. Viết tổng dự báo chia số cây là diễn giải trực tiếp.
a Cộng cây hₘ đã nhân tốc độ học ν vào dự báo trước, đúng chỉ số m.
a α đổi thành q. Với phần dư y − ŷ không âm nhân q, âm nhân q − 1. Trang lấy trung bình, thẻ nêu từng quan sát.
a Đặt Xᵢw + w₀ bằng xᵢᵀβ + β₀ và mã hóa trễ là lớp 1. expit đúng dấu.
a Công thức gốc có exp(Af + B). Viết sigmoid(af + b) đòi A = −a và B = −b. Bản ghi Platt không dựa vào DOI giả định.
a Trọng số mỗi Pₙ là mức tăng Rₙ − Rₙ₋₁. Davis và Goadrich cung cấp bối cảnh đường precision–recall.
a Khung ghi Z = n/(n + K). K bằng k, số quan sát để trọng số cá nhân đạt một nửa khi k dương.
c Lọc theo công suất còn lại trước khi lấy max rank, giữ thứ tự đầu vào. Điểm đúng hạn riêng được học từ bốn biến.
a MOSEK nêu cận dưới của bài toán nới lỏng và điều kiện loại nhánh khi không thể cải thiện. Chứng cứ cho nguyên lý chung, không xác nhận chi tiết nội bộ HiGHS.
c Hai công thức base và σ tách kịch bản. Làm tròn giờ đến ba số lẻ rồi tính số ngày bằng trần của (giờ + tồn)/8 theo (3.2).
c Oracle thay giờ và trễ khi tính chi phí, tải dùng giờ thật, điều kiện sức chứa vẫn dùng pred_hours.
a SciPy mô tả percentile hai phía. KTC 95% xác định đầu 2,5% và 97,5%. Cách ghép cặp do nghiên cứu chọn.
c objective tính trên kết quả thực. gap lấy điểm mỗi lịch chia điểm lịch biết trước cùng đợt, trừ một rồi nhân 100.""".splitlines()
idx=csvdata('NGUON_CONG_THUC')
versions={(k,r['id']):r for k,r in sources()}
checks={(f.stem,r['id']):r for f in A.glob('*.json') for r in json.loads(f.read_text('utf8'))}
assert len(reviews)==len(idx)==23
txt=['# KC-NGUON • Kiểm tra độc lập của A2','','Đối chiếu 23 công thức theo chỉ mục NGUON_CONG_THUC.csv. (3.1) dùng lại (4.9), (3.2) được kiểm thêm ở (4.20). Playwright mở lại từng địa chỉ, kể cả các trang ghi công. Đã xem khung đỏ và ảnh phóng to riêng, so ký hiệu và kiểm tra các dòng mã bằng git show.','', 'Các tệp HTML lưu tại máy khớp SHA-256 trong chỉ mục. SHA của DOM mở lại khác bản lưu ở cả 29 lượt kiểm tra trực tuyến. Nội dung công thức, câu trích hoặc tiêu đề ghi công vẫn hiện diện. Không suy diễn tính đồng nhất từng byte từ việc kiểm tra nội dung. Hai cột SHA đầy đủ, thời điểm, địa chỉ đích và SHA ảnh có trong [nhật ký](../kiem_chung/KC-NGUON).', '', 'Tài liệu nhánh scikit-learn 1.9 hiện là 1.9.1, môi trường chạy 1.9.0. SciPy dùng trang 1.17.0, môi trường 1.17.1. OpenAlex là bản ghi thư mục, không thay nguồn công thức. Bản ghi trực tuyến của Elmachtoub và Grigas ghi 2021, bản tạp chí 2022. Bản sách Efron và Tibshirani 1993 có bản ghi 1994.','', '| Công thức | Loại | Kết quả | Căn cứ đối chiếu | Bằng chứng |','|---|---|---|---|---|']
fail=False
for item,a in zip(idx,reviews):
 i=item['id'];tag,note=a.split(' ',1);links=[];errors=[]
 if item['type']!=tag:errors.append('loại')
 for (k,j),r in versions.items():
  if j!=i and not (j=='3.2' and i=='4.20'):continue
  obj=checks[k,j]
  prefix='credit_' if k=='doi' else ('extra_' if i=='4.20' and item['extra_view']==r['view'] else ('code_' if i=='4.4' and k=='code' else ''))
  for field in ('view','zoom','url','sha256','heading'):
   if item[prefix+field]!=r[field]:errors.append(prefix+field)
  if saved(k,r)['archive_ok'] is False or obj['red_pixels']<500:errors.append('SHA hoặc khung')
  for key in ['view','zoom']:
   if sha((B/r[key]).read_bytes())!=obj[key+'_sha']:errors.append(key)
  if k=='code':
   if not obj['marker']:errors.append('dòng đánh dấu')
   links.append(r['ref'])
  else:
   if obj.get('status')!=200 or obj['missing']:errors.append(k)
   links.append('['+('Ghi công' if k=='doi' else 'Trang')+']('+r['url']+')')
  links.append('[Ảnh](../bao_cao/'+r['zoom']+')')
 if errors:fail=True;print(i,errors)
 txt.append('| '+i+' | '+tag+' | '+('Không đạt '+str(errors) if errors else 'Đạt')+' | '+note+' | '+' • '.join(links)+' |')
if fail:sys.exit(1)
(R/'so_lieu/KIEM_NGUON_CONG_THUC.md').write_text('\n'.join(txt)+'\n','utf8')
print('Đạt 23/23')
