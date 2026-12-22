# Đối chiếu công thức với mã PCTU · 20/12/2026

## Đầu vào và nhãn
- src_nc/dac_trung.py, history dùng việc có end < start hiện tại. Tỷ lệ đúng hạn là trung bình chỉ báo đúng hạn, không thêm mẫu giả (a = 0 nếu có quan sát). Nếu trống, dùng 0,5. Tỷ số lấy trung vị giờ thực chia dự toán, mặc định 1. Kinh nghiệm đếm việc đã xong cùng loại. Tải trong transform cộng dự toán việc đang mở, còn hai mô phỏng tạo tải tồn độc lập bằng số việc tồn nhân 2–4 giờ.
- src_nc/_fit.py dùng 14 đặc trưng cho dự báo riêng. NC3 cơ sở dùng 13 đặc trưng, bỏ khối và pha, thêm số việc đã xong. Mô hình cố định trên các việc hoàn thành trước tuần 27, lịch sử được cập nhật. Hai rừng 80 cây cho trung bình giờ và xác suất thô. Đối chứng P50 thay dự báo giờ bằng cây phân vị học trên 14 đặc trưng, giữ xếp hạng và dự báo trễ. Đây là so sánh hai cấu hình.
- src_nc/tap_S.py khớp du_lieu/MO_TA_TAP_S.md, có làm tròn. Ký hiệu c độ khó, m khớp kỹ năng, l cấp, T giờ tồn, u = min(20, kinh nghiệm)/20, E dự toán làm tròn hai chữ số.
- A dùng a = 0,76E + 0,95c + 3(1−m) + 0,14T − 0,7l − 1,2u, σ = 0,18. B cộng 0,55c²(1−m) + 0,28T·I(c>2) − 1,5ul vào a, σ = 0,09 + 0,065c.
- h = round(max(0,5, a) exp(σ(0,6Z_việc + 0,8Z_cặp)), 3). Z chuẩn độc lập giữa hai nguồn, chung Z_việc cho các ứng viên. y = I(ceil((h+T)/8)>d), d số ngày tới hạn. Không tính ảnh hưởng qua lại của việc vừa giao. Không dùng h thật làm đặc trưng.

## Quyết định
- src_nc/toi_uu.py, solve duyệt theo thứ tự đầu vào, không sắp hạn. Giao lần lượt lấy argmax rank trên người đủ điều kiện còn đủ giờ. rank là xác suất đúng hạn logistic riêng từ số việc tồn, tỷ lệ đúng hạn, kinh nghiệm, số việc xong. Không lấy 1 trừ xác suất rừng. Minh họa dùng điểm giả định.
- Biến x, u nhị phân. Ràng buộc đúng một người hoặc để trống, đúng dự án, kỹ năng, C dương, tổng giờ dự báo không vượt C. C = 40 − nghỉ − tồn trong mô phỏng. L không âm chặn trên tải tương đối từng người nếu μ > 0. Khi μ = 0 bộ giải bỏ ràng buộc L.
- PCTU tối thiểu hóa tổng (ĥ + λH p̂)x + μL + MΣu. λ = 1, H = 8 giờ, μ = 10, M = 10.000. SciPy milp dùng HiGHS, không phải CBC. Giới hạn 60 giây. Lịch biết trước thay h và y trong mục tiêu và hệ số tải, vẫn kiểm công suất bằng ĥ. Chỉ tối ưu mục tiêu gộp.
- evaluate dùng kết quả thực của việc được giao, phạt chưa giao riêng. Gap mỗi lượt bằng 100 × (điểm thực của lịch / điểm thực lịch biết trước − 1). Lấy trung bình các tỷ lệ, không chia hai trung bình. Điểm khác số giờ.
