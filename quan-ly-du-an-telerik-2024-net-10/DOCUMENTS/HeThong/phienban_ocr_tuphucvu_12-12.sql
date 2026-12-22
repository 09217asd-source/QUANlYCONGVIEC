-- 12/12/2026 — «Có gì mới»: nhận dạng chữ (OCR) chạy không cần Internet — Tesseract tự phục vụ ở wwwroot/lib/tesseract (chỉ FE, không đổi CSDL). Ghi chú DOCUMENTS/ClaudeMemory/cv-tao-tu-tep-1212.md
-- Chủ dự án «Ghi DEV + PROD» 12/12.
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b24', @Muc=N'Hệ thống',
  @NoiDung=N'**Nhận dạng chữ không cần Internet**: bộ nhận dạng chữ (tiếng Việt + Anh) nay nằm ngay trên máy chủ phần mềm — các nút «Quét chứng từ / hoá đơn / hợp đồng / báo giá», quét ảnh Quyết định nhân sự và «Tạo việc từ tệp» với bản scan / ảnh chụp chạy được cả khi máy không ra được Internet; ảnh vẫn chỉ xử lý trên trình duyệt, không gửi đi đâu',
  @Nguoi='claude:tao-viec-tu-tep';
