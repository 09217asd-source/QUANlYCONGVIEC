"""A5 • Biên tập riêng cho bản kể đã qua A4. Không ghi đè đầu vào."""
import dung_video_v2 as video
from pathlib import Path
import csv
VOICE = [
'Bạn sẽ giao việc đầu tiên cho ai? Mai mới vào nhóm. Nam đứng đầu danh sách. Lan cũng làm được. Nhưng trong bốn việc hôm nay, chỉ Nam sửa được lỗi thanh toán. Nếu chọn Nam ngay, lát nữa anh có còn đủ giờ không? Đây là tình huống giả định. Nhóm chưa tích hợp công cụ vào SmartBee.',
'Giao lần lượt là xét từng việc theo thứ tự có sẵn. Trong số người đủ kỹ năng và còn giờ, ai đứng đầu thì nhận việc. Nam nhận phần giao diện. Đến lượt sửa lỗi thanh toán, anh chỉ còn bốn giờ mà cần tới tám giờ. Mai còn giờ nhưng thiếu kỹ năng. Lỗi thanh toán đành để lại.',
'Lịch vừa rồi có vẻ tiết kiệm giờ. Nhưng ai sẽ sửa lỗi còn lại? Khi so lịch, hãy đếm cả việc chưa giao. Với việc đã giao, ta cộng giờ thực làm, đếm việc trễ và số người vượt giờ. Còn lúc xếp lịch, ta chưa biết những kết quả đó. Vậy phải dựa vào đâu?',
'Thử ghép Mai với việc làm giao diện. Máy dự báo Mai cần bao lâu và dễ trễ hạn đến đâu. Với Nam và Lan, máy cũng làm như vậy. Từ các cặp đủ điều kiện, công cụ có tên PCTU đề xuất lịch cho cả đợt. Nhóm đề nghị để trưởng nhóm xem xét trước khi áp dụng.',
'Hãy dừng đồng hồ ngay lúc giao việc. Lúc này ta biết độ khó, dự toán, hạn giao và lượng việc Mai đang làm. Muốn biết Mai thường có đúng hẹn hay không, ta chỉ xem những việc đã xong trước lúc này. Ngày hoàn thành việc mới phải che đi. Xong đúng ngày hẹn vẫn được tính là đúng hạn.',
'Thử đoán giờ làm từ độ khó và kinh nghiệm. Mỗi thông tin có trọng số cho biết nó góp bao nhiêu vào dự báo. Trên sáu việc mẫu, hồi quy Ridge tìm cách giảm tổng bình phương sai số, đồng thời phạt trọng số lớn. Hãy xem khi tăng mức phạt, dự báo cho việc cuối thay đổi ra sao.',
'Cây quyết định hỏi từng câu, chẳng hạn việc này có khó không. Theo câu trả lời, ta tới nhóm việc tương tự ở cuối nhánh và lấy số giờ trung bình. Đổi mẫu học có thể làm cây đổi dự báo. Rừng ngẫu nhiên lấy trung bình của nhiều cây. Hãy thử cộng ba dự báo trên hình rồi chia đều.',
'Lần này các cây học nối tiếp nhau. Với cách tính sai số bình phương, ta lấy giờ thật trừ giờ vừa đoán. Phần chênh đó gọi là phần dư. Cây sau học cách đoán phần dư. Máy chỉ cộng một phần mức sửa vào dự báo cũ. Hãy nhìn khoảng cách đến giờ thật thu hẹp trong ví dụ.',
'Nếu đoán thiếu giờ dễ làm cả nhóm lỡ hẹn thì sao? Ta đổi cách phạt. Ở phân vị chín mươi, đoán thiếu bị phạt gấp chín lần đoán thừa cùng mức. Học ở các phân vị khác nhau, ta có mốc thấp, giữa và cao. Mốc giữa là trung vị. Việc thật vẫn có thể nằm ngoài khoảng này.',
'Hồi quy logistic biến điểm rủi ro thành xác suất trễ nhờ đường cong hình chữ S. Máy báo tám mươi phần trăm. Trong mười việc tương tự, ta mong khoảng tám việc trễ. Nếu tỷ lệ quan sát khác xa dự báo, ta dùng tập riêng để chỉnh xác suất. Muốn biết chỉnh có ích không, phải thử trên việc mới.',
'Các việc trên hình có mức sai lệch tuyệt đối là một, hai và không giờ. Trung bình ta sai một giờ mỗi việc. Còn điểm Brier đo xác suất dự báo cách kết quả thật bao xa bằng cách bình phương độ lệch rồi lấy trung bình. Muốn biết máy có xếp việc trễ lên đầu, ta xem thêm điểm xếp hạng.',
'Trở lại lịch của Mai. Mỗi việc giao cho một người đủ kỹ năng hoặc đánh dấu chưa giao. Tổng giờ dự báo của từng người phải vừa giờ trống. Để chấm lịch, nhóm chọn cộng giờ dự báo với ba khoản phạt cho nguy cơ trễ, dồn tải và việc chưa giao. Điểm càng thấp, lịch càng được ưu tiên.',
'Giờ bạn thử chuyển việc giao diện từ Nam sang Mai. Cả hai đều cần bốn giờ theo dự báo. Nam dành được tám giờ để sửa lỗi thanh toán. Lịch mới cần nhiều giờ hơn vì giao thêm được việc. Nhưng nhờ tránh khoản phạt bỏ việc rất lớn, tổng điểm lại thấp hơn. Đó là lý do máy đề xuất đổi người.',
'Hãy tưởng tượng chia các lịch thành hai nhánh, giao phần giao diện cho Nam hoặc không. Trong mỗi nhánh, ta tạm cho phép chia nhỏ việc để tìm mức điểm thấp nhất có thể. Nếu ngay cả mức ấy cũng không tốt hơn lịch đang giữ, ta bỏ cả nhánh. Đây là cách minh họa nguyên lý tìm lịch.',
'Mai chưa làm việc loại này. Ta thử dùng mức chung của nhóm. Sau mười việc cùng loại, lịch sử của Mai và mức chung có trọng số ngang nhau. Sau ba mươi việc, phần của Mai là ba phần tư. Đó là quy tắc nhóm đang thử. Chưa có kết quả cho thấy quy tắc này cải thiện lịch.',
'Khi Nam nhận việc, ta không biết Mai sẽ mất bao lâu nếu cũng nhận việc ấy. Nhóm tạo hai mô phỏng để biết kết quả cho từng cặp hợp lệ. Ở mô phỏng biến động, việc càng khó, số giờ càng khó đoán. Lịch biết trước kết quả là mốc so sánh. Khi giao việc thật, ta không có lợi thế ấy.',
'Ở mô phỏng B, trung vị do cây dự báo sát giờ thực hơn dự toán ban đầu. Ở mô phỏng A, máy nhận ra việc trễ khá dễ vì hạn và tải đã nằm trong quy tắc tạo nhãn. Còn trên dữ liệu phần mềm công khai, chưa đủ bằng chứng rằng cách dự báo mới tốt hơn dự toán gốc về giờ.',
'Qua hai mươi sáu đợt ở mỗi mô phỏng, xếp cả đợt giảm giờ làm và việc trễ trung bình so với giao lần lượt. Chưa đủ bằng chứng là giảm việc chưa giao. Đổi cách dự báo giờ lại cho thấy sự đánh đổi. Ở mô phỏng A, dùng Ridge thay rừng giảm thêm giờ nhưng tăng số người vượt giờ.',
'Phần lớn số giờ giảm nằm ở những việc đổi người dù người cũ không quá tải. Khi giao lần lượt, mỗi mô phỏng có hai mươi đợt ghi nhận người vượt giờ trong ít nhất một lần chạy. Đây là mô tả. Khi thử giảm giờ trống, giờ làm giảm nhưng số việc chưa giao lại tăng.',
'Bạn còn chọn Nam cho phần giao diện không? Với giờ và nguy cơ trễ giả định, máy chọn Mai để Nam còn giờ sửa lỗi. Nhóm đề xuất để trưởng nhóm xem lại lịch trước khi quyết định. Nghiên cứu dùng mô phỏng và dữ liệu công khai. PCTU chưa tích hợp vào SmartBee và chưa được kiểm chứng tại doanh nghiệp.'
]
DIRECTION=[
'Giữ ba tên cạnh thanh giờ. Đặt bốn thẻ theo thứ tự đầu vào, gắn biểu tượng khóa và chữ “Chỉ Nam” cạnh thanh toán. Dừng để người xem chọn.',
'Tô riêng hạng và giờ. Nam nhận giao diện trước, thanh giờ co từ 8 còn 4. Giữ chỗ thanh toán trống và gắn nhãn “Thiếu 4 giờ”.',
'Đặt thẻ chưa giao cạnh đồng hồ. Lần lượt hiện bốn thước đo. Gắn nhãn “Sau khi làm” rồi tua ngược về “Khi giao”.',
'Ghép cùng thẻ giao diện với từng người. Vẽ hai nhánh song song đi vào khối xếp lịch. Khối duyệt dùng nét đứt và nhãn “Đề xuất”.',
'Trước vạch giao việc, đánh dấu việc đã xong. Che toàn bộ kết quả tương lai. Chuyển ngày xong qua vạch hạn. Thẻ phụ (4.10) chỉ dùng khi giải thích lịch sử.',
'Tô cùng màu mỗi đầu vào với trọng số tương ứng. Giữ sáu việc, đổi mức phạt, khoanh giờ dự báo của việc cuối. Ghi “Minh họa trên mẫu học”.',
'Dùng việc thứ ba cho cả hai hình. Cây đơn đi theo độ khó 2 và kinh nghiệm 6. Chuyển sang rừng riêng, mở từng đồng hồ, chờ người xem tính rồi hiện trung bình.',
'Vẽ đường ngang ở giờ thật. Mở từng bước dự báo của việc cuối. Ghi “Sai số bình phương”. Chỉ sau khi ẩn hình mới chuyển sang cách phạt khác.',
'Trục ngang là giờ thật trừ dự báo, trục dọc là mức phạt. Phía phải dốc hơn. Đổi hình sang thước giờ có ba mốc, ghi “Không bảo đảm bao phủ”.',
'0–18 giây minh họa đường cong. 18–30 giây minh họa (4.15) bằng hình và ví dụ chỉnh trên tập giả định. 30–40 giây cho xem hình hiệu chuẩn thực nghiệm riêng, nêu hai trục và đường chéo. Không khẳng định chỉnh tốt hơn.',
'0–15 giây mở thẻ sai số giờ. 15–28 giây minh họa (4.7) bằng hình và điểm của việc trễ. 28–40 giây minh họa (4.16) bằng hình, đưa việc trễ lên đầu. Để (4.8) ở tra cứu mốc hằng.',
'Khóa cặp không hợp lệ và kiểm tra giờ từng người theo (4.1)–(4.3) bằng hình. Mở từng khoản phạt của (4.4). Ghi “Nhóm tự chọn mức phạt”.',
'Trước khi hiện điểm, chờ người xem đổi thẻ giao diện. Chỉ rõ Mai vẫn làm tài liệu. Mở lần lượt từng tổng, giữ hai lịch cạnh nhau. Không đọc tổng điểm như giờ.',
'Ghi “Minh họa nguyên lý, không phải nhật ký giải”. Tô cận bằng nét đứt, lịch hợp lệ bằng nét liền. HiGHS qua SciPy. Riêng thử quy mô đặt cả 1 nút và 60 giây. Không quy mọi lần dừng cho hết giờ.',
'Giữ nguyên độ dài thanh, chia phần cá nhân và phần nhóm bằng màu kèm chữ. Tăng số việc cùng loại đã xong. Giữ nhãn thử nghiệm suốt cảnh.',
'Hiện từng cặp và kết quả giả định. Tách hai dải thời gian. Dự báo chia 36/8/8 tuần học, chỉnh và kiểm tra. Xếp lịch dùng 26 tuần lịch sử rồi xét 26 đợt. Khi minh họa (4.21), giữ giới hạn công suất theo giờ dự báo.',
'5–15 giây so sai số giờ ở B. 15–28 giây so Brier và AP ở A với tỷ lệ nền. 28–40 giây chuyển sang SiP, chỉ xét giờ. Mỗi lần chỉ mở một hàng thẻ 17, kèm cỡ mẫu, đơn vị, khoảng tin cậy và mức chứng cứ.',
'0–25 giây giữ hai rừng dự báo giờ và trễ. So giao lần lượt với xếp cả đợt trên thẻ 18, tách A và B, đánh dấu việc chưa giao. 25–40 giây giữ cách xếp cả đợt, đổi dự báo giờ. Mở hàng vượt giờ ở A của Bảng 5.15 kèm khoảng tin cậy.',
'0–15 giây mở phần giờ ở nhóm người cũ không vượt tải. 15–28 giây ghi 20/26 đợt mỗi tập, mỗi đợt 5 lượt, chỉ cần một lượt có người vượt giờ. 28–40 giây chỉ so gốc với 70% công suất ở tuần 27, mô phỏng A.',
'Đặt lịch cảnh 13 cạnh câu hỏi đầu phim. Tô riêng Mai làm giao diện và Nam sửa lỗi. Nối lịch đề xuất với quyền duyệt bằng nét đứt. Giữ giới hạn nghiên cứu đến hết.'
]

