# YÊU CẦU LẬP BÁO CÁO KIỂM TRA v4 (DOCX) ĐỂ CLAUDE SOÁT

**Làm khi:** đợt kiểm tra theo `YEU_CAU_KIEM_TRA_ON_DINH_V4.md` đã xong, hoặc đã làm hết mức có thể.

**Người nhận:**
- **A3** soạn báo cáo;
- **A1, A2** cung cấp nội dung và kiểm số;
- **A2** chịu trách nhiệm số liệu.

**Cách dùng (cho anh):** chép tệp này vào thư mục gốc `NGHIEN_CUU_PCTU`, rồi dán vào từng cửa sổ:

> Bạn là Ax. Đọc `YEU_CAU_BAO_CAO_KIEM_TRA_V4_DOCX.md`, làm phần của Ax ở mục 5, ghi tiến độ vào `tien_do/Ax.md` và `dieu_phoi/Ax_gui.md`.

Xong thì anh gửi Claude **hai tệp**:
- `kiem_tra_v4/BAO_CAO_KIEM_TRA_V4.docx`;
- `kiem_tra_v4/PHU_LUC_SO_LIEU_V4.zip`.

---

## 1. Mục đích

Báo cáo này **không phải báo cáo nghiên cứu**. Đây là hồ sơ để người ngoài (Claude) kiểm lại được:
1. đã làm đủ các mục trong yêu cầu v4 chưa, mục nào chưa làm;
2. thuật toán và quy trình dữ liệu có đúng như mô tả không;
3. con số có tính lại được không;
4. kết luận nào giữ, kết luận nào đổi so với v3.

Viết **trung thực, đủ, khô**: không văn quảng cáo, không giấu mục chưa xong. Mục nào chưa làm ghi **"Chưa làm"** kèm lý do. Không bỏ trống, không xóa mục.

---

## 2. Quy định định dạng (để Claude đọc được bằng máy)

- **Bảng là bảng Word thật**, không chụp ảnh bảng. Mỗi hình biểu đồ phải có bảng số liệu tương ứng ngay bên dưới.
- **Số:**
  - dấu phẩy thập phân;
  - **không dùng dấu chấm phân cách hàng nghìn** (viết `10000`, không viết `10.000`);
  - giữ 3 chữ số thập phân cho chỉ số, 4 cho p-value;
  - CI viết `[a; b]`.
- **Đoạn code và log:** chữ đơn cách (Courier New 9), có số dòng, **không chụp ảnh**.
- **Tiêu đề đánh số đúng như mục 3.** Không đổi thứ tự, không gộp mục.
- **Kích thước** ≤ 15 MB. Không dữ liệu cá nhân thật, không mật khẩu, chuỗi kết nối, IP.
- **Khổ:** A4, Times New Roman 12 cho chữ thường.
- **Trang đầu:**
  - ngày lập;
  - commit cuối;
  - SHA-256 của `KE_HOACH_PHAN_TICH_V4.md`;
  - danh sách tệp trong zip phụ lục kèm SHA-256.

---

## 3. Bố cục bắt buộc

### 0. Tóm tắt một trang

- **Bảng trạng thái** toàn bộ mục 2.1–3.10 của yêu cầu v4, mỗi mục một dòng:

  | Mục | Nội dung | Ưu tiên | Trạng thái | Bằng chứng | Commit |
  |---|---|---|---|---|---|

  Trạng thái chỉ dùng một trong năm giá trị: Đạt / Đã sửa / Còn hạn chế / Chưa làm / Không áp dụng.

- **Bảng điều kiện CHỐT** (mục 7 của yêu cầu v4): từng điều kiện ghi Đạt hoặc Chưa, kèm một câu bằng chứng.
- **Ba câu kết luận chính**, mỗi câu kèm nhãn mức bằng chứng.

### 1. Kế hoạch phân tích và các lần lệch

- Toàn văn `KE_HOACH_PHAN_TICH_V4.md` dưới dạng phụ lục chữ, kèm SHA và thời điểm khóa.
- **Bảng lệch kế hoạch:** điều gì đổi sau khi khóa, lúc nào, vì sao, kết quả theo kế hoạch gốc là gì. Không có lệch thì ghi "Không có".

