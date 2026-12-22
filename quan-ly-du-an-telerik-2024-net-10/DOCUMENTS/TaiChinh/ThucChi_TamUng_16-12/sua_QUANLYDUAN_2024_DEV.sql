-- Sinh bằng sinh.py từ định nghĩa đang chạy của QUANLYDUAN_2024_DEV. Đã chạy: xem HANDOFF.md
SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
/* 06/12 tối: CONGTAC đã quyết toán = tạm ứng + chi thêm − thu hồi (DOCUMENTS/TaiChinh/khcp_tamung_06-12.sql; bản trước: _saoluu_fn_DUAN_ChiPhiThucTe_truoc_tamung_06-12.sql).
   06/12: + nguồn TAISAN (thiết bị giao dự án, một lần khi giao) + XE (chi phí phát sinh giao xe) — DOCUMENTS/DuAn/chiphi_taisan_xe_06-12.sql.
   05/12: hàm chi phí dùng chung — thêm tiền công chỉnh lý theo chấm công (tạm tính, không trùng). Bản cũ: _saoluu_fn_DUAN_ChiPhiThucTe_PROD_truoc_05-12.sql (DEV giống hệt).
   Gốc: DOCUMENTS/DuAn/chiphi_nguon_chung_03-12.sql — nếu chạy lại tệp gốc phải chạy lại khối này. */
