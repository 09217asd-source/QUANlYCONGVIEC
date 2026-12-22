# YÊU CẦU SỬA KỊCH BẢN VIDEO PCTU (bản 2)

**Áp dụng cho:** `KICH_BAN_VIDEO_PCTU_CONG_NGHE_15_PHUT.docx` (bản 1: 30 cảnh × 30 giây).

**Người nhận:** A1, A2, A3 trong thư mục `NGHIEN_CUU_PCTU`. Mỗi agent đọc mục 1–2, rồi làm phần việc của mình ở mục 6.

**Mục đích video:** giúp người xem **hiểu thuật toán PCTU**. PCTU là công trình nghiên cứu riêng, **chưa tích hợp vào SmartBee**; video không trình bày như sản phẩm đã triển khai, cũng không phải để thuyết phục doanh nghiệp áp dụng.

**Cách dùng (cho anh):** chép tệp này vào thư mục gốc `NGHIEN_CUU_PCTU`, rồi dán vào từng cửa sổ:

> Bạn là Ax. Đọc `YEU_CAU_SUA_KICH_BAN_VIDEO_PCTU.md`, làm phần của Ax ở mục 6, ghi tiến độ vào `tien_do/Ax.md` và `dieu_phoi/Ax_gui.md`.

---

## 0. Đối chiếu với 4 góp ý của người xem

| Góp ý | Yêu cầu xử lý | Cảnh |
|---|---|---|
| Xem vẫn chưa hiểu | R1 (dạy thuật toán), R2 (một ví dụ xuyên suốt), R3 (sơ đồ), R11 (chậm, ít số), R13 (công thức hiện từng phần) | 04–15 |
| Chưa đủ thuyết phục | R7 (CI, cỡ mẫu, nhãn), R8 (vì sao thắng), R9 (số quá đẹp), R10 (nhất quán mô hình), R15 (minh bạch cách sinh mô phỏng) | 16–19 |
| Chưa có bằng chứng, trích dẫn | R6, mục 5, trang tra cứu, `kiem_kich_ban.py` kiểm trích dẫn | Mọi cảnh |
| Thiếu công thức | R5, mục 4 (22 công thức), R13 | 05–19 |

---

## 1. Đánh giá bản 1: vì sao người xem chưa hiểu, chưa tin

| # | Vấn đề | Biểu hiện trong bản 1 | Hệ quả |
|---|---|---|---|
| 1 | **Giải thích thuật toán quá nông** | Cảnh 13 gói 4 mô hình (Ridge, rừng ngẫu nhiên, tăng cường, phân vị) vào 30 giây, mỗi mô hình 1 câu. Bộ tối ưu chỉ có 1 dòng điểm (cảnh 19); không nói máy tìm lịch tốt nhất bằng cách nào | Xem xong vẫn không biết từng thuật toán làm gì bên trong — đúng phần người xem cần hiểu nhất |
| 2 | **Không có "bức tranh tổng"** | Không cảnh nào vẽ PCTU thành một sơ đồ: đầu vào → dự báo giờ → dự báo trễ → bộ tối ưu → lịch đề xuất → trưởng nhóm duyệt | Người xem nhận từng mảnh, không ghép được thành một mô hình |
| 3 | **Ví dụ mở đầu không được dùng lại** | Cảnh 1–3 (Mai/Nam) minh họa đúng điểm yếu của cách giao lần lượt, nhưng đến kết quả (cảnh 23) không nói "đây chính là S3 và S4" | Người xem không hiểu vì sao xếp cả đợt lại tốt hơn |
| 4 | **Quá nhiều mạch dữ liệu** | Ví dụ minh họa + mô phỏng S1, S2 + SiP + UCI + OSF + phương pháp C. OSF (ý định trì hoãn) gần như không liên quan; C chưa có kết quả nhưng chiếm 3 cảnh | Loãng, mất 3–4 phút cho phần không chứng minh gì |
| 5 | **Mã nội bộ và trùng tên** | Lời đọc và chữ trên hình dùng S1, S2, S3, S4, B1, M3, BANG-xx, "phương pháp C". **S1/S2 là tập mô phỏng mà S3/S4 lại là chiến lược**: trùng ký hiệu (lỗi đặt tên từ `00_CHUNG.md`) | Người xem nhầm "S1" là chiến lược |
| 6 | **Công thức chưa đủ** | Chỉ có MAE, Brier và một dòng điểm của bộ tối ưu (cảnh 19), không có ràng buộc. Các mô hình dự báo chỉ nêu tên (cảnh 13), không công thức, không lý do chọn | Không thấy cơ sở khoa học; người xem hỏi "mô hình hoạt động thế nào" thì video không trả lời được |
| 7 | **Không có trích dẫn khoa học** | Mục "Nguồn" chỉ trỏ vào mục báo cáo và tên tệp code. Không có tác giả, năm, tạp chí cho Ridge, rừng ngẫu nhiên, tăng cường gradient, hồi quy phân vị, logistic, điểm Brier, bài toán phân công, "dự báo rồi tối ưu" | "Chưa có bằng chứng trích dẫn" |
| 8 | **Kết quả thiếu độ tin cậy** | Cảnh 23 nêu "giảm 17,8 giờ / 47,5 giờ mỗi đợt" nhưng không có số đợt, khoảng tin cậy, nhãn mức bằng chứng, so với oracle | Con số trông như quảng cáo, không thuyết phục |
| 9 | **Hứa 4 thước đo, chỉ trả 2** | Cảnh 4 hứa giờ công, việc trễ, người quá tải, việc chưa giao. Kết quả chỉ nêu giờ và việc trễ | Người xem sẽ hỏi: có phải đẩy việc sang "chưa giao" hay dồn tải để giảm giờ? |
| 10 | **Số "quá đẹp" chưa giải thích** | Cảnh 24: Brier 0,028, AP 0,989 trên mô phỏng, nhưng không có tỷ lệ trễ nền và Brier của mốc dự báo bằng tỷ lệ chung | Người xem nghi dữ liệu tự sinh quá dễ đoán |
| 11 | **Mâu thuẫn mô hình** | Cảnh 21: mô hình tốt nhất là M3 (phân vị). Cảnh 20: xếp lịch lại dùng 2 rừng ngẫu nhiên, "không dùng M3", không nói lý do | Người xem không hiểu vì sao không dùng mô hình tốt nhất |
| 12 | **Quá dày** | 2.116 âm tiết lời đọc trong 15 phút; cảnh 23 có 86 âm tiết trong 30 giây; mỗi cảnh một khái niệm và 2–5 con số mới; không còn chỗ cho "chừa vài giây đọc số" | Đọc nhanh, người xem không kịp hiểu |
| 13 | **Lạc mục đích ở cuối** | Cảnh 26–29 (2 phút) và "Phiếu quyết định thử nghiệm tại công ty" bàn chuyện triển khai, ngưỡng nghiệm thu, mở rộng | Không giúp hiểu thuật toán; chiếm chỗ của phần giải thích |

