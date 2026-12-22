# S1 và S2 · Giả lập độc lập

Không có mẫu T hợp lệ. Toàn bộ thông số là giả định để khảo sát phương pháp, chưa hiệu chỉnh theo doanh nghiệp. Dùng cùng chuỗi NumPy default_rng(42) cho hai cơ chế để giữ chung bối cảnh. Mỗi tuần có 24 việc, 12 người, 52 thứ Hai từ 06/01/2025. Mỗi người j từ 0 đến 11 thuộc khối j mod 3, cấp l = 1 + j mod 4, tham gia hai dự án khác j mod 3. Nghỉ 0, 8, 16 giờ với xác suất 80%, 15%, 5%. Tồn độc lập mỗi tuần 0–3 việc nhân 2–4 giờ thành L, C = 40 − nghỉ − L. Tồn là ảnh chụp giả định, không mô phỏng hàng đợi liên tuần.

Loại k từ 0–3, độ khó c từ 1–4, số việc con s và hạn d từ 1–5 ngày, dự án 0–2 đều rút đều độc lập. Pha luân phiên 1–3. Ước lượng E = (2 + 2,8c + 0,65s) exp(0,2Z). Kỹ năng m bằng 1 nếu j mod 4 = k, nếu khác thì 0,5 khi j+k chia hết cho 3, còn lại 0,75. Việc c=4 đòi m ≥ 0,75. Giao lịch sử ngẫu nhiên đều trong nhóm hợp lệ. u = min(20, số việc cùng loại đã xong trước lúc giao)/20.

- S1 có a = 0,76E + 0,95c + 3(1−m) + 0,14L − 0,7l − 1,2u và σ = 0,18.
- S2 cộng thêm 0,55c²(1−m) + 0,28L I(c>2) − 1,5ul vào a, σ = 0,09 + 0,065c.
- Giờ h = max(0,5, a) exp[σ(0,6Z_việc + 0,8Z_cặp)]. Các Z chuẩn tắc độc lập, riêng Z_việc dùng chung trong một việc. Trễ khi ceil((h+L)/8) > d. Xác suất có điều kiện bằng 1 nếu 8d ≤ L, còn lại bằng 1−Φ(log((8d−L)/max(0,5,a))/σ). Không tính tương tác xếp lịch giữa các việc mới.

NC1–2 chia tuần 1–36, 37–44, 45–52 để tránh cắt ngang tuần. NC3 dùng riêng tuần 1–26 làm lịch sử ban đầu, cập nhật theo dữ liệu quan sát trước mỗi tuần 27–52. Không huấn luyện bằng nhãn phản thực. Năm seed mô hình dùng lại một thế giới mô phỏng, không phải năm doanh nghiệp.
