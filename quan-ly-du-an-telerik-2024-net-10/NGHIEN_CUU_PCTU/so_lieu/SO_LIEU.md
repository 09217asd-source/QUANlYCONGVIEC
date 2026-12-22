# Danh mục kết quả được phép trích dẫn

## Phạm vi và cách tái lập

Ngày chốt đợt 1 là 19/12/2026 theo đồng hồ máy nghiên cứu. Tất cả kết quả đến từ hai mô phỏng S1 và S2. Không có dữ liệu thật T để kiểm tra mức tương đồng. Các biến ngẫu nhiên và quy tắc phát sinh được ghi trong mã, S1 chưa được hiệu chỉnh từ dữ liệu vận hành. Không thể suy ra hiệu quả triển khai tại doanh nghiệp.

| Mã nguồn | Mã thực nghiệm và kiểm chứng | Commit mã thực nghiệm | Lệnh xuất tại gốc dự án |
|---|---|---|---|
| A | EXP-01/KC-01, EXP-09/KC-09 | 2bd37c1, b859d6c | `python kiem_chung/nc12.py` |
| B | EXP-02/KC-02, EXP-10/KC-10 | 2bd37c1, b859d6c | `python kiem_chung/nc12.py` |
| C | EXP-05/KC-05, EXP-06/KC-06 | f521a56, e28e81e (KC dùng f521a56, mã A1 giống nhau) | `python kiem_chung/nc34.py 3` |
| D | KC-00, dữ liệu S của A và B | 2bd37c1, b859d6c | `python kiem_chung/du_lieu.py` |

Với mỗi cặp, gọi `python kiem_chung/tai_lap.py EXP-01 2bd37c1 --nc 1` và thay mã, commit, số NC theo bảng. Cài Git, Python 3.11 và các phiên bản trong requirements.txt. Bản mã A1 chạy ở Git worktree tách biệt, venv không dùng gói hệ thống. Nếu cần, tải gói trước bằng `python -m pip download -r requirements.txt -d kiem_chung/_tam/wheels`. Venv có thể tái sử dụng khi hàm băm tệp phụ thuộc trùng. Mỗi KC có bản ghi kiểm chứng và số liệu tự tính. Thời gian thực thi được tính lại từ bản gốc nhưng không yêu cầu trùng giữa hai máy hay hai lần đo. EXP-03 và EXP-04 vẫn lưu để truy vết, đã loại do VD-01.

## Các bảng và hình đợt 1

| Mã | Tên đề xuất | Nguồn | Nhận xét | Giới hạn |
|---|---|---|---|---|
| BANG-01 | Quy mô và phân phối dữ liệu | D | 1.248 việc mỗi tập. Lọc một nhãn trùng mốc validation của S2 trước huấn luyện. | Phân phối toàn mẫu gồm cả dòng lọc. KS chỉ mô tả S1–S2, không kiểm chứng T. |
| BANG-02 | Dự báo giờ công | A | Theo MAE, B2 đứng đầu S1 và M3 đứng đầu S2. | 192 việc mỗi tập. Khi thay T bằng mô phỏng, mức sai số cũng phụ thuộc nhiễu được đặt trước. |
| BANG-03 | Dự báo trễ hạn | B | B1 có AP cao nhất trên cả hai tập. | McNemar đo chênh lệch đúng sai tại ngưỡng. KTC của chênh lệch AP dùng bootstrap riêng. |
| BANG-04 | Hiệu quả phân công | C | S4 giảm giờ so với S3. S5 là mốc biết trước kết quả trên cùng không gian phân công. | 26 tuần tái phát một chuỗi công việc. Giá trị theo mỗi đợt. |
| HINH-01 | Sai số theo khối và loại việc | A | Mức sai số thay đổi theo nhóm. | Các phân nhóm chồng lắp. Nhóm ít việc có độ bất định lớn. |
| HINH-02 | Hiệu chuẩn xác suất M2 | B | ECE giảm sau hiệu chuẩn trên S1 và tăng trên S2. | Các điểm theo 10 ngăn đều, bỏ ngăn trống. Mỗi việc được dự báo 5 lần, không coi là độc lập. |
| HINH-03 | Precision–Recall | B | Đường cong tóm tắt chính xác và bao phủ khi thay ngưỡng. | Chỉ vẽ seed 42. Bảng báo cáo trung bình 5 lần. |
| HINH-04 | Phân phối hệ số tải lớn nhất | C | Hộp biểu diễn 26 giá trị trung bình theo tuần của tải lớn nhất. | Công suất khả thi theo giờ dự báo vẫn có thể quá tải theo giờ thực. |

