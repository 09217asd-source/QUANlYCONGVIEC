/* 10/12/2026 — chủ dự án «Đổi _AppVersion sang b16»: bản nháp ghi chú «Có gì mới» do sp_HT_PhienBan_GhiThayDoi tạo tên v2026.12.10-b1
   → đổi tên thành v2026.12.06-b16 (khớp _AppVersion.cshtml) để hộp «Có gì mới» tìm thấy. Chỉ đổi Ma / TieuDe / MoTa, giữ nội dung + lịch sử.
   Đã chạy: DEV + PROD 10/12; sau đó chép NoiDung DEV → PROD (thứ tự mục) → md5 FFFB6BB2 khớp. Phục hồi: UPDATE h SET Ma=b.Ma, TieuDe=b.TieuDe, MoTa=b.MoTa FROM dbo.HETHONG_HUONGDAN h JOIN dbo._bk_HETHONG_HUONGDAN_b16_20261210 b ON b.Id=h.Id; */
IF OBJECT_ID('dbo._bk_HETHONG_HUONGDAN_b16_20261210') IS NULL
    SELECT * INTO dbo._bk_HETHONG_HUONGDAN_b16_20261210 FROM dbo.HETHONG_HUONGDAN WHERE Ma IN ('phien-ban-v2026-12-10-b1', 'phien-ban-v2026-12-06-b16');
IF EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = 'phien-ban-v2026-12-06-b16' AND IsDeleted = 0)
    THROW 50010, N'Đã có ghi chú b16 — dừng, không ghi đè.', 1;
UPDATE dbo.HETHONG_HUONGDAN
   SET Ma = 'phien-ban-v2026-12-06-b16', TieuDe = N'Phiên bản v2026.12.06-b16', MoTa = N'Các thay đổi trong phiên bản v2026.12.06-b16.',
       NgaySua = GETDATE(), NguoiSua = 'claude:doiten-b16-1012'
 WHERE Ma = 'phien-ban-v2026-12-10-b1' AND IsDeleted = 0;
SELECT @@ROWCOUNT AS SoDongDoi;
