/* 15/12/2026 — «Có gì mới»: nút Chấm công nhanh trong Điểm danh hôm nay. ĐÃ CHẠY: DEV ✓ · PROD ✓ 15/12 (chủ dự án «Chạy PROD») */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b26', @Muc = N'Chấm công',
    @NoiDung = N'**Điểm danh hôm nay**: thêm nút biểu tượng «Chấm công nhanh» ở đầu khung và trên từng dự án — bấm là mở Chấm công nhanh (dự án của dòng vào thẳng tab Điểm danh); chỉ hiện với người có quyền chấm công dự án',
    @Nguoi = 'claude:vinhdanh-camxuc';
