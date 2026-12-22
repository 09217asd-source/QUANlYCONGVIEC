# YÊU CẦU KIỂM TRA VÀ GIA CỐ THUẬT TOÁN, QUY TRÌNH DỮ LIỆU PCTU (v4)

**Áp dụng cho:** mã nghiên cứu tại commit `fe59e05` và các kết quả BANG-01…BANG-14 (v3).

**Người nhận:** A1, A2, A3 trong thư mục `NGHIEN_CUU_PCTU`.

**Tạm dừng:** **không viết hay sửa kịch bản video** cho tới khi v4 được CHỐT (mục 7). Báo cáo cũng chỉ sửa sau khi CHỐT.

**Cách dùng (cho anh):** chép tệp này vào thư mục gốc `NGHIEN_CUU_PCTU`, rồi dán vào từng cửa sổ:

> Bạn là Ax. Đọc `YEU_CAU_KIEM_TRA_ON_DINH_V4.md`, làm phần của Ax ở mục 6 theo đúng thứ tự, ghi tiến độ vào `tien_do/Ax.md` và `dieu_phoi/Ax_gui.md`.

---

## 0. Mục tiêu và nguyên tắc

**Mục tiêu:** biết chắc kết luận của PCTU **đúng vì đâu và có bền không**, trước khi trình bày.

**Nguyên tắc:**
1. **Kết quả có thể xấu đi. Chấp nhận và báo đúng.** Nếu PCTU không hơn đối chứng mạnh, kết luận đổi theo. Không chỉnh thiết kế để PCTU thắng.
2. **Khóa kế hoạch trước khi chạy so sánh.** Bộ sinh mô phỏng, các đối chứng, chỉ số và ngưỡng được ghi vào `KE_HOACH_PHAN_TICH_V4.md` và khóa bằng SHA-256 **trước** khi chạy so sánh trên tập đánh giá. Đổi sau khi khóa phải ghi lý do, và kết quả cũ vẫn phải báo.
3. **Mọi thay đổi** đều qua EXP mới, commit mới. Không sửa đè kết quả v3.
4. **Đơn vị lặp độc lập là "thế giới mô phỏng"**, không phải đợt hay hạt ngẫu nhiên trong cùng một thế giới (mục 3.9).
5. **Ưu tiên:** P0 bắt buộc trước khi CHỐT; P1 làm nếu P0 xong; P2 làm khi còn thời gian.

---

## 1. Vấn đề đã biết (từ góp ý hội đồng v3)

| Mã | Vấn đề | Bằng chứng trong v3 | Mục xử lý |
|---|---|---|---|
| VD-HD-01 | Không biết lợi ích đến từ đâu: "dùng giờ dự báo khi chọn người" hay "tối ưu cả đợt" | Thẻ 19: Mô phỏng A có 0 đợt bỏ việc; 11,1 / 17,8 giờ giảm nằm ở việc mà người cũ không quá tải | 3.1, 3.2 |
| VD-HD-02 | Đối chứng yếu | CL3 duyệt theo thứ tự đầu vào và xếp theo xác suất đúng hạn, không dùng giờ dự báo; PCTU tối ưu giờ rồi được chấm bằng giờ | 3.1 |
| VD-HD-03 | Nhãn trễ gần như xác định từ đầu vào | Quy tắc "dự toán + giờ tồn vượt số giờ đến hạn" đúng 185/192 việc (A), 179/192 (B); AP lại chỉ so với dự báo hằng | 2.1, 3.6 |
| VD-HD-04 | Bộ sinh mô phỏng tự đặt tham số, chưa neo vào dữ liệu nào | σ, hệ số, tương tác tự chọn | 2.1 |
| VD-HD-05 | Lời giải ở quy mô doanh nghiệp còn xa tối ưu | 60 × 200: MIP gap trung bình 40%, lớn nhất 99%; thử quy mô bị giới hạn 1 nút | 3.3 |
| VD-HD-06 | Mốc "biết trước kết quả" chưa đúng nghĩa | Vẫn giới hạn công suất bằng giờ dự báo; gap có phạt khó đọc (−285,8 [−767; −40]) | 3.4 |
| VD-HD-07 | Các đợt không độc lập | 26 đợt dùng chung 12 người, một thế giới; NC4 lặp 5 hạt trên cùng tuần 27 | 3.9 |
| VD-HD-08 | Hiệu ứng chính sách không truyền sang tuần sau | Mỗi đợt dùng lại tồn đọng lịch sử cũ | 3.8 |
| VD-HD-09 | PCTU có lúc làm tăng người vượt giờ, chưa có thước đo công bằng | BANG-14: Ridge làm tăng 0,392 người vượt giờ ở A | 3.5, 3.7 |
| VD-HD-10 | Độ nhạy chỉ thử trên 1 tuần | BANG-05 chỉ tuần 27 | 3.5 |
| VD-HD-11 | Kết luận SiP đổi chiều khi đổi bộ lọc ngày | Báo cáo mục 5.11.1 | 2.5 |

