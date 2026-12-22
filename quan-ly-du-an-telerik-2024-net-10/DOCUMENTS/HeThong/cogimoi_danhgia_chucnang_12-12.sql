-- 12/12/2026 — «Có gì mới»: Đánh giá / Góp ý chức năng gửi admin. Ghi chú DOCUMENTS/ClaudeMemory/danhgia-chucnang-1212.md
-- Chạy DEV ✓ 12/12. PROD ✓ 12/12 (chủ dự án «Chạy PROD + ghi»).
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b23', @Muc=N'Hệ thống',
  @NoiDung=N'**Đánh giá / Góp ý chức năng**: bấm nút ☆ ở chân trang (hoặc menu tài khoản, Ctrl+K «Đánh giá / Góp ý màn này») để chấm 1–5 sao màn đang dùng, ghi ý kiến, dán ảnh chụp màn hình (Ctrl+V) rồi bấm **Khen · Góp ý · Báo lỗi · Đề xuất** là gửi. Quản trị viên nhận chuông ngay, trả lời và cập nhật trạng thái; bạn xem lại ở tab «Góp ý của tôi». Quản trị viên quản lý ở [Quản trị hệ thống › Đánh giá & góp ý chức năng](/CauHinhHeThong/DanhGiaChucNang) — lọc, điểm trung bình theo màn, màn bị chê nhiều nhất; giới hạn số lần gửi / ngày ở Cấu hình chung.',
  @Nguoi='claude:danhgia-chucnang';
