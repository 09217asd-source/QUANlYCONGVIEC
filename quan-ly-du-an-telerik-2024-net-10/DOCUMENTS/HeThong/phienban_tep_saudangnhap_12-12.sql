-- 12/12/2026 — «Có gì mới»: tệp đính kèm mở qua phần mềm sau đăng nhập (chế độ chỉ ghi nhật ký) + màn quản trị «Tệp mở khi chưa đăng nhập»
-- (BE/Helper/TepSauDangNhap.cs, FE HomeController.TepBE.cs; không đổi CSDL). Ghi chú cuối DOCUMENTS/ClaudeMemory/va-lohong-tep-1212.md
-- Chủ dự án «Ghi DEV + PROD» 12/12.
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b25', @Muc=N'Hệ thống',
  @NoiDung=N'**Tệp đính kèm mở sau đăng nhập**: ảnh đại diện, tệp đính kèm, tệp xuất Excel… nay mở qua chính địa chỉ phần mềm, kèm phiên đăng nhập của bạn (người ngoài có đường dẫn cũng không mở được khi đã bật chặn). Giai đoạn đầu chỉ ghi nhận, chưa chặn — không đổi thao tác. Quản trị xem trang nào còn mở tệp khi chưa đăng nhập ở [Tệp mở khi chưa đăng nhập](/CauHinhHeThong/TepKhongDangNhap) (Cập nhật & Phục hồi › Lịch sử cập nhật)',
  @Nguoi='claude:tao-viec-tu-tep';