---

## 2. Kiểm tra và gia cố quy trình dữ liệu

### 2.1. Bộ sinh mô phỏng (P0)

- **Đối chiếu code với mô tả:** `tap_S.py` phải khớp từng dòng với `MO_TA_TAP_S.md` (công thức, tham số, thứ tự rút ngẫu nhiên). A2 ghi từng chỗ lệch.
- **Đo mức "dễ đoán" của nhãn** ở mỗi kịch bản:
  - độ chính xác của quy tắc đơn giản;
  - tỷ lệ phương sai của giờ thật giải thích được bằng các biến quan sát được.

  Báo hai con số này ở đầu mọi bảng kết quả.
- **Neo tham số vào dữ liệu công khai:**
  - lấy phân phối ln(giờ thực / dự toán) của SiP (sau cùng bộ lọc của mục 2.5) để đặt mức nhiễu nền σ cho kịch bản mới;
  - ghi rõ σ được ước lượng thế nào và khoảng tin cậy của nó.
- **Thêm Mô phỏng C ("thực tế hơn")**, thiết kế và khóa trước khi chạy so sánh:
  - **năng lực ẩn:** mỗi người có một hệ số tốc độ không quan sát được, mô hình chỉ thấy qua lịch sử;
  - **gián đoạn ngẫu nhiên:** mỗi tuần một số người mất ngẫu nhiên một phần giờ (họp, hỗ trợ khách hàng), không biết trước lúc giao;
  - **chậm lại khi quá tải:** giờ thật tăng khi tổng giờ được giao vượt khoảng 90% công suất, với hệ số ghi rõ;
  - **hạn có nhiễu:** một phần việc bị đổi hạn sau khi giao.

  Hai kịch bản A, B giữ nguyên để so với v3.
- **Thế giới độc lập:** mỗi hạt sinh tạo một thế giới mới (nhân sự, kỹ năng, việc, năng lực ẩn), 52 tuần. Tạo **R = 20 thế giới cho mỗi kịch bản A, B, C**. Quá 4 giờ máy thì giảm còn R = 10 và ghi lại.

### 2.2. Làm sạch và chia tập (P0)

- **Bảng truy vết dữ liệu** `du_lieu/TRUY_VET.csv`: số dòng sau từng bước (sinh, lọc, chia học / kiểm định / kiểm tra, đánh giá), kèm lý do loại.
- **Chia theo thời gian:**
  - kiểm tự động không có việc nào vắt qua ranh giới bị lọt vào kỳ trước;
  - không trùng mã việc giữa các kỳ;
  - kỳ kiểm tra chỉ mở một lần (đọc `nhat_ky.txt`).
- **Tiền xử lý** (điền thiếu, chuẩn hóa, mã hóa nhóm) chỉ học trên phần học. Viết test so tham số của bộ tiền xử lý khi học trên phần học và khi học trên toàn bộ: phải khác nhau.

### 2.3. Đặc trưng và chống rò rỉ (P0)

- **Test rò rỉ bằng hoán vị tương lai:** xáo trộn hoặc xóa toàn bộ bản ghi có thời điểm ≥ lúc giao, rồi tính lại đặc trưng. Đặc trưng **phải không đổi**. Một ô thay đổi là lỗi.
- **Test đơn vị cho `dac_trung.py`:**
  - người chưa có lịch sử: r = 0,5, R = 1;
  - trung vị tỷ số giờ bỏ qua dự toán ≤ 0;
  - tải = tổng dự toán việc đang mở;
  - kinh nghiệm chỉ đếm việc cùng loại đã xong trước lúc giao.
