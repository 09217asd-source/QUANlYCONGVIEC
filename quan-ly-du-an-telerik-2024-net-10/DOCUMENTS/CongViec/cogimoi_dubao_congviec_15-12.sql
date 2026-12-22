/* 15/12/2026 — «Có gì mới»: Dự báo khối lượng & rủi ro. Đã chạy: DEV + PROD 15/12/2026 ✓ (nháp v2026.12.13-b1) */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b26', @Muc = N'Công việc',
     @NoiDung = N'**Dự báo khối lượng & rủi ro** (mới): giờ làm dự kiến 1–4 tuần tới có dải tin cậy, nhu cầu ↔ năng lực, tải từng người, điểm rủi ro trễ hạn từng việc kèm lý do, gợi ý phân bổ lại cùng phòng, 6 biểu đồ — [/QuanLyCongViec/DuBao](/QuanLyCongViec/DuBao); mở thêm từ nút «Dự báo 4 tuần» ở Bảng tải việc',
     @Nguoi = 'claude:dubao-congviec';
