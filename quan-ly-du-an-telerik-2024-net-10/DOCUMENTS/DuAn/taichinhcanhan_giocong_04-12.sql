/* 04/12/2026 — SỬA LỖI sp_TaiChinhCaNhan: dòng phân bổ chi thưởng để «số giờ tự động» (DUAN_CHITHUONG_NGUOI.SoGio NULL) bị tính 0 giờ
   → thưởng cá nhân 0 trong Tài chính cá nhân, trong khi màn chi tiết (sp_DUAN_ChiThuong_ChiTiet) lấy giờ công thật.
   Nay lấy giờ công cùng nguồn, cùng kỳ (fn_DUAN_GioCong_ThongKe 01/01/2025 → hôm nay) → hai màn ra cùng số. Dựa trên bản trong chithuong_tre_tru_04-12.sql.
   ĐÃ CHẠY DEV + PROD 04/12/2026 (đối chiếu DEV 12/12 người khớp màn chi tiết; PROD chạy theo lời chủ dự án «Chạy lên PROD»). */
CREATE OR ALTER PROCEDURE dbo.sp_TaiChinhCaNhan
    @iTaiKhoanId UNIQUEIDENTIFIER, @iNam INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ns UNIQUEIDENTIFIER = (SELECT TOP 1 NhanSuId FROM dbo.fn_DUAN_TaiKhoanNhanSu() WHERE TaiKhoanId = @iTaiKhoanId);
    -- 12 tháng
    ;WITH th AS (SELECT 1 Thang UNION ALL SELECT Thang + 1 FROM th WHERE Thang < 12)
    SELECT th.Thang, b.TongThuNhap, b.ThucLinh, b.TamUng, b.TrangThaiDuyet,
           CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_TRALUONG_THANG r WHERE r.NhanSuId = @ns AND r.Nam = @iNam AND r.Thang = th.Thang AND ISNULL(r.IsDeleted, 0) = 0)
                       OR ISNULL(b.TrangThaiDuyet, 0) >= 3 THEN 1 ELSE 0 END AS BIT) DaNhan
    INTO #l
    FROM th OUTER APPLY (SELECT TOP 1 * FROM dbo.HR_BANGLUONG_THANG x WHERE x.NhanSuId = @ns AND x.Nam = @iNam AND x.Thang = th.Thang AND ISNULL(x.IsDeleted, 0) = 0 ORDER BY x.NgayTao DESC) b;

    -- thưởng dự án (phân bổ đã lập), tính lại như sp_DUAN_ChiThuong_ChiTiet cho đúng người
    SELECT ch.Id ChiThuongId, ch.DuAnId, da.MaDuAn, da.TenDuAn, ch.TrangThai,
           COALESCE(ch.QuyA, CAST(ROUND(dbo.fn_DUAN_ThucThu(ch.DuAnId) * COALESCE(ch.TyLeA,
                (SELECT TOP 1 q.TyLeTrichRieng FROM dbo.DUAN_QUYTHUONG_CAUHINH q WHERE q.DuAnId = ch.DuAnId AND ISNULL(q.IsDeleted, 0) = 0 AND q.TyLeTrichRieng IS NOT NULL ORDER BY q.HieuLucTu DESC),
                (SELECT TOP 1 TRY_CAST(JSON_VALUE(ThamSoJson, '$.quy.tyLeTrichMacDinh') AS DECIMAL(9, 4)) FROM dbo.fn_DIEMTHANG_CauHinh(GETDATE())), 10) / 100.0, 0) AS DECIMAL(18, 0))) A
    INTO #ch
    FROM dbo.DUAN_CHITHUONG ch JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = ch.DuAnId
    WHERE ch.IsDeleted = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_CHITHUONG_NGUOI n WHERE n.ChiThuongId = ch.Id AND n.IsDeleted = 0 AND n.TaiKhoanId = @iTaiKhoanId);
    -- 04/12 (sửa lỗi): dòng để «số giờ tự động» (SoGio NULL) lấy giờ công như sp_DUAN_ChiThuong_ChiTiet (fn_DUAN_GioCong_ThongKe 01/01/2025 → hôm nay), trước đây bị tính 0
    SELECT g.DuAnId, g.TaiKhoanId, SUM(g.SoGio) SoGio INTO #gc
    FROM dbo.fn_DUAN_GioCong_ThongKe('2025-01-01', CAST(GETDATE() AS DATE)) g
    WHERE g.TaiKhoanId IS NOT NULL AND g.DuAnId IN (SELECT DuAnId FROM #ch) GROUP BY g.DuAnId, g.TaiKhoanId;
    SELECT n.ChiThuongId, n.TaiKhoanId, n.VaiTro, n.LaQuanLy, n.TyLeQuanLy, COALESCE(n.SoGio, gc.SoGio, 0) SoGio, ISNULL(n.MucPhucTap, 0) MucPhucTap, ISNULL(n.DaTamUng, 0) DaTamUng, n.TyLeTre
    INTO #n FROM dbo.DUAN_CHITHUONG_NGUOI n JOIN #ch c ON c.ChiThuongId = n.ChiThuongId LEFT JOIN #gc gc ON gc.DuAnId = c.DuAnId AND gc.TaiKhoanId = n.TaiKhoanId WHERE n.IsDeleted = 0;
    SELECT c.*, x.VaiTro, x.LaQuanLy, x.DaTamUng,
           CAST(ROUND(CASE WHEN x.LaQuanLy = 1 THEN c.A * ISNULL(x.TyLeQuanLy, 0) / 100.0
                           WHEN s.DiemTH = 0 THEN 0 ELSE c.A * (1 - s.TlQL / 100.0) * x.SoGio * x.MucPhucTap / s.DiemTH END, 0) AS DECIMAL(18, 0)) ThanhTien,
           COALESCE(x.TyLeTre, dbo.fn_DUAN_TyLeTreGoiY(c.DuAnId, @iTaiKhoanId), 0) TyLeTre
    INTO #t
    FROM #ch c JOIN #n x ON x.ChiThuongId = c.ChiThuongId AND x.TaiKhoanId = @iTaiKhoanId
    CROSS APPLY (SELECT ISNULL(SUM(CASE WHEN LaQuanLy = 1 THEN ISNULL(TyLeQuanLy, 0) END), 0) TlQL, ISNULL(SUM(CASE WHEN LaQuanLy = 0 THEN SoGio * MucPhucTap END), 0) DiemTH
                 FROM #n WHERE ChiThuongId = c.ChiThuongId) s;
    -- 04/12: trừ trễ hạn như sp_DUAN_ChiThuong_ChiTiet (Thành tiền = Thưởng − Thưởng × % trễ)
    UPDATE #t SET ThanhTien = ThanhTien - CAST(ROUND(ThanhTien * TyLeTre / 100.0, 0) AS DECIMAL(18, 0));

    SELECT (SELECT SUM(ISNULL(TongThuNhap, 0)) FROM #l) LuongNam, (SELECT SUM(ISNULL(TongThuNhap, 0)) FROM #l WHERE DaNhan = 1) LuongDaNhan,
           (SELECT SUM(ThanhTien) FROM #t) ThuongKeHoach,
           (SELECT SUM(CASE WHEN TrangThai = 2 THEN ThanhTien ELSE DaTamUng END) FROM #t) ThuongDaNhan,
           (SELECT SUM(DaTamUng) FROM #t) ThuongDaTamUng,
           (SELECT SUM(ThanhTien) - SUM(CASE WHEN TrangThai = 2 THEN ThanhTien ELSE DaTamUng END) FROM #t) ThuongConLai,
           (SELECT LTRIM(CONCAT(HoLot, N' ', Ten)) FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId) HoTen, @iNam Nam;
    SELECT * FROM #l ORDER BY Thang;
    SELECT MaDuAn, TenDuAn, VaiTro, LaQuanLy, TrangThai, ThanhTien, DaTamUng, ThanhTien - DaTamUng ConLai, DuAnId FROM #t ORDER BY LaQuanLy, ThanhTien DESC;
END
GO