- **Cùng một danh sách đặc trưng** cho dự báo (NC1, NC2) và cho xếp lịch. v3 đang dùng danh sách khác (13 biến). Nếu buộc phải khác thì ghi lý do và test riêng.

### 2.4. Nhãn (P0)

- Đối chiếu định nghĩa nhãn trễ giữa `lam_sach.py`, `tap_S.py` và báo cáo (3.1, 3.2): cùng quy ước "xong đúng ngày hạn là đúng hạn", cùng làm tròn giờ trước khi tính ngày.
- Với Mô phỏng C: báo số việc bị đổi hạn và nhãn tính theo hạn gốc.

### 2.5. Nguồn công khai (P2)

- **SiP:** chạy cả hai quy tắc lọc ngày, báo cả hai; kết luận chỉ giữ chiều nào đúng ở cả hai.
- **UCI:** giữ phần đánh giá theo tuần, ghi rõ chỉ là đối chứng gián tiếp.
- **OSF:** đưa ra phụ lục, không dùng trong kết luận chính.

### 2.6. Tái lập (P0)

- Chạy lại từ bản sao sạch (`git clone` + venv mới) phải ra **cùng số** đến 6 chữ số thập phân cho phần tất định.
- **HiGHS:** cố định số luồng và hạt ngẫu nhiên của bộ giải.
- Ghi SHA-256 của mọi tệp dữ liệu sinh ra vào `chi_so.json`.

---

## 3. Kiểm tra và gia cố thuật toán

### 3.1. Đối chứng mạnh (P0)

Thêm các chiến lược, **cùng dự báo, cùng danh sách cặp hợp lệ, cùng giới hạn giờ** như PCTU:

| Mã | Chiến lược | Vai trò |
|---|---|---|
| CL3 | Giữ nguyên v3: thứ tự đầu vào, xếp theo xác suất đúng hạn | Cách xếp hạng hiện có |
| **CL6** | Tham lam theo **giờ dự báo** ĥ, thứ tự đầu vào, có xét giờ trống | Tách tác dụng của việc "nhìn số giờ" |
| **CL7** | Tham lam theo **chi phí đầy đủ** ĥ + λHp̂, **sắp việc ít ứng viên / hạn gần trước**, có xét giờ trống | Tham lam "khôn" |
| **CL8** | **Tham lam theo độ tiếc** (regret, kiểu MTHG của Martello & Toth): mỗi bước giao việc có chênh lệch lớn nhất giữa lựa chọn tốt nhì và tốt nhất | Đối chứng mạnh nhất không dùng MILP |
| **CL8+** | CL8 rồi cải thiện cục bộ: đổi 1 việc hoặc hoán đổi 2 việc giữa 2 người cho tới khi không còn cải thiện | Cận trên của "tham lam + tìm cục bộ" |
| CL4 | PCTU (MILP) | – |

- Viết thuật toán CL8 theo mô tả trong tài liệu gốc. Ghi rõ nguồn: Martello & Toth (1990), *Knapsack Problems*, chương về bài toán phân công tổng quát; bản PDF do tác giả đăng trên trang riêng.
- **Kết luận "tối ưu cả đợt có giá trị"** chỉ được viết khi CL4 hơn **CL8+** với khoảng tin cậy không chứa 0.

### 3.2. Thang phân rã lợi ích (P0)

Trên cùng các đợt, tính chênh lệch từng bậc, kèm CI theo thế giới:

```
CL3 → CL6 : lợi ích của việc dùng giờ dự báo khi chọn người
CL6 → CL7 : lợi ích của chi phí đầy đủ (thêm nguy cơ trễ) + thứ tự hợp lý
CL7 → CL8+: lợi ích của tham lam theo độ tiếc + tìm cục bộ
CL8+ → CL4: lợi ích riêng của tối ưu toàn đợt (MILP)
```

Báo cho cả 4 thước đo: giờ thực, việc trễ, người vượt giờ, việc chưa giao. Bảng này thay cho thẻ 19 cũ.

### 3.3. Bộ giải (P0 cho thí nghiệm chính, P1 cho quy mô)

