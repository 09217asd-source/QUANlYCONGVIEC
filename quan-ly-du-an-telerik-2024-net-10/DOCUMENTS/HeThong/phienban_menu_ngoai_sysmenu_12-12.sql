-- 12/12/2026 — «Có gì mới»: mục menu viết cứng ngoài SYS_MENU thành chức năng phân quyền được + «Ai đang có quyền» ở màn Menu.
-- Ghi chú DOCUMENTS/ClaudeMemory/menu-ngoai-sysmenu-1212.md. Chủ dự án «Ghi «Có gì mới» DEV + PROD» 12/12. Chạy DEV ✓ (nháp v2026.12.11-b1) / PROD ✓ (nháp v2026.12.11-b2) 12/12.
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b23', @Muc=N'Phân quyền',
  @NoiDung=N'**Phân quyền được cả những mục trước đây cố định**: «Tổng quan điều hành», «Bàn Kế toán – Quản lý» (tab Trang chủ), «Menu & chức năng» và «Nhóm menu» nay là chức năng trong danh sách quyền — bật/tắt ở Phân quyền vai trò hoặc Phân quyền từng người như mọi màn; ai không có quyền thì không thấy. Người đang dùng giữ nguyên; riêng «Bàn Kế toán – Quản lý» chỉ còn hiện cho người phụ trách Thu / Chi / Kế toán / Lương. Màn **Menu & chức năng** có thêm nút 👥 «Ai đang có quyền» trên từng dòng: xem ngay ai có Xem / Thêm / Sửa / Xoá / Duyệt, quyền đến từ vai trò, nhóm quyền hay cấp riêng, và mở thẳng Phân quyền từng người — [/Menu](/Menu)',
  @Nguoi='claude:menu-ngoai-sysmenu';
GO
