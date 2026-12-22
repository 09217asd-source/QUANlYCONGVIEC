# Thẻ mô hình PCTU thử nghiệm

Gói này lưu hai bộ ước lượng trên S1, seed 42, được chọn bằng kiểm định theo thời gian. Tệp gio.joblib dùng Ridge B2 và tre.joblib dùng hồi quy logistic B1 với hiệu chuẩn Platt. Chỉ nạp tệp joblib từ nguồn tin cậy. Môi trường Python 3.11 với requirements.txt. Từ gốc nghiên cứu chạy `python -m mo_hinh.pctu.vi_du`.

Trên 192 mẫu kiểm thử S1, BANG-02 cho MAE 1,390 giờ và BANG-03 cho Brier 0,0284 sau hiệu chuẩn (0,0252 trước hiệu chuẩn). Hiệu chuẩn ở đây làm Brier tăng. Chỉ số là tổng hợp năm seed theo họ mô hình. Chưa kiểm định trên dữ liệu SmartBee thật. Bộ dự báo trong EXP-05/06 dùng rừng ngẫu nhiên huấn luyện riêng từ lịch sử 26 tuần để không dùng tương lai. Không dùng gói này để tái lập các số liệu NC3.

Minh họa phân công có người duyệt. Không dùng chấm điểm, xếp loại, tính thưởng phạt cá nhân hay tự động giao việc. Cần đo lại sai số theo nhóm, rủi ro trễ, độ ổn định, độ phủ và mức quá tải thật trước thử nghiệm triển khai. Giá trị thiếu có thể làm giảm chất lượng. Công suất chỉ được bảo đảm theo giờ dự báo. Từ chối phương án thiếu người hoặc sai dữ liệu nguồn và kiểm tra lại trước khi phê duyệt.
