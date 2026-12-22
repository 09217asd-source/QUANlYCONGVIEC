# Kết luận trên dữ liệu mô phỏng

Tất cả khoảng dưới đây là KTC 95% bootstrap cặp. Chưa có T để đánh giá tại doanh nghiệp.

## NC1 — Có cơ sở so với B1
M3 giảm MAE so với B1 trên S1 khoảng 0,8 giờ [0,5 đến 1,0] và trên S2 khoảng 2,3 giờ [1,9 đến 2,8]. Chưa có cơ sở khẳng định tốt hơn B2. Khoảng P10–P90 bao phủ 67,7% và 73,4%, dưới mức danh nghĩa 80% (BANG-02).

## NC2 — Không có cơ sở kết luận M2 hơn B1
AP của M2 trừ B1 là −0,009 trên cả hai tập, với khoảng [−0,027 đến 0,006] và [−0,050 đến 0,025]. ECE của M2 giảm từ 0,141 xuống 0,134 trên S1 và tăng từ 0,151 lên 0,160 trên S2 sau hiệu chuẩn (BANG-03).

## NC3 — Có cơ sở so với S3 trong mô phỏng
S4 giảm trung bình 17,8 giờ [13,3 đến 22,3] và 47,5 giờ [39,5 đến 55,6] mỗi đợt. Số việc trễ giảm 1,131 [0,746 đến 1,554] và 0,915 [0,454 đến 1,408]. Số người quá tải giảm 0,523 [0,131 đến 0,885] và 0,677 [0,377 đến 1,000]. Khoảng cách mục tiêu đến S5 còn 18,0% và 36,1%. Hình phạt việc chưa giao có thể làm tăng khoảng cách này (BANG-04).

## NC4 — Chỉ có bằng chứng mô phỏng

Ở tuần 27, λ=1 và μ=10 cho tổng giờ S1 là 215,9 [212,5 đến 218,9], S2 là 166,2 [162,4 đến 168,4]. Khi hệ số công suất giảm còn 0,7, hai mức này là 148,6 [142,2 đến 154,9] và 119,9 [116,9 đến 122,9]. Cần đọc cùng số việc chưa giao. Khoảng chỉ phản ánh biến thiên năm seed. Không kết luận khả năng mở rộng từ ba cấu hình S4 chưa tái lập (VD-A2-02).

## Thăm dò nhãn trên 192 việc kiểm định mỗi tập

**Giờ công.** Sau 36 tuần, dự đoán trực tiếp giảm MAE so với dùng nguyên dự toán 0,923 giờ [0,697 đến 1,153] trên S1 và 2,442 giờ [2,036 đến 2,861] trên S2. Học phần chênh rồi cộng lại dự toán cho MAE chỉ cao hơn khoảng 0,001 giờ trên mỗi tập. Các phép so với chênh lệch, tỷ số và logarit chưa cho thấy ưu thế có ý nghĩa sau hiệu chỉnh Holm. Giờ trực tiếp có đơn vị phù hợp với ràng buộc công suất, không cần phép đảo. Chưa có đủ bằng chứng để tuyên bố đây là cách đặt nhãn duy nhất hoặc tốt nhất cho mọi mô hình (BANG-07).

**Trễ hạn.** Đảo xác suất đúng hạn cho kết quả tương đương học trễ trực tiếp. Dùng nhãn vượt dự toán thay cho quá hạn làm lệch 50/192 và 39/192 việc. Trên S1 cả hai nhãn cùng có 40 việc dương, nhưng có 25 dương sai và 25 âm sai. Nhãn trễ trên một ngày bỏ sót 20/40 và 16/36 việc trễ, làm tăng Brier trung bình 0,096 và 0,054. Kiểm định hạng sau hiệu chỉnh cho p lần lượt 0,07759 và 0,00113. Riêng S1, AP tăng từ 0,992 lên 0,998 dù Brier xấu đi. Chất lượng xếp hạng cao chưa bảo đảm xác suất sát sự kiện cần phạt (BANG-08, HINH-09).

**Đường học.** Từ 12 lên 36 tuần, MAE kiểm định S1 đổi từ 1,538 thành 1,528 giờ và S2 từ 2,494 thành 2,509 giờ, không giảm đều. Brier kiểm định trên S1 giảm từ 0,114 xuống 0,017 và trên S2 từ 0,134 xuống 0,030. Đường học dùng Ridge và logistic chưa hiệu chuẩn, với 192 việc kiểm định cố định mỗi tập. Kết quả chỉ mô tả hai kịch bản mô phỏng. Không thể từ đây suy ra mức tăng hiệu quả phân công do lựa chọn nhãn (BANG-09, HINH-07/08).

