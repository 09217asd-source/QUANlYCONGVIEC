/* «Có gì mới» — Vinh danh ở Phân việc theo thứ tự ưu tiên + sửa ô trắng nút Xác nhận nhanh (15/12/2026, chỉ FE).
   Chạy: DEV ✓ + PROD ✓ 15/12/2026 (chủ dự án «Chạy PROD»). */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi
    @PhienBanDangChay = 'v2026.12.06-b26',
    @Muc = N'Công việc',
    @NoiDung = N'**Phân việc**: khối «Vinh danh» luôn hiện đầu màn, 3 bài theo thứ tự ưu tiên (Xuất sắc tháng → bài về bạn → nổi bật tuần → mới nhất); nút «Xác nhận nhanh» trên dòng việc chờ xác nhận không còn là ô trắng trống — [/QuanLyCongViec?module=phanViec](/QuanLyCongViec?module=phanViec)',
    @Nguoi = 'claude:vinhdanh-camxuc';