- **Thí nghiệm chính:** mỗi lần giải ghi trạng thái, MIP gap, số nút, thời gian. Mục tiêu: mọi đợt đạt tối ưu (gap ≤ 0,01%); không đạt thì liệt kê.
- **Kiểm chéo bộ giải:** giải lại 30 đợt ngẫu nhiên bằng bộ giải thứ hai (CBC qua PuLP hoặc OR-Tools CP-SAT). Giá trị mục tiêu phải khớp trong 1e-6 khi cả hai báo tối ưu.
- **Bộ kiểm khả thi độc lập** (A2 viết, không dùng code của A1): mỗi việc đúng 1 người hoặc chưa giao; chỉ cặp hợp lệ; không vượt giờ (theo giờ dự báo); và tính lại hàm mục tiêu từ lịch.
- **Thử quy mô (P1):**
  - bỏ giới hạn 1 nút;
  - chạy 60 và 300 giây ở 20/60/120 người × 50/200/500 việc;
  - báo MIP gap, nghiệm tốt nhất, và so với CL8+ ở cùng quy mô.

  Nếu 60 × 200 vẫn gap lớn, thử chia bài toán theo dự án hoặc theo khối và báo cả hai.

### 3.4. Mốc "biết trước kết quả" (P0)

Tách hai mốc:
- **CL5a – biết trước, cùng miền quyết định:** giữ giới hạn giờ dự báo như v3.
- **CL5b – biết trước hoàn toàn:** giới hạn giờ bằng giờ thật. Đây mới là mốc tốt nhất thật.

**Khoảng cách tới mốc:**
- báo bằng phần "giờ + phạt trễ", **không gồm phạt chưa giao và phạt tải**;
- báo riêng số việc chưa giao;
- bỏ dạng gap có phạt khỏi kết luận chính.

### 3.5. Hàm mục tiêu và trọng số (P0 cho P, P1 cho phần còn lại)

- **Kiểm P đủ lớn:** mỗi đợt tính cận trên của phần còn lại của hàm mục tiêu (tổng chi phí lớn nhất có thể + μ × tải lớn nhất có thể). Phải có P > cận đó ở 100% đợt. Ghi bảng.
- **Chọn λ, H, μ trên kỳ kiểm định**, không trên kỳ đánh giá. Lưới λ ∈ {0; 0,5; 1; 2}, μ ∈ {0; 10; 50; 100}.
- Vẽ **mặt Pareto** giờ – người vượt giờ – việc trễ trên **mọi tuần đánh giá và mọi thế giới**, không chỉ tuần 27.
- **Biến thể an toàn CL4R:** giới hạn công suất bằng **P80** của giờ dự báo (mô hình phân vị) thay cho P50. So số người vượt giờ và giờ thực với CL4.

### 3.6. Mô hình dự báo (P0)

- **Dự báo trễ:** thêm đối chứng **quy tắc đơn giản** "dự toán + giờ tồn > giờ đến hạn". Báo AP, Brier, F1 của mô hình **so với quy tắc này**, không chỉ so với dự báo hằng.
- **Dự báo giờ:** giữ dự toán ban đầu làm mốc chính. Báo kết quả trên A, B, C và trên SiP.
- **Ảnh hưởng của sai số dự báo lên quyết định:** báo "hối tiếc" của CL4 khi dùng dự báo so với dùng giá trị thật (CL5b), theo từng mô hình dự báo. Đây là thước đo "dự báo rồi tối ưu" đúng nghĩa (Elmachtoub & Grigas).

### 3.7. Thước đo nhân sự và công bằng (P1)

Thêm vào mọi bảng phân công:
- hệ số biến thiên tải giữa người;
- số giờ vượt công suất lớn nhất của một người;
- số tuần một người bị vượt giờ liên tiếp (cần 3.8);
- tỷ lệ việc khó dồn vào nhóm 20% người có lịch sử tốt nhất.

**Yêu cầu:** CL4 không được tệ hơn CL2 (cân bằng tải) quá ngưỡng ghi trong kế hoạch. Nếu tệ hơn thì báo rõ đánh đổi.

### 3.8. Mô phỏng nhiều tuần liên tiếp (P1)

