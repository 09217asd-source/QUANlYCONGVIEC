# YÊU CẦU BỔ SUNG: CASE NHÂN SỰ MỚI (KHỞI ĐỘNG LẠNH) – PCTU V4

> Ngày 20/12/2026. Bổ sung cho `YEU_CAU_KIEM_TRA_ON_DINH_V4.md`.
> Dành cho **A1** (code, chạy thí nghiệm), **A2** (thẩm tra độc lập), **A3** (báo cáo). Đọc hết trước khi làm.
> Đây vẫn là **công trình nghiên cứu độc lập**: không tích hợp vào SmartBee, không dùng dữ liệu nhân sự thật.

---

## 0. Vì sao có yêu cầu này

Báo cáo v4 chưa trả lời được câu: *"Người mới chưa có lịch sử thì PCTU gợi ý thế nào, gợi ý đó đúng hay sai?"*

- Mô phỏng v4 có đủ 12 người từ tuần 1. Đến tuần 27 ai cũng có hơn 20 tuần lịch sử. Không ai vào làm giữa chừng.
- `test_cold` chỉ cho thấy code không lỗi. Nó không đo chất lượng dự báo hay phân công.
- Không bảng nào tách kết quả theo số việc người đó đã làm.
- Ở A/B, giờ thật chỉ phụ thuộc biến quan sát được (cấp, kỹ năng, tải, kinh nghiệm). Người mới không có phần năng lực "ẩn" nên A/B không đủ để kiểm. Phải có năng lực ẩn (như C) và độ chậm ban đầu.

Có hai rủi ro ngược chiều cần đo:
1. **Giao quá sức:** mô hình coi người mới như người trung bình.
2. **Bỏ rơi:** cách xếp hạng theo đúng hạn không chọn người chưa có lịch sử, nên họ không có việc và mãi không có lịch sử.

---

## 1. Câu hỏi phải trả lời (NC5)

| Mã | Câu hỏi | Bảng |
|---|---|---|
| NSM-Q1 | Với cách làm hiện tại (KL0), dự báo giờ của người mới sai bao nhiêu? Lệch về phía nào (đoán thiếu hay thừa)? | BANG-25 |
| NSM-Q2 | Người mới bị giao quá sức hay bị bỏ rơi? Xảy ra ở chiến lược nào? | BANG-26 |
| NSM-Q3 | Cách xử lý nào trong KL1–KL4 giảm sai lệch và hậu quả, mà cả đội không tệ đi rõ rệt? | BANG-27, BANG-30 |
| NSM-Q4 | Sau bao nhiêu việc thì dự báo của người mới ngang người cũ? | BANG-28 |
| NSM-Q5 | Kết quả có đổi khi đổi giả định (k, ρ, hệ số sức chứa, Q, số người mới)? | BANG-29 |

---

## 2. Quy tắc giữ nguyên

- **Không sửa** code, dữ liệu, kết quả của EXP-22/23/24 và BANG-01..19. Làm trên commit mới, ghi commit ở mỗi bước.
- Không chọn lại λ, H, μ. Không tái huấn luyện mô hình trong kỳ đánh giá.
- **Kết luận chính dùng CL8+**, vì nó cho kết quả giống hệt nhau mỗi lần chạy. CL4 (HiGHS, 60 giây) chỉ báo kèm và phải ghi mọi lần chạm giới hạn. Lý do: v4 đã có 14 lịch CL4 khác nhau giữa hai lần chạy.
- Thứ tự bắt buộc: Bước 1 hiện trạng → Bước 2 khóa kế hoạch → T1 → mục 3.8 của v4 → T2 → kiểm thử → báo cáo.
- Bảng chưa làm thì ghi **"Chưa làm"** trong phần tóm tắt. **Tệp chỉ có cột status/reason không được tính là đã xong.** BANG-20..23 của v4 là tệp 69 byte, không được lặp lại kiểu đó.
- Không dùng mã đã có cho việc khác. Mã mới trong yêu cầu này: KL0–KL4, EXP-25, EXP-26, BANG-24..30, KC-NSM-xx, NSM-Q1..Q5.

