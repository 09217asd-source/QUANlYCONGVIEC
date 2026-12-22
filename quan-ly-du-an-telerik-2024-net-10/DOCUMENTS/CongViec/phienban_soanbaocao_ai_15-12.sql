-- 15/12/2026 — «Có gì mới»: Soạn báo cáo bằng AI. Chủ dự án «Chạy PROD + ghi». Đã chạy: DEV ✓ 15/12 · PROD ✓ 15/12 (nháp v2026.12.13-b1)
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b26', @Muc = N'Công việc',
     @NoiDung = N'**Soạn báo cáo bằng AI**: chọn mẫu (tuần cá nhân, tháng phòng, tiến độ dự án) → hệ thống gom số liệu công việc trong phạm vi bạn được xem → AI soạn bản báo cáo (chưa bật AI thì tự dựng bản nháp từ số liệu) → sửa trên trang, mỗi lần Lưu là một phiên bản phục hồi được → xuất Word / PDF → phát hành gửi chuông người nhận và gắn vào báo cáo dự án. Mở từ menu Quản lý Việc hoặc nút «Soạn báo cáo» ở Phân việc — [/XuLyCongViec/SoanBaoCao](/XuLyCongViec/SoanBaoCao)',
     @Nguoi = 'claude:soanbaocao-ai';
