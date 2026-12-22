/* «Có gì mới» — Bảng vinh danh có thả cảm xúc + chúc mừng (15/12/2026). Chủ dự án «Chạy PROD + Có gì mới».
   Chạy: DEV ✓ + PROD ✓ 15/12/2026 (nháp phien-ban-v2026-12-13-b1 cả hai bên, 1 mục). SP tự đưa vào nháp mới nhất theo phiên bản đang chạy. */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi
    @PhienBanDangChay = 'v2026.12.06-b26',
    @Muc = N'Nhân sự',
    @NoiDung = N'**Bảng vinh danh**: chấm tay cộng điểm (mặc định) tự đăng lên tab «Vinh danh», kèm bài «Xuất sắc tháng» liệt kê người đạt xếp loại cao nhất tháng trước. Mọi người thả cảm xúc và viết lời chúc mừng; người được vinh danh nhận chuông gộp. Trang chủ có khối «Vinh danh gần đây»; người chấm bỏ tick «Đăng lên bảng vinh danh» nếu muốn giữ riêng — [/ThongTinNhanSu/DiemDanhGia?tab=vd](/ThongTinNhanSu/DiemDanhGia?tab=vd)',
    @Nguoi = 'claude:vinhdanh-camxuc';