---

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

## 5. Bước 1 – Hiện trạng code (làm ngay, chưa chạy thí nghiệm)

A1 đọc `src_nc` (commit 2cdf1cf trở về sau) và lập **BANG-24**:
- Với từng biến trong 14 biến CAT + NUM: tên, nguồn, giá trị khi n = 0 (trống, 0, hay điền bằng gì và bộ điền được fit ở đâu), dòng code.
- Code có dùng mã người hoặc mã hóa mục tiêu theo người không? Nếu có, người chưa từng xuất hiện được xử lý thế nào?
- In **nguyên văn** `test_cold`. Nói rõ nó kiểm gì và không kiểm gì.
- CL3 xếp hạng người có n = 0 bằng những giá trị ontime, experience, done nào.

A2 đối chiếu độc lập (KC-NSM-01): chạy transform cho một người không có lịch sử và in vector đặc trưng ra.

---

## 6. Bước 2 – Khóa phụ lục kế hoạch

- Tạo `kiem_tra_v4/nhan_su_moi/KE_HOACH_NSM.md`, chép mục 3, 4, 7–11 thành kế hoạch, ghi seed, họ kiểm định và ngưỡng nhãn.
- Ghi SHA-256 và commit **trước** khi chạy EXP-25. A2 xác nhận bằng một commit riêng.
- Muốn lệch kế hoạch thì giữ bản cũ, ghi lý do, rồi khóa lại.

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

## 12. Kiểm thử tự động (`tests/test_nsm.py`)

| Test | Kiểm |
|---|---|
| test_nsm_rong | n = 0 → Z = 0 và ĥ = E × r_g; vector đặc trưng đúng như BANG-24 |
| test_nsm_z | Ví dụ ở mục 4 ra 1,1462 và 11,462 |
| test_nsm_khong_tuong_lai | r_j chỉ dùng việc có ngày xong < giờ giao (theo mẫu `test_future_and_open`) |
| test_nsm_khong_ro_ri | Hoán vị Z_người và ρ thì đặc trưng không đổi |
| test_nsm_lopo | Dữ liệu học của mô hình "che j" không có dòng nào của j; r_g không chứa j |
| test_nsm_kl4 | Khi khả thi, người mới có ≥ 1 việc; n < 5 thì không nhận việc độ khó 4; CL4 và CL8+ tính cùng điểm cho cùng một lịch |
| test_nsm_P | Ở mọi đợt, P > cận + Q × số người mới |
| test_nsm_tai_lap | Chạy CL8+ hai lần cho kết quả giống hệt |

**A2 viết bộ kiểm độc lập (KC-NSM-02):** dựng lại mọi lịch NSM từ CSV (cặp hợp lệ, sức chứa, ràng buộc KL4, điểm), **không import code của A1**.

---

## 13. Ví dụ cho kịch bản video (VD-NGUOI-MOI)

- Lấy bộ VD-MINH-HOA, thêm 1 người mới (mã giả định), chạy thật bằng `mo_hinh/pctu`.
- In bảng gồm:
  - ĥ của người mới theo KL0, KL1, KL3 (lúc n = 0 và n = 3);
  - lịch CL8+ dưới KL0 và dưới KL4: ai nhận việc gì, giờ và điểm.
- Lưu `vd_nguoi_moi.json` và bảng hiển thị. **Không chỉnh số bằng tay.**

---

## 14. Sản phẩm giao cho anh

**Thư mục `kiem_tra_v4/nhan_su_moi/`:**

