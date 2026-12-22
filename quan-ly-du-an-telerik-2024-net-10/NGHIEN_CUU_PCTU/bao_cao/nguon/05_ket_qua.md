# Chương 5. Kết quả mô phỏng và đối chứng
## 5.1. NC1 · Dự báo giờ công
#n Bảng 5.1. Sai số dự báo giờ công theo mô hình
@2 <!-- BANG-02 -->
!Nguồn BANG-02. MAE và RMSE tính bằng giờ. KTC là khoảng tin cậy bootstrap của MAE. R² là hệ số xác định.
Hồi quy Ridge B2 đạt MAE thấp nhất trên S1 với 1,4 giờ. Trên S2, M3 đạt 2,2 giờ so với 4,5 giờ của ước lượng ban đầu B1. B1 là ước lượng mô phỏng. Chênh lệch này chưa cho biết mô hình có thể cải thiện dự toán của người quản lý trong hồ sơ thật hay không. <!-- BANG-02 -->
Trên S2, chênh lệch MAE giữa M3 và B1 là -2,3 giờ với khoảng tin cậy từ -2,8 đến -1,9 giờ. Kiểm định ghép cặp sau hiệu chỉnh cho p <0,00001. Kết quả này so sánh M3 với B1, chưa xác lập thứ hạng giữa M3 và Ridge. <!-- BANG-02 -->
---
## 5.1.1. Sai số theo nhóm và độ phủ
%01|Hình 5.1. Sai số giờ công theo nhóm|11 <!-- HINH-01 -->
!Nguồn HINH-01 và BANG-02. Mỗi nhóm chỉ chứa một phần số việc kiểm tra.
Trên S2, MAE của M3 ở nhóm cấp bậc thứ hai là 2,4 giờ, so với 1,7 giờ ở nhóm thứ ba. Hai nhóm không nhất thiết xử lý cùng loại hồ sơ. Không thể suy ra việc đổi cấp bậc người nhận sẽ làm thay đổi sai số đúng bằng chênh lệch giữa các nhóm. <!-- BANG-02 -->
Tỷ lệ phủ P10–P90 của M3 là 0,677 trên S1 và 0,734 trên S2. Cả hai ước lượng điểm đều thấp hơn mức danh nghĩa ở phần phương pháp. Mức độ thiếu phủ cho thấy cần thử hiệu chỉnh khoảng trước khi dùng cận trên để khóa lịch. <!-- BANG-02 -->
---
## 5.2. NC2 · Dự báo trễ hạn
#n Bảng 5.2. Khả năng phân loại và hiệu chỉnh
@3 <!-- BANG-03 -->
!Nguồn BANG-03. ROC chỉ ROC-AUC. B1, M1 và M2 là các bản sau hiệu chỉnh. B0 là quy tắc cơ sở.
Hồi quy logistic B1 đạt AP cao nhất trong từng tập, lần lượt 0,989 và 0,967. Ở S2, khoảng tin cậy AP của B1 là từ 0,928 đến 0,994. AP của M2 là 0,958 với khoảng từ 0,913 đến 0,989. Thứ tự các ước lượng điểm không chứng minh khác biệt có ý nghĩa về AP. <!-- BANG-03 -->
Khoảng cách giữa ngưỡng trễ và thời lượng dự kiến có quan hệ trực tiếp với nhãn trong cơ chế sinh. Điều này có thể làm mô hình tuyến tính xếp hạng tốt. Trên hồ sơ thật, việc đổi hạn, thiếu chứng từ hoặc thay người có thể làm quan hệ đó yếu đi.
---
## 5.2.1. Kiểm tra xác suất dùng trong quyết định
%02|Hình 5.2. Hiệu chỉnh xác suất của M2|8 <!-- HINH-02 -->
!Nguồn HINH-02. Đường chéo biểu diễn xác suất khớp với tần suất quan sát.
Sau hiệu chỉnh trên S1, ECE của M2 giảm từ 0,141 xuống 0,134 nhưng Brier tăng từ 0,065 lên 0,067. Trên S2, ECE tăng từ 0,151 lên 0,160 và Brier tăng từ 0,075 lên 0,082. <!-- BANG-03 -->
%03|Hình 5.3. Độ chính xác dương và độ bao phủ|8 <!-- HINH-03 -->
!Nguồn HINH-03. Các ngưỡng trên đường cong chỉ để mô tả. Ngưỡng dùng cho dự đoán được chọn theo F1 trên tập kiểm định.
Trên S1, McNemar cho p sau hiệu chỉnh bằng 0,04688 khi so M2 và B1. Phép thử chỉ xét phân loại đúng hoặc sai sau biểu quyết, không kết luận về AP hay hiệu chỉnh xác suất. <!-- BANG-03 -->
---
## 5.3. NC3 · Phân công theo đợt
#n Bảng 5.3. Kết quả trung bình mỗi đợt
@4 <!-- BANG-04 -->
!Nguồn BANG-04. Trễ và còn lại tính theo việc. Quá tải tính theo người. Gap đo chênh lệch chi phí so với chiến lược biết trước kết quả.
Chỉ số ở từng hàng là trung bình theo đợt sau khi gộp các lần lặp. Một giá trị lẻ trong cột quá tải thể hiện tần suất và mức độ quá tải qua nhiều đợt. Các cột giờ và trễ chỉ tính trên việc đã giao, do đó luôn phải xem cả cột còn lại.
Trên S2, chiến lược xếp hạng S3 để lại 0,031 việc mỗi đợt và có khoảng cách chi phí 322,0%. Với chi phí phạt lớn khi chưa giao, một số ít trường hợp cũng có thể đẩy khoảng cách trung bình lên cao. Không thể diễn giải khoảng cách đó thành phần trăm thời gian tiết kiệm. <!-- BANG-04 -->
---
## 5.3.1. Đánh đổi giữa thời lượng và quá tải
#n Bảng 5.4. PCTU trừ từng chiến lược đối chiếu
@4c <!-- BANG-04 -->
!Nguồn BANG-04. Các chênh lệch lần lượt tính theo giờ, việc trễ và người quá tải mỗi đợt. Cột cuối là p đã hiệu chỉnh Holm cho số người quá tải.
%04|Hình 5.4. So sánh các chiến lược phân công|8 <!-- HINH-04 -->
!Nguồn HINH-04. S4 là PCTU và S5 biết trước kết quả.
Trên S1, PCTU có thêm 0,385 người quá tải mỗi đợt so với cân bằng tải S2, với khoảng tin cậy từ 0,131 đến 0,654. Trên tập S2, khoảng từ -0,554 đến 0,131 chứa cả hai phía của mức không chênh lệch. Chưa đủ chứng cứ để kết luận PCTU luôn giảm số người quá tải so với cân bằng tải. <!-- BANG-04 -->

