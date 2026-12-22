-- «Có gì mới»: chuyển động cửa sổ theo chuẩn Fluent/Material + bỏ «Dùng menu cũ» ở menu trái (12/12/2026)
-- Chủ dự án «Ghi DEV + PROD» 12/12. DEV ✓ + PROD ✓ 12/12 (2 mục vào nháp v2026.12.12-b1 cả hai bên, kiểm mỗi mục đúng 1 lần).
-- Chỉ ghi chú phiên bản (sp_HT_PhienBan_GhiThayDoi), không đổi cấu trúc. Thay đổi FE: site.js, sb-chuan-giao-dien.css, sb-khung.js.
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b25', @Muc=N'Giao diện',
  @NoiDung=N'**Cửa sổ mở nhanh, êm mắt hơn**: mọi cửa sổ / hộp thoại mở bằng hiện dần 150 ms (không còn phóng to), đóng gần như tức thì; dữ liệu tải ngay lúc bấm, song song với lúc mở. Máy đặt «giảm chuyển động» thì tắt hiệu ứng.',
  @Nguoi='claude:thongnhat-thietke';
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b25', @Muc=N'Giao diện',
  @NoiDung=N'**Menu trái gọn hơn**: bỏ nút «Dùng menu cũ» ở cuối menu (ai cần vẫn đổi được qua Ctrl+K → «Dùng menu cũ / mới»).',
  @Nguoi='claude:thongnhat-thietke';
-- Bổ sung 12/12: nút «Lưu và tiếp tục» popup Thêm dự án trên điện thoại (chủ dự án «Ghi DEV + PROD»). DEV ✓ + PROD ✓ 12/12.
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b25', @Muc=N'Giao diện',
  @NoiDung=N'**Thêm dự án trên điện thoại**: nút «Lưu và tiếp tục» không còn bị cắt chữ — Hủy / Lưu nháp chia đôi, nút chính một hàng riêng dễ bấm — [/QuanLyDuAn](/QuanLyDuAn)',
  @Nguoi='claude:thongnhat-thietke';
-- Bổ sung 12/12: vùng bấm nút góc cửa sổ trên điện thoại (chủ dự án «Ghi DEV + PROD»). DEV ✓ + PROD ✓ 12/12.
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b25', @Muc=N'Giao diện',
  @NoiDung=N'**Nút góc cửa sổ dễ bấm trên điện thoại**: nút đóng / phục hồi / 🔍 tìm ô nhập ở góc trên phải mọi cửa sổ có vùng bấm rộng 40×40 px (hình chấm giữ nguyên), không còn bấm hụt hay bấm nhầm.',
  @Nguoi='claude:thongnhat-thietke';
-- Bổ sung 12/12 tối: popup mở lại không lặp thao tác (rà trùng JS, chủ dự án «Ghi DEV + PROD»). DEV ✓ + PROD ✓ 12/12.
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b25', @Muc=N'Giao diện',
  @NoiDung=N'**Mở lại cửa sổ nhiều lần không còn lặp thao tác**: popup Công việc / Dự án / Phân công / Hồ sơ nhân sự / Phiếu chi mở đi mở lại không còn tích luỹ xử lý ngầm (trước đây bấm «Quét chứng từ» có thể bật hộp chọn tệp nhiều lần, máy chậm dần sau nhiều lần mở).',
  @Nguoi='claude:thongnhat-thietke';
-- Bổ sung 12/12 tối: nén HTML popup (chủ dự án «Ghi DEV + PROD»). DEV ✓ + PROD ✓ 12/12.
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b25', @Muc=N'Giao diện',
  @NoiDung=N'**Cửa sổ mở nhanh hơn trên mạng chậm**: nội dung cửa sổ (Cập nhật công việc, Hồ sơ nhân sự, Phân công dự án, Dự án…) được nén trước khi gửi — nhẹ còn khoảng 1/4 (vd Cập nhật công việc 301 KB → 74 KB), rõ nhất khi dùng điện thoại 4G.',
  @Nguoi='claude:thongnhat-thietke';
-- Bổ sung 12/12 tối: nén mọi trang HTML (chủ dự án «Nén mọi màn» rồi «Ghi DEV + PROD»). DEV ✓ + PROD ✓ 12/12.
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b25', @Muc=N'Giao diện',
  @NoiDung=N'**Mọi màn tải nhanh hơn**: trang chính các màn (Quản lý việc, Hồ sơ nhân sự, Chấm công dự án, Sổ lương, Chi phí dự án…) cũng được nén trước khi gửi như cửa sổ — nhẹ còn khoảng 1/4 (vd Quản lý việc 397 KB → 94 KB, Chấm công dự án 530 KB → 126 KB), rõ nhất khi dùng điện thoại 4G hoặc mạng yếu.',
  @Nguoi='claude:thongnhat-thietke';
