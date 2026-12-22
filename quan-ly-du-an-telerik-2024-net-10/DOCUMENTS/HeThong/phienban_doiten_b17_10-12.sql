/* 10/12/2026 — chủ dự án «Đổi _AppVersion sang b17»: bản nháp «Có gì mới» v2026.12.10-b2 (sp_HT_PhienBan_GhiThayDoi tạo)
   → đổi tên thành v2026.12.06-b17 (khớp _AppVersion.cshtml) để hộp «Có gì mới» tìm thấy. Chỉ đổi Ma / TieuDe / MoTa, giữ nội dung + lịch sử.
   Đã chạy: DEV + PROD 10/12. Phục hồi: UPDATE h SET Ma=b.Ma, TieuDe=b.TieuDe, MoTa=b.MoTa FROM dbo.HETHONG_HUONGDAN h JOIN dbo._bk_HETHONG_HUONGDAN_b17_20261210 b ON b.Id=h.Id; */
IF OBJECT_ID('dbo._bk_HETHONG_HUONGDAN_b17_20261210') IS NULL
    SELECT * INTO dbo._bk_HETHONG_HUONGDAN_b17_20261210 FROM dbo.HETHONG_HUONGDAN WHERE Ma IN ('phien-ban-v2026-12-10-b2', 'phien-ban-v2026-12-06-b17');
IF EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = 'phien-ban-v2026-12-06-b17' AND IsDeleted = 0)
    THROW 50010, N'Đã có ghi chú b17 — dừng, không ghi đè.', 1;
UPDATE dbo.HETHONG_HUONGDAN
   SET Ma = 'phien-ban-v2026-12-06-b17', TieuDe = N'Phiên bản v2026.12.06-b17', MoTa = N'Các thay đổi trong phiên bản v2026.12.06-b17.',
       NgaySua = GETDATE(), NguoiSua = 'claude:doiten-b17-1012'
 WHERE Ma = 'phien-ban-v2026-12-10-b2' AND IsDeleted = 0;
SELECT @@ROWCOUNT AS SoDongDoi;
