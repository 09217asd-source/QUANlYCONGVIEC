/* 15/12/2026 — «Có gì mới»: mưa lời khen từ Ban Giám đốc trên bảng vinh danh. ĐÃ CHẠY: DEV ✓ · PROD ✓ 15/12 (chủ dự án «Chạy PROD») */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b26', @Muc = N'Nhân sự',
    @NoiDung = N'**Bảng vinh danh — lời khen của Ban Giám đốc**: lời khen của Ban Giám đốc có nhãn «BGĐ», bài được khen hiện dải «Ban Giám đốc khen» và hiệu ứng mưa lời khen; Ban Giám đốc có nút khen nhanh trên từng bài và «Khen tất cả» các bài 7 ngày qua chỉ một lần bấm; người được khen nhận chuông «🌟 Ban Giám đốc khen bạn»; mỗi sáng Ban Giám đốc nhận nhắc khi có bài mới chưa khen — [/ThongTinNhanSu/DiemDanhGia?tab=vd](/ThongTinNhanSu/DiemDanhGia?tab=vd)',
    @Nguoi = 'claude:vinhdanh-camxuc';
