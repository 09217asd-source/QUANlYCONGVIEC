/* 11/12/2026 chiều — chủ dự án «Đổi _AppVersion sang b22»: bản nháp «Có gì mới» → v2026.12.06-b22 (khớp _AppVersion.cshtml).
   DEV: nháp v2026.12.11-b1 (34 mục) · PROD: nháp v2026.12.11-b2 (24 mục, là tập con của DEV; 10 mục chỉ DEV là chức năng phiên khác
   — Tổng quan Leader/QLDA/Trưởng phòng/Toàn công ty, Việc của tôi bố cục mới, Giao việc, Báo cáo nhanh, Mọi giao diện cùng một chuẩn,
   2 mục Thông báo «Đóng tất cả»). Chỉ đổi Ma / TieuDe / MoTa, GIỮ NGUYÊN NoiDung từng bên; muốn PROD đủ thì ghi thêm bằng sp_HT_PhienBan_GhiThayDoi.
   Chạy: tham số @Nhap = mã nháp của bên đang chạy (DEV 'phien-ban-v2026-12-11-b1', PROD 'phien-ban-v2026-12-11-b2').
   Sao lưu _bk_HETHONG_HUONGDAN_b22_20261211 (1 dòng mỗi bên).
   Phục hồi: UPDATE h SET Ma=b.Ma, TieuDe=b.TieuDe, MoTa=b.MoTa FROM dbo.HETHONG_HUONGDAN h JOIN dbo._bk_HETHONG_HUONGDAN_b22_20261211 b ON b.Id=h.Id; */
DECLARE @Nhap VARCHAR(100) = CASE DB_NAME() WHEN 'QUANLYDUAN_2024_DEV' THEN 'phien-ban-v2026-12-11-b1' WHEN 'QUANLYDUAN_2024' THEN 'phien-ban-v2026-12-11-b2' END;
IF EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = 'phien-ban-v2026-12-06-b22' AND IsDeleted = 0)
    THROW 50010, N'Đã có ghi chú b22 — dừng, không ghi đè.', 1;
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = @Nhap AND IsDeleted = 0)
    THROW 50011, N'Không thấy bản nháp cần đổi tên.', 1;
IF OBJECT_ID('dbo._bk_HETHONG_HUONGDAN_b22_20261211') IS NULL
    SELECT * INTO dbo._bk_HETHONG_HUONGDAN_b22_20261211 FROM dbo.HETHONG_HUONGDAN WHERE Ma = @Nhap AND IsDeleted = 0;
UPDATE dbo.HETHONG_HUONGDAN
   SET Ma = 'phien-ban-v2026-12-06-b22', TieuDe = N'Phiên bản v2026.12.06-b22', MoTa = N'Các thay đổi trong phiên bản v2026.12.06-b22.',
       NgaySua = GETDATE(), NguoiSua = 'claude:doiten-b22-1112'
 WHERE Ma = @Nhap AND IsDeleted = 0;
