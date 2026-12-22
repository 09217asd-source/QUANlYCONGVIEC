# Quy trình động W01–W04 · 19/12/2026

Đối chiếu [W01](../W01.md), [W02](../W02.md), [W03](../W03.md), [W04](../W04.md) và [rulecode.md](../../rulecode.md). Một agent triển khai cấu hình, giao diện và kiểm tra W01. Một agent độc lập rà soát nghiệp vụ, mã và [28 tình huống](MA_TRAN.md). Phần tích hợp gồm gắn phiên bản, xử lý quyết định, quyền, đối soát giờ và thử lỗi.

## Cài đặt trên môi trường thử

1. Dùng SQL Server có cấu trúc SmartBee tương thích, gồm fn_HT_QuyenHieuLuc_Ma_Mot, fn_QCV_TinhTrangDuyet, fn_QCV_GioKhoan, HT_CAUHINH_CHUNG. Sao lưu trước khi áp dụng. Đối chiếu múi giờ máy chủ SQL với giờ vận hành trước khi hẹn giờ phát hành. Mốc hiệu lực dùng SYSDATETIME của SQL Server.
2. Build và triển khai đồng bộ FE, BE .NET 8 trong [PROJECTBASE](../../PROJECTBASE). Đảm bảo phiên bản EF tắt OUTPUT trực tiếp ở hai bảng có trigger. Tạm ngưng ghi khi cập nhật. Chạy thứ tự [Core](../../DATABASE/QuyTrinhDong_Core.sql) → [W01](../../DATABASE/QuyTrinhDong_W01.sql) → [XuLy](../../DATABASE/QuyTrinhDong_XuLy.sql) bằng sqlcmd với -b -I -f 65001, dừng nếu có lỗi. Không chạy script thử trên dữ liệu thật.
3. Không cấp quyền mặc định. Tại Phân quyền, gán Xem và Thêm của Quy trình động cho người soạn, Xem và Duyệt cho người phát hành khác người soạn, Cập nhật cho người phân công và đối soát. Người làm cần Xem và Cập nhật của Quản lý công việc. Người duyệt cần Xem và Duyệt của Xử lý công việc. Tự chốt cần cả hai nhóm quyền và phiên bản cho phép. Dùng tài khoản chính chủ.
4. Mở `/QuyTrinhDong/Index`, chọn dự án, loại việc, mốc và cấp duyệt. Lưu nháp, chạy thử, gửi và dùng người thứ hai duyệt. Đơn vị lấy từ tài khoản. Cấp gắn trực tiếp với tài khoản đủ quyền. Bản đã duyệt bất biến. Khi ngừng, khóa phạm vi hoặc phát hành bản sao của tuyến thay thế cho chính phạm vi đó. Khôi phục cũng tạo bản mới.
5. Tạo việc ở P17. Tuyến dự kiến trên form được kiểm tra lại khi SQL ghi việc chính. Lệnh tạo lại cùng Id, người tạo, dự án, tên và nguồn trả về việc đã lưu. Giữ bước xác nhận cũ. Mở `/QuyTrinhDong/Viec` từ Quản lý công việc hoặc Xử lý công việc. Gửi kết quả, trả có lý do, duyệt từng cấp, xem lịch sử và đối soát phần thiếu. Việc đã gắn phải đi qua màn này. Việc cũ không gắn tiếp tục luồng cũ.
6. Khi cần dừng nhận mới, phát hành bản khóa. Không xóa bảng, trigger hoặc bản đã duyệt khi còn việc đang xử lý. Kiểm tra riêng trạng thái GIO trước khi kết thúc vận hành.

## Kết quả có bằng chứng

- FE build 0 lỗi, 2.388 cảnh báo. BE build 0 lỗi, 3.545 cảnh báo. Dùng thư mục đầu ra riêng QTD_build. BE đăng ký thành công hai service. Không thay dịch vụ đang chạy.
- SQL thử QTD_Test_68124. [20 kiểm tra W01](KET_QUA_W01.txt) và [41 kiểm tra W02–W04](KET_QUA_W02_W04.txt) đạt. Các dòng False hoặc thông báo lỗi sau OK là trường hợp mong đợi bị từ chối. Chạy bằng dotnet run --project SmokeW01 và dotnet run --project Smoke từ thư mục này. Mỗi lần tạo dữ liệu tổng hợp trên một dự án chưa có phiên bản. Smoke tạo trigger gây lỗi tạm thời riêng cấp 2 trên mã thử và gỡ trong finally.
- Đã kiểm tra bản cũ, xem trước, khóa, thiếu người, quyền tự chốt, trả và gửi lại, đồng thời hai quyết định, gửi lại cùng UUID, giờ cấp 2 thất bại, thử lại và tổng không trùng. Sổ QTD_TongGioDuyet tổng hợp giờ thực nhập theo người, ngày và dự án. Hạn mức lấy GioNgayQuanLy, tiếp theo GioNgay, mặc định 8. Tách riêng khỏi giờ KPI phân bổ tự động.
- FE tạm cổng 51872 trả 200 cho Account/Index, hai màn mới trả 302 về đăng nhập. BE tạm cổng 51871 trả 401 cho hai API danh sách khi không có token. SQL DMV xác nhận phiên QTD_WEB_TEST dùng đúng bản sao. Đã tắt hai tiến trình tạm. Chrome kiểm tra giao diện với API giả lập. Xem [phạm vi còn lại](kehoachtieptheo.md).
