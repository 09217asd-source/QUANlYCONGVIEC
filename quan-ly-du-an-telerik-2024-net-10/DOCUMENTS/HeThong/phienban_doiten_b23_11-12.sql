/* 11/12/2026 khuya — chủ dự án «Đổi _AppVersion sang b23»: bản nháp «Có gì mới» → v2026.12.06-b23 (khớp _AppVersion.cshtml).
   DEV: nháp v2026.12.11-b1 (45 mục) · PROD: nháp v2026.12.11-b3 (43 mục, tập con của DEV, 43 mục chung giống hệt; 2 mục chỉ DEV của phiên khác:
   «Trang chấm công dự án của người lao động (quét QR / Chấm công của tôi)», «Thông báo phiên bản mới gọn»).
   Chỉ đổi Ma / TieuDe / MoTa, GIỮ NGUYÊN NoiDung từng bên; muốn PROD đủ thì ghi thêm bằng sp_HT_PhienBan_GhiThayDoi @PhienBan='v2026.12.06-b23'.
   Sao lưu _bk_HETHONG_HUONGDAN_b23_20261211 (1 dòng mỗi bên).
   Phục hồi: UPDATE h SET Ma=b.Ma, TieuDe=b.TieuDe, MoTa=b.MoTa FROM dbo.HETHONG_HUONGDAN h JOIN dbo._bk_HETHONG_HUONGDAN_b23_20261211 b ON b.Id=h.Id;
   ĐÃ CHẠY DEV ✓ + PROD ✓ 11/12 khuya. */
DECLARE @Nhap VARCHAR(100) = CASE DB_NAME() WHEN 'QUANLYDUAN_2024_DEV' THEN 'phien-ban-v2026-12-11-b1' WHEN 'QUANLYDUAN_2024' THEN 'phien-ban-v2026-12-11-b3' END;
IF EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = 'phien-ban-v2026-12-06-b23' AND IsDeleted = 0)
    THROW 50010, N'Đã có ghi chú b23 — dừng, không ghi đè.', 1;
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = @Nhap AND IsDeleted = 0)
    THROW 50011, N'Không thấy bản nháp cần đổi tên.', 1;
IF OBJECT_ID('dbo._bk_HETHONG_HUONGDAN_b23_20261211') IS NULL
    SELECT * INTO dbo._bk_HETHONG_HUONGDAN_b23_20261211 FROM dbo.HETHONG_HUONGDAN WHERE Ma = @Nhap AND IsDeleted = 0;
UPDATE dbo.HETHONG_HUONGDAN
   SET Ma = 'phien-ban-v2026-12-06-b23', TieuDe = N'Phiên bản v2026.12.06-b23', MoTa = N'Các thay đổi trong phiên bản v2026.12.06-b23.',
       NgaySua = GETDATE(), NguoiSua = 'claude:doiten-b23-1112'
 WHERE Ma = @Nhap AND IsDeleted = 0;
