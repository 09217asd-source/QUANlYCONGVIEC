-- «Có gì mới» sửa Kết quả dự án / Kết quả công việc (11/12/2026 khuya). DEV ✓ + PROD ✓ 11/12 khuya (mỗi bên một lần — KHÔNG chạy lại).
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b23', @Muc=N'Công việc',
 @NoiDung=N'**Kết quả dự án / Kết quả công việc**: tab «Kết quả dự án» hiện lại số giờ theo dự án (trước báo lỗi, màn trắng), chỉ tính việc cấp lá, danh sách người gộp theo người; khi không có dữ liệu hoặc tải lỗi màn báo rõ và xoá số cũ; đổi năm giữ đúng tháng đang chọn — [/ThongKeKetQuaCongViec/Index](/ThongKeKetQuaCongViec/Index)',
 @Nguoi='claude:rasoat-ketquacv'
