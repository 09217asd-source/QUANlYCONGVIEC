-- 12/12/2026 — «Có gì mới»: biểu đồ / biểu tượng các màn thống kê không cần Internet — Chart.js, Bootstrap 5, bootstrap-icons, Font Awesome 6 tự phục vụ ở wwwroot/lib (chỉ FE, không đổi CSDL). Ghi chú DOCUMENTS/ClaudeMemory/doc-tep-nen-antoan-1212.md
-- Chủ dự án «Ghi DEV + PROD» 12/12.
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b24', @Muc=N'Hệ thống',
  @NoiDung=N'**Biểu đồ thống kê không cần Internet**: biểu đồ và biểu tượng ở các màn Kết quả công việc, Kết quả dự án, Thống kê dự án nay dùng thư viện nằm ngay trên máy chủ phần mềm — mở nhanh hơn, không còn phụ thuộc máy chủ bên ngoài; hiển thị giữ nguyên như cũ — [/ThongKeDuAn](/ThongKeDuAn)',
  @Nguoi='claude:tao-viec-tu-tep';
