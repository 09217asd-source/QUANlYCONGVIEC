-- 12/12/2026 — «Có gì mới»: bảng chấm công theo khoảng chia trang ở máy chủ. Ghi chú DOCUMENTS/ClaudeMemory/nhanluc-chamcong-dot4-1212.md
-- Chạy DEV ✓ 12/12. PROD ✓ 12/12.
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b23', @Muc=N'Chấm công – Sản lượng dự án',
  @NoiDung=N'**Bảng chấm công theo tháng / quý của dự án đông người mở nhanh hơn**: máy chủ chỉ gửi trang 50 người đang xem (mỗi người một dòng tổng, số tổng vẫn tính cả dự án), tìm tên / mã không dấu ngay ở máy chủ, bấm tên mới tải chi tiết người đó; Xuất Excel vẫn đủ mọi dòng — [/ChamCongNhanSuDuAn](/ChamCongNhanSuDuAn)',
  @Nguoi='claude:nhanluc-quymolon';