### 2. Quy trình dữ liệu (theo mục 2.1–2.6 của yêu cầu v4)

Với mỗi mục con, ghi: **đã kiểm gì, cách kiểm, kết quả, sửa gì, còn gì.** Bắt buộc có:

- **2.1 Bộ sinh mô phỏng:**
  - bảng đối chiếu `tap_S.py` với `MO_TA_TAP_S.md`: từng công thức, khớp hay lệch;
  - cách ước lượng σ từ SiP: số việc dùng, giá trị, CI;
  - thiết kế Mô phỏng C: công thức và tham số đầy đủ;
  - **BANG-15** (độ dễ đoán của nhãn và giờ ở A, B, C);
  - số thế giới R thực tế đã chạy.
- **2.2:** bảng truy vết số dòng qua từng bước, cho một thế giới mẫu mỗi kịch bản.
- **2.3:** cách làm test hoán vị tương lai, số đặc trưng đã kiểm, kết quả.
- **2.4:** đối chiếu định nghĩa nhãn giữa các tệp.
- **2.5:** SiP với hai bộ lọc (nếu đã làm).
- **2.6:** kết quả tái lập từ bản sao sạch: lệnh đã chạy, so sánh số, chênh lớn nhất.

### 3. Thuật toán (theo mục 3.1–3.10 của yêu cầu v4)

- **3.1:** mô tả từng chiến lược CL3, CL6, CL7, CL8, CL8+, CL4, CL4R, CL5a, CL5b. Mỗi chiến lược: 3–5 dòng giả mã + tệp:dòng + commit.
- **3.2:** **BANG-16** (thang phân rã) đầy đủ 4 thước đo × 3 kịch bản, có CI theo thế giới và số thế giới cùng chiều.
- **3.3:**
  - **BANG-17:** trạng thái bộ giải; số đợt tối ưu / tổng; MIP gap lớn nhất; danh sách đợt không đạt;
  - kết quả kiểm chéo bộ giải: số đợt so, chênh giá trị mục tiêu lớn nhất;
  - kết quả bộ kiểm khả thi độc lập.
- **3.4:** **BANG-18** (CL5a, CL5b, khoảng cách không gồm phạt).
- **3.5:**
  - bảng kiểm P đủ lớn: cận lớn nhất qua mọi đợt so với P;
  - trọng số đã chọn và cách chọn trên kỳ kiểm định;
  - Pareto (nếu đã làm);
  - **BANG-20** (CL4R).
- **3.6:** **BANG-19** (dự báo trễ so với quy tắc đơn giản); bảng hối tiếc quyết định theo từng mô hình dự báo.
- **3.7, 3.8:** **BANG-21, BANG-22** nếu đã làm; chưa làm thì ghi "Chưa làm".
- **3.9:** cách tính CI theo thế giới, họ so sánh Holm (liệt kê đủ các phép so sánh trong họ), quy tắc gắn nhãn.
- **3.10:** **toàn văn kết quả `pytest`** (chữ đơn cách), danh sách test và trạng thái.

### 4. Ví dụ minh họa (theo mục 4 của yêu cầu v4)

- Kết quả của mọi chiến lược trên VD-MINH-HOA.
- Nếu có ví dụ thứ hai: đầu vào đầy đủ, cách tìm, lịch của từng chiến lược, điểm.

### 5. Kết luận v4 so với v3

Bảng: NC | Kết luận v3 | Kết luận v4 | Giữ / Đổi / Bỏ | Bảng chứng minh | Nhãn.

### 6. Những điều nhóm chưa chắc

Liệt kê thẳng: chỗ nghi ngờ, kết quả lạ, lựa chọn thiết kế có thể gây tranh cãi, giới hạn còn lại. Đây là mục Claude đọc kỹ nhất.

### Phụ lục A – Đoạn code để soát thuật toán

Chép nguyên văn, có số dòng và commit, mỗi đoạn không quá 80 dòng:
1. hàm sinh giờ thật và nhãn trễ của Mô phỏng C;
2. CL8 (theo độ tiếc) và bước cải thiện cục bộ của CL8+;
3. hàm dựng bài toán MILP của CL4 (biến, ràng buộc, hàm mục tiêu);
4. CL5b (biết trước hoàn toàn);
5. hàm tính CI theo thế giới và hàm gắn nhãn;
6. test hoán vị tương lai.

