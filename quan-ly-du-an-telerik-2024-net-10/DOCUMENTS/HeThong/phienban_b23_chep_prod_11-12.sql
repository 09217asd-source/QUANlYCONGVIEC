/* 11/12/2026 khuya — chủ dự án «Kiểm SQL rồi chép»: 2 mục «Có gì mới» b23 chỉ có ở DEV.
   Kiểm: cả hai chỉ FE, không có đối tượng SQL.
   - «Thông báo phiên bản mới gọn» (sb-capnhat.js moToast còn trong src) → CHÉP sang PROD bằng SP (không UPDATE NoiDung tay).
   - «Trang chấm công dự án của người lao động (quét QR …)» KHÔNG chép: code ChamNhanhQr.cshtml đã hoàn lại về bản b22 theo chủ dự án
     («tránh làm mất chức năng chấm công sản lượng»), mục này ở DEV đang mô tả thay đổi không còn.
   Sao lưu PROD _bk_HETHONG_HUONGDAN_b23chep_20261211. Phục hồi: UPDATE h SET NoiDung=b.NoiDung FROM dbo.HETHONG_HUONGDAN h JOIN dbo._bk_HETHONG_HUONGDAN_b23chep_20261211 b ON b.Id=h.Id;
   ĐÃ CHẠY PROD ✓ 11/12 khuya. */
IF DB_NAME() <> 'QUANLYDUAN_2024' THROW 51999, N'Tệp này chỉ chạy PROD.', 1;
IF OBJECT_ID('dbo._bk_HETHONG_HUONGDAN_b23chep_20261211') IS NULL
    SELECT * INTO dbo._bk_HETHONG_HUONGDAN_b23chep_20261211 FROM dbo.HETHONG_HUONGDAN WHERE Ma = 'phien-ban-v2026-12-06-b23' AND IsDeleted = 0;
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = 'phien-ban-v2026-12-06-b23' AND IsDeleted = 0 AND NoiDung LIKE N'%Thông báo phiên bản mới gọn%')
    EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBan='v2026.12.06-b23', @PhienBanDangChay='v2026.12.06-b23', @Muc=N'Giao diện', @NoiDung=N'**Thông báo phiên bản mới gọn**: khi có phiên bản / chức năng mới chỉ hiện một thông báo nhỏ ở góc dưới bên phải, tự ẩn sau khoảng 9 giây (rê chuột vào thì dừng), bấm «Xem chi tiết» để mở đầy đủ «Có gì mới» — xem lại bất cứ lúc nào ở chuông hoặc menu tài khoản', @Nguoi='claude:thuvien-cv';