Mỗi chiến lược chạy **một quỹ đạo riêng qua 26 tuần đánh giá**:
- giờ thật và việc chưa xong tuần này thành tồn đọng tuần sau;
- lịch sử của từng người cập nhật theo kết quả của chính chiến lược đó;
- dự báo chỉ học lại theo lịch đã định trước (ví dụ mỗi 4 tuần), không dùng dữ liệu tương lai.

Báo kết quả cộng dồn cuối 26 tuần.

### 3.9. Thống kê (P0)

- **Đơn vị độc lập = thế giới.** Với mỗi thế giới, lấy trung bình chênh lệch qua các đợt. CI 95% tính trên R thế giới (bootstrap theo thế giới).
- **Báo độ nhất quán:** số thế giới có cùng chiều chênh lệch / R.
- **Họ so sánh chính** (CL4 với CL3, CL6, CL7, CL8+, CL5b, trên 4 thước đo, 3 kịch bản): hiệu chỉnh Holm trên toàn họ.
- **Nhãn kết luận:**
  - "Có cơ sở": CI không chứa 0 sau hiệu chỉnh **và** ≥ 90% thế giới cùng chiều;
  - "Gợi ý": chỉ một trong hai điều kiện;
  - "Không có cơ sở": cả hai đều không đạt;
  - "Không khác biệt": hai bên đều bằng 0.

### 3.10. Bộ test tự động (P0)

`pytest` trong `tests/`, chạy trong `run_all.py --nhanh`. Bắt buộc có:

| Test | Kiểm |
|---|---|
| Khả thi | Mọi lịch của mọi chiến lược qua bộ kiểm 3.3 |
| Mốc | CL5b ≤ CL4 về điểm thật (giờ + phạt trễ) ở mọi đợt; CL5a ≤ CL4 khi cùng miền |
| Bất biến thứ tự | Đảo thứ tự việc không đổi kết quả CL4; có thể đổi kết quả CL3, CL6 |
| Đơn điệu | Tăng công suất không làm tăng số việc chưa giao của CL4 |
| Phạt | Với P đủ lớn, CL4 không để việc chưa giao khi tồn tại lịch giao hết |
| Rò rỉ | Test hoán vị tương lai ở 2.3 |
| Tái lập | Chạy 2 lần cùng hạt ra cùng số |
| Ví dụ minh họa | VD-MINH-HOA ra đúng các số đang công bố, hoặc test báo khác |

---

## 4. Ví dụ minh họa (P1)

- Kiểm lại VD-MINH-HOA với các chiến lược mới. Nếu CL7 hoặc CL8 cũng giải đúng ví dụ, **ví dụ không còn minh họa được giá trị của MILP**.
- Khi đó A1 dựng **ví dụ thứ hai**, nhỏ (3–4 người × 5–6 việc), trong đó CL8+ vẫn thua CL4. Ví dụ này phải **tìm bằng tìm kiếm có hệ thống** (liệt kê ngẫu nhiên nhiều bài nhỏ, giữ bài có chênh lệch rõ nhất), có ghi cách tìm. Nếu không tìm được thì ghi nhận đúng như vậy.

---

## 5. Sản phẩm của đợt kiểm tra

1. `KE_HOACH_PHAN_TICH_V4.md` (khóa SHA trước khi chạy so sánh).
2. `kiem_tra_v4/BAO_CAO_KIEM_TRA.md`: mỗi mục ở 2–3 một dòng: Đạt / Đã sửa / Còn hạn chế, bằng chứng (EXP, KC, test), commit.
3. `tests/` và kết quả `pytest`.
4. Bảng mới (A2 CHỐT):

| Mã | Nội dung |
|---|---|
| BANG-15 | Độ dễ đoán của nhãn và giờ ở A, B, C |
| BANG-16 | Thang phân rã CL3 → CL6 → CL7 → CL8+ → CL4, 4 thước đo, 3 kịch bản, CI theo thế giới, số thế giới cùng chiều |
| BANG-17 | Trạng thái bộ giải, MIP gap, kiểm chéo bộ giải |
| BANG-18 | CL5a, CL5b và khoảng cách không gồm phạt |
| BANG-19 | Dự báo trễ so với quy tắc đơn giản |
| BANG-20 | CL4R (P80) so với CL4 |
| BANG-21 | Thước đo công bằng (P1) |
| BANG-22 | Mô phỏng nhiều tuần (P1) |
| BANG-23 | Quy mô không giới hạn nút (P1) |