### Phụ lục B – Một đợt đầy đủ để tính tay

Chọn **thế giới 1, Mô phỏng A, tuần 27** và ghi đầy đủ:
- danh sách người: mã, giờ trống, kỹ năng;
- danh sách việc;
- các cặp hợp lệ với ĥ, p̂, giờ thật, nhãn trễ thật;
- tham số λ, H, μ, P.

Sau đó ghi lịch của **mọi chiến lược**, kèm 4 thước đo và giá trị hàm mục tiêu tính theo dự báo và theo giá trị thật. Với 12 người × 24 việc, phần này dài vài trang là bình thường.

### Phụ lục C – Bảng theo từng thế giới

Với phép so sánh chính (CL4 trừ CL8+ và CL4 trừ CL3, 4 thước đo, 3 kịch bản): **mỗi thế giới một dòng**, có chênh lệch trung bình qua các đợt. Claude sẽ tự tính lại trung bình, CI và số thế giới cùng chiều.

---

## 4. Zip phụ lục số liệu `PHU_LUC_SO_LIEU_V4.zip`

CSV, dấu chấm thập phân, UTF-8, kèm `README.txt` mô tả từng cột:
- `the_gioi_so_sanh.csv`: dữ liệu phụ lục C;
- `dot_mau_W1_A_T27_dau_vao.csv` và `dot_mau_W1_A_T27_lich.csv`: dữ liệu phụ lục B;
- `bo_giai_trang_thai.csv`: mỗi lần giải một dòng: kịch bản, thế giới, tuần, chiến lược, trạng thái, gap, số nút, giây;
- `kiem_cheo_bo_giai.csv`;
- `kiem_P.csv`;
- `pytest.txt`;
- `BANG-15…23_hien_thi.csv` và bản gốc.

Tổng ≤ 20 MB. Không chứa dữ liệu thô của nguồn công khai có giấy phép không cho phân phối (SiP: chỉ số tổng hợp).

---

## 5. Phân việc

### A1
1. Chuẩn bị phụ lục A (đoạn code), phụ lục B (xuất đợt mẫu), các CSV ở mục 4.
2. Viết giả mã mục 3.1 và mô tả Mô phỏng C.
3. Điền mục 6 (điều chưa chắc) từ phía thực nghiệm.

### A2
1. Chuẩn bị phụ lục C, BANG-15…23, kết quả kiểm chéo, bộ kiểm khả thi, `pytest.txt`.
2. Sau khi A3 dựng xong docx:
   - chạy `kiem_so.py` **trên chính tệp docx**: mọi số trong docx phải có trong bảng đã CHỐT hoặc CSV phụ lục;
   - tính lại 3 con số bất kỳ ở phụ lục B bằng tay và ghi kết quả vào mục 6.
3. Điền mục 6 từ phía kiểm chứng.

### A3
1. Dựng `BAO_CAO_KIEM_TRA_V4.docx` theo mục 2–3 bằng python-docx (bảng thật, code đơn cách).
2. Viết `kiem_tra_v4/kiem_bao_cao.py` kiểm tự động:
   - đủ tiêu đề 0–6 và phụ lục A–C;
   - bảng trạng thái có đủ các mục 2.1–3.10;
   - không có ảnh thay cho bảng;
   - không có dấu chấm phân cách hàng nghìn trong bảng;
   - mọi tệp liệt kê ở trang đầu có trong zip và SHA khớp.
3. Chuyển docx sang PDF, **xem từng trang**: bảng tràn, chữ đơn cách bị ngắt, tiêu đề sai số.
4. Ghi `BÀN GIAO` kèm đường dẫn hai tệp.

### Điều kiện bàn giao

- [ ] `kiem_bao_cao.py` sạch.
- [ ] `kiem_so.py` trên docx = 0.
- [ ] A2 xác nhận phụ lục B tính tay khớp.
- [ ] Không còn mục bị bỏ trống: mục chưa làm ghi "Chưa làm" kèm lý do.
