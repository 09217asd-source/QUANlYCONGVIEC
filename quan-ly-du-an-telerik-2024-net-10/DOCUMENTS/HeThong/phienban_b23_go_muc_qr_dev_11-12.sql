/* 11/12/2026 khuya — chủ dự án «Gỡ ở DEV»: bỏ mục «Trang chấm công dự án của người lao động (quét QR / Chấm công của tôi)» khỏi «Có gì mới» b23 DEV
   (code ChamNhanhQr.cshtml đã hoàn lại về b22, mục mô tả thay đổi không còn). Không có SP gỡ mục → UPDATE đúng một dòng gạch đầu dòng.
   Sao lưu _bk_HETHONG_HUONGDAN_b23gomuc_20261211. Phục hồi: UPDATE h SET NoiDung=b.NoiDung FROM dbo.HETHONG_HUONGDAN h JOIN dbo._bk_HETHONG_HUONGDAN_b23gomuc_20261211 b ON b.Id=h.Id;
   ĐÃ CHẠY DEV ✓ 11/12 khuya. */
IF DB_NAME() <> 'QUANLYDUAN_2024_DEV' THROW 51999, N'Tệp này chỉ chạy DEV.', 1;
IF OBJECT_ID('dbo._bk_HETHONG_HUONGDAN_b23gomuc_20261211') IS NULL
    SELECT * INTO dbo._bk_HETHONG_HUONGDAN_b23gomuc_20261211 FROM dbo.HETHONG_HUONGDAN WHERE Ma = 'phien-ban-v2026-12-06-b23' AND IsDeleted = 0;
DECLARE @nd nvarchar(max) = (SELECT NoiDung FROM dbo.HETHONG_HUONGDAN WHERE Ma = 'phien-ban-v2026-12-06-b23' AND IsDeleted = 0);
DECLARE @i int = CHARINDEX(NCHAR(10) + N'- **Trang chấm công dự án của người lao động (quét QR', @nd);
IF @i > 0
BEGIN
    DECLARE @j int = CHARINDEX(NCHAR(10), @nd, @i + 1);
    SET @nd = STUFF(@nd, @i, CASE WHEN @j = 0 THEN LEN(@nd) - @i + 1 ELSE @j - @i END, N'');
    UPDATE dbo.HETHONG_HUONGDAN SET NoiDung = @nd, NgaySua = GETDATE(), NguoiSua = 'claude:go-muc-qr-b23'
     WHERE Ma = 'phien-ban-v2026-12-06-b23' AND IsDeleted = 0;
END