## Cách đọc

- Cột gia_tri là điểm ước lượng, ci_duoi và ci_tren là phân vị 2,5% và 97,5% của 1.000 lần lấy lại mẫu có hoàn lại, seed 42. Chọn cùng hàng cho các phương pháp. MAE, F1, AP và các chỉ số khác tính riêng từng seed rồi lấy trung bình. Các chỉ số sd_seed đo độ phân tán giữa seed. Nhóm so_sanh, chenh_lech lấy mô hình đứng trước trừ mô hình đứng sau.
- NC1 và NC2 lấy mẫu theo việc. Việc có thể cùng người hoặc tuần nên khoảng này có thể quá hẹp. NC3 lấy trung bình năm seed trước khi rút theo đợt. Chuỗi tuần có thể tương quan. Đây là bất định trong tình huống giả định.
- NC1 dùng Wilcoxon cặp trên sai số tuyệt đối trung bình theo việc. NC2 dùng McNemar nhị thức chính xác trên nhãn biểu quyết ít nhất ba seed. NC3 dùng Wilcoxon trên chênh lệch trung bình tuần. Holm theo từng tập, riêng từng chỉ số NC3. Các hàng không có p là so sánh mô tả bổ sung. Thống kê sai số nhóm của NC2 là Brier.
- Chỉ số gap tính bằng 100 nhân tỷ số mục tiêu thực của chiến lược so với S5 trừ 100, sau đó lấy trung bình. Hệ số tải là giờ thực chia công suất khả dụng. Hình 04 dùng trung bình tải cực đại qua năm seed mỗi tuần. Tỷ lệ vượt công suất cần xem thêm chỉ số overloaded. Các chiến lược có thể bỏ việc, phải xem unassigned khi so giờ hoặc số trễ.
- `python kiem_chung/phan_tich.py` xuất PHAN_TICH_LOI.md. Chọn nhóm từ bộ kiểm tra chỉ để nêu giả thuyết, không dùng chọn mô hình.



## NC4 ngày 19/12/2026

BANG-05 và HINH-05 thể hiện độ nhạy của giờ và tải theo trọng số, nhiễu và công suất. BANG-06 và HINH-06 mô tả thời gian giải theo số người và số việc. Nguồn EXP-07 (8757def) và EXP-08 (bb08e53), KC-07 và KC-08 (d0acba3 cho KC-08, cùng mã thực nghiệm). Lệnh xuất là python kiem_chung/nc34.py 4. Đánh giá ở tuần 27, năm seed. Thời gian chịu ảnh hưởng tải máy.

**VD-A2-02**. Tính lại từ tệp gốc đạt 350 phương án. Tái lập khác dung sai 6 chỉ tiêu S1 và 12 S2. Chỉ dùng BANG-05 và phần đạt của BANG-06. Loại kết quả S4 tại S1 N120_K200, S2 N60_K200 và N60_K500 khỏi kết luận. HINH-06 chỉ trình bày thời gian đo gốc, không chứng nhận chất lượng nghiệm. Lưu bằng chứng ở tai_lap.json từng KC.

## Thí nghiệm bổ sung về nhãn và đường học

Chốt ngày 19/12/2026. Nguồn là 1.056 dòng đầu (44 tuần × 24 việc) trong từng tệp mô phỏng `du_lieu/tap_S/S1.csv` và `S2.csv`. Dữ liệu do `src_nc/tap_S.py` sinh với seed 42. Các số dưới đây dùng tập kiểm định, tách riêng khỏi các bảng đánh giá trên tập kiểm tra ở trên.

