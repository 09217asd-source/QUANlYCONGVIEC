-- 14/12/2026 — «Có gì mới»: phản hồi khi được cộng điểm KPI / tích luỹ (3 cấp). Ghi chú DOCUMENTS/ClaudeMemory/kpi-thuong-phanhoi-3cap-1412.md
-- Chạy DEV ✓ 14/12. PROD ✓ 14/12 (chủ dự án «Chạy PROD + ghi Có gì mới»).
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b26', @Muc=N'Nhân sự',
  @NoiDung=N'**Thông báo cộng điểm KPI / điểm tích luỹ**: khi điểm của bạn tăng, góc dưới phải hiện thông báo nhỏ (ví dụ «+5 điểm tích luỹ → Tổng: 85»), tự tắt sau vài giây, không cắt ngang việc đang làm; cộng nhiều lần liền nhau được gộp một thông báo. Huy hiệu 🏅 trên đầu trang chạy số và sáng nhẹ. Lần đầu điểm tháng đạt xếp loại cao nhất: pháo giấy nhỏ quanh huy hiệu + lời chúc mừng. Quản lý chấm điểm cộng cho bạn (sáng kiến, chất lượng…) thì chuông báo «Ghi nhận – cộng điểm» kèm tên người ghi nhận, có nút «Cảm ơn». Các thông báo chúc mừng cũ (chấm công đủ tổ, đạt sản lượng, dọn sạch việc) nay cũng hiện ở góc dưới phải — [/?tab=diem](/?tab=diem)',
  @Nguoi='claude:kpi-hieuung-thuong';
GO
