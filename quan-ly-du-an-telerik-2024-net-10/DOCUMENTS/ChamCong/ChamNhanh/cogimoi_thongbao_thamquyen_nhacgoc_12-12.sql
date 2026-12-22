/* 12/12/2026 — «Có gì mới»: Thông báo cho người có thẩm quyền dự án + cửa sổ nhắc góc dưới phải. Đã chạy: DEV + PROD 12/12 */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b24', @Muc = N'Chấm công – Sản lượng dự án',
     @NoiDung = N'**Thông báo cho người có thẩm quyền dự án**: chủ trì, người quản lý chấm công (cả người được uỷ quyền), người phụ trách chính và đối tác của dự án được báo khi có người điểm danh, chấm công, xin đăng ký tham gia, báo hoặc duyệt sản lượng. Việc cần xử lý (đăng ký, tự khai, chấm có cờ) báo ngay; còn lại gom thành một tóm tắt mỗi ngày cho mỗi dự án; không báo việc do chính mình làm. Mỗi người tự chọn mức nhận (Đầy đủ / Chỉ tóm tắt / Chỉ việc cần xử lý / Tắt, chung hoặc từng dự án) ở chuông › «Thông báo dự án của tôi…»; giờ gửi và mặc định cho đối tác chỉnh ở Cấu hình chung — [/Home/Index?tbduan=1](/Home/Index?tbduan=1)',
     @Nguoi = 'claude:tb-thamquyen-duan';
GO
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b24', @Muc = N'Giao diện chung',
     @NoiDung = N'**Cửa sổ nhắc góc dưới phải**: lời nhắc / thông báo nay hiện trong cửa sổ nhỏ ở góc dưới bên phải màn hình (không che đầu trang, cuộn bên trong), nút «Mở lại thông báo» cũng ở góc này; thông báo «Đã lưu» tự đẩy lên trên, không chồng. Trên điện thoại cửa sổ ghim đáy màn — [/Home/Index](/Home/Index)',
     @Nguoi = 'claude:tb-thamquyen-duan';
GO
