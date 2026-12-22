# Đối chiếu cách đặt nhãn trên tập kiểm định S1 và S2

## Nguồn và đơn vị quan sát

EXP-13 dùng `du_lieu/tap_S/S1.csv` và EXP-14 dùng `du_lieu/tap_S/S2.csv`. Hai tệp là lịch sử giao việc do `src_nc/tap_S.py` sinh với seed 42. Mỗi dòng đại diện cho một công việc và một người được chọn trong số người đủ điều kiện. Các giả định phân phối nằm trong `du_lieu/MO_TA_TAP_S.md`. Không có mẫu doanh nghiệp. Chương trình chỉ đọc tiêu đề và 1.056 dòng dữ liệu đầu của mỗi tệp. Không dùng tệp chứa phương án giao thay thế, tuần kiểm thử hay bảng kết quả cũ.

## Thứ tự thời gian

Mỗi lần khớp mô hình sử dụng các tuần đầu, lần lượt đến hết tuần 12, 18, 24, 30 và 36. Chỉ giữ việc đã hoàn tất trước ngày đầu tuần tiếp theo. Kiểm định cố định bằng việc giao trong tuần 37 đến 44, hoàn tất trước khi tuần 45 bắt đầu. Vì có khoảng trống lớn hơn ở các lần huấn luyện sớm, khác biệt giữa các mốc có thể phản ánh cả độ mới và số lượng quan sát. Mỗi điểm tương ứng một lần huấn luyện mới. Lịch sử tại ngày giao trong các đặc trưng vẫn được cập nhật từ việc đã hoàn tất trước đó. Chỉ bộ mã hóa, bộ chuẩn hóa và mô hình dự báo được cố định khi chấm kiểm định.

## Mục tiêu và đối chứng

- H là số giờ công mô phỏng đã làm tròn ba chữ số thập phân. E là dự toán dương biết khi giao. Dùng cùng 14 đặc trưng trong `src_nc/_fit.py`, gồm E. Mỗi lần huấn luyện chỉ khớp tiền xử lý trên phần huấn luyện. So sánh bốn đích hồi quy bằng Ridge với α = 1, gồm H, H − E, H/E và ln(1 + H). Đảo bằng hàm đồng nhất, cộng E, nhân E hoặc exp(z) − 1 rồi chặn dưới bằng 0. Chấm MAE và RMSE trên H, theo giờ. Dùng nguyên E là đối chứng không huấn luyện. Đổi thang log rồi lấy mũ trực tiếp không sửa độ lệch chuyển ngược. Có E trong đầu vào khiến đích H − E gần tương đương H với mô hình tuyến tính. Hệ số phạt Ridge áp vào hai cách biểu diễn khác nhau nên không buộc trùng nhau.
- Y = 1 nếu ngày hoàn thành sau hạn. Với L giờ tồn tại lúc giao và d ngày đến hạn, bộ sinh tính Y bằng điều kiện ceil((H + L) / 8) > d. Hoàn thành đúng hạn tính là lớp 0. Nhãn thay thế gồm hoàn thành sau hạn hơn một ngày, H > E và hoàn thành trước hoặc đúng hạn. Dùng hồi quy logistic L2 có C = 1, tối đa 1.500 vòng, chưa hiệu chuẩn, lấy 1 − p cho cách mã hóa đúng hạn. Mọi Brier và AP (average precision) đều chấm trên Y. FP và FN trong bảng so sánh đếm xung đột giữa chính nhãn thay thế và Y trên tập kiểm định, không đặt ngưỡng lên dự báo. Với đúng hạn, chuyển cả nhãn lẫn xác suất về chiều trễ trước khi tính.
- Ridge và hồi quy logistic dùng bộ giải mặc định trên một luồng. Năm seed mô hình 42–46 sử dụng cùng dữ liệu, không phải năm mẫu độc lập. Kết quả thăm dò trên kiểm định phục vụ giải thích lựa chọn nhãn. Không dùng để thay kết quả kiểm thử, suy luận quan hệ nhân quả hay khẳng định tối ưu cho dữ liệu thực.

## Tái lập

Tại thư mục nghiên cứu, chạy `py -3.11 -m src_nc.doi_chieu_nhan --out _replay_nhan` với đường dẫn đầu ra chưa có EXP-13 và EXP-14. Mỗi thư mục EXP bao gồm cấu hình, nguồn và mã kiểm tra nội dung tiền tố CSV đã chuẩn hóa xuống dòng, phiên bản thư viện, chỉ số, thời gian chạy, nhật ký, đường học cùng dự báo kiểm định. Các cột của đối chứng bổ sung trong `du_doan.csv` chỉ có giá trị tại mốc đủ 36 tuần. Mỗi dự báo có khóa gồm seed, số tuần và mã việc. So sánh theo cặp trên cùng mã việc, không gộp dự báo của năm seed như các việc độc lập.
