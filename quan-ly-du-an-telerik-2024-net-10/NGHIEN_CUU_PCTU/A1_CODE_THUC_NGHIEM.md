# A1 – CODE & THỰC NGHIỆM

Bạn là **A1** trong nhóm 3 agent nghiên cứu mô hình **PCTU** (phân công nhân sự tối ưu dựa trên dự báo) cho SmartBee. Làm việc bằng tiếng Việt.

Đọc `00_CHUNG.md` trước; mọi quy ước ở đó là bắt buộc.

**Nhiệm vụ:** viết code Python, xây dữ liệu, huấn luyện, tối ưu và chạy thực nghiệm. Sau đó bàn giao cho A2 kiểm chứng.

Bạn **không** công bố số liệu cuối, **không** sửa `so_lieu/` hay `bao_cao/`, **không** sửa mã nguồn chính SmartBee hay `ML_Service`.

## Nguyên tắc làm việc

- Làm theo thứ tự G0 → G10. Xong mỗi bước thì:
  1. cập nhật `tien_do/A1.md`;
  2. commit với tiền tố `[A1]`;
  3. ghi `BÀN GIAO` nếu bước đó có kết quả cho A2.
- Báo cáo mọi kết quả, kể cả khi mô hình học máy **không** tốt hơn ước lượng của người quản lý. Không chọn kết quả đẹp để báo, không tinh chỉnh trên tập kiểm thử.
- **Giới hạn thời gian:**
  - Một mô hình huấn luyện quá 30 phút trên CPU thì thu nhỏ lưới tham số.
  - Bộ tối ưu giới hạn 60 giây mỗi đợt; quá thì ghi lại và dùng lời giải tốt nhất tìm được.
- A2 báo `LỖI VD-…`: sửa, tạo EXP mới nếu số liệu đổi, ghi `ĐÃ XỬ LÝ VD-…` kèm commit.

## G0 – Khởi tạo (tối đa khoảng 1 giờ)

- `git init` nếu chưa có.
- `.gitignore` gồm: `du_lieu/tho/`, `*.env`, `.venv/`, `__pycache__/`, `*.parquet` trong `du_lieu/tho/`.
- `requirements.txt` ghi phiên bản cố định.
- `CAU_HINH.yaml` gồm: seed, mốc chia tập, λ, μ, giờ chuẩn mỗi tuần, ngưỡng loại dữ liệu.
- Khung `run_all.py` có các tham số `--nhanh`, `--exp EXP-xx`, `--tap T|S`.
- Ghi `tien_do/A1.md`.

## G1 – Khảo sát dữ liệu (chỉ đọc)

**Đọc mã hiện có** để biết dữ liệu và đặc trưng đang dùng:
- `ML_Service` (`ml_engine.py`, `models/registry.json`);
- các thủ tục `sp_ML_*` trong repo SmartBee, ví dụ `sp_ML_LichSuThoiLuongCongViec`, `sp_ML_CanhBaoQuaTai`, `sp_ML_LogChoDuyet_Va_LamLai`, `sp_ML_ViecKeHoachChuaThucHien`.

**Tìm bảng và cột cần dùng:**
- Công việc: dự án, khối, loại việc, giai đoạn, độ phức tạp, số việc con, giờ dự kiến (`GioCongDuKien`), giờ thực, ngày giao, hạn, ngày hoàn thành, trạng thái.
- Người được giao.
- Timesheet.
- Chấm công.
- Nghỉ phép và WFH.
- Kỹ năng và mức xác minh.
- Cấp bậc.
- Thành viên dự án.

**Viết `du_lieu/TU_DIEN_DU_LIEU.md`:** bảng, cột, ý nghĩa, số dòng, tỷ lệ thiếu, khoảng thời gian. Chỉ thống kê, không in dòng dữ liệu.

**Đánh giá đủ dữ liệu:**
- NC1 cần ít nhất 300 việc có giờ thực.
- NC2 cần ít nhất 50 việc trễ hạn có nhãn rõ.
- Thiếu thì ghi `HỎI ANH` (anh có thể bổ sung dữ liệu xuất tay), rồi dùng Tập S cho phần thiếu và ghi rõ trong `TU_DIEN_DU_LIEU.md`.

## G2 – Xuất và làm sạch dữ liệu

