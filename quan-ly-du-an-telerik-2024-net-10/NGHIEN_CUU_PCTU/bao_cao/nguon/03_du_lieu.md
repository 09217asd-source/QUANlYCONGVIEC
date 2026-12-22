# Chương 3. Dữ liệu nghiên cứu
## 3.1. Tập vận hành T
Nguồn dự kiến là bảng DUAN_QUANLYCONGVIEC, chỉ lấy việc hoàn thành còn hiệu lực. Cấu hình tài khoản chưa đáp ứng yêu cầu chỉ đọc nên quy trình ngừng trước khi kết nối. Số hồ sơ, thời gian quan sát và tỷ lệ thiếu chưa xác định.
Mỗi nhóm mã việc, người và dự án dự kiến được thay bằng khóa ngẫu nhiên trong bộ nhớ, không lưu đối chiếu. Loại các dòng thiếu khóa, trùng việc, thiếu mốc thời gian hoặc có ngày kết thúc hay hạn trước thời điểm bắt đầu. Loại ước lượng không dương và giờ thực thiếu, không dương hoặc vượt ngưỡng cấu hình.
Cần đối chiếu NgayTao với lúc giao, GioCongDuKien với phiên bản ước lượng đầu tiên và NguoiThucHienId với người nhận ban đầu. SoGioThucTe là nhãn giờ công. Nhãn trễ so sánh NgayHoanThanh với DuKienDenNgay, theo cùng múi giờ và cùng quy ước về ngày. Đây là ánh xạ dự kiến trong du_lieu/TU_DIEN_DU_LIEU.md. Thay đổi hạn sau khi giao có thể che mất trường hợp trễ.
## 3.2. Đạo đức dữ liệu
Bản xuất không cần tên, văn bản công việc hay hồ sơ khách hàng. Phân tích chỉ công bố kết quả gộp. Khi cần thử nghiệm vận hành phải giới hạn người xem và tránh ghép lại các nhóm nhỏ để nhận diện cá nhân.
---
## 3.3. Hai cơ chế sinh dữ liệu
Mỗi tuần mô phỏng có 24 việc và 12 nhân sự. Chương trình src_nc/tap_S.py dùng hạt ngẫu nhiên 42 để sinh lịch sử giao việc trong du_lieu/tap_S/S1.csv và S2.csv. Mỗi dòng ghi một việc và người thực hiện được chọn ngẫu nhiên đều trong nhóm đủ điều kiện. Tệp riêng ghi kết quả của các ứng viên khác để chấm phương án phân công. <!-- BANG-01 TAP-S -->
S1 tính phần cơ sở từ dự toán, độ khó, mức phù hợp, tải, cấp bậc và kinh nghiệm. S2 thêm tương tác giữa độ khó và chuyên môn, giữa tải và độ khó, giữa kinh nghiệm và cấp bậc. Cả hai đều nhân với nhiễu loga chuẩn. Độ nhiễu của S1 cố định, còn của S2 tăng theo độ khó. Hai tập dùng chung bối cảnh giả lập nên không thể coi là hai mẫu doanh nghiệp độc lập.
#n Bảng 3.1. Số việc theo kỳ và tỷ lệ trễ ở kỳ kiểm tra
@1
!Nguồn BANG-01. S1 và S2 là hai kịch bản giả lập.
Dữ liệu dự báo được chia nguyên tuần theo thời gian. Tại ranh giới, công việc có thời điểm hoàn thành từ ngày bắt đầu kỳ sau trở đi bị loại khỏi kỳ trước. Một việc của S2 kết thúc đúng ranh giới đầu kỳ kiểm định. Sau khi loại việc này, tập huấn luyện còn 863 việc. Mỗi tập kiểm tra giữ 192 việc. <!-- BANG-01 -->
---
## 3.4. Từ một dòng dữ liệu đến hai nhãn
Khi giao việc, người quản lý biết dự toán E, tải tồn L (giờ) và thời gian còn lại d (ngày). Sau khi việc kết thúc, cột hours mới cho biết số giờ thực hiện t, còn end và due cho biết ngày hoàn thành và hạn. Hai nhãn dùng để học là t và biến chỉ báo y. Các cột hours, end và late của việc đang dự báo đều bị loại khỏi đầu vào.
=y = 1 nếu end > due, ngược lại y = 0.                    (3.1)
Trong bộ sinh, một ngày có 8 giờ làm việc. Số ngày xử lý D bằng tổng giờ công và tải tồn chia cho 8, làm tròn lên. Việc hoàn thành đúng ngày đến hạn được tính là đúng hạn. Đây là quy ước của mô phỏng. <!-- TAP-S -->
=D = ceil((t + L) / 8),     y = 1 khi D > d.               (3.2)
#n Bảng 3.2. Hai việc cho kết luận trái nhau nếu đổi nhãn
@ex <!-- TAP-S -->
!Nguồn du_lieu/tap_S/S1.csv, tuần 37. E, t và L tính bằng giờ. D và d tính bằng ngày. Mã việc là khóa tra cứu trong tệp.
Việc J37_08 tốn 12,421 giờ so với dự toán 10,55 giờ. Cộng 4 giờ tồn rồi chia cho 8 và làm tròn lên được 3 ngày. Hạn cho phép 5 ngày nên việc vẫn đúng hạn. <!-- TAP-S -->
Việc J37_12 chỉ tốn 10,564 giờ so với dự toán 13,67 giờ. Cộng 8 giờ tồn thì cần 3 ngày, trong khi hạn chỉ cho phép 2 ngày. Việc trễ dù không vượt dự toán. <!-- TAP-S -->
Hai việc cho thấy vai trò riêng của từng nhãn. Số giờ giúp kiểm tra người nhận còn đủ thời gian hay không. Biến trễ đo việc giữ cam kết với khách hàng. Vượt dự toán phù hợp khi cần cảnh báo chi phí.
---
## 3.5. Mỗi nguồn trả lời được câu hỏi nào?
Không có khóa chung để nối người, hồ sơ hoặc dự án giữa các kho. Nghiên cứu phân tích riêng từng nguồn, đối chiếu hướng thay đổi của sai số trong cùng bài toán. Không cộng số mẫu hoặc dùng các nguồn này để huấn luyện bộ phân công kiểm toán.
## Dự toán có giá trị trước khi làm việc không?
SiP [23] ghi tổng giờ lao động theo việc phần mềm. Gộp theo mã việc, giữ việc đã xong có ngày dự toán trước ngày bắt đầu. Theo mốc thời gian ở Phụ lục F, dùng 358 việc đã xong trước mốc để học và 279 việc dự toán từ mốc đó để kiểm tra. Loại việc vắt qua ranh giới. Điều kiện về ngày giúp hạn chế nhìn trước kết quả nhưng loại nhiều việc ngắn. Không có lịch sử sửa dự toán. <!-- BANG-12 -->
## Có thể dự báo chậm đóng phiếu từ khi tiếp nhận?
UCI 498 [24] ghi nhiều sự kiện cho mỗi phiếu. Lấy lần khởi tạo, dự báo liệu sau bảy ngày phiếu vẫn chưa đóng lần đầu. Mỗi tuần học lại từ các phiếu đã qua đủ thời gian quan sát. Đánh giá 9.657 phiếu trong 6 tuần liên tiếp. Ngưỡng này do nhóm chọn, không thể suy ra vi phạm hạn hợp đồng. <!-- BANG-12 -->
## Nguồn gần chủ đề có đủ nhãn không?
Open Science Framework (OSF) [25] cho phép khảo sát ý định trì hoãn khi người làm cân nhắc thời lượng. UCI Audit Data 475 [26] gần nghiệp vụ hơn nhưng hai bảng, mỗi bảng 776 dòng, mô tả rủi ro của đơn vị được kiểm toán. Thiếu giờ công và chuỗi ngày giao, hạn, hoàn thành. Không dùng điểm rủi ro thay nhãn trễ, cũng không cộng hai bảng thành các quan sát độc lập. <!-- BANG-12 -->
