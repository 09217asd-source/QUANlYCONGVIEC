Tài liệu A2 cho dữ liệu NC5

CSV gốc UTF-8 dùng dấu phẩy phân cách và dấu chấm thập phân. Bản _hien_thi của các bảng 25–30 dùng dấu chấm phẩy phân cách, dấu phẩy thập phân. Dùng CSV gốc khi tính lại. Ô trống là thiếu hoặc không áp dụng. Giờ là đơn vị thời lượng. Tỷ lệ dùng thang 0–1, tải có thể vượt 1.

Các khóa
scenario là A/B/C trong T1 và A-NM/B-NM/C-NM trong T2. world là số thế giới 0–19 trong kịch bản. batch là tuần 27–52. strategy là chiến lược phân công. kl là chính sách xử lý lịch sử. variant bằng base nếu dùng tham số khóa, nếu khác ghi rõ tên và giá trị tham số thay đổi. k là cỡ mẫu tương đương, rho là hệ số chậm, factor là tỷ lệ sức chứa, q là phạt mềm bằng giờ, count là số người thay thế.

BANG-25 và du_bao_the_gioi
model là mô hình hoặc quy tắc. v4 là dự báo đầy đủ cùng cặp, Ridge là hồi quy tuyến tính có chuẩn hóa L2 sau che. n là số việc mở cho đường cong giả KL3, số 0 ở dòng v4 chỉ là mã đối chứng. mae là bình quân độ lệch tuyệt đối, bias là dự báo trừ giờ thật, ratio là tỷ số MAE trên v4 tính trong từng thế giới. Cân đều tuần sau khi gộp các cặp hợp lệ trong tuần.

BANG-26, 29, 30 và muc_the_gioi
metric là chỉ số. M1 là MAE trên các cặp hợp lệ của người mới, M1b là dự báo trừ giờ thật. Ở C, giờ cặp là giờ trước phản ứng quá tải. M2 là giờ thật vượt sức chứa của người mới. M3 là tỷ lệ bỏ rơi trong các đợt có ứng viên việc dễ, bỏ đợt không xác định được tỷ lệ. M4 là tổng giờ thực và 8 lần số việc trễ toàn đội. jobs, hours, load, late, hard là số việc, giờ thật, tỷ lệ tải (mẫu số sàn 0,001 giờ), số việc trễ, tỷ lệ việc khó cấp 4 trên việc được giao của người mới. unassigned và overloaded là số việc chưa giao và số người quá tải toàn đội. lost_candidates là số việc mất toàn bộ ứng viên sau lọc KL4. cv là hệ số biến thiên tải người cũ, max_over là giờ vượt lớn nhất của người cũ trong tuần.

Thống kê
mean là trung bình đều trên các thế giới sau khi bình quân tuần. R là số thế giới có dữ liệu. lo và hi là phân vị 2,5% và 97,5% của 100.000 mẫu bootstrap thế giới có hoàn lại, hạt 42. label là nhãn suy luận hoặc Mô tả.
BANG-27 ghi base là trung bình KL0, value là trung bình KL so sánh, delta là trung bình hiệu theo cặp, same đếm số thế giới cùng dấu với delta, zero đúng khi cả hai vế đều bằng 0 trong mọi thế giới. p là xác suất hai phía từ bootstrap có cộng 1, p_holm là p hiệu chỉnh Holm. alpha là ngưỡng từng bước, lo_holm và hi_holm là phân vị alpha/2 và 1−alpha/2. Họ T1 có 36 phép, họ T2 có 12 phép tách riêng. Các dòng bằng p dùng hạng nhỏ nhất. nsm_the_gioi giữ các hiệu M1–M4 trước suy luận, before là mốc trừ.
nhom_t1 ghi person là mã người bị che, train là số dòng học còn lại, source là tầng tham chiếu (low cùng khối và cấp với kinh nghiệm đến 5, block_level cùng khối và cấp, level cùng cấp, all toàn bộ mẫu học còn lại), size là số dòng tính tỷ lệ nhóm, rg là trung bình nhân giờ thật chia dự toán.