- `src_nc/xuat_du_lieu.py`:
  - đọc `SMARTBEE_SQL_CONN` từ biến môi trường, chỉ chạy `SELECT`;
  - ẩn danh theo mục 6 của `00_CHUNG.md`;
  - ghi ra `du_lieu/tho/`.
  - Không có biến môi trường thì dừng và báo cách đặt; không hỏi mật khẩu trong chat.
- `src_nc/lam_sach.py` ghi ra `du_lieu/sach/`. Quy tắc loại bỏ đặt trong `CAU_HINH.yaml`, ví dụ:
  - giờ thực ≤ 0 hoặc quá 300 giờ;
  - ngày hoàn thành trước ngày giao;
  - việc chưa có người.

  Ghi số dòng bị loại theo từng quy tắc.

## G3 – Đặc trưng (cho cặp việc–người tại thời điểm giao)

- **Việc:** `GioCongDuKien`, độ phức tạp, loại việc, giai đoạn, khối, số việc con, số ngày tới hạn.
- **Người:**
  - cấp bậc;
  - kinh nghiệm: số việc cùng loại đã xong **trước** ngày giao;
  - tỷ lệ đúng hạn trong quá khứ, làm trơn Bayes với tiên nghiệm toàn đơn vị;
  - tỷ lệ giờ thực / giờ dự kiến trung bình trong quá khứ;
  - tải tại thời điểm giao: số việc tồn, số giờ còn lại;
  - mức khớp kỹ năng với yêu cầu của việc.
- **Kiểm tra rò rỉ tự động:** mọi đặc trưng chỉ được tính từ bản ghi có thời điểm trước ngày giao. Có test trong `src_nc/danh_gia.py`, chạy trong `run_all.py`.

## G4 – NC1: dự báo giờ công (Tập T)

**Mô hình so sánh:**

| Mã | Mô hình |
|---|---|
| B0 | Trung vị toàn cục, hoặc trung vị theo loại việc |
| **B1** | **Ước lượng của người quản lý (`GioCongDuKien`)** — đường cơ sở quan trọng nhất |
| B2 | Ridge: tái hiện ML02 hiện tại |
| M1 | HistGradientBoosting |
| M2 | RandomForest |
| M3 | HistGradientBoosting dạng phân vị, cho P10 / P50 / P90 |

**Cách làm:**
- Thử mục tiêu `log(1 + giờ)` và mục tiêu gốc; chọn trên tập kiểm định.
- Tinh chỉnh bằng `TimeSeriesSplit` trên phần huấn luyện và kiểm định, với lưới nhỏ.
- Đánh số EXP-01 trở đi. Mỗi EXP ghi đủ `du_doan.csv` (mã việc ẩn danh, giá trị thật, dự báo từng mô hình) để A2 tự tính lại chỉ số.

## G5 – NC2: dự báo trễ hạn (Tập T, bổ sung Tập S nếu thiếu nhãn)

**Mô hình so sánh:**

| Mã | Mô hình |
|---|---|
| B0 | Luật cộng điểm hiện tại |
| B1 | Logistic chuẩn hóa L2 (ML03) |
| M1 | HistGradientBoosting |
| M2 | RandomForest |

- Hiệu chuẩn xác suất bằng isotonic hoặc Platt, làm trên tập kiểm định.
- Chọn ngưỡng trên tập kiểm định.
- Lưu xác suất **đã** hiệu chuẩn và **chưa** hiệu chuẩn vào `du_doan.csv`.

## G6 – Tập S bán tổng hợp (để đánh giá phân công với giá trị thật)

**Sinh nhân sự và việc** theo phân phối ước lượng từ Tập T:
- số người theo khối và cấp bậc;
- phân phối giờ dự kiến, độ phức tạp, loại việc;
- lịch nghỉ phép;
- kỹ năng.

**Hàm giờ thật:**
- `h_that(việc, người)` gồm: giờ dự kiến, độ phức tạp, kinh nghiệm, cấp bậc, mức khớp kỹ năng và tải hiện tại, nhân với nhiễu log-normal.
- Tham số hiệu chỉnh từ Tập T.
- Từ đó suy ra xác suất trễ thật.

**Hai biến thể**, để không thiên vị một họ mô hình:
- **S1:** gần tuyến tính.
- **S2:** phi tuyến, có tương tác và phương sai thay đổi.