**Điểm tốt cần giữ:**
- Ví dụ tính MAE (cảnh 14) và Brier (cảnh 15) dễ hiểu.
- Trung thực với kết quả SiP (dự toán gốc vẫn mạnh).
- Có nhãn "Minh họa", "Mô phỏng", "Đề xuất".

---

## 2. Yêu cầu bắt buộc cho bản 2

**R1 – Đúng mục đích: dạy thuật toán**
- Khoảng **8 phút** dành cho "thuật toán làm gì bên trong", mỗi thuật toán một cảnh riêng.
- Mỗi cảnh thuật toán trả lời 3 câu:
  1. thuật toán nhận gì, trả ra gì;
  2. bên trong làm gì, có ví dụ số nhỏ tính được bằng tay;
  3. vì sao dùng nó ở bước này.
- Nói rõ ở cảnh mở đầu và cảnh cuối: đây là **nghiên cứu**, dùng dữ liệu mô phỏng và dữ liệu công khai, **chưa tích hợp SmartBee**.
- Bỏ nội dung về triển khai tại công ty: ngưỡng nghiệm thu, mở rộng, phiếu quyết định.

**R2 – Một ví dụ chạy suốt video**
- Giữ câu chuyện Mai và Nam, mở rộng thành **3 người × 4 việc**:
  - có 1 việc chỉ 1 người đủ kỹ năng (lỗi thanh toán);
  - có 1 người mới (Mai);
  - cách giao lần lượt phải cho kết quả kém hơn xếp cả đợt: có việc chưa giao hoặc người vượt giờ.
- **Mọi con số của ví dụ phải chạy ra từ `mo_hinh/pctu` thật** (A1 làm), không vẽ tay.
- Ví dụ xuất hiện ở 4 chỗ: cảnh 01–02 (đặt vấn đề), cảnh 13 (giải tay bộ tối ưu), cảnh 18 (kết quả lặp lại trên mô phỏng), cảnh 20 (tóm tắt).
- Khi trình bày kết quả mô phỏng, nói rõ: "kết quả này là ví dụ trên, lặp lại 26 đợt × 2 kịch bản".

**R3 – Một sơ đồ PCTU** xuất hiện trước phút 3. Sơ đồ dùng lại làm "bản đồ" ở đầu mỗi phần, tô sáng khối đang nói.

**R4 – Không dùng mã nội bộ trong lời đọc và chữ trên hình.** Bảng đổi tên:

