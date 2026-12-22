-- 12/12/2026 — «Có gì mới»: bảng chấm công theo khoảng gọn + chia trang (dự án đông). Ghi chú DOCUMENTS/ClaudeMemory/nhanluc-chamcong-dot4-1212.md
-- Chạy DEV ✓ 12/12. PROD ✓ 12/12 (chủ dự án «Chạy PROD»).
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b23', @Muc=N'Chấm công – Sản lượng dự án',
  @NoiDung=N'**Xem chấm công theo tháng / quý của dự án đông người không còn đứng màn**: dự án trên 50 người lao động thì bảng theo khoảng hiện mỗi người một dòng (tổng giờ, khối lượng, thành tiền), bấm tên mới mở chi tiết từng ngày; chia trang 50 người, ô tìm lọc trên toàn danh sách; «Mở / gọn tất cả» áp cho trang đang xem. Dự án nhỏ vẫn mở sẵn như cũ — [/ChamCongNhanSuDuAn](/ChamCongNhanSuDuAn)',
  @Nguoi='claude:nhanluc-quymolon';
