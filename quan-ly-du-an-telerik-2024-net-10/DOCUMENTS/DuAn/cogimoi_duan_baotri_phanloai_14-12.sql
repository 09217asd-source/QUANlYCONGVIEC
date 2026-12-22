/* «Có gì mới» — dự án bảo trì / phân loại dự án (14/12/2026). Chạy DEV + PROD (chủ dự án «Ghi phiên bản»). */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b26', @Muc=N'Dự án – Quản lý dự án',
  @NoiDung=N'**Thông tin dự án**: «Phân loại dự án» tính đúng theo trạng thái — dự án đang bảo hành / duy trì vào ô «Bảo hành – Duy trì» và không còn bị tính quá hạn; dự án nội bộ (Kế toán đánh dấu) vào «Đầu tư – Phát triển»; dự án đã kết thúc không còn ở «Chưa có HĐ», ô đổi tên «Đã nghiệm thu – Kết thúc» — [/QuanLyDuAn/Index](/QuanLyDuAn/Index)',
  @Nguoi='claude:duan-baotri';
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b26', @Muc=N'Dự án – Quản lý dự án',
  @NoiDung=N'**Danh sách dự án**: dự án kết thúc trước năm 2026 chuyển sang «Đang duy trì» (67 dự án); 21 dự án chưa có hợp đồng không còn hoạt động từ 2025 chuyển «Kết thúc» — [/QuanLyDuAn/Index](/QuanLyDuAn/Index)',
  @Nguoi='claude:duan-baotri';
