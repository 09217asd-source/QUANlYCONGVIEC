-- «Có gì mới» 14/12: bỏ ô Phân loại dự án (Dịch vụ / Hạng mục dùng chung) + ô tìm dự án không mất chữ. ĐÃ chạy DEV + PROD 14/12.
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b26', @Muc=N'Dự án – Quản lý dự án',
  @NoiDung=N'**Thêm / Cập nhật dự án**: bỏ ô «Phân loại dự án» — chỉ chọn «Dịch vụ / Hạng mục chính» (chọn được nhiều); dự án cũ tự tích sẵn theo loại đang có. Định mức chi phí, quỹ giờ, thưởng, tài chính, lọc ở Phân công dự án đều dùng chung các dịch vụ này; màn Xem dự án và Phân công hiện đủ danh sách — [/QuanLyDuAn](/QuanLyDuAn)',
  @Nguoi='claude:dinhmuc-chiphi';
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b26', @Muc=N'Dự án – Quản lý dự án',
  @NoiDung=N'**Danh sách dự án**: sửa lỗi ô tìm kiếm tự xoá chữ / mất con trỏ khi danh sách nạp lại; gõ dấu tiếng Việt xong mới tìm — [/QuanLyDuAn](/QuanLyDuAn)',
  @Nguoi='claude:dinhmuc-chiphi';
