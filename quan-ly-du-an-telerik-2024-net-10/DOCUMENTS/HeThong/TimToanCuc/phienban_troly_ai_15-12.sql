/* 15/12/2026 — «Có gì mới»: Trợ lý AI ✨ (Đợt 2). Chủ dự án «Ghi Có gì mới» 15/12. Đã chạy: DEV + PROD 15/12/2026.
   Chạy một lần mỗi bên (đã có mục này thì bỏ qua). Chỉ ghi qua sp_HT_PhienBan_GhiThayDoi. */
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE ISNULL(IsDeleted, 0) = 0 AND NoiDung LIKE N'%**Trợ lý AI theo quyền của bạn**%')
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b26', @Muc = N'Trang chủ',
 @NoiDung = N'**Trợ lý AI theo quyền của bạn**: bấm nút ✨ góc dưới phải (điện thoại: nút Trợ lý ở chân trang) hoặc Ctrl+J để mở khung hỏi đáp bên phải — hỏi điểm KPI, chấm công, việc của bạn, dự án bạn được xem, cách làm trong phần mềm; người quản lý hỏi thêm được tải việc và điểm danh của nhóm; câu trả lời chạy dần, kèm số liệu và nút mở đúng màn; sang màn khác vẫn giữ hội thoại 30 phút. Trợ lý chỉ xem, không tự sửa dữ liệu; mặc định mỗi người 30 câu / ngày, quản trị chỉnh ở Cấu hình chung — [/XuLyCongViec](/XuLyCongViec)',
 @Nguoi = 'claude:tim-toancuc';
