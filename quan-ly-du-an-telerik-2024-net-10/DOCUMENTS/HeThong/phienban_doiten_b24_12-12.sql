/* 12/12/2026 — chủ dự án «Đổi _AppVersion sang b24»: bản nháp «Có gì mới» → v2026.12.06-b24 (khớp _AppVersion.cshtml).
   DEV: nháp v2026.12.11-b1 (44 mục) · PROD: nháp v2026.12.11-b2 (43 mục, tập con của DEV; 1 mục chỉ DEV của phiên khác: «Danh mục dùng chung: màn mới gọn…»).
   Chỉ đổi Ma / TieuDe / MoTa, GIỮ NGUYÊN NoiDung từng bên; muốn PROD đủ thì ghi thêm bằng sp_HT_PhienBan_GhiThayDoi @PhienBan='v2026.12.06-b24'.
   Sao lưu _bk_HETHONG_HUONGDAN_b24_20261212 (1 dòng mỗi bên).
   Phục hồi: UPDATE h SET Ma=b.Ma, TieuDe=b.TieuDe, MoTa=b.MoTa FROM dbo.HETHONG_HUONGDAN h JOIN dbo._bk_HETHONG_HUONGDAN_b24_20261212 b ON b.Id=h.Id;
   ĐÃ CHẠY DEV ✓ + PROD ✓ 12/12. */
DECLARE @Nhap VARCHAR(100) = CASE DB_NAME() WHEN 'QUANLYDUAN_2024_DEV' THEN 'phien-ban-v2026-12-11-b1' WHEN 'QUANLYDUAN_2024' THEN 'phien-ban-v2026-12-11-b2' END;
IF EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = 'phien-ban-v2026-12-06-b24' AND IsDeleted = 0)
    THROW 50010, N'Đã có ghi chú b24 — dừng, không ghi đè.', 1;
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = @Nhap AND IsDeleted = 0)
    THROW 50011, N'Không thấy bản nháp cần đổi tên.', 1;
IF OBJECT_ID('dbo._bk_HETHONG_HUONGDAN_b24_20261212') IS NULL
    SELECT * INTO dbo._bk_HETHONG_HUONGDAN_b24_20261212 FROM dbo.HETHONG_HUONGDAN WHERE Ma = @Nhap AND IsDeleted = 0;
UPDATE dbo.HETHONG_HUONGDAN
   SET Ma = 'phien-ban-v2026-12-06-b24', TieuDe = N'Phiên bản v2026.12.06-b24', MoTa = N'Các thay đổi trong phiên bản v2026.12.06-b24.',
       NgaySua = GETDATE(), NguoiSua = 'claude:doiten-b24-1212'
 WHERE Ma = @Nhap AND IsDeleted = 0;