---
## 5.4. NC4 · Độ nhạy với cấu hình
#n Bảng 5.5. Một số kịch bản nhạy cảm của S4
@5 <!-- BANG-05 -->
!Nguồn BANG-05. L và M là trọng số trễ và tải, C là hệ số công suất, E là mức nhiễu. Trễ và còn lại tính bằng việc, quá tải tính bằng người.
%05|Hình 5.5. Phân tích độ nhạy của phương án|7 <!-- HINH-05 -->
!Nguồn HINH-05. Các lần lặp cùng một tuần chỉ phản ánh biến động giữa các lần chạy.
Khi thu hẹp công suất với hệ số 0,7, số việc chưa giao bình quân lên tới 5,600 trên S1 và 4,000 trên S2. Số việc trễ thấp ở cấu hình này cần được đọc cùng lượng việc bị để lại. <!-- BANG-05 -->
---
## 5.4.1. Giới hạn tính toán
#n Bảng 5.6. Thời gian trung bình và số lần dự phòng
@6 <!-- BANG-06 -->
!Nguồn BANG-06. Thời gian tính bằng giây. Dự phòng là số lần chuyển sang Greedy khi không thu được nghiệm hợp lệ.
%06|Hình 5.6. Thời gian theo quy mô phân công|8 <!-- HINH-06 -->
!Nguồn HINH-06. Các quy mô được tạo bằng lặp mẫu người và việc của cùng một tuần. Ba cấu hình S4 chưa tái lập được đã loại khỏi bảng theo VD-A2-02.
Ở quy mô lớn nhất, thời gian trung bình của S4 là 60,941 và 61,206 giây. Cả hai tập đều chạm giới hạn trong mọi lần chạy ở cấu hình này. Có nghiệm khả thi chưa bảo đảm đã tìm được nghiệm tối ưu. Thời gian đo cả chi phí ngoài bước giải. <!-- BANG-06 -->
---
## 5.5. Học số giờ hay học sai lệch dự toán?
Mỗi dòng dưới đây dùng cùng 192 việc kiểm định của từng tập. Dự toán giữ nguyên là mốc để xem có đáng học từ lịch sử hay không. Các dòng còn lại dùng cùng Ridge để xem cách mã hóa số giờ có ảnh hưởng đến sai số hay không. <!-- BANG-07 -->
#n Bảng 5.7. MAE kiểm định theo đích học, đơn vị giờ
@7 <!-- BANG-07 -->
!Nguồn BANG-07. Mỗi cột p so sánh với học trực tiếp trong cùng tập sau hiệu chỉnh Holm. Dấu gạch chỉ dòng tham chiếu.
Trên S1, MAE giảm từ 2,451 xuống 1,528 giờ khi thay dự toán bằng dự báo trực tiếp. Mức giảm trung bình là 0,923 giờ, khoảng tin cậy 95% từ 0,697 đến 1,153 giờ. Trên S2, mức giảm là 2,442 giờ, từ 2,036 đến 2,861 giờ. Chênh lệch được tính trước làm tròn. Đây là mức giảm sai số dự báo, không thể quy thành số giờ lao động tiết kiệm. <!-- BANG-07 -->
## Vì sao giữ nhãn giờ trực tiếp?
Với E đã nằm trong đầu vào, cộng lại E sau khi học t − E gần như cho cùng một mô hình tuyến tính. Phép phạt hệ số có thể tạo khác biệt nhỏ. MAE chỉ lệch 0,001 giờ ở cả hai tập. Giá trị p sau hiệu chỉnh là 0,49988 và 0,18641. Chưa đủ bằng chứng để kết luận một cách mã hóa tốt hơn. <!-- BANG-07 -->
Học trực tiếp giữ cùng đơn vị với sức chứa của mỗi người và tránh bước đổi ngược. Đây là lý do thực hành để chọn t. Nếu mục tiêu là kiểm tra dự toán thiên cao hay thấp, phần chênh vẫn hữu ích để phân tích nguyên nhân.
---
## 5.6. Nhãn nào đo đúng cam kết thời hạn?
#n Bảng 5.8. Brier và số việc có nhãn khác với trễ hạn
@8 <!-- BANG-08 -->
!Nguồn BANG-08. FP là việc đúng hạn bị gán trễ. FN là việc trễ bị gán đúng hạn. Hai cột so định nghĩa nhãn, không dùng ngưỡng phân loại của mô hình. Dòng đúng hạn đã đổi chiều cả nhãn lẫn xác suất.
Trên S1, cả vượt dự toán và trễ đều có 40 việc dương. Tuy nhiên, 25 việc vượt dự toán vẫn đúng hạn và 25 việc không vượt lại trễ. Hai quy tắc khác nhau ở 50 trong 192 việc. Trên S2 có 39 trong 192 việc khác nhau. Dùng tỷ lệ dương để chọn nhãn sẽ bỏ qua sự khác biệt này. <!-- BANG-08 -->
Khi học vượt dự toán, Brier tăng 0,134 trên S1 (khoảng tin cậy 95% từ 0,098 đến 0,170) và 0,105 trên S2 (từ 0,070 đến 0,137). Cả hai khoảng đều nằm trên 0. <!-- BANG-08 -->
 Nếu cho phép trễ thêm một ngày, quy tắc bỏ sót 20 trong 40 việc trễ ở S1 và 16 trong 36 việc ở S2. Trên S1, AP tăng từ 0,992 lên 0,998 nhưng Brier xấu đi. <!-- BANG-08 -->
