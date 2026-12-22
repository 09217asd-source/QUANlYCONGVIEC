-- 12/12/2026 — «Có gì mới»: sửa sau demo Đánh giá / Góp ý + 2 điểm dùng chung (thông báo nổi né nút ✕, Cấu hình chung làm mới «Sửa lần cuối»).
-- Ghi chú DOCUMENTS/ClaudeMemory/danhgia-chucnang-1212.md. Chủ dự án «Ghi «Có gì mới» DEV + PROD» 12/12.
-- Chạy DEV ✓ + PROD ✓ 12/12 (nháp v2026.12.12-b1 cả hai bên).
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b24', @Muc=N'Hệ thống',
  @NoiDung=N'**Đánh giá / Góp ý chức năng — gọn hơn**: góp ý gửi từ Trang chủ ghi đúng tên «Trang chủ»; trên điện thoại thanh xử lý hàng loạt không còn bị chân trang che, ô lọc xếp 2 cột cho gọn; câu trả lời hiện là «Phản hồi» (người xử lý có thể không phải admin) — [Đánh giá & góp ý chức năng](/CauHinhHeThong/DanhGiaChucNang).',
  @Nguoi='claude:danhgia-chucnang';
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b24', @Muc=N'Giao diện',
  @NoiDung=N'**Thông báo nổi không che nút đóng**: khi đang mở một hộp / cửa sổ, thông báo góc trên phải tự hạ xuống dưới nút ✕ để bạn bấm đóng được ngay. **Cấu hình chung**: bấm Lưu xong dòng «Sửa lần cuối» cập nhật ngay người và giờ sửa, không cần tải lại trang — [Cấu hình hệ thống](/CauHinhHeThong/Index#cau-hinh-chung).',
  @Nguoi='claude:danhgia-chucnang';
