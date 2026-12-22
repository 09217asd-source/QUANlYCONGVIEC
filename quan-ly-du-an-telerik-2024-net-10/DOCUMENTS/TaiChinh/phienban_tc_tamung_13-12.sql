/* «Có gì mới» — Tạm ứng – Quyết toán TU-A + TU-B (13/12/2026). ĐÃ CHẠY: DEV 13/12 ✓ · PROD 13/12 ✓ */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b26', @Muc=N'Tài chính',
  @NoiDung=N'**Đề nghị tạm ứng mở trong trang**: Thêm / Sửa mở trang riêng thay popup (nguyên form cũ), thêm khoản mục chi phí + TK Nợ / Có theo từng dòng, định khoản tổng hợp, khung tình hình tạm ứng của dự án (kế hoạch chi phí, đã đề nghị / duyệt / thanh toán / còn treo) và tiến độ xử lý; phiếu đã duyệt có nút «Lập thanh toán tạm ứng» — [/QuanLyTamUng](/QuanLyTamUng)',
  @Nguoi='claude:tc-tamung';
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b26', @Muc=N'Tài chính',
  @NoiDung=N'**Thanh toán tạm ứng mở trong trang**: so từng dòng đã tạm ứng ↔ thực tế chi ↔ chênh lệch, khoản mục kế thừa tạm ứng gốc, định khoản đề nghị (154 / 642 – 141, hoàn trả 111 – 141, chi bổ sung 141 – 111), khung tình hình tạm ứng gốc (đã ứng, các lần quyết toán, còn lại, kết quả Đủ / Thừa / Thiếu) và tiến độ xử lý — [/QuanLyThanhToanTamUng](/QuanLyThanhToanTamUng)',
  @Nguoi='claude:tc-tamung';