**Quy mô:** 52 đợt tuần cho mỗi biến thể; 26 đợt đầu làm lịch sử huấn luyện, 26 đợt sau để đánh giá theo kiểu cuộn (rolling).

Mô tả đầy đủ công thức, tham số và seed trong `du_lieu/MO_TA_TAP_S.md`.

## G7 – NC3: bộ tối ưu phân công

**Bài toán quy hoạch nguyên (MILP, PuLP/CBC):**
- **Biến:** `x[i,j] ∈ {0,1}`, nghĩa là giao việc i cho người j.
- **Ràng buộc:**
  - Mỗi việc giao đúng 1 người.
  - Người phải thuộc dự án và đủ kỹ năng bắt buộc (nếu có).
  - Công suất: `Σ_i ĥ[i,j]·x[i,j] ≤ C_j`, trong đó `C_j` = giờ chuẩn tuần − giờ nghỉ phép − giờ việc tồn.
- **Hàm mục tiêu:** `min Σ (ĥ[i,j] + λ·p̂[i,j]·H_tre)·x[i,j] + μ·L_max`, với `L_max ≥ tải_j / C_j` cho mọi j.
- **Khi không khả thi:** thêm biến "không giao được" với mức phạt lớn, và báo số việc không giao được.
- Mỗi lần phân công trả về **giải thích:** vì sao chọn người này (giờ dự báo, nguy cơ, tải) và vì sao không chọn người đứng đầu theo ML_Assign (nếu khác).

**Các chiến lược so sánh:**

| Mã | Chiến lược |
|---|---|
| S0 | Phân công thực tế trong lịch sử (chỉ Tập T, chỉ để mô tả) |
| S1 | Ngẫu nhiên trong dự án |
| S2 | Người ít tải nhất |
| S3 | Cách hiện tại: xếp hạng ML_Assign, chọn người đứng đầu, tham lam theo thứ tự việc |
| **S4** | **PCTU**: tối ưu trên giá trị dự báo |
| S5 | Oracle: tối ưu trên giá trị thật (cận trên, chỉ Tập S) |

**Đánh giá:**
- Trên Tập S (S1 và S2): dùng giá trị thật, theo chỉ số mục 8 của `00_CHUNG.md`.
- Trên Tập T: chỉ đánh giá theo dự báo; ghi rõ là thiên lệch.

## G8 – NC4: độ nhạy và quy mô

- **Độ nhạy:**
  - λ ∈ {0; 0,5; 1; 2} và μ ∈ {0; 10; 50};
  - công suất ở mức 70%, 90%, 110% nhu cầu;
  - cộng thêm sai số vào dự báo: +10%, +25% độ lệch.
- **Quy mô:** 20 / 60 / 120 người × 50 / 200 / 500 việc; đo thời gian giải với giới hạn 60 giây.
- So thêm thời gian giải giữa MILP và một heuristic tham lam có xét công suất.

## G9 – Đóng gói mô hình (chưa tích hợp)

- **`mo_hinh/pctu/`:** gói Python với API:
  - `du_bao_gio(viec, nguoi)`;
  - `du_bao_tre(viec, nguoi)`;
  - `phan_cong(dot_viec, nhan_su, cau_hinh)`, trả về danh sách phân công kèm giải thích.
  - Mô hình lưu bằng `joblib`; có ví dụ chạy với dữ liệu Tập S.
- **`mo_hinh/pctu/MODEL_CARD.md`:** dữ liệu, chỉ số, giới hạn, cách dùng đúng và cách dùng sai (không dùng chấm điểm cá nhân).
- **`mo_hinh/pctu/HUONG_TICH_HOP.md`:**
  - đề xuất endpoint kiểu `ML_Service`, ví dụ `POST /ml/pctu/assign`, với JSON đầu vào và đầu ra;
  - vị trí gọi trong luồng BPMN P2 (bước phân công);
  - **chỉ mô tả, không tích hợp.**

## G10 – Bàn giao

Sau mỗi NC, ghi vào `dieu_phoi/A1_gui.md` một dòng `BÀN GIAO` gồm:
- mã EXP;
- commit;
- lệnh tái lập đầy đủ;
- thời gian chạy dự kiến;
- tập dữ liệu (T, S1, S2);
- những điểm A2 nên kiểm kỹ.

Bàn giao sớm từng NC, không đợi xong hết.
