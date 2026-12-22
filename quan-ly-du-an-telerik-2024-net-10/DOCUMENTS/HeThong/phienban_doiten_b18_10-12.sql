/* 10/12/2026 — chủ dự án «Đổi _AppVersion sang b18»: bản nháp «Có gì mới» của ngày 10/12 (DEV v2026.12.10-b2, PROD v2026.12.10-b1 —
   tên nháp khác nhau vì mỗi bên ghi vào nháp mới nhất của nó) → đổi tên thành v2026.12.06-b18 (khớp _AppVersion.cshtml). Chỉ đổi Ma / TieuDe / MoTa.
   Trước khi đổi đã bổ sung chéo bằng sp_HT_PhienBan_GhiThayDoi cho hai bên đủ cùng mục (PROD +4 mục Chấm công, DEV +1 mục «Thiếu chấm công trừ điểm»).
   Đã chạy: DEV + PROD 10/12. Phục hồi: UPDATE h SET Ma=b.Ma, TieuDe=b.TieuDe, MoTa=b.MoTa, NoiDung=b.NoiDung FROM dbo.HETHONG_HUONGDAN h JOIN dbo._bk_HETHONG_HUONGDAN_b18_20261210 b ON b.Id=h.Id; */
IF EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = 'phien-ban-v2026-12-06-b18' AND IsDeleted = 0)
    THROW 50010, N'Đã có ghi chú b18 — dừng, không ghi đè.', 1;
DECLARE @nhap varchar(100) = (SELECT TOP 1 Ma FROM dbo.HETHONG_HUONGDAN WHERE Ma IN ('phien-ban-v2026-12-10-b2', 'phien-ban-v2026-12-10-b1') AND IsDeleted = 0 ORDER BY Ma DESC);
IF @nhap IS NULL THROW 50011, N'Không thấy bản nháp 10/12.', 1;
UPDATE dbo.HETHONG_HUONGDAN
   SET Ma = 'phien-ban-v2026-12-06-b18', TieuDe = N'Phiên bản v2026.12.06-b18', MoTa = N'Các thay đổi trong phiên bản v2026.12.06-b18.',
       NgaySua = GETDATE(), NguoiSua = 'claude:doiten-b18-1012'
 WHERE Ma = @nhap AND IsDeleted = 0;
SELECT @nhap AS TuNhap, @@ROWCOUNT AS SoDongDoi;
