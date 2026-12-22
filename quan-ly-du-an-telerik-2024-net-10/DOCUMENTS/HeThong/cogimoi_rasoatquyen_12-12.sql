/* 12/12/2026 — «Có gì mới»: Rà soát quyền theo quý. Đã chạy: DEV 12/12 (vào nháp, nay là b25). PROD: KHÔNG chạy tệp này — dùng phienban_b25_rasoatquyen_prod_12-12.sql (ghi thẳng vào b25) ✓ 12/12 */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b24', @Muc = N'Hệ thống – Phân quyền',
     @NoiDung = N'**Rà soát quyền theo quý**: đầu mỗi quý hệ thống tự mở đợt và báo người quản lý trực tiếp xác nhận Giữ / Thu hồi từng quyền của người mình quản lý (ngoài bộ nền ai cũng có), có gợi ý theo mức sử dụng 90 ngày và nút «Xác nhận theo gợi ý»; admin áp dụng thu hồi — phục hồi được ở Phân quyền từng người — [/Home/RaSoatQuyen](/Home/RaSoatQuyen)',
     @Nguoi = 'claude:rasoat-quyen-quy';
GO
