# Kiểm tra đặc trưng trên nhật ký tiếp nhận sự cố

**Kết quả chính.** Loại dịch vụ giúp dự báo xác suất chưa có lần đóng đầu tiên sau bảy ngày. Khi bỏ loại dịch vụ, điểm Brier tăng ở cả sáu tuần. Bỏ ưu tiên hầu như không đổi kết quả. Việc chọn giai đoạn học cũng quan trọng. Mốc tính từ tần suất của tuần gần nhất có đủ quan sát dự báo xác suất tốt hơn mô hình đa biến học cả lịch sử.

## Dữ liệu và cách tái lập

Claudio Amaral, Marcelo Fantinato và Sarajane Peres (2018). *Incident management process enriched event log*. UCI Machine Learning Repository, bộ 498, DOI **10.24432/C57S4H**. UCI công bố giấy phép **Creative Commons Attribution 4.0 International (CC BY 4.0)** tại trang dữ liệu. Giấy phép cho phép chia sẻ, sửa đổi với điều kiện ghi công, nêu giấy phép và chỉ rõ sửa đổi. Tệp nén UCI giữ nguyên. Mọi kết quả tổng hợp và lựa chọn biến dưới đây do nhóm PCTU thực hiện.

Để tải lại, tra DOI trên, chọn **Download** ở trang UCI và lưu tệp ZIP gốc với tên `uci498.zip` cạnh mã Python. SHA-256 sau khi tải ngày 19/12/2026 là `6294e29a311647306bfdfc85783f7df66517c197b9cd49aa5ee36ba9c525d1d6`. Từ thư mục gốc NGHIEN_CUU_PCTU, chạy `py -3.11 nguon_mo/quy_trinh/kiem_tra.py`. Mã kiểm tra dấu vân tay, đọc trực tiếp tệp nén và tính lại ba tệp. Không cần kết nối mạng hay cơ sở dữ liệu nội bộ khi chạy.

- `xac_minh.json` ghi kiểm kê mẫu và phiên bản Python, pandas, NumPy, scikit-learn.
- `theo_tuan.csv` ghi cỡ tập học, số nhãn dương, số phiếu đánh giá và điểm từng tuần.
- `ket_qua.csv` ghi điểm gộp, chênh lệch, phân vị lấy mẫu lại theo tuần và số tuần chênh lệch dương.

## Đơn vị phân tích và mốc dự báo

Nguồn là nhật ký ServiceNow đã ẩn danh của một doanh nghiệp dịch vụ công nghệ thông tin. Có 141.712 sự kiện cập nhật trên 24.918 phiếu. Nhiều sự kiện có thể thuộc một phiếu. Dùng mỗi phiếu một lần tại thời điểm t của bản ghi khởi tạo, lấy từ `sys_updated_at` ở `sys_mod_count=0`. Kiểm tra t là thời điểm đầu tiên của phiếu. Bỏ 5 phiếu thiếu bản ghi khởi tạo, 1.819 phiếu ở trạng thái đã xử lý hoặc đã đóng ngay khi tạo, và 2.716 phiếu ngoài giai đoạn lấy mẫu. Còn **20.378 phiếu** có t từ 07/03 đến hết 29/05/2016. Tuần đầu của nguồn dùng để hình thành lịch sử tiếp nhận. Chỉ lấy giai đoạn ghi nhận liên tục với nhiều phiếu, không ngoại suy sang phần thưa cuối nhật ký. Phạm vi thời gian được chọn sau khi kiểm tra độ phủ dữ liệu.

Nhãn bằng 1 nếu lần đầu xuất hiện trạng thái `Closed` ở sau t + 168 giờ, bằng 0 nếu đóng ở hoặc trước mốc đó. Cả 24.918 phiếu đều có sự kiện đóng trong nguồn. Mốc đóng lần đầu khác giá trị `closed_at` nhỏ nhất ghi trong 57 phiếu. Dùng sự kiện đóng lần đầu tránh gộp những lần mở lại về sau. **Bảy ngày là ngưỡng nghiên cứu**. Đóng phiếu có thể trễ hơn xử lý kỹ thuật. Đây là kết quả hành chính theo thời gian lịch, không đo giờ công, không khẳng định trễ hẹn dịch vụ hay trễ hợp đồng kiểm toán.

## Tại sao chọn các biến này

| Nhóm | Biết tại t và có thể giải thích gì | Đối chứng |
|---|---|---|
| Loại dịch vụ | `category` tại khởi tạo có thể phân biệt quy trình xử lý và chuyên môn cần thiết. Gán nhóm riêng cho 7 phiếu thiếu loại. | Bỏ nhóm có thể làm mất khác biệt giữa các quy trình. |
| Ưu tiên | `priority` tại khởi tạo có thể thay đổi thứ tự phục vụ. | Kiểm tra xem mức ưu tiên còn thêm thông tin khi đã có loại dịch vụ, lịch và lượng tiếp nhận. |
| Lịch | Thứ trong tuần và giờ trong ngày tại khởi tạo có thể phản ánh ca làm việc và cuối tuần. | Chỉ kiểm tra lịch khởi tạo. Không suy ra giờ làm của cá nhân. |
| Lượng tiếp nhận | Đếm mọi bản ghi khởi tạo trong khoảng [t − 24 giờ, t), kể cả phiếu đã xử lý ngay. Loại toàn bộ phiếu cùng phút t. | Đo dòng việc đến trên toàn hệ thống. Không suy ra số việc tồn, năng lực, hay tải của một nhân viên. |

