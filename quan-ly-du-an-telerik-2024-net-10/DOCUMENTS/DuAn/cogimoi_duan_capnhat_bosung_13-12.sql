-- «Có gì mới» 13/12 (3): popup Thêm / Cập nhật dự án — trường form cũ + sửa lỗi Lưu + điện thoại. Chủ dự án «Ghi Có gì mới DEV + PROD» 14/12. ĐÃ CHẠY DEV + PROD 14/12 (nháp v2026.12.13-b1).
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b26', @Muc=N'Dự án – Quản lý dự án',
  @NoiDung=N'**Thêm / Cập nhật dự án › Thông tin chung đủ trường**: cuối tab có khối «Hợp đồng, bảo hành, chi phí, hồ sơ kỹ thuật» (số hợp đồng, ngày ký, điều kiện triển khai, ngày bắt đầu / bàn giao, bảo hành, nghiệm thu, chi phí hồ sơ / triển khai / code, phần mềm, phiên bản, phân công, khó khăn vướng mắc) — nhập và lưu ngay trong popup mới, không cần form cũ — [/QuanLyDuAn](/QuanLyDuAn)', @Nguoi='claude:dinhmuc-chiphi';
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b26', @Muc=N'Dự án – Quản lý dự án',
  @NoiDung=N'**Sửa lỗi Cập nhật dự án**: hết báo «Quỹ thời gian thực hiện không được rỗng» khi bấm Lưu ở popup Cập nhật dự án — [/QuanLyDuAn](/QuanLyDuAn)', @Nguoi='claude:dinhmuc-chiphi';
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b26', @Muc=N'Dự án – Quản lý dự án',
  @NoiDung=N'**Thêm / Cập nhật dự án trên điện thoại gọn hơn**: ô nhập lấp đầy hai bên màn hình (một lề 8px), bỏ khung lót thừa, hàng nút chân popup chia đều, nút Lưu chiếm cả hàng — [/QuanLyDuAn](/QuanLyDuAn)', @Nguoi='claude:dinhmuc-chiphi';
