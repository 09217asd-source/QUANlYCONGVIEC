# Ma trận kiểm tra độc lập W01–W04

Áp dụng [W01](../W01.md), [W02](../W02.md), [W03](../W03.md), [W04](../W04.md) và [rulecode.md](../../rulecode.md). Đây là kế hoạch kiểm thử. Mọi ca dưới đây mặc định **chưa chạy** đến khi có biên bản riêng kèm bằng chứng.

## Thiết lập và cách đọc kết quả

- Chỉ dùng môi trường thử tách biệt. Xác minh kết nối FE → BE → SQL trước khi ghi dữ liệu. Không sửa trực tiếp trạng thái hồ sơ, giờ hoặc quyền để vượt ca kiểm thử. Mô phỏng lỗi bằng bộ giả lập hoặc môi trường thử có điểm phát lỗi.
- A là quản trị viên, O là chủ quy trình, M là người làm, D1 và D2 là hai người duyệt độc lập, X là người khác. Tất cả thuộc phạm vi thử P. Tạo thêm P2 ngoài phạm vi và tài khoản khác đơn vị. Kiểm tra định danh theo TAIKHOAN.Id.
- V1 có D1, V2 cho phép tự đóng, V3 có D1 và D2. T0 trước thí điểm, T1–T3 là mốc hiệu lực tăng dần. Dùng một việc cũ C0, mỗi bản một việc C1–C3. Tạo việc chính đã xác nhận, có kết quả và đủ điều kiện P20 nếu ca không chỉ định khác.
- Với mỗi lệnh, ghi mã ca, vai trò, thời điểm và múi giờ, mã việc, bản, lượt, cấp, mã yêu cầu, tình trạng trước/sau trên giao diện và khi đọc lại từ dịch vụ. Che token, dữ liệu cá nhân. HTTP 200 có thể mang lỗi nghiệp vụ nên kiểm tra cả nội dung phản hồi, không chỉ mã HTTP.
- Khi kỳ vọng bị chặn, đối chiếu trạng thái, người nhận, lịch sử quyết định và sổ giờ trước/sau. Chấp nhận ghi nhật ký từ chối. Một thông báo lỗi với dữ liệu đã thay đổi vẫn tính là lỗi.

## W01 · Cấu hình và hiệu lực

| Ca | Bước | Thử | Kết quả phải quan sát |
|---|---|---|---|
| 01 | B01–B03 | X gọi API tạo, duyệt, đổi lịch hoặc xem P khác đơn vị | Không truy cập trái phạm vi, không tin người thao tác từ request |
| 02 | B03–B08 | A tạo V1, lưu nháp rồi gửi khi chưa chạy thử. Chạy thử, sửa cấp và gửi lại | Không phát hành bản chưa thử hoặc bản đã thay đổi sau thử. Chạy thử không tạo việc hay giờ thật |
| 03 | B06–B09 | Vai trò không có người, không có lối kết thúc, tự chốt trái phép hoặc hai tuyến cùng kỳ | Bị chặn kèm lý do. Bản hiện hành còn nguyên |
| 04 | B08–B09 | O trả sửa. A sửa, chạy thử, gửi lại. O phê duyệt | Lưu người, mốc, lý do, bản gốc. Không thể sửa bản đã phát hành |
| 05 | B10–B12 | Phát hành V2 trong tương lai. Lưu việc trước T2, tại T2 và sau T2 | Tương ứng V1, V2, V2 theo thời điểm lưu, không theo thời điểm mở form |
| 06 | B10–B12 | Hai phiên chỉnh cùng bản gốc. Thay đổi quyền hoặc phạm vi trước hiệu lực | Chặn xung đột, không có khoảng chồng lấn hoặc hai bản hiệu lực cùng lúc |
| 07 | B04 | Từ A, B, C còn A, B. Ngừng C, lần lượt chọn B thay thế và khóa nhận mới trong hai lần thử | Việc mới đi đúng B hoặc bị khóa. Việc C cũ vẫn xử lý được qua C |
| 08 | B03–B05 | Thêm D cho P riêng. Sao chép V1 khôi phục thành V4 | Tách phạm vi. Mã phiên bản V4 mới, C1–C3 không bị đổi |

## W02 · Gắn phiên bản

| Ca | Bước | Thử | Kết quả phải quan sát |
|---|---|---|---|
| 09 | B02–B05 | Mở C0 đang xử lý, C0 đã đóng và C1 sau khi V1 ngừng | Việc cũ chưa gắn theo tuyến cũ, việc đã đóng chỉ đọc, C1 vẫn V1 |
| 10 | B05–B07 | Mất liên kết bản đã gắn trong dữ liệu giả lập, thiếu bản tại phạm vi đã bật hoặc chồng phạm vi | Dừng và báo đối soát, không tự chạy tuyến cũ |
| 11 | B06–B08 | Tạo việc ở P và P2, việc con và việc ngoài thí điểm. Đổi dự án sau khi lưu | Chỉ việc thuộc thí điểm được gắn phiên bản. Đổi dự án không tự đổi phiên bản |
| 12 | B08–B09 | Gửi lặp cùng lệnh tạo. Mô phỏng lỗi khi ghi hồ sơ hoặc lịch sử | Một mã việc và một bản gắn khi thành công. Không sót bản ghi rời khi giao dịch lỗi |
| 13 | B06–B11 | Tạo qua P17 và qua lệnh kế hoạch, thử gửi kèm trạng thái hoàn thành | Không thể gửi trạng thái để vượt quy trình. Phân loại rõ các nguồn ngoài thí điểm |

