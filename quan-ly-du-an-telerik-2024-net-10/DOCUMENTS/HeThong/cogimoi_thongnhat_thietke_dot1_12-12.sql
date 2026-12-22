-- 12/12/2026 — «Có gì mới»: Thống nhất thiết kế Đợt 1 (chuẩn theme). Ghi chú DOCUMENTS/ClaudeMemory/thongnhat-thietke-dot1-1212.md
-- Chủ dự án «Ghi DEV + PROD» 12/12. DEV ✓ + PROD ✓ 12/12 (vào nháp v2026.12.06-b24 cả hai bên).
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b23', @Muc=N'Giao diện',
  @NoiDung=N'**Màu đồng bộ theo giao diện đã chọn**: Quản lý công việc (danh sách + cửa sổ xem / sửa công việc), Việc của tôi, Tổng quan công việc, khung nhắc việc và trang chấm công quét QR nay lấy màu theo bộ màu bạn chọn — chế độ Tối không còn ô nền trắng chói, màu cảnh báo / hoàn thành / quá hạn thống nhất mọi màn; một số màn vẽ nhanh hơn — [/QuanLyCongViec](/QuanLyCongViec)',
  @Nguoi='claude:thongnhat-thietke';
