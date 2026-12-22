# 4.x. Nghiên cứu mở rộng về phân công nhân sự tối ưu dựa trên dự báo
## 1. Bài toán đặt ra
Ở bước P2 Lập kế hoạch & phân công, một người có thể đứng đầu danh sách cho nhiều hồ sơ nhưng chỉ đủ giờ cho một hồ sơ. PCTU dự báo giờ và nguy cơ trễ của từng cặp đủ điều kiện rồi chọn phương án chung cho cả đợt.
## 2. Nguồn dữ liệu và hai nhãn
Chương trình src_nc/tap_S.py dùng hạt ngẫu nhiên 42 để sinh S1 và S2 trong du_lieu/tap_S. S1 dùng tác động cộng, S2 thêm tương tác và nhiễu phụ thuộc độ khó. Chưa sử dụng hồ sơ vận hành SmartBee. Mỗi dòng học ghi nhận người được giao và kết quả của họ. <!-- TAP-S -->
Giờ thực hiện t lấy từ hours. Nhãn y bằng một khi ngày hoàn thành end sau hạn due, bằng không nếu đúng hoặc trước hạn. Khi dự báo chỉ dùng dữ liệu đã biết lúc giao, gồm dự toán E, tải tồn L và số ngày còn lại d.
=D = ceil((t + L) / 8),   y = 1 khi D > d.                  (1)
#n Bảng 1. Hai việc mô phỏng có kết luận trái nhau
@ex <!-- TAP-S -->
!Nguồn du_lieu/tap_S/S1.csv, tuần 37. E, t và L tính bằng giờ. D và d tính bằng ngày. Mô phỏng chia tổng giờ cho tám và làm tròn lên.
Việc đầu vượt dự toán nhưng vẫn kịp hạn. Việc sau tốn ít giờ hơn dự toán song trễ do tồn việc. Giờ thực hiện đo lượng thời gian cần dành cho người nhận. Trễ hạn đo khả năng giữ cam kết. Vượt dự toán phù hợp cho cảnh báo chi phí.
---
## 3. Bằng chứng lựa chọn nhãn
EXP-13 và EXP-14 giữ nguyên đầu vào và chấm trên cùng 192 việc kiểm định của mỗi tập. Ridge lần lượt học giờ, chênh lệch so với dự toán, tỷ số và loga. Mọi kết quả đều đổi về giờ trước khi tính sai số tuyệt đối trung bình MAE. <!-- BANG-07 -->
#n Bảng 2. MAE kiểm định theo đích huấn luyện (giờ)
@7 <!-- BANG-07 -->
!Nguồn BANG-07. Giá trị p từ Wilcoxon ghép cặp sau hiệu chỉnh Holm so với học giờ trực tiếp. Ký hiệu — chỉ phương án làm mốc.
Học giờ trực tiếp giảm MAE so với giữ dự toán lần lượt 0,923 giờ trên S1 và 2,442 giờ trên S2. So với học phần chênh, MAE chỉ lệch 0,001 giờ trên mỗi tập. Chênh lệch được tính trước khi làm tròn. Chọn t vì dùng được ngay cho giới hạn giờ, chưa đủ bằng chứng t tốt hơn phần chênh. <!-- BANG-07 -->
Với xác suất dự báo p, Brier là trung bình của (p − y)². Nếu q là xác suất trễ thật, kỳ vọng của sai số bình phương bằng (p − q)² + q(1 − q), nhỏ nhất khi p = q.
Học đúng hạn rồi đảo xác suất cho Brier tương đương học trễ. Đổi sang vượt dự toán làm sai nhãn thời hạn ở 50 việc trên S1 và 39 việc trên S2. Brier tăng lần lượt 0,134 và 0,105. <!-- BANG-08 -->
!Xem Gneiting và Raftery (2007) và mục 4.10–4.11, bảng 5.7–5.8 trong báo cáo PCTU.
---
## 3.1. Kết quả khi tăng số tuần huấn luyện
%07|Hình 1. Sai số giờ công trên tập học và kiểm định|9 <!-- HINH-07 -->
%08|Hình 2. Điểm Brier trên tập học và kiểm định|9 <!-- HINH-08 -->
!Nguồn BANG-09. Mỗi điểm là một lần huấn luyện lại trên lịch sử dài dần, giữ cố định kỳ kiểm định. Brier giảm ở cả hai tập giữa hai mốc đầu và cuối. MAE kiểm định chỉ thay đổi nhẹ.
!EXP-13 và EXP-14 dùng Ridge và hồi quy logistic để đối chiếu nhãn. NC3 sử dụng hai rừng ngẫu nhiên riêng khi lập phương án phân công.
---
## 4. Mô hình quyết định theo đợt
Ký hiệu i là công việc, j là người thực hiện, hᵢⱼ là giờ công dự báo, pᵢⱼ là xác suất trễ và Cⱼ là giờ còn trống. Chỉ tạo cặp khi người nhận thuộc dự án, đạt ngưỡng kỹ năng với việc khó nhất, còn giờ và đủ khả năng nhận riêng công việc đó.
Theo cách lập bài toán phân công có giới hạn tài nguyên của Google OR-Tools (Assignment with Task Sizes), biến nhị phân xᵢⱼ biểu diễn giao việc i cho người j. Biến nhị phân uᵢ biểu diễn việc phải để lại. Biến z không âm là cận trên tỷ lệ sử dụng thời gian lớn nhất. Mỗi tổng lấy trên các cặp hợp lệ tương ứng.
=∑ⱼ xᵢⱼ + uᵢ = 1.                                                  (2)
=∑ᵢ hᵢⱼ xᵢⱼ ≤ Cⱼ .                                                   (3)
=∑ᵢ hᵢⱼ xᵢⱼ ≤ z Cⱼ .                                                (4)
Điều kiện đầu ngăn giao trùng. Hai điều kiện sau giữ tổng thời lượng dự báo dưới giới hạn và xác định mức tải bị phạt. Hàm mục tiêu tính bằng giờ tương đương là
=Min F = ∑ᵢⱼ (hᵢⱼ + λ H pᵢⱼ) xᵢⱼ + μ z + P ∑ᵢ uᵢ .         (5)
H quy đổi một lần trễ sang giờ. λ đặt mức ưu tiên tránh trễ. μ phạt tập trung tải, còn P phạt việc để lại. Thí nghiệm cơ sở dùng H bằng 8, λ bằng 1, μ bằng 10 và P bằng 10.000. Đây là trọng số giả định. Việc chưa giao cần người quản lý can thiệp. Tải theo giờ thực hiện có thể vượt mức dự báo.
Chi phí trễ của một việc bằng λH nếu trễ và bằng không nếu đúng hạn. Nhân từng chi phí với xác suất xảy ra rồi cộng lại được λHpᵢⱼ. Vì vậy (5) cần xác suất trễ hạn. Thay bằng xác suất vượt dự toán sẽ định giá một rủi ro khác.
---
## 5. Kết quả mô phỏng theo đợt
S2 chọn người có tải thấp nhất, S3 xếp hạng tuần tự và S4 dùng PCTU. S5 biết trước kết quả mô phỏng nhưng giữ cùng giới hạn giờ dự báo. Chỉ sau khi chốt phương án, bộ chấm mới tra kết quả từng cặp.
#n Bảng 3. Kết quả trung bình mỗi đợt theo chiến lược
@4s <!-- BANG-04 -->
!Nguồn BANG-04. Cột tập chỉ cơ chế mô phỏng. Mã chỉ chiến lược. Giờ là tổng thời lượng, trễ và còn lại tính bằng việc, quá tải tính bằng người. Gap là chênh lệch chi phí so với S5.
So với S3, PCTU giảm trung bình 17,8 giờ mỗi đợt trên tập S1 và 47,5 giờ trên tập S2. Khoảng tin cậy lần lượt từ 13,3 đến 22,3 giờ và từ 39,5 đến 55,6 giờ. Số việc trễ giảm trung bình 1,131 và 0,915 mỗi đợt. So với người có tải thấp nhất, PCTU lại có thêm 0,385 người quá tải trên tập S1. <!-- BANG-04 -->
Các tuần được so theo cặp. Tồn đọng của tuần sau vẫn lấy từ lịch sử mô phỏng ban đầu. Mức giảm theo đợt chưa cho phép suy ra mức tiết kiệm cả năm.
Để kiểm chứng tại doanh nghiệp, cần lưu đúng phiên bản dự toán, hạn và tải lúc giao. Trước khi duyệt, trưởng nhóm kiểm tra tính độc lập, xung đột khách hàng, lịch nghỉ và chất lượng soát xét.
---
## 6. Gợi ý trình bày và trả lời hội đồng
## Slide 1 · Tối ưu ở bước nào?
Tại P2, dự báo giờ và nguy cơ trễ cho từng cặp đủ điều kiện. Chọn đồng thời người nhận cho toàn đợt theo giới hạn giờ, phạt tập trung tải và việc chưa giao. Trưởng nhóm duyệt phương án.
## Slide 2 · Bằng chứng mô phỏng
So với xếp hạng tuần tự, mức giảm trung bình là 17,8 và 47,5 giờ mỗi đợt. PCTU vẫn có thể làm tăng quá tải so với cân bằng tải. Chưa có kết quả vận hành. <!-- BANG-04 -->
## Hội đồng hỏi “Tại sao dùng hai nhãn này?”
Giờ thực hiện cho biết người nhận còn đủ thời gian hay không. Trễ hạn phản ánh nguy cơ vi phạm cam kết. Một việc có thể làm ít giờ hơn dự toán mà vẫn trễ do tồn việc. Hai nhãn phục vụ hai phần riêng trong quyết định giao việc.
## Hội đồng hỏi “Tối ưu nhân sự thể hiện ở đâu?”
Thưa hội đồng, biến quyết định là giao từng việc cho ai. Nếu chỉ một người đủ chuyên môn cho hồ sơ khó, mô hình có thể dành giờ của họ cho hồ sơ đó và giao việc khác cho người kế tiếp. Hàm mục tiêu và giới hạn thời gian quyết định cách ghép cho cả đợt. Người quản lý phê duyệt sau khi xem rủi ro và việc còn lại.
---
## Hội đồng hỏi “Vì sao chọn các đặc trưng này?”
Dự toán phản ánh quy mô. Độ khó và số việc con phân biệt công việc cần xét đoán sâu với công việc nhiều bước. Cấp bậc, chuyên môn và lịch sử giúp phân biệt người nhận. Số ngày tới hạn và tải tồn cho biết còn đủ thời gian hay không. Chỉ sử dụng thông tin đã có khi giao.
Khi bỏ dự toán, sai số giờ tăng 0,448 và 0,265 giờ trên hai kịch bản. Bỏ ngày tới hạn làm Brier tăng 0,1108 và 0,0820 nhưng dự báo giờ không kém đi. Nhóm khối, loại việc và giai đoạn chưa có lợi ích ổn định. Sau hiệu chỉnh Holm, chưa nhóm nào đạt ý nghĩa thống kê. <!-- BANG-10 -->
## Hội đồng hỏi “Có dùng dữ liệu bên ngoài không?”
SiP cho thấy thêm dự toán vào mô hình biết loại việc giúp giảm sai số từ 6,757 xuống 4,981 giờ. Dự toán gốc đạt 4,908 giờ. UCI cho thấy loại dịch vụ giúp dự báo chậm đóng phiếu, còn bỏ ưu tiên ít làm thay đổi kết quả. <!-- BANG-11 -->
Open Science Framework cung cấp thí nghiệm của Chun và cộng sự về thời lượng và ý định trì hoãn. Nhóm được nhắc cân nhắc thời lượng có chênh lệch −0,601 điểm so với đối chứng. UCI Audit Data thiếu giờ công và hạn giao nên bị loại. Các nguồn khác nhau về đơn vị đo, không ghép thành hồ sơ kiểm toán. <!-- BANG-12 -->
!Xem mục 4.12–4.14 và 5.10–5.12 của báo cáo chính. Nguồn gồm Jones và Cullum (2019), Amaral và cộng sự (2018), Chun và cộng sự (2024), Hooda (2018).
