-- 12/12/2026 — «Có gì mới»: Tạo việc từ tệp — đọc Word/Excel đời cũ + nhận dạng chữ bản scan / ảnh chụp (chỉ FE, không đổi CSDL). Ghi chú DOCUMENTS/ClaudeMemory/cv-tao-tu-tep-1212.md
-- Chủ dự án «Ghi DEV + PROD» 12/12.
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b23', @Muc=N'Công việc',
  @NoiDung=N'**Tạo việc từ tệp cũ và bản scan**: «Tạo việc từ tệp» nay đọc được cả tệp Word / Excel đời cũ (.doc, .xls, .rtf, .odt, .ods) và **nhận dạng chữ** trong PDF scan, ảnh chụp biên bản / bảng phân công (jpg, png, ảnh iPhone) — tối đa 15 trang, có hiện tiến độ; kết quả nhận dạng được đánh dấu «nên kiểm lại» trước khi giao. Nút «Tạo công việc từ tệp này» trong trình xem tệp cũng hiện với các loại tệp này. Nhận dạng chữ cần kết nối Internet',
  @Nguoi='claude:tao-viec-tu-tep';
