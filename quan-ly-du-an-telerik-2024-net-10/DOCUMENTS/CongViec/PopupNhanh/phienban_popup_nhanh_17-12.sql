-- 17/12/2026 — «Có gì mới»: popup Cập nhật công việc mở nhanh (gói WWW_1717_PopupNhanh, đã cài PROD 17/12)
-- Chạy DEV + PROD 17/12 (chủ dự án «Ghi phiên bản Có gì mới cho popup nhanh»). Ghi thêm, không sửa tay NoiDung.
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b26', @Muc = N'Công việc',
     @NoiDung = N'**Mở popup công việc nhanh hơn**: rê chuột lên dòng việc ở Quản lý việc (Công việc, Xử lý nhanh) là popup được tải sẵn — bấm Sửa hiện gần như ngay; danh sách người / dự án / trạng thái trong popup nhớ sẵn 1 phút, lưu xong luôn lấy số mới; các màn trên điện thoại cũng mượt hơn — [/QuanLyCongViec](/QuanLyCongViec)',
     @Nguoi = 'claude:popup-qlcv-cham';
