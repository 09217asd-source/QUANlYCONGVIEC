/* phienban_qlcv_bocuc_anhmacdinh_12-12.sql — «Có gì mới» bản sửa 12/12 tối (chỉ FE):
   thanh tab + nút Xử lý nhanh QLCV, lỗi tải công việc ở Phân việc, ảnh mặc định «//Files/no-image.png» 404.
   Chạy: DEV 12/12/2026, PROD 12/12/2026 (chủ dự án «Ghi «Có gì mới» DEV + PROD»). Chỉ ghi thêm qua SP, chạy lại sẽ ghi trùng. */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b25', @Muc=N'Công việc', @NoiDung=N'**Quản lý công việc – Xử lý nhanh**: thanh tab (Dự án của tôi · Xử lý nhanh · … · Điểm của tôi) luôn một hàng, thiếu chỗ thì cuộn ngang; rê chuột không còn tô nền như tab đang chọn; nút thao tác cuối mỗi dòng thẳng cột, cùng cỡ 41px; nhóm Việc đến / Chờ tôi xác nhận / Tôi thực hiện / Quá hạn cao bằng nút bên cạnh — [/QuanLyCongViec](/QuanLyCongViec)', @Nguoi='claude:qlcv-bocuc-1212';
GO
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b25', @Muc=N'Công việc', @NoiDung=N'**Sửa lỗi «lỗi tải công việc»**: bấm tên việc / nút Xem ở Phân việc, Chi tiết, Chủ đầu tư nay mở đúng cửa sổ xem công việc — [/QuanLyCongViec](/QuanLyCongViec)', @Nguoi='claude:qlcv-bocuc-1212';
GO
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b25', @Muc=N'Giao diện', @NoiDung=N'**Sửa lỗi ảnh đại diện mặc định không hiện**: mọi màn (Trang chủ, Nhân lực dự án, đầu trang…) không còn lỗi ảnh «//Files/no-image.png»; đường dẫn tệp có «//» cũng mở đúng — [/](/)', @Nguoi='claude:qlcv-bocuc-1212';
GO