| Bản 1 | Bản 2 (lời đọc / hình) |
|---|---|
| S1, S2 (tập) | **Mô phỏng A (ổn định)**, **Mô phỏng B (biến động)** |
| S3 (chiến lược) | **Giao lần lượt** (cách thường làm: duyệt từng việc, chọn người được xếp cao nhất còn đủ giờ) |
| S4 | **PCTU – xếp cả đợt** |
| S5 | **Lịch tốt nhất có thể (biết trước kết quả)** |
| B1 | **Dự toán của trưởng nhóm** |
| M3 | **Cây tăng cường dự báo khoảng** |
| Phương pháp C | **Cách tính cho người mới** |

Mã BANG-xx chỉ được ghi ở dòng nguồn nhỏ góc dưới.

**R5 – Công thức.** Mỗi khối của PCTU có công thức, trình bày theo 3 lớp:
1. ký hiệu;
2. câu tiếng Việt;
3. thay số từ ví dụ nhỏ: VD-THUAT-TOAN cho cảnh 06–10, VD-MINH-HOA cho cảnh 12–13.

Mỗi công thức có số thứ tự **trùng với báo cáo**. Công thức chưa có trong báo cáo thì A3 bổ sung vào báo cáo trước, rồi video trích theo số mới. Danh sách ở mục 4.

**R6 – Trích dẫn khoa học.** Mỗi phương pháp có ít nhất một trích dẫn (tác giả, năm) ở dòng nguồn. Đủ thông tin trong trang tra cứu cuối. Chỉ dùng nguồn đã kiểm chứng (mục 5).

**R7 – Bằng chứng định lượng đầy đủ.** Mỗi cảnh kết quả phải hiện:
- cỡ mẫu (số việc / số đợt);
- giá trị hai bên;
- chênh lệch kèm **khoảng tin cậy 95%**;
- nhãn **Có cơ sở / Gợi ý / Không có cơ sở** theo `KET_LUAN_SO_LIEU.md`;
- loại dữ liệu (**Mô phỏng / Dữ liệu thật**);
- nguồn (BANG + trích dẫn).

Kết quả xếp lịch phải có **đủ 4 thước đo** (giờ, việc trễ, người vượt giờ, việc chưa giao) và **khoảng cách tới lịch tốt nhất có thể**.

**R8 – Giải thích cơ chế.** Có một cảnh trả lời "vì sao xếp cả đợt tốt hơn": giao lần lượt dùng hết giờ của người giỏi cho việc đến trước, nên việc đến sau không còn ai. Kèm số liệu phân rã (A2 cung cấp, mục 6).

**R9 – Giải thích số "quá đẹp".** Kết quả dự báo trễ phải kèm:
- tỷ lệ trễ nền;
- Brier của mốc "dự báo bằng tỷ lệ chung".

Nếu mô phỏng làm trễ hạn gần như đoán chắc được thì nói thẳng và giải thích ảnh hưởng tới kết luận.

**R10 – Nhất quán mô hình.** Xếp lịch dùng mô hình nào thì nói lý do. Hoặc chạy lại xếp lịch với cây tăng cường dự báo khoảng (A1) và báo cả hai.

**R11 – Gọn và chậm:**
- 20 cảnh × 45 giây.
- Lời đọc **≤ 80 âm tiết mỗi cảnh** (khoảng 40 giây ở 120 âm tiết/phút, còn 5 giây để nhìn hình); tổng ≤ 1.600 âm tiết.
- Mỗi cảnh **1 ý mới, tối đa 3 con số mới**.
- Cảnh kết quả giữ bảng hoặc biểu đồ trên màn hình ít nhất 5 giây sau câu cuối.

**R12 – Cắt bớt:**
- Bỏ OSF khỏi video.
- UCI chỉ giữ 1 câu ở cảnh dự báo trễ nếu nó là đối chứng thật có ý nghĩa.
- Cách tính cho người mới: 1 cảnh, nhãn "Đang thử nghiệm, chưa đo hiệu quả".
- Bỏ các cảnh 26–29 và "Phiếu quyết định thử nghiệm tại công ty". Giới hạn và hướng tích hợp sau này gộp vào cảnh cuối.

**R13 – Trình bày công thức trên hình:**
- Tối đa 1 công thức chính mỗi cảnh, dựng bằng LaTeX hoặc MathJax thành ảnh nét, không gõ tay bằng ký tự thường.
- Hiện **từng phần** theo lời đọc (ví dụ: tổng giờ → + phạt trễ → + phạt dồn tải → + phạt chưa giao).
- Mỗi ký hiệu tô một màu, chữ giải thích bên dưới dùng đúng màu đó.
- Sau công thức là dòng **thay số** từ ví dụ, giữ trên hình ít nhất 5 giây.

**R14 – Giữ và cập nhật "Chỉ dẫn cho agent dựng video"** của bản 1:
- 16:9, 1920 × 1080, giọng đọc chậm, phụ đề tối đa 2 dòng, hạ nhạc khi đọc số.
- Thêm cách đọc thuật ngữ: Ridge, Random Forest, Gradient Boosting, logistic, Brier, MAE, PCTU. Đọc tiếng Việt khi có: "rừng ngẫu nhiên", "cây tăng cường"; tên riêng đọc một lần kèm chữ trên hình.
- Bỏ các nhãn không còn dùng ("Đối chứng công khai" cho OSF, "Đề xuất" cho ngưỡng nghiệm thu).

