-- =====================================================================
-- 07_TuDongHachToan.sql — SINH BÚT TOÁN TỰ ĐỘNG từ Tạm ứng, Phiếu chi, Phiếu thu, Bảng lương (Kế toán ↔ các phân hệ)
-- Chỉ lấy chứng từ ĐÃ DUYỆT. Mỗi bút toán gắn chứng từ gốc (ChungTuGocType + ChungTuGocId) → chạy lại không trùng.
-- Đánh dấu NguoiTao = 'TU_DONG' → gỡ toàn bộ bằng lệnh ở cuối file.
-- Quy tắc (chế độ TT200, cùng tài khoản ở TT133):
--   Tạm ứng đã chi (IsDuyet=1, TrangThaiChiId=1): Nợ 141 (tạm ứng lương: Nợ 334) / Có 111
--   Phiếu chi đã duyệt: Nợ 154 (có dự án) | 642 ; Nợ 1331 (VAT) / Có 111 (tiền mặt) | 112 (chuyển khoản)
--   Phiếu thu đã duyệt: Nợ 111 | 112 / Có 131
--   Lương đã duyệt (TrangThaiDuyet >= 2), từng người–tháng: Nợ 642 / Có 334 (tổng thu nhập);
--       Nợ 334 / Có 3383 BHXH, 3384 BHYT, 3386 BHTN, 3382 KPCĐ, 3335 thuế TNCN, 141 trừ tạm ứng, 1388 khấu trừ khác
-- =====================================================================
CREATE OR ALTER PROCEDURE dbo.sp_KT_TuDongHachToan
    @CheDo varchar(10) = 'TT200'
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @KQ TABLE (Loai nvarchar(20), SoButToan int, TongTien decimal(18,2));
    BEGIN TRAN;

    -- ---------- 1. TẠM ỨNG ĐÃ CHI ----------
    DECLARE @TU TABLE (BtId uniqueidentifier, GocId uniqueidentifier, SoCT nvarchar(50), Ngay date, DuAnId uniqueidentifier, Tien decimal(18,2), DienGiai nvarchar(500), Luong bit);
    INSERT INTO @TU
    SELECT NEWID(), t.Id, LEFT(CONCAT('TU-', ISNULL(NULLIF(t.SoTamUng,''), LEFT(CONVERT(varchar(36), t.Id), 8))), 50),
           CAST(ISNULL(t.NgayTamUng, t.NgayTao) AS date),
           CASE WHEN d.Id IS NULL THEN NULL ELSE t.DuAnId END,
           CAST(ISNULL(t.SoTienTamUng,0) AS decimal(18,2)),
           LEFT(CONCAT(N'Tạm ứng: ', ISNULL(t.LyDo, N''), N' — ', ISNULL(t.NguoiYeuCau, N'')), 500),
           ISNULL(t.IsTamUngLuong, 0)
    FROM dbo.DM_QUANLYTAMUNG t LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = t.DuAnId
    WHERE ISNULL(t.isDeleted,0) = 0 AND t.IsDuyet = 1 AND t.TrangThaiChiId = 1 AND ISNULL(t.SoTienTamUng,0) > 0
      AND NOT EXISTS (SELECT 1 FROM dbo.KT_BUTTOAN b WHERE b.ChungTuGocType = 'TAMUNG' AND b.ChungTuGocId = t.Id AND b.IsDeleted = 0);
    INSERT INTO dbo.KT_BUTTOAN (Id, SoChungTu, NgayChungTu, NgayHachToan, DienGiai, CheDo, DuAnId, ChungTuGocId, ChungTuGocType, TongTien, NguoiTao, NgayTao, IsDeleted)
    SELECT BtId, SoCT, Ngay, Ngay, DienGiai, @CheDo, DuAnId, GocId, 'TAMUNG', Tien, 'TU_DONG', GETDATE(), 0 FROM @TU;
    INSERT INTO dbo.KT_BUTTOAN_CHITIET (Id, ButToanId, Dong, TaiKhoanNo, TaiKhoanCo, SoTien, DoiTuongId, DoiTuongType, DuAnId, DienGiai)
    SELECT NEWID(), BtId, 1, CASE WHEN Luong = 1 THEN '334' ELSE '141' END, '111', Tien, GocId, 'TAMUNG', DuAnId, DienGiai FROM @TU;
    INSERT INTO @KQ SELECT N'Tạm ứng', COUNT(*), ISNULL(SUM(Tien),0) FROM @TU;

    -- ---------- 2. PHIẾU CHI ĐÃ DUYỆT ----------
    DECLARE @CHI TABLE (BtId uniqueidentifier, GocId uniqueidentifier, SoCT nvarchar(50), Ngay date, DuAnId uniqueidentifier, TienMat decimal(18,2), ChuyenKhoan decimal(18,2), VAT decimal(18,2), DienGiai nvarchar(500));
    INSERT INTO @CHI
    SELECT NEWID(), c.Id, LEFT(CONCAT('PC-', ISNULL(NULLIF(c.SoPhieu,''), LEFT(CONVERT(varchar(36), c.Id), 8))), 50),
           CAST(ISNULL(c.NgayChungTu, c.NgayTao) AS date),
           CASE WHEN d.Id IS NULL THEN NULL ELSE c.DuAnId END,
           ISNULL(c.ThanhToanTienMat,0), ISNULL(c.ThanhToanChuyenKhoan,0), CAST(ISNULL(c.TienThueVAT,0) AS decimal(18,2)),
           LEFT(CONCAT(N'Chi: ', ISNULL(c.NoiDungChi, c.LyDo)), 500)
    FROM dbo.TAICHINH_QUANLYCHI c LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId
    WHERE ISNULL(c.IsDeleted,0) = 0 AND c.IsDuyet = 1 AND (ISNULL(c.ThanhToanTienMat,0) + ISNULL(c.ThanhToanChuyenKhoan,0)) > 0
      AND NOT EXISTS (SELECT 1 FROM dbo.KT_BUTTOAN b WHERE b.ChungTuGocType = 'PHIEUCHI' AND b.ChungTuGocId = c.Id AND b.IsDeleted = 0);
    INSERT INTO dbo.KT_BUTTOAN (Id, SoChungTu, NgayChungTu, NgayHachToan, DienGiai, CheDo, DuAnId, ChungTuGocId, ChungTuGocType, TongTien, NguoiTao, NgayTao, IsDeleted)
    SELECT BtId, SoCT, Ngay, Ngay, DienGiai, @CheDo, DuAnId, GocId, 'PHIEUCHI', TienMat + ChuyenKhoan, 'TU_DONG', GETDATE(), 0 FROM @CHI;
    INSERT INTO dbo.KT_BUTTOAN_CHITIET (Id, ButToanId, Dong, TaiKhoanNo, TaiKhoanCo, SoTien, DoiTuongId, DoiTuongType, DuAnId, DienGiai)
    SELECT NEWID(), BtId, x.Dong, x.No, x.Co, x.Tien, GocId, 'PHIEUCHI', DuAnId, DienGiai
    FROM @CHI CROSS APPLY (VALUES
        (1, CASE WHEN DuAnId IS NULL THEN '642' ELSE '154' END, '111', TienMat - CASE WHEN TienMat >= VAT THEN VAT ELSE 0 END),
        (2, CASE WHEN DuAnId IS NULL THEN '642' ELSE '154' END, '112', ChuyenKhoan - CASE WHEN TienMat < VAT THEN VAT ELSE 0 END),
        (3, '1331', CASE WHEN TienMat >= VAT THEN '111' ELSE '112' END, VAT)) x(Dong, No, Co, Tien)
    WHERE x.Tien > 0;
    INSERT INTO @KQ SELECT N'Phiếu chi', COUNT(*), ISNULL(SUM(TienMat + ChuyenKhoan),0) FROM @CHI;

    -- ---------- 3. PHIẾU THU ĐÃ DUYỆT ----------
    DECLARE @THU TABLE (BtId uniqueidentifier, GocId uniqueidentifier, SoCT nvarchar(50), Ngay date, DuAnId uniqueidentifier, TienMat decimal(18,2), ChuyenKhoan decimal(18,2), DienGiai nvarchar(500));
    INSERT INTO @THU
    SELECT NEWID(), t.Id, LEFT(CONCAT('PT-', ISNULL(NULLIF(t.SoPhieu,''), LEFT(CONVERT(varchar(36), t.Id), 8))), 50),
           CAST(ISNULL(t.NgayChungTu, t.NgayTao) AS date),
           CASE WHEN d.Id IS NULL THEN NULL ELSE t.DuAnId END,
           CASE WHEN ISNULL(t.SoTienMat,0) + ISNULL(t.SoTienChuyenKhoan,0) > 0 THEN CAST(ISNULL(t.SoTienMat,0) AS decimal(18,2)) ELSE ISNULL(t.TongThu,0) END,
           CAST(ISNULL(t.SoTienChuyenKhoan,0) AS decimal(18,2)),
           LEFT(CONCAT(N'Thu: ', ISNULL(t.NoiDungThu, t.LyDo)), 500)
    FROM dbo.TAICHINH_QUANLYTHU t LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = t.DuAnId
    WHERE ISNULL(t.IsDeleted,0) = 0 AND t.IsDuyet = 1 AND ISNULL(t.TongThu,0) > 0
      AND NOT EXISTS (SELECT 1 FROM dbo.KT_BUTTOAN b WHERE b.ChungTuGocType = 'PHIEUTHU' AND b.ChungTuGocId = t.Id AND b.IsDeleted = 0);
    INSERT INTO dbo.KT_BUTTOAN (Id, SoChungTu, NgayChungTu, NgayHachToan, DienGiai, CheDo, DuAnId, ChungTuGocId, ChungTuGocType, TongTien, NguoiTao, NgayTao, IsDeleted)
    SELECT BtId, SoCT, Ngay, Ngay, DienGiai, @CheDo, DuAnId, GocId, 'PHIEUTHU', TienMat + ChuyenKhoan, 'TU_DONG', GETDATE(), 0 FROM @THU;
    INSERT INTO dbo.KT_BUTTOAN_CHITIET (Id, ButToanId, Dong, TaiKhoanNo, TaiKhoanCo, SoTien, DoiTuongId, DoiTuongType, DuAnId, DienGiai)
    SELECT NEWID(), BtId, x.Dong, x.No, '131', x.Tien, GocId, 'PHIEUTHU', DuAnId, DienGiai
    FROM @THU CROSS APPLY (VALUES (1, '111', TienMat), (2, '112', ChuyenKhoan)) x(Dong, No, Tien) WHERE x.Tien > 0;
    INSERT INTO @KQ SELECT N'Phiếu thu', COUNT(*), ISNULL(SUM(TienMat + ChuyenKhoan),0) FROM @THU;

    -- ---------- 4. LƯƠNG ĐÃ DUYỆT (từng người – tháng) ----------
    DECLARE @L TABLE (BtId uniqueidentifier, GocId uniqueidentifier, NhanSuId uniqueidentifier, SoCT nvarchar(50), Ngay date, TongThuNhap decimal(18,2),
                      Bhxh decimal(18,2), Bhyt decimal(18,2), Bhtn decimal(18,2), CongDoan decimal(18,2), Thue decimal(18,2), TamUng decimal(18,2), KhauTru decimal(18,2), DienGiai nvarchar(500));
    INSERT INTO @L
    SELECT NEWID(), l.Id, l.NhanSuId, LEFT(CONCAT('BL-', l.Nam, RIGHT('0' + CAST(l.Thang AS varchar(2)), 2), '-', ISNULL(n.MaNhanSu, LEFT(CONVERT(varchar(36), l.NhanSuId), 8))), 50),
           EOMONTH(DATEFROMPARTS(l.Nam, l.Thang, 1)), l.TongThuNhap, l.BhxhNlD, l.BhytNlD, l.BhtnNlD, l.CongDoanNlD, l.ThueTncn, l.TamUng, l.KhauTruKhac,
           LEFT(CONCAT(N'Lương tháng ', l.Thang, '/', l.Nam, N' — ', ISNULL(n.HoTen, N'')), 500)
    FROM dbo.HR_BANGLUONG_THANG l LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = l.NhanSuId
    WHERE ISNULL(l.IsDeleted,0) = 0 AND l.TrangThaiDuyet >= 2 AND l.TongThuNhap > 0
      AND NOT EXISTS (SELECT 1 FROM dbo.KT_BUTTOAN b WHERE b.ChungTuGocType = 'LUONG' AND b.ChungTuGocId = l.Id AND b.IsDeleted = 0);
    INSERT INTO dbo.KT_BUTTOAN (Id, SoChungTu, NgayChungTu, NgayHachToan, DienGiai, CheDo, DuAnId, ChungTuGocId, ChungTuGocType, TongTien, NguoiTao, NgayTao, IsDeleted)
    SELECT BtId, SoCT, Ngay, Ngay, DienGiai, @CheDo, NULL, GocId, 'LUONG', TongThuNhap, 'TU_DONG', GETDATE(), 0 FROM @L;
    INSERT INTO dbo.KT_BUTTOAN_CHITIET (Id, ButToanId, Dong, TaiKhoanNo, TaiKhoanCo, SoTien, DoiTuongId, DoiTuongType, DuAnId, DienGiai)
    SELECT NEWID(), BtId, x.Dong, x.No, x.Co, x.Tien, NhanSuId, 'NHANSU', NULL, x.DG
    FROM @L CROSS APPLY (VALUES
        (1, '642', '334', TongThuNhap, N'Chi phí lương phải trả'),
        (2, '334', '3383', Bhxh, N'Trích BHXH người lao động'),
        (3, '334', '3384', Bhyt, N'Trích BHYT người lao động'),
        (4, '334', '3386', Bhtn, N'Trích BHTN người lao động'),
        (5, '334', '3382', CongDoan, N'Kinh phí công đoàn'),
        (6, '334', '3335', Thue, N'Thuế TNCN khấu trừ'),
        (7, '334', '141', TamUng, N'Trừ tạm ứng vào lương'),
        (8, '334', '1388', KhauTru, N'Khấu trừ khác')) x(Dong, No, Co, Tien, DG)
    WHERE x.Tien > 0;
    INSERT INTO @KQ SELECT N'Lương', COUNT(*), ISNULL(SUM(TongThuNhap),0) FROM @L;

    COMMIT;
    SELECT * FROM @KQ;
END
GO

-- Chạy:
EXEC dbo.sp_KT_TuDongHachToan @CheDo = 'TT200';
GO

-- Gỡ TOÀN BỘ bút toán tự động (khi cần làm lại theo quy tắc khác):
-- DELETE ct FROM dbo.KT_BUTTOAN_CHITIET ct JOIN dbo.KT_BUTTOAN b ON b.Id = ct.ButToanId WHERE b.NguoiTao = 'TU_DONG';
-- DELETE FROM dbo.KT_BUTTOAN WHERE NguoiTao = 'TU_DONG';
