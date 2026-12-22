# Giờ dự toán có giúp dự báo giờ thực hiện công việc không?

Trong 279 công việc kiểm tra, thêm giờ dự toán vào mô hình đã biết loại việc làm giảm sai số tuyệt đối trung bình (MAE) từ 6,757 xuống 4,981 giờ. Khi đã có dự toán, bằng chứng cho việc thêm loại việc hoặc mã dự án yếu hơn. Dùng trực tiếp dự toán có MAE 4,908 giờ. Chưa thể khẳng định hồi quy tốt hơn dự toán của con người.

## Nguồn gốc và phạm vi sử dụng

SiP Task Effort Estimation, 2019, Dr Stephen Cullum / Software in Partnership Limited. Licensed under CC BY-NC-ND 4.0.

- [Kho dữ liệu SiP](https://github.com/Derek-Jones/SiP_dataset) và [điều khoản của tác giả tại phiên bản đã dùng](https://github.com/Derek-Jones/SiP_dataset/blob/fed32c65e974bdcabd417c695508fed05f93c215/LICENSE.md).
- [CC BY-NC-ND 4.0](https://creativecommons.org/licenses/by-nc-nd/4.0/) cho phép nghiên cứu phi thương mại và công bố phát hiện. Phân tích này chỉ xử lý trong bộ nhớ và xuất số liệu tổng hợp. Không phân phối bản dữ liệu đã biến đổi hay mô hình đã học. Không dùng cho mục đích thương mại hoặc cố nhận dạng người tham gia.
- Jones, D. M. & Cullum, S. (2019). [A conversation around the analysis of the SiP effort estimation dataset](https://doi.org/10.48550/arXiv.1901.01621). Tiền ấn phẩm, tr. 3–6 mô tả công ty phát triển phần mềm thương mại và đơn vị ghi nhận, tr. 7–9 phân tích giờ dự toán, mã dự án và trạng thái, tr. 20 giải thích ba mốc ngày, tr. 28 ghi nhận hạn chế chất lượng. Các kết quả dưới đây do nhóm PCTU tính lại. Mẫu và phương pháp khác bài gốc.

Mỗi việc được tính một lần dù có nhiều người làm. Nhãn `HoursActual` là tổng số giờ lao động của các thành viên cho việc đó. Không thể suy ra số giờ của từng ứng viên hoặc thời gian lịch giữa lúc bắt đầu và kết thúc. Không có hạn cam kết nên không dùng SiP để xác nhận chỉ tiêu trễ hạn. Kết quả từ một công ty phần mềm chưa kiểm chứng được trên quy trình kiểm toán SmartBee.

## Cách chọn biến

| Biến | Căn cứ và điều kiện |
|---|---|
| `HoursEstimate` | Phản ánh đánh giá trước khi thực hiện về khối lượng và độ khó. Jones & Cullum, mục 2.2, mô tả quan hệ giữa log giờ dự toán và log giờ thực hiện. Chỉ dùng nếu số dự toán đã có trước lúc ra quyết định. |
| `Category`, `SubCategory` | Loại việc có thể phân biệt nhóm có cách thực hiện khác nhau. Mã loại có thể phụ thuộc cách ghi của tổ chức. Chỉ coi là đặc trưng thử nghiệm nếu có sẵn khi dự toán. |
| `ProjectCode` | Mục 2.2.1 của bài gốc nêu khác biệt giữa dự án. Dùng kiểm tra giá trị gia tăng vì mã có thể ghi nhớ môi trường cũ và không khái quát sang dự án mới. |
| `TaskNumber`, trạng thái và ngày | Khóa chỉ dùng để gộp. Trạng thái cuối và ngày dùng để lọc, kiểm soát thứ tự, chia tập. Đưa kết quả đóng việc vào đầu vào có thể làm rò rỉ thông tin. |
| Số giờ thực hiện theo người và chỉ số hiệu suất | Chỉ biết sau khi có giờ thực hiện, trực tiếp tiết lộ kết quả. Không đưa vào mô hình. |
| Mã cá nhân, mô tả, độ ưu tiên | Không sử dụng định danh cá nhân. Mô tả tự do và ưu tiên không có lịch sử chỉnh sửa đủ để xác lập giá trị tại thời điểm giao. Chưa có so sánh cho các biến này. |

Kho dữ liệu ghi ngày dự toán, bắt đầu và kết thúc, thiếu mốc giao việc riêng và lịch sử sửa từng trường. Dùng thời điểm dự toán làm mốc gần đúng. Cần lưu ảnh chụp dự toán, loại việc và dự án tại lúc giao trước khi áp dụng vào dữ liệu vận hành.

## Lọc mẫu và kiểm chứng theo thời gian

1. Tải `Sip-task-info.csv` và `est-act-dates.csv` (12.299 dòng mỗi tệp). Kiểm tra các trường dùng ở cấp công việc nhất quán giữa các dòng cùng `TaskNumber`, gộp từng tệp rồi nối một đối một được 10.266 việc.
2. Giữ 8.175 việc có trạng thái `COMPLETED`, `RELEASED` hoặc `FINISHED`. Có 8.021 việc với ngày dự toán ≤ ngày bắt đầu ≤ ngày hoàn thành. Chỉ phân tích các việc đã xong và đủ ngày có thể gây thiên lệch chọn mẫu.
3. Loại thêm 7.338 việc ước lượng cùng ngày bắt đầu vì không rõ thứ tự trong ngày. Còn 683 việc. Dùng 358 việc hoàn thành trước 01/01/2007 để học, 279 việc dự toán từ mốc ấy để kiểm tra. Bỏ 46 việc vắt qua mốc. Chọn đầu năm 2007 vì tập đủ ngày và có thứ tự nghiêm ngặt tập trung vào các năm đầu, tách được hai nhóm đủ lớn. Không chọn mốc theo độ chính xác.
4. Lặp lại trên 8.021 việc khi chấp nhận ngày dự toán trùng ngày bắt đầu, với 2.652 việc học, 5.053 kiểm tra, 316 vắt qua mốc. Đây là phân tích độ nhạy trên mẫu có giao nhau, không phải lần tái lập độc lập.

Mọi phép so sánh thêm biến dùng hồi quy Ridge cố định α = 1 cho log(1 + giờ thực hiện). Dự toán dùng log(1 + số giờ) rồi chuẩn hóa. Mã phân loại được mã hóa one-hot, bỏ qua mức chưa gặp. Chỉ học biến đổi trên tập học. Dự báo đổi về giờ bằng exp rồi trừ một và chặn dưới ở 0. Chấm MAE trên thang giờ. Mô hình học với hàm mất mát bình phương trên thang log nên chưa chắc tối ưu MAE.

## Kiểm tra từng nhóm đặc trưng

Bảng dưới báo cáo MAE mới trừ MAE cũ, tính bằng giờ. Số âm là sai số giảm. Khoảng 95% lấy phân vị 2,5% và 97,5% sau 10.000 lần lấy mẫu có hoàn lại các dự án kiểm tra, giữ cặp sai số của từng việc và cố định mô hình đã học.

| Thay đổi | Mẫu chính, 279 việc | Tính cả cùng ngày, 5.053 việc |
|---|---:|---:|
| Thêm dự toán vào loại việc | −1,776 [−6,189 đến −0,864] | −1,616 [−2,681 đến −0,983] |
| Thêm loại việc vào dự toán | −0,067 [−0,309 đến 0,012] | +0,082 [0,008 đến 0,140] |
| Thêm mã dự án vào dự toán và loại việc | −0,095 [−0,715 đến 0,048] | +0,006 [−0,020 đến 0,070] |
| Dùng Ridge chỉ với dự toán thay cho dự toán trực tiếp | +0,139 [−0,259 đến 2,277] | −0,361 [−0,906 đến −0,126] |

Chỉ có 12 dự án trong mẫu kiểm tra chính, một dự án chiếm 59,1% số việc, 39 việc thuộc dự án chưa gặp. Các khoảng phản ánh biến thiên theo dự án, bỏ qua bất định khi huấn luyện lại và chưa hiệu chỉnh nhiều phép so sánh. Việc thêm dự toán giảm sai số ở cả hai cách lọc. Loại việc và mã dự án chưa cho thấy lợi ích ổn định. Nên giữ dự toán làm đường cơ sở, kiểm chứng lại loại việc tại đơn vị và không tự động đưa mã dự án vào mô hình triển khai.

## Tái lập

Dùng môi trường trong `requirements.txt` tại thư mục gốc nghiên cứu và kết nối tới kho công khai. Từ `NGHIEN_CUU_PCTU` chạy

```powershell
py -3.11 nguon_mo/cong_suc/sip.py
```

Chương trình xác minh SHA-256 của giấy phép và hai tệp dữ liệu trước khi phân tích. Hai lần chạy đã cho ba đầu ra trùng khớp theo hàm băm trên cùng môi trường.

- `thong_tin.json` lưu phiên bản dữ liệu, mã băm, cỡ mẫu, phiên bản thư viện và hạt ngẫu nhiên.
- `sai_so.csv` ghi MAE, trung vị sai số tuyệt đối và căn sai số bình phương trung bình tính bằng giờ. `median` dùng trung vị của nhãn tập học. `raw_estimate` dùng trực tiếp dự toán. Các dòng khác dùng Ridge.
- `doi_chieu.csv` lưu hiệu MAE và khoảng 95%. `strict` là mẫu chính. `same_day_allowed` là phân tích độ nhạy.