**R15 – Minh bạch dữ liệu mô phỏng:**
- Cảnh 16 cho thấy **công thức sinh giờ thật và trễ thật** của Mô phỏng A, B (mục 4) và nói rõ: mô phỏng do chính nhóm tạo, nên kết quả chỉ chứng minh thuật toán hoạt động đúng trong thế giới giả định đó.
- Số nào khác bản 1 sau khi A2 chốt lại thì dùng số mới và ghi trong trang "Thay đổi so với bản 1".

---

## 3. Cấu trúc bản 2 (20 cảnh × 45 giây = 15 phút)

| Cảnh | Thời gian | Phần | Nội dung chính | Công thức / bằng chứng phải có |
|---|---|---|---|---|
| 01 | 00:00–00:45 | Bài toán | Mai, Nam và người thứ ba; 4 việc trước hạn bàn giao kiểm thử. Nói rõ: nghiên cứu, chưa tích hợp SmartBee | Nhãn "Minh họa" |
| 02 | 00:45–01:30 | Bài toán | Giao lần lượt: duyệt từng việc, chọn người được xếp cao nhất còn đủ giờ → lỗi thanh toán không còn ai đủ giờ | Quy tắc giao lần lượt (mục 4); lịch do `mo_hinh/pctu` chạy |
| 03 | 01:30–02:15 | Bài toán | 4 thước đo của một lịch; câu hỏi "máy tìm lịch tốt cho cả đợt bằng cách nào?" | – |
| 04 | 02:15–03:00 | Bản đồ | **Sơ đồ PCTU 3 bước:** (1) dự báo giờ ĥ, (2) dự báo nguy cơ trễ p̂, (3) xếp lịch cả đợt → lịch đề xuất → trưởng nhóm duyệt | Elmachtoub & Grigas (2022): dự báo rồi tối ưu |
| 05 | 03:00–03:45 | Bước 1–2 | 14 thông tin đầu vào (6 về việc, 8 về người); chỉ dùng thông tin có trước lúc giao | Định nghĩa nhãn trễ |
| 06 | 03:45–04:30 | Bước 1 | **Ridge:** cộng các thông tin theo trọng số; học trọng số bằng cách giảm tổng bình phương sai, phạt trọng số lớn để không học vẹt. Ví dụ 6 việc, in trọng số | CT Ridge; Hoerl & Kennard (1970) |
| 07 | 04:30–05:15 | Bước 1 | **Cây quyết định → rừng ngẫu nhiên:** cây hỏi lần lượt "độ khó > 3?", "kinh nghiệm < 5 việc?"; rừng lấy trung bình nhiều cây học trên mẫu khác nhau | CT rừng; Breiman (2001) |
| 08 | 05:15–06:00 | Bước 1 | **Tăng cường gradient:** cây 1 đoán 4 giờ, thực 6 → còn sai 2; cây 2 học phần sai đó, cộng thêm ν × 2… | CT tăng cường; Friedman (2001) |
| 09 | 06:00–06:45 | Bước 1 | **Dự báo khoảng:** đoán mức P90 thì đoán thiếu bị phạt nặng gấp 9 lần đoán thừa → biết việc nào rủi ro về giờ | CT hàm mất mát phân vị; Koenker & Bassett (1978) |
| 10 | 06:45–07:30 | Bước 2 | **Logistic + hiệu chuẩn:** cộng điểm rủi ro, đổi thành xác suất qua hàm chữ S; chỉnh để "80%" thật sự trễ khoảng 8/10 lần; đường hiệu chuẩn trước và sau | CT logistic, hiệu chuẩn; HINH-02; Cox (1958), Niculescu-Mizil & Caruana (2005) |
| 11 | 07:30–08:15 | Chấm dự báo | MAE và Brier (giữ ví dụ cảnh 14, 15 bản 1); AP cho việc xếp việc đáng lo lên trước; mốc so sánh: dự toán của trưởng nhóm, tỷ lệ trễ chung | CT MAE, Brier, AP; Brier (1950), Davis & Goadrich (2006) |
| 12 | 08:15–09:00 | Bước 3 | **Bài toán tối ưu:** biến x (ai làm việc nào), hàm mục tiêu, 3 ràng buộc; ý nghĩa λ, H, μ, M và giá trị đã chọn | CT 4.1–4.4; Ross & Soland (1975) |
| 13 | 09:00–09:45 | Bước 3 | **Giải tay ví dụ:** bảng điểm 3×4, tổng điểm lịch giao lần lượt và lịch PCTU, vì sao PCTU thấp hơn | Số từ A1 (VD-MINH-HOA) |
| 14 | 09:45–10:30 | Bước 3 | **Máy giải thế nào:** 12 người × 24 việc có khoảng 13²⁴ ≈ 5 × 10²⁶ cách giao (tính cả "chưa giao"), không thể thử hết; bộ giải CBC dùng nhánh – cận: nới lỏng x thành số thực để có cận dưới, loại cả nhóm lịch có cận dưới tệ hơn lịch đã tìm được; giới hạn 60 giây | CT nhánh – cận; Land & Doig (1960); thời gian giải từ BANG-06 |
| 15 | 10:30–11:15 | Bổ sung | Người mới: w = n/(n+k), ví dụ n = 0, 10, 30 | Bühlmann (1967); nhãn "Đang thử nghiệm" |
| 16 | 11:15–12:00 | Kiểm chứng | Vì sao phải mô phỏng (không biết kết quả của người không được giao); công thức sinh giờ thật của hai kịch bản; lịch tốt nhất có thể là gì; chia 36/8/8 tuần, 26 đợt xếp lịch | CT sinh mô phỏng, CT oracle; BANG-01, MO_TA_TAP_S |
| 17 | 12:00–12:45 | Kết quả | Dự báo giờ và trễ: MAE, Brier, AP kèm CI; tỷ lệ trễ nền và Brier mốc; đối chứng thật SiP (dự toán gốc vẫn mạnh); UCI 1 câu nếu giữ | BANG-02, BANG-03, BANG-11; Jørgensen (2004) |
| 18 | 12:45–13:30 | Kết quả | Xếp lịch: 4 thước đo × 2 cách × 2 kịch bản, chênh lệch + CI 95% (26 đợt), khoảng cách tới lịch tốt nhất có thể | BANG-04 bổ sung |
| 19 | 13:30–14:15 | Kết quả | Vì sao thắng (phân rã) và độ bền khi đổi λ, μ, công suất, sai số dự báo | BANG-13, BANG-05 |
| 20 | 14:15–15:00 | Tóm tắt | Sơ đồ 3 bước, mỗi bước 1 câu; giới hạn: mô phỏng, dữ liệu công khai, chưa tích hợp SmartBee; hướng tích hợp sau này (bước phân công) | Nhãn mức bằng chứng |

