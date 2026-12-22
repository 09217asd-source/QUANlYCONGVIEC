/* 15/12/2026 — «Có gì mới»: Trợ lý AI tự chuyển hãng (Tìm toàn cục Đợt 4). Chủ dự án «Ghi Có gì mới» 15/12. Đã chạy: DEV + PROD 15/12/2026.
   Chạy một lần mỗi bên (đã có mục này thì bỏ qua). Chỉ ghi qua sp_HT_PhienBan_GhiThayDoi. */
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE ISNULL(IsDeleted, 0) = 0 AND NoiDung LIKE N'%**Trợ lý AI tự chuyển hãng khi lỗi**%')
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b26', @Muc = N'Trang chủ',
 @NoiDung = N'**Trợ lý AI tự chuyển hãng khi lỗi**: khung hỏi đáp ✨ (Ctrl+J) dùng được cả Claude, Google Gemini và ChatGPT; hãng đang dùng lỗi hoặc hết lượt thì tự chuyển sang hãng kế tiếp, bạn không phải hỏi lại. Số liệu và quyền xem giữ nguyên dù hãng nào trả lời. Quản trị chọn hãng trả lời trước ở «Thứ tự gọi» — [/CauHinhHeThong/Index](/CauHinhHeThong/Index) › Cấu hình chung › «Claude hỗ trợ công việc»',
 @Nguoi = 'claude:tim-toancuc';
