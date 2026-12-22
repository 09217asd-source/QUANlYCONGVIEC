-- 12/12/2026 — «Có gì mới»: Nhân lực / Chấm công dự án sửa sau demo thật (commit 583cfb899). Ghi chú DOCUMENTS/ClaudeMemory/nhanluc-chamcong-dot4-1212.md
-- Chủ dự án «Ghi «Có gì mới», chạy PROD». Chạy DEV rồi PROD 12/12.
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b25', @Muc=N'Chấm công – Sản lượng dự án',
  @NoiDung=N'**Nhân lực dự án & Chấm công dự án — sửa sau kiểm thử**: chỉ phân công / giao việc / phân bổ nhanh khi đã có dự án trong «Dự án của tôi» (chưa có dự án thì báo «Chọn dự án ở cột trái», không tự mở dự án khác); bảng «Quản lý sản lượng» theo khoảng ngày có ô **Tìm người** (tên, mã, không dấu) ngay trên bảng; sửa «Sản lượng theo tổ» / «Theo tổ» bị vỡ bố cục và màu nền ở giao diện tối — [/NhanSuDuAn/Index](/NhanSuDuAn/Index) · [/ChamCongNhanSuDuAn/Index](/ChamCongNhanSuDuAn/Index)',
  @Nguoi='claude:nhanluc-quymolon';
