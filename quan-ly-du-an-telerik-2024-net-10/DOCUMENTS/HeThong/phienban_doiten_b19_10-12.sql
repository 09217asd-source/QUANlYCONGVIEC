/* 10/12/2026 — chủ dự án «Đổi _AppVersion sang b19»: bản nháp «Có gì mới» v2026.12.10-b2 (DEV = PROD, 7 mục: Đổi ca, Công của tôi,
   Chấm công công ty Đợt 9, Hệ số OT / CN theo công việc, Nhân lực dự án nơi mặc định, Nhắc người quản lý dự án, tên tệp BangChamCongDuAn_)
   → đổi tên thành v2026.12.06-b19 (khớp _AppVersion.cshtml). Chỉ đổi Ma / TieuDe / MoTa. Nháp DEV v2026.12.10-b1 (2 mục của phiên khác,
   PROD không có) để nguyên.
   Đã chạy: DEV + PROD 10/12 (md5 NoiDung DEV = PROD 937DE1A1; sao lưu _bk_HETHONG_HUONGDAN_b19_20261210 mỗi bên 1 dòng).
   Phục hồi: UPDATE h SET Ma=b.Ma, TieuDe=b.TieuDe, MoTa=b.MoTa FROM dbo.HETHONG_HUONGDAN h JOIN dbo._bk_HETHONG_HUONGDAN_b19_20261210 b ON b.Id=h.Id; */
IF EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = 'phien-ban-v2026-12-06-b19' AND IsDeleted = 0)
    THROW 50010, N'Đã có ghi chú b19 — dừng, không ghi đè.', 1;
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = 'phien-ban-v2026-12-10-b2' AND IsDeleted = 0)
    THROW 50011, N'Không thấy bản nháp v2026.12.10-b2.', 1;
IF OBJECT_ID('dbo._bk_HETHONG_HUONGDAN_b19_20261210') IS NULL
    SELECT * INTO dbo._bk_HETHONG_HUONGDAN_b19_20261210 FROM dbo.HETHONG_HUONGDAN WHERE Ma = 'phien-ban-v2026-12-10-b2' AND IsDeleted = 0;
UPDATE dbo.HETHONG_HUONGDAN
   SET Ma = 'phien-ban-v2026-12-06-b19', TieuDe = N'Phiên bản v2026.12.06-b19', MoTa = N'Các thay đổi trong phiên bản v2026.12.06-b19.',
       NgaySua = GETDATE(), NguoiSua = 'claude:doiten-b19-1012'
 WHERE Ma = 'phien-ban-v2026-12-10-b2' AND IsDeleted = 0;
SELECT @@ROWCOUNT AS SoDongDoi;
