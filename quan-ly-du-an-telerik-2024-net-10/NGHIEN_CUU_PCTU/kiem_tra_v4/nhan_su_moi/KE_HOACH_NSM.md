# Phụ lục phân tích NC5

A1 dự thảo, A2 phê duyệt riêng. Giữ nguyên quy tắc mục 2 và các mục chép dưới. Dùng cấu hình v4, λ=1, H=8, μ=10, hạt 42, HiGHS 1 luồng, 60 giây. T1 đọc EXP-22, khớp mã P00–P11, giữ tải đã biết. C đánh giá giờ tiềm năng cặp bằng raw chưa có phản ứng quá tải, đánh giá lịch bằng giờ thực sau phản ứng. Đợt không có việc dễ cho người mới loại khỏi mẫu M3. Tải tính bằng giờ chia sức chứa thật, mẫu số tối thiểu 0,001 giờ khi không còn sức chứa. CV tổng thể, nếu trung bình 0 thì CV 0. KL4 phạt mềm, không bảo đảm tuyệt đối giao việc. CL3 và CL6 lọc độ khó và giảm sức chứa, giữ thứ tự gốc. Ghi cả điểm có Q. T1 KL3 n=10 chỉ cho đường cong giả, mô phỏng thật dùng P50 từ n=10.

Chọn một k chung theo MAE kiểm định KL3 trên các cặp có lịch sử mở 1, 3, 5, mỗi mức được tính đều. Chỉ dùng việc đã xong trước thời điểm giao, thứ tự ngày xong rồi mã việc. Nếu hòa chọn 10. Ghi SHA tệp k trước khi đọc dự báo đánh giá. Huấn luyện chỉ tuần 1–20, tái dùng cấu hình mô hình v4. Độ nhạy CL8+ KL4, tách từng yếu tố kể cả khi trùng cấu hình gốc. Trường hợp chưa đủ n thì dùng số việc sẵn có.

Mục 3.8 và T2 dùng lại nền EXP-22, tính lại kinh nghiệm, giờ nợ và biến lịch sử theo quỹ đạo. Hàng đợi theo thứ tự giao, mã việc. Tồn đã tồn tại trong đầu vào là ngoại sinh. Chuyển việc chưa giao sang tuần sau với hạn còn lại. Mô hình cố định. Chọn người nghỉ không hoàn lại theo hạt mục 8. Tầng ổn định ngừng KL, theo dõi người mới suốt kỳ. Khi n<10, giới hạn 70% chỉ trong bốn tuần đầu. Đường cong theo việc đã nhận và giờ thực, thời điểm đạt ngưỡng tính trên từng người. Nhóm người cũ gồm các nhân sự còn lại trong cùng quỹ đạo. Báo cáo BANG-21 tách từng chiến lược nền.

Dùng bootstrap như v4, Holm riêng từng họ, p điều chỉnh ≤ 0,05 và CI hiệu chỉnh loại 0 là điều kiện thống kê. Điều kiện thứ hai là ≥90% cùng dấu. Cả hai ghi Có cơ sở, chỉ một ghi Gợi ý, không có ghi Không có cơ sở, hai vế toàn 0 ghi Không khác biệt. Hiệu luôn bằng phương án trừ KL0. Ngoài hai họ ghi Mô tả.
## 3. Định nghĩa

- **n_j(t):** số việc người j đã **hoàn thành trước** thời điểm giao t, tức ngày xong < giờ giao.
- **Tầng:**
  - n = 0: "mới hoàn toàn";
  - 1–4;
  - 5–9;
  - ≥ 10: "ổn định".

  Ngưỡng n0 = 10.
- **Tỷ lệ giờ:** r = giờ thật / dự toán E.
- **Tỷ lệ riêng r_j** = exp(trung bình của ln r) trên các việc j đã xong. Dùng trung bình nhân vì phân bố giờ lệch phải.
- **Nhóm tương đương g(j):** cùng cấp và cùng khối.
- **Tỷ lệ nhóm r_g** = exp(trung bình của ln r), tính trên dòng học (tuần 1–20) của nhóm. Ưu tiên dòng có kinh nghiệm ≤ 5. Khi không đủ 30 dòng thì nới dần như sau:
  1. bỏ điều kiện kinh nghiệm;
  2. chỉ xét cùng cấp;
  3. dùng toàn bộ.

  Ghi lại đã dùng mức nào. Trong T1 phải loại người j khỏi các dòng dùng để tính r_g.

---

## 4. Các cách xử lý khởi động lạnh (KL)

Chỉ áp dụng cho người có n < n0. Người khác giữ đúng như v4.

