-- 12/12/2026 tối — «Có gì mới»: «Tổng quan điều hành» → «Tổng quan»; Ban Giám đốc bỏ Trang chủ + 3 tab cá nhân (chỉ FE + tên SYS_MENU).
-- Chủ dự án «Ghi «Có gì mới» DEV + PROD» 12/12 — chạy DEV rồi PROD 12/12.
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b25', @Muc=N'Trang chủ',
  @NoiDung=N'**Tổng quan**: «Tổng quan điều hành» đổi tên thành «Tổng quan» (menu, tab, đường dẫn đầu trang); chức năng quyền «Tổng quan Ban Giám đốc» lấy lại tên cũ để không trùng. **Ban Giám đốc** không còn mục «Trang chủ»: vào phần mềm, bấm logo hay nút nhà đều mở thẳng trang Tổng quan; trang chỉ còn các tab điều hành (bỏ Home, Dự án của tôi, Công của tôi). Người dùng khác giữ nguyên các tab — [/?tab=dieuhanh](/?tab=dieuhanh)',
  @Nguoi='claude:tongquan-bgd';
