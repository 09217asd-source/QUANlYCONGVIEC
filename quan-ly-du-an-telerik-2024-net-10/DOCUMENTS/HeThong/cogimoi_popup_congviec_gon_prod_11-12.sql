-- «Có gì mới» popup công việc gọn — CHỈ PROD (11/12/2026). Nháp mặc định PROD v2026.12.11-b1 đã xoá mềm (lỗi 51904), b2 đã đổi thành b22 → ghi thẳng nháp mới v2026.12.11-b3.
IF DB_NAME() <> 'QUANLYDUAN_2024' THROW 51999, N'Tệp này chỉ chạy PROD (DEV đã ghi bằng cogimoi_popup_congviec_gon_11-12.sql).', 1;
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBan='v2026.12.11-b3', @PhienBanDangChay='v2026.12.06-b22', @Muc=N'Công việc',
  @NoiDung=N'**Thêm / sửa công việc gọn hơn, theo màu giao diện**: bỏ khung lót và khoảng trống hai bên, các ô nhập cao bằng nhau, nhãn «Bản nháp mới» gọn, nút chọn vị trí lưu theo màu giao diện bạn chọn; tab Xử lý nhanh trên màn hẹp không còn bóp ô Tìm — [/QuanLyCongViec](/QuanLyCongViec)',
  @Nguoi='claude:thuvien-cv';
