/* =====================================================================================================================
   03/12/2026 — CHI PHÍ DỰ ÁN: MỘT NGUỒN DÙNG CHUNG (liên thông, không trùng, không rời rạc)
   Trước đây mỗi báo cáo tự cộng một tập bảng khác nhau → cùng 1 dự án mỗi màn một con số:
     · Lãi/lỗ (sp_DUAN_LaiLo_GetList): tự chi + phiếu chi + tạm ứng(công tác) + định kỳ + phân bổ lương — THIẾU đề nghị TT, tiền công thời vụ, ghi nhận thực tế
     · Điều hành tài chính: tự chi + đề nghị TT + tạm ứng + phiếu chi + định kỳ + lương — THIẾU tiền công thời vụ, ghi nhận thực tế
     · Dashboard: tạm ứng + thanh toán tạm ứng + phiếu chi; QLDA 360: bảng giải ngân riêng (trống)
   fn_DUAN_ChiPhiThucTe(@tu, @den): MỌI khoản chi thực tế gắn dự án, mỗi dòng 1 khoản có Nguon + link tới màn nhập gốc.
     Nguon: TUCHI (chi trực tiếp / CTV) · THOIVU (tiền công thời vụ theo chứng từ) · DNTT (đề nghị thanh toán đã duyệt, chưa lập phiếu chi)
            CONGTAC (tạm ứng công tác đã chi: đã quyết toán → số quyết toán, chưa → số tạm ứng; trừ tạm ứng lương)
            PHIEUCHI (phiếu chi tài chính) · GHINHAN (ghi nhận chi phí thực tế theo kế hoạch) · THUCHIEN (QLDA 360) · DINHKY (server/license, chia tháng)
     Chống trùng: đề nghị TT / tạm ứng đã lập PHIẾU CHI (TAICHINH_QUANLYCHI.ChungTuId) chỉ tính ở phiếu chi.
     TinhVao = 0: chứng từ tiền công thời vụ của tháng-dự án ĐÃ có bảng lương thời vụ (tự chi «thoivu-chitra») — chỉ là minh chứng, không cộng lại.
     NghiTrung = 1: cần người dùng xác nhận (tự chi trùng số tiền với chứng từ thời vụ; ghi nhận thực tế cùng tháng-dự án đã có tự chi) — KHÔNG tự loại.
   Lương nhân sự phân bổ theo giờ công (DUAN_PHANBO_CHIPHINHANSU / sp_DUAN_PhanBoChiPhiNhanSu_Tinh) giữ nguyên ở các báo cáo (tính theo tháng).
   sp_DUAN_ChiPhi_DoiChieu: tổng theo dự án × nguồn + dòng chi tiết + nghi trùng (màn «Đối chiếu chi phí»).
   CREATE OR ALTER — y hệt DEV + PROD.
   ===================================================================================================================== */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_ChiPhiThucTe (@tu DATE, @den DATE)