## Kết quả đối chứng bổ sung · KC-MO

- Bỏ dự toán làm MAE tăng 0,448 giờ ở S1 và 0,265 giờ ở S2. Bỏ số ngày đến hạn làm Brier tăng 0,1108 và 0,0820. Bỏ nhóm khối, loại việc và giai đoạn giúp Brier giảm nhẹ. Với tám tuần, p Holm nhỏ nhất 0,21875. Chỉ dùng các chênh lệch này để đặt giả thuyết.
- Trên SiP, thêm dự toán vào Ridge biết loại việc giúp MAE giảm từ 6,757 còn 4,981 giờ. Dùng dự toán trực tiếp đạt 4,908 giờ. Trên UCI 498, tần suất tuần gần nhất đủ nhãn đạt Brier 0,213101 so với 0,245127 của logistic đầy đủ. Chưa có bằng chứng mô hình phức tạp luôn tốt hơn.
- OSF Study 2 cho chênh lệch trung bình về ý định trì hoãn −0,601 điểm, khoảng tin cậy 95% từ −0,967 đến −0,235. Đây là ý định tự báo cáo. UCI 475 thiếu chuỗi ngày giao, hạn và ngày hoàn tất để kiểm định trễ hạn.

## Bản 2 · Kiểm chứng ngày 20/12/2026

**Có cơ sở trong mô phỏng.** So với dự toán, Ridge và cây phân vị đều giảm MAE trên 192 việc mỗi tập. Ridge có trung bình thấp nhất ở A (1,390 giờ), cây phân vị ở B (2,220 giờ). Thứ tự trung bình không chứng minh một mô hình thắng mọi nơi. Trên SiP thật, 279 việc thuộc 12 dự án, Ridge dùng dự toán lệch 5,047 giờ so với 4,908 giờ của dự toán gốc. Chênh +0,139 [−0,259 đến 2,277] giờ. **Không có cơ sở** kết luận cải thiện (BANG-02).

**Có cơ sở khi so với xác suất hằng trong mô phỏng.** Mốc trễ 57/192 ở A và 53/192 ở B. Logistic sau hiệu chuẩn giảm Brier từ 0,209 xuống 0,028 ở A, từ 0,200 xuống 0,063 ở B. AP tăng lần lượt 0,692 [0,628 đến 0,756] và 0,691 [0,632 đến 0,752]. Dùng dự toán thay giờ thật trong quy tắc sinh trễ đã đúng 185 và 179 việc. Mô phỏng dễ đoán vì hạn, tải tồn và dự toán đã phản ánh gần trọn cơ chế sinh nhãn. Nhiễu vẫn có thể đảo kết quả. Tỷ lệ trễ kiểm thử là mốc mô tả hậu nghiệm (BANG-03).

**Không có cơ sở** kết luận giảm số việc chưa giao. Chênh ở A bằng 0 [0 đến 0] và ở B là −0,031 [−0,092 đến 0] việc/đợt. Giới hạn dưới 0 của khoảng thứ hai không loại trừ chênh lệch bằng 0. Chênh giờ, trễ và quá tải giữ như NC3 (BANG-04).

**Gợi ý về cơ chế.** Giao lần lượt có việc thiếu người ở 0 và 1 đợt, có người vượt giờ ở 20 đợt mỗi tập. Đếm đợt có hiện tượng ở ít nhất một lần chạy. Trong 3.120 quyết định mỗi tập, PCTU chọn khác người đứng đầu hợp lệ ở 80,737% và 78,237%. Phân nhóm theo người được giao ban đầu, A giảm 11,143 giờ/đợt ở nhóm không quá tải và 6,689 giờ ở nhóm quá tải. B giảm 31,052 và 16,897 giờ, trừ 0,408 giờ để làm thêm việc từng bỏ trống. Phân rã mô tả, không xác định tác động nhân quả độc lập của phạt tải. Ví dụ Mai, Nam, Lan minh họa khả năng bỏ trống việc, không đại diện nguyên nhân chính của chênh lệch giờ (BANG-13).

**Có cơ sở** cho giờ công trong mô phỏng. Khi thay cấu hình rừng bằng P50 trong PCTU, chênh lần lượt −4,558 [−6,466 đến −2,705] và −4,623 [−7,462 đến −1,707] giờ/đợt. **Không có cơ sở** khẳng định P50 giảm trễ hay quá tải so với PCTU dùng rừng. Bộ đặc trưng dự báo giờ cũng đổi nên không quy toàn bộ chênh lệch cho thuật toán học (BANG-14).
