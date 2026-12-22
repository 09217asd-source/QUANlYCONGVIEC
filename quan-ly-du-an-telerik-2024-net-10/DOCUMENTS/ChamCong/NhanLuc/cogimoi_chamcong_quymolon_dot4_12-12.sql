-- 12/12/2026 — «Có gì mới»: Chấm công dự án quy mô lớn (Đợt 4 — giữ nhiều lối, gắn dấu cùng dữ liệu). Ghi chú DOCUMENTS/ClaudeMemory/nhanluc-chamcong-dot4-1212.md
-- Chạy DEV ✓ 12/12. PROD ✓ 12/12 (chủ dự án «Chạy PROD»).
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b23', @Muc=N'Chấm công – Sản lượng dự án',
  @NoiDung=N'**Nhận ra ngay các lối cùng một việc**: những nút làm cùng một dữ liệu ở nhiều màn nay có nhãn nhỏ cùng mã, cùng màu — **NL** thêm người lao động vào dự án (Nhân lực dự án · Phân công dự án · Dự án của tôi), **PV** phân việc + mức công (Phân bổ nhanh · Phân công dự án), **SL** nhập giờ / sản lượng (Sản lượng theo tổ · Quản lý sản lượng · Nhập nhanh · Dự án của tôi), **TK** duyệt tự khai / đăng ký QR (Cần xử lý · Tự khai · Dự án của tôi). Rê chuột lên nhãn để xem mọi nơi làm được, nơi đầu tiên là màn gốc. Mọi lối cũ vẫn giữ — [/ChamCongNhanSuDuAn](/ChamCongNhanSuDuAn)',
  @Nguoi='claude:nhanluc-quymolon';