def edit(sc):
 assert len(sc)==len(VOICE)==len(DIRECTION)==20
 sources={5:'src_nc/dac_trung.py • src_nc/lam_sach.py • BANG-01',7:'Breiman (2001) • VD-THUAT-TOAN/ket_qua.json · tree • EXP-19/rung.json · trees',10:'Cox (1958) • Platt (1999) • Niculescu-Mizil & Caruana (2005) • VD-THUAT-TOAN · logistic • HINH-02',11:'Ví dụ giả định • Brier (1950) • Davis & Goadrich (2006) • scikit-learn [43] • CT 4.6–4.8, 4.16',12:'Ross & Soland (1975) • Elmachtoub & Grigas (2022) • Phạt riêng của nhóm • src_nc/toi_uu.py • CAU_HINH.yaml',18:'BANG-04 v2 · CL4 trừ CL3 • BANG-14 v3 · Ridge CL4 trừ Rừng CL4 • Efron & Tibshirani (1993)',19:'BANG-13 v3 · qua_dot, seeds, gio_doi_nguoi_binh_thuong • BANG-05 · L1_M10 và C0.7',20:'VD-MINH-HOA · lich_pctu.csv • src_nc/vi_du_video.py • BANG-04'}
 captions={1:'Minh họa • Giờ và nguy cơ trễ giả định\nCó nên giao ngay cho Nam?',4:'PCTU • Dự báo giờ và nguy cơ trễ → Xếp cả đợt\nĐề xuất để trưởng nhóm duyệt',8:'Cây tăng cường • Sửa phần sai còn lại',11:'Sai số giờ và điểm Brier càng thấp càng tốt\nĐiểm xếp hạng AP càng cao càng tốt',14:'Minh họa nhánh và cận • Chỉ giữ nhánh còn cơ hội',18:'Mô phỏng • So hai cách giao việc\nĐổi dự báo giờ ở A • Ít giờ hơn, thêm người vượt giờ',19:'Mô phỏng • Kiểm tra cả việc chưa giao\nPhân nhóm chỉ mô tả kết quả',20:'Đề xuất để trưởng nhóm duyệt\nChưa kiểm chứng tại doanh nghiệp'}
 with (Path(__file__).parent/'NGUON_CONG_THUC.csv').open(encoding='utf-8-sig') as f:refs={r['id']:r for r in csv.DictReader(f)}
 for i,a in enumerate(sc,1):
  a[1]=VOICE[i-1];a[2]=DIRECTION[i-1];a[3]=captions.get(i,a[3]);a[5]=sources.get(i,a[5])
  if i in video.tex:
   r=refs[a[4]]
   a[2]+='\n0–2 giây • '+Path(r['view']).name+' (khung đỏ). 2–3 giây • '+Path(r['zoom']).name+'. 3–5 giây • hiện công thức chính, tô xanh ký hiệu chung, cam phần thêm. Góc dưới ghi '+r['ref'].split(' • ')[0].split(' — ')[0]+'.'
   if i in [12,13]:a[2]+=' Tiếp theo mở ảnh mã CT-4.4, chỉ phần phạt.'
 sc[1][0]='Vì sao Nam không còn đủ giờ?'
 sc[3][4]='Dự báo song song. Không nối đầu ra giờ vào bộ phân loại. Duyệt lịch là bước đề xuất.'
 video.ex[7]='Việc thứ ba • Ba cây dự báo 3, 4 và 2 giờ. Trung bình (3 + 4 + 2) / 3 = 3 giờ.'
 video.ex[11]='Ví dụ giả định • Sai số tuyệt đối 1, 2, 0 giờ. MAE = (1 + 2 + 0) / 3 = 1 giờ. Tra cứu riêng Brier và AP, chỉ minh họa bằng thẻ.'
 video.ex[18]='Minh họa cách tính • Nếu lịch đạt 110 điểm và mốc đạt 100, khoảng cách là 10%. Đây là tỷ lệ chênh điểm, không phải tỷ lệ giờ tiết kiệm.'
 return sc