## W03 · Thực hiện, trả và chuyển cấp

| Ca | Bước | Thử | Kết quả phải quan sát |
|---|---|---|---|
| 14 | B01–B04 | M gửi C2 có quyền, sau đó thử trên việc khác khi mất quyền tự đóng | Chỉ trường hợp đủ quyền được chốt. Không sinh giờ duyệt ở cả hai |
| 15 | B03 | Lần lượt thiếu xác nhận, kết quả, chi tiết chưa xong, lỗi mở, kiểm thử chưa đạt | Từng trường hợp đều bị chặn, không chuyển bước hoặc cấp duyệt |
| 16 | B05–B07 | C3 thiếu D1. Phân công lại người hợp lệ. M hoặc D1 được chọn ở cấp hai | Giữ bước khi thiếu người. Ghi phân công lại, không lặp người trong cùng lượt |
| 17 | B07–B10 | M gửi C3, D1 đồng ý | Chuyển đúng D2, đúng hàng đợi. Chưa hoàn thành, chưa ghi giờ thật |
| 18 | B08–B09 | D2 trả trắng, sau đó trả kèm lý do. M gửi lại | Lý do bắt buộc. Giao lại M. Lượt mới bắt đầu D1, lượt cũ chỉ tra cứu, không cộng giờ |
| 19 | B08–B12 | X xử lý thay, người vừa bị thu quyền xử lý, gửi lại lệnh cũ khi đã sang lượt mới | Chặn sai quyền hoặc sai lượt. Không cho qua cấp, không thêm quyết định |
| 20 | B08–B13 | D1 gửi đồng thời hai lệnh hoặc hai tab gửi duyệt và trả | Một quyết định hợp lệ. Đọc lại cùng mã yêu cầu nhận cùng kết quả, không lặp chuyển cấp |
| 21 | B03–B12 | Đang chờ D1. Thử lệnh cũ, kể cả tài khoản lãnh đạo ở các điểm tích hợp bên dưới | Không thể tự đổi người đang giữ, duyệt tắt hoặc mở lại hồ sơ đã chốt |

## W04 · Chốt và đối soát

| Ca | Bước | Thử | Kết quả phải quan sát |
|---|---|---|---|
| 22 | B02–B04 | Xuất hiện lỗi P20 hoặc mất quyền ngay trước lệnh cuối | Kiểm tra lại và giữ trạng thái trước lệnh, không tạo khoản giờ |
| 23 | B04–B05 | D2 duyệt C3 rồi mất phản hồi. Gửi lại cùng mã | Một quyết định cuối, một lịch sử chốt, trạng thái 6, người nhận cuối theo P18, ngày hợp lệ |
| 24 | B04–B05 | Phát lỗi ghi lịch sử hoặc tạo yêu cầu giờ trong giao dịch chốt | Hủy cả giao dịch, vẫn ở cấp cũ, không phát thông báo hoàn thành |
| 25 | B06–B08 | D1 ghi được, D2 lỗi. X thử đối soát. Người phụ trách thử lại hai lần | Việc đã đóng, báo riêng khoản D2 còn thiếu. Không ghi trùng D1, không mở lại việc, không cho X thao tác |
| 26 | B06–B10 | Giờ âm, quá hạn mức ngày, giờ ở lượt bị trả, ngày sau hôm nay, sửa người hưởng giờ | Chỉ khoản hợp lệ đúng người duyệt thực tế và lượt được chấp nhận được ghi |
| 27 | B06–B10 | Mở lại C3 đã đóng, đối chiếu từng cấp với nơi tổng hợp giờ | Tổng giờ đúng từng người, mỗi khoản xuất hiện một lần. Không chỉ xác minh trạng thái trong hàng đợi |
| 28 | B01–B10 | Gọi đồng thời qua duyệt nhanh và màn chi tiết | Cùng kiểm tra, một kết quả cuối, trả kết quả rõ theo từng mã việc |

## Các điểm tích hợp cần thử ở ca 21

- [QUANLYCONGVIECService](../../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYCONGVIEC/QUANLYCONGVIECService.cs) gồm Update, UpdateKeHoach, UpdateStatusAsync, lệnh gọi sp_QCV_MoveStatus và HoanThanhViecChinh.
- [QcvViTriDuyetService](../../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYCONGVIEC/QcvViTriDuyetService.cs) gồm DuyetGan, DuyetGhiGio, XlCapNhat, XlTrinhDuyet, XlDoiTrangThai, DuyetNhanh, SuaNgayHT, TraLai.
- [SQL duyệt cũ](../../DOCUMENTS/CongViec/KpiHanNhapTre/duyetht_khong_sinh_viec_con_11-12.sql) dùng một dòng DUAN_QUANLYCONGVIEC_DUYETHT theo CongViecId. Đối chiếu riêng sổ giờ nhiều cấp để phát hiện cấp sau ghi đè cấp trước.
- Lặp lại trên hồ sơ ngoài phạm vi để phát hiện hồi quy tuyến cũ. Giữ nguyên P20 cho việc con và kiểm thử lỗi.
