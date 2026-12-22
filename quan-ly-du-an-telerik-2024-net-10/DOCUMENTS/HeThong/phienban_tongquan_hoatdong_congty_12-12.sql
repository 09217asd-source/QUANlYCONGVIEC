-- 12/12/2026 khuya — «Có gì mới»: Trang chủ › Tổng quan — gộp «Điều hành» vào «Hoạt động công ty», tab con lấp đầy gọn, tab «Công việc» chọn từng nhân viên.
-- Chủ dự án «Ghi DEV + PROD» 12/12 khuya — chạy DEV rồi PROD.
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b25', @Muc=N'Trang chủ',
  @NoiDung=N'**Tổng quan › Hoạt động công ty**: tab «Ban Giám đốc» đổi tên «Hoạt động công ty» và gộp tab «Điều hành» vào (thêm tình trạng chi phí dự án, cảnh báo hôm nay, nhân sự hôm nay, thời vụ theo dự án, chờ tôi duyệt; bỏ phần doanh thu / chi phí trùng); các tab con Hoạt động công ty · Nhân sự · Dự án · Tài chính · Công việc gọn hơn, lấp đầy hai bên, khối cách đều — [/?tab=dieuhanh](/?tab=dieuhanh)',
  @Nguoi='claude:tqns-tabdau';
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b25', @Muc=N'Công việc',
  @NoiDung=N'**Tổng quan › Công việc**: CEO / toàn quyền dự án chọn được từng nhân viên có lương và có tài khoản đăng nhập để xem công việc, giờ công, hiệu suất của người đó; bỏ tiêu đề «Việc cá nhân» khi chỉ có một tab — [/?tab=dieuhanh&db=congviec](/?tab=dieuhanh&db=congviec)',
  @Nguoi='claude:tqns-tabdau';
