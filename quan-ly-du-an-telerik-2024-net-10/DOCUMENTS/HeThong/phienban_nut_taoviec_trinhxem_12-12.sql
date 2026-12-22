-- 12/12/2026 — «Có gì mới»: nút «Tạo công việc từ tệp này» trong trình xem tệp chung (chỉ FE, không đổi CSDL). Ghi chú DOCUMENTS/ClaudeMemory/cv-tao-tu-tep-1212.md
-- Chủ dự án «Ghi DEV + PROD» 12/12.
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b23', @Muc=N'Công việc',
  @NoiDung=N'**Tạo việc ngay khi xem tệp**: đang xem một biên bản, kế hoạch, bảng phân công (Word, Excel, PDF, .txt…) ở bất kỳ đâu có 📎 → bấm nút **«Tạo công việc từ tệp này»** trên thanh đầu trình xem → bảng việc đã tách sẵn từ chính tệp đó hiện lên trên trình xem, chọn dự án, sửa người / hạn rồi giao một lần; Esc đóng lịch → bảng việc → trình xem lần lượt. Nút chỉ hiện với người có thẩm quyền giao việc và tệp không bị chia sẻ «chỉ xem»',
  @Nguoi='claude:tao-viec-tu-tep';
