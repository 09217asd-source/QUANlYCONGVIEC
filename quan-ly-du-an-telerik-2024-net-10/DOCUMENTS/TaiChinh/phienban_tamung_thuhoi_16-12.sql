-- 16/12/2026 — «Có gì mới»: Tạm ứng và thu hồi (chủ dự án «Ghi «Có gì mới»»). Đã chạy DEV + PROD 16/12. Không chạy lại (SP ghi thêm dòng).
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b26', @Muc = N'Tài chính',
  @NoiDung = N'**Tạm ứng và thu hồi**: màn mới theo dõi ai đang giữ tiền tạm ứng. Người nhận tạm ứng gửi hoá đơn hoặc nộp lại tiền chưa dùng từng lần, kế toán xác nhận; hạn quyết toán 30 ngày (xin gia hạn được), tự nhắc trước hạn, đúng hạn, quá hạn và báo trưởng phòng + CEO khi quá lâu. Kế toán bấm «Thu hồi» ở từng người để ghi hoá đơn / tiền nộp ngay trên danh sách. Màn «Đề nghị chi» giữ nguyên — [/QuanLyTamUng/ThuHoi](/QuanLyTamUng/ThuHoi)',
  @Nguoi = 'claude:tamung-thuhoi';
