# Duyệt hoàn thành công việc theo dự án và loại việc

[Video duyệt động có thuyết minh · 01:44](../DPMN_RUTRON/HuongDan_DongThanh/v3/Video/Duyet_dong/index.html)

[Mở mô phỏng tương tác](DUYET_DONG.html) · [Thiết kế W01–W04](../DPMN_RUTRON/CHOT_LUONG.html)

## Phạm vi đã xác minh

Có mã FE, BE, nghiệp vụ và SQL cho việc chính mới. Mỗi đơn vị cấu hình theo dự án, có thể giới hạn loại việc. Không ghép tuyến chung với tuyến riêng chồng phạm vi. Quy trình duyệt nhận việc, đơn nghỉ và phiếu chi cần kiểm tra riêng. Chưa thấy cấu hình tự chọn nhánh theo giá trị hợp đồng trong mô-đun này.

QUANLYDUAN_GAP_LOCAL đã có bảng, thủ tục, trigger và menu. Giữ nguyên 3.584 công việc, chưa phát hành phiên bản hoặc cấp quyền mới cho tài khoản thật. Trên DTVideo_68124, đã ghi hình với ba tài khoản thử và ba việc tạo sẵn bằng SQL. Phiên bản 1 trả lại rồi duyệt đủ hai cấp, phiên bản 2 duyệt một cấp, phiên bản 3 tự chốt. Cả ba có trạng thái XONG. Nhật ký ghi giờ lần lượt có 2, 1 và 0 bản ghi.

## Kiểm tra từ giao việc đến khi chốt

Khi đọc [P04](P04.md), kiểm tra phiên bản gắn với mã việc trước khi chọn cách duyệt hoàn thành. Việc chính mới khớp phạm vi được gắn phiên bản tại thời điểm tạo. Việc đã có phiên bản giữ nguyên tuyến khi phát hành bản mới. Với việc ngoài phạm vi, tiếp tục theo luồng thông thường. Nếu không có quyền đọc chi tiết duyệt thì cần kiểm tra quyền, chưa thể kết luận việc chưa gắn tuyến.

| Bước | Kết quả trên DTVideo_68124 |
|---|---|
| Đăng ký qua QuanLyCongViec/Post | Tạo được việc ở trạng thái 2, chưa xác nhận. Xác nhận nhanh bằng tài khoản tạo bị từ chối khi thiếu quyền lãnh đạo công việc. |
| Xem trước rồi gọi GiaoViecMoiLuu | Dự kiến DT-QT V3. Sau khi lưu, việc đã xác nhận và popup hiển thị đúng V3. Khi API trả CanhBao, mở lại việc đã tạo để kiểm tra kế hoạch và xác nhận trước khi thao tác tiếp. |
| Tự chốt khi thiếu chi tiết | Từ chối. Không thay đổi lượt. |
| Tạo hai chi tiết, cập nhật từng chi tiết | Hai mã khác nhau và đều khác GUID rỗng. Cả hai chuyển từ trạng thái 3 sang 6. |
| Người làm bấm Tự chốt trong popup | Việc 1d960734-21a0-4671-a38d-111d6523999e có trạng thái 6, QTD_Viec là XONG, Revision 1 và lịch sử TAO → TUCHOT. |
| Đổi lại một chi tiết về 3 sau khi chốt | API từ chối, cả hai chi tiết vẫn ở 6. Thông báo qua API còn chung chung. Trigger SQL trả 51006. |

Dùng tài khoản thử đăng nhập qua trình duyệt, gọi các API tạo và cập nhật từ phiên đăng nhập, sau đó thao tác trên nội dung ShowViewPopup. Chưa kiểm tra từng thao tác nhập liệu của mọi màn hình. Không dùng trạng thái 2 để suy ra việc đã xác nhận. Đọc thêm IsXacNhan.

**Giới hạn triển khai.** Bản SQL bổ sung ở lần kiểm tra này được chạy trên DTVideo_68124. QUANLYDUAN_GAP_LOCAL còn thiếu nhánh gvm-* trong sp_QCV_KHOILUONG tại lúc kiểm tra. Bản thử dùng [script Giao việc mới](../DOCUMENTS/CongViec/qcv_giaoviec_moi_12-12.sql). Đối chiếu phiên bản thủ tục trước khi triển khai. Trigger mới chặn chuyển việc cũ từ dự án khác hoặc nâng việc con thành việc chính trong dự án đã có quy trình hiệu lực, kể cả khi chỉ một số loại việc có cấu hình. Cần xác nhận phạm vi này trước khi triển khai rộng.

## Kịch bản trình bày

1. Mở /QuyTrinhDong/Index, chọn **Tạo bản nháp**. Chọn dự án và loại việc, nhập mã, tên, giờ hiệu lực Việt Nam, lý do. Chọn **Duyệt tuần tự**, thêm hai cấp. Mỗi cấp có tên và người duyệt khác nhau, đang hoạt động, cùng đơn vị, có quyền. Tên chức danh chỉ minh họa.
2. **Lưu bản nháp → Chạy thử → Gửi duyệt**. Dùng một người khác có quyền để duyệt cấu hình và nhập lý do. Đây là lần duyệt phiên bản.
3. Sau khi có hiệu lực, tạo việc chính A đúng phạm vi, nhận việc và chuẩn bị kết quả. Vào /QuyTrinhDong/Viec. Gửi duyệt, trả lại kèm lý do, bổ sung rồi gửi lại từ cấp 1. Lần lượt vào tài khoản cấp 1 và cấp 2 để duyệt. Kiểm tra lịch sử và trạng thái giờ. Nếu chờ đối soát, xử lý trước khi kết luận xong.
4. Để rút ngắn, chọn **Sao chép / khôi phục** từ bản mới nhất. Giữ một cấp hoặc chọn **Tự chốt nếu đủ quyền**. Chọn mốc sau bản trước, chạy thử và duyệt lại. Tạo việc B sau hiệu lực. So sánh A giữ bản cũ và B dùng bản mới. Không sửa số cấp giữa chừng trên việc A. **Ngừng nhận việc mới** sẽ chặn tạo mới trong phạm vi.
5. Dữ liệu QTD_Test_68124 có 15 việc và 55 dòng lịch sử. Ba việc có chuỗi TAO → GUI → TRA → GUI → DUYET 1 → DUYET 2, ba việc khác có TAO → TUCHOT. Chưa có lịch sử 1 hoặc 3 cấp trong tập này. Trang HTML minh họa hành vi bằng dữ liệu giả lập, không gửi lệnh đến hệ thống.

## Truy vết

- [Màn hình cấu hình](../PROJECTBASE/FE/Views/DuAn/QuyTrinhDong/Index.cshtml) · [Xử lý việc](../PROJECTBASE/FE/Views/DuAn/QuyTrinhDong/Viec.cshtml)
- [Điều kiện phát hành](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUYTRINHDONG/QUYTRINHDONGService.cs) · [Xử lý từ dịch vụ](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUYTRINHDONG/QUYTRINHDONGVIECService.cs)
- [Phiên bản và menu](../DATABASE/QuyTrinhDong_W01.sql) · [Gắn việc](../DATABASE/QuyTrinhDong_Core.sql) · [Chuyển cấp và đối soát](../DATABASE/QuyTrinhDong_XuLy.sql)
