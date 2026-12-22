-- 12/12/2026 — «Có gì mới»: Tạo việc từ tệp — mục kế hoạch + khối lượng theo từng dòng (chỉ FE, không đổi CSDL). Ghi chú DOCUMENTS/ClaudeMemory/cv-tao-tu-tep-1212.md
-- Chủ dự án «Ghi DEV + PROD» 12/12.
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b23', @Muc=N'Công việc',
  @NoiDung=N'**Tạo việc từ tệp theo kế hoạch**: mỗi dòng việc tách từ tệp có thêm ô **«Mục kế hoạch · Khối lượng»** — phần mềm tự chọn mục Dự trù công việc khớp với tên việc và tự lấy cột «Khối lượng / Số lượng» trong bảng Word / Excel; dưới ô hiện số giờ ước tính và phần còn được giao, vượt kế hoạch thì báo đỏ nhưng vẫn tạo được. Có thể áp cùng một mục cho nhiều dòng; để trống là giao tự do. Việc tạo ra được trừ vào khối lượng kế hoạch như «Giao việc mới»',
  @Nguoi='claude:tao-viec-tu-tep';