**Trang tra cứu cuối kịch bản** (không đọc, dùng khi dựng và khi phản biện):
1. Bảng công thức: số, ký hiệu, giải thích, trích dẫn.
2. Bảng nguồn số liệu: mỗi con số trong lời đọc → BANG, dòng, cột.
3. Tài liệu tham khảo đầy đủ.
4. Bảng ký hiệu: x, ĥ, p̂, C, L, u, λ, H, μ, M, k, kèm nghĩa và đơn vị.

---

## 4. Bộ công thức bắt buộc

Đánh số theo báo cáo; nếu báo cáo chưa có thì bổ sung vào báo cáo.

| Khối | Công thức | Lời giải thích (đọc được) | Trích dẫn |
|---|---|---|---|
| Nhãn trễ | y = 1 nếu ngày hoàn thành > hạn; ngược lại y = 0 | Nộp đúng ngày hạn vẫn là đúng hạn | – |
| Đặc trưng từ lịch sử | Đúng hạn = (số việc đúng hạn + a·r₀)/(n + a); tỷ số giờ = trung vị(giờ thực / dự toán); tải = Σ dự toán các việc đang mở | Chỉ tính trên các việc xong trước lúc giao; người ít lịch sử được kéo về mức chung r₀ (ghi giá trị a, r₀ đã dùng) | Bühlmann (1967) |
| Ridge | β̂ = argmin Σᵢ (yᵢ − xᵢᵀβ)² + α‖β‖² | Học trọng số cho từng thông tin, phạt trọng số quá lớn để không học vẹt | Hoerl & Kennard (1970) |
| Rừng ngẫu nhiên | ŷ(x) = (1/B) Σ_b T_b(x) | Trung bình ý kiến của B cây quyết định | Breiman (2001) |
| Tăng cường gradient | F_m(x) = F_{m−1}(x) + ν·h_m(x) | Mỗi cây mới sửa phần sai còn lại của các cây trước | Friedman (2001) |
| Hàm mất mát phân vị | ρ_τ(u) = u·(τ − 1{u < 0}), u = y − ŷ | Phạt lệch hai phía khác nhau để dự báo mức P10, P50, P90 | Koenker & Bassett (1978) |
| Logistic | p̂ = 1 / (1 + e^−(β₀ + βᵀx)) | Đổi điểm rủi ro thành xác suất từ 0 đến 1 | Cox (1958) |
| Hiệu chuẩn | p̂' = g(p̂), g đơn điệu (isotonic) hoặc sigmoid (Platt) | Chỉnh để "80%" thật sự trễ khoảng 8/10 lần | Platt (1999); Niculescu-Mizil & Caruana (2005) |
| MAE | MAE = (1/n) Σ \|yᵢ − ŷᵢ\| | Lệch trung bình bao nhiêu giờ mỗi việc | – |
| Brier | BS = (1/n) Σ (p̂ᵢ − yᵢ)² | Điểm phạt của xác suất, càng thấp càng tốt; so với mốc tỷ lệ nền | Brier (1950) |
| AP | AP = Σₖ (Rₖ − Rₖ₋₁)·Pₖ | Xếp việc theo nguy cơ giảm dần, đo xem việc thật sự trễ có nằm ở đầu danh sách không; mốc khi đoán ngẫu nhiên = tỷ lệ trễ nền | Davis & Goadrich (2006) |
| Người mới | w = n/(n + k); θ = (1 − w)·θ_nhóm + w·θ_cá nhân | Càng nhiều việc cùng loại thì càng tin vào lịch sử cá nhân | Bühlmann (1967) |
| Hàm mục tiêu | min Σᵢ Σⱼ (ĥᵢⱼ + λ·H·p̂ᵢⱼ)·xᵢⱼ + μ·L + M·Σᵢ uᵢ | Tổng giờ dự báo + phạt nguy cơ trễ + phạt dồn tải + phạt rất lớn cho việc chưa giao | Elmachtoub & Grigas (2022) |
| Ràng buộc 1 | Σⱼ xᵢⱼ + uᵢ = 1 với mọi việc i | Mỗi việc giao đúng 1 người, hoặc ghi là chưa giao | Ross & Soland (1975) |
| Ràng buộc 2 | Σᵢ ĥᵢⱼ·xᵢⱼ ≤ Cⱼ với mọi người j | Không ai nhận quá số giờ còn trống | Ross & Soland (1975) |
| Ràng buộc 3 | L ≥ (Σᵢ ĥᵢⱼ·xᵢⱼ) / Cⱼ; xᵢⱼ = 0 nếu j không đủ kỹ năng hoặc không thuộc dự án | L là hệ số tải cao nhất trong nhóm | – |
| Giao lần lượt (đối chứng) | Duyệt việc i theo thứ tự hạn gần trước; j* = argmax (1 − p̂ᵢⱼ) trong số người đủ điều kiện và còn đủ giờ; không ai đủ → chưa giao | Mỗi việc chọn người tốt nhất lúc đó, không nhìn các việc sau (ghi đúng quy tắc code đang dùng) | – |
| Nhánh – cận | Cận dưới = giá trị tối ưu khi nới lỏng xᵢⱼ ∈ [0, 1]; bỏ nhánh có cận dưới ≥ lịch tốt nhất đã tìm | Không thử hết mọi lịch mà loại cả nhóm lịch chắc chắn không tốt hơn | Land & Doig (1960) |
| Sinh mô phỏng | h = dự toán × f(độ khó, kinh nghiệm, cấp, kỹ năng, tải) × ε, ln ε ~ N(0, σ²); A: σ cố định; B: σ tăng theo độ khó. Trễ thật: y = 1 nếu thời điểm xong > hạn | Thế giới giả định do nhóm tạo, để biết kết quả của mọi cách giao (chép đúng công thức trong `MO_TA_TAP_S.md`) | – |
| Lịch tốt nhất có thể | Cùng bài toán tối ưu nhưng thay ĥ, p̂ bằng h, y thật của mô phỏng | Mốc trên lý thuyết, chỉ có trong mô phỏng | – |
| Khoảng tin cậy | CI 95% = phân vị 2,5% và 97,5% của 1.000 lần lấy mẫu lại theo đợt | Nếu khoảng không chứa 0 thì chênh lệch có cơ sở | Efron & Tibshirani (1993) |
| Khoảng cách tới lịch tốt nhất | Gap = (KQ_PCTU − KQ_tốt nhất) / KQ_tốt nhất | PCTU còn kém lịch lý tưởng bao nhiêu % | – |

