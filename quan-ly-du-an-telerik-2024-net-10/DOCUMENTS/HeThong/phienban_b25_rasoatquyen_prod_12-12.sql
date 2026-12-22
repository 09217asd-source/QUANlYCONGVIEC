/* 12/12/2026 — chủ dự án «Chạy PROD» rà soát quyền theo quý: SQL rasoat_quyen_quy_12-12.sql đã chạy PROD (md5 3/3 = DEV) → ghi mục «Có gì mới»
   vào b25 PROD (DEV đã có trong b25) bằng SP, không UPDATE NoiDung tay. Sao lưu PROD _bk_HETHONG_HUONGDAN_b25rsq_20261212.
   Phục hồi: UPDATE h SET NoiDung=b.NoiDung FROM dbo.HETHONG_HUONGDAN h JOIN dbo._bk_HETHONG_HUONGDAN_b25rsq_20261212 b ON b.Id=h.Id;
   ĐÃ CHẠY PROD ✓ 12/12. */
IF DB_NAME() <> 'QUANLYDUAN_2024' THROW 51999, N'Tệp này chỉ chạy PROD.', 1;
IF OBJECT_ID('dbo._bk_HETHONG_HUONGDAN_b25rsq_20261212') IS NULL
    SELECT * INTO dbo._bk_HETHONG_HUONGDAN_b25rsq_20261212 FROM dbo.HETHONG_HUONGDAN WHERE Ma = 'phien-ban-v2026-12-06-b25' AND IsDeleted = 0;
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = 'phien-ban-v2026-12-06-b25' AND IsDeleted = 0 AND NoiDung LIKE N'%Rà soát quyền theo quý**%')
    EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBan = 'v2026.12.06-b25', @PhienBanDangChay = 'v2026.12.06-b25', @Muc = N'Hệ thống – Phân quyền',
         @NoiDung = N'**Rà soát quyền theo quý**: đầu mỗi quý hệ thống tự mở đợt và báo người quản lý trực tiếp xác nhận Giữ / Thu hồi từng quyền của người mình quản lý (ngoài bộ nền ai cũng có), có gợi ý theo mức sử dụng 90 ngày và nút «Xác nhận theo gợi ý»; admin áp dụng thu hồi — phục hồi được ở Phân quyền từng người — [/Home/RaSoatQuyen](/Home/RaSoatQuyen)',
         @Nguoi = 'claude:rasoat-quyen-quy';
GO
