/* 02/12/2026 — RÀ SOÁT T1–T10 (đã chi): xử lý các điểm RÕ RÀNG. CHỈ PROD, CHỜ NGƯỜI DÙNG DUYỆT. Lịch sử HR_THOIVU_CHITRA_LS (phục hồi theo lần) + sao lưu.
   (A) T10: 18 dòng thời vụ chi TRÙNG (cùng người · STK · số tiền · dự án) — 17 dòng tệp «ck all dự án số hoa new.xlsx» (lô «Mb chưa ck») trùng tệp từng dự án / «ck all … .xlsx»,
       1 dòng «ck all dự án chỉnh lí T10.xlsx» trùng «T10. chi ctv chinh li DHDN moi final.xlsx». Lần gộp trước bỏ sót vì tên không dấu. Tổng 32.623.610 → xoá mềm dòng «ck all», giữ tệp dự án.
       Sau đó đồng bộ lại chi phí dự án T10 (DONGBO_CP).
   (B) T10: 2 dòng «T10. chi ctv số hóa Thuận AN» chưa gán dự án → IB2600446273 (ĐU Lái Thiêu) như 2 dòng cùng tệp.
   (C) T10: dòng lương khoán 0đ của Lê Hữu Vàng (tạo bởi đồng bộ claude-sync, không có trong file) → xoá mềm. */
SET XACT_ABORT ON;
DECLARE @Lan UNIQUEIDENTIFIER = NEWID(), @Nguoi NVARCHAR(100) = N'ceo';
IF OBJECT_ID('dbo._bk_tv_rasoat_t10_20261202') IS NULL SELECT * INTO dbo._bk_tv_rasoat_t10_20261202 FROM dbo.HR_THOIVU_CHITRA WHERE Nam = 2026 AND Thang = 10;
IF OBJECT_ID('dbo._bk_lk_rasoat_t10_20261202') IS NULL SELECT * INTO dbo._bk_lk_rasoat_t10_20261202 FROM dbo.HR_LUONGKHOAN_THANG WHERE Nam = 2026 AND Thang = 10;
-- (A) dòng «ck all» có bản tương ứng ở tệp khác
SELECT t.Id INTO #X FROM dbo.HR_THOIVU_CHITRA t JOIN dbo.HR_LUONG_TEPCHITRA f ON f.Id = t.TepId
WHERE t.Nam = 2026 AND t.Thang = 10 AND t.IsDeleted = 0 AND t.NhanSuId IS NOT NULL
  AND (f.TenFile LIKE N'ck all dự án số hoa new%' OR f.TenFile LIKE N'ck all dự án chỉnh lí T10%')
  AND EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA z JOIN dbo.HR_LUONG_TEPCHITRA fz ON fz.Id = z.TepId
              WHERE z.Id <> t.Id AND z.Nam = 2026 AND z.Thang = 10 AND z.IsDeleted = 0 AND z.NhanSuId = t.NhanSuId AND z.ThanhTien = t.ThanhTien AND z.DuAnId = t.DuAnId
                AND fz.TenFile NOT LIKE N'ck all dự án số hoa new%' AND fz.TenFile NOT LIKE N'ck all dự án chỉnh lí T10%');
IF (SELECT COUNT(*) FROM #X) <> 18 THROW 51911, N'Số dòng trùng khác 18 — dữ liệu đã đổi, dừng.', 1;
BEGIN TRAN;
INSERT dbo.HR_THOIVU_CHITRA_LS (LanId, Bang, RefId, Nam, Thang, ThaoTac, SnapCu, LyDo, Nguoi)
SELECT @Lan, 'TV', t.Id, t.Nam, t.Thang, 'XOA', (SELECT t2.* FROM dbo.HR_THOIVU_CHITRA t2 WHERE t2.Id = t.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
       N'Trùng dòng (tệp tổng hợp «ck all» và tệp dự án cùng người · STK · số tiền) — rà soát 02/12', @Nguoi
FROM dbo.HR_THOIVU_CHITRA t JOIN #X x ON x.Id = t.Id;
UPDATE t SET IsDeleted = 1, NguoiSua = @Nguoi, NgaySua = GETDATE() FROM dbo.HR_THOIVU_CHITRA t JOIN #X x ON x.Id = t.Id;
-- (B)
DECLARE @DA UNIQUEIDENTIFIER = (SELECT Id FROM dbo.DUAN_QUANLYDUAN WHERE MaDuAn = 'IB2600446273');
INSERT dbo.HR_THOIVU_CHITRA_LS (LanId, Bang, RefId, Nam, Thang, ThaoTac, SnapCu, LyDo, Nguoi, Truong)
SELECT @Lan, 'TV', t.Id, t.Nam, t.Thang, 'SUA', (SELECT t2.* FROM dbo.HR_THOIVU_CHITRA t2 WHERE t2.Id = t.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), N'Gán dự án như dòng cùng tệp Thuận AN — rà soát 02/12', @Nguoi, N'DuAnId'
FROM dbo.HR_THOIVU_CHITRA t JOIN dbo.HR_LUONG_TEPCHITRA f ON f.Id = t.TepId WHERE t.Nam = 2026 AND t.Thang = 10 AND t.IsDeleted = 0 AND t.DuAnId IS NULL AND f.TenFile LIKE N'T10. chi ctv số hóa Thuận AN%';
UPDATE t SET DuAnId = @DA, NguoiSua = @Nguoi, NgaySua = GETDATE() FROM dbo.HR_THOIVU_CHITRA t JOIN dbo.HR_LUONG_TEPCHITRA f ON f.Id = t.TepId
WHERE t.Nam = 2026 AND t.Thang = 10 AND t.IsDeleted = 0 AND t.DuAnId IS NULL AND f.TenFile LIKE N'T10. chi ctv số hóa Thuận AN%';
-- (C)
UPDATE k SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @Nguoi, GhiChu = N'[02/12] xoá: dòng 0đ do đồng bộ tạo, không có trong file T10'
FROM dbo.HR_LUONGKHOAN_THANG k JOIN dbo.THONGTINNHANSU n ON n.Id = k.NhanSuId
WHERE k.Nam = 2026 AND k.Thang = 10 AND ISNULL(k.IsDeleted, 0) = 0 AND n.HoTen = N'Lê Hữu Vàng' AND ISNULL(k.TongThucLanh, 0) = 0 AND k.NguoiTao = N'claude-sync';
COMMIT;
DROP TABLE #X;
SELECT LanId = @Lan, TvT10 = (SELECT COUNT(*) FROM dbo.HR_THOIVU_CHITRA WHERE Nam = 2026 AND Thang = 10 AND IsDeleted = 0),
       TienT10 = (SELECT SUM(ThanhTien) FROM dbo.HR_THOIVU_CHITRA WHERE Nam = 2026 AND Thang = 10 AND IsDeleted = 0);
-- sau đó: EXEC dbo.sp_HR_THOIVU_ChiTra @ThamSo = N'{"HanhDong":"DONGBO_CP","Nam":2026,"Thang":10}', @Nguoi = N'ceo';