RETURNS TABLE
AS RETURN
(
    WITH thang AS (   -- các tháng trong khoảng (cho chi phí định kỳ)
        SELECT DATEFROMPARTS(YEAR(@tu), MONTH(@tu), 1) T
        UNION ALL SELECT DATEADD(MONTH, 1, T) FROM thang WHERE DATEADD(MONTH, 1, T) <= @den
    ),
    phieu AS (SELECT ChungTuId FROM dbo.TAICHINH_QUANLYCHI WHERE ISNULL(IsDeleted, 0) = 0 AND ChungTuId IS NOT NULL),
    tv AS (SELECT DuAnId, Nam, Thang, SUM(SoTien) SoTien FROM dbo.HR_CHIPHI_DUAN_NHANSU WHERE ISNULL(IsDeleted, 0) = 0 GROUP BY DuAnId, Nam, Thang),
    luongTV AS (SELECT DISTINCT DuAnId, YEAR(NgayChi) Nam, MONTH(NgayChi) Thang FROM dbo.DUAN_CHIPHI_TUCHI WHERE ISNULL(IsDeleted, 0) = 0 AND GhiChu = 'thoivu-chitra'),
    tuChiThang AS (SELECT DISTINCT DuAnId, YEAR(NgayChi) Nam, MONTH(NgayChi) Thang FROM dbo.DUAN_CHIPHI_TUCHI WHERE ISNULL(IsDeleted, 0) = 0),
    ds AS (
        SELECT c.DuAnId, CAST(c.NgayChi AS DATE) Ngay, 'TUCHI' Nguon, CAST(c.Id AS VARCHAR(36)) NguonId, CAST(ISNULL(c.SoTien, 0) AS DECIMAL(18, 0)) SoTien,
               LEFT(c.NoiDungChi, 500) NoiDung, N'Đã chi' TrangThai, '/ChiPhiDuAn/Index' Url,
               CASE WHEN ISNULL(c.GhiChu, '') <> 'thoivu-chitra' AND EXISTS (SELECT 1 FROM tv WHERE tv.DuAnId = c.DuAnId AND tv.Nam = YEAR(c.NgayChi) AND tv.Thang = MONTH(c.NgayChi) AND tv.SoTien = c.SoTien) THEN 1 ELSE 0 END NghiTrung, 1 TinhVao
        FROM dbo.DUAN_CHIPHI_TUCHI c WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.DuAnId IS NOT NULL AND c.NgayChi >= @tu AND c.NgayChi < DATEADD(DAY, 1, @den)
        UNION ALL
        SELECT h.DuAnId, EOMONTH(DATEFROMPARTS(h.Nam, h.Thang, 1)), 'THOIVU', CAST(h.Id AS VARCHAR(36)), CAST(ISNULL(h.SoTien, 0) AS DECIMAL(18, 0)),
               LEFT(CONCAT(N'Tiền công ', h.Khoan, N' ', h.Thang, N'/', h.Nam, ISNULL(N' — ' + h.GhiChu, N'')), 500), CASE WHEN EXISTS (SELECT 1 FROM luongTV l WHERE l.DuAnId = h.DuAnId AND l.Nam = h.Nam AND l.Thang = h.Thang) THEN N'Chứng từ · đã nằm trong bảng lương thời vụ' ELSE N'Theo chứng từ' END, '/BangLuong/Index', 0,
               CASE WHEN EXISTS (SELECT 1 FROM luongTV l WHERE l.DuAnId = h.DuAnId AND l.Nam = h.Nam AND l.Thang = h.Thang) THEN 0 ELSE 1 END
        FROM dbo.HR_CHIPHI_DUAN_NHANSU h WHERE ISNULL(h.IsDeleted, 0) = 0 AND h.DuAnId IS NOT NULL
          AND DATEFROMPARTS(h.Nam, h.Thang, 1) >= DATEFROMPARTS(YEAR(@tu), MONTH(@tu), 1) AND DATEFROMPARTS(h.Nam, h.Thang, 1) <= @den
        UNION ALL
        SELECT x.DuAnId, CAST(COALESCE(x.NgayDeNghi, x.NgayTao) AS DATE), 'DNTT', CAST(x.Id AS VARCHAR(36)), CAST(ISNULL(x.SoTienThanhToan, 0) AS DECIMAL(18, 0)),
               LEFT(ISNULL(x.LyDo, x.GhiChu), 500), CASE WHEN x.TrangThaiChiId = 1 THEN N'Đã chi' ELSE N'Đã duyệt · chưa chi' END, '/QuanLyDeNghiThanhToan/Index', 0, 1
        FROM dbo.DM_QUANLYDENGHITHANHTOAN x WHERE ISNULL(x.isDeleted, 0) = 0 AND x.IsDuyet = 1 AND x.DuAnId IS NOT NULL
          AND NOT EXISTS (SELECT 1 FROM phieu p WHERE p.ChungTuId = x.Id)
          AND COALESCE(x.NgayDeNghi, x.NgayTao) >= @tu AND COALESCE(x.NgayDeNghi, x.NgayTao) < DATEADD(DAY, 1, @den)
        UNION ALL
        SELECT u.DuAnId, CAST(COALESCE(u.NgayTamUng, u.NgayTao) AS DATE), 'CONGTAC', CAST(u.Id AS VARCHAR(36)),
               CAST(CASE WHEN qt.SoQT IS NOT NULL THEN qt.SoQT ELSE ISNULL(u.SoTienTamUng, 0) END AS DECIMAL(18, 0)),
               LEFT(ISNULL(u.LyDo, u.GhiChu), 500), CASE WHEN qt.SoQT IS NOT NULL THEN N'Đã quyết toán' ELSE N'Tạm ứng · chưa quyết toán' END, '/QuanLyTamUng/Index', 0, 1
        FROM dbo.DM_QUANLYTAMUNG u
        OUTER APPLY (SELECT SUM(ISNULL(t.SoTienThanhToanTamUngDeNghi, 0)) SoQT FROM dbo.DM_QUANLYTHANHTOANTAMUNG t WHERE t.TamUngId = u.Id AND ISNULL(t.isDeleted, 0) = 0 AND t.IsDuyet = 1) qt
        WHERE ISNULL(u.isDeleted, 0) = 0 AND u.IsDuyet = 1 AND u.TrangThaiChiId = 1 AND ISNULL(u.IsTamUngLuong, 0) = 0 AND u.DuAnId IS NOT NULL
          AND NOT EXISTS (SELECT 1 FROM phieu p WHERE p.ChungTuId = u.Id)
          AND COALESCE(u.NgayTamUng, u.NgayTao) >= @tu AND COALESCE(u.NgayTamUng, u.NgayTao) < DATEADD(DAY, 1, @den)
        UNION ALL
        SELECT c.DuAnId, CAST(COALESCE(c.NgayChungTu, c.NgayThu, c.NgayTao) AS DATE), 'PHIEUCHI', CAST(c.Id AS VARCHAR(36)), CAST(ISNULL(c.TongTien, 0) AS DECIMAL(18, 0)),
               LEFT(ISNULL(c.NoiDungChi, c.LyDo), 500), ISNULL(N'Phiếu ' + c.SoPhieu, N'Phiếu chi'), '/QuanLyChi/Index', 0, 1
        FROM dbo.TAICHINH_QUANLYCHI c WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.DuAnId IS NOT NULL
          AND COALESCE(c.NgayChungTu, c.NgayThu, c.NgayTao) >= @tu AND COALESCE(c.NgayChungTu, c.NgayThu, c.NgayTao) < DATEADD(DAY, 1, @den)
        UNION ALL
        SELECT kh.DuAnId, CAST(k.NgayChi AS DATE), 'GHINHAN', CAST(k.Id AS VARCHAR(36)), CAST(ISNULL(k.ThanhTienThucTe, 0) AS DECIMAL(18, 0)),
               LEFT(ISNULL(k.NoiDungChi, k.TenNhomViec), 500), ISNULL(k.TenNguon, N'Ghi nhận thực tế'), '/GhiNhanChiPhiThucTeDuAn/Index',
               CASE WHEN EXISTS (SELECT 1 FROM tuChiThang t WHERE t.DuAnId = kh.DuAnId AND t.Nam = YEAR(k.NgayChi) AND t.Thang = MONTH(k.NgayChi)) THEN 1 ELSE 0 END, 1
        FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = k.KeHoachId AND ISNULL(kh.IsDeleted, 0) = 0
        WHERE k.NgayChi >= @tu AND k.NgayChi < DATEADD(DAY, 1, @den)
        UNION ALL
        SELECT t.DuAnId, @den, 'THUCHIEN', CAST(t.Id AS VARCHAR(36)), CAST(ISNULL(t.ThanhTien, 0) AS DECIMAL(18, 0)), LEFT(t.NoiDung, 500), N'QLDA 360', '/QuanLyDuAn/Index', 0, 1
        FROM dbo.DUAN_QUANLYDUAN_CHIPHITHUCHIEN t   -- bảng không có ngày: tính vào cuối kỳ xem
        UNION ALL
        SELECT c.DuAnId, EOMONTH(th.T), 'DINHKY', CAST(c.Id AS VARCHAR(36)),
               CAST(ROUND(CASE WHEN c.ChuKyThang = 0 THEN c.SoTienNguyenTe ELSE c.SoTienNguyenTe / NULLIF(c.ChuKyThang, 0) END * COALESCE(c.TyGia, dbo.fn_TyGia(c.MaTienTe, th.T), 1), 0) AS DECIMAL(18, 0)),
               LEFT(ISNULL(c.TenChiPhi, c.LoaiChiPhi), 500), N'Định kỳ', '/DashBoardTaiChinh#dinh-ky', 0, 1
        FROM dbo.DUAN_CHIPHI_DINHKY c JOIN thang th ON th.T >= DATEFROMPARTS(YEAR(c.TuNgay), MONTH(c.TuNgay), 1)
             AND (c.ChuKyThang <> 0 OR th.T = DATEFROMPARTS(YEAR(c.TuNgay), MONTH(c.TuNgay), 1)) AND (c.DenNgay IS NULL OR th.T <= c.DenNgay)
        WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.IsActived = 1
    )
    SELECT * FROM ds
);
GO