**`BAO_CAO_NHAN_SU_MOI.docx`**, trình bày theo đúng quy tắc của bản V4: bảng Word thật, dấu phẩy thập phân, không dấu phân cách nghìn, code dùng phông đơn cách. Cấu trúc:
0. **Tóm tắt 1 trang:**
   - bảng trả lời NSM-Q1..Q5, mỗi câu có câu trả lời 1–2 dòng, nhãn và bảng bằng chứng;
   - trạng thái từng bước.
1. Hiện trạng code: BANG-24 và nguyên văn `test_cold`.
2. Kế hoạch và các lần lệch.
3. T1: BANG-25, 26, 27, 30.
4. T2: BANG-28 và bảng theo tuần của người mới, hoặc ghi "Chưa làm" kèm lý do.
5. Độ nhạy: BANG-29.
6. Ví dụ VD-NGUOI-MOI.
7. Kết luận NC5 và giới hạn: ρ, cách chọn r_g, cấp 1 đều là giả định; mọi kết quả là mô phỏng.
8. Những điều nhóm chưa chắc.
- **Phụ lục:**
  - code các KL, kèm số dòng và commit;
  - một đợt mẫu có người mới, đủ để tính tay.

**`PHU_LUC_NHAN_SU_MOI.zip`** gồm:
- BANG-24..30, mỗi bảng có `.csv` và `_hien_thi.csv`;
- `nsm_the_gioi.csv`: hiệu theo từng thế giới cho các họ chính;
- `nsm_dot_mau_dau_vao.csv` và `nsm_dot_mau_lich.csv`: một đợt C, thế giới 1, tuần 27, có người mới. Định dạng giống `dot_mau_W1_A_T27` của v4, thêm các cột `moi` (1/0), `n_truoc`, `r_g`, `r_j`, `Z` và ĥ của từng KL;
- `kiem_P_nsm.csv`, `bo_giai_nsm.csv`, `pytest_nsm.txt`;
- `README.txt` giải thích từng cột;
- danh mục SHA-256 của các tệp.

Ngoài ra, thêm dòng NC5 vào `KET_LUAN_V4.md`.

---

## 15. Điều kiện CHỐT phần nhân sự mới

| Mã | Điều kiện |
|---|---|
| N1 | BANG-24 xong và A2 đã đối chiếu (KC-NSM-01) |
| N2 | Kế hoạch được khóa bằng SHA trước khi chạy EXP-25 |
| N3 | Tất cả test_nsm đạt; bộ kiểm độc lập của A2 không báo lỗi |
| N4 | Không rò rỉ: test hoán vị và test LOPO đều đạt |
| N5 | T1 chạy đủ A/B/C × 20 thế giới; CL8+ tái lập giống hệt |
| N6 | P đạt cận ở mọi đợt |
| N7 | Báo cáo trả lời NSM-Q1..Q3 có nhãn; Q4 có số liệu T2, hoặc ghi "Chưa trả lời" kèm lý do |

T2 không bắt buộc để chốt phần T1.

---

## 16. Tiến độ và an toàn

- Sau mỗi bước, ghi `tien_do/TIEN_DO_NSM.md`: bước, commit, lệnh đã chạy, kết quả, việc tiếp theo. Khi mở phiên mới phải đọc file này trước.
- A1, A2, A3 ghi phần của mình. A2 không sửa code của A1.
- Không ghi mật khẩu, chuỗi kết nối, IP hay tên miền vào bất kỳ file nào.
- Không dùng dữ liệu nhân sự thật, không kết nối cơ sở dữ liệu SmartBee.
- Không đẩy lên GitHub khi anh chưa quyết. Không tích hợp, không triển khai.

---

## 17. Báo lại cho anh khi xong

Dán vào chat đúng 3 phần:
1. Bảng NSM-Q1..Q5: câu trả lời và nhãn.
2. Danh sách N1..N7: Đạt hay Chưa.
3. Những điểm còn chưa chắc.

Gửi kèm `BAO_CAO_NHAN_SU_MOI.docx` (có thể xuất thêm PDF) và `PHU_LUC_NHAN_SU_MOI.zip`.