| Mã | Giờ dự kiến ĥ | Nguy cơ trễ p̂ | Sức chứa khi phân công | Ràng buộc thêm |
|---|---|---|---|---|
| KL0 Hiện trạng | Mô hình P50, biến lịch sử điền như code hiện tại | Mô hình | Như v4 | Không |
| KL1 Dự toán | E | Luật | Như v4 | Không |
| KL2 Hệ số nhóm | E × r_g | Luật | Như v4 | Không |
| KL3 Pha dần | E × [Z·r_j + (1 − Z)·r_g], Z = n/(n + k) | Luật | Như v4 | Không |
| KL4 Pha dần + bảo vệ | Như KL3 | Luật | 0,7 × C_j trong 4 tuần đầu (T2); luôn áp dụng (T1) | Không giao việc độ khó 4 khi n < 5; ít nhất 1 việc mỗi đợt (ràng buộc mềm, phạt Q) |

**Quy định chi tiết:**
- **Luật trễ:** p̂ = 1 nếu ceil((ĥ + tải tồn)/8) > số ngày hạn, ngược lại p̂ = 0. Đây là luật của BANG-19, nhưng ĥ lấy theo KL đang dùng.
- **k:** chọn trong {5, 10, 20} trên kỳ **kiểm định** (tuần 21–26) bằng dữ liệu T1, lấy k có MAE nhỏ nhất. Hòa thì chọn 10. Khóa k trước khi mở kỳ đánh giá.
- **0,7 và Q = 20** là giả định, có phân tích độ nhạy ở BANG-29.
- **KL4 trong MILP (CL4):**
  - mỗi người mới j có thêm biến s_j ∈ {0, 1} với ràng buộc Σ_i x_ij + s_j ≥ 1;
  - mục tiêu cộng thêm Q·s_j;
  - **tính lại cận P:** P > cận v4 + Q × số người mới. Ghi vào `kiem_P_nsm.csv`.
- **KL4 trong CL8+:**
  1. Bước 0: theo thứ tự mã người, mỗi người mới chưa có việc nhận việc có độ khó ≤ 3, c nhỏ nhất và còn đủ giờ.
  2. Chạy CL8 trên phần còn lại.
  3. Cải thiện cục bộ, dùng cùng điểm mục tiêu (có Q·s_j).
- Bỏ cặp độ khó 4 có thể làm một việc mất hết ứng viên. Khi đó ghi việc đó là "chưa giao" và đếm riêng.
- KL4 có ràng buộc ≥ 1 việc, nên chỉ số "bỏ rơi" gần 0 **là do thiết kế**. Báo cáo phải nói rõ điều này và đánh giá KL4 chủ yếu qua M2, M4, M6.

**Ví dụ kiểm số** (bắt buộc có trong test):
- n = 3, r_j = 1,3, r_g = 1,1, k = 10;
- Z = 0,2308 → hệ số 1,1462;
- E = 10 giờ → ĥ = 11,462 giờ.

---

## 7. Thí nghiệm T1 – "Che lịch sử" (EXP-25, P0, chạy trên thế giới v4 sẵn có)

**Ý nghĩa:** người cũ bị coi như người mới. Thí nghiệm đo giá trị của thông tin lịch sử và cách thuật toán xử lý khi thiếu lịch sử.
**Đây không phải người mới thật**, vì giờ thật vẫn sinh từ kinh nghiệm thật của họ. Báo cáo phải ghi rõ điều này.

Làm cho mỗi kịch bản A/B/C, thế giới 0–19:

1. **Học lại cho từng người j (12 người):** học lại mô hình giờ (P50, Ridge) và mô hình trễ trên dữ liệu học **đã bỏ mọi dòng của j**, cùng cấu hình v4, seed 42. Tổng cộng 720 lần học lại.
2. **Dự báo:** dự báo mọi cặp hợp lệ của j ở tuần 21–52, với biến lịch sử của j đặt ở trạng thái n = 0. Tuần 21–26 dùng để chọn k, tuần 27–52 dùng để báo cáo.
3. **Đo chất lượng dự báo (BANG-25):** MAE, lệch có dấu = trung bình (ĥ − giờ thật), và tỷ lệ MAE so với dự báo v4 bình thường của cùng cặp.
   - Tính cho KL0, KL1, KL2.
   - KL3 làm **đường cong giả**: lần lượt mở n ∈ {1, 3, 5, 10} việc gần nhất j đã xong trước tuần đó, lấy từ lịch sử có sẵn, để tính r_j.
4. **Phân công:**
   - ở mỗi đợt tuần b của kỳ đánh giá, người "mới" là j_b = (b + w) mod 12;
   - riêng j_b lấy ĥ, p̂ và điểm xếp hạng CL3 từ trạng thái n = 0; người khác giữ như v4;
   - chạy CL3, CL6, CL8+, CL4 × KL0..KL4 (KL3 trùng KL2 vì n = 0);
   - đo các chỉ số ở mục 9, ghi vào BANG-26, BANG-27, BANG-30.

---

## 8. Thí nghiệm T2 – "Người mới thật" (EXP-26, P1, sau khi có mô phỏng nhiều tuần 3.8)

**Phụ thuộc:** cần bộ chạy nhiều tuần của mục 3.8 trong v4: mang giờ còn nợ và việc chưa giao sang tuần sau, cập nhật lịch sử khi việc xong, mô hình cố định. Nếu chưa có thì làm 3.8 trước, dùng chung, và xuất luôn BANG-21 của v4.

