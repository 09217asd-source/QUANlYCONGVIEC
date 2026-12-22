-- 12/12/2026 — «Có gì mới»: Tạo công việc từ tệp (BE + FE, không đổi CSDL). Ghi chú DOCUMENTS/ClaudeMemory/cv-tao-tu-tep-1212.md
-- Chủ dự án «Ghi DEV + PROD» 12/12.
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b23', @Muc=N'Công việc',
  @NoiDung=N'**Tạo việc từ tệp**: tải biên bản họp, kế hoạch, bảng phân công (Word, Excel, PDF, .txt) hoặc dán nội dung → phần mềm tự tách thành danh sách việc (tên việc, người thực hiện, ngày bắt đầu, hạn, kết quả cần đạt) → sửa nhanh trên bảng, áp cùng người / ngày cho nhiều dòng → bấm **«Tạo N công việc»** để giao một lần, mỗi việc tự xác nhận và người được giao nhận thông báo như «Giao việc mới»; có thể đính kèm tệp gốc vào từng việc. Nút **«Tạo việc từ tệp»** ở Quản lý công việc › Phân việc và màn Giao việc (chỉ hiện với người có thẩm quyền giao việc) — [/XuLyCongViec/MenuGiaoViec](/XuLyCongViec/MenuGiaoViec)',
  @Nguoi='claude:tao-viec-tu-tep';
