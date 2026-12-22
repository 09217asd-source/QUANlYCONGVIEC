/* 12/12/2026 — «Có gì mới»: Bảng giờ công tuần (Công của tôi). Đã chạy: DEV + PROD 12/12 */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b24', @Muc = N'Chấm công – Công việc',
     @NoiDung = N'**Bảng giờ công tuần**: Trang chủ › Công của tôi có thêm bảng giờ đã khai theo từng tuần, đặt cạnh giờ có mặt (chấm công / QR), bấm một tuần để xem từng ngày và từng dòng giờ. Chỉ là gợi ý để tự xem lại — không ảnh hưởng điểm hay lương; người quản lý xem được người mình quản lý — [/Home/Index?tab=congtoi](/Home/Index?tab=congtoi)',
     @Nguoi = 'claude:rasoat-cv-bochuan';
GO