/* =====================================================================================================================
   03/12/2026 — CHI PHÍ DỰ ÁN: MỘT NGUỒN DÙNG CHUNG (liên thông, không trùng, không rời rạc)
   Trước đây mỗi báo cáo tự cộng một tập bảng khác nhau → cùng 1 dự án mỗi màn một con số:
     · Lãi/lỗ (sp_DUAN_LaiLo_GetList): tự chi + phiếu chi + tạm ứng(công tác) + định kỳ + phân bổ lương — THIẾU đề nghị TT, tiền công thời vụ, ghi nhận thực tế
     · Điều hành tài chính: tự chi + đề nghị TT + tạm ứng + phiếu chi + định kỳ + lương — THIẾU tiền công thời vụ, ghi nhận thực tế
     · Dashboard: tạm ứng + thanh toán tạm ứng + phiếu chi; QLDA 360: bảng giải ngân riêng (trống)
   fn_DUAN_ChiPhiThucTe(@tu, @den): MỌI khoản chi thực tế gắn dự án, mỗi dòng 1 khoản có Nguon + link tới màn nhập gốc.
     Nguon: TUCHI (chi trực tiếp / CTV) · THOIVU (tiền công thời vụ theo chứng từ) · DNTT (đề nghị thanh toán đã duyệt, chưa lập phiếu chi)
            CONGTAC (tạm ứng công tác đã chi: đã quyết toán → số quyết toán; chưa quyết toán → TinhVao = 0, không cộng; trừ tạm ứng lương)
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
               -- 16/12/2026: tạm ứng chưa quyết toán không phải chi phí (ThucChi_TamUng_16-12): TinhVao = 1 phần đã quyết toán (phiếu hoàn ứng: tạm ứng + chi thêm − thu hồi; hoá đơn đã xác nhận),
               -- TinhVao = 0 phần người tạm ứng còn giữ (chỉ để theo dõi, không cộng vào chi phí)
               CAST(z.SoTien AS DECIMAL(18, 0)), LEFT(ISNULL(u.LyDo, u.GhiChu), 500), z.TrangThai, '/QuanLyTamUng/Index', 0, z.TinhVao
        FROM dbo.DM_QUANLYTAMUNG u
        OUTER APPLY (SELECT SUM(ISNULL(t.SoTienThanhToanTamUngDeNghi, 0)) SoQT, SUM(ISNULL(t.SoTienThanhToanTamUngThua, 0)) ThuHoi
                     FROM dbo.DM_QUANLYTHANHTOANTAMUNG t WHERE t.TamUngId = u.Id AND ISNULL(t.isDeleted, 0) = 0 AND t.IsDuyet = 1) qt
        OUTER APPLY (SELECT DaHD = ISNULL(SUM(CASE WHEN r.Kieu = 'HD' THEN r.SoTien END), 0), DaNop = ISNULL(SUM(CASE WHEN r.Kieu = 'NOP' THEN r.SoTien END), 0) FROM dbo.TC_TAMUNG_THUHOI r WHERE r.TamUngId = u.Id AND r.TrangThai = 1) th
        CROSS APPLY (VALUES
            (1, CASE WHEN qt.SoQT IS NOT NULL THEN ISNULL(u.SoTienTamUng, 0) + qt.SoQT - qt.ThuHoi ELSE th.DaHD END,
                CASE WHEN qt.SoQT IS NOT NULL THEN N'Đã quyết toán' + CASE WHEN qt.ThuHoi > 0 THEN N' · thu hồi ' + FORMAT(qt.ThuHoi, 'N0', 'vi-VN') ELSE N'' END
                     WHEN th.DaHD + th.DaNop >= ISNULL(u.SoTienTamUng, 0) THEN N'Đã quyết toán' + CASE WHEN th.DaNop > 0 THEN N' · nộp lại ' + FORMAT(th.DaNop, 'N0', 'vi-VN') ELSE N'' END
                     ELSE N'Đã quyết toán một phần' END),
            (0, CASE WHEN qt.SoQT IS NULL THEN ISNULL(u.SoTienTamUng, 0) - th.DaHD - th.DaNop ELSE 0 END,
                N'Tạm ứng · chưa quyết toán' + CASE WHEN th.DaHD + th.DaNop > 0 THEN N' hết' ELSE N'' END)) z (TinhVao, SoTien, TrangThai)
        WHERE ISNULL(u.isDeleted, 0) = 0 AND u.IsDuyet = 1 AND u.TrangThaiChiId = 1 AND ISNULL(u.IsTamUngLuong, 0) = 0 AND u.DuAnId IS NOT NULL
          AND NOT EXISTS (SELECT 1 FROM phieu p WHERE p.ChungTuId = u.Id)
          AND (z.SoTien > 0 OR (z.TinhVao = 1 AND qt.SoQT IS NOT NULL))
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
        UNION ALL
        -- 05/12/2026: tiền công CHỈNH LÝ / THỜI VỤ theo chấm công (Chấm công nhân sự chỉnh lý = bảng công = bảng lương chỉnh lý) — tạm tính khi
        -- dự án·tháng CHƯA chi trả thời vụ (HR_THOIVU_CHITRA / tự chi «thoivu-chitra») và CHƯA được đẩy vào «Ghi nhận chi phí thực tế»
        -- theo kế hoạch ([chamnhanh:yyyy-MM:…] của sp_CL_CHAMNHANH_DongBoChiPhi) → không trùng, dự án chưa có kế hoạch chi phí vẫn có chi phí nhân công.
        SELECT cl.DuAnId, CASE WHEN EOMONTH(cl.T) > @den THEN @den ELSE EOMONTH(cl.T) END, 'GHINHAN',
               'CL' + CONVERT(VARCHAR(6), cl.T, 112) + LEFT(CAST(cl.DuAnId AS VARCHAR(36)), 28), CAST(cl.Tien AS DECIMAL(18, 0)),
               LEFT(N'Tiền công chỉnh lý / thời vụ theo chấm công ' + RIGHT(CONVERT(VARCHAR(10), cl.T, 103), 7), 500),
               N'Tạm tính theo chấm công · chưa chi trả', '/BangLuongChinhLy/Index',
               CASE WHEN EXISTS (SELECT 1 FROM tuChiThang t WHERE t.DuAnId = cl.DuAnId AND t.Nam = YEAR(cl.T) AND t.Thang = MONTH(cl.T)) THEN 1 ELSE 0 END, 1
        FROM (SELECT cc.DuAnId, DATEFROMPARTS(YEAR(cc.NgayChamCong), MONTH(cc.NgayChamCong), 1) T, SUM(ISNULL(v.ThanhTien, 0)) Tien
              FROM dbo.CHAMCONGNHANSUCHINHLY cc JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = cc.Id AND ISNULL(v.IsDeleted, 0) = 0
              WHERE ISNULL(cc.IsDeleted, 0) = 0 AND cc.DuAnId IS NOT NULL
                AND cc.NgayChamCong >= DATEFROMPARTS(YEAR(@tu), MONTH(@tu), 1) AND cc.NgayChamCong < DATEADD(DAY, 1, @den)
              GROUP BY cc.DuAnId, DATEFROMPARTS(YEAR(cc.NgayChamCong), MONTH(cc.NgayChamCong), 1)) cl
        WHERE cl.Tien <> 0
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA h WHERE h.DuAnId = cl.DuAnId AND ISNULL(h.IsDeleted, 0) = 0 AND h.Nam = YEAR(cl.T) AND h.Thang = MONTH(cl.T))
          AND NOT EXISTS (SELECT 1 FROM luongTV l WHERE l.DuAnId = cl.DuAnId AND l.Nam = YEAR(cl.T) AND l.Thang = MONTH(cl.T))
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = k.KeHoachId AND ISNULL(kh.IsDeleted, 0) = 0
                          WHERE kh.DuAnId = cl.DuAnId AND k.GhiChu LIKE N'[[]chamnhanh:' + CONVERT(VARCHAR(7), cl.T, 23) + N':%')
        UNION ALL
        -- 06/12/2026: TÀI SẢN / THIẾT BỊ GIAO DỰ ÁN — tính MỘT LẦN khi giao (chủ dự án chọn «một lần khi giao»): đơn giá = tổng thanh toán (thiếu → trước VAT)
        -- ÷ SL mua × SL giao. Đã thu hồi vẫn giữ (chi phí phát sinh lúc giao). NghiTrung = 1 khi tổng SL giao vượt SL mua (có thể giao lại cùng máy)
        -- hoặc dự án có phiếu chi cùng số tiền ±31 ngày (có thể đã ghi chi mua) — KHÔNG tự loại, người dùng xác nhận ở «Đối chiếu chi phí».
        SELECT p.DuAnId, p.NgayGiao, 'TAISAN', CAST(p.Id AS VARCHAR(36)),
               CAST(ROUND(COALESCE(m.TongThanhToan, m.TienTruocVAT, 0) / NULLIF(m.SoLuongMua, 0) * ISNULL(p.SoLuong, 0), 0) AS DECIMAL(18, 0)),
               LEFT(CONCAT(N'Giao thiết bị: ', m.TenThietBi, ISNULL(N' · SN ' + NULLIF(m.SoSerial, N''), N''), N' × ', FORMAT(p.SoLuong, '0.##'), ISNULL(N' · ' + NULLIF(p.DiemThiCong, N''), N'')), 500),
               CASE WHEN p.TrangThai = 2 THEN N'Đã giao · đã thu hồi' ELSE N'Đã giao' END, '/ThongTinTaiSan/MuaGiao',
               CASE WHEN (SELECT SUM(q.SoLuong) FROM dbo.TS_MUA_PHANBO q WHERE q.MuaId = m.Id AND ISNULL(q.IsDeleted, 0) = 0) > m.SoLuongMua
                      OR EXISTS (SELECT 1 FROM dbo.TAICHINH_QUANLYCHI c WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.DuAnId = p.DuAnId
                                 AND c.TongTien IN (COALESCE(m.TongThanhToan, m.TienTruocVAT), ROUND(COALESCE(m.TongThanhToan, m.TienTruocVAT, 0) / NULLIF(m.SoLuongMua, 0) * ISNULL(p.SoLuong, 0), 0))
                                 AND ABS(DATEDIFF(DAY, COALESCE(c.NgayChungTu, c.NgayThu, c.NgayTao), p.NgayGiao)) <= 31) THEN 1 ELSE 0 END, 1
        FROM dbo.TS_MUA_PHANBO p JOIN dbo.TS_MUA_DONG m ON m.Id = p.MuaId AND ISNULL(m.IsDeleted, 0) = 0
        WHERE ISNULL(p.IsDeleted, 0) = 0 AND p.DuAnId IS NOT NULL AND p.NgayGiao IS NOT NULL AND p.NgayGiao >= @tu AND p.NgayGiao < DATEADD(DAY, 1, @den)
        UNION ALL
        -- 06/12/2026: XE CÔNG TY — chi phí phát sinh của lượt giao xe cho dự án, tính MỘT LẦN theo ngày giao. NghiTrung như trên (phiếu chi / tạm ứng cùng số tiền).
        SELECT g.DuAnId, CAST(g.NgayGiao AS DATE), 'XE', CAST(g.Id AS VARCHAR(36)), CAST(ISNULL(g.ChiPhiPhatSinh, 0) AS DECIMAL(18, 0)),
               LEFT(CONCAT(N'Xe ', ISNULL(x.BienSoXe, N''), N' · ', ISNULL(NULLIF(g.MucDich, N''), N'giao xe'), ISNULL(N' · ' + NULLIF(g.NguoiNhanTen, N''), N'')), 500),
               CASE WHEN g.TrangThai = 2 THEN N'Đã trả xe' ELSE N'Đang giao' END, '/ThongTinTaiSan/GiaoNhanXe',
               CASE WHEN EXISTS (SELECT 1 FROM dbo.TAICHINH_QUANLYCHI c WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.DuAnId = g.DuAnId AND c.TongTien = g.ChiPhiPhatSinh
                                 AND ABS(DATEDIFF(DAY, COALESCE(c.NgayChungTu, c.NgayThu, c.NgayTao), g.NgayGiao)) <= 31)
                      OR EXISTS (SELECT 1 FROM dbo.DM_QUANLYTAMUNG u WHERE ISNULL(u.isDeleted, 0) = 0 AND u.DuAnId = g.DuAnId AND u.SoTienTamUng = g.ChiPhiPhatSinh
                                 AND ABS(DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), g.NgayGiao)) <= 31) THEN 1 ELSE 0 END, 1
        FROM dbo.TS_XE_GIAONHAN g LEFT JOIN dbo.DM_QUANLYXE x ON x.Id = g.XeId
        WHERE ISNULL(g.IsDeleted, 0) = 0 AND g.DuAnId IS NOT NULL AND ISNULL(g.ChiPhiPhatSinh, 0) <> 0
          AND g.NgayGiao >= @tu AND g.NgayGiao < DATEADD(DAY, 1, @den)
    )
    SELECT * FROM ds
);
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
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
           SUM(CASE WHEN c.Nguon = 'DNTT' THEN c.SoTien END) DeNghiTT, SUM(CASE WHEN c.Nguon = 'CONGTAC' AND c.TinhVao = 1 THEN c.SoTien END) CongTac,
           SUM(CASE WHEN c.Nguon = 'PHIEUCHI' THEN c.SoTien END) PhieuChi, SUM(CASE WHEN c.Nguon = 'GHINHAN' THEN c.SoTien END) GhiNhan,
           SUM(CASE WHEN c.Nguon = 'THUCHIEN' THEN c.SoTien END) ThucHien360, SUM(CASE WHEN c.Nguon = 'DINHKY' THEN c.SoTien END) DinhKy,
           SUM(CASE WHEN c.TinhVao = 1 THEN c.SoTien END) TongThucTe,
           SUM(CASE WHEN c.TinhVao = 0 AND c.Nguon <> 'CONGTAC' THEN c.SoTien END) MinhChungDaGop,
           SUM(CASE WHEN c.TinhVao = 0 AND c.Nguon = 'CONGTAC' THEN c.SoTien END) TamUngChuaQT,   -- 16/12: tạm ứng chưa quyết toán không phải chi phí (ThucChi_TamUng_16-12)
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

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHCP_TamUng
    @iLenh                VARCHAR(20) = 'THONGKE',
    @iDuAnId              UNIQUEIDENTIFIER = NULL,
    @iNguoi               VARCHAR(256) = NULL,
    @iTaiKhoanId          UNIQUEIDENTIFIER = NULL,
    @iChiDuAnDuocPhanCong BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @TEN NVARCHAR(100) = N'Tạm ứng công tác (chi − thu hồi)';

    IF @iLenh = 'TUTHEM'
    BEGIN
        DECLARE @u VARCHAR(256) = LEFT(ISNULL(NULLIF(@iNguoi, ''), 'tu-dong:tamung'), 256);
        DECLARE @nhomCT UNIQUEIDENTIFIER = (SELECT TOP (1) Id FROM dbo.DM_CONGVIECTRONGGIAIDOAN WHERE IsDeleted = 0 AND TenGoi LIKE N'%công tác%' ORDER BY Sort);
        ;WITH kh AS (
            SELECT Id, DuAnId, ROW_NUMBER() OVER (PARTITION BY DuAnId ORDER BY PhienBan DESC, NgaySua DESC) rn
            FROM dbo.DUAN_KEHOACH_CHIPHI WHERE IsDeleted = 0 AND (@iDuAnId IS NULL OR DuAnId = @iDuAnId))
        INSERT dbo.DUAN_KEHOACH_CHIPHI_CHITIET (Id, KeHoachId, NhomViecId, NoiDungChi, CachTinhId, SoNhanSu, KhoiLuong, DonGia, ThanhTien, GhiChu,
                                                NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted, DVT, SoLuong, ThoiGian, IsDauRa, HeSoQuyDoi)
        SELECT NEWID(), kh.Id,
               COALESCE(@nhomCT, (SELECT TOP (1) c.NhomViecId FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET c WHERE c.KeHoachId = kh.Id AND c.IsDeleted = 0 GROUP BY c.NhomViecId ORDER BY COUNT(*) DESC),
                        '48D213E5-3F01-44A8-B96C-334E5AAECDD4'),
               @TEN, 0, 0, 0, 0, 0, N'Tự thêm từ tạm ứng (0đ — thực tế = tạm ứng đã chi + chi thêm − thu hồi; không đổi tổng kế hoạch)',
               GETDATE(), @u, GETDATE(), @u, 1, 0, N'Phiếu', 0, 0, 0, 1
        FROM kh
        WHERE kh.rn = 1
          AND EXISTS (SELECT 1 FROM dbo.DM_QUANLYTAMUNG t WHERE t.DuAnId = kh.DuAnId AND ISNULL(t.isDeleted, 0) = 0 AND t.IsDuyet = 1
                                                          AND t.TrangThaiChiId = 1 AND ISNULL(t.IsTamUngLuong, 0) = 0)
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET c WITH (UPDLOCK, HOLDLOCK)
                          WHERE c.KeHoachId = kh.Id AND c.IsDeleted = 0 AND LTRIM(c.NoiDungChi) LIKE N'Tạm ứng công tác%');
        RETURN;
    END

    IF @iLenh = 'THONGKE'
    BEGIN
        IF @iDuAnId IS NULL THROW 51821, N'Chọn một dự án.', 1;
        IF ISNULL(@iChiDuAnDuocPhanCong, 0) = 1 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p
                                                               WHERE p.DuAnId = @iDuAnId AND p.NhanSuId = @iTaiKhoanId AND ISNULL(p.IsDeleted, 0) = 0)
            THROW 51822, N'Bạn không được xem dự án này.', 1;
        SELECT CAST(t.Id AS VARCHAR(36)) AS Id, t.SoTamUng, CONVERT(VARCHAR(10), COALESCE(t.NgayTamUng, t.NgayTao), 23) AS Ngay,
               t.NguoiYeuCau, LEFT(ISNULL(t.LyDo, t.GhiChu), 300) AS LyDo,
               ISNULL(t.SoTienTamUng, 0) AS TamUng,
               CASE WHEN t.IsDuyet = 1 AND t.TrangThaiChiId = 1 THEN 1 ELSE 0 END AS DaChi,
               CASE WHEN ISNULL(t.IsDuyet, 0) = 0 THEN N'Chờ duyệt' WHEN ISNULL(t.TrangThaiChiId, 0) <> 1 THEN N'Đã duyệt, chưa chi'
                    WHEN q.ChiThem IS NOT NULL OR (th.DaThu > 0 AND th.DaThu >= ISNULL(t.SoTienTamUng, 0)) THEN N'Đã quyết toán' WHEN th.DaThu > 0 THEN N'Quyết toán một phần' WHEN q.ChoDuyet > 0 THEN N'Quyết toán chờ duyệt' ELSE N'Chưa quyết toán' END AS TrangThai,
               CASE WHEN q.ChiThem IS NOT NULL OR (th.DaThu > 0 AND th.DaThu >= ISNULL(t.SoTienTamUng, 0)) THEN 1 ELSE 0 END AS DaQuyetToan,
               ISNULL(q.ChiThem, 0) AS ChiThem, CASE WHEN q.ChiThem IS NOT NULL THEN ISNULL(q.ThuHoi, 0) ELSE th.DaNop END AS ThuHoi, th.DaThu AS DaThuMoi,
               CASE WHEN t.IsDuyet = 1 AND t.TrangThaiChiId = 1
                    THEN CASE WHEN q.ChiThem IS NOT NULL THEN ISNULL(t.SoTienTamUng, 0) + q.ChiThem - ISNULL(q.ThuHoi, 0) ELSE th.DaThu - th.DaNop END ELSE 0 END AS ChiPhi,   -- 16/12: tạm ứng chưa quyết toán không phải chi phí (ThucChi_TamUng_16-12)
               CASE WHEN EXISTS (SELECT 1 FROM dbo.TAICHINH_QUANLYCHI c WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.ChungTuId = t.Id) THEN 1 ELSE 0 END AS CoPhieuChi
        INTO #p
        FROM dbo.DM_QUANLYTAMUNG t
        OUTER APPLY (SELECT SUM(CASE WHEN x.IsDuyet = 1 THEN ISNULL(x.SoTienThanhToanTamUngDeNghi, 0) END) ChiThem,
                            SUM(CASE WHEN x.IsDuyet = 1 THEN ISNULL(x.SoTienThanhToanTamUngThua, 0) END) ThuHoi,
                            SUM(CASE WHEN ISNULL(x.IsDuyet, 0) = 0 THEN 1 ELSE 0 END) ChoDuyet
                     FROM dbo.DM_QUANLYTHANHTOANTAMUNG x WHERE x.TamUngId = t.Id AND ISNULL(x.isDeleted, 0) = 0) q
        -- 16/12/2026: thu hồi từng lần (TC_TAMUNG_THUHOI): hoá đơn = chi phí thật, nộp lại tiền = giảm chi phí
        OUTER APPLY (SELECT DaThu = ISNULL(SUM(r.SoTien), 0), DaNop = ISNULL(SUM(CASE WHEN r.Kieu = 'NOP' THEN r.SoTien END), 0) FROM dbo.TC_TAMUNG_THUHOI r WHERE r.TamUngId = t.Id AND r.TrangThai = 1) th
        WHERE t.DuAnId = @iDuAnId AND ISNULL(t.isDeleted, 0) = 0 AND ISNULL(t.IsTamUngLuong, 0) = 0;

        SELECT * FROM #p ORDER BY Ngay DESC;
        SELECT COUNT(*) SoPhieu,
               SUM(CASE WHEN DaChi = 1 THEN TamUng ELSE 0 END) DaTamUng,
               SUM(CASE WHEN DaChi = 1 THEN ChiThem ELSE 0 END) ChiThem,
               SUM(CASE WHEN DaChi = 1 THEN ThuHoi ELSE 0 END) ThuHoi,
               SUM(ChiPhi) ChiPhi,
               SUM(CASE WHEN DaChi = 1 AND DaQuyetToan = 0 THEN TamUng - DaThuMoi ELSE 0 END) ChuaQuyetToan,
               SUM(CASE WHEN DaChi = 0 THEN TamUng ELSE 0 END) ChuaChi,
               (SELECT TOP (1) CAST(c.Id AS VARCHAR(36)) FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET c
                 WHERE c.IsDeleted = 0 AND LTRIM(c.NoiDungChi) LIKE N'Tạm ứng công tác%'
                   AND c.KeHoachId = (SELECT TOP (1) k.Id FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.DuAnId = @iDuAnId AND k.IsDeleted = 0 ORDER BY k.PhienBan DESC, k.NgaySua DESC)
                 ORDER BY c.NgayTao) AS DongKeHoachId
        FROM #p;
        RETURN;
    END;
    THROW 51820, N'Lệnh không hợp lệ.', 1;
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
/* ===== 2) sp_DUAN_KhoanTreo ===== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KhoanTreo
    @iLenh                VARCHAR(20) = 'DS',
    @iDuAnId              UNIQUEIDENTIFIER = NULL,
    @iTaiKhoanId          UNIQUEIDENTIFIER = NULL,
    @iChiDuAnDuocPhanCong BIT = 0,
    @iMucXem              INT = 1,
    @iSoNgayQuaHan        INT = 30
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @homNay DATE = CAST(GETDATE() AS DATE), @han INT = ISNULL(NULLIF(@iSoNgayQuaHan, 0), 30);

    IF @iLenh NOT IN ('DS', 'DUAN', 'NHAC') THROW 51830, N'Lệnh không hợp lệ.', 1;
    IF @iLenh = 'DUAN' AND @iDuAnId IS NULL THROW 51831, N'Chọn một dự án.', 1;
    IF ISNULL(@iChiDuAnDuocPhanCong, 0) = 1 AND @iDuAnId IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = @iDuAnId AND p.NhanSuId = @iTaiKhoanId AND ISNULL(p.IsDeleted, 0) = 0)
        THROW 51832, N'Bạn không được xem dự án này.', 1;

    /* phiếu treo */
    CREATE TABLE #t (DuAnId UNIQUEIDENTIFIER, Loai VARCHAR(20), Id VARCHAR(36), So NVARCHAR(100), Ngay DATE, Nguoi NVARCHAR(256),
                     NoiDung NVARCHAR(300), SoTien DECIMAL(18, 0), SoNgay INT, QuaHan BIT, Url VARCHAR(100));

    INSERT #t
    SELECT u.DuAnId,
           CASE WHEN ISNULL(u.IsDuyet, 0) = 0 THEN 'TU_CHODUYET' WHEN ISNULL(u.TrangThaiChiId, 0) <> 1 THEN 'TU_CHUACHI' ELSE 'TU_CHUAHOAN' END,
           CAST(u.Id AS VARCHAR(36)), u.SoTamUng, CAST(COALESCE(u.NgayTamUng, u.NgayTao) AS DATE), u.NguoiYeuCau, LEFT(ISNULL(u.LyDo, u.GhiChu), 300),
           ISNULL(s.ConLai, ISNULL(u.SoTienTamUng, 0)), DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay),
           CASE WHEN s.Han < @homNay THEN 1 ELSE 0 END,   -- 16/12/2026: hạn quyết toán + gia hạn (fn_TC_TamUng_SoDu)
           '/QuanLyTamUng/Index'
    FROM dbo.DM_QUANLYTAMUNG u LEFT JOIN dbo.fn_TC_TamUng_SoDu() s ON s.TamUngId = u.Id
    WHERE ISNULL(u.isDeleted, 0) = 0 AND ISNULL(u.IsTamUngLuong, 0) = 0 AND u.DuAnId IS NOT NULL
      AND (@iDuAnId IS NULL OR u.DuAnId = @iDuAnId)
      AND NOT (u.IsDuyet = 1 AND u.TrangThaiChiId = 1
               AND (s.TTDuyet = 1 OR s.ConLai = 0));

    INSERT #t
    SELECT COALESCE(x.DuAnId, u.DuAnId), 'TT_CHODUYET', CAST(x.Id AS VARCHAR(36)), x.SoThanhToanTamUng,
           CAST(COALESCE(x.NgayThanhToanTamUng, x.NgayTao) AS DATE), x.NguoiDeNghi, LEFT(ISNULL(x.LyDo, ISNULL(x.NoiDung, x.GhiChu)), 300),
           ISNULL(x.SoTienThanhToanTamUng, 0), DATEDIFF(DAY, COALESCE(x.NgayThanhToanTamUng, x.NgayTao), @homNay), 0, '/QuanLyThanhToanTamUng/Index'
    FROM dbo.DM_QUANLYTHANHTOANTAMUNG x
    LEFT JOIN dbo.DM_QUANLYTAMUNG u ON u.Id = x.TamUngId
    WHERE ISNULL(x.isDeleted, 0) = 0 AND ISNULL(x.IsDuyet, 0) = 0 AND ISNULL(u.IsTamUngLuong, 0) = 0
      AND COALESCE(x.DuAnId, u.DuAnId) IS NOT NULL AND (@iDuAnId IS NULL OR COALESCE(x.DuAnId, u.DuAnId) = @iDuAnId);

    INSERT #t
    SELECT d.DuAnId, CASE WHEN ISNULL(d.IsDuyet, 0) = 0 THEN 'DN_CHODUYET' ELSE 'DN_CHUACHI' END, CAST(d.Id AS VARCHAR(36)), NULL,
           CAST(COALESCE(d.NgayDeNghi, d.NgayTao) AS DATE), d.NguoiDeNghi, LEFT(ISNULL(d.LyDo, d.GhiChu), 300),
           ISNULL(d.SoTienThanhToan, 0), DATEDIFF(DAY, COALESCE(d.NgayDeNghi, d.NgayTao), @homNay), 0, '/QuanLyDeNghiThanhToan/Index'
    FROM dbo.DM_QUANLYDENGHITHANHTOAN d
    WHERE ISNULL(d.isDeleted, 0) = 0 AND d.DuAnId IS NOT NULL AND (@iDuAnId IS NULL OR d.DuAnId = @iDuAnId)
      AND NOT (d.IsDuyet = 1 AND d.TrangThaiChiId = 1);

    IF ISNULL(@iChiDuAnDuocPhanCong, 0) = 1
        DELETE t FROM #t t WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p
                                             WHERE p.DuAnId = t.DuAnId AND p.NhanSuId = @iTaiKhoanId AND ISNULL(p.IsDeleted, 0) = 0);

    IF @iLenh = 'DUAN'
    BEGIN
        SELECT Loai, Id, So, CONVERT(VARCHAR(10), Ngay, 23) Ngay, Nguoi, NoiDung, SoTien, SoNgay, QuaHan, Url
        FROM #t ORDER BY CASE Loai WHEN 'TU_CHUAHOAN' THEN 0 WHEN 'DN_CHUACHI' THEN 1 WHEN 'TU_CHUACHI' THEN 2 ELSE 3 END, QuaHan DESC, Ngay;
        RETURN;
    END

    /* tình trạng ngân sách MỌI dự án — cùng nguồn màn Kế hoạch chi phí (sp_DUAN_KHCP_TheoDoi TATCA ghi thẳng vào #tatca) */
    CREATE TABLE #tatca (DuAnId VARCHAR(36), MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), NguoiChuTriId UNIQUEIDENTIFIER, TinhTrang VARCHAR(20),
                         KeHoach FLOAT, TongThucTe FLOAT, TyLeDung FLOAT, LoiNhuanUoc FLOAT);
    EXEC dbo.sp_DUAN_KHCP_TheoDoi @iLenh = 'TATCA', @iDuAnId = @iDuAnId, @iTaiKhoanId = @iTaiKhoanId,
                                  @iChiDuAnDuocPhanCong = @iChiDuAnDuocPhanCong, @iMucXem = @iMucXem;

    /* tổng khoản treo theo dự án */
    ;WITH g AS (
        SELECT DuAnId,
               SUM(CASE WHEN Loai = 'TU_CHODUYET' THEN 1 ELSE 0 END) TuChoDuyet,  SUM(CASE WHEN Loai = 'TU_CHODUYET' THEN SoTien ELSE 0 END) TienTuChoDuyet,
               SUM(CASE WHEN Loai = 'TU_CHUACHI' THEN 1 ELSE 0 END) TuChuaChi,    SUM(CASE WHEN Loai = 'TU_CHUACHI' THEN SoTien ELSE 0 END) TienTuChuaChi,
               SUM(CASE WHEN Loai = 'TU_CHUAHOAN' THEN 1 ELSE 0 END) TuChuaHoan,  SUM(CASE WHEN Loai = 'TU_CHUAHOAN' THEN SoTien ELSE 0 END) TienTuChuaHoan,
               SUM(CASE WHEN Loai = 'TU_CHUAHOAN' AND QuaHan = 1 THEN 1 ELSE 0 END) TuQuaHan,
               SUM(CASE WHEN Loai = 'TT_CHODUYET' THEN 1 ELSE 0 END) TtChoDuyet,  SUM(CASE WHEN Loai = 'TT_CHODUYET' THEN SoTien ELSE 0 END) TienTtChoDuyet,
               SUM(CASE WHEN Loai = 'DN_CHODUYET' THEN 1 ELSE 0 END) DnChoDuyet,  SUM(CASE WHEN Loai = 'DN_CHODUYET' THEN SoTien ELSE 0 END) TienDnChoDuyet,
               SUM(CASE WHEN Loai = 'DN_CHUACHI' THEN 1 ELSE 0 END) DnChuaChi,    SUM(CASE WHEN Loai = 'DN_CHUACHI' THEN SoTien ELSE 0 END) TienDnChuaChi,
               COUNT(*) SoTreo,
               /* CHƯA tính vào «Tổng chi phí» (fn_DUAN_ChiPhiThucTe chỉ lấy tạm ứng đã chi + đề nghị đã duyệt): tạm ứng chờ duyệt / chưa chi + đề nghị chờ duyệt.
                  Đề nghị đã duyệt chưa chi ĐÃ nằm trong tổng chi phí (dự kiến) → không cộng lại. 16/12: tạm ứng chưa quyết toán không phải chi phí (ThucChi_TamUng_16-12) → tạm ứng chưa hoàn ứng cộng ở đây */
               SUM(CASE WHEN Loai IN ('TU_CHODUYET', 'TU_CHUACHI', 'TU_CHUAHOAN', 'DN_CHODUYET') THEN SoTien ELSE 0 END) TienSapChi
        FROM #t GROUP BY DuAnId)
    SELECT g.*, TRY_CAST(a.DuAnId AS UNIQUEIDENTIFIER) DaId, a.MaDuAn, a.TenDuAn, a.NguoiChuTriId, a.TinhTrang, a.KeHoach, a.TongThucTe, a.TyLeDung, a.LoiNhuanUoc
    INTO #kq
    FROM g FULL JOIN #tatca a ON TRY_CAST(a.DuAnId AS UNIQUEIDENTIFIER) = g.DuAnId;
    UPDATE #kq SET DuAnId = DaId WHERE DuAnId IS NULL;
    /* «sẽ vượt»: dự án đang trong kế hoạch nhưng cộng khoản chờ duyệt / chưa chi thì vượt */
    UPDATE #kq SET TinhTrang = 'SE_VUOT' WHERE ISNULL(TinhTrang, '') NOT IN ('VUOT', 'PS_KHONG_KH') AND KeHoach > 0 AND ISNULL(TienSapChi, 0) > 0
                                            AND ISNULL(TongThucTe, 0) + TienSapChi > KeHoach;

    IF @iLenh = 'DS'
    BEGIN
        SELECT CAST(k.DuAnId AS VARCHAR(36)) DuAnId, COALESCE(k.MaDuAn, da.MaDuAn) MaDuAn, COALESCE(k.TenDuAn, da.TenDuAn) TenDuAn,
               ISNULL(TuChoDuyet, 0) TuChoDuyet, ISNULL(TienTuChoDuyet, 0) TienTuChoDuyet, ISNULL(TuChuaChi, 0) TuChuaChi, ISNULL(TienTuChuaChi, 0) TienTuChuaChi,
               ISNULL(TuChuaHoan, 0) TuChuaHoan, ISNULL(TienTuChuaHoan, 0) TienTuChuaHoan, ISNULL(TuQuaHan, 0) TuQuaHan,
               ISNULL(TtChoDuyet, 0) TtChoDuyet, ISNULL(TienTtChoDuyet, 0) TienTtChoDuyet,
               ISNULL(DnChoDuyet, 0) DnChoDuyet, ISNULL(TienDnChoDuyet, 0) TienDnChoDuyet, ISNULL(DnChuaChi, 0) DnChuaChi, ISNULL(TienDnChuaChi, 0) TienDnChuaChi,
               ISNULL(SoTreo, 0) SoTreo, ISNULL(TienSapChi, 0) TienSapChi, @han SoNgayQuaHan,
               k.TinhTrang, k.KeHoach, k.TongThucTe, k.TyLeDung,
               CASE WHEN k.KeHoach > 0 THEN k.KeHoach - ISNULL(k.TongThucTe, 0) END ConLai
        FROM #kq k LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = k.DuAnId
        WHERE ISNULL(SoTreo, 0) > 0 OR k.TinhTrang IN ('VUOT', 'SAP_VUOT', 'PS_KHONG_KH', 'SE_VUOT') OR @iDuAnId IS NOT NULL;
        RETURN;
    END

    /* ===== NHAC (lịch 30' ChuaChiScheduler, từ 8 giờ) — gửi qua DUAN_THONGBAO_NHACVIEC, khoá chống trùng trong JSON =====
       1) Phiếu tạm ứng / đề nghị CHỜ DUYỆT hoặc tạm ứng chưa chi làm dự án VƯỢT kế hoạch chi phí → 1 thông báo / người / dự án (báo lại khi có phiếu vượt mới):
          người đề nghị · chủ trì dự án · người đã duyệt các bước của phiếu · ceo · người nhận «Thông báo tổng hợp khoản chưa chi» (Cấu hình chung TC_CHUACHI).
       2) Tạm ứng ĐÃ CHI mà chưa thanh toán (hoàn ứng) quá @iSoNgayQuaHan ngày → nhắc HẰNG NGÀY người tạm ứng (1 thông báo / người / ngày gộp các phiếu);
          chủ trì dự án + người nhận TC_CHUACHI + ceo nhận 1 thông báo tổng hợp / ngày. */
    IF DATEPART(HOUR, GETDATE()) < 8 BEGIN SELECT 0 SoNhac; RETURN; END
    DECLARE @ngay CHAR(8) = CONVERT(CHAR(8), GETDATE(), 112), @so INT = 0;
    SELECT DISTINCT x.UserId INTO #ql FROM (
        SELECT Id UserId FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND IsDeleted = 0
        UNION ALL
        SELECT TRY_CAST(j.value AS UNIQUEIDENTIFIER) FROM dbo.vw_HT_CauHinhHieuLuc c
        CROSS APPLY OPENJSON(c.GiaTri, '$.NguoiNhan') j WHERE c.Khoa = 'TC_CHUACHI' AND ISJSON(c.GiaTri) = 1) x
    WHERE x.UserId IS NOT NULL;

    /* 1) vượt kế hoạch theo phiếu */
    SELECT t.Loai, t.Id, t.So, t.SoTien, t.Nguoi, t.Url, k.DuAnId, k.MaDuAn, k.KeHoach, k.TongThucTe, k.TienSapChi, k.TinhTrang
    INTO #v FROM #t t JOIN #kq k ON k.DuAnId = t.DuAnId
    WHERE t.Loai IN ('TU_CHODUYET', 'TU_CHUACHI', 'DN_CHODUYET') AND k.KeHoach > 0 AND ISNULL(k.TongThucTe, 0) + ISNULL(k.TienSapChi, 0) > k.KeHoach;

    SELECT DISTINCT v.Id, n.UserId INTO #vn FROM #v v
    CROSS APPLY (
        SELECT tk.Id UserId FROM dbo.TAIKHOAN tk WHERE tk.IsDeleted = 0 AND tk.UserName = v.Nguoi
        UNION ALL SELECT da.NguoiChuTriId FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = v.DuAnId
        UNION ALL SELECT x.U FROM dbo.DM_QUANLYTAMUNG u CROSS APPLY (VALUES (u.TruongPhongId), (u.TongGiamDocId), (u.KeToanId), (u.NguoiDuyetId)) x(U) WHERE CAST(u.Id AS VARCHAR(36)) = v.Id
        UNION ALL SELECT x.U FROM dbo.DM_QUANLYDENGHITHANHTOAN d CROSS APPLY (VALUES (d.TruongPhongId), (d.TongGiamDocId), (d.KeToanId), (d.NguoiDuyetId)) x(U) WHERE CAST(d.Id AS VARCHAR(36)) = v.Id
        UNION ALL SELECT l.UserId FROM #ql l CROSS APPLY dbo.fn_DUAN_DuocThay(l.UserId, v.DuAnId) z) n   -- 16/12/2026: dự án đơn vị nào đơn vị đó nhận
    WHERE n.UserId IS NOT NULL;

    /* gộp: 1 thông báo / người / dự án, liệt kê phiếu liên quan tới người đó; khoá = dự án + số phiếu + tổng tiền → có phiếu vượt mới thì báo lại, không thì không lặp */
    ;WITH g AS (
        SELECT vn.UserId, v.DuAnId, MAX(v.MaDuAn) MaDuAn, MAX(v.KeHoach) KeHoach, MAX(ISNULL(v.TongThucTe, 0)) TongThucTe, MAX(ISNULL(v.TienSapChi, 0)) TienSapChi,
               COUNT(*) SoPhieu, SUM(v.SoTien) Tien, MAX(CASE WHEN v.Loai LIKE 'TU%' THEN 1 ELSE 0 END) CoTu, MIN(v.Url) Url,
               STRING_AGG(CONVERT(NVARCHAR(MAX), CONCAT(CASE WHEN v.Loai LIKE 'TU%' THEN N'Tạm ứng ' ELSE N'Đề nghị ' END, ISNULL(v.So + N' ', N''),
                          ISNULL(v.Nguoi, N''), N' ', FORMAT(v.SoTien, 'N0', 'vi-VN'), N' đ')), N'; ') DsPhieu
        FROM #vn vn JOIN #v v ON v.Id = vn.Id GROUP BY vn.UserId, v.DuAnId),
    k AS (SELECT g.*, CONCAT('KTVUOT|', CAST(g.DuAnId AS VARCHAR(36)), '|', g.SoPhieu, '|', CAST(g.Tien AS DECIMAL(18, 0))) Khoa FROM g)
    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', k.UserId, 'TAICHINH',
           LEFT(CONCAT(N'Vượt kế hoạch chi phí dự án ', k.MaDuAn, N': ', k.SoPhieu, N' phiếu ', CASE WHEN k.CoTu = 1 THEN N'tạm ứng / đề nghị ' ELSE N'đề nghị ' END, N'chờ duyệt / chưa chi'), 300),
           (SELECT Nd = CONCAT(N'Kế hoạch ', FORMAT(k.KeHoach, 'N0', 'vi-VN'), N' đ, đã dùng ', FORMAT(k.TongThucTe, 'N0', 'vi-VN'), N' đ, đang chờ duyệt / chưa chi ',
                               FORMAT(k.TienSapChi, 'N0', 'vi-VN'), N' đ → vượt ', FORMAT(k.TongThucTe + k.TienSapChi - k.KeHoach, 'N0', 'vi-VN'),
                               N' đ. Xem lại trước khi duyệt / chi: ', LEFT(k.DsPhieu, 1500)),
                   Kieu = 'MOTLAN', Khoa = k.Khoa, Gui = 'he-thong' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           CONCAT(CASE WHEN k.CoTu = 1 THEN '/QuanLyTamUng/Index' ELSE '/QuanLyDeNghiThanhToan/Index' END, '?duAnId=', CAST(k.DuAnId AS VARCHAR(36))),
           'bad', 0, 0, GETDATE(), 'he-thong', GETDATE()
    FROM k
    WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.UserId = k.UserId AND x.LoaiNhac = 'TAICHINH'
                        AND ISJSON(x.NoiDung) = 1 AND JSON_VALUE(x.NoiDung, '$.Khoa') = k.Khoa);
    SET @so += @@ROWCOUNT;

    /* 2) tạm ứng treo chưa thanh toán — nhắc hằng ngày */
    SELECT t.Id, t.So, t.SoTien, t.SoNgay, t.Nguoi, t.DuAnId, k.MaDuAn, tk.Id NguoiId
    INTO #tr FROM #t t LEFT JOIN #kq k ON k.DuAnId = t.DuAnId
    LEFT JOIN dbo.TAIKHOAN tk ON tk.UserName = t.Nguoi AND tk.IsDeleted = 0
    WHERE t.Loai = 'TU_CHUAHOAN' AND t.QuaHan = 1 AND dbo.fn_TC_TamUngQD('Bat', 1) = 0;   -- 16/12/2026: sp_TC_TamUng_GuiNhac nhắc thay, không nhắc trùng

    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', g.NguoiId, 'TAICHINH',
           LEFT(CONCAT(N'Nhắc thanh toán tạm ứng: ', g.SoPhieu, N' phiếu chưa hoàn ứng (', FORMAT(g.Tien, 'N0', 'vi-VN'), N' đ)'), 300),
           (SELECT Nd = CONCAT(N'Tạm ứng đã nhận quá ', @han, N' ngày chưa lập thanh toán tạm ứng (lâu nhất ', g.LauNhat, N' ngày): ', g.DsPhieu,
                               N'. Vui lòng lập thanh toán tạm ứng / hoàn ứng.'),
                   Kieu = 'MOTLAN', Khoa = CONCAT('TUTREO|', @ngay), Gui = 'he-thong' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           '/QuanLyTamUng/Index#tt-tam-ung', 'warn', 0, 0, GETDATE(), 'he-thong', GETDATE()
    FROM (SELECT NguoiId, COUNT(*) SoPhieu, SUM(SoTien) Tien, MAX(SoNgay) LauNhat,
                 STRING_AGG(CONVERT(NVARCHAR(MAX), CONCAT(ISNULL(So, N'(chưa số)'), N' · ', ISNULL(MaDuAn, N''), N' · ', FORMAT(SoTien, 'N0', 'vi-VN'), N' đ')), N'; ') DsPhieu
          FROM #tr WHERE NguoiId IS NOT NULL GROUP BY NguoiId) g
    WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.UserId = g.NguoiId AND x.LoaiNhac = 'TAICHINH' AND x.NgayTao >= CAST(GETDATE() AS DATE)
                        AND ISJSON(x.NoiDung) = 1 AND JSON_VALUE(x.NoiDung, '$.Khoa') = CONCAT('TUTREO|', @ngay));
    SET @so += @@ROWCOUNT;

    ;WITH n AS (
        SELECT DISTINCT q.UserId, r.Id FROM #tr r
        CROSS APPLY (SELECT da.NguoiChuTriId UserId FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = r.DuAnId UNION ALL SELECT l.UserId FROM #ql l CROSS APPLY dbo.fn_DUAN_DuocThay(l.UserId, r.DuAnId) z) q
        WHERE q.UserId IS NOT NULL),
    g AS (SELECT n.UserId, COUNT(*) SoPhieu, SUM(r.SoTien) Tien, COUNT(DISTINCT r.Nguoi) SoNguoi FROM n JOIN #tr r ON r.Id = n.Id GROUP BY n.UserId)
    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', g.UserId, 'TAICHINH',
           LEFT(CONCAT(N'Tạm ứng treo chưa thanh toán: ', g.SoPhieu, N' phiếu · ', g.SoNguoi, N' người · ', FORMAT(g.Tien, 'N0', 'vi-VN'), N' đ'), 300),
           (SELECT Nd = CONCAT(N'Tạm ứng đã chi quá ', @han, N' ngày chưa hoàn ứng. Người tạm ứng đã được nhắc hằng ngày.'),
                   Kieu = 'MOTLAN', Khoa = CONCAT('TUTREO-QL|', @ngay), Gui = 'he-thong' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           '/QuanLyTamUng/Index#tam-ung', 'warn', 0, 0, GETDATE(), 'he-thong', GETDATE()
    FROM g
    WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.UserId = g.UserId AND x.LoaiNhac = 'TAICHINH' AND x.NgayTao >= CAST(GETDATE() AS DATE)
                        AND ISJSON(x.NoiDung) = 1 AND JSON_VALUE(x.NoiDung, '$.Khoa') = CONCAT('TUTREO-QL|', @ngay));
    SET @so += @@ROWCOUNT;
    SELECT @so SoNhac;
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
/* =====================================================================================================
   THU – CHI › CHI — Chi-A (13/12/2026): tab «Tổng quan chi» + «Chi phí thực tế» trong /QuanLyChi/Index
   Đề xuất: DOCUMENTS/TaiChinh/DeXuat_ThuChi_PhanChi_4Hinh_13-12.md (chủ dự án «làm tiếp» sau Thu Đợt C).
   Đã chạy: DEV 13/12/2026 · PROD: chưa
   CHỈ ĐỌC — không tạo bảng, không ghi dữ liệu. Một nguồn số (không chép):
     · Biến phí thực tế  = dbo.fn_DUAN_ChiPhiThucTe (TinhVao = 1) — cùng nguồn Lãi lỗ / Điều hành / Chi phí dự án
     · Định phí thực tế  = lương đã phân bổ theo tháng DUAN_PHANBO_CHIPHINHANSU (Loai DUAN = phân bổ về dự án; BENCH / NOIBO = chung)
     · Kế hoạch biến phí = kế hoạch chi phí dự án ĐÃ DUYỆT, phần biến phí (16/12: fn_DUAN_KeHoachHieuLuc — toàn kỳ dự án)
     · Kế hoạch định phí = Kế hoạch tài chính năm (sp_TC_KeHoachNam) — màn tự tính bằng SBTcKeHoach.tinh (một công thức), không ở đây
   dbo.sp_TC_Chi @iLenh: tong (tổng hợp năm) | ds (danh sách khoản chi năm, lọc DuAnId / Nhom) — trả 1 cột Json.
   Quyền: BE api/quanlychi/tcchi-doc (Xem «Quản lý chi»).
   Phục hồi: DROP PROCEDURE dbo.sp_TC_Chi (không đụng dữ liệu).
   ===================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_TC_Chi
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = N'{}',
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF ISJSON(@iJson) <> 1 SET @iJson = N'{}';
    DECLARE @lenh VARCHAR(30) = LOWER(LTRIM(RTRIM(ISNULL(@iLenh, ''))));
    IF @lenh NOT IN ('tong', 'ds') THROW 52301, N'Chức năng không hợp lệ.', 1;
    DECLARE @homNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @nam INT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Nam') AS INT), YEAR(GETDATE()));
    IF @nam < 2000 OR @nam > 2100 THROW 52302, N'Năm không hợp lệ.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE UserName = @iNguoi AND IsDeleted = 0) THROW 52303, N'Không xác định được người dùng.', 1;
    DECLARE @dau DATE = DATEFROMPARTS(@nam, 1, 1), @cuoi DATE = DATEFROMPARTS(@nam, 12, 31);

    /* ---- khoản chi thực tế trong năm (biến phí) ---- */
    SELECT f.DuAnId, f.Ngay, f.Nguon, f.NguonId, f.SoTien, f.NoiDung, f.TrangThai, f.Url, f.NghiTrung,
           CASE f.Nguon WHEN 'TUCHI' THEN N'Chi trực tiếp' WHEN 'THOIVU' THEN N'Nhân công thời vụ' WHEN 'CONGTAC' THEN N'Công tác phí – tạm ứng'
                        WHEN 'DNTT' THEN N'Thanh toán theo đề nghị' WHEN 'PHIEUCHI' THEN N'Phiếu chi' WHEN 'GHINHAN' THEN N'Ghi nhận theo kế hoạch'
                        WHEN 'DINHKY' THEN N'Chi phí định kỳ' WHEN 'TAISAN' THEN N'Thiết bị giao dự án' WHEN 'XE' THEN N'Xe – phương tiện'
                        WHEN 'THUCHIEN' THEN N'Chi phí thực hiện (QLDA 360)' ELSE f.Nguon END Nhom
    INTO #cp
    FROM dbo.fn_DUAN_ChiPhiThucTe(@dau, @cuoi) f
    WHERE f.TinhVao = 1 AND f.DuAnId IS NOT NULL
    OPTION (MAXRECURSION 1000);
    /* 16/12: tạm ứng chưa quyết toán không phải chi phí (ThucChi_TamUng_16-12) — giữ riêng để nhắc quyết toán */
    SELECT f.DuAnId, f.Ngay, f.Nguon, f.NguonId, f.SoTien, f.NoiDung, f.TrangThai, f.Url INTO #tu
    FROM dbo.fn_DUAN_ChiPhiThucTe(@dau, @cuoi) f WHERE f.TinhVao = 0 AND f.Nguon = 'CONGTAC' OPTION (MAXRECURSION 1000);
    -- phân loại khoản chi (Đợt 8) nếu đã gán thì dùng tên khoản đó
    UPDATE c SET Nhom = CASE p.Khoan WHEN 'THUENGOAI' THEN N'Thuê dịch vụ ngoài' WHEN 'VATTU' THEN N'Thiết bị – vật tư' WHEN 'NHANCONG' THEN N'Nhân công'
                                     WHEN 'KHAC_TK' THEN N'Triển khai khác' WHEN 'XT_A' THEN N'Xúc tiến (a)' WHEN 'XT_B' THEN N'Xúc tiến (b)' WHEN 'VH' THEN N'Vận hành dự án' ELSE c.Nhom END
    FROM #cp c JOIN dbo.DUAN_CHIPHI_PHANLOAI p ON p.Nguon = c.Nguon AND p.NguonId = c.NguonId;

    /* ---- định phí: lương đã phân bổ theo tháng ---- */
    SELECT Thang, DuAnId = CASE WHEN Loai = 'DUAN' THEN DuAnId END, SoTien = SUM(ISNULL(ChiPhiPhanBo, 0))
    INTO #lg
    FROM dbo.DUAN_PHANBO_CHIPHINHANSU
    WHERE Nam = @nam AND IsDeleted = 0
    GROUP BY Thang, CASE WHEN Loai = 'DUAN' THEN DuAnId END;

    IF @lenh = 'ds'
    BEGIN
        DECLARE @da UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS UNIQUEIDENTIFIER);
        DECLARE @nhom NVARCHAR(100) = NULLIF(JSON_VALUE(@iJson, '$.Nhom'), '');
        SELECT (
            SELECT x.Ngay, CAST(x.DuAnId AS VARCHAR(36)) DuAnId, d.MaDuAn Ma, d.TenDuAn Ten, x.Nguon, x.NguonId, x.Nhom, x.NoiDung, x.TrangThai, x.SoTien, x.Url, x.NghiTrung, x.DinhPhi, x.TinhVao
            FROM (
                SELECT Ngay, DuAnId, Nguon, NguonId, Nhom, NoiDung, TrangThai, SoTien, Url, NghiTrung, 0 DinhPhi, 1 TinhVao FROM #cp
                UNION ALL   -- chỉ trả khi màn hình mới hỏi (màn cũ cộng mọi dòng nhận được)
                SELECT Ngay, DuAnId, Nguon, NguonId, N'Công tác phí – tạm ứng', NoiDung, TrangThai, SoTien, Url, 0, 0, 0 FROM #tu WHERE JSON_VALUE(@iJson, '$.KemTamUng') = '1'
                UNION ALL
                SELECT EOMONTH(DATEFROMPARTS(@nam, l.Thang, 1)), l.DuAnId, 'LUONG', NULL,
                       CASE WHEN l.DuAnId IS NULL THEN N'Định phí chung (lương)' ELSE N'Định phí phân bổ (lương)' END,
                       CONCAT(N'Lương phân bổ tháng ', l.Thang, N'/', @nam, CASE WHEN l.DuAnId IS NULL THEN N' — không thuộc dự án' ELSE N' — theo giờ công' END),
                       N'Phân bổ lương', l.SoTien, '/Luong/SoLuong', 0, 1, 1
                FROM #lg l
            ) x
            LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.DuAnId
            WHERE (@da IS NULL OR x.DuAnId = @da) AND (@nhom IS NULL OR x.Nhom = @nhom)
            ORDER BY x.Ngay DESC, d.MaDuAn
            FOR JSON PATH, INCLUDE_NULL_VALUES) Json;
        RETURN;
    END

    /* ---- kế hoạch chi phí dự án bản mới nhất ---- */
    SELECT a.DuAnId, k.BienPhi KeHoach, 2 TrangThai, k.PhienBan
    INTO #kh
    FROM (SELECT DISTINCT DuAnId FROM dbo.DUAN_KEHOACH_CHIPHI WHERE ISNULL(IsDeleted, 0) = 0 AND DuAnId IS NOT NULL) a CROSS APPLY dbo.fn_DUAN_KeHoachHieuLuc(a.DuAnId) k;

    /* ---- luỹ kế toàn kỳ dự án (để so với kế hoạch toàn kỳ) ---- */
    SELECT f.DuAnId, SUM(f.SoTien) SoTien INTO #lk
    FROM dbo.fn_DUAN_ChiPhiThucTe('2020-01-01', @homNay) f
    WHERE f.TinhVao = 1 AND f.DuAnId IS NOT NULL GROUP BY f.DuAnId
    OPTION (MAXRECURSION 1000);
    INSERT #lk SELECT DuAnId, SUM(ISNULL(ChiPhiPhanBo, 0)) FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE IsDeleted = 0 AND Loai = 'DUAN' AND DuAnId IS NOT NULL GROUP BY DuAnId;

    SELECT da.Id, da.MaDuAn Ma, da.TenDuAn Ten, ld.TenGoi Nhom, pb.TenGoi Phong, CAST(ISNULL(da.GiaTriHD, 0) AS DECIMAL(18, 0)) GiaTriHD
    INTO #da
    FROM dbo.DUAN_QUANLYDUAN da
    LEFT JOIN dbo.DM_LOAIDUAN ld ON ld.Id = da.LoaiDuAnId
    LEFT JOIN dbo.TAIKHOAN tk ON tk.Id = da.NguoiChuTriId
    LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = tk.NhanSuId
    LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = ns.PhongBanId
    WHERE da.IsDeleted = 0 AND (EXISTS (SELECT 1 FROM #cp c WHERE c.DuAnId = da.Id) OR EXISTS (SELECT 1 FROM #lg l WHERE l.DuAnId = da.Id));

    SELECT (
        SELECT @nam Nam,
               (SELECT m.T,
                       ISNULL((SELECT SUM(SoTien) FROM #cp WHERE MONTH(Ngay) = m.T), 0) BienPhi,
                       ISNULL((SELECT SUM(SoTien) FROM #lg WHERE Thang = m.T AND DuAnId IS NOT NULL), 0) LuongDuAn,
                       ISNULL((SELECT SUM(SoTien) FROM #lg WHERE Thang = m.T AND DuAnId IS NULL), 0) LuongChung
                FROM (VALUES (1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12)) m(T) FOR JSON PATH) Thang,
               (SELECT CAST(d.Id AS VARCHAR(36)) Id, d.Ma, d.Ten, d.Nhom, d.Phong, d.GiaTriHD,
                       k.KeHoach, k.TrangThai TrangThaiKH,
                       ISNULL((SELECT SUM(SoTien) FROM #cp c WHERE c.DuAnId = d.Id), 0) BienPhi,
                       ISNULL((SELECT SUM(SoTien) FROM #lg l WHERE l.DuAnId = d.Id), 0) DinhPhi,
                       ISNULL((SELECT SUM(SoTien) FROM #lk l WHERE l.DuAnId = d.Id), 0) LuyKe,
                       ISNULL((SELECT SUM(SoTien) FROM #cp c WHERE c.DuAnId = d.Id AND DATEPART(QUARTER, c.Ngay) = 1), 0) + ISNULL((SELECT SUM(SoTien) FROM #lg l WHERE l.DuAnId = d.Id AND l.Thang BETWEEN 1 AND 3), 0) Q1,
                       ISNULL((SELECT SUM(SoTien) FROM #cp c WHERE c.DuAnId = d.Id AND DATEPART(QUARTER, c.Ngay) = 2), 0) + ISNULL((SELECT SUM(SoTien) FROM #lg l WHERE l.DuAnId = d.Id AND l.Thang BETWEEN 4 AND 6), 0) Q2,
                       ISNULL((SELECT SUM(SoTien) FROM #cp c WHERE c.DuAnId = d.Id AND DATEPART(QUARTER, c.Ngay) = 3), 0) + ISNULL((SELECT SUM(SoTien) FROM #lg l WHERE l.DuAnId = d.Id AND l.Thang BETWEEN 7 AND 9), 0) Q3,
                       ISNULL((SELECT SUM(SoTien) FROM #cp c WHERE c.DuAnId = d.Id AND DATEPART(QUARTER, c.Ngay) = 4), 0) + ISNULL((SELECT SUM(SoTien) FROM #lg l WHERE l.DuAnId = d.Id AND l.Thang BETWEEN 10 AND 12), 0) Q4
                FROM #da d LEFT JOIN #kh k ON k.DuAnId = d.Id ORDER BY d.Ma FOR JSON PATH, INCLUDE_NULL_VALUES) DuAn,
               (SELECT Nhom, SUM(SoTien) SoTien, COUNT(*) So FROM #cp GROUP BY Nhom ORDER BY SUM(SoTien) DESC FOR JSON PATH) NhomChi,
               JSON_QUERY((SELECT
                    (SELECT COUNT(*) FROM #da d JOIN #kh k ON k.DuAnId = d.Id JOIN (SELECT DuAnId, SUM(SoTien) S FROM #lk GROUP BY DuAnId) l ON l.DuAnId = d.Id
                     WHERE ISNULL(k.KeHoach, 0) > 0 AND l.S > k.KeHoach) VuotKH,
                    (SELECT COUNT(*) FROM #da d WHERE NOT EXISTS (SELECT 1 FROM #kh k WHERE k.DuAnId = d.Id AND ISNULL(k.KeHoach, 0) > 0)) ChuaKH,
                    (SELECT COUNT(*) FROM #tu WHERE Ngay < DATEADD(DAY, -30, @homNay)) TamUngQuaHan,
                    ISNULL((SELECT SUM(SoTien) FROM #tu WHERE Ngay < DATEADD(DAY, -30, @homNay)), 0) TienTamUngQuaHan,
                    (SELECT COUNT(*) FROM #cp WHERE Nguon = 'DNTT' AND TrangThai LIKE N'Đã duyệt%') DnttChuaChi,
                    ISNULL((SELECT SUM(SoTien) FROM #cp WHERE Nguon = 'DNTT' AND TrangThai LIKE N'Đã duyệt%'), 0) TienDnttChuaChi,
                    (SELECT COUNT(*) FROM #cp WHERE NghiTrung = 1) NghiTrung
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) Viec
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) Json;
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
/* qlda_baotri_14-12: TrangThaiDuAnId 3/4 (bảo hành / duy trì) → giai đoạn BAOHANH + không tính quá hạn. Phục hồi: _truoc_baotri_<SP>_<DEV|PROD>.sql */

/* qlda_tongquan_bgd_11-12.sql — sp_QLDA_TongQuan: Ban Giám đốc (fn_QCV_LaBanGiamDoc, Cấu hình chung) mặc định thấy mọi dự án,
   «Dự án của tôi» = tất cả dự án (nút vẫn tô chọn). Người khác không đổi. CREATE OR ALTER, chạy lại được.
   Phục hồi: qlda_tongquan_truoc_bgd_11-12.sql (md5 7590C4B2, DEV = PROD).
   ĐÃ CHẠY: DEV ✓ + PROD ✓ 11/12/2026 khuya (chủ dự án «Chạy PROD»; PROD hienltt/admin «Của tôi» = 200 = tất cả, người ngoài BGĐ không đổi) */
/* qlda_tongquan_xemtheo_11-12.sql — sp_QLDA_TongQuan thêm «Xem theo» (Dự án của tôi / Phòng / Toàn công ty), chủ dự án duyệt 11/12 khuya.
   Idempotent (CREATE OR ALTER). Bản trước: md5 679CFBDB… (DEV = PROD) — phục hồi bằng định nghĩa đó (sao lưu cùng thư mục: qlda_tongquan_truoc_xemtheo_11-12.sql).
   ĐÃ CHẠY: DEV 11/12/2026 ✓ (md5 4F92BE5B; không chọn Xem theo = kết quả như cũ)  ·  PROD chưa (chờ chủ dự án) */
/* ============================================================================
   QLDA › 01. Tổng quan — theo hình 19 «Mô tả smartbee» (11/12/2026), màn /DashBoardDuAn
   «Dashboard tiến độ, doanh thu, chi phí, dòng tiền và cảnh báo dự án». CHỈ ĐỌC.
   Nguồn dùng chung (cùng số với các màn khác):
     - Doanh thu ghi nhận = đợt thanh toán có ngày nghiệm thu / thực tế trong năm (như sp_DUAN_LaiLo_GetList), quy VND.
     - Chi phí thực tế = fn_DUAN_ChiPhiThucTe (TinhVao = 1). Thực chi = phần chi bằng tiền (bỏ GHINHAN / DINHKY / THUCHIEN ước tính).
     - Thực thu = phiếu thu + đợt đã thu chưa có phiếu (như fn_DUAN_ThucThu), trong năm.
     - Công nợ phải thu = doanh thu nghiệm thu luỹ kế − thực thu luỹ kế (không âm), dự án trong phạm vi.
   Trạng thái tiến độ (dự án đang thực hiện; đặc tả 2.1):
     Trễ hạn  = quá hạn dự án mà tiến độ < 100%.
     Sắp trễ  = tiến độ thấp hơn kế hoạch theo thời gian (≥ 10 điểm %) hoặc còn ≤ 14 ngày mà chưa xong.
     Đúng tiến độ = còn lại. Tiến độ % = báo cáo tiến độ Leader mới nhất, chưa có thì % nhập ở dự án.
   Phạm vi: @iToanBo = 1 (BE: toàn quyền dự án / Kế toán / ceo) thấy mọi dự án; còn lại = fn_DUAN_TrongPhamVi.
   Tiền: chỉ trả khi @iXemTien = 1 (BE: CanViewProjectContract), ngược lại NULL.
   11/12/2026 khuya — chủ dự án chọn «Thêm Xem theo 3 nút»: @iPhamVi = 'TOI' (dự án tôi chủ trì / quản lý chấm công còn hiệu lực — vai Leader)
     · 'PHONG' (dự án do tôi hoặc người tôi quản lý trực tiếp chủ trì — vai Trưởng phòng, cùng nguồn TAIKHOAN.NguoiQuanLyId / TAIKHOAN_NGUOIQUANLY như
       «Việc phòng») · NULL / 'CONGTY' = như cũ (toàn bộ hoặc fn_DUAN_TrongPhamVi). Vai không có thì phạm vi đó bị bỏ qua (về như cũ).
     Tiền vẫn theo @iXemTien. Thêm result set cuối (8): CoToi / CoPhong / CoCongTy / Dang — để FE vẽ nút «Xem theo».
   ĐÃ CHẠY: DEV 11/12/2026 ✓ (ceo 0,5 s; nhidh chỉ dự án mình, tiền NULL)  ·  PROD 11/12/2026 ✓ (chủ dự án «Chạy PROD»)
   Phục hồi: DROP PROCEDURE dbo.sp_QLDA_TongQuan;
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.sp_QLDA_TongQuan
    @iUserName varchar(256), @iNam int = NULL, @iToanBo bit = 0, @iXemTien bit = 0,
    @iLoaiDuAnId uniqueidentifier = NULL, @iTrangThai varchar(10) = NULL, @iPhongBanId uniqueidentifier = NULL,
    @iPhamVi varchar(10) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    DECLARE @nay date = CAST(GETDATE() AS date);
    DECLARE @nam int = ISNULL(@iNam, YEAR(@nay));
    IF @nam < 2000 OR @nam > 2100 THROW 50601, N'Năm không hợp lệ.', 1;
    DECLARE @tu date = DATEFROMPARTS(@nam, 1, 1), @den date = DATEFROMPARTS(@nam, 12, 31);
    DECLARE @tuT date = DATEFROMPARTS(@nam - 1, 1, 1), @denT date = DATEFROMPARTS(@nam - 1, 12, 31);
    IF dbo.fn_HT_LaCeoDonVi(@iUserName) = 1 OR dbo.fn_HT_CoChucNang(@iUserName, 'duan_moiduancontroller') = 1 SELECT @iToanBo = 1, @iXemTien = 1;
    /* 11/12/2026 khuya chủ dự án «quyền thuộc Ban Giám đốc: mặc định thấy được tất cả dự án, của tôi là tất cả».
       Ban Giám đốc = dbo.fn_QCV_LaBanGiamDoc (danh sách ở Cấu hình chung, dùng chung với Tổng quan Quản lý việc). Tiền vẫn theo @iXemTien. */
    DECLARE @bgd bit = CASE WHEN dbo.fn_QCV_LaBanGiamDoc(@iUserName) = 1 THEN 1 ELSE 0 END;
    IF @bgd = 1 SET @iToanBo = 1;

    /* «Xem theo» (11/12 khuya): vai Leader / Trưởng phòng từ dữ liệu sẵn có */
    DECLARE @me uniqueidentifier, @nsMe uniqueidentifier;
    SELECT TOP 1 @me = Id, @nsMe = NhanSuId FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;
    DECLARE @nv TABLE (Id uniqueidentifier PRIMARY KEY);
    INSERT @nv SELECT t.Id FROM dbo.TAIKHOAN t WHERE t.NguoiQuanLyId = @me AND ISNULL(t.IsDeleted, 0) = 0
        UNION SELECT x.TaiKhoanId FROM dbo.TAIKHOAN_NGUOIQUANLY x WHERE x.NguoiQuanLyId = @me AND ISNULL(x.IsDeleted, 0) = 0 AND x.TaiKhoanId IS NOT NULL;
    DECLARE @daToi TABLE (Id uniqueidentifier PRIMARY KEY);
    INSERT @daToi SELECT d.Id FROM dbo.DUAN_QUANLYDUAN d WHERE ISNULL(d.IsDeleted, 0) = 0
        AND (d.NguoiChuTriId = @me OR (@nsMe IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId = d.Id AND q.NhanSuId = @nsMe AND q.TrangThai = 1
                                                                    AND ISNULL(CAST(q.HetHan AS date), '99991231') >= @nay)));
    DECLARE @coToi bit = CASE WHEN EXISTS (SELECT 1 FROM @daToi) THEN 1 ELSE 0 END, @coPhong bit = CASE WHEN EXISTS (SELECT 1 FROM @nv) THEN 1 ELSE 0 END;
    SET @iPhamVi = UPPER(NULLIF(LTRIM(RTRIM(@iPhamVi)), ''));
    DECLARE @pvGoc varchar(20) = @iPhamVi;
    IF @bgd = 1 SET @coToi = 1;
    IF @bgd = 1 AND @iPhamVi = 'TOI' SET @iPhamVi = NULL;   -- Ban Giám đốc: «Dự án của tôi» = tất cả dự án
    IF NOT ((@iPhamVi = 'TOI' AND @coToi = 1) OR (@iPhamVi = 'PHONG' AND @coPhong = 1)) SET @iPhamVi = NULL;

    /* dự án trong phạm vi + lọc loại / phòng ban (phòng ban của người chủ trì) */
    SELECT d.Id, d.MaDuAn, d.TenDuAn, d.LoaiDuAnId, d.NguoiChuTriId, CAST(ISNULL(d.GiaTriHD, 0) AS decimal(18, 0)) GiaTriHD,
           CAST(ISNULL(d.TongDuToan, 0) AS decimal(18, 0)) TongDuToan, ISNULL(d.TienDo, 0) TienDoNhap,
           CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau, d.NgayTao) AS date) BatDau, CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date) KetThuc,
           CAST(d.BaoHanh_DenNgay AS date) HetBaoHanh,
           CAST(CASE WHEN ISNULL(d.TrangThaiDuAnId, 0) IN (6, 9) OR (ISNULL(d.TrangThaiDuAnId, 0) NOT BETWEEN 1 AND 9 AND ISNULL(d.IsActived, 1) = 0) THEN 1 ELSE 0 END AS bit) DaDong,
           CAST(CASE WHEN d.TrangThaiDuAnId IN (3, 4) THEN 1 ELSE 0 END AS bit) BaoTri   -- 14/12 bảo hành / duy trì
    INTO #da
    FROM dbo.DUAN_QUANLYDUAN d
    LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = d.NguoiChuTriId
    WHERE ISNULL(d.IsDeleted, 0) = 0
      AND (   (@iPhamVi IS NULL AND (@iToanBo = 1 OR dbo.fn_DUAN_TrongPhamVi(@iUserName, d.Id) = 1))
           OR (@iPhamVi = 'TOI' AND d.Id IN (SELECT Id FROM @daToi))
           OR (@iPhamVi = 'PHONG' AND (d.NguoiChuTriId = @me OR d.NguoiChuTriId IN (SELECT Id FROM @nv))))
      AND (@iLoaiDuAnId IS NULL OR d.LoaiDuAnId = @iLoaiDuAnId)
      AND (@iPhongBanId IS NULL OR ct.PhongBanId = @iPhongBanId);

    /* tiến độ % + trạng thái (dự án chưa đóng, đã bắt đầu đến hết năm chọn) */
    SELECT a.*, CAST(ISNULL(b.TienDo, a.TienDoNhap) AS decimal(9, 1)) TienDo,
           CAST(CASE WHEN a.KetThuc IS NULL OR a.BatDau IS NULL OR a.KetThuc <= a.BatDau THEN NULL
                     WHEN @nay >= a.KetThuc THEN 100.0 WHEN @nay <= a.BatDau THEN 0.0
                     ELSE 100.0 * DATEDIFF(DAY, a.BatDau, @nay) / DATEDIFF(DAY, a.BatDau, a.KetThuc) END AS decimal(9, 1)) KeHoach
    INTO #th
    FROM #da a
    OUTER APPLY (SELECT TOP 1 CAST(r.TienDo AS decimal(9, 1)) TienDo FROM dbo.DUAN_BAOCAO_TIENDO r
                 WHERE r.DuAnId = a.Id AND ISNULL(r.IsDeleted, 0) = 0 AND r.TienDo IS NOT NULL ORDER BY ISNULL(r.DenNgay, r.NgayTao) DESC, r.NgayTao DESC) b
    WHERE a.DaDong = 0 AND (a.BatDau IS NULL OR a.BatDau <= @den);
    ALTER TABLE #th ADD TrangThai varchar(10);
    UPDATE #th SET TrangThai = CASE
        WHEN BaoTri = 1 THEN 'DUNG'
        WHEN TienDo < 100 AND KetThuc IS NOT NULL AND KetThuc < @nay THEN 'TRE'
        WHEN TienDo < 100 AND ((KeHoach IS NOT NULL AND TienDo + 10 < KeHoach) OR (KetThuc IS NOT NULL AND KetThuc <= DATEADD(DAY, 14, @nay))) THEN 'SAP'
        ELSE 'DUNG' END;
    IF @iTrangThai IN ('DUNG', 'SAP', 'TRE')
    BEGIN
        DELETE #th WHERE TrangThai <> @iTrangThai;
        DELETE a FROM #da a WHERE NOT EXISTS (SELECT 1 FROM #th t WHERE t.Id = a.Id);
    END

    /* tiền (chỉ khi được xem) */
    CREATE TABLE #dt (DuAnId uniqueidentifier, Ngay date, SoTien decimal(18, 0));
    CREATE TABLE #cp (DuAnId uniqueidentifier, Ngay date, SoTien decimal(18, 0), TienMat bit);
    CREATE TABLE #thu (DuAnId uniqueidentifier, Ngay date, SoTien decimal(18, 0));
    IF @iXemTien = 1
    BEGIN
        INSERT #dt
        SELECT d.DuAnId, CAST(COALESCE(d.NgayNghiemThu, d.NgayThucTe) AS date),
               dbo.fn_TC_DotDoanhThu(d.Id) * COALESCE(d.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(d.MaTienTe, h.MaTienTe), COALESCE(d.NgayNghiemThu, d.NgayThucTe)), 1)
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d JOIN #da a ON a.Id = d.DuAnId
        LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = d.HopDongId
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND COALESCE(d.NgayNghiemThu, d.NgayThucTe) IS NOT NULL AND COALESCE(d.NgayNghiemThu, d.NgayThucTe) <= @den;

        INSERT #cp
        SELECT f.DuAnId, CAST(f.Ngay AS date), f.SoTien, CAST(CASE WHEN f.Nguon IN ('GHINHAN', 'DINHKY', 'THUCHIEN') THEN 0 ELSE 1 END AS bit)
        FROM dbo.fn_DUAN_ChiPhiThucTe('20000101', @den) f JOIN #da a ON a.Id = f.DuAnId
        WHERE ISNULL(f.TinhVao, 1) = 1;

        INSERT #thu
        SELECT t.DuAnId, CAST(COALESCE(t.NgayChungTu, t.NgayTao) AS date), ISNULL(t.TongThu, 0)
        FROM dbo.TAICHINH_QUANLYTHU t JOIN #da a ON a.Id = t.DuAnId
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND CAST(COALESCE(t.NgayChungTu, t.NgayTao) AS date) <= @den
        UNION ALL
        SELECT x.DuAnId, CAST(COALESCE(x.NgayThucTe, x.NgayDuKien) AS date), ISNULL(x.SoTien, 0)
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #da a ON a.Id = x.DuAnId
        WHERE ISNULL(x.IsDeleted, 0) = 0 AND (x.NgayThucTe IS NOT NULL OR x.DaThanhToan = 1)
          AND CAST(COALESCE(x.NgayThucTe, x.NgayDuKien, @den) AS date) <= @den
          AND NOT EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC k WHERE k.DotThanhToanId = x.Id AND ISNULL(k.IsDeleted, 0) = 0 AND k.Loai = 'CANTRU');
    END

    /* 1. đầu trang: 6 thẻ + dòng tiền */
    DECLARE @dtN decimal(18, 0) = (SELECT SUM(SoTien) FROM #dt WHERE Ngay >= @tu),
            @cpN decimal(18, 0) = (SELECT SUM(SoTien) FROM #cp WHERE Ngay >= @tu),
            @thuN decimal(18, 0) = (SELECT SUM(SoTien) FROM #thu WHERE Ngay >= @tu),
            @chiN decimal(18, 0) = (SELECT SUM(SoTien) FROM #cp WHERE Ngay >= @tu AND TienMat = 1);
    -- 16/12: tạm ứng chưa quyết toán không phải chi phí (ThucChi_TamUng_16-12), nhưng tiền đã ra khỏi quỹ → vẫn ở «Thực chi» / dòng tiền
    IF @iXemTien = 1
        SET @chiN = ISNULL(@chiN, 0) + ISNULL((SELECT SUM(f.SoTien) FROM dbo.fn_DUAN_ChiPhiThucTe(@tu, @den) f JOIN #da a ON a.Id = f.DuAnId WHERE f.TinhVao = 0 AND f.Nguon = 'CONGTAC'), 0);
    SELECT
        (SELECT COUNT(*) FROM #da a WHERE (a.BatDau IS NULL OR a.BatDau <= @den) AND (a.DaDong = 0 OR a.KetThuc >= @tu)) TongDuAn,   -- còn mở, hoặc đã đóng mà kết thúc trong năm
        (SELECT COUNT(*) FROM #da a WHERE a.BatDau <= @denT AND (a.KetThuc IS NULL OR a.KetThuc >= @tuT)) TongDuAnNamTruoc,
        (SELECT COUNT(*) FROM #th) DangThucHien,
        @iXemTien XemTien, @nam Nam,
        CASE WHEN @iXemTien = 1 THEN (SELECT SUM(GiaTriHD) FROM #da a WHERE (a.BatDau IS NULL OR a.BatDau <= @den) AND (a.DaDong = 0 OR a.KetThuc >= @tu)) END GiaTriHD,
        CASE WHEN @iXemTien = 1 THEN ISNULL(@dtN, 0) END DoanhThu,
        CASE WHEN @iXemTien = 1 THEN ISNULL(@cpN, 0) END ChiPhi,
        CASE WHEN @iXemTien = 1 THEN ISNULL(@dtN, 0) - ISNULL(@cpN, 0) END LoiNhuan,
        CASE WHEN @iXemTien = 1 THEN ISNULL(@thuN, 0) END ThucThu,
        CASE WHEN @iXemTien = 1 THEN ISNULL(@chiN, 0) END ThucChi,
        CASE WHEN @iXemTien = 1 THEN ISNULL(@thuN, 0) - ISNULL(@chiN, 0) END DongTienRong,
        CASE WHEN @iXemTien = 1 THEN (SELECT SUM(CASE WHEN n > 0 THEN n ELSE 0 END) FROM (
            SELECT ISNULL((SELECT SUM(SoTien) FROM #dt x WHERE x.DuAnId = a.Id), 0) - ISNULL((SELECT SUM(SoTien) FROM #thu y WHERE y.DuAnId = a.Id), 0) n FROM #da a) z) END CongNo;

    /* 2. tiến độ các dự án đang thực hiện */
    SELECT SUM(CASE WHEN TrangThai = 'DUNG' THEN 1 ELSE 0 END) Dung, SUM(CASE WHEN TrangThai = 'SAP' THEN 1 ELSE 0 END) Sap,
           SUM(CASE WHEN TrangThai = 'TRE' THEN 1 ELSE 0 END) Tre, COUNT(*) Tong
    FROM #th;

    /* 3. doanh thu – chi phí theo tháng (năm chọn) */
    SELECT m.Thang,
           CASE WHEN @iXemTien = 1 THEN ISNULL((SELECT SUM(SoTien) FROM #dt WHERE Ngay >= @tu AND MONTH(Ngay) = m.Thang), 0) END DoanhThu,
           CASE WHEN @iXemTien = 1 THEN ISNULL((SELECT SUM(SoTien) FROM #cp WHERE Ngay >= @tu AND MONTH(Ngay) = m.Thang), 0) END ChiPhi
    FROM (VALUES (1), (2), (3), (4), (5), (6), (7), (8), (9), (10), (11), (12)) m(Thang)
    ORDER BY m.Thang;

    /* 4. dự án trọng điểm: đang thực hiện, giá trị HĐ lớn nhất (không xem tiền: hạn gần nhất) */
    SELECT TOP 5 CAST(t.Id AS varchar(36)) Id, t.MaDuAn, t.TenDuAn,
           CASE WHEN @iXemTien = 1 THEN t.GiaTriHD END GiaTriHD,
           CASE WHEN @iXemTien = 1 THEN ISNULL((SELECT SUM(SoTien) FROM #dt x WHERE x.DuAnId = t.Id), 0) END DoanhThu,
           CASE WHEN @iXemTien = 1 THEN ISNULL((SELECT SUM(SoTien) FROM #cp x WHERE x.DuAnId = t.Id), 0) END ChiPhi,
           t.TienDo, t.KeHoach, t.KetThuc Han, t.TrangThai
    FROM #th t
    ORDER BY CASE WHEN @iXemTien = 1 THEN t.GiaTriHD ELSE 0 END DESC, CASE WHEN t.TrangThai = 'TRE' THEN 0 WHEN t.TrangThai = 'SAP' THEN 1 ELSE 2 END, t.KetThuc;

    /* 5. cảnh báo & việc cần xử lý */
    SELECT x.Ma, x.Ten, x.So, x.Url, x.MucDo FROM (
        SELECT 1 Tt, 'TRE' Ma, N'Dự án trễ hạn' Ten, (SELECT COUNT(*) FROM #th WHERE TrangThai = 'TRE') So, N'/QuanLyDuAn_QuaHan/Index' Url, 'do' MucDo
        UNION ALL SELECT 2, 'SAPHAN', N'Dự án sắp đến hạn', (SELECT COUNT(*) FROM #th WHERE TienDo < 100 AND KetThuc BETWEEN @nay AND DATEADD(DAY, 30, @nay)), N'/TienDoDuAn/Index', 'cam'
        UNION ALL SELECT 3, 'VUOTCP', N'Chi phí vượt kế hoạch',
            CASE WHEN @iXemTien = 1 THEN (SELECT COUNT(*) FROM #da a CROSS APPLY (SELECT ISNULL(NULLIF((SELECT SUM(ISNULL(k.ThanhTien, 0)) FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU k WHERE k.DuAnId = a.Id), 0), a.TongDuToan) KH) kh
                WHERE kh.KH > 0 AND ISNULL((SELECT SUM(SoTien) FROM #cp c WHERE c.DuAnId = a.Id), 0) > kh.KH) END, N'/ChiPhiDuAn/IndexNew', 'do'
        UNION ALL SELECT 4, 'DENHANTT', N'Hợp đồng đến hạn thanh toán',
            CASE WHEN @iXemTien = 1 THEN (SELECT COUNT(*) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN t JOIN #da a ON a.Id = t.DuAnId
                WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.DaThanhToan, 0) = 0 AND t.NgayThucTe IS NULL AND t.NgayDuKien IS NOT NULL AND CAST(t.NgayDuKien AS date) <= DATEADD(DAY, 7, @nay)) END,
            N'/QuanLyDuAn/QuanLyHopDong', 'cam'
        UNION ALL SELECT 5, 'BAOHANH', N'Dự án sắp hết bảo hành',
            (SELECT COUNT(*) FROM #da a WHERE ISNULL(a.HetBaoHanh, (SELECT MAX(CAST(h.BaoHanh_DenNgay AS date)) FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = a.Id AND ISNULL(h.IsDeleted, 0) = 0))
                BETWEEN @nay AND DATEADD(DAY, 30, @nay)), N'/QuanLyDuAn/Index', 'xanh'
        UNION ALL SELECT 6, 'COHOI', N'Cơ hội lớn chưa ký hợp đồng',
            (SELECT COUNT(*) FROM dbo.KH_COHOI c LEFT JOIN dbo.SYS_GIAIDOANCOHOI g ON g.Id = c.GiaiDoanId
             WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.DuAnId IS NULL AND c.NgayDong IS NULL AND ISNULL(g.KetQua, 0) = 0
               AND ((@iToanBo = 1 AND @iPhamVi IS NULL) OR c.NguoiPhuTrachId = @me OR (@iPhamVi = 'PHONG' AND c.NguoiPhuTrachId IN (SELECT Id FROM @nv)))
               AND ISNULL(c.GiaTriDuKien, 0) >= 1000000000), N'/QuanLyDuAn/CoHoi', 'xanh'
    ) x
    ORDER BY x.Tt;

    /* 6–7. lựa chọn bộ lọc */
    SELECT CAST(Id AS varchar(36)) Id, TenGoi FROM dbo.DM_LOAIDUAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY TenGoi;
    SELECT CAST(Id AS varchar(36)) Id, TenGoi FROM dbo.DM_PHONGBAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY TenGoi;

    /* 8. «Xem theo» (11/12 khuya) */
    SELECT @coToi CoToi, @coPhong CoPhong, CAST(@iToanBo AS bit) CoCongTy, CASE WHEN @bgd = 1 AND UPPER(LTRIM(RTRIM(@pvGoc))) = 'TOI' THEN 'TOI' ELSE ISNULL(@iPhamVi, CASE WHEN @iToanBo = 1 THEN 'CONGTY' ELSE 'CUATOI' END) END Dang;
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
/* qlda_dadong_14-12: dự án đã kết thúc (DaDong) không xếp «Chưa có HĐ» → NGHIEMTHU (hoặc BAOHANH nếu còn hạn bảo hành). Phục hồi: _truoc_dadong_sp_QLDA_DanhSach_<DEV|PROD>.sql */
/* qlda_noibo_14-12: dự án Kế toán đánh dấu nội bộ (DUAN_QUANTRI_CO.LaNoiBo) → DAUTU. Phục hồi: _truoc_noibo_sp_QLDA_DanhSach_<DEV|PROD>.sql */
/* qlda_baotri_14-12: TrangThaiDuAnId 3/4 (bảo hành / duy trì) → giai đoạn BAOHANH + không tính quá hạn. Phục hồi: _truoc_baotri_<SP>_<DEV|PROD>.sql */

/* ============================================================================
   QLDA › 02. Thông tin dự án — danh sách theo hình 20 «Mô tả smartbee» (11/12/2026), đầu màn /QuanLyDuAn/Index. CHỈ ĐỌC.
   Mỗi dòng 1 dự án trong phạm vi + khoảng ngày (dự án giao với [@tu, @den], hoặc còn mở): mã, số HĐ, tên, CĐT, giá trị HĐ,
   thời gian, tiến độ + trạng thái (Đúng / Sắp trễ / Trễ — cùng quy tắc sp_QLDA_TongQuan), doanh thu / chi phí / LN / thực thu / thực chi.
   Giai đoạn (dữ liệu GiaiDoanDuAnId chưa dùng → suy từ dữ liệu sẵn có):
     DAUTU   Đầu tư – Phát triển = dự án nội bộ (không có chủ đầu tư)
     CHUAHD  Chưa có HĐ          = giá trị HĐ = 0 và chưa có hợp đồng
     BAOHANH Bảo hành – Duy trì  = đã nghiệm thu / kết thúc mà còn hạn bảo hành, hoặc hợp đồng thuê bao (ChuKyThueBaoThang > 0)
     NGHIEMTHU Đã nghiệm thu     = có ngày nghiệm thu hoặc trạng thái Kết thúc
     DANGTH  Đang thực hiện      = còn lại
   Tiền chỉ trả khi @iXemTien = 1 (BE: CanViewProjectContract). Phạm vi: @iToanBo (BE: XemToanBoDuAn) hoặc fn_DUAN_TrongPhamVi.
   Bản 2 (11/12): phòng ban phụ trách ưu tiên DUAN_QUANLYDUAN_THONGTINTHEM (chạy SAU qlda_thongtinthem_11-12.sql).
   ĐÃ CHẠY: bản 1 DEV + PROD 11/12 (md5 2313D899)  ·  bản 2: DEV + PROD 11/12 ✓ (chủ dự án «Chạy PROD»)
   Phục hồi: DROP PROCEDURE dbo.sp_QLDA_DanhSach;
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.sp_QLDA_DanhSach
    @iUserName varchar(256), @iTuNgay date = NULL, @iDenNgay date = NULL, @iToanBo bit = 0, @iXemTien bit = 0,
    @iTuKhoa nvarchar(200) = NULL, @iPhongBanId uniqueidentifier = NULL, @iNguoiPhuTrachId uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    DECLARE @nay date = CAST(GETDATE() AS date);
    DECLARE @tu date = ISNULL(@iTuNgay, DATEFROMPARTS(YEAR(@nay), 1, 1)), @den date = ISNULL(@iDenNgay, DATEFROMPARTS(YEAR(@nay), 12, 31));
    IF @den < @tu THROW 50611, N'Khoảng ngày không hợp lệ.', 1;
    IF dbo.fn_HT_LaCeoDonVi(@iUserName) = 1 OR dbo.fn_HT_CoChucNang(@iUserName, 'duan_moiduancontroller') = 1 SELECT @iToanBo = 1, @iXemTien = 1;
    DECLARE @k nvarchar(210) = N'%' + NULLIF(LTRIM(RTRIM(@iTuKhoa)), N'') + N'%';

    SELECT d.Id, d.MaDuAn, d.TenDuAn, d.NguoiChuTriId, COALESCE(tt.PhongBanId, ct.PhongBanId) PhongBanId,
           LTRIM(ISNULL(ct.HoLot, '') + ' ' + ISNULL(ct.Ten, '')) NguoiPhuTrach,
           COALESCE(NULLIF(c.TenToChuc, N''), NULLIF(c.TenDayDu, N''), NULLIF(d.ChuDauTu, N'')) ChuDauTu,
           (SELECT TOP 1 NULLIF(h.SoHopDong, N'') FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = d.Id AND ISNULL(h.IsDeleted, 0) = 0 ORDER BY h.NgayKy DESC) SoHopDong,
           CAST(ISNULL(d.GiaTriHD, 0) AS decimal(18, 0)) GiaTriHD, ISNULL(d.TienDo, 0) TienDoNhap,
           CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date) BatDau, CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date) KetThuc,
           CAST(CASE WHEN ISNULL(d.TrangThaiDuAnId, 0) IN (6, 9) OR (ISNULL(d.TrangThaiDuAnId, 0) NOT BETWEEN 1 AND 9 AND ISNULL(d.IsActived, 1) = 0) THEN 1 ELSE 0 END AS bit) DaDong,
           CAST(d.HoanThanh_NgayNghiemThu AS date) NgayNghiemThu,
           COALESCE(CAST(d.BaoHanh_DenNgay AS date), (SELECT MAX(CAST(h.BaoHanh_DenNgay AS date)) FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = d.Id AND ISNULL(h.IsDeleted, 0) = 0)) HetBaoHanh,
           CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = d.Id AND ISNULL(h.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS bit) CoHD,
           CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = d.Id AND ISNULL(h.IsDeleted, 0) = 0 AND ISNULL(h.ChuKyThueBaoThang, 0) > 0) THEN 1 ELSE 0 END AS bit) ThueBao,
           CAST(CASE WHEN (d.ChuDauTuId IS NULL AND NULLIF(LTRIM(RTRIM(d.ChuDauTu)), N'') IS NULL)
                     OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANTRI_CO qn /* 14/12 cờ nội bộ Kế toán */ WHERE qn.DuAnId = d.Id AND ISNULL(qn.LaNoiBo, 0) = 1) THEN 1 ELSE 0 END AS bit) NoiBo,
           CAST(CASE WHEN d.TrangThaiDuAnId IN (3, 4) THEN 1 ELSE 0 END AS bit) BaoTri   -- 14/12 bảo hành / duy trì
    INTO #da
    FROM dbo.DUAN_QUANLYDUAN d
    LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = d.NguoiChuTriId
    LEFT JOIN dbo.DM_CHUDAUTU c ON c.Id = d.ChuDauTuId
    LEFT JOIN dbo.DUAN_QUANLYDUAN_THONGTINTHEM tt ON tt.DuAnId = d.Id   -- bản 2: phòng ban phụ trách khai ở «Thêm dự án mới»
    WHERE ISNULL(d.IsDeleted, 0) = 0
      AND (@iToanBo = 1 OR dbo.fn_DUAN_TrongPhamVi(@iUserName, d.Id) = 1)
      AND (@iPhongBanId IS NULL OR COALESCE(tt.PhongBanId, ct.PhongBanId) = @iPhongBanId)
      AND (@iNguoiPhuTrachId IS NULL OR d.NguoiChuTriId = @iNguoiPhuTrachId)
      AND (@k IS NULL OR d.MaDuAn LIKE @k COLLATE Latin1_General_CI_AI OR d.TenDuAn LIKE @k COLLATE Latin1_General_CI_AI OR d.ChuDauTu LIKE @k COLLATE Latin1_General_CI_AI
           OR c.TenToChuc LIKE @k COLLATE Latin1_General_CI_AI
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = d.Id AND ISNULL(h.IsDeleted, 0) = 0 AND h.SoHopDong LIKE @k COLLATE Latin1_General_CI_AI));
    /* khoảng ngày: giao [@tu,@den] hoặc còn mở đã bắt đầu trước @den */
    DELETE #da WHERE NOT ((BatDau IS NULL OR BatDau <= @den) AND (DaDong = 0 OR KetThuc IS NULL OR KetThuc >= @tu));

    SELECT a.*, CAST(ISNULL(b.TienDo, a.TienDoNhap) AS decimal(9, 1)) TienDo,
           CAST(CASE WHEN a.KetThuc IS NULL OR a.BatDau IS NULL OR a.KetThuc <= a.BatDau THEN NULL WHEN @nay >= a.KetThuc THEN 100.0 WHEN @nay <= a.BatDau THEN 0.0
                     ELSE 100.0 * DATEDIFF(DAY, a.BatDau, @nay) / DATEDIFF(DAY, a.BatDau, a.KetThuc) END AS decimal(9, 1)) KeHoach
    INTO #r FROM #da a
    OUTER APPLY (SELECT TOP 1 CAST(r.TienDo AS decimal(9, 1)) TienDo FROM dbo.DUAN_BAOCAO_TIENDO r
                 WHERE r.DuAnId = a.Id AND ISNULL(r.IsDeleted, 0) = 0 AND r.TienDo IS NOT NULL ORDER BY ISNULL(r.DenNgay, r.NgayTao) DESC, r.NgayTao DESC) b;
    ALTER TABLE #r ADD TrangThai varchar(10), GiaiDoan varchar(10);
    UPDATE #r SET
        TrangThai = CASE WHEN DaDong = 1 OR TienDo >= 100 THEN 'XONG'
                         WHEN BaoTri = 1 THEN 'DUNG'
                         WHEN KetThuc IS NOT NULL AND KetThuc < @nay THEN 'TRE'
                         WHEN (KeHoach IS NOT NULL AND TienDo + 10 < KeHoach) OR (KetThuc IS NOT NULL AND KetThuc <= DATEADD(DAY, 14, @nay)) THEN 'SAP'
                         ELSE 'DUNG' END,
        GiaiDoan = CASE WHEN BaoTri = 1 THEN 'BAOHANH'
                        WHEN NoiBo = 1 THEN 'DAUTU'
                        WHEN DaDong = 1 THEN CASE WHEN HetBaoHanh >= @nay THEN 'BAOHANH' ELSE 'NGHIEMTHU' END   -- 14/12 đã kết thúc / ngừng: không còn «Chưa có HĐ»
                        WHEN GiaTriHD = 0 AND CoHD = 0 THEN 'CHUAHD'
                        WHEN ThueBao = 1 OR ((NgayNghiemThu IS NOT NULL OR DaDong = 1) AND HetBaoHanh >= @nay) THEN 'BAOHANH'
                        WHEN NgayNghiemThu IS NOT NULL OR DaDong = 1 THEN 'NGHIEMTHU'
                        ELSE 'DANGTH' END;

    CREATE TABLE #t (DuAnId uniqueidentifier PRIMARY KEY, DoanhThu decimal(18, 0), ChiPhi decimal(18, 0), ThucThu decimal(18, 0), ThucChi decimal(18, 0));
    IF @iXemTien = 1
    BEGIN
        INSERT #t (DuAnId) SELECT Id FROM #r;
        UPDATE t SET DoanhThu = x.S FROM #t t CROSS APPLY (SELECT SUM(dbo.fn_TC_DotDoanhThu(d.Id) * COALESCE(d.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(d.MaTienTe, h.MaTienTe), COALESCE(d.NgayNghiemThu, d.NgayThucTe)), 1)) S
            FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = d.HopDongId
            WHERE d.DuAnId = t.DuAnId AND ISNULL(d.IsDeleted, 0) = 0 AND COALESCE(d.NgayNghiemThu, d.NgayThucTe) BETWEEN @tu AND @den) x;
        UPDATE t SET ChiPhi = x.S, ThucChi = x.M FROM #t t JOIN (SELECT f.DuAnId, SUM(CASE WHEN ISNULL(f.TinhVao, 1) = 1 THEN f.SoTien END) S, SUM(CASE WHEN f.Nguon IN ('GHINHAN', 'DINHKY', 'THUCHIEN') THEN 0 ELSE f.SoTien END) M
            FROM dbo.fn_DUAN_ChiPhiThucTe(@tu, @den) f
            WHERE ISNULL(f.TinhVao, 1) = 1 OR f.Nguon = 'CONGTAC'   -- 16/12: tạm ứng chưa quyết toán không phải chi phí (ThucChi_TamUng_16-12), chỉ ở ThucChi (tiền đã ra khỏi quỹ)
            GROUP BY f.DuAnId) x ON x.DuAnId = t.DuAnId;
        UPDATE t SET ThucThu = ISNULL((SELECT SUM(ISNULL(q.TongThu, 0)) FROM dbo.TAICHINH_QUANLYTHU q WHERE q.DuAnId = t.DuAnId AND ISNULL(q.IsDeleted, 0) = 0
                                         AND CAST(COALESCE(q.NgayChungTu, q.NgayTao) AS date) BETWEEN @tu AND @den), 0)
                         + ISNULL((SELECT SUM(ISNULL(x.SoTien, 0)) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.DuAnId = t.DuAnId AND ISNULL(x.IsDeleted, 0) = 0
                                   AND (x.NgayThucTe IS NOT NULL OR x.DaThanhToan = 1) AND CAST(COALESCE(x.NgayThucTe, x.NgayDuKien, @den) AS date) BETWEEN @tu AND @den
                                   AND NOT EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC k WHERE k.DotThanhToanId = x.Id AND ISNULL(k.IsDeleted, 0) = 0 AND k.Loai = 'CANTRU')), 0)
        FROM #t t;
    END

    SELECT CAST(r.Id AS varchar(36)) Id, r.MaDuAn, r.TenDuAn, r.SoHopDong, r.ChuDauTu, r.NguoiPhuTrach, CAST(r.NguoiChuTriId AS varchar(36)) NguoiChuTriId,
           CASE WHEN @iXemTien = 1 THEN r.GiaTriHD END GiaTriHD, r.BatDau, r.KetThuc, r.TienDo, r.KeHoach, r.TrangThai, r.GiaiDoan,
           ISNULL(t.DoanhThu, CASE WHEN @iXemTien = 1 THEN 0 END) DoanhThu, ISNULL(t.ChiPhi, CASE WHEN @iXemTien = 1 THEN 0 END) ChiPhi,
           ISNULL(t.ThucThu, CASE WHEN @iXemTien = 1 THEN 0 END) ThucThu, ISNULL(t.ThucChi, CASE WHEN @iXemTien = 1 THEN 0 END) ThucChi,
           @iXemTien XemTien
    FROM #r r LEFT JOIN #t t ON t.DuAnId = r.Id
    ORDER BY CASE r.TrangThai WHEN 'TRE' THEN 0 WHEN 'SAP' THEN 1 WHEN 'DUNG' THEN 2 ELSE 3 END, r.KetThuc, r.MaDuAn;

    SELECT CAST(Id AS varchar(36)) Id, TenGoi FROM dbo.DM_PHONGBAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY TenGoi;
    SELECT DISTINCT CAST(t.Id AS varchar(36)) Id, LTRIM(ISNULL(t.HoLot, '') + ' ' + ISNULL(t.Ten, '')) Ten
    FROM dbo.DUAN_QUANLYDUAN d JOIN dbo.TAIKHOAN t ON t.Id = d.NguoiChuTriId
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND (@iToanBo = 1 OR dbo.fn_DUAN_TrongPhamVi(@iUserName, d.Id) = 1)
    ORDER BY Ten;
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_ChiPhiSoSanh
    @iLenh    VARCHAR(20) = 'DOC',          -- DOC · CHIA_TRINH · CHIA_DUYET · CHIA_TRALAI · CHIA_MOLAI · CHIA_LS
    @iDuAnId  UNIQUEIDENTIFIER,
    @iNguoi   VARCHAR(256) = NULL,
    @iXemHD   BIT = 0,
    @iMucXem  INT = 2,
    @iLyDo    NVARCHAR(1000) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF ISNULL(@iXemHD, 0) = 0 THROW 51990, N'Chỉ CEO / người toàn quyền Quản lý dự án / Kế toán xem chi phí và phân chia lợi nhuận dự án.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND IsDeleted = 0) THROW 51991, N'Không tìm thấy dự án.', 1;

    DECLARE @duyet BIT = CASE WHEN dbo.fn_HT_LaCeo(@iNguoi) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@iNguoi, 'quanlyduancontroller') & 16 = 16 THEN 1 ELSE 0 END;

    IF @iLenh = 'CHIA_LS'
    BEGIN
        SELECT (SELECT TOP 100 l.HanhDong, l.KeHoach, l.ThucTe, l.TietKiem, l.TyLe, l.Thuong, l.LyDo, l.Nguoi, CONVERT(VARCHAR(16), l.Ngay, 120) Ngay,
                       ISNULL(tk.Ten, tk.UserName) NguoiNhan
                FROM dbo.DUAN_CHIA_TIETKIEM_LS l LEFT JOIN dbo.TAIKHOAN tk ON tk.Id = l.NguoiNhanId
                WHERE l.DuAnId = @iDuAnId ORDER BY l.Id DESC FOR JSON PATH) Json;
        RETURN;
    END

    /* ---------- số liệu: một nguồn ---------- */
    CREATE TABLE #tatca (DuAnId VARCHAR(36), MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), NguoiChuTriId UNIQUEIDENTIFIER, TinhTrang VARCHAR(20),
                         KeHoach DECIMAL(18, 0), TongThucTe DECIMAL(18, 0), TyLeDung DECIMAL(18, 1), LoiNhuanUoc DECIMAL(18, 0));
    EXEC dbo.sp_DUAN_KHCP_TheoDoi @iLenh = 'TATCA', @iDuAnId = @iDuAnId, @iMucXem = @iMucXem, @iUserName = @iNguoi;
    DECLARE @KH DECIMAL(18, 0) = ISNULL((SELECT TOP 1 KeHoach FROM #tatca), 0),
            @TT DECIMAL(18, 0) = ISNULL((SELECT TOP 1 TongThucTe FROM #tatca), 0),
            @TinhTrang VARCHAR(20) = (SELECT TOP 1 TinhTrang FROM #tatca);
    /* 14/12 (test PROD hienltt): TATCA không tính lương phân bổ theo giờ công (chỉ DS / NGUON / CANHBAO) → cộng lương từ
       sp_DUAN_KHCP_NhomChi CT_LUONG (đã chi + tạm tính + ước tính) khi được xem lương — khớp cột «Thực tế» màn Chi phí dự án. */
    DECLARE @luong DECIMAL(18, 0) = 0;
    IF ISNULL(@iMucXem, 0) >= 2
    BEGIN
        CREATE TABLE #nc (J NVARCHAR(MAX));
        INSERT #nc EXEC dbo.sp_DUAN_KHCP_NhomChi @iLenh = 'CT_LUONG', @iDuAnId = @iDuAnId, @iDanhSach = NULL, @iTaiKhoanId = NULL, @iChiDuAnDuocPhanCong = 0, @iMucXem = 2;
        DECLARE @nc NVARCHAR(MAX) = (SELECT STRING_AGG(CAST(J AS NVARCHAR(MAX)), '') FROM #nc);
        IF ISJSON(@nc) = 1
            SET @luong = ISNULL(TRY_CAST(JSON_VALUE(@nc, '$.LuongDaChi') AS DECIMAL(18, 0)), 0) + ISNULL(TRY_CAST(JSON_VALUE(@nc, '$.LuongTamTinh') AS DECIMAL(18, 0)), 0)
                       + ISNULL(TRY_CAST(JSON_VALUE(@nc, '$.LuongUocTinh') AS DECIMAL(18, 0)), 0);
        SET @TT = @TT + @luong;
    END

    DECLARE @d1 DATE = '2025-01-01', @d2 DATE = CAST(GETDATE() AS DATE);
    SELECT f.Nguon, f.NguonId, f.SoTien, f.Ngay, f.NoiDung, f.TrangThai
    INTO #f FROM dbo.fn_DUAN_ChiPhiThucTe(@d1, @d2) f WHERE f.TinhVao = 1 AND f.DuAnId = @iDuAnId OPTION (MAXRECURSION 1000);
    -- 16/12: tạm ứng chưa quyết toán không phải chi phí (ThucChi_TamUng_16-12); còn treo thì chưa tính thưởng
    DECLARE @tuTreo DECIMAL(18, 0) = 0;
    SELECT @tuTreo = ISNULL(SUM(f.SoTien), 0) FROM dbo.fn_DUAN_ChiPhiThucTe('2000-01-01', @d2) f WHERE f.TinhVao = 0 AND f.Nguon = 'CONGTAC' AND f.DuAnId = @iDuAnId OPTION (MAXRECURSION 1000);

    DECLARE @khId UNIQUEIDENTIFIER, @khPB INT, @khTT INT;
    SELECT TOP 1 @khId = Id, @khPB = PhienBan, @khTT = TrangThai FROM dbo.DUAN_KEHOACH_CHIPHI
    WHERE DuAnId = @iDuAnId AND ISNULL(IsDeleted, 0) = 0 ORDER BY PhienBan DESC, NgaySua DESC;

    -- thực tế theo dòng: khoản ghi nhận gắn dòng (mọi phiên bản kế hoạch của dự án), đúng các khoản fn đã tính
    SELECT k.DongKeHoachId, SUM(f.SoTien) ThucTe, COUNT(*) SoKhoan
    INTO #gan FROM #f f JOIN dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k ON f.Nguon = 'GHINHAN' AND f.NguonId = CAST(k.Id AS VARCHAR(36))
    WHERE k.DongKeHoachId IS NOT NULL GROUP BY k.DongKeHoachId;

    SELECT c.Id, ISNULL(n.TenGoi, N'Chi phí khác') Nhom, c.NhomViecId, c.NoiDungChi NoiDung, c.DVT,
           ISNULL(c.SoLuong, c.KhoiLuong) SoLuong, c.DonGia, c.ThoiGian, ISNULL(c.ThanhTien, 0) KeHoach,
           ISNULL(g.ThucTe, 0) ThucTe, ISNULL(g.SoKhoan, 0) SoKhoan, c.GhiChu
    INTO #dong
    FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET c
    LEFT JOIN dbo.DM_CONGVIECTRONGGIAIDOAN n ON n.Id = c.NhomViecId
    LEFT JOIN #gan g ON g.DongKeHoachId = c.Id
    WHERE c.KeHoachId = @khId AND ISNULL(c.IsDeleted, 0) = 0;
    -- khoản gắn dòng của phiên bản cũ (dòng không còn ở phiên bản mới nhất) → vẫn hiện, không mất số
    INSERT #dong (Id, Nhom, NhomViecId, NoiDung, DVT, SoLuong, DonGia, ThoiGian, KeHoach, ThucTe, SoKhoan, GhiChu)
    SELECT c.Id, ISNULL(n.TenGoi, N'Chi phí khác'), c.NhomViecId, c.NoiDungChi + N' (phiên bản kế hoạch cũ)', c.DVT, NULL, NULL, NULL, 0, g.ThucTe, g.SoKhoan, c.GhiChu
    FROM #gan g JOIN dbo.DUAN_KEHOACH_CHIPHI_CHITIET c ON c.Id = g.DongKeHoachId
    LEFT JOIN dbo.DM_CONGVIECTRONGGIAIDOAN n ON n.Id = c.NhomViecId
    WHERE NOT EXISTS (SELECT 1 FROM #dong d WHERE d.Id = g.DongKeHoachId);

    DECLARE @daGan DECIMAL(18, 0) = ISNULL((SELECT SUM(ThucTe) FROM #dong), 0),
            @sumDong DECIMAL(18, 0) = ISNULL((SELECT SUM(KeHoach) FROM #dong), 0);

    -- chưa gắn dòng kế hoạch: theo nguồn + phần dư (lương phân bổ theo giờ công / phải trả NCC)
    SELECT f.Nguon, SUM(f.SoTien) SoTien, COUNT(*) SoKhoan INTO #cg
    FROM #f f
    WHERE NOT (f.Nguon = 'GHINHAN' AND EXISTS (SELECT 1 FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k
                                               WHERE CAST(k.Id AS VARCHAR(36)) = f.NguonId AND k.DongKeHoachId IS NOT NULL))
    GROUP BY f.Nguon;
    DECLARE @du DECIMAL(18, 0) = @TT - @daGan - ISNULL((SELECT SUM(SoTien) FROM #cg), 0);
    IF @du <> 0 INSERT #cg (Nguon, SoTien, SoKhoan) VALUES ('LUONG', @du, 0);

    /* ---------- phân chia tiết kiệm ---------- */
    DECLARE @tyLe DECIMAL(9, 4) = ISNULL((SELECT TOP 1 TRY_CAST(JSON_VALUE(GiaTri, '$.TyLeLeader') AS DECIMAL(9, 4)) FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'DUAN_CHIA_TIETKIEM' AND ISJSON(GiaTri) = 1), 20);
    /* 14/12 chủ dự án «Chỉ triển khai»: phần tiết kiệm tính trên CHI PHÍ TRIỂN KHAI = kế hoạch tổng − chi phí thưởng dự án
       (KeHoachChiPhiService: TongChiPhiKeHoach = ChiPhiTrienKhai + ChiPhiThuong) — quỹ thưởng chưa chi không tính là tiết kiệm. */
    DECLARE @khThuong DECIMAL(18, 0) = ISNULL((SELECT ISNULL(k.ChiPhiThuong, ISNULL(k.TongChiPhiKeHoach, 0) - ISNULL(k.ChiPhiTrienKhai, k.TongChiPhiKeHoach))
                                               FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.Id = @khId), 0);
    IF @khThuong < 0 OR @khThuong > @KH SET @khThuong = 0;
    /* 16/12: phần tiết kiệm chỉ tính theo kế hoạch ĐÃ DUYỆT (fn_DUAN_KeHoachHieuLuc; đang điều chỉnh ở tab 04 → bản đã duyệt) và khi không còn tạm ứng treo */
    DECLARE @khDuyet DECIMAL(19, 0) = (SELECT k.Tong FROM dbo.fn_DUAN_KeHoachHieuLuc(@iDuAnId) k);
    DECLARE @lyDoChua NVARCHAR(300) = CASE
        WHEN @KH <= 0 THEN NULL
        WHEN @khDuyet IS NULL THEN N'Kế hoạch chi phí chưa được duyệt nên chưa tính thưởng. Duyệt kế hoạch trước, rồi trình.'
        WHEN ISNULL(@khTT, 0) <> 2 THEN N'Kế hoạch chi phí đang sửa và chưa duyệt lại nên chưa tính thưởng. Duyệt kế hoạch trước, rồi trình.'
        WHEN @tuTreo > 0 THEN CONCAT(N'Dự án còn ', FORMAT(@tuTreo, N'#,0', 'vi-VN'), N' đ tạm ứng chưa quyết toán nên chưa tính thưởng. Quyết toán xong, rồi trình.') END;
    DECLARE @KHtk DECIMAL(18, 0) = CASE WHEN @khTT = 2 AND @khDuyet IS NOT NULL THEN @khDuyet ELSE @KH END - @khThuong;
    DECLARE @tk DECIMAL(18, 0) = @KHtk - @TT;
    DECLARE @thuong DECIMAL(18, 0) = CASE WHEN @lyDoChua IS NULL AND @KHtk > 0 AND @tk > 0 THEN ROUND(@tk * @tyLe / 100, 0) ELSE 0 END;
    DECLARE @chuTri UNIQUEIDENTIFIER = (SELECT NguoiChuTriId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId);

    IF @iLenh IN ('CHIA_TRINH', 'CHIA_DUYET', 'CHIA_TRALAI', 'CHIA_MOLAI')
    BEGIN
        DECLARE @cu TINYINT = (SELECT TrangThai FROM dbo.DUAN_CHIA_TIETKIEM WHERE DuAnId = @iDuAnId);
        IF @iLenh = 'CHIA_TRINH'
        BEGIN
            IF @cu = 2 THROW 51992, N'Bảng chia lợi nhuận đã duyệt — người duyệt «Mở lại» trước khi trình lại.', 1;
            IF @KHtk <= 0 THROW 51993, N'Dự án chưa có kế hoạch chi phí — chưa tính được phần tiết kiệm.', 1;
            IF @lyDoChua IS NOT NULL THROW 51999, @lyDoChua, 1;
            BEGIN TRAN;
            MERGE dbo.DUAN_CHIA_TIETKIEM t USING (SELECT @iDuAnId DuAnId) s ON t.DuAnId = s.DuAnId
            WHEN MATCHED THEN UPDATE SET KeHoach = @KHtk, ThucTe = @TT, TietKiem = @tk, TyLe = @tyLe, Thuong = @thuong,
                 CongTy = CASE WHEN @tk > 0 THEN @tk - @thuong ELSE 0 END, NguoiNhanId = @chuTri, TrangThai = 1,
                 NguoiTrinh = @iNguoi, NgayTrinh = GETDATE(), NguoiDuyet = NULL, NgayDuyet = NULL, LyDo = @iLyDo
            WHEN NOT MATCHED THEN INSERT (DuAnId, KeHoach, ThucTe, TietKiem, TyLe, Thuong, CongTy, NguoiNhanId, TrangThai, NguoiTrinh, NgayTrinh, LyDo)
                 VALUES (@iDuAnId, @KHtk, @TT, @tk, @tyLe, @thuong, CASE WHEN @tk > 0 THEN @tk - @thuong ELSE 0 END, @chuTri, 1, @iNguoi, GETDATE(), @iLyDo);
            INSERT dbo.DUAN_CHIA_TIETKIEM_LS (DuAnId, HanhDong, KeHoach, ThucTe, TietKiem, TyLe, Thuong, NguoiNhanId, LyDo, Nguoi)
            VALUES (@iDuAnId, 'TRINH', @KHtk, @TT, @tk, @tyLe, @thuong, @chuTri, @iLyDo, @iNguoi);
            COMMIT;
        END
        ELSE
        BEGIN
            IF @duyet = 0 THROW 51994, N'Cần quyền Duyệt «Quản lý dự án» (hoặc CEO) để duyệt / trả lại / mở lại bảng chia lợi nhuận.', 1;
            IF @iLenh IN ('CHIA_DUYET', 'CHIA_TRALAI') AND ISNULL(@cu, 0) <> 1 THROW 51995, N'Bảng chia lợi nhuận không ở trạng thái chờ duyệt.', 1;
            IF @iLenh = 'CHIA_MOLAI' AND ISNULL(@cu, 0) <> 2 THROW 51996, N'Chỉ mở lại bảng đã duyệt.', 1;
            IF @iLenh = 'CHIA_TRALAI' AND NULLIF(LTRIM(@iLyDo), N'') IS NULL THROW 51997, N'Nhập lý do trả lại.', 1;
            IF @iLenh = 'CHIA_DUYET' AND @lyDoChua IS NOT NULL THROW 51999, @lyDoChua, 1;
            IF @iLenh = 'CHIA_DUYET' AND dbo.fn_HT_LaCeo(@iNguoi) = 0
               AND EXISTS (SELECT 1 FROM dbo.DUAN_CHIA_TIETKIEM WHERE DuAnId = @iDuAnId AND NguoiTrinh = @iNguoi)
                THROW 51998, N'Người trình không tự duyệt bảng chia lợi nhuận của mình (trừ CEO).', 1;
            BEGIN TRAN;
            UPDATE dbo.DUAN_CHIA_TIETKIEM SET TrangThai = CASE @iLenh WHEN 'CHIA_DUYET' THEN 2 WHEN 'CHIA_TRALAI' THEN 3 ELSE 3 END,
                   NguoiDuyet = @iNguoi, NgayDuyet = GETDATE(), LyDo = ISNULL(@iLyDo, LyDo)
            WHERE DuAnId = @iDuAnId;
            INSERT dbo.DUAN_CHIA_TIETKIEM_LS (DuAnId, HanhDong, KeHoach, ThucTe, TietKiem, TyLe, Thuong, NguoiNhanId, LyDo, Nguoi)
            SELECT DuAnId, REPLACE(@iLenh, 'CHIA_', ''), KeHoach, ThucTe, TietKiem, TyLe, Thuong, NguoiNhanId, @iLyDo, @iNguoi
            FROM dbo.DUAN_CHIA_TIETKIEM WHERE DuAnId = @iDuAnId;
            COMMIT;
        END
    END

    /* ---------- DOC (và trả lại sau mỗi lệnh ghi) ---------- */
    SELECT (
        SELECT
            JSON_QUERY((SELECT da.MaDuAn Ma, da.TenDuAn Ten, CONVERT(VARCHAR(10), ISNULL(da.NgayBatDau, da.KyNgay), 23) BatDau, CONVERT(VARCHAR(10), da.ThoiGianKetThuc, 23) KetThuc,
                    CAST(da.NguoiChuTriId AS VARCHAR(36)) ChuTriId, ISNULL(ct.Ten, ct.UserName) ChuTri, ct.UserName ChuTriTk, @TinhTrang TinhTrang
             FROM dbo.DUAN_QUANLYDUAN da LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = da.NguoiChuTriId WHERE da.Id = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS DuAn,
            JSON_QUERY((SELECT CAST(@khId AS VARCHAR(36)) Id, @khPB PhienBan, @khTT TrangThai,
                    CASE @khTT WHEN 0 THEN N'Chưa gửi' WHEN 1 THEN N'Chờ duyệt' WHEN 2 THEN N'Đã duyệt' WHEN 3 THEN N'Từ chối' END TrangThaiText
             FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS KeHoachCP,
            JSON_QUERY((SELECT @KH KeHoach, @TT ThucTe, @daGan DaGan, @TT - @daGan ChuaGan, @sumDong KeHoachDong, @KHtk KeHoachTK, @khThuong KeHoachThuong, @tuTreo TamUngChuaQT, @iMucXem MucXem FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Tong,
            (SELECT CAST(Id AS VARCHAR(36)) Id, Nhom, CAST(NhomViecId AS VARCHAR(36)) NhomId, NoiDung, DVT, SoLuong, DonGia, ThoiGian, KeHoach, ThucTe, SoKhoan, GhiChu
             FROM #dong ORDER BY CASE WHEN NhomViecId IS NULL THEN 1 ELSE 0 END, Nhom, NoiDung FOR JSON PATH) AS Dong,
            (SELECT Nguon, CASE Nguon WHEN 'TUCHI' THEN N'Tự chi / CTV' WHEN 'THOIVU' THEN N'Thời vụ (bảng lương / chứng từ)'
                                      WHEN 'GHINHAN' THEN N'Ghi nhận chi phí / chấm công sản lượng (chưa gắn dòng kế hoạch)' WHEN 'DNTT' THEN N'Đề nghị thanh toán'
                                      WHEN 'CONGTAC' THEN N'Tạm ứng công tác' WHEN 'PHIEUCHI' THEN N'Phiếu chi' WHEN 'THUCHIEN' THEN N'Chi phí thực hiện (360)'
                                      WHEN 'DINHKY' THEN N'Định kỳ (Server / License)' WHEN 'TAISAN' THEN N'Tài sản / thiết bị giao dự án'
                                      WHEN 'XE' THEN N'Xe công ty' WHEN 'LUONG' THEN N'Lương nhân viên phân bổ theo giờ công · phải trả nhà cung cấp'
                                      ELSE Nguon END TenNguon, SoTien, SoKhoan
             FROM #cg WHERE SoTien <> 0 ORDER BY SoTien DESC FOR JSON PATH) AS ChuaGan,
            JSON_QUERY((SELECT @tyLe TyLe, @tk TietKiem, @thuong Thuong, CASE WHEN @lyDoChua IS NULL AND @tk > 0 THEN @tk - @thuong ELSE 0 END CongTy, @lyDoChua LyDoChua, @duyet QuyenDuyet,
                    JSON_QUERY((SELECT c.KeHoach, c.ThucTe, c.TietKiem, c.TyLe, c.Thuong, c.CongTy, c.TrangThai,
                            CASE c.TrangThai WHEN 1 THEN N'Chờ phê duyệt' WHEN 2 THEN N'Đã duyệt' WHEN 3 THEN N'Trả lại' END TrangThaiText,
                            ISNULL(tk.Ten, tk.UserName) NguoiNhan, tk.UserName NguoiNhanTk, c.NguoiTrinh, CONVERT(VARCHAR(16), c.NgayTrinh, 120) NgayTrinh,
                            c.NguoiDuyet, CONVERT(VARCHAR(16), c.NgayDuyet, 120) NgayDuyet, c.LyDo
                     FROM dbo.DUAN_CHIA_TIETKIEM c LEFT JOIN dbo.TAIKHOAN tk ON tk.Id = c.NguoiNhanId WHERE c.DuAnId = @iDuAnId
                     FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS BanGhi
             FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Chia
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
END
GO
