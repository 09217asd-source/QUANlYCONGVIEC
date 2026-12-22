# Chương 6. Thảo luận
## 6.1. Phân biệt dự báo tốt và quyết định tốt
Trong mô phỏng, cả nhãn và dự toán ban đầu phụ thuộc đặc điểm việc. Đây là một lý do mô hình tuyến tính vẫn có thể cho kết quả tốt khi bộ sinh có tương tác.
Sai số nhỏ ở cặp sát giới hạn tải có thể làm thay đổi toàn bộ phương án khả thi. Sai số lớn trên ứng viên ít khi được chọn có thể làm tăng MAE mà ít ảnh hưởng đến quyết định. Cần theo dõi riêng các cặp sát ngưỡng và việc chỉ có một ứng viên.
## 6.2. So sánh với xếp hạng tuần tự
So với S3, S4 giảm trung bình 17,8 giờ mỗi đợt trên tập S1, với khoảng tin cậy từ 13,3 đến 22,3 giờ. Trên tập S2, mức giảm là 47,5 giờ, với khoảng từ 39,5 đến 55,6 giờ. S4 có tổng giờ thấp hơn trong 24 và 25 đợt trên 26 đợt tương ứng. <!-- BANG-04 -->
Khoảng cách chi phí tới S5 là 18,0% trên S1 và 36,1% trên S2. S5 biết trước kết quả nhưng vẫn chịu giới hạn giờ dự báo. Khoảng cách này phản ánh giá trị thông tin trong mô phỏng. <!-- BANG-04 -->
## 6.2.1. Liên hệ với đồ án SmartBee
ML02 dự báo giờ. NC1 chỉ so với dự toán mô phỏng nên chưa đủ căn cứ thay ML02. ML03 cung cấp tín hiệu trễ cần kiểm tra hiệu chuẩn. ML_Load phản ánh tải để xác định số giờ còn trống.
ML_Assign xếp hạng ứng viên, PCTU giải cho cả đợt. S3 mô phỏng nguyên tắc xếp hạng, chưa đo hiệu quả phiên bản ML_Assign vận hành.
## 6.2.2. Khả năng áp dụng sang đơn vị khác
Nghiên cứu hướng tới một đơn vị. Mẫu nhỏ và quy ước ghi giờ khác nhau hạn chế khả năng khái quát. Tập S dự kiến bán tổng hợp nhưng hiện hoàn toàn giả lập vì chưa có T. Nhãn trễ có thể thiếu ở việc chưa xong hoặc chưa ghi hạn.
Trên T, chấm phương án chưa thực hiện bằng chính dự báo đã dùng để chọn người sẽ gây thiên lệch. Cần đo trên các đợt thực hiện thật. Quản lý chịu trách nhiệm quyết định.
---
## 6.3. Những nguồn có thể gây thiên lệch
Bộ sinh chọn đều trong nhóm hợp lệ. Điều kiện thành viên và chuyên môn đã loại một số cặp trước khi chọn. Những tổ hợp hợp lệ hiếm gặp trong lịch sử vẫn có thể được bộ tối ưu chọn. Sai số trên người đã nhận việc có thể thấp hơn sai số trên một số ứng viên khác. Nên báo riêng độ phủ của ứng viên theo tổ hợp loại việc và cấp bậc trước khi dùng phương án tự động.
Mỗi đợt được phát lại với lịch sử có sẵn. Nếu một chính sách giao thêm việc tuần này, tồn đọng tuần sau trong thí nghiệm vẫn lấy theo lịch sử cũ. Mức cải thiện trong một đợt có thể khác hiệu quả tích lũy qua mùa kiểm toán. Cần mô phỏng cập nhật tồn đọng, học nghề và nghỉ phép theo từng chính sách.
Dữ liệu mô phỏng dùng ít nhân sự và tái sử dụng họ qua nhiều tuần. Các khoảng bootstrap dựa trên việc hoặc tuần có thể quá hẹp nếu cùng nhóm chịu chung áp lực mùa vụ. Một thử nghiệm mở rộng nên lấy mẫu theo cụm dự án và phân tích riêng giai đoạn cao điểm.
## 6.4. Điều kiện kiểm chứng tại doanh nghiệp
Đầu tiên, ghi nhận dự toán, danh sách người đủ điều kiện, tải và hạn ngay tại lúc giao. Đóng băng dự báo trước khi nhận kết quả. So sánh dự báo với ước lượng quản lý trên cùng hồ sơ. Với việc đổi người, lưu cả thời điểm và lý do, đồng thời công bố cách xử lý việc chưa kết thúc lúc khóa dữ liệu.
Tiếp theo, chạy công cụ ở chế độ chỉ đề xuất. Để đánh giá tác động thật, có thể phân nhóm theo đội hoặc tuần nếu được chấp thuận và kiểm tra ảnh hưởng chéo. Phải theo dõi cả giờ, số việc trễ, làm thêm giờ, việc chưa giao và chất lượng soát xét. Dừng thử nghiệm khi vi phạm yêu cầu độc lập hoặc an toàn dữ liệu.