Ghi rõ giá trị đã dùng: λ, H (bản 1 dùng 8 giờ), μ (bản 1 dùng 10), M (bản 1 dùng 10.000), k = 10. Nói rõ đây là lựa chọn của thí nghiệm và cảnh 19 kiểm độ nhạy.

---

## 5. Tài liệu tham khảo

A3 phải **kiểm từng mục** (DOI hoặc trang, số tập), bỏ mục nào không xác minh được.

- Hoerl, A. E., & Kennard, R. W. (1970). Ridge regression: Biased estimation for nonorthogonal problems. *Technometrics*, 12(1), 55–67.
- Breiman, L. (2001). Random forests. *Machine Learning*, 45(1), 5–32.
- Friedman, J. H. (2001). Greedy function approximation: A gradient boosting machine. *Annals of Statistics*, 29(5), 1189–1232.
- Koenker, R., & Bassett, G. (1978). Regression quantiles. *Econometrica*, 46(1), 33–50.
- Cox, D. R. (1958). The regression analysis of binary sequences. *Journal of the Royal Statistical Society: Series B*, 20(2), 215–242.
- Platt, J. (1999). Probabilistic outputs for support vector machines and comparisons to regularized likelihood methods. In *Advances in Large Margin Classifiers*. MIT Press.
- Niculescu-Mizil, A., & Caruana, R. (2005). Predicting good probabilities with supervised learning. *Proceedings of ICML 2005*.
- Brier, G. W. (1950). Verification of forecasts expressed in terms of probability. *Monthly Weather Review*, 78(1), 1–3.
- Bühlmann, H. (1967). Experience rating and credibility. *ASTIN Bulletin*, 4(3), 199–207.
- Land, A. H., & Doig, A. G. (1960). An automatic method of solving discrete programming problems. *Econometrica*, 28(3), 497–520.
- Davis, J., & Goadrich, M. (2006). The relationship between Precision-Recall and ROC curves. *Proceedings of ICML 2006*.
- Ross, G. T., & Soland, R. M. (1975). A branch and bound algorithm for the generalized assignment problem. *Mathematical Programming*, 8(1), 91–103.
- Elmachtoub, A. N., & Grigas, P. (2022). Smart "Predict, then Optimize". *Management Science*, 68(1), 9–26.
- Efron, B., & Tibshirani, R. J. (1993). *An Introduction to the Bootstrap*. Chapman & Hall.
- Jørgensen, M. (2004). A review of studies on expert estimation of software development effort. *Journal of Systems and Software*, 70(1–2), 37–60.
- Pedregosa, F., et al. (2011). Scikit-learn: Machine learning in Python. *Journal of Machine Learning Research*, 12, 2825–2830.
- Mitchell, S., O'Sullivan, M., & Dunning, I. (2011). PuLP: A linear programming toolkit for Python.
- Nguồn dữ liệu đối chứng: giữ như bản 1 (SiP, UCI kèm DOI và giấy phép).

