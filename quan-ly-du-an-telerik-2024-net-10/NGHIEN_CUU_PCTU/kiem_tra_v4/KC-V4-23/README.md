# KC-V4-23 • Chưa chốt

EXP-22 tại b03a2e4. python -m kiem_chung.audit_22 kiem_chung/_tam/v4r22 so sánh 182 tệp dữ liệu từ bản chạy độc lập. Chạy ở mốc khóa đầu tiên vì SHA kế hoạch đã thay đổi sau khi bổ sung phụ lục. Kết quả thế giới và ghi nhận lọc nằm trong KC-V4-22. Kiểm đặc trưng theo test_v4 và lịch sử ghi nhận trong dữ liệu, đối chiếu nhãn, lọc, mã việc, giới hạn và truy vết bằng audit_22.validate. BANG-15 và BANG-19 kiểm ngược tại 773df29.

EXP-23. Trên bản sao sạch với môi trường ảo, python -m src_nc.v4_run --out ../v4r23 --workers 6 tại 1c0b909, giữ bốn thế giới khi CBC treo, tiếp tục 62198a4 sau ký, gặp lỗi mục tiêu và tiếp tục 4 luồng xử lý thế giới tại ed2cdfe. Với 4b97b83, python -m pytest -q tests đạt 24/24, log chạy chi tiết tại data/pytest.txt. Tại 62198a4 test_lock lỗi vì mã kiểm còn giữ băm cũ. Kiểm 30 bài CBC chênh tuyệt đối tối đa dưới 0,000001. Xem BANG-17.

python -m kiem_chung.audit_23 tính lại từng phân công với điều kiện hợp lệ, năng lực, tải, giờ thức tế, nhãn, mục tiêu và cận phạt. 17160 lịch khả thi. counterexamples.csv rỗng chỉ trên miền đã xét. Đọc regret.csv cùng điểm hẹp và số bỏ, không khẳng định cận phổ quát. BANG-16 đến 18 kiểm ngược bằng src_nc.v4_reverse.verify_schedule. Dữ liệu gốc giữ đầy đủ tại EXP-23, 35 bài hết giờ, 11 sai lệch mục tiêu. diff.csv liệt kê 284 mục khác ngoài thời gian khi chạy lại, gồm 98 phân công. changed.csv có 14 lịch CL4 dự toán đổi giờ. Không đạt tái lập. P1 chưa thực hiện.

EXP-24. python -m src_nc.v4_retry thuc_nghiem/EXP-22 ../v4r23 ../../../thuc_nghiem/EXP-23 ../retry23 từ thư mục bản sao. So sánh hai retry.csv bỏ seconds bằng pandas.testing.assert_frame_equal, atol=1e-6 và rtol=0 đạt 57/57. Giới hạn 100 nút, còn 46 limit và 11 mismatch. Phụ lục không thay thế EXP-23.