5. `so_lieu/KET_LUAN_V4.md`: trả lời lại NC1–NC4 bằng bảng mới, nói rõ kết luận nào **đổi so với v3**.

---

## 6. Phân việc và thứ tự

### A3 – làm trước tiên (khoảng 1 phiên)

1. Viết `KE_HOACH_PHAN_TICH_V4.md` cùng A1, A2:
   - thiết kế Mô phỏng C;
   - các chiến lược CL6–CL8+, CL5a, CL5b, CL4R;
   - thước đo, họ so sánh, ngưỡng nhãn, ngưỡng công bằng;
   - R, cách chọn trọng số.
2. A1 và A2 ghi "ĐỒNG Ý KẾ HOẠCH" vào tệp điều phối của mình. A3 tính SHA-256 và ghi `KHÓA KẾ HOẠCH <sha>`.
3. Sau đó **chờ CHỐT v4**; không sửa kịch bản. Có thể chuẩn bị khung chương "Kiểm tra độ bền" cho báo cáo.

### A1 – Code & thực nghiệm (sau khi khóa kế hoạch)

1. **P0:** test 3.10 và bộ kiểm 2.3, 2.6; sửa mọi lỗi tìm thấy.
2. **P0:** Mô phỏng C, R thế giới cho A, B, C (2.1); bảng truy vết (2.2).
3. **P0:** CL6, CL7, CL8, CL8+, CL5a, CL5b; ghi trạng thái bộ giải; kiểm chéo bộ giải.
4. **P0:** đối chứng quy tắc đơn giản cho dự báo trễ; kiểm P đủ lớn.
5. **P1:** CL4R, trọng số chọn trên kỳ kiểm định, Pareto, thước đo công bằng, mô phỏng nhiều tuần, quy mô không giới hạn nút, ví dụ minh họa thứ hai.
6. **P2:** SiP hai bộ lọc, UCI, chuyển OSF sang phụ lục.

Bàn giao từng mục cho A2, không đợi xong hết.

### A2 – Số liệu & kiểm chứng

1. **Ngay:** viết bộ kiểm khả thi độc lập (3.3) và đối chiếu `tap_S.py` với `MO_TA_TAP_S.md` (2.1).
2. Tái lập từng bàn giao từ bản sao sạch, chạy `pytest`, kiểm rò rỉ.
3. Tính lại mọi chỉ số từ `du_doan.csv` và tệp lịch; CI theo thế giới; Holm; độ nhất quán.
4. CHỐT BANG-15 … BANG-23 và viết `KET_LUAN_V4.md`.
5. Ghi `BAO_CAO_KIEM_TRA.md` cùng A1.

---

## 7. Điều kiện CHỐT v4 (mới quay lại kịch bản)

- [ ] Kế hoạch phân tích đã khóa SHA trước khi chạy so sánh; mọi thay đổi sau khóa có ghi lý do.
- [ ] `pytest` 100% đạt; tái lập từ bản sao sạch ra cùng số.
- [ ] Không còn lỗi rò rỉ; bảng truy vết đầy đủ.
- [ ] Mọi đợt của thí nghiệm chính có trạng thái bộ giải, gap ≤ 0,01% hoặc được liệt kê; kiểm chéo bộ giải khớp.
- [ ] Có CL6, CL7, CL8+ và bảng phân rã BANG-16 trên A, B, C với R thế giới.
- [ ] Dự báo trễ đã so với quy tắc đơn giản (BANG-19).
- [ ] Có CL5b và khoảng cách không gồm phạt (BANG-18).
- [ ] P đủ lớn ở 100% đợt.
- [ ] `KET_LUAN_V4.md` nêu rõ kết luận nào giữ, kết luận nào đổi so với v3.

**Sau khi CHỐT:** anh gửi em `KET_LUAN_V4.md`, BANG-15…23 và `BAO_CAO_KIEM_TRA.md`. Em sẽ đánh giá lại rồi soạn yêu cầu kịch bản v4 dựa trên kết quả mới.