---

## 6. Phân việc

### A1 – Code & thực nghiệm

0. **VD-THUAT-TOAN**, ví dụ nhỏ cho cảnh 06–10, in ra `thuc_nghiem/VD-THUAT-TOAN/`:
   - 6 việc giả định, 2–3 đặc trưng;
   - trọng số Ridge với 2 giá trị α;
   - một cây độ sâu 2 (in câu hỏi chia nhánh và giá trị lá);
   - 2 vòng tăng cường (in phần dư từng vòng);
   - dự báo P10/P50/P90 cho 1 việc;
   - p̂ trước và sau hiệu chuẩn cho 3 việc.
1. **VD-MINH-HOA**, ví dụ 3 người × 4 việc (Mai, Nam và một người nữa), theo R2:
   - tạo tệp đầu vào `thuc_nghiem/VD-MINH-HOA/dau_vao.json` (ĥ, p̂, giờ trống, kỹ năng ghi rõ; trên video ghi nhãn "đầu vào giả định");
   - chạy bằng `mo_hinh/pctu.phan_cong()` cho hai cách: giao lần lượt và PCTU;
   - xuất `bang_diem.csv`, `lich_giao_lan_luot.csv`, `lich_pctu.csv`, `tong_diem.json`;
   - kiểm tra ví dụ thể hiện đúng điểm yếu của giao lần lượt; không thì chỉnh đầu vào và ghi lý do.
2. **R10:** chạy lại xếp lịch (26 đợt × 2 kịch bản) với ĥ từ cây tăng cường dự báo khoảng (mức P50) thay cho rừng ngẫu nhiên. Nếu không làm được, ghi lý do kỹ thuật.
3. Bàn giao cho A2, kèm commit và lệnh tái lập.

### A2 – Số liệu & so sánh

Tái lập rồi CHỐT các bảng sau. Mỗi bảng có `_hien_thi.csv`.

| Mã | Nội dung bổ sung |
|---|---|
| BANG-02 (cập nhật) | Thêm CI 95% cho MAE: dự toán, Ridge, mô hình tốt nhất; cả SiP |
| BANG-03 (cập nhật) | Thêm tỷ lệ trễ nền của tập kiểm tra, Brier mốc (dự báo hằng = tỷ lệ nền), CI cho Brier và AP. Kiểm xem nhãn trễ trong mô phỏng có gần như xác định từ đặc trưng không; ghi kết luận |
| BANG-04 (cập nhật) | Giao lần lượt, PCTU và lịch tốt nhất có thể × Mô phỏng A, B × **đủ 4 thước đo** (giờ, việc trễ, người vượt giờ, việc chưa giao) + hệ số tải lớn nhất; chênh lệch PCTU − giao lần lượt kèm CI 95% bootstrap theo đợt (n = 26); khoảng cách tới lịch tốt nhất (%); nhãn mức bằng chứng |
| BANG-13 (mới) | Phân rã lợi ích: số đợt giao lần lượt có việc chưa giao / người vượt giờ; tỷ lệ việc PCTU chọn khác người đứng đầu; phần giờ tiết kiệm do chọn người khác so với do tránh dồn tải |
| BANG-14 (mới) | Kết quả xếp lịch khi dùng cây tăng cường thay rừng ngẫu nhiên (từ A1 mục 2) |
| HINH-04 (cập nhật) | Biểu đồ hộp hệ số tải theo người, hai cách, hai kịch bản |
| VD-MINH-HOA | Xác nhận số của ví dụ minh họa khớp khi chạy lại |

