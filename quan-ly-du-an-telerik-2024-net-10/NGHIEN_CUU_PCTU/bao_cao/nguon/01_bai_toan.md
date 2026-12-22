# Chương 1. Bài toán phân công
## 1.1. Quyết định tại thời điểm giao việc
Trưởng nhóm phải giao từng hồ sơ cho người đủ chuyên môn và còn thời gian. Đếm việc đang mở có thể đánh đồng một hồ sơ đối chiếu đơn giản với một hồ sơ cần nhiều ngày soát xét.
Đề cương SmartBee nêu ba khoảng trống ở các khối K1, K2 và KTXD. ML_Assign mới được đánh giá tương đương cách chấm thủ công. ML02 chưa được so trực tiếp với ước lượng của quản lý. Bước xếp hạng cũng chưa xử lý ràng buộc của cả đợt.
## 1.2. Câu hỏi nghiên cứu
NC1. Dự báo giờ có giảm sai số so với trung vị lịch sử và dự toán ban đầu? Khoảng dự báo danh nghĩa 80% bao phủ bao nhiêu kết quả mô phỏng?
NC2. Mô hình nào xếp hạng nguy cơ trễ tốt và hiệu chỉnh xác suất có giúp dự báo sát tần suất trễ hơn?
NC3. Giao theo đợt thay đổi số việc trễ, tổng giờ và tải cao nhất ra sao so với giao tuần tự?
NC4. Khi thay trọng số, công suất hoặc quy mô, phương án có phải để lại nhiều việc hơn để giảm trễ?
## 1.3. Phạm vi và đơn vị đánh giá
Đánh giá dự báo dùng từng việc đã giao. Đánh giá quyết định dùng cả đợt vì giao thêm một việc có thể làm mất chỗ của việc khác.
Hồ sơ vận hành chỉ ghi kết quả của người đã nhận việc. Nếu dùng dự báo để chấm lại phương án đã chọn theo chính dự báo ấy, kết quả dễ thiên lệch.
Trong S1 và S2, bộ sinh mô phỏng kết quả cho từng cặp việc và người. Bộ chấm chỉ tra kết quả sau khi chốt phương án. Riêng chiến lược tham chiếu S5 biết trước kết quả.
Chưa có dữ liệu vận hành T để xác định hiệu quả tại SmartBee. Trưởng nhóm vẫn phải kiểm tra tính độc lập, bảo mật và trách nhiệm soát xét trước khi giao việc.