Mã phiếu chỉ dùng để nhóm và xác định nhãn. Không đưa định danh người, thời điểm đóng, người xử lý cuối, số lần phân công lại về sau hoặc trạng thái tương lai vào mô hình. Biến quan sát sau t có thể tiết lộ kết quả. Việc người nào nhận phiếu còn chịu ảnh hưởng của quy tắc phân công hiện hành. Dữ liệu này chưa đủ để so sánh phản thực giữa các nhân viên.

Senderovich và cộng sự (2017) phân biệt thông tin nội tại của hồ sơ và thông tin từ các hồ sơ khác trong *Intra and Inter-case Features in Predictive Process Monitoring — A Tale of Two Dimensions*, DOI 10.1007/978-3-319-65000-5_18. Teinemaa và cộng sự (2019) tổng quan và so sánh các phương pháp dự báo kết quả từ lịch sử và dấu vết quy trình đang dở trong *Outcome-Oriented Predictive Process Monitoring*, DOI 10.1145/3301300. Đây là căn cứ để xây dựng và kiểm tra các nhóm biến. Nhóm nghiên cứu tự chọn độ dài cửa sổ 24 giờ, ngưỡng bảy ngày và lịch chia tập. Các bài trên không xác lập những tham số này là tối ưu cho SmartBee.

## Phương pháp và kết quả

Huấn luyện hồi quy logistic với phạt L2, C = 1, không dò tham số. Mã hóa biến phân loại theo từng mức, bỏ qua mức lạ lúc dự báo, chuẩn hóa lượng tiếp nhận theo trung bình và độ lệch chuẩn của tập học. Mỗi thứ Hai từ 18/04 đến 23/05/2016, mô hình học lại trên các phiếu từ 07/03 đã qua trọn bảy ngày trước thời điểm cắt. Điều kiện nghiêm ngặt t + 168 giờ < thời điểm cắt cũng áp dụng cho phiếu đóng sớm. Đánh giá trong tuần kế tiếp tính từ thời điểm cắt, không trùng phiếu giữa sáu tuần đánh giá. Khi dự báo phiếu mới có thể đếm phiếu đến trước trong cùng tuần. Không dùng nhãn của tuần đang dự báo.

Đánh giá **9.657 phiếu**, trong đó **2.934** chưa đóng sau bảy ngày. Điểm Brier là trung bình bình phương sai số xác suất trên mọi phiếu, càng thấp càng tốt. Chênh lệch = điểm của phương án trừ điểm đầy đủ, tính trước khi làm tròn. Giá trị dương khi bỏ biến cho thấy phù hợp để giữ biến trong mô hình đang xét.

| Phương án | Brier | Chênh lệch | Số tuần kém hơn mô hình đủ biến | AUC gộp |
|---|---:|---:|---:|---:|
| Đủ bốn nhóm | 0,245127 | 0 | — | 0,667 |
| Bỏ loại dịch vụ | 0,272589 | +0,027462 | 6/6 | 0,538 |
| Bỏ ưu tiên | 0,244983 | −0,000145 | 1/6 | 0,667 |
| Bỏ lịch | 0,246842 | +0,001715 | 4/6 | 0,663 |
| Bỏ lượng tiếp nhận | 0,247811 | +0,002684 | 5/6 | 0,671 |
| Tần suất trên toàn tập học | 0,278721 | +0,033594 | 6/6 | 0,508 |
| Tần suất tuần gần nhất đã đủ quan sát | 0,213101 | −0,032026 | 1/6 | 0,504 |

Cặp phân vị 2,5% và 97,5% trong tệp kết quả được tính qua 10.000 lần lấy mẫu lại sáu tuần có hoàn lại, cùng mẫu cho các cấu hình, hạt 42, trọng số theo số phiếu. Khi bỏ loại, khoảng mô tả là [0,022436, 0,033100]. Khi bỏ ưu tiên hoặc lịch, khoảng chứa 0. Sáu tuần liên tiếp có thể tương quan, tập học mở rộng chồng lấn. Dùng các phân vị để tham khảo độ biến động, không tuyên bố ý nghĩa thống kê.

**Kiểm tra bổ sung sau khi thấy kết quả.** Ở tuần đánh giá đầu tiên, tỷ lệ chưa đóng trong tập học là 5.805/8.862 nhưng chỉ 485/1.324 trong tuần đánh giá. Do tỷ lệ thay đổi mạnh, nhóm bổ sung mốc dự báo bằng tỷ lệ của riêng tuần [thời điểm cắt − 14 ngày, thời điểm cắt − 7 ngày). Mốc này có Brier thấp nhất ở 5/6 tuần khi so với mô hình đầy đủ, dù không xếp hạng được các phiếu trong cùng tuần. AUC gộp của các mốc tần suất có thể khác 0,5 vì tỷ lệ dự báo thay đổi giữa các tuần. Kết quả này đòi hỏi kiểm tra sự thay đổi tỷ lệ và hiệu chỉnh xác suất trước khi cân nhắc triển khai.

Trong mô hình cố định, loại dịch vụ cho bằng chứng bổ sung rõ nhất. Lượng tiếp nhận giúp giảm nhẹ Brier nhưng bỏ biến này lại tăng AUC. Ưu tiên chưa cho thấy ích lợi dự báo rõ rệt và vẫn có thể là quy tắc nghiệp vụ. Đây là đối chứng ngoài ngành trên một nhật ký cụ thể. Không gộp với S1, S2 và không suy ra mức cải thiện giờ công hay hiệu quả phân công thực tế của SmartBee.