Cập nhật `KET_LUAN_SO_LIEU.md` theo các bảng mới.

**Đối chiếu code với công thức mục 4:** giao lần lượt, hàm mục tiêu, ba ràng buộc, lịch tốt nhất có thể, công thức sinh mô phỏng, đặc trưng từ lịch sử. Ghi vào `so_lieu/DOI_CHIEU_CONG_THUC.md`: khớp, hoặc khác ở đâu. Chỗ khác thì A3 sửa công thức theo code (không sửa code cho khớp video).

### A3 – Báo cáo và kịch bản

1. Bổ sung vào báo cáo những công thức ở mục 4 còn thiếu, và bảng đổi tên ở R4 (mục thuật ngữ). Đánh số lại nếu cần.
2. Viết `bao_cao/KICH_BAN_VIDEO_PCTU_v2.docx` theo mục 3. Mỗi cảnh giữ 5 ô như bản 1:
   - **Lời đọc**;
   - **Hình ảnh**: ghi rõ loại biểu đồ, trục, đơn vị, thanh CI;
   - **Chữ trên hình**;
   - **Công thức** (nếu có);
   - **Nguồn**: BANG + tác giả, năm.
3. Chỉ dùng số đã CHỐT. Chạy `kiem_so.py` trên kịch bản, kết quả phải bằng 0.
4. Viết thêm `kiem_kich_ban.py`, in theo từng cảnh:
   - số âm tiết lời đọc (≤ 80);
   - số con số mới (≤ 3);
   - mã nội bộ còn sót trong lời đọc hoặc chữ trên hình (S1–S5, B1, M3, BANG, "phương pháp C");
   - trích dẫn không có trong danh mục tài liệu.

   Kết quả phải sạch.
5. Ghi một trang **"Thay đổi so với bản 1"** ở đầu tệp: cảnh nào bỏ, gộp, thêm, số nào đổi, và lý do.
6. Cập nhật phần "Chỉ dẫn cho agent dựng video" theo R13, R14. Trang tra cứu theo mục 3.
7. Công thức lấy theo `DOI_CHIEU_CONG_THUC.md` của A2.

**Thứ tự làm:**
- A1 (mục 0, 1, 2) và A3 (mục 1, cùng khung cảnh 01–05, 11–12, 14–16) làm song song.
- A2 chốt bảng.
- A3 điền số vào cảnh 06–10 và 13 (từ ví dụ của A1), viết cảnh 17–20 (từ bảng A2 đã CHỐT) và trang tra cứu.

---

## 7. Điều kiện nghiệm thu bản 2

- [ ] Có khoảng 8 phút giải thích thuật toán (cảnh 05–15), mỗi thuật toán có ví dụ số in từ VD-THUAT-TOAN.
- [ ] Cảnh 01 và 20 nói rõ đây là nghiên cứu, chưa tích hợp SmartBee; không còn nội dung triển khai tại công ty.
- [ ] Có sơ đồ PCTU trước phút 3; ví dụ 3×4 chạy từ mô hình thật và xuất hiện ở cảnh 01, 02, 13, 20.
- [ ] Đủ công thức mục 4, số thứ tự trùng báo cáo, mỗi công thức có câu giải thích và ví dụ thay số.
- [ ] Mỗi phương pháp có trích dẫn; mọi trích dẫn có trong danh mục và đã kiểm.
- [ ] Mỗi cảnh kết quả có cỡ mẫu, CI 95%, nhãn mức bằng chứng, nhãn Mô phỏng/Thật.
- [ ] Kết quả xếp lịch có đủ 4 thước đo và khoảng cách tới lịch tốt nhất.
- [ ] Có cảnh giải thích vì sao xếp cả đợt tốt hơn, kèm số phân rã.
- [ ] `kiem_so.py` = 0 và `kiem_kich_ban.py` sạch; tổng lời đọc ≤ 1.600 âm tiết.
- [ ] Công thức khớp code theo `DOI_CHIEU_CONG_THUC.md`; công thức hiện từng phần, có dòng thay số.
- [ ] Cảnh 16 có công thức sinh mô phỏng và nói rõ giới hạn của dữ liệu tự tạo.
- [ ] Phần chỉ dẫn dựng video đã cập nhật (cách đọc thuật ngữ, nhãn).
- [ ] Không còn mã nội bộ trong lời đọc và chữ trên hình.
