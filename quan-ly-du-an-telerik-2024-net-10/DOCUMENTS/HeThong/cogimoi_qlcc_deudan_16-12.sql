/* «Có gì mới» — Đánh giá hằng ngày người quản lý chấm công + hộp quà mở điểm (16/12/2026). Chủ dự án «Chạy PROD + Có gì mới».
   Chạy: DEV ✓ + PROD ✓ 16/12/2026. SP tự đưa vào nháp mới nhất theo phiên bản đang chạy. */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi
    @PhienBanDangChay = 'v2026.12.06-b26',
    @Muc = N'Chấm công dự án',
    @NoiDung = N'**Đều đặn hằng ngày**: người quản lý chấm công dự án được đánh giá mỗi ngày làm việc (chấm đúng hạn + vào xem + kiểm tra công). Ngày đạt nhận lời cảm ơn; cả tuần đạt được cộng +2 điểm KPI tháng (tối đa +8), lên Bảng vinh danh kèm lời khen do AI viết, và được nêu tên trong bản tin thứ Hai cho cả công ty. Xem lịch từng ngày và «Tóm tắt hôm qua» ở tab Chấm công dự án — [/ThongTinNhanSu/DiemDanhGia?tab=ccda](/ThongTinNhanSu/DiemDanhGia?tab=ccda)',
    @Nguoi = 'claude:qlcc-deudan';
EXEC dbo.sp_HT_PhienBan_GhiThayDoi
    @PhienBanDangChay = 'v2026.12.06-b26',
    @Muc = N'Nhân sự',
    @NoiDung = N'**Hộp quà mở điểm**: khi điểm KPI / tích luỹ tăng lớn (được ghi nhận cộng điểm, lên xếp loại cao nhất, cả tuần chấm công đều đặn) góc dưới phải hiện hộp quà — bấm mở thấy số điểm cùng hoa rơi, pháo giấy. Tắt hiệu ứng trên máy mình ở tab Chấm công dự án — [/ThongTinNhanSu/DiemDanhGia](/ThongTinNhanSu/DiemDanhGia)',
    @Nguoi = 'claude:qlcc-deudan';
