-- 12/12/2026 — «Có gì mới»: Tổng quan nhân sự — tab «Cảnh báo & thống kê» hết bị dồn cột hẹp (mọi tab nhúng) + mở từ menu vào tab đầu (chỉ FE).
-- Chủ dự án «Ghi DEV + PROD» 12/12 — chạy DEV rồi PROD 12/12.
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b25', @Muc=N'Nhân sự',
  @NoiDung=N'**Tổng quan nhân sự**: tab «Cảnh báo & thống kê» hiện đủ chiều ngang màn hình, không còn bị dồn vào một cột hẹp bên phải (sửa chung cho mọi màn có tab nhúng); mở từ menu «Tổng quan» luôn vào tab đầu «Tổng quan theo tháng», liên kết có #dashboard vẫn mở thẳng tab Cảnh báo — [/ThongTinNhanSu/TongQuanNhanSu](/ThongTinNhanSu/TongQuanNhanSu)',
  @Nguoi='claude:tqns-tabdau';
