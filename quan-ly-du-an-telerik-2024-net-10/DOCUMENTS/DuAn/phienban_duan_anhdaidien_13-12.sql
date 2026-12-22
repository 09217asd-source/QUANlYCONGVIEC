-- 13/12/2026 — «Có gì mới»: ảnh đại diện dự án. Chạy DEV + PROD 13/12 (chủ dự án «Chạy PROD + ghi»).
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b26', @Muc = N'Quản lý dự án',
     @NoiDung = N'**Ảnh đại diện dự án**: mỗi dự án có ảnh đại diện cạnh tên và mã QR (chưa có ảnh thì hiện chữ viết tắt mã dự án). Bấm vào ô ảnh ở danh sách dự án, popup Xem / Cập nhật dự án, thẻ tóm tắt Chấm công – Sản lượng, «Dự án của tôi» hoặc Phân công dự án để chọn ảnh, chụp ảnh, dán hoặc kéo thả — tự cắt vuông và nén nhỏ; có Gỡ ảnh, Lịch sử và Phục hồi. Người có quyền Cập nhật dự án hoặc người chủ trì mới đổi được — [/QuanLyDuAn/Index](/QuanLyDuAn/Index)',
     @Nguoi = 'claude:duan-anhdaidien';
GO
