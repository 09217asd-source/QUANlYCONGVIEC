-- 12/12/2026 — «Có gì mới»: bảng chấm công theo khoảng xếp người chưa chấm lên đầu. Ghi chú DOCUMENTS/ClaudeMemory/nhanluc-chamcong-dot4-1212.md
-- Chạy DEV ✓ 12/12. PROD ✓ 12/12.
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b23', @Muc=N'Chấm công – Sản lượng dự án',
  @NoiDung=N'**Người chưa chấm hiện trước**: bảng chấm công theo khoảng xếp người chưa chấm cả kỳ lên đầu, tiếp theo người còn việc chưa chấm, sau cùng người đã đủ (mỗi nhóm vẫn theo tên) — mở ra là thấy ngay ai cần nhắc — [/ChamCongNhanSuDuAn](/ChamCongNhanSuDuAn)',
  @Nguoi='claude:nhanluc-quymolon';