-- Đối chiếu: tổng theo dự án × nguồn (+ so với cách tính cũ của Lãi/lỗ) và chi tiết từng khoản
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_ChiPhi_DoiChieu
    @iUserName VARCHAR(256) = NULL, @iTu DATE = NULL, @iDen DATE = NULL, @iDuAnId UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @iTu = ISNULL(@iTu, '2020-01-01'); SET @iDen = ISNULL(@iDen, CAST(GETDATE() AS DATE));
    SELECT * INTO #c FROM dbo.fn_DUAN_ChiPhiThucTe(@iTu, @iDen) WHERE (@iDuAnId IS NULL OR DuAnId = @iDuAnId) OPTION (MAXRECURSION 1000);

    SELECT CAST(d.Id AS VARCHAR(36)) DuAnId, d.MaDuAn, d.TenDuAn,
           SUM(CASE WHEN c.Nguon = 'TUCHI' THEN c.SoTien END) TuChi, SUM(CASE WHEN c.Nguon = 'THOIVU' AND c.TinhVao = 1 THEN c.SoTien END) ThoiVu,
           SUM(CASE WHEN c.Nguon = 'DNTT' THEN c.SoTien END) DeNghiTT, SUM(CASE WHEN c.Nguon = 'CONGTAC' THEN c.SoTien END) CongTac,
           SUM(CASE WHEN c.Nguon = 'PHIEUCHI' THEN c.SoTien END) PhieuChi, SUM(CASE WHEN c.Nguon = 'GHINHAN' THEN c.SoTien END) GhiNhan,
           SUM(CASE WHEN c.Nguon = 'THUCHIEN' THEN c.SoTien END) ThucHien360, SUM(CASE WHEN c.Nguon = 'DINHKY' THEN c.SoTien END) DinhKy,
           SUM(CASE WHEN c.TinhVao = 1 THEN c.SoTien END) TongThucTe,
           SUM(CASE WHEN c.TinhVao = 0 THEN c.SoTien END) MinhChungDaGop,
           -- cách cộng cũ của Lãi/lỗ (tự chi + phiếu chi + công tác + định kỳ) để thấy phần trước đây bị thiếu
           SUM(CASE WHEN c.Nguon IN ('TUCHI', 'PHIEUCHI', 'CONGTAC', 'DINHKY') THEN c.SoTien END) TheoLaiLoCu,
           SUM(CASE WHEN c.NghiTrung = 1 THEN c.SoTien END) NghiTrung, COUNT(*) SoKhoan
    FROM #c c JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId
    GROUP BY d.Id, d.MaDuAn, d.TenDuAn
    ORDER BY SUM(CASE WHEN c.TinhVao = 1 THEN c.SoTien END) DESC;

    SELECT CAST(c.DuAnId AS VARCHAR(36)) DuAnId, d.MaDuAn, c.Ngay, c.Nguon, c.NguonId, c.SoTien, c.NoiDung, c.TrangThai, c.Url, c.NghiTrung, c.TinhVao
    FROM #c c JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId
    ORDER BY c.Ngay DESC, d.MaDuAn;
END
GO