**Sinh dữ liệu cho các biến thể A-NM, B-NM, C-NM:**
- Giữ nguyên thế giới v4 (cùng seed). Sự kiện tuyển người dùng một luồng ngẫu nhiên riêng, seed = 61000 + 100 × chỉ số kịch bản + w, để các lần rút khác không bị thay đổi.
- Đầu tuần 27, chọn ngẫu nhiên 2 người nghỉ, sao cho mỗi khối còn ít nhất 1 người cũ.
- Thêm P12 và P13 thay chỗ:
  - giữ khối và mã kỹ năng của người nghỉ, để độ phủ ứng viên không đổi;
  - cấp 1, kinh nghiệm 0, không có lịch sử.
- Giờ thật của người mới = công thức bộ sinh v4, với kinh nghiệm thật của họ (tăng dần khi xong việc), nhân thêm:
  - hệ số riêng mới: ở C là exp(0,2·Z) với Z rút mới, ở A/B bằng 1;
  - hệ số chậm ban đầu: [1 + (ρ − 1) × max(0, 1 − n/10)], với **ρ = 1,2** (giả định; phân tích độ nhạy với 1,0 và 1,4).
- **Không đưa Z hay ρ vào đặc trưng.** Kiểm bằng test hoán vị.
- **C-NM là kịch bản chính** vì có năng lực ẩn. A-NM và B-NM chỉ để đối chiếu.

**Chạy:** quỹ đạo tuần 27–52, chạy độc lập cho CL3, CL8+, CL4 × KL0, KL1, KL3, KL4.

**Đường cong học (BANG-28):**
- Sai số tuyệt đối của ĥ (theo KL đang dùng) của người mới, theo thứ tự việc: 1–5, 6–10, 11–20, trên 20.
- So với MAE của người cũ, cùng thế giới và cùng KL.
- **"Số việc đạt ngưỡng"** = việc thứ m đầu tiên mà trung bình trượt của 5 việc ≤ 1,1 × MAE người cũ. Báo trung vị, và tỷ lệ người mới không đạt ngưỡng trong 26 tuần.
- Kèm một bảng theo tuần cho người mới: số việc, giờ, tỷ lệ tải, số việc trễ.

---

## 9. Chỉ số

**Cho người mới** (trung bình mỗi đợt, rồi lấy theo thế giới):
- **M1:** MAE giờ trên mọi cặp hợp lệ. **M1b:** lệch có dấu.
- **M2:** giờ vượt = max(0, giờ thật được giao − sức chứa thật).
- **M3 bỏ rơi:** tỷ lệ đợt người mới nhận 0 việc trong khi có ít nhất 1 việc hợp lệ độ khó ≤ 3.
- **M5:** số việc, số giờ thật, tỷ lệ tải, số việc trễ, tỷ lệ việc độ khó 4.

**Cho cả đội:**
- **M4:** điểm hẹp = tổng giờ thật + 8 × số việc trễ; số việc chưa giao; số người quá tải.
- **M6 (người cũ):** hệ số biến thiên (CV) của tải, giờ vượt lớn nhất của người cũ. Mục đích là xem bảo vệ người mới có dồn việc sang người cũ không.

---

## 10. Thống kê và nhãn

- Giống v4:
  - lấy trung bình theo đợt trong mỗi thế giới, rồi trung bình đều 20 thế giới;
  - bootstrap cặp theo thế giới 100.000 lần, seed 42, rồi hiệu chỉnh Holm;
  - "nhất quán" khi ≥ 90% thế giới cùng dấu;
  - nhãn: Có cơ sở / Gợi ý / Không có cơ sở / Không khác biệt.
- **Họ chính T1 (36 phép):** (KL1, KL2, KL4) − KL0 × CL8+ × {M1, M2, M3, M4} × {A, B, C}.
- **Họ chính T2 (12 phép):** (KL1, KL3, KL4) − KL0 × CL8+ × {M1, M2, M3, M4} × C-NM.
- Hiệu chỉnh Holm riêng cho từng họ. Mọi so sánh khác (CL3, CL6, CL4, A-NM, B-NM, độ nhạy) ghi nhãn **Mô tả**.
- **Không được viết** "giải quyết được bài toán người mới trong thực tế". Phải viết: *"trong mô phỏng, với giả định ρ = …, nhóm tương đương = …"*.

---

## 11. Độ nhạy (BANG-29, nhãn Mô tả)

Mỗi lần chỉ đổi một tham số, giữ các tham số còn lại ở mặc định:

| Tham số | Các giá trị |
|---|---|
| k | 5; 10; 20 |
| ρ (chỉ T2) | 1,0; 1,2; 1,4 |
| Hệ số sức chứa | 0,7; 0,85; 1,0 |
| Q | 0; 20; 50 |
| Số người mới (chỉ T2) | 1; 2; 4 |

Chạy cho CL8+ trên C (T1) và C-NM (T2).

---