Nếu hợp đồng cho phép gia hạn, sự kiện cần phạt cũng thay đổi. Khi đó cần định nghĩa lại nhãn và chấm lại tất cả mô hình theo cam kết mới. Với hạn gốc, có thể học đúng hạn rồi đảo xác suất. Không có lợi thế riêng do mã hóa lớp trễ bằng số dương.
---
## 5.7. So sánh các cách đặt nhãn trên cùng dữ liệu
%09|Hình 5.7. Sai số theo nhãn trên kỳ kiểm định|13 <!-- HINH-09 -->
!Nguồn BANG-07 và BANG-08. Đọc riêng thang giờ và thang xác suất. Giá trị nhỏ hơn thể hiện dự báo gần kết quả cần đo hơn.
Dùng nguyên dự toán cho sai số lớn nhất trong các cách dự báo giờ đã xét. Với trễ hạn, học đúng hạn rồi đảo xác suất và học trực tiếp cùng đạt Brier 0,017 trên S1 và 0,030 trên S2. <!-- BANG-07 BANG-08 -->
Bằng chứng này hỗ trợ việc chọn đúng sự kiện để học. Chưa có thí nghiệm thay từng nhãn rồi giải lại toàn bộ lịch. Vì thế không thể quy các chênh lệch giữa chiến lược phân công ở phần NC3 cho riêng quyết định chọn nhãn. <!-- BANG-04 -->
---
## 5.8. Khi tăng thời gian huấn luyện
%07|Hình 5.8. Đường học của Ridge theo số tuần|11 <!-- HINH-07 -->
!Nguồn BANG-09. Hai tập dùng thang đứng riêng. Mỗi điểm là một lần huấn luyện lại từ đầu, không phải một vòng lặp của bộ giải.
Trên S1, MAE học giảm từ 1,547 còn 1,428 giờ, trong khi MAE kiểm định chuyển từ 1,538 xuống 1,528 giờ. Trên S2, MAE học giảm từ 3,000 còn 2,546 giờ nhưng MAE kiểm định tăng nhẹ từ 2,494 lên 2,509 giờ. Thêm lịch sử chưa cho thấy lợi ích đều đặn về dự báo giờ. <!-- BANG-09 -->
---
## 5.9. Đường học của mô hình cảnh báo
%08|Hình 5.9. Brier của hồi quy logistic theo số tuần|11 <!-- HINH-08 -->
!Nguồn BANG-09. Mỗi tập giữ nguyên các việc kiểm định qua các lần khớp. Hai biểu đồ dùng chung thang điểm.
Từ 12 đến 36 tuần, Brier kiểm định giảm từ 0,114 xuống 0,017 trên S1 và từ 0,134 xuống 0,030 trên S2. Ở mốc cuối, cả hai tập đều có Brier kiểm định thấp hơn Brier học. Đặc điểm các việc có thể khác giữa hai giai đoạn, nên một kỳ kiểm định thuận lợi chưa bảo đảm kết quả tương tự ở kỳ khác. <!-- BANG-09 -->
Khi có dữ liệu vận hành, cần cố định thời điểm dự báo, ghi lại hạn và dự toán ban đầu, sau đó đánh giá cuốn chiếu qua nhiều giai đoạn. Đây là cách kiểm tra liệu đà giảm sai số có lặp lại vào mùa cao điểm hay không.
---
## 5.10. Bỏ nhóm nào làm sai số tăng?
#n Bảng 5.9. Thay đổi sai số khi bỏ từng nhóm
@10 <!-- BANG-10 -->
!Nguồn BANG-10. Các ô là chênh lệch so với mô hình đủ biến. MAE tính theo giờ. Brier không có đơn vị.
Bỏ dự toán làm MAE tăng 0,448 giờ trên S1 và 0,265 giờ trên S2. Bỏ lịch sử làm tăng tới 1,140 giờ trên S2, nơi bộ sinh cho kinh nghiệm tương tác với cấp bậc. Mức tăng nhỏ hơn nhiều trên S1. Không nên mặc định lịch sử luôn quan trọng nhất. <!-- BANG-10 -->
Bỏ thời gian tới hạn làm Brier tăng 0,1108 và 0,0820 trong khi MAE giảm nhẹ. Bỏ tải và việc tồn cũng làm cảnh báo kém đi ở cả hai tập. Ngược lại, bỏ cả nhóm bối cảnh làm Brier giảm nhẹ. Vì vậy cần đánh giá bộ biến riêng cho từng mục tiêu. <!-- BANG-10 -->
---
## 5.10.1. Độ ổn định của kết quả
%10|Hình 5.10. Chênh lệch sai số khi bỏ nhóm|12 <!-- HINH-10 -->
Giá trị p nhỏ nhất sau hiệu chỉnh Holm là 0,21875. Với 8 tuần, ngay cả khi chênh lệch luôn cùng chiều, kiểm định đổi dấu hai phía vẫn không thể đạt ngưỡng đầu tiên của Holm ở mức năm phần trăm cho 28 phép so sánh. Kết quả dùng để đặt giả thuyết. Chưa đủ bằng chứng để khẳng định từng nhóm có tác dụng hoặc vô ích. <!-- BANG-12 -->
Các phép bỏ từng cột trong nguon_mo/kiem_tra_bien cho thấy số việc con bổ sung ít thông tin về giờ khi đã có độ khó và dự toán. Nếu việc thu thập tốn công, nên thử bỏ số việc con trước và theo dõi sai số trên kỳ mới.
---
## 5.11. Đối chứng từ nguồn công khai
#n Bảng 5.10. Sai số trong từng nguồn độc lập
@11 <!-- BANG-11 -->
!Nguồn BANG-11. Giá trị thấp hơn tốt hơn trong cùng nguồn. SiP đo giờ công. UCI đo xác suất chưa đóng phiếu sau bảy ngày.
Trên SiP, thêm dự toán vào mô hình biết loại việc giảm MAE từ 6,757 xuống 4,981 giờ. Dự toán gốc đạt 4,908 giờ. Thêm mã dự án cho sai số thấp nhất ở mẫu này, nhưng khoảng ước lượng cho chênh lệch so với mô hình hai nhóm bao gồm cả số không. <!-- BANG-11 -->
---
## 5.11.1. Khi nào kết luận thay đổi?
SiP [23] không ghi giờ cụ thể trong ngày dự toán. Khi chấp nhận cả các việc bắt đầu cùng ngày dự toán, hướng thay đổi sai số khi thêm loại việc vào mô hình dự toán đảo chiều. Việc lọc theo thời điểm ảnh hưởng đến kết luận. Chi tiết nằm trong hai cấu hình ở cong_suc/doi_chieu.csv.
Trên UCI [24], bỏ loại dịch vụ làm Brier tăng từ 0,245127 lên 0,272589. Bỏ ưu tiên gần như không đổi kết quả. Tần suất của tuần gần nhất đã đủ nhãn đạt 0,213101, tốt hơn mô hình dùng toàn bộ lịch sử. Tần suất này gán cùng xác suất cho mọi phiếu trong tuần nên không phân biệt được hai phiếu cùng tuần. <!-- BANG-11 -->
Lượng phiếu đến đo áp lực chung của hệ thống. Không thể dùng kết quả này để ước lượng tác động của việc giao thêm hồ sơ cho một kiểm toán viên.
## 5.12. Ý định trì hoãn trên OSF
Trong Study 2 [25], lấy trung bình ba câu trả lời về trì hoãn của 451 người. Nhóm được nhắc cân nhắc thời lượng có 226 người, trung bình 3,540 điểm. Nhóm đối chứng có 225 người, trung bình 4,141 điểm. Chênh lệch là −0,601 điểm, khoảng tin cậy 95% từ −0,967 đến −0,235, p = 0,00135 theo kiểm định Welch hai phía. <!-- BANG-12 -->
Phân tích này gộp các loại nhiệm vụ. Mã gốc xét cả tương tác với loại nhiệm vụ. Kết quả gợi ý thử hiển thị dự toán khi giao việc. Người tham gia tự báo cáo ý định nên không thể quy đổi điểm thành giờ tiết kiệm hoặc xác suất trễ hạn.
