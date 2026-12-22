# Chương 2. Cơ sở phương pháp
## 2.1. Ước lượng thời lượng
Dự toán ban đầu phản ánh độ khó của hồ sơ, còn trung vị giờ công mô tả lịch sử chung. Hồi quy Ridge [1] hạn chế biến động do các biến tương quan mạnh bằng cách phạt tổng bình phương hệ số.
Rừng ngẫu nhiên [2] kết hợp nhiều cây được học trên mẫu và tập biến chọn ngẫu nhiên. Tăng cường theo gradient [3] xây cây nối tiếp để cải thiện hàm mất mát của tổ hợp trước. Cả hai có thể mô tả tương tác giữa độ khó và kinh nghiệm.
Hồi quy phân vị [4] dùng phần dư e bằng số giờ quan sát trừ dự báo. Mất mát ở phân vị q là q nhân e nếu e không âm và (q − 1) nhân e nếu e âm. Vì vậy dự báo thiếu bị phạt mạnh ở phân vị cao. P50 là trung vị. P10 và P90 tạo khoảng trung tâm danh nghĩa 80%.
Độ phủ là tỷ lệ kết quả nằm trong khoảng dự báo. Người quản lý cần xem cả độ phủ lẫn độ rộng trước khi dùng khoảng này để giữ chỗ trên lịch.
## 2.2. Xếp hạng và hiệu chỉnh rủi ro
Hồi quy logistic có phạt L2 chuyển tổ hợp tuyến tính của đặc trưng thành xác suất. Để dùng xác suất làm chi phí, cần kiểm tra xem các việc có xác suất dự báo gần nhau có tần suất trễ tương ứng không [5].
Độ chính xác dương là tỷ lệ trễ trong các việc được cảnh báo. Độ bao phủ lớp trễ là tỷ lệ phát hiện trong toàn bộ việc trễ. AP tính trung bình độ chính xác dương theo phần tăng độ bao phủ khi thay ngưỡng. Nghiên cứu dùng AP để tính PR-AUC. ROC-AUC đo khả năng xếp việc trễ cao hơn việc đúng hạn, có xét hòa điểm.
F1 là trung bình điều hòa của độ chính xác dương và độ bao phủ lớp trễ. Ngưỡng tối đa F1 trên tập kiểm định có thể thay đổi khi chi phí bỏ sót tăng.
Brier đo sai số bình phương của xác suất so với nhãn. ECE chia xác suất thành mười ngăn đều, lấy độ lệch tuyệt đối giữa dự báo trung bình và tỷ lệ trễ từng ngăn rồi tính trung bình theo số việc. Cả hai chỉ số càng thấp càng tốt.
---
## 2.3. Dự báo phục vụ quyết định
Xếp hạng riêng cho từng việc không phản ánh đầy đủ chi phí cơ hội của một giờ còn trống. Giả sử người thứ nhất có thể nhận cả hai hồ sơ, người thứ hai chỉ đủ điều kiện cho hồ sơ đầu. Nếu giao hồ sơ đầu cho người thứ nhất trước khi xét hồ sơ sau, có thể không còn ai nhận được hồ sơ thứ hai. Đổi thứ tự xét cũng có thể đổi kết quả.
Bài toán ghép cặp một đối một kinh điển [6] giúp hình dung biến quyết định nhị phân. Phân công theo đợt cho phép một người nhận nhiều việc với thời lượng phụ thuộc từng cặp. Giới hạn giờ và chi phí tải lớn nhất liên kết các quyết định. Nghiên cứu dùng quy hoạch tuyến tính nguyên hỗn hợp để biểu diễn các điều kiện này.
Elmachtoub và Grigas [7] phân tích mối liên hệ giữa sai số dự báo và tổn thất khi ra quyết định. Ở đây, mô hình học từng đại lượng trước, rồi chuyển kết quả sang bài toán phân công. Quy trình này cho phép thay mô hình dự báo mà không phải viết lại các ràng buộc.
## 2.4. Độ bất định của kết quả
Phương pháp bootstrap lấy mẫu lại có hoàn lại từ các quan sát [8]. Khi so sánh hai phương pháp, cùng tập chỉ số được lấy lại cho cả hai để giữ tính ghép cặp. Khoảng tin cậy thể hiện độ biến động của chỉ số tổng hợp. Khoảng P10–P90 ở mục 2.1 lại dành cho thời lượng của một hồ sơ. Hai khoảng có đối tượng và cách diễn giải khác nhau.
Các mô hình dự báo dùng thư viện scikit-learn [9]. Việc cố định hạt số ngẫu nhiên giúp kiểm tra lại lần chạy. Các lần lặp trên cùng dữ liệu không tạo thêm đợt công việc độc lập.
