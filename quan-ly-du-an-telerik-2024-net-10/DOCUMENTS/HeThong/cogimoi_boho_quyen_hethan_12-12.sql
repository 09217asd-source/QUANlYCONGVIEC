/* 12/12/2026 — «Có gì mới»: bộ nhớ «không có quyền thì ẩn» hết hạn 10 phút + xoá khi đăng nhập (site.js, Views/Account/Login.cshtml).
   Chủ dự án «Ghi DEV + PROD». Chỉ ghi khi chưa có (chạy lại không trùng). ĐÃ CHẠY: DEV ✓ · PROD ✓ 12/12 (nháp phien-ban-v2026-12-12-b1, mỗi bên 1 mục; chạy lại không trùng) */
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE NoiDung LIKE N'%Được cấp quyền là thấy ngay%')
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b25', @Muc = N'Hệ thống – Phân quyền',
     @NoiDung = N'**Được cấp quyền là thấy ngay**: nút / liên kết bị ẩn do chưa có quyền nay hiện lại khi đăng nhập lại, hoặc chậm nhất 10 phút sau khi admin cấp quyền — không phải đóng trình duyệt; thu hồi quyền cũng áp dụng tương tự',
     @Nguoi = 'claude:link-chucnang-khac';
GO
