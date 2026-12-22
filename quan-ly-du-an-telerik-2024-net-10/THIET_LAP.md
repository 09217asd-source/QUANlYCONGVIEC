# Thiết lập trên máy mới

Mở `PROJECTBASE/QUANLYDUAN.sln`. Cấu hình nguồn NuGet Telerik có quyền truy cập và khôi phục các gói của solution.

Sao chép `PROJECTBASE/BE/appsettings.example.json` thành `appsettings.json` trong cùng thư mục. Thiết lập kết nối SQL Server, khóa JWT, issuer và giấy phép theo môi trường. Kiểm tra địa chỉ dịch vụ trong `PROJECTBASE/FE/appsettings.json`.

Các biến môi trường sau thay cho giá trị riêng của máy phát triển. Chỉ đặt chúng trong môi trường chạy ứng dụng.

- SMARTBEE_ASPOSE_LICENSE
- SMARTBEE_INITIAL_PASSWORD
- SMARTBEE_LEGACY_DB_KEY
- SMARTBEE_LEGACY_HASH
- SMARTBEE_LEGACY_SIGNATURE
- SMARTBEE_LEGACY_KEY
- SMARTBEE_SIGNATURE
- SMARTBEE_SMTP_FROM
- SMARTBEE_SMTP_PASSWORD

Với dữ liệu cũ, liên hệ quản trị viên để cấu hình khóa tương ứng. Không ghi mật khẩu và khóa vào Git.

Thư mục DATABASE có các tập lệnh SQL. Bản sao lưu cơ sở dữ liệu, tệp tải lên, giấy phép, cấu hình nội bộ, các bản đóng gói, bộ nhớ đệm và mô hình Whisper cục bộ được giữ ngoài kho. Thư mục NGHIEN_CUU_PCTU chứa bản chụp mã nguồn và kết quả nghiên cứu, không yêu cầu khởi tạo submodule.