| Mã | Nội dung | Nguồn |
|---|---|---|
| BANG-07, HINH-09 trái | Ridge trực tiếp, sai lệch, tỷ số, logarit và dự toán gốc. MAE và RMSE đo bằng giờ | EXP-13/14, KC-13/14 |
| BANG-08, HINH-09 phải | Hồi quy logistic chưa hiệu chuẩn. Brier và AP chấm theo trễ gốc | EXP-13/14, KC-13/14 |
| BANG-09, HINH-07 và HINH-08 | MAE, RMSE, Brier, AP theo số tuần huấn luyện, từng tập học và kiểm định | EXP-13/14, KC-13/14 |

**Tái lập.** Dùng Git và Python 3.11 trong venv không dùng gói hệ thống, cài `pip install -r requirements.txt`. Từ thư mục gốc của bản nghiên cứu, chạy `python kiem_chung/doi_chieu_nhan.py --revision 7294d20`, sau đó chạy `python kiem_chung/ve_nhan.py`. Lệnh đầu tiên kiểm tra phiên bản, lấy mã A1 của commit 7294d20 trong Git worktree riêng và chạy lại EXP-13, EXP-14. Lệnh cũng tự dựng ma trận đặc trưng, kiểm tra nhãn và mốc thời gian, tính lại các dự đoán và thước đo bằng mã A2. Bằng chứng nằm tại `kiem_chung/KC-13/tai_lap.json` và `kiem_chung/KC-14/tai_lap.json`. Mỗi tập khớp 30.180 giá trị số có mặt trong 3 CSV, ngưỡng sai số tuyệt đối 10⁻⁸. Bản chạy lại A1 và bản gốc có SHA-256 giống nhau ở cả 3 CSV. Tệp JSON lưu hàm băm của phần nguồn đã dùng và sai số tối đa từng cột.

**Cách đọc.** Mỗi cửa sổ dùng các tuần đầu cho tới mốc 12, 18, 24, 30 hoặc 36, chỉ giữ việc hoàn thành trước ngày đầu tuần kế. Kiểm định cố định trên tuần 37–44, lọc theo ngày đầu tuần 45, còn 192 việc mỗi tập. Toàn bộ thí nghiệm này không đọc dòng kiểm tra. Dữ liệu huấn luyện ở S1 có 288, 432, 576, 720, 864 việc. S2 có 288, 432, 576, 719, 863. Năm seed 42–46 cho dự báo trùng nhau theo từng việc tại mỗi mốc nên không nhân cỡ mẫu với 5. Mỗi điểm đường học là một lần khớp lại mô hình, dùng đặc trưng lịch sử có tại lúc giao từng việc như trong CSV. Hai trục đứng của HINH-07 có thang riêng. HINH-08 dùng chung thang.

Các trường `positives`, `fp`, `fn`, `mismatch` đo số việc dương sau quy đổi về chiều trễ, số dương sai, số âm sai và tỷ lệ khác nhãn gốc. Đây là phép so **định nghĩa nhãn** trên các việc đã biết kết quả. Không ngưỡng hóa xác suất mô hình. Cột `mo_hinh` trong BANG-09 là số tuần. Mỗi chênh lệch trong BANG-07/08 lấy giá trị phương án trừ dự báo trực tiếp trước làm tròn. Số dương ở MAE hoặc Brier có nghĩa là phương án đó mắc lỗi lớn hơn.

KTC 95% dùng bootstrap phân vị theo cặp trên 192 việc, 1.000 lần, seed 42. p_holm dùng Wilcoxon hai phía với chênh lệch tổn thất theo việc, hiệu chỉnh một họ gồm 14 phép (4 đối chứng MAE và 3 đối chứng Brier trên mỗi tập). Chênh lệch nhỏ hơn 10⁻¹² được làm tròn về 0 trước kiểm định. Đây là phân tích thăm dò. KTC mô tả biến thiên của trung bình, Wilcoxon xét hạng có dấu nên hai phép có thể cho tín hiệu khác nhau. Việc trong cùng tuần hoặc của cùng người có thể phụ thuộc. KTC theo việc chưa điều chỉnh theo cụm. Không suy rộng thống kê sang doanh nghiệp.

