-- 12/12/2026 — «Có gì mới»: Tổng quan nhân sự › Cảnh báo & thống kê — thẻ thống kê gọn một hàng + bỏ thành phần trùng chức năng khác (chỉ FE).
-- Chủ dự án «Ghi DEV + PROD» 12/12 — chạy DEV rồi PROD 12/12.
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b25', @Muc=N'Nhân sự',
  @NoiDung=N'**Tổng quan nhân sự › Cảnh báo & thống kê**: 4 thẻ Tổng / Đang làm / Tạm nghỉ / Đã nghỉ thu gọn một hàng (điện thoại cũng một hàng) để danh sách hiện nhiều hơn; bỏ các phần trùng chức năng khác (Cơ cấu theo loại nhân viên, Phân loại nhân sự, Cơ cấu vị trí việc làm, Chỉ số tổng quan, Bảng trạng thái theo tuần, lối tắt Chấm công / Tiền lương / Phân công dự án) — xem ở tab «Tổng quan theo tháng», phân hệ Lương, Theo dõi chấm công — [/ThongTinNhanSu/TongQuanNhanSu#dashboard](/ThongTinNhanSu/TongQuanNhanSu#dashboard)',
  @Nguoi='claude:tqns-tabdau';
