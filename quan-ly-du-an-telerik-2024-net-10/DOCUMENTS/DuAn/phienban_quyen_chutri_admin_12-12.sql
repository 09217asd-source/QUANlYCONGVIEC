/* «Có gì mới» — quyền người chủ trì do admin cấu hình (12/12/2026). ĐÃ CHẠY: DEV 12/12 · PROD 12/12 ✓ */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b25', @Muc=N'Hệ thống',
  @NoiDung=N'**Phân quyền**: «Dự án · Quyền người chủ trì» thành chức năng trong Phân quyền — mặc định người chủ trì vẫn toàn quyền dự án mình chủ trì, admin bỏ bớt thao tác (Xem / Thêm / Sửa / Xoá / Duyệt / Thống kê) ở nhóm nền hoặc từng người — [/VaiTro](/VaiTro)',
  @Nguoi='claude:phancap-chiphi';
