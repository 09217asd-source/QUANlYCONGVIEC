-- 12/12/2026 — «Có gì mới»: Thống nhất thiết kế Đợt 3 (nhắc bổ sung). Ghi chú DOCUMENTS/ClaudeMemory/thongnhat-thietke-dot3-1212.md
-- Chủ dự án «Chạy PROD + ghi» 12/12. DEV ✓ + PROD ✓ 12/12 (2 mục vào nháp v2026.12.12-b1 cả hai bên).
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b24', @Muc=N'Thông báo',
  @NoiDung=N'**Nhắc việc quan trọng tự động**: chuông gộp mỗi ngày cho người duyệt khi đơn / phiếu (nghỉ phép, làm tại nhà, bổ sung công, tạm ứng, thanh toán tạm ứng, đề nghị thanh toán, duyệt hoàn thành công việc) chờ quá 24 giờ — quá 3 ngày báo quản lý trực tiếp, quá 7 ngày báo CEO; nhắc dự án sắp / đã quá hạn, hợp đồng lao động / thử việc sắp hết hạn, công nợ phải thu quá hạn, văn bản chuyển đến chưa xử lý, cơ hội / báo giá đến hạn, phiếu đã chi chưa có chứng từ, dự án thiếu chủ trì / người quản lý chấm công — bấm chuông mở thẳng màn xử lý, không gửi lặp',
  @Nguoi='claude:thongnhat-thietke';
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b24', @Muc=N'Hệ thống',
  @NoiDung=N'**Cấu hình «Nhắc bổ sung»**: bật / tắt từng loại nhắc, đổi số ngày và giờ bắt đầu gửi — [/CauHinhHeThong/Index](/CauHinhHeThong/Index) › Cấu hình chung',
  @Nguoi='claude:thongnhat-thietke';
