# Kết luận nghiên cứu v4 • Chưa chốt

Phân tích 20 thế giới mỗi kịch bản, 26 đợt đánh giá mỗi thế giới. Đơn vị độc lập là thế giới. BANG-16 hiệu chỉnh Holm cho 60 so sánh chính và yêu cầu ít nhất 18/20 thế giới cùng chiều để kết luận có cơ sở. Bảng mô tả kết quả chính sau 60 giây mỗi bài. Tái lập còn chênh lệch, xem KC-V4-23. Không suy rộng sang dự án thực tế.

## NC1 • Dự báo công sức

Giữ kết luận v3 trong A và B, thu hẹp phạm vi khi xét C. So với dự toán, P50 giảm sai số tuyệt đối trung bình lần lượt 0,703 và 1,729 giờ. Ở C, sai số tăng 0,119 giờ với CI 95% từ 0,043 tới 0,201. R² ngoài mẫu tương ứng 0,776, 0,622 và 0,025 (BANG-15). Trên SiP, Ridge kém dự toán khi lọc nghiêm (5,047 so với 4,908 giờ) và tốt hơn khi cho phép cùng ngày (3,988 so với 4,349 giờ). Không kết luận chiều chung từ SiP.

## NC2 • Dự báo trễ

Giữ sự thận trọng của v3. Bổ sung đối chứng dự toán cộng tải theo số ngày. Quy tắc đạt độ chính xác 94,0%, 89,5% và 79,1% ở A, B, C. Brier của mô hình trừ quy tắc bằng +0,0114, −0,0238 và −0,0484. Brier thấp hơn là tốt hơn. Như vậy mô hình cải thiện Brier ở B và C, đồng thời kém quy tắc ở A (BANG-19). Chưa thể khẳng định mô hình tốt hơn đồng đều trên các thước đo.

## NC3 • Phân công

Giữ kết luận so với CL3 trong A và B cho giờ và trễ. CL4 giảm 13,49 và 31,22 giờ mỗi đợt, giảm 0,806 và 0,708 việc trễ, cùng chiều 20/20 ở cả hai kịch bản. Ở C, chênh −13,51 giờ và +0,196 việc trễ đều không có cơ sở sau hiệu chỉnh. So với CL8+, mức giảm giờ trung bình chỉ 0,52, 0,25 và 2,59 giờ ở A, B và C, cùng chiều 12, 10 và 11 trên 20. Cả ba khoảng hiệu chỉnh đều chứa 0. Thang phân rã BANG-16 cho thấy chưa thể quy toàn bộ lợi ích so với CL3 cho MILP.

BANG-18 cho thấy điểm giờ cộng 8 lần số trễ của CL4 dùng P50 cao hơn CL5a trung bình 34,91, 40,53 và 269,00. Với CL5b, khoảng cách là 36,55, 45,09 và 281,71. Cần đọc cùng số bỏ việc. Ở C, CL5b bỏ 0,079 việc mỗi đợt so với 0,004 của CL4. CL5b dùng công suất thật và miền khác, không bảo đảm là cận dưới của điểm hẹp.

## NC4 • Khả năng áp dụng

Giữ giới hạn bằng chứng mô phỏng của v3. So với CL3, giảm số người quá tải có cơ sở ở B, chỉ gợi ý ở A và không có cơ sở ở C. Giảm số việc chưa giao chỉ gợi ý ở A và C, không có cơ sở ở B. Với 35 trường hợp hết giờ và 11 sai lệch mục tiêu (BANG-17), chưa thể khẳng định mọi nghiệm tối ưu hoặc mọi số liệu tái lập đến sáu chữ số. Chưa dùng các kết luận này để thay đổi kịch bản video.

## NC5 • Nhân sự mới

Trong mô phỏng, với giả định ρ = 1,2 chỉ áp dụng cho T2 và nhóm tương đương = cùng khối, cùng cấp, kinh nghiệm ≤ 5 trước khi nới tiêu chí, T1 cho thấy CL8+ dùng KL4 giảm tỷ lệ bỏ rơi so với KL0 ở A, B, C (Có cơ sở, BANG-27). Ở C, giờ vượt giảm trung bình 4,330 và điểm đội giảm 3,781 nhưng cả hai đều mang nhãn Không có cơ sở. T1 che lịch sử nên không đo được thời gian hòa nhập.

Trong mô phỏng, với giả định ρ = 1,2 và nhóm tương đương = cùng khối, cùng cấp, kinh nghiệm ≤ 5 trước khi nới tiêu chí, T2 ở C-NM cho thấy cả 40 người dưới CL8+ và KL4 đều từng đạt ngưỡng sai số, trung vị 5 việc so với 6 ở KL0 (Mô tả, BANG-28). Tỷ lệ bỏ rơi giảm từ 35,67% xuống 30,58%, nhưng hiệu chỉnh Holm cho p = 0,2100 và chỉ 12/20 thế giới cùng dấu (Không có cơ sở, BANG-27). Giờ vượt giảm 0,595 và điểm đội tăng 0,953 cũng đều Không có cơ sở. Số việc chưa giao tăng từ 19,546 lên 19,802, giờ vượt tối đa của người cũ tăng từ 66,539 lên 67,070 (Mô tả). Chưa đủ bằng chứng để đổi chính sách.