def finish(d):
 changes={
  'Cả ba cây cùng cho 6 giờ ở việc cuối.':video.ex[7],
  'tree, forest, boost.stages, quantiles, logistic.':'tree, boost.stages, quantiles, logistic. Rừng ở cảnh 07 lấy riêng từ EXP-19/rung.json, seed 49, việc thứ ba.',
  'Nguồn • VD-MINH-HOA, cột score, person và tong_diem.json.':'Nguồn • VD-MINH-HOA, cột score, person và tong_diem.json. Hai giới hạn của phép thử quy mô ghi ở BANG-06 v3.',
  'Nguồn, số công thức và mã tệp không đọc.':'Không đọc mã nguồn. Giữ một công thức chính mỗi cảnh. Công thức phụ chỉ minh họa bằng hình. Khi mở riêng để tra cứu, dùng ảnh nguồn 2 giây, phóng 1 giây rồi hiện công thức đồng màu. Ghi nguồn và tên mục dưới hình.',
  'Bản đầu, cảnh 14–15. Ba cặp giờ và phép tính giữ ở cảnh 11.':'Giả định. Dự báo 4, 6, 3 giờ. Thực tế 5, 8, 3. Báo trễ 0,8 và trễ thật cho Brier 0,04.',
  'Ba sai số một, hai, không. Bình quân một giờ.':'Ba việc, sai trung bình một giờ.',
  'VD-THUAT-TOAN/ket_qua.json • X, hours, quantiles[0.9].':'VD-THUAT-TOAN/ket_qua.json • X, hours, quantiles[0.9]. Cảnh 07 dùng EXP-19/rung.json • trees.',
  'BANG-04 • chenh_lech, cột n. MO_TA_TAP_S.md • lịch tuần.':'BANG-04 v2 • n. BANG-13 v3 • qua_dot, seeds. BANG-14 v3 • overloaded, chenh. MO_TA_TAP_S.md • lịch tuần.',
  'Hai lịch, dòng thanh toán • person.':'Dòng giao diện và thanh toán • person, pred_hours theo cặp trong jobs.',
  'Trưởng nhóm duyệt':'Đề xuất duyệt',
  'HINH-04_v2 • tải từng người.':'Thử công suất • cùng tuần, không suy rộng.'
 }
 for p in list(d.paragraphs)+[p for t in d.tables if t.cell(0,0).text!='Lời đọc' for row in t.rows for c in row.cells for p in c.paragraphs]:
  for r in p.runs:
   s=r.text
   for x,y in changes.items():s=s.replace(x,y)
   if s!=r.text:r.text=s




