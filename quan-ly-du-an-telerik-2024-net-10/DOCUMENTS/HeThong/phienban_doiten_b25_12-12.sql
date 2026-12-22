/* 12/12/2026 — chủ dự án «Ghi phiên bản trong phiên khác»: bản nháp «Có gì mới» v2026.12.12-b1 → v2026.12.06-b25 (khớp _AppVersion.cshtml).
   DEV: nháp v2026.12.12-b1 (27 mục) · PROD: nháp v2026.12.12-b1 (26 mục). Không có nháp trùng, không mất mục.
   Khác nhau:
   - Chỉ DEV (2 mục, SQL CHƯA chạy PROD → KHÔNG chép):
       «Tuân thủ chấm công dự án vào điểm tháng (từ 12/2026)» — tuanthu_dot3_kpi_12-12.sql (PROD chưa có fn_CL_TuanThuCC_DiemThang)
       «Rà soát quyền theo quý» — rasoat_quyen_quy_12-12.sql (PROD chưa có sp_HT_RaSoatQuyen / bảng HT_RASOAT*)
     → khi chạy PROD các tệp đó thì ghi thêm bằng sp_HT_PhienBan_GhiThayDoi @PhienBan='v2026.12.06-b25'.
   - Chỉ PROD (1 mục): «Chính sách thưởng: tab mới trong Điểm đánh giá & KPI» — ở DEV mục này đã nằm trong b24 (không thiếu, chỉ khác bản).
   Chỉ đổi Ma / TieuDe / MoTa, GIỮ NGUYÊN NoiDung từng bên.
   Sao lưu _bk_HETHONG_HUONGDAN_b25_20261212 (1 dòng mỗi bên).
   Phục hồi: UPDATE h SET Ma=b.Ma, TieuDe=b.TieuDe, MoTa=b.MoTa FROM dbo.HETHONG_HUONGDAN h JOIN dbo._bk_HETHONG_HUONGDAN_b25_20261212 b ON b.Id=h.Id;
   Trạng thái: xem dòng cuối tệp. */
DECLARE @Nhap VARCHAR(100) = 'phien-ban-v2026-12-12-b1';
IF EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = 'phien-ban-v2026-12-06-b25' AND IsDeleted = 0)
    THROW 50010, N'Đã có ghi chú b25 — dừng, không ghi đè.', 1;
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = @Nhap AND IsDeleted = 0)
    THROW 50011, N'Không thấy bản nháp cần đổi tên.', 1;
IF (SELECT COUNT(*) FROM dbo.HETHONG_HUONGDAN WHERE Ma = @Nhap AND IsDeleted = 0) > 1
    THROW 50012, N'Có nhiều hơn một bản nháp cùng mã — dừng.', 1;
IF OBJECT_ID('dbo._bk_HETHONG_HUONGDAN_b25_20261212') IS NULL
    SELECT * INTO dbo._bk_HETHONG_HUONGDAN_b25_20261212 FROM dbo.HETHONG_HUONGDAN WHERE Ma = @Nhap AND IsDeleted = 0;
UPDATE dbo.HETHONG_HUONGDAN
   SET Ma = 'phien-ban-v2026-12-06-b25', TieuDe = N'Phiên bản v2026.12.06-b25', MoTa = N'Các thay đổi trong phiên bản v2026.12.06-b25.',
       NgaySua = GETDATE(), NguoiSua = 'claude:doiten-b25-1212'
 WHERE Ma = @Nhap AND IsDeleted = 0;
/* ĐÃ CHẠY DEV ✓ + PROD ✓ 12/12 (DEV 27 mục md5 9903DFC9, PROD 26 mục md5 CA7578EB — NoiDung không đổi). */
