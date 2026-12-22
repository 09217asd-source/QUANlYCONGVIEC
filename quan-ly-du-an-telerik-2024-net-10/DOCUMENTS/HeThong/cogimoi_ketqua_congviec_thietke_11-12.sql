/* «Có gì mới» — Kết quả công việc / Kết quả dự án thiết kế lại (11/12/2026 khuya). DEV ✓ + PROD ✓ 11/12 khuya — KHÔNG chạy lại. */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b23', @Muc=N'Công việc',
  @NoiDung=N'**Kết quả công việc / Kết quả dự án thiết kế lại**: chỉ tính nhân viên có tài khoản, đang trả lương, còn làm; giờ = việc cấp lá theo ngày làm + giờ duyệt chia (cùng nguồn KPI); 3 kiểu xem Theo tháng / Theo năm (bảng nhiệt người × tháng) / Theo tuần (sửa cách tính tuần); Kết quả dự án chọn Top 10/20, Theo tháng, Tỷ trọng, Bảng nhiệt; mục đang chọn tô màu — [/ThongKeKetQuaCongViec/Index](/ThongKeKetQuaCongViec/Index)',
  @Nguoi='claude:rasoat-ketquacv';
GO
