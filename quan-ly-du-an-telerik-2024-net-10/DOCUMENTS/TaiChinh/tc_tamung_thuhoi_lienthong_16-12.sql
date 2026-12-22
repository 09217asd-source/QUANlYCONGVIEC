-- 16/12/2026 — «TẠM ỨNG VÀ THU HỒI» tệp 2/3: màn và báo cáo đang có đọc cùng số thu hồi (sinh 16/12 15:45 từ định nghĩa PROD, SAU ThucChi_TamUng_16-12).
--   fn_DUAN_ChiPhiThucTe, sp_DUAN_KHCP_TamUng: chi phí dự án = phần đã có hoá đơn xác nhận; phần còn giữ chưa là chi phí.   sp_TC_TamUng: còn treo trừ phần đã thu.
--   sp_DUAN_KhoanTreo: còn treo / quá hạn theo fn_TC_TamUng_SoDu; bỏ nhắc treo hằng ngày khi quy định mới bật (nhắc mới thay).
--   sp_TC_DuyetPhieu, sp_TC_DanhDauChi, sp_DM_QUANLYTAMUNG_GetListPaging_ChuaHoanUng: khoản đã ghi thu hồi thì không hoàn ứng kiểu cũ, không bỏ «đã chi».
-- Chưa có dòng thu hồi nào thì mọi số y như trước. Chạy SAU tc_tamung_thuhoi_16-12.sql.
-- Đã chạy: DEV 16/12/2026. PROD ✓ 16/12/2026 (chủ dự án «Chạy PROD, đóng gói»), KHÔNG chạy lại.
-- Phục hồi: chạy _saoluu_tc_tamung_thuhoi_lienthong_truoc_16-12.sql.
SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON;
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
CREATE OR ALTER PROCEDURE dbo.sp_TC_TamUng
    @iLenh  VARCHAR(20),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0) THROW 52341, N'Vui lòng đăng nhập.', 1;
    IF ISJSON(ISNULL(@iJson, N'{}')) = 0 THROW 52342, N'Dữ liệu gửi lên không hợp lệ.', 1;
    SET @iJson = ISNULL(@iJson, N'{}');
    DECLARE @lenh VARCHAR(20) = LOWER(LTRIM(RTRIM(ISNULL(@iLenh, ''))));
    DECLARE @id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS UNIQUEIDENTIFIER);
    DECLARE @duAn UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS UNIQUEIDENTIFIER);
    DECLARE @KM TABLE (Ma VARCHAR(12) PRIMARY KEY, Ten NVARCHAR(100), Nhom VARCHAR(4), TT INT);
    INSERT @KM VALUES ('THUENGOAI', N'Thuê ngoài', 'TK', 1), ('VATTU', N'Vật tư / thiết bị', 'TK', 2), ('NHANCONG', N'Nhân công', 'TK', 3),
                      ('KHAC_TK', N'Triển khai khác', 'TK', 4), ('XT_A', N'Xúc tiến · tư vấn / môi giới', 'XT', 5),
                      ('XT_B', N'Xúc tiến · kênh / đại lý / thưởng doanh số', 'XT', 6), ('VH', N'Vận hành, công tác & quản lý', 'VH', 7);

    /* ================= TU-B: thanh toán tạm ứng (Loai 'TT') =================
       tt-tong {Id?, TamUngId?}  tạm ứng gốc: số đã tạm ứng, các lần thanh toán đã duyệt (trừ phiếu đang mở), còn lại, dòng đề nghị gốc
       tt-dong {Id}             dòng thanh toán + khoản mục / TK (mặc định kế thừa dòng tạm ứng gốc cùng nội dung; TK Nợ theo khoản mục 154 / 642, Có 141)
                                + định khoản đề nghị (chi phí – 141, hoàn trả 111 – 141, chi bổ sung 141 – 111 theo cột Thừa / Bổ sung sẵn có) + tiến độ xử lý
       tt-luu  {Id, Dong:[…]}   như luu-dong cho dòng thanh toán · tt-ls {Id} */
    IF @lenh LIKE 'tt-%'
    BEGIN
        DECLARE @tu UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.TamUngId') AS UNIQUEIDENTIFIER);
        IF @id IS NOT NULL
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.DM_QUANLYTHANHTOANTAMUNG WHERE Id = @id AND ISNULL(isDeleted, 0) = 0)
                THROW 52343, N'Không tìm thấy phiếu thanh toán tạm ứng (hoặc bạn không xem được đơn vị của phiếu này).', 1;
            IF @tu IS NULL SELECT @tu = TamUngId FROM dbo.DM_QUANLYTHANHTOANTAMUNG WHERE Id = @id;
        END
        DECLARE @TKNoKM TABLE (Ma VARCHAR(12) PRIMARY KEY, TK VARCHAR(12));
        INSERT @TKNoKM VALUES ('THUENGOAI', '154'), ('VATTU', '154'), ('NHANCONG', '154'), ('KHAC_TK', '154'), ('XT_A', '642'), ('XT_B', '642'), ('VH', '642');

        IF @lenh = 'tt-tong'
        BEGIN
            IF @tu IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DM_QUANLYTAMUNG WHERE Id = @tu AND ISNULL(isDeleted, 0) = 0)
            BEGIN SELECT (SELECT CoTamUng = 0 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN; END
            SELECT (SELECT CoTamUng = 1, TamUngId = CAST(t.Id AS VARCHAR(36)), t.SoTamUng, Ngay = CONVERT(VARCHAR(10), COALESCE(t.NgayTamUng, t.NgayTao), 120), t.NguoiYeuCau, t.LyDo,
                       SoTien = ISNULL(t.SoTienTamUng, 0), IsDuyet = ISNULL(t.IsDuyet, 0), TrangThaiChiId = ISNULL(t.TrangThaiChiId, 0),
                       DuAnId = CAST(t.DuAnId AS VARCHAR(36)), d.MaDuAn, d.TenDuAn,
                       DaThanhToanKhac = ISNULL((SELECT SUM(ISNULL(p.SoTienThanhToanTamUng, 0)) FROM dbo.DM_QUANLYTHANHTOANTAMUNG p
                                                 WHERE p.TamUngId = t.Id AND ISNULL(p.isDeleted, 0) = 0 AND ISNULL(p.IsDuyet, 0) = 1 AND p.Id <> ISNULL(@id, '00000000-0000-0000-0000-000000000000')), 0),
                       LanThanhToan = JSON_QUERY(ISNULL((SELECT Id = CAST(p.Id AS VARCHAR(36)), p.SoThanhToanTamUng, Ngay = CONVERT(VARCHAR(10), COALESCE(p.NgayThanhToanTamUng, p.NgayTao), 120),
                                                                SoTien = ISNULL(p.SoTienThanhToanTamUng, 0), IsDuyet = ISNULL(p.IsDuyet, 0), LaPhieuNay = CASE WHEN p.Id = @id THEN 1 ELSE 0 END
                                                         FROM dbo.DM_QUANLYTHANHTOANTAMUNG p WHERE p.TamUngId = t.Id AND ISNULL(p.isDeleted, 0) = 0 ORDER BY p.NgayTao FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')),
                       DongTamUng = JSON_QUERY(ISNULL((SELECT c.NoiDung, ThanhTien = ISNULL(c.ThanhTien, 0), x.KhoanMuc, KhoanTen = k.Ten
                                                       FROM dbo.DM_QUANLYTAMUNG_CHITIET c LEFT JOIN dbo.TC_TAMUNG_DONG x ON x.Loai = 'TU' AND x.ChiTietId = c.Id LEFT JOIN @KM k ON k.Ma = x.KhoanMuc
                                                       WHERE c.QuanLyTamUngId = t.Id ORDER BY c.NgayTao, c.Id FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]'))
                    FROM dbo.DM_QUANLYTAMUNG t LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = t.DuAnId WHERE t.Id = @tu
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
            RETURN;
        END
        IF @id IS NULL THROW 52342, N'Thiếu phiếu thanh toán tạm ứng.', 1;

        IF @lenh = 'tt-luu'
        BEGIN
            DECLARE @DT TABLE (ChiTietId UNIQUEIDENTIFIER PRIMARY KEY, KhoanMuc VARCHAR(12), TKNo VARCHAR(12), TKCo VARCHAR(12), GhiChu NVARCHAR(500));
            INSERT @DT
            SELECT TRY_CAST(ChiTietId AS UNIQUEIDENTIFIER), NULLIF(LTRIM(RTRIM(KhoanMuc)), ''), NULLIF(LTRIM(RTRIM(TKNo)), ''), NULLIF(LTRIM(RTRIM(TKCo)), ''), NULLIF(LTRIM(RTRIM(GhiChu)), N'')
            FROM OPENJSON(@iJson, '$.Dong') WITH (ChiTietId VARCHAR(40), KhoanMuc VARCHAR(20), TKNo VARCHAR(20), TKCo VARCHAR(20), GhiChu NVARCHAR(500))
            WHERE TRY_CAST(ChiTietId AS UNIQUEIDENTIFIER) IS NOT NULL;
            IF EXISTS (SELECT 1 FROM @DT d WHERE NOT EXISTS (SELECT 1 FROM dbo.DM_QUANLYTHANHTOANTAMUNG_CHITIET c WHERE c.Id = d.ChiTietId AND c.QuanLyThanhToanTamUngId = @id AND ISNULL(c.IsDeleted, 0) = 0))
                THROW 52344, N'Có dòng không thuộc phiếu thanh toán này — tải lại trang rồi thử lại.', 1;
            IF EXISTS (SELECT 1 FROM @DT WHERE KhoanMuc IS NOT NULL AND KhoanMuc NOT IN (SELECT Ma FROM @KM)) THROW 52345, N'Khoản mục chi phí không hợp lệ.', 1;
            IF EXISTS (SELECT 1 FROM @DT WHERE TKNo LIKE '%[^0-9]%' OR TKCo LIKE '%[^0-9]%') THROW 52345, N'Tài khoản Nợ / Có chỉ gồm chữ số (vd 154, 642, 141).', 1;
            BEGIN TRAN;
            INSERT dbo.TC_TAMUNG_DONG_LS (Loai, ChiTietId, PhieuId, TruocJson, SauJson, Nguoi)
            SELECT 'TT', d.ChiTietId, @id, (SELECT o.KhoanMuc, o.TKNo, o.TKCo, o.GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   (SELECT d.KhoanMuc, d.TKNo, d.TKCo, d.GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @u
            FROM @DT d LEFT JOIN dbo.TC_TAMUNG_DONG o ON o.Loai = 'TT' AND o.ChiTietId = d.ChiTietId
            WHERE o.ChiTietId IS NULL OR ISNULL(o.KhoanMuc, '') <> ISNULL(d.KhoanMuc, '') OR ISNULL(o.TKNo, '') <> ISNULL(d.TKNo, '')
               OR ISNULL(o.TKCo, '') <> ISNULL(d.TKCo, '') OR ISNULL(o.GhiChu, N'') <> ISNULL(d.GhiChu, N'');
            MERGE dbo.TC_TAMUNG_DONG AS t USING (SELECT * FROM @DT) AS s ON t.Loai = 'TT' AND t.ChiTietId = s.ChiTietId
            WHEN MATCHED AND (ISNULL(t.KhoanMuc, '') <> ISNULL(s.KhoanMuc, '') OR ISNULL(t.TKNo, '') <> ISNULL(s.TKNo, '') OR ISNULL(t.TKCo, '') <> ISNULL(s.TKCo, '') OR ISNULL(t.GhiChu, N'') <> ISNULL(s.GhiChu, N''))
                THEN UPDATE SET KhoanMuc = s.KhoanMuc, TKNo = s.TKNo, TKCo = s.TKCo, GhiChu = s.GhiChu, NguoiSua = @u, NgaySua = GETDATE()
            WHEN NOT MATCHED THEN INSERT (Loai, ChiTietId, PhieuId, KhoanMuc, TKNo, TKCo, GhiChu, NguoiSua, NgaySua) VALUES ('TT', s.ChiTietId, @id, s.KhoanMuc, s.TKNo, s.TKCo, s.GhiChu, @u, GETDATE());
            COMMIT;
            SET @lenh = 'tt-dong';
        END

        IF @lenh = 'tt-ls'
        BEGIN
            SELECT (SELECT Ds = JSON_QUERY(ISNULL((
                        SELECT TOP 100 l.Nguoi, Ngay = CONVERT(VARCHAR(16), l.Ngay, 120), NoiDung = LEFT(c.NoiDung, 200), l.TruocJson, l.SauJson
                        FROM dbo.TC_TAMUNG_DONG_LS l LEFT JOIN dbo.DM_QUANLYTHANHTOANTAMUNG_CHITIET c ON c.Id = l.ChiTietId
                        WHERE l.Loai = 'TT' AND l.PhieuId = @id ORDER BY l.Ngay DESC, l.Id DESC FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]'))
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        IF @lenh <> 'tt-dong' THROW 52342, N'Lệnh không hợp lệ.', 1;

        /* dòng thanh toán: khoản mục kế thừa dòng tạm ứng gốc cùng nội dung khi chưa lưu */
        SELECT c.Id, c.NoiDung, c.DonViTinh, c.SoLan, c.DonGia, ThanhTien = ISNULL(c.ThanhTien, 0), c.NgayTao,
               KhoanMuc = COALESCE(x.KhoanMuc, g.KhoanMuc), DaLuu = CASE WHEN x.ChiTietId IS NULL THEN 0 ELSE 1 END, x.TKNo, x.TKCo, x.GhiChu, x.NguoiSua, x.NgaySua,
               DaTamUng = g.ThanhTien
        INTO #TT
        FROM dbo.DM_QUANLYTHANHTOANTAMUNG_CHITIET c
        LEFT JOIN dbo.TC_TAMUNG_DONG x ON x.Loai = 'TT' AND x.ChiTietId = c.Id
        OUTER APPLY (SELECT TOP 1 gx.KhoanMuc, gc.ThanhTien FROM dbo.DM_QUANLYTAMUNG_CHITIET gc LEFT JOIN dbo.TC_TAMUNG_DONG gx ON gx.Loai = 'TU' AND gx.ChiTietId = gc.Id
                     WHERE gc.QuanLyTamUngId = @tu AND LTRIM(RTRIM(gc.NoiDung)) = LTRIM(RTRIM(c.NoiDung)) ORDER BY gc.NgayTao) g
        WHERE c.QuanLyThanhToanTamUngId = @id AND ISNULL(c.IsDeleted, 0) = 0;
        UPDATE t SET TKNo = COALESCE(t.TKNo, k.TK, '154'), TKCo = COALESCE(t.TKCo, '141') FROM #TT t LEFT JOIN @TKNoKM k ON k.Ma = t.KhoanMuc;

        SELECT (SELECT Id = CAST(p.Id AS VARCHAR(36)), p.SoThanhToanTamUng, TamUngId = CAST(p.TamUngId AS VARCHAR(36)),
                   SoTien = ISNULL(p.SoTienThanhToanTamUng, 0), TamUngKyTruoc = ISNULL(p.SoTienTamUngKyTruoc, 0),
                   Thua = ISNULL(p.SoTienThanhToanTamUngThua, 0), BoSung = COALESCE(NULLIF(p.SoTienThanhToanTamUngDeNghi, 0), p.SoTienThanhToanTamUngBoXung, 0),
                   IsDuyet = ISNULL(p.IsDuyet, 0), TrangThaiThuHoiId = ISNULL(p.TrangThaiThuHoiId, 0),
                   DanhMucKhoan = JSON_QUERY((SELECT Ma, Ten, Nhom FROM @KM ORDER BY TT FOR JSON PATH)),
                   Dong = JSON_QUERY(ISNULL((SELECT ChiTietId = CAST(t.Id AS VARCHAR(36)), t.NoiDung, t.DonViTinh, SoLuong = t.SoLan, t.DonGia, t.ThanhTien, t.DaTamUng,
                                                    t.KhoanMuc, KhoanTen = k.Ten, t.TKNo, t.TKCo, GhiChuKT = t.GhiChu, t.DaLuu, t.NguoiSua, NgaySua = CONVERT(VARCHAR(16), t.NgaySua, 120)
                                             FROM #TT t LEFT JOIN @KM k ON k.Ma = t.KhoanMuc ORDER BY t.NgayTao, t.Id FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')),
                   TienDo = JSON_QUERY(ISNULL((
                        SELECT TOP 30 l.Action, Ngay = CONVERT(VARCHAR(16), l.NgayTao, 120), l.LyDoTraVe,
                               NguoiLam = (SELECT TOP 1 COALESCE(NULLIF(LTRIM(RTRIM(n.HoTen)), N''), a.Ten, a.UserName) FROM dbo.TAIKHOAN a LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = a.NhanSuId WHERE a.Id = l.NguoiThaoTacId),
                               NguoiNhan = (SELECT TOP 1 COALESCE(NULLIF(LTRIM(RTRIM(n.HoTen)), N''), a.Ten, a.UserName) FROM dbo.TAIKHOAN a LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = a.NhanSuId WHERE a.Id = l.NguoiNhanId)
                        FROM dbo.DM_QUANLYTHANHTOANTAMUNG_LICHSU l WHERE l.QuanLyThanhToanTamUngId = p.Id ORDER BY l.NgayTao FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]'))
                FROM dbo.DM_QUANLYTHANHTOANTAMUNG p WHERE p.Id = @id
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
        RETURN;
    END

    IF @id IS NOT NULL AND @lenh IN ('dong', 'luu-dong', 'ls', 'tong')
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.DM_QUANLYTAMUNG WHERE Id = @id AND ISNULL(isDeleted, 0) = 0)
            THROW 52343, N'Không tìm thấy đề nghị tạm ứng (hoặc bạn không xem được đơn vị của phiếu này).', 1;
        IF @duAn IS NULL SELECT @duAn = NULLIF(DuAnId, '00000000-0000-0000-0000-000000000000') FROM dbo.DM_QUANLYTAMUNG WHERE Id = @id;
    END

    /* ================= tong ================= */
    IF @lenh = 'tong'
    BEGIN
        IF @duAn IS NULL
        BEGIN
            SELECT (SELECT CoDuAn = 0, DanhMucKhoan = JSON_QUERY((SELECT Ma, Ten, Nhom FROM @KM ORDER BY TT FOR JSON PATH)) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        DECLARE @kh DECIMAL(18, 0) = (SELECT TOP 1 x.TongChiPhiKeHoach FROM dbo.DUAN_KEHOACH_CHIPHI x
                                      WHERE x.DuAnId = @duAn AND ISNULL(x.IsDeleted, 0) = 0 ORDER BY ISNULL(x.PhienBan, 0) DESC, ISNULL(x.NgaySua, x.NgayTao) DESC);
        CREATE TABLE #T (Id UNIQUEIDENTIFIER PRIMARY KEY, So NVARCHAR(100), Ngay DATETIME, NguoiYeuCau NVARCHAR(500), LyDo NVARCHAR(MAX),
                         SoTien DECIMAL(18, 0), IsDuyet BIT, TrangThaiChiId INT, DaTT DECIMAL(18, 0), SoPhieuTT INT);
        INSERT #T (Id, So, Ngay, NguoiYeuCau, LyDo, SoTien, IsDuyet, TrangThaiChiId)
        SELECT t.Id, t.SoTamUng, COALESCE(t.NgayTamUng, t.NgayTao), t.NguoiYeuCau, t.LyDo, ISNULL(t.SoTienTamUng, 0), ISNULL(t.IsDuyet, 0), ISNULL(t.TrangThaiChiId, 0)
        FROM dbo.DM_QUANLYTAMUNG t WHERE t.DuAnId = @duAn AND ISNULL(t.isDeleted, 0) = 0;
        UPDATE x SET DaTT = ISNULL(s.Tien, 0) + CASE WHEN s.SoPhieu > 0 THEN 0 ELSE ISNULL((SELECT SUM(r.SoTien) FROM dbo.TC_TAMUNG_THUHOI r WHERE r.TamUngId = x.Id AND r.TrangThai = 1), 0) END, SoPhieuTT = ISNULL(s.SoPhieu, 0)
        FROM #T x OUTER APPLY (SELECT SUM(ISNULL(p.SoTienThanhToanTamUng, 0)) Tien, COUNT(*) SoPhieu FROM dbo.DM_QUANLYTHANHTOANTAMUNG p
                               WHERE p.TamUngId = x.Id AND ISNULL(p.isDeleted, 0) = 0 AND ISNULL(p.IsDuyet, 0) = 1) s;
        SELECT (SELECT CoDuAn = 1, DuAnId = CAST(d.Id AS VARCHAR(36)), d.MaDuAn, d.TenDuAn,
                   KeHoachChiPhi = @kh,
                   DaDeNghi = (SELECT SUM(SoTien) FROM #T),
                   DaDuyet = (SELECT SUM(SoTien) FROM #T WHERE IsDuyet = 1),
                   DaChi = (SELECT SUM(SoTien) FROM #T WHERE IsDuyet = 1 AND TrangThaiChiId = 1),
                   DaThanhToan = (SELECT SUM(DaTT) FROM #T),
                   ConTreo = (SELECT SUM(CASE WHEN SoTien > DaTT THEN SoTien - DaTT ELSE 0 END) FROM #T WHERE IsDuyet = 1),
                   SoTreoQuaHan = (SELECT COUNT(*) FROM #T WHERE IsDuyet = 1 AND SoTien > DaTT AND Ngay < DATEADD(DAY, -30, GETDATE())),
                   DanhMucKhoan = JSON_QUERY((SELECT Ma, Ten, Nhom FROM @KM ORDER BY TT FOR JSON PATH)),
                   Ds = JSON_QUERY(ISNULL((SELECT TOP 40 Id = CAST(Id AS VARCHAR(36)), So, Ngay = CONVERT(VARCHAR(10), Ngay, 120), NguoiYeuCau, LyDo = LEFT(LyDo, 200),
                                                  SoTien, IsDuyet, TrangThaiChiId, DaTT, SoPhieuTT, LaPhieuNay = CASE WHEN Id = @id THEN 1 ELSE 0 END
                                           FROM #T ORDER BY Ngay DESC FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]'))
                FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @duAn
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
        RETURN;
    END

    IF @id IS NULL THROW 52342, N'Thiếu phiếu tạm ứng.', 1;

    /* ================= luu-dong ================= */
    IF @lenh = 'luu-dong'
    BEGIN
        DECLARE @D TABLE (ChiTietId UNIQUEIDENTIFIER PRIMARY KEY, KhoanMuc VARCHAR(12), TKNo VARCHAR(12), TKCo VARCHAR(12), GhiChu NVARCHAR(500));
        INSERT @D
        SELECT TRY_CAST(ChiTietId AS UNIQUEIDENTIFIER), NULLIF(LTRIM(RTRIM(KhoanMuc)), ''), NULLIF(LTRIM(RTRIM(TKNo)), ''), NULLIF(LTRIM(RTRIM(TKCo)), ''), NULLIF(LTRIM(RTRIM(GhiChu)), N'')
        FROM OPENJSON(@iJson, '$.Dong') WITH (ChiTietId VARCHAR(40), KhoanMuc VARCHAR(20), TKNo VARCHAR(20), TKCo VARCHAR(20), GhiChu NVARCHAR(500))
        WHERE TRY_CAST(ChiTietId AS UNIQUEIDENTIFIER) IS NOT NULL;
        IF EXISTS (SELECT 1 FROM @D d WHERE NOT EXISTS (SELECT 1 FROM dbo.DM_QUANLYTAMUNG_CHITIET c WHERE c.Id = d.ChiTietId AND c.QuanLyTamUngId = @id))
            THROW 52344, N'Có dòng không thuộc phiếu tạm ứng này — tải lại trang rồi thử lại.', 1;
        IF EXISTS (SELECT 1 FROM @D WHERE KhoanMuc IS NOT NULL AND KhoanMuc NOT IN (SELECT Ma FROM @KM))
            THROW 52345, N'Khoản mục chi phí không hợp lệ.', 1;
        IF EXISTS (SELECT 1 FROM @D WHERE TKNo LIKE '%[^0-9]%' OR TKCo LIKE '%[^0-9]%')
            THROW 52345, N'Tài khoản Nợ / Có chỉ gồm chữ số (vd 141, 1111, 112).', 1;
        BEGIN TRAN;
        INSERT dbo.TC_TAMUNG_DONG_LS (Loai, ChiTietId, PhieuId, TruocJson, SauJson, Nguoi)
        SELECT 'TU', d.ChiTietId, @id,
               (SELECT o.KhoanMuc, o.TKNo, o.TKCo, o.GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               (SELECT d.KhoanMuc, d.TKNo, d.TKCo, d.GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @u
        FROM @D d LEFT JOIN dbo.TC_TAMUNG_DONG o ON o.Loai = 'TU' AND o.ChiTietId = d.ChiTietId
        WHERE ISNULL(o.KhoanMuc, '') <> ISNULL(d.KhoanMuc, '') OR ISNULL(o.TKNo, '') <> ISNULL(d.TKNo, '')
           OR ISNULL(o.TKCo, '') <> ISNULL(d.TKCo, '') OR ISNULL(o.GhiChu, N'') <> ISNULL(d.GhiChu, N'');
        MERGE dbo.TC_TAMUNG_DONG AS t
        USING (SELECT * FROM @D) AS s ON t.Loai = 'TU' AND t.ChiTietId = s.ChiTietId
        WHEN MATCHED AND (ISNULL(t.KhoanMuc, '') <> ISNULL(s.KhoanMuc, '') OR ISNULL(t.TKNo, '') <> ISNULL(s.TKNo, '')
                          OR ISNULL(t.TKCo, '') <> ISNULL(s.TKCo, '') OR ISNULL(t.GhiChu, N'') <> ISNULL(s.GhiChu, N''))
            THEN UPDATE SET KhoanMuc = s.KhoanMuc, TKNo = s.TKNo, TKCo = s.TKCo, GhiChu = s.GhiChu, NguoiSua = @u, NgaySua = GETDATE()
        WHEN NOT MATCHED THEN INSERT (Loai, ChiTietId, PhieuId, KhoanMuc, TKNo, TKCo, GhiChu, NguoiSua, NgaySua)
            VALUES ('TU', s.ChiTietId, @id, s.KhoanMuc, s.TKNo, s.TKCo, s.GhiChu, @u, GETDATE());
        COMMIT;
        SET @lenh = 'dong';
    END

    IF @lenh = 'ls'
    BEGIN
        SELECT (SELECT Ds = JSON_QUERY(ISNULL((
                    SELECT TOP 100 l.Nguoi, Ngay = CONVERT(VARCHAR(16), l.Ngay, 120), NoiDung = LEFT(c.NoiDung, 200), l.TruocJson, l.SauJson
                    FROM dbo.TC_TAMUNG_DONG_LS l LEFT JOIN dbo.DM_QUANLYTAMUNG_CHITIET c ON c.Id = l.ChiTietId
                    WHERE l.Loai = 'TU' AND l.PhieuId = @id ORDER BY l.Ngay DESC, l.Id DESC FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]'))
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @lenh <> 'dong' THROW 52342, N'Lệnh không hợp lệ.', 1;

    /* ================= dong ================= */
    SELECT (SELECT Id = CAST(t.Id AS VARCHAR(36)), t.SoTamUng, SoTien = ISNULL(t.SoTienTamUng, 0), IsDuyet = ISNULL(t.IsDuyet, 0), TrangThaiChiId = ISNULL(t.TrangThaiChiId, 0),
               DanhMucKhoan = JSON_QUERY((SELECT Ma, Ten, Nhom FROM @KM ORDER BY TT FOR JSON PATH)),
               Dong = JSON_QUERY(ISNULL((
                    SELECT ChiTietId = CAST(c.Id AS VARCHAR(36)), c.NoiDung, c.DonViTinh, c.SoLuong, c.DonGia, ThanhTien = ISNULL(c.ThanhTien, 0),
                           x.KhoanMuc, KhoanTen = k.Ten, TKNo = ISNULL(x.TKNo, '141'), TKCo = ISNULL(x.TKCo, '111'), GhiChuKT = x.GhiChu,
                           DaLuu = CASE WHEN x.ChiTietId IS NULL THEN 0 ELSE 1 END, x.NguoiSua, NgaySua = CONVERT(VARCHAR(16), x.NgaySua, 120)
                    FROM dbo.DM_QUANLYTAMUNG_CHITIET c
                    LEFT JOIN dbo.TC_TAMUNG_DONG x ON x.Loai = 'TU' AND x.ChiTietId = c.Id
                    LEFT JOIN @KM k ON k.Ma = x.KhoanMuc
                    WHERE c.QuanLyTamUngId = t.Id ORDER BY c.NgayTao, c.Id FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')),
               DinhKhoan = JSON_QUERY(ISNULL((
                    SELECT TKNo, TKCo, SoTien = SUM(ThanhTien) FROM (
                        SELECT TKNo = ISNULL(x.TKNo, '141'), TKCo = ISNULL(x.TKCo, '111'), ThanhTien = ISNULL(c.ThanhTien, 0)
                        FROM dbo.DM_QUANLYTAMUNG_CHITIET c LEFT JOIN dbo.TC_TAMUNG_DONG x ON x.Loai = 'TU' AND x.ChiTietId = c.Id
                        WHERE c.QuanLyTamUngId = t.Id) z GROUP BY TKNo, TKCo ORDER BY TKNo, TKCo FOR JSON PATH), N'[]')),
               TienDo = JSON_QUERY(ISNULL((
                    SELECT TOP 30 l.Action, Ngay = CONVERT(VARCHAR(16), l.NgayTao, 120), l.LyDoTraVe,
                           NguoiLam = (SELECT TOP 1 COALESCE(NULLIF(LTRIM(RTRIM(n.HoTen)), N''), a.Ten, a.UserName) FROM dbo.TAIKHOAN a LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = a.NhanSuId WHERE a.Id = l.NguoiThaoTacId),
                           NguoiNhan = (SELECT TOP 1 COALESCE(NULLIF(LTRIM(RTRIM(n.HoTen)), N''), a.Ten, a.UserName) FROM dbo.TAIKHOAN a LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = a.NhanSuId WHERE a.Id = l.NguoiNhanId)
                    FROM dbo.DM_QUANLYTAMUNG_LICHSU l WHERE l.QuanLyTamUngId = t.Id ORDER BY l.NgayTao FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]'))
            FROM dbo.DM_QUANLYTAMUNG t WHERE t.Id = @id
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
END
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
CREATE OR ALTER PROCEDURE dbo.sp_TC_DuyetPhieu
    @iLenh  VARCHAR(20),                 -- trangthai | ls | tuchoi | cho-toi | ds | dem
    @iUser  VARCHAR(256),
    @iLoai  CHAR(2) = NULL,              -- TU / TT / DN
    @iId    UNIQUEIDENTIFIER = NULL,
    @iIds   NVARCHAR(MAX) = NULL,        -- trangthai: JSON ["guid", …]
    @iLyDo  NVARCHAR(1000) = NULL,
    @iBuoc  VARCHAR(20) = NULL,          -- ds: CHO_TOI | CHO_TP | CHO_KT | CHO_CEO | TRALAI | NHAP | TUCHOI | DADUYET | DACHI | DANGCHO (mọi bước chờ) | NULL = tất cả
    @iTim   NVARCHAR(200) = NULL         -- ds: tìm số phiếu / nội dung / người lập
AS
BEGIN
    -- 14/12/2026 trưa: bản nâng cấp (tc_duyetphieu_nangcap_14-12.sql) — hiện «Không cần — dưới hạn mức» ở bước CEO.
    -- 14/12/2026: luồng duyệt 4 bước Tạm ứng / Thanh toán tạm ứng / Đề nghị thanh toán
    -- (Lập → Trưởng phòng → Kế toán kiểm tra → CEO duyệt chi). Bước = vai trò của thành viên quy trình ở Level hiện tại của phiếu.
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @toi UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUser AND ISNULL(IsDeleted, 0) = 0);
    IF @toi IS NULL THROW 54110, N'Vui lòng đăng nhập.', 1;
    DECLARE @duyetThay BIT = CASE WHEN dbo.fn_HT_QuyenHieuLuc_Ma(@iUser, 'taichinh_duyetthayphieucontroller') & 1 = 1 THEN 1 ELSE 0 END;

    CREATE TABLE #P (Loai CHAR(2), LoaiId INT, Id UNIQUEIDENTIFIER, NguoiLap NVARCHAR(256), SoPhieu NVARCHAR(100), NoiDung NVARCHAR(MAX), SoTien DECIMAL(18, 0),
                     Level INT, IsDuyet BIT, TruongPhongId UNIQUEIDENTIFIER, KeToanId UNIQUEIDENTIFIER, TongGiamDocId UNIQUEIDENTIFIER,
                     NguoiXacNhanId UNIQUEIDENTIFIER, DaChi BIT, NgayTao DATETIME);

    IF @iLenh = 'cho-toi'
        INSERT #P SELECT Loai, LoaiId, Id, NguoiLap, SoPhieu, NoiDung, SoTien, Level, IsDuyet, TruongPhongId, KeToanId, TongGiamDocId, NguoiXacNhanId, DaChi, NgayTao
        FROM dbo.vw_TC_PhieuDuyet
        WHERE isDeleted = 0 AND IsDuyet = 0 AND Level > 0 AND (@iLoai IS NULL OR Loai = @iLoai)
          AND (NguoiXacNhanId = @toi OR EXISTS (SELECT 1 FROM dbo.fn_TC_UyQuyenDuyet(NguoiXacNhanId, Loai) uq WHERE uq.UserId = @toi));
    ELSE IF @iLenh = 'trangthai'
        INSERT #P SELECT v.Loai, v.LoaiId, v.Id, v.NguoiLap, v.SoPhieu, v.NoiDung, v.SoTien, v.Level, v.IsDuyet, v.TruongPhongId, v.KeToanId, v.TongGiamDocId, v.NguoiXacNhanId, v.DaChi, v.NgayTao
        FROM dbo.vw_TC_PhieuDuyet v
        WHERE v.Loai = @iLoai AND v.isDeleted = 0
          AND v.Id IN (SELECT TRY_CAST(j.value AS UNIQUEIDENTIFIER) FROM OPENJSON(ISNULL(@iIds, N'[]')) j);
    ELSE IF @iLenh IN ('ds', 'dem')
    BEGIN
        -- Phạm vi thấy phiếu như danh sách gốc (sp_DM_QUANLY…_GetListPaging): người lập / người đang giữ / người đã duyệt / có trong lịch sử;
        -- tài khoản kế toán, «Xem phiếu của mọi người» (taichinh_xemmoiphongcontroller) hoặc «Duyệt thay» thấy hết.
        DECLARE @xemHet BIT = CASE WHEN @duyetThay = 1
                                     OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @toi AND ISNULL(IsTaiKhoanKeToan, 0) = 1)
                                     OR dbo.fn_HT_QuyenHieuLuc_Ma(@iUser, 'taichinh_xemmoiphongcontroller') & 1 = 1 THEN 1 ELSE 0 END;
        DECLARE @tim NVARCHAR(210) = N'%' + NULLIF(LTRIM(RTRIM(@iTim)), N'') + N'%';
        INSERT #P SELECT v.Loai, v.LoaiId, v.Id, v.NguoiLap, v.SoPhieu, v.NoiDung, v.SoTien, v.Level, v.IsDuyet, v.TruongPhongId, v.KeToanId, v.TongGiamDocId, v.NguoiXacNhanId, v.DaChi, v.NgayTao
        FROM dbo.vw_TC_PhieuDuyet v
        WHERE v.Loai = @iLoai AND v.isDeleted = 0
          AND (@xemHet = 1 OR v.NguoiLap = @iUser OR v.NguoiXacNhanId = @toi OR EXISTS (SELECT 1 FROM dbo.fn_TC_UyQuyenDuyet(v.NguoiXacNhanId, v.Loai) uq WHERE uq.UserId = @toi) OR v.TruongPhongId = @toi OR v.KeToanId = @toi OR v.TongGiamDocId = @toi
               OR EXISTS (SELECT 1 FROM dbo.vw_TC_PhieuDuyet_LS l WHERE l.Loai = v.Loai AND l.RefId = v.Id AND (l.NguoiThaoTacId = @toi OR l.NguoiNhanId = @toi)))
          AND (@tim IS NULL OR v.SoPhieu LIKE @tim COLLATE Latin1_General_CI_AI OR v.NoiDung LIKE @tim COLLATE Latin1_General_CI_AI
               OR (v.Loai = 'TT' AND EXISTS (SELECT 1 FROM dbo.DM_QUANLYTHANHTOANTAMUNG h WHERE h.Id = v.Id AND h.LyDo LIKE @tim COLLATE Latin1_General_CI_AI))
               OR v.NguoiLap LIKE @tim COLLATE Latin1_General_CI_AI
               OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.UserName = v.NguoiLap AND ISNULL(a.HoLot, '') + ' ' + ISNULL(a.Ten, '') LIKE @tim COLLATE Latin1_General_CI_AI));
    END
    ELSE
        INSERT #P SELECT Loai, LoaiId, Id, NguoiLap, SoPhieu, NoiDung, SoTien, Level, IsDuyet, TruongPhongId, KeToanId, TongGiamDocId, NguoiXacNhanId, DaChi, NgayTao
        FROM dbo.vw_TC_PhieuDuyet WHERE Loai = @iLoai AND Id = @iId AND isDeleted = 0;

    -- 16/12/2026: phiếu hoàn ứng lưu nội dung ở cột LyDo (NoiDung luôn trống) → trước đây danh sách, hộp duyệt, tìm kiếm không thấy nội dung người lập ghi
    UPDATE p SET NoiDung = tt.LyDo FROM #P p JOIN dbo.DM_QUANLYTHANHTOANTAMUNG tt ON tt.Id = p.Id WHERE p.Loai = 'TT' AND NULLIF(p.NoiDung, N'') IS NULL;

    -- Bước hiện tại
    SELECT p.*,
           VaiTroBuoc = (SELECT TOP 1 tv.VaiTroId FROM dbo.fn_TC_QuyTrinh_ThanhVien(p.LoaiId) tv WHERE tv.Level = p.Level ORDER BY tv.VaiTroId),
           TuChoi = CAST(CASE WHEN tc.RefId IS NULL THEN 0 ELSE 1 END AS BIT), tc.LyDo LyDoTuChoi,
           HanhDongCuoi = ls.Action, LyDoCuoi = ls.LyDo, ChoTu = ISNULL(ls.NgayTao, p.NgayTao)
    INTO #B
    FROM #P p
    LEFT JOIN dbo.TC_DUYET_PHIEU_TUCHOI tc ON tc.Loai = p.Loai AND tc.RefId = p.Id
    OUTER APPLY (SELECT TOP 1 l.Action, l.LyDo, l.NgayTao FROM dbo.vw_TC_PhieuDuyet_LS l WHERE l.Loai = p.Loai AND l.RefId = p.Id ORDER BY l.NgayTao DESC) ls;

    SELECT b.Loai, b.Id, b.SoPhieu, b.NoiDung, b.SoTien, b.NguoiLap,
           TenNguoiLap = LTRIM(RTRIM(ISNULL(nl.HoLot, '') + ' ' + ISNULL(nl.Ten, ''))),
           Buoc = CASE WHEN b.TuChoi = 1 THEN 'TUCHOI'
                       WHEN b.IsDuyet = 1 AND b.DaChi = 1 THEN 'DACHI'
                       WHEN b.IsDuyet = 1 THEN 'DADUYET'
                       WHEN b.Level <= 0 AND b.HanhDongCuoi = N'Trả về' THEN 'TRALAI'
                       WHEN b.Level <= 0 THEN 'NHAP'
                       WHEN b.VaiTroBuoc = 1 THEN 'CHO_TP' WHEN b.VaiTroBuoc = 2 THEN 'CHO_KT' WHEN b.VaiTroBuoc = 3 THEN 'CHO_CEO'
                       ELSE 'DANGXULY' END,
           BuocSo = CASE WHEN b.IsDuyet = 1 THEN 5 WHEN b.TuChoi = 1 OR b.Level <= 0 THEN 1
                         WHEN b.VaiTroBuoc = 1 THEN 2 WHEN b.VaiTroBuoc = 2 THEN 3 WHEN b.VaiTroBuoc = 3 THEN 4 ELSE 2 END,
           NguoiGiu = CASE WHEN b.IsDuyet = 1 OR b.TuChoi = 1 THEN NULL ELSE g.UserName END,
           TenNguoiGiu = CASE WHEN b.IsDuyet = 1 OR b.TuChoi = 1 THEN NULL ELSE LTRIM(RTRIM(ISNULL(g.HoLot, '') + ' ' + ISNULL(g.Ten, ''))) END,
           b.ChoTu, SoGioCho = DATEDIFF(HOUR, b.ChoTu, GETDATE()),
           LaToi = CAST(CASE WHEN b.IsDuyet = 0 AND b.TuChoi = 0 AND b.Level > 0
                             AND (b.NguoiXacNhanId = @toi OR EXISTS (SELECT 1 FROM dbo.fn_TC_UyQuyenDuyet(b.NguoiXacNhanId, b.Loai) uq WHERE uq.UserId = @toi)) THEN 1 ELSE 0 END AS BIT),
           DuocDuyetThay = CAST(CASE WHEN b.IsDuyet = 0 AND b.TuChoi = 0 AND b.Level > 0 AND @duyetThay = 1 THEN 1 ELSE 0 END AS BIT),
           TenTruongPhong = LTRIM(RTRIM(ISNULL(tp.HoLot, '') + ' ' + ISNULL(tp.Ten, ''))),
           TenKeToan      = LTRIM(RTRIM(ISNULL(kt.HoLot, '') + ' ' + ISNULL(kt.Ten, ''))),
           TenCeo         = CASE WHEN hm.RefId IS NOT NULL THEN N'Không cần — dưới hạn mức' ELSE LTRIM(RTRIM(ISNULL(gd.HoLot, '') + ' ' + ISNULL(gd.Ten, ''))) END,
           BoQuaCeo       = CAST(CASE WHEN hm.RefId IS NOT NULL THEN 1 ELSE 0 END AS BIT), HanMucCeo = hm.TuSoTien,
           b.LyDoTuChoi, LyDoTraLai = CASE WHEN b.HanhDongCuoi = N'Trả về' THEN b.LyDoCuoi END, b.NgayTao
    INTO #KQ
    FROM #B b
    LEFT JOIN dbo.TAIKHOAN nl ON nl.UserName = b.NguoiLap
    LEFT JOIN dbo.TAIKHOAN g  ON g.Id = b.NguoiXacNhanId
    LEFT JOIN dbo.TAIKHOAN tp ON tp.Id = NULLIF(b.TruongPhongId, '00000000-0000-0000-0000-000000000000')
    LEFT JOIN dbo.TAIKHOAN kt ON kt.Id = NULLIF(b.KeToanId, '00000000-0000-0000-0000-000000000000')
    LEFT JOIN dbo.TAIKHOAN gd ON gd.Id = NULLIF(b.TongGiamDocId, '00000000-0000-0000-0000-000000000000')
    LEFT JOIN dbo.TC_DUYET_HANMUC_LS hm ON hm.Loai = b.Loai AND hm.RefId = b.Id AND hm.VaiTroId = 3 AND hm.NguoiDuyetCuoiId = b.TongGiamDocId;   -- bỏ qua bước CEO theo hạn mức

    IF @iLenh IN ('trangthai', 'cho-toi')
    BEGIN
        SELECT * FROM #KQ ORDER BY ChoTu;
        RETURN;
    END;

    IF @iLenh = 'dem'
    BEGIN
        SELECT Buoc, SoPhieu = COUNT(*), SoTien = SUM(ISNULL(SoTien, 0)) FROM #KQ GROUP BY Buoc
        UNION ALL
        SELECT 'CHO_TOI', COUNT(*), SUM(ISNULL(SoTien, 0)) FROM #KQ WHERE LaToi = 1;
        RETURN;
    END;

    IF @iLenh = 'ds'
    BEGIN
        DECLARE @nguoiChi BIT = dbo.fn_TC_LaNguoiChi(@iUser);   -- tc_denghichi_dachi_16-12.sql (chạy trước tệp này)
        -- 16/12/2026 «Đề nghị chi»: thêm dự án, ngày phiếu, số tiền thật sự đề nghị chi (hoàn ứng = thực chi − đã tạm ứng), tạm ứng đã hoàn ứng chưa
        SELECT TOP (1000) k.*, v.DuAnId, v.NgayPhieu, da.MaDuAn, da.TenDuAn,
               TienDeNghi = CASE WHEN k.Loai = 'TT' THEN CAST(ISNULL(tt.SoTienThanhToanTamUngDeNghi, 0) AS DECIMAL(18, 0)) ELSE k.SoTien END,
               TienTamUngTruoc = CAST(tt.SoTienTamUngKyTruoc AS DECIMAL(18, 0)), TienHoanLai = CAST(tt.SoTienThanhToanTamUngThua AS DECIMAL(18, 0)),
               LyDoTamUng = (SELECT u.LyDo FROM dbo.DM_QUANLYTAMUNG u WHERE u.Id = tt.TamUngId),
               DaHoanUng = CAST(CASE WHEN k.Loai = 'TU' AND EXISTS (SELECT 1 FROM dbo.DM_QUANLYTHANHTOANTAMUNG h WHERE h.TamUngId = k.Id AND ISNULL(h.isDeleted, 0) = 0) THEN 1
                                WHEN k.Loai = 'TU' AND EXISTS (SELECT 1 FROM dbo.TC_TAMUNG_THUHOI h WHERE h.TamUngId = k.Id AND h.TrangThai IN (0, 1)) THEN 1 ELSE 0 END AS BIT),
               -- 16/12/2026: kế toán / ceo đánh dấu đã chi, bỏ đánh dấu (sp_TC_DanhDauChi kiểm lại khi ghi)
               DuocChi = CAST(CASE WHEN k.Buoc IN ('DADUYET', 'DACHI') AND @nguoiChi = 1 THEN 1 ELSE 0 END AS BIT)
        FROM #KQ k
        JOIN dbo.vw_TC_PhieuDuyet v ON v.Loai = k.Loai AND v.Id = k.Id
        LEFT JOIN dbo.DM_QUANLYTHANHTOANTAMUNG tt ON k.Loai = 'TT' AND tt.Id = k.Id
        LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId
        WHERE @iBuoc IS NULL
           OR (@iBuoc = 'CHO_TOI' AND LaToi = 1)
           OR (@iBuoc = 'DANGCHO' AND Buoc IN ('CHO_TP', 'CHO_KT', 'CHO_CEO', 'DANGXULY'))
           OR Buoc = @iBuoc
        ORDER BY CASE WHEN Buoc IN ('CHO_TP', 'CHO_KT', 'CHO_CEO', 'DANGXULY') THEN 0 ELSE 1 END,
                 CASE WHEN Buoc IN ('CHO_TP', 'CHO_KT', 'CHO_CEO', 'DANGXULY') THEN SoGioCho END DESC, k.NgayTao DESC;
        RETURN;
    END;

    IF NOT EXISTS (SELECT 1 FROM #KQ) THROW 54111, N'Không tìm thấy phiếu.', 1;

    IF @iLenh = 'ls'
    BEGIN
        SELECT * FROM #KQ;
        SELECT l.NgayTao, l.Action,
               NguoiThaoTac = LTRIM(RTRIM(ISNULL(a.HoLot, '') + ' ' + ISNULL(a.Ten, ''))), NguoiThaoTacUser = a.UserName,
               NguoiNhan    = LTRIM(RTRIM(ISNULL(n.HoLot, '') + ' ' + ISNULL(n.Ten, ''))), NguoiNhanUser = n.UserName,
               l.LyDo
        FROM dbo.vw_TC_PhieuDuyet_LS l
        LEFT JOIN dbo.TAIKHOAN a ON a.Id = l.NguoiThaoTacId
        LEFT JOIN dbo.TAIKHOAN n ON n.Id = l.NguoiNhanId
        WHERE l.Loai = @iLoai AND l.RefId = @iId
        ORDER BY l.NgayTao;
        RETURN;
    END

    IF @iLenh = 'tuchoi'
    BEGIN
        DECLARE @lyDo NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(@iLyDo)), N'');
        IF @lyDo IS NULL THROW 54112, N'Vui lòng nhập lý do từ chối.', 1;
        DECLARE @buoc VARCHAR(20), @laToi BIT, @dt BIT, @lap NVARCHAR(256);
        SELECT @buoc = Buoc, @laToi = LaToi, @dt = DuocDuyetThay, @lap = NguoiLap FROM #KQ;
        IF @buoc NOT IN ('CHO_TP', 'CHO_KT', 'CHO_CEO', 'DANGXULY') THROW 54113, N'Chỉ từ chối được phiếu đang chờ duyệt.', 1;
        IF @laToi = 0 AND @dt = 0 THROW 54114, N'Phiếu đang chờ người khác xử lý — bạn không từ chối được.', 1;
        DECLARE @lapId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @lap);
        DECLARE @ghi NVARCHAR(1000) = LEFT(@lyDo + CASE WHEN @laToi = 0 THEN N' (duyệt thay)' ELSE N'' END, 1000);

        BEGIN TRAN;
        IF @iLoai = 'TU'
        BEGIN
            UPDATE dbo.DM_QUANLYTAMUNG SET Level = 0, IsDuyet = 0, TruongPhongId = NULL, KeToanId = NULL, TongGiamDocId = NULL,
                   NguoiXacNhanId = ISNULL(@lapId, NguoiXacNhanId), NguoiSua = @iUser, NgaySua = GETDATE() WHERE Id = @iId;
            INSERT dbo.DM_QUANLYTAMUNG_LICHSU (Id, NgayTao, NguoiNhanId, QuanLyTamUngId, Action, NguoiThaoTacId, LyDoTraVe)
            VALUES (NEWID(), GETDATE(), @lapId, @iId, N'Từ chối', @toi, @ghi);
        END
        ELSE IF @iLoai = 'TT'
        BEGIN
            UPDATE dbo.DM_QUANLYTHANHTOANTAMUNG SET Level = 0, IsDuyet = 0, TruongPhongId = NULL, KeToanId = NULL, TongGiamDocId = NULL,
                   NguoiXacNhanId = ISNULL(@lapId, NguoiXacNhanId), NguoiSua = @iUser, NgaySua = GETDATE() WHERE Id = @iId;
            INSERT dbo.DM_QUANLYTHANHTOANTAMUNG_LICHSU (Id, NgayTao, NguoiNhanId, QuanLyThanhToanTamUngId, Action, NguoiThaoTacId, LyDoTraVe)
            VALUES (NEWID(), GETDATE(), @lapId, @iId, N'Từ chối', @toi, @ghi);
        END
        ELSE IF @iLoai = 'DN'
        BEGIN
            UPDATE dbo.DM_QUANLYDENGHITHANHTOAN SET Level = 0, IsDuyet = 0, TruongPhongId = NULL, KeToanId = NULL, TongGiamDocId = NULL,
                   NguoiXacNhanId = ISNULL(@lapId, NguoiXacNhanId), NguoiSua = @iUser, NgaySua = GETDATE() WHERE Id = @iId;
            INSERT dbo.DM_QUANLYDENGHITHANHTOAN_LICHSU (Id, NgayTao, NguoiNhanId, QuanLyDeNghiThanhToanId, Action, NguoiThaoTacId, LyDoTraVe)
            VALUES (NEWID(), GETDATE(), @lapId, @iId, N'Từ chối', @toi, @ghi);
        END
        ELSE BEGIN; THROW 54115, N'Loại phiếu không hợp lệ.', 1; END
        INSERT dbo.TC_DUYET_PHIEU_TUCHOI (Loai, RefId, LyDo, NguoiId, ThoiGian, Buoc) VALUES (@iLoai, @iId, @ghi, @toi, GETDATE(), @buoc);
        COMMIT;

        SELECT Loai = @iLoai, Id = @iId, Buoc = 'TUCHOI', LyDo = @ghi;
        RETURN;
    END;

    THROW 54119, N'Lệnh không hợp lệ.', 1;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_TC_DanhDauChi
    @iUser VARCHAR(256),
    @iLoai CHAR(2),                 -- TU / TT / DN
    @iIds  NVARCHAR(MAX),           -- JSON ["guid", …]
    @iBo   BIT = 0,                 -- 1 = bỏ đánh dấu (nhầm) — bắt buộc lý do
    @iLyDo NVARCHAR(1000) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @toi UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUser AND ISNULL(IsDeleted, 0) = 0);
    IF @toi IS NULL THROW 54140, N'Vui lòng đăng nhập.', 1;
    IF @iLoai NOT IN ('TU', 'TT', 'DN') THROW 54141, N'Loại phiếu không hợp lệ.', 1;
    SET @iLyDo = NULLIF(LTRIM(RTRIM(@iLyDo)), N'');
    IF @iBo = 1 AND @iLyDo IS NULL THROW 54142, N'Vui lòng nhập lý do bỏ đánh dấu.', 1;
    DECLARE @laChi BIT = dbo.fn_TC_LaNguoiChi(@iUser), @n INT, @loi NVARCHAR(500);

    SELECT DISTINCT Id = TRY_CAST(j.value AS UNIQUEIDENTIFIER) INTO #Id FROM OPENJSON(ISNULL(@iIds, N'[]')) j WHERE TRY_CAST(j.value AS UNIQUEIDENTIFIER) IS NOT NULL;
    SET @n = (SELECT COUNT(*) FROM #Id);
    IF @n = 0 THROW 54143, N'Chưa chọn phiếu nào.', 1;
    IF @n > 200 THROW 54144, N'Mỗi lần tối đa 200 phiếu.', 1;

    BEGIN TRAN;
    SELECT v.Id, v.NguoiLap, v.SoTien, v.IsDuyet, v.DaChi, LapId = a.Id
    INTO #P
    FROM #Id i JOIN dbo.vw_TC_PhieuDuyet v ON v.Loai = @iLoai AND v.Id = i.Id AND v.isDeleted = 0
    LEFT JOIN dbo.TAIKHOAN a ON a.UserName = v.NguoiLap AND ISNULL(a.IsDeleted, 0) = 0;

    -- một phiếu không hợp lệ thì cả lô dừng, không ghi dở
    IF (SELECT COUNT(DISTINCT Id) FROM #P) < @n SET @loi = N'Có phiếu không tìm thấy hoặc đã xoá. Tải lại danh sách rồi thử lại.';
    ELSE IF @laChi = 0 SET @loi = N'Chỉ kế toán hoặc CEO được đánh dấu đã chi.';
    ELSE IF EXISTS (SELECT 1 FROM #P WHERE IsDuyet = 0) SET @loi = N'Có phiếu chưa duyệt đủ các bước nên chưa đánh dấu được.';
    ELSE IF @iBo = 0 AND EXISTS (SELECT 1 FROM #P WHERE DaChi = 1) SET @loi = N'Có phiếu đã được đánh dấu trước đó. Tải lại danh sách rồi thử lại.';
    ELSE IF @iBo = 1 AND EXISTS (SELECT 1 FROM #P WHERE DaChi = 0) SET @loi = N'Có phiếu chưa đánh dấu đã chi. Tải lại danh sách rồi thử lại.';
    ELSE IF @iBo = 1 AND @iLoai = 'TU' AND EXISTS (SELECT 1 FROM #P p JOIN dbo.DM_QUANLYTHANHTOANTAMUNG h ON h.TamUngId = p.Id AND ISNULL(h.isDeleted, 0) = 0)
        SET @loi = N'Tạm ứng này đã có phiếu hoàn ứng nên không bỏ đánh dấu đã chi được.';
    ELSE IF @iBo = 1 AND @iLoai = 'TU' AND EXISTS (SELECT 1 FROM #P p JOIN dbo.TC_TAMUNG_THUHOI h ON h.TamUngId = p.Id AND h.TrangThai IN (0, 1))
        SET @loi = N'Tạm ứng này đã ghi thu hồi nên không bỏ đánh dấu đã chi được.';
    IF @loi IS NOT NULL BEGIN ROLLBACK; THROW 54145, @loi, 1; END

    DECLARE @moi INT = CASE WHEN @iBo = 1 THEN 0 ELSE 1 END, @bg DATETIME = GETDATE(), @sua INT,
            @viec NVARCHAR(100) = CASE WHEN @iLoai = 'TT' THEN CASE WHEN @iBo = 1 THEN N'Bỏ đánh dấu đã quyết toán' ELSE N'Đã quyết toán' END
                                       ELSE CASE WHEN @iBo = 1 THEN N'Bỏ đánh dấu đã chi' ELSE N'Đã chi' END END;
    IF @iLoai = 'TU'
    BEGIN
        UPDATE t SET TrangThaiChiId = @moi, NguoiSua = @iUser, NgaySua = @bg FROM dbo.DM_QUANLYTAMUNG t JOIN #P p ON p.Id = t.Id WHERE t.IsDuyet = 1 AND ISNULL(t.TrangThaiChiId, 0) <> @moi; SET @sua = @@ROWCOUNT;
        INSERT dbo.DM_QUANLYTAMUNG_LICHSU (Id, NgayTao, NguoiNhanId, QuanLyTamUngId, Action, NguoiThaoTacId, LyDoTraVe) SELECT NEWID(), @bg, p.LapId, p.Id, @viec, @toi, @iLyDo FROM #P p;
    END
    ELSE IF @iLoai = 'DN'
    BEGIN
        UPDATE t SET TrangThaiChiId = @moi, NguoiSua = @iUser, NgaySua = @bg FROM dbo.DM_QUANLYDENGHITHANHTOAN t JOIN #P p ON p.Id = t.Id WHERE t.IsDuyet = 1 AND ISNULL(t.TrangThaiChiId, 0) <> @moi; SET @sua = @@ROWCOUNT;
        INSERT dbo.DM_QUANLYDENGHITHANHTOAN_LICHSU (Id, NgayTao, NguoiNhanId, QuanLyDeNghiThanhToanId, Action, NguoiThaoTacId, LyDoTraVe) SELECT NEWID(), @bg, p.LapId, p.Id, @viec, @toi, @iLyDo FROM #P p;
    END
    ELSE
    BEGIN
        UPDATE t SET TrangThaiThuHoiId = @moi, NguoiSua = @iUser, NgaySua = @bg FROM dbo.DM_QUANLYTHANHTOANTAMUNG t JOIN #P p ON p.Id = t.Id WHERE t.IsDuyet = 1 AND ISNULL(t.TrangThaiThuHoiId, 0) <> @moi; SET @sua = @@ROWCOUNT;
        INSERT dbo.DM_QUANLYTHANHTOANTAMUNG_LICHSU (Id, NgayTao, NguoiNhanId, QuanLyThanhToanTamUngId, Action, NguoiThaoTacId, LyDoTraVe) SELECT NEWID(), @bg, p.LapId, p.Id, @viec, @toi, @iLyDo FROM #P p;
    END
    IF @sua <> @n BEGIN ROLLBACK; THROW 54146, N'Phiếu vừa được người khác cập nhật. Tải lại danh sách rồi thử lại.', 1; END   -- hai người bấm cùng lúc
    COMMIT;

    -- báo người lập qua chuông (theo công tắc «Báo người lập» ở Cấu hình chung); lỗi báo tin không làm hỏng việc đánh dấu
    BEGIN TRY
        IF dbo.fn_TC_DuyetNhac_So('$.Bat', 1) = 1 AND dbo.fn_TC_DuyetNhac_So('$.BaoNguoiLap', 1) = 1
        BEGIN
            CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo NVARCHAR(20), Khoa NVARCHAR(200));
            CREATE TABLE #Bo (SoChuong INT);
            INSERT #NhacGui
            SELECT p.LapId,
                   CONCAT(CASE @iLoai WHEN 'TU' THEN N'Tạm ứng' WHEN 'TT' THEN N'Hoàn ứng' ELSE N'Đề nghị thanh toán' END, N' ', FORMAT(ISNULL(p.SoTien, 0), N'#,0', 'vi-VN'), N' đ: ', LOWER(LEFT(@viec, 1)), SUBSTRING(@viec, 2, 100)),
                   CASE WHEN @iBo = 1 THEN CONCAT(N'Kế toán bỏ đánh dấu vì: ', @iLyDo)
                        WHEN @iLoai = 'TU' THEN N'Kế toán đã chi tiền. Chi xong việc thì bấm «Hoàn ứng» ở phiếu này để báo số thực chi.'
                        WHEN @iLoai = 'TT' THEN N'Kế toán đã quyết toán phiếu hoàn ứng của bạn.' ELSE N'Kế toán đã chi tiền cho đề nghị của bạn.' END,
                   CONCAT(N'/QuanLyTamUng/DeNghiChi?loai=', @iLoai, N'&phieu=', LOWER(CAST(p.Id AS VARCHAR(36)))), 'info',
                   CONCAT(N'TCD-CHI|', CAST(p.Id AS VARCHAR(36)), N'|', CONVERT(VARCHAR(19), @bg, 126))
            FROM #P p WHERE p.LapId IS NOT NULL AND p.LapId <> @toi;
            INSERT #Bo EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'tcduyet', @iLoaiNhac = N'TAICHINH';
        END
    END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; END CATCH

    SELECT So = @n, Bo = @iBo;
END
GO
-- =============================================
-- Author:		nhidh
-- Create date: 23-06-2026
-- Description: Lấy danh sách phiếu tạm ứng nhưng chưa thực hiện việc hoàn ứng
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_DM_QUANLYTAMUNG_GetListPaging_ChuaHoanUng]
	-- Add the parameters for the stored procedure here
	@iPhieuHienTaiId UNIQUEIDENTIFIER = NULL,
    @iTextSearch NVARCHAR(4000),
    @iPageIndex INT,
    @iRowsPerPage INT,
    @oTotalRow BIGINT OUTPUT,
    @iNguoiYeuCauId UNIQUEIDENTIFIER = NULL,
	@oTongTienTamUng VARCHAR(256) OUTPUT
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;
	DECLARE @iNguoiYeuCau VARCHAR(256);
	SELECT @iNguoiYeuCau = UserName FROM TAIKHOAN WHERE Id = @iNguoiYeuCauId

    SELECT
		QLTU.Id,
		QLTU.SoTienTamUng,
		QLTU.NgayTao,
		QLTU.LyDo,
		phongban.TenGoi AS PhongBan,
		DA.TenDuAn AS DuAn,
		CASE
			WHEN QLTU.TrangThaiChiId = 1 THEN N'Đã chi'
			ELSE N'Chưa chi'
		END AS TrangThai
	INTO #TEMP
    FROM DM_QUANLYTAMUNG QLTU
	LEFT JOIN TAIKHOAN taikhoan ON 
		taikhoan.UserName = QLTU.NguoiYeuCau AND taikhoan.IsActived = 1 AND taikhoan.IsDeleted = 0
	LEFT JOIN DM_PHONGBAN phongban ON 
		phongban.Id = taikhoan.PhongBanId
	LEFT JOIN dbo.DUAN_QUANLYDUAN DA ON
		DA.Id = QLTU.DuAnId
		AND DA.IsDeleted = 0
    WHERE 
		QLTU.IsDeleted = 0 
		AND QLTU.NguoiYeuCau = @iNguoiYeuCau
		AND 
		(
			@iPhieuHienTaiId IS NULL 
			OR QLTU.Id <> @iPhieuHienTaiId
		)
		AND NOT EXISTS
		(
			SELECT 1 FROM DM_QUANLYTHANHTOANTAMUNG TTTU
			WHERE TTTU.TamUngId = QLTU.Id AND TTTU.isDeleted = 0
		)
		AND NOT EXISTS (SELECT 1 FROM dbo.TC_TAMUNG_THUHOI H WHERE H.TamUngId = QLTU.Id AND H.TrangThai IN (0, 1))	-- 16/12/2026: đang quyết toán ở màn Tạm ứng và thu hồi
       
    SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);
	SET @oTongTienTamUng = ISNULL(
							FORMAT(
								(SELECT SUM(ISNULL(SoTienTamUng, 0)) FROM #TEMP)
								, 'N0', 'vi-VN')
							, 0)

    SELECT *
    FROM #TEMP
    ORDER BY NgayTao DESC
    OFFSET @iPageIndex * @iRowsPerPage ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;
    DROP TABLE #TEMP;
END
GO
