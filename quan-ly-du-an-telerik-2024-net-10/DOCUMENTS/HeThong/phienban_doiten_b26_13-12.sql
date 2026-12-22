/* 13/12/2026 — chủ dự án «Đổi _AppVersion sang b26»: bản nháp «Có gì mới» v2026.12.12-b1 → v2026.12.06-b26 (khớp _AppVersion.cshtml).
   DEV: nháp v2026.12.12-b1 (106 mục) · PROD: nháp v2026.12.12-b1 (108 mục). Không có nháp khác, chưa có b26, không mất mục.
   Khác nhau (giữ nguyên NoiDung từng bên, như b25):
   - Cùng mục khác chữ: «Giao diện — nút cửa sổ theo theme» (thứ tự nút), «Định mức chi phí dự án 2 tầng» (DEV tách 2 dòng, PROD gộp 1 dòng).
   - Chỉ PROD (3 mục): «Tách dữ liệu theo đơn vị HINOVA», «Tách dữ liệu theo đơn vị O2 / DND», «Đơn vị làm việc tự cập nhật theo hồ sơ» — đợt áp dữ liệu PROD.
   Chỉ đổi Ma / TieuDe / MoTa. Sao lưu _bk_HETHONG_HUONGDAN_b26_20261213 (1 dòng mỗi bên).
   Phục hồi: UPDATE h SET Ma=b.Ma, TieuDe=b.TieuDe, MoTa=b.MoTa FROM dbo.HETHONG_HUONGDAN h JOIN dbo._bk_HETHONG_HUONGDAN_b26_20261213 b ON b.Id=h.Id;
   Trạng thái: xem dòng cuối tệp. */
DECLARE @Nhap VARCHAR(100) = 'phien-ban-v2026-12-12-b1';
IF EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = 'phien-ban-v2026-12-06-b26' AND IsDeleted = 0)
    THROW 50010, N'Đã có ghi chú b26 — dừng, không ghi đè.', 1;
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = @Nhap AND IsDeleted = 0)
    THROW 50011, N'Không thấy bản nháp cần đổi tên.', 1;
IF (SELECT COUNT(*) FROM dbo.HETHONG_HUONGDAN WHERE Ma = @Nhap AND IsDeleted = 0) > 1
    THROW 50012, N'Có nhiều hơn một bản nháp cùng mã — dừng.', 1;
IF OBJECT_ID('dbo._bk_HETHONG_HUONGDAN_b26_20261213') IS NULL
    SELECT * INTO dbo._bk_HETHONG_HUONGDAN_b26_20261213 FROM dbo.HETHONG_HUONGDAN WHERE Ma = @Nhap AND IsDeleted = 0;
UPDATE dbo.HETHONG_HUONGDAN
   SET Ma = 'phien-ban-v2026-12-06-b26', TieuDe = N'Phiên bản v2026.12.06-b26', MoTa = N'Các thay đổi trong phiên bản v2026.12.06-b26.',
       NgaySua = GETDATE(), NguoiSua = 'claude:doiten-b26-1312'
 WHERE Ma = @Nhap AND IsDeleted = 0;
/* ĐÃ CHẠY DEV ✓ + PROD ✓ 13/12 (DEV 106 mục md5 FA232EDA, PROD 108 mục md5 62159CE2 — NoiDung không đổi). */
