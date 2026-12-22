-- 12/12/2026 — «Có gì mới»: phông chữ không cần Internet — Google Fonts tự phục vụ ở wwwroot/lib/googlefonts (chỉ FE, không đổi CSDL). Ghi chú DOCUMENTS/ClaudeMemory/doc-tep-nen-antoan-1212.md
-- Chủ dự án «Ghi DEV + PROD» 12/12.
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b24', @Muc=N'Hệ thống',
  @NoiDung=N'**Phông chữ không cần Internet**: mọi phông chữ của phần mềm (trang đăng nhập, các theme giao diện, popup Phân công / Công việc…) nay nằm ngay trên máy chủ phần mềm — trang mở nhanh hơn, chữ tiếng Việt hiển thị đúng kiểu cả khi máy không ra được Internet; giao diện giữ nguyên như cũ. Cùng với các thư viện đã chuyển trước đó, phần mềm không còn phụ thuộc máy chủ bên ngoài khi hiển thị',
  @Nguoi='claude:tao-viec-tu-tep';
