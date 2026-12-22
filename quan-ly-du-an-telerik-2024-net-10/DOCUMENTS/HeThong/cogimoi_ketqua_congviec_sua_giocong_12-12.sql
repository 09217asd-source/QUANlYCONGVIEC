/* «Có gì mới» — Kết quả công việc / Kết quả dự án: sửa nguồn giờ công + lỗi giao diện (12/12/2026). DEV ✓ 12/12 (nháp v2026.12.12-b1); PROD ✓ 12/12 (nháp v2026.12.12-b1) — KHÔNG chạy lại (chạy lại sẽ ghi trùng). */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b24', @Muc=N'Công việc',
  @NoiDung=N'**Kết quả công việc / Kết quả dự án tính đúng giờ công**: giờ lấy theo giờ công khai từng ngày của việc cấp lá (cả giờ nhập hộ của người duyệt), khớp KPI — trước đây cả việc tính vào tháng bắt đầu nên lệch; Theo năm / Theo tuần có nút Xuất Excel; kỳ không có dữ liệu báo «Không có dữ liệu», không còn giữ số kỳ trước; dải tháng tự cuộn tới tháng đang chọn — [/ThongKeKetQuaCongViec/Index](/ThongKeKetQuaCongViec/Index)',
  @Nguoi='claude:rasoat-ketquacv';
GO