## Bổ sung ngày 19/12/2026 · KC-MO

| Mã | Trạng thái | Tệp và ý nghĩa |
| --- | --- | --- |
| BANG-10 | CHỐT | bang/BANG-10_hien_thi.csv · Bỏ nhóm trừ đầy đủ, MAE tính theo giờ và Brier trên S1, S2 |
| HINH-10 | CHỐT | hinh/HINH-10.png · Cùng phép so sánh với khoảng bootstrap 95% theo cặp tuần |
| BANG-11 | CHỐT | bang/BANG-11_hien_thi.csv · MAE giờ trên SiP và Brier trên UCI 498, so sánh trong từng nguồn |
| BANG-12 | CHỐT | bang/BANG-12_hien_thi.csv · Nguồn số cho văn bản về OSF, UCI 475, SiP, UCI 498 và bỏ biến, không trình bày thành bảng kết quả |

Đã so khớp 10 tệp. Xem kiem_chung/KC-MO/README.md, tai_lap.py và tai_lap.json. Phần mở rộng này dùng nguồn công khai và mô phỏng, không đo hiệu quả ở SmartBee.

## Video bản 2 · CHỐT ngày 20/12/2026

Bảng riêng trong bang/v2, giữ bảng gốc cho báo cáo cũ. Tái lập từ gốc nghiên cứu bằng Python 3.11, theo thứ tự sau.

1. py -3.11 -m src_nc.vi_du_video --out kiem_chung/_tam/v2
2. py -3.11 -m src_nc.p50_video --out kiem_chung/_tam/v2
3. py -3.11 -m kiem_chung.video_v2
4. py -3.11 -m kiem_chung.video_p50_v2

- VD-MINH-HOA và VD-THUAT-TOAN (81f76a0) khớp cả sáu tệp. Đầu vào giả định, không phải bằng chứng về lợi ích ở doanh nghiệp.
- BANG-02 · MAE với dự toán. EXP-01/09 và KC-01/09. BANG-03 · Brier và AP so với xác suất nền, EXP-02/10 và KC-02/10. Dùng 1.000 lượt lấy mẫu lại theo việc, ghép cặp, seed 42. Mỗi mẫu lại tính tỷ lệ nền riêng. Riêng SiP theo KC-MO, xác thực lại dữ liệu bằng mã kiểm tệp, giữ điều kiện dự toán trước ngày bắt đầu, 10.000 lượt theo dự án. Không xuất bản ghi gốc.
- BANG-04 · Hiệu quả xếp lịch. EXP-05/06 và KC-05/06. Tính lại trung bình, đối chiếu với bảng gốc và giữ CI ghép cặp 1.000 lượt theo đợt. BANG-13 · Phân nhóm giờ theo người ban đầu. Cùng nguồn với BANG-04, xử lý từng quyết định, chia tổng giờ cho 130 lượt mỗi tập. HINH-04_v2.png · Hệ số tải từng người, 26 tuần, mỗi tuần trung bình năm seed, kể cả người không được giao. Tham khảo diễn giải và hạn chế trong KET_LUAN_SO_LIEU.md.
- BANG-14 · P50, EXP-15/16 (dd65bf2). Tái lập khớp 780 dòng theo lượt và 18.720 quyết định, trừ thời gian chạy. Tự kiểm công suất dự báo, điều kiện hợp lệ, kết quả thực và điểm. CI 95% cho từng so sánh từ 1.000 lượt lấy mẫu lại 26 tuần ghép cặp sau khi lấy trung bình năm seed. Không suy rộng từ hai thế giới tự tạo. Các khoảng không hiệu chỉnh cho suy luận đồng thời.
