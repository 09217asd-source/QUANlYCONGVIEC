/* «Có gì mới» — lọc dữ liệu đã xoá (chủ dự án «Ghi đi», 16/12/2026). ĐÃ CHẠY DEV + PROD 16/12/2026. Chạy lại không thêm trùng. */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b26', @Muc = N'Hệ thống',
  @NoiDung = N'**Dữ liệu đã xoá không còn lẫn vào danh sách và số liệu**: «Tổng chi» dự án bỏ dòng đề nghị thanh toán đã xoá; màn tổng quan, hiệu suất và tóm tắt tuần không cộng giờ của công việc đã xoá (khớp số KPI); lưu lương khoán tháng luôn hiện đúng số vừa nhập; ô chọn dự án, ô lọc người và nhắc «Có lỗi» không còn mục đã xoá; Thư viện công việc chuẩn hiện đủ giờ đã khai. Điểm KPI và lương đã chi không đổi — [/QuanLyDuAn](/QuanLyDuAn)',
  @Nguoi = 'claude:rasoat-isdeleted';
