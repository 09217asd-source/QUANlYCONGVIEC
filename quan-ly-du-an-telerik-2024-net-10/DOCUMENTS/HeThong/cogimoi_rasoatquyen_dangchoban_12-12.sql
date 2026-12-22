/* 12/12/2026 — «Có gì mới»: rà soát quyền theo quý hiện ở «Đang chờ bạn» Trang chủ. Đã chạy: DEV ✓ 12/12 · PROD ✓ 12/12 */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b25', @Muc = N'Hệ thống',
    @NoiDung = N'**Trang chủ › Đang chờ bạn**: người quản lý còn quyền chưa xác nhận trong đợt rà soát quyền quý thấy mục «Rà soát quyền 2026 quý 4» kèm số dòng; admin thấy số dòng chờ áp dụng — bấm mở thẳng màn rà soát — [/Home/RaSoatQuyen](/Home/RaSoatQuyen)',
    @Nguoi = 'claude:rasoatquyen';
