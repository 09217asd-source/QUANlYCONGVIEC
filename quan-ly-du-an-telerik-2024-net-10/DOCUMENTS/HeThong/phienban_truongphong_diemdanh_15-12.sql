/* 15/12/2026 — «Có gì mới»: điểm danh hiện cả trưởng phòng. DEV + PROD 15/12 (chủ dự án «Có, ghi PROD»). */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b26', @Muc = N'Chấm công',
     @NoiDung = N'**Điểm danh có cả trưởng phòng**: «Điểm danh hôm nay», tab «Hôm nay» và bảng công khai luôn có tên trưởng phòng / người quản lý trực tiếp, kể cả ngày chưa chấm; chỉ để theo dõi — không nhắc, không tính đi muộn, không trừ điểm, không ảnh hưởng lương — [/Home/Index?tab=chamcong](/Home/Index?tab=chamcong)',
     @Nguoi = 'claude:diemdanh-truongphong';
GO
