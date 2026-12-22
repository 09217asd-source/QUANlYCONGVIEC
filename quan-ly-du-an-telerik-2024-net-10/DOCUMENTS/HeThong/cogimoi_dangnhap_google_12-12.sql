-- «Có gì mới»: Đăng nhập Google + chặn phiên khi khoá / nghỉ việc (12/12/2026, phiên google-sso). Chủ dự án «Chạy PROD + ghi» 12/12.
-- ĐÃ CHẠY: DEV 12/12 ✓ · PROD 12/12 ✓
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b25', @Muc = N'Hệ thống',
    @NoiDung = N'**Đăng nhập với Google**: liên kết Gmail của bạn ở «Hồ sơ của tôi» để lần sau đăng nhập một chạm (nút chỉ hiện khi quản trị đã bật; hệ thống không tự tạo tài khoản từ Google). Quản trị khai Client ID / Secret ở Cấu hình hệ thống › Cấu hình chung › «Đăng nhập Google» — [/CauHinhHeThong](/CauHinhHeThong)',
    @Nguoi = 'claude:google-sso';
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b25', @Muc = N'Hệ thống',
    @NoiDung = N'**Bảo mật phiên đăng nhập**: tài khoản bị khoá hoặc nhân sự đã nghỉ việc bị thoát khỏi hệ thống trong khoảng 1 phút (trước đây dùng tiếp tới hết phiên 8 giờ); mở khoá lại phải đăng nhập lại. Bật / tắt ở Cấu hình chung › «Đăng nhập Google» — [/CauHinhHeThong](/CauHinhHeThong)',
    @Nguoi = 'claude:google-sso';
