/* 15/12/2026 — «Có gì mới»: Tìm kiếm toàn cục. Chủ dự án «Ghi Có gì mới» 15/12. Đã chạy: DEV + PROD 15/12/2026.
   Chạy một lần mỗi bên (đã có mục này trong bản nháp thì bỏ qua). Chỉ ghi qua sp_HT_PhienBan_GhiThayDoi. */
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE ISNULL(IsDeleted, 0) = 0 AND NoiDung LIKE N'%**Tìm kiếm toàn cục (Ctrl+K)**%')
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b26', @Muc = N'Trang chủ',
 @NoiDung = N'**Tìm kiếm toàn cục (Ctrl+K)**: ô tìm giữa đầu trang (điện thoại: kính lúp › «Tìm … toàn hệ thống») — gõ một lần ra dự án & hợp đồng, công việc, nhân sự, tài liệu đúng theo quyền của bạn; gõ không dấu hoặc sai chính tả vẫn ra; chưa gõ gì thì hiện mục mở gần đây và lệnh nhanh; gõ «>» để ra lệnh: giao việc, chấm công, xin phép, bổ sung công; chọn bằng ↑ ↓, Enter để mở — [/XuLyCongViec](/XuLyCongViec)',
 @Nguoi = 'claude:tim-toancuc';
