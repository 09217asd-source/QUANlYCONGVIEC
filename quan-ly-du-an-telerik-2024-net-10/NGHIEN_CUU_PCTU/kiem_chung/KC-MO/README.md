# KC-MO · Đối chiếu nghiên cứu bổ sung

**CHỐT ngày 19/12/2026.** Mười tệp số liệu tái lập khớp từng byte với bản đã bàn giao. Dấu SHA-256, thư viện và thời điểm chạy lưu trong `tai_lap.json`. Mã nền 3d35ea7a cùng các tệp nguồn mới có dấu kiểm riêng. Đây là tái lập bằng mã nguồn bàn giao và kiểm tra bổ sung độc lập ở các bước dưới đây. Không dùng dữ liệu vận hành SmartBee.

## Cách chạy

Từ NGHIEN_CUU_PCTU trên Python 3.11.9, cài các gói của requirements.txt và requests 2.34.2. Cần tải được hai tệp SiP, hai tệp OSF và tệp UCI Audit Data. Đặt tệp gốc uci498.zip tại nguon_mo/quy_trinh theo README của nguồn nếu chưa có. Cần có các đầu vào và kết quả đã bàn giao trong nguon_mo, src_nc, du_lieu/tap_S và thuc_nghiem/EXP-13, EXP-14.

```powershell
py -3.11 -B kiem_chung/KC-MO/tai_lap.py
```

Mã ghi kết quả trung gian vào thư mục tạm và làm mới ba tệp hiển thị, một hình cùng biên bản JSON sau khi đối chiếu đạt. Mã dừng khi khác nội dung ngoài dấu xuống dòng. Biên bản ghi cả dấu kiểm của hai bản. Không lưu bản ghi cá nhân từ OSF.

## Nội dung kiểm tra

- **BANG-10 và HINH-10.** Chạy lại các mô hình trên S1 và S2. Đối chiếu dữ liệu nguồn theo mã việc, mốc tuần, ngày kết thúc và hạn hoàn thành. Mỗi tập có 192 việc kiểm định ở tuần 37–44. Số việc đủ điều kiện học là 864 trên S1 và 863 trên S2. So khớp 8.448 dự báo, 704 điểm theo tuần và 88 chỉ số. Tính riêng lại MAE và Brier từ dự báo và nhãn. Chênh lệch được tính bằng sai số khi bỏ nhóm trừ sai số đầy đủ. Hình được vẽ kiểm tra riêng trong thư mục tạm bằng hàm draw của kiem.py, cho PNG giống từng byte. Khoảng bootstrap theo cặp tuần có 1.000 lần lấy mẫu. Giá trị p nhỏ nhất sau hiệu chỉnh Holm là 0,21875 trên 28 phép kiểm. Kết quả thăm dò, chưa chứng minh bộ biến tối ưu.
- **BANG-11, SiP.** Tải lại dữ liệu bằng sip.py và kiểm tra dấu nguồn. So sánh ba tệp, tính lại chênh MAE từ từng cặp phương án. Giữ điều kiện dự toán trước ngày bắt đầu, 358 việc học và 279 việc kiểm tra. Chỉ tiêu là tổng giờ công theo việc, không suy ra độ trễ.
- **BANG-11, UCI 498.** Chạy lại từ tệp gốc có SHA-256 theo mã kiểm tra. So sánh ba tệp, tính trung bình Brier theo số phiếu từng tuần và kiểm lại hai mốc tần suất từ số lượng nhãn. Đánh giá 9.657 phiếu trong sáu tuần, 2.934 chưa đóng sau bảy ngày. Mốc bảy ngày do nhóm đặt. Mốc tuần đủ nhãn gần nhất được bổ sung sau khi xem kết quả.
- **BANG-12, nguồn số cho phần văn bản.** Chạy doi_chieu.py với --out trỏ tới thư mục tạm, so khớp tong_hop.json. Tải lại độc lập hai nguồn CSV và ZIP, kiểm tra dấu tệp. Đọc từng dòng bằng csv của Python. Tính lại điểm từ ba câu trả lời, cỡ mẫu, trung bình, độ lệch chuẩn, trung bình từng loại việc và khoảng tin cậy Welch bằng sai số chuẩn cùng bậc tự do Satterthwaite. So kết quả với bản dùng scipy.stats. UCI 475 có 776 hàng trong mỗi tệp, đã kiểm từng tiêu đề cột và số dòng. Không cộng hai tệp thành hai mẫu độc lập.

Những kết luận về hiệu quả phân công cần được kiểm chứng riêng trên dữ liệu có thời điểm giao, dự toán sẵn có, người thực hiện và hạn cam kết. Nguồn, giấy phép và mô tả cách lọc nằm trong các thư mục thành phần của nguon_mo.
