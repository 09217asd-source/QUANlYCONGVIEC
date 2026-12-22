-- 12/12/2026 — «Có gì mới»: chuyển lời nói thành chữ không cần Internet — mô hình Whisper tự phục vụ ở wwwroot/lib/whisper (chỉ FE, không đổi CSDL; mô hình để ngoài git). Ghi chú DOCUMENTS/ClaudeMemory/doc-tep-nen-antoan-1212.md
-- Chủ dự án «Ghi DEV + PROD» 12/12.
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b24', @Muc=N'Hệ thống',
  @NoiDung=N'**Chuyển lời nói thành chữ không cần Internet**: nút «Chuyển lời nói thành chữ» trong trình phát ghi âm / video nay dùng mô hình nhận dạng nằm ngay trên máy chủ phần mềm (chế độ Chính xác và Nhanh) — không tải từ trang ngoài, chạy được cả khi máy không ra được Internet; âm thanh vẫn chỉ xử lý trên trình duyệt, không gửi đi đâu. Lần đầu dùng vẫn cần tải mô hình về máy (Nhanh ≈ 80 MB, Chính xác ≈ 250 MB), các lần sau mở ngay',
  @Nguoi='claude:tao-viec-tu-tep';
