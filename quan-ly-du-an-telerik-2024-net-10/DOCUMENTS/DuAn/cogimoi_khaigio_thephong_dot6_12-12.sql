/* 12/12/2026 — «Có gì mới» Đợt 6 mức độ chi tiết khai giờ theo phòng. Đã chạy: DEV ✓ 12/12 · PROD ✓ 12/12 (nháp v2026.12.12-b1) */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b25', @Muc = N'Công việc',
    @NoiDung = N'**Bàn làm việc › Mức độ chi tiết khai giờ**: trưởng phòng / ban giám đốc xem theo phòng — % giờ ở dòng ≤ 8 giờ, % việc có mã chuẩn, số việc còn cần chọn mã, mục nên xem cùng nhân viên, so với tháng trước; chọn tháng ngay trong thẻ. Chỉ để theo dõi xu hướng — không xếp hạng cá nhân, không ảnh hưởng điểm hay lương — [/Home/Index?tab=ban](/Home/Index?tab=ban)',
    @Nguoi = 'claude:khaigio-dot6';
