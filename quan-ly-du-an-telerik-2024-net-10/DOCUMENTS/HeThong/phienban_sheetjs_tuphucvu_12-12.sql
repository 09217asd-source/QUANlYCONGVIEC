-- 12/12/2026 — «Có gì mới»: Xuất Excel màn Kết quả công việc / Kết quả dự án không cần Internet — SheetJS tự phục vụ ở wwwroot/lib/sheetjs (chỉ FE, không đổi CSDL). Ghi chú DOCUMENTS/ClaudeMemory/ketqua-congviec-duan-sua-1112.md
-- Chủ dự án «Ghi DEV + PROD» 12/12.
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b24', @Muc=N'Hệ thống',
  @NoiDung=N'**Xuất Excel không cần Internet**: nút «Xuất Excel» ở các màn Kết quả công việc (theo tháng / năm / tuần) và Kết quả dự án nay dùng thư viện nằm ngay trên máy chủ phần mềm — mở nhanh hơn, chạy được cả khi máy không ra được Internet; tệp Excel xuất ra không đổi — [/ThongKeKetQuaCongViec](/ThongKeKetQuaCongViec)',
  @Nguoi='claude:tao-viec-tu-tep';
