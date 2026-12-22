/* 12/12/2026 — «Có gì mới» Đợt 2 gán mã việc cũ. Đã chạy: DEV ✓ 12/12 · PROD ✓ 12/12 (nháp v2026.12.12-b1) */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b25', @Muc = N'Công việc',
    @NoiDung = N'**Thư viện công việc chuẩn › Gán mã việc cũ**: hệ thống tự gán mã đầu việc chuẩn khớp nhất cho việc cũ (việc khớp nhiều khối thì ưu tiên khối của phòng ban người làm; đọc đúng cả chữ gõ trên Mac/iPhone); quản trị thư viện / người phụ trách khối chỉ cần xem các việc còn mơ hồ — bấm mã đúng, «Giữ», «Việc khác» hoặc giữ hàng loạt; hoàn tác / phục hồi theo từng lần chọn. Chỉ là nhãn thống kê, không đổi giờ công, sao hay điểm KPI — [/ThongTinNhanSu/QuyCheKPI?tab=thuvien&rs=gm](/ThongTinNhanSu/QuyCheKPI?tab=thuvien&rs=gm)',
    @Nguoi = 'claude:ganma-dot2';
