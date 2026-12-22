/* 06/12/2026 — CHI PHÍ TÀI SẢN / XE VÀO CHI PHÍ DỰ ÁN (nguồn chung fn_DUAN_ChiPhiThucTe)
   Chủ dự án: cách tính «một lần khi giao» (qua phiên «Đọc CLAUDE.md…»), xác nhận ở phiên này «Làm, DEV trước».
   - SỬA fn_DUAN_ChiPhiThucTe: + nguồn TAISAN (TS_MUA_PHANBO × đơn giá TS_MUA_DONG, theo NgayGiao) + XE (TS_XE_GIAONHAN.ChiPhiPhatSinh, theo NgayGiao).
     Chỉ THÊM dòng; mọi nguồn cũ giữ nguyên. NghiTrung = 1 khi có thể trùng phiếu chi / tạm ứng / giao vượt SL mua (không tự loại).
   - SỬA nhãn: sp_DUAN_KHCP_TheoDoi (tên nguồn), sp_DUAN_DieuHanhTaiChinh (tiền tố nội dung). Không đổi số khác.
   - Ảnh hưởng: mọi báo cáo dùng hàm (Lãi/lỗ, Điều hành, Chi phí dự án, Đối chiếu, Dashboard, Bàn làm việc, Vận hành tháng). Không đụng lương.
   md5 TRƯỚC (DEV = PROD): fn 47AD7879EF8E362686C8FB9C4B50F684 · KHCP_TheoDoi 411017020D38FA04D137B05CDA0161D9 · DieuHanhTaiChinh 8FBD76C0DB2225A39C65FCA4FF3E4A6A
   - DEV: ĐÃ CHẠY 06/12/2026. md5 SAU: fn 5FA4C9D1… · KHCP_TheoDoi C9F07C59… · DieuHanhTaiChinh 799951D2…. Tổng chi phí 16 nhóm dự án × nguồn
     trước = sau (1.357.809.985 đ; DEV chưa có dòng giao hợp lệ). Thử dữ liệu giả trong giao dịch (rollback): thiết bị 11 tr / SL 2, giao 1 → TAISAN 5.500.000;
     giao xe chi phí 150.000 → XE 150.000; sp_DUAN_ChiPhi_DoiChieu thấy cả hai. PROD hiện 0 dòng TS_MUA_PHANBO / TS_XE_GIAONHAN → chạy PROD không đổi số hiện tại.
   - PROD: ĐÃ CHẠY 06/12/2026 (chủ dự án «Chạy lên PROD»): md5 DEV = PROD 3/3; tổng chi phí 56 nhóm dự án × nguồn trước = sau (3.050.653.111 đ); sp_DUAN_ChiPhi_DoiChieu chạy được.
   - Phục hồi: _saoluu_chiphi_taisan_xe_truoc_06-12.sql */
GO

/* 06/12: + nguồn TAISAN (thiết bị giao dự án, một lần khi giao) + XE (chi phí phát sinh giao xe) — DOCUMENTS/DuAn/chiphi_taisan_xe_06-12.sql.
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
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = k.KeHoachId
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

-- =====================================================================
-- khcp_luong_congno_06-12.sql — sp_DUAN_KHCP_TheoDoi: lương tháng đang chạy + tách lương tạm tính + công nợ (06/12/2026)
-- Đối chiếu «Mô tả quy trình chi phí» (DOCUMENTS/TaiChinh/DoiChieu_QuyTrinhChiPhi_06-12.md, mục E.1 + E.3).
-- Bản trước (05/12, md5 7003D084A2C26A4A03D343D5F1F198D2 DEV = PROD) ở quytrinh_chiphi_05-12.sql — muốn quay lại thì chạy lại khối SP trong tệp đó.
-- Chỉ thay SP (CREATE OR ALTER), không ghi dữ liệu. Kết quả DS thêm cột LuongTamTinh, PhaiTraNCC, PhaiThuKH; NGUON thêm LUONG_UOC, MUAHANG.
-- Trạng thái: DEV 06/12/2026 · PROD CHỜ «Chạy lên PROD».
-- =====================================================================
/* ===================================================================================================================== */
/* [06/12/2026] (khcp_luong_congno_06-12.sql)
   · LƯƠNG THÁNG ĐANG CHẠY: tháng cuối kỳ chưa có bảng lương / chưa chốt phân bổ → ước tính = giờ công đã ghi vào dự án trong tháng
     × đơn giá giờ của người ở tháng gần nhất có bảng lương (NguonChiPhi 'UOCTINH'). Lương chia 3 mức: 0 đã chi (bảng lương đã chi),
     1 tạm tính (bảng lương chưa chi), 2 ước tính. Tổng thực tế vẫn cộng đủ lương như trước; DS trả thêm LuongTamTinh.
   · CÔNG NỢ: phải trả NCC = đề xuất mua hàng đã duyệt / đã đặt / đã nhận hàng (TrangThaiId 2,4,5) chưa có phiếu chi → nguồn 'MUAHANG'
     tính vào DỰ KIẾN CHI (đã duyệt chưa chi); phải thu khách hàng = doanh thu nghiệm thu − thực thu (chỉ hiển thị, không cộng chi phí). */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHCP_TheoDoi
    @iLenh                VARCHAR(20) = 'DS',
    @iDuAnId              UNIQUEIDENTIFIER = NULL,
    @iTuNgay              DATE = NULL,              -- mặc định 01/01/2025 (lũy kế như Điều hành tài chính)
    @iDenNgay             DATE = NULL,              -- mặc định hôm nay
    @iTaiKhoanId          UNIQUEIDENTIFIER = NULL,
    @iChiDuAnDuocPhanCong BIT = 0,
    @iMucXem              INT = 2,                  -- 1: không thấy lương / lợi nhuận ; 2: đầy đủ
    @iUserName            VARCHAR(256) = NULL,
    @iDanhSach            NVARCHAR(MAX) = NULL      -- LIENKET: [{"DongId":"..","CongViecId":".."|null,"HeSo":1}]
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @homNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @d1 DATE = ISNULL(@iTuNgay, '2025-01-01'), @d2 DATE = ISNULL(@iDenNgay, @homNay);
    IF @d2 > @homNay SET @d2 = @homNay;

    /* ---------------- LIENKET: lưu liên kết dòng kế hoạch ↔ công việc CL&SH (có lịch sử) ---------------- */
    IF @iLenh = 'LIENKET'
    BEGIN
        IF ISNULL(@iMucXem, 0) < 1 THROW 51801, N'Cần quyền cập nhật chi phí dự án.', 1;
        DECLARE @lan UNIQUEIDENTIFIER = NEWID();
        SELECT TRY_CAST(JSON_VALUE(j.value, '$.DongId') AS UNIQUEIDENTIFIER) DongId,
               TRY_CAST(JSON_VALUE(j.value, '$.CongViecId') AS UNIQUEIDENTIFIER) CongViecId,
               ISNULL(TRY_CAST(JSON_VALUE(j.value, '$.HeSo') AS FLOAT), 1) HeSo
        INTO #lk FROM OPENJSON(ISNULL(@iDanhSach, '[]')) j;
        DELETE #lk WHERE DongId IS NULL OR NOT EXISTS (SELECT 1 FROM DUAN_KEHOACH_CHIPHI_CHITIET c WHERE c.Id = #lk.DongId);
        DELETE #lk WHERE CongViecId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM DM_CONGVIEC d WHERE d.Id = #lk.CongViecId AND d.IsDeleted = 0);
        UPDATE #lk SET HeSo = 1 WHERE HeSo <= 0;

        BEGIN TRAN;
        INSERT DUAN_KEHOACH_CHIPHI_CONGVIEC_LS (LanId, DongKeHoachId, KeHoachId, CongViecCu, CongViecMoi, HeSoCu, HeSoMoi, NguoiSua)
        SELECT @lan, l.DongId, c.KeHoachId, o.CongViecId, l.CongViecId, o.HeSo, CASE WHEN l.CongViecId IS NULL THEN NULL ELSE l.HeSo END, ISNULL(@iUserName, 'system')
        FROM #lk l JOIN DUAN_KEHOACH_CHIPHI_CHITIET c ON c.Id = l.DongId
        LEFT JOIN DUAN_KEHOACH_CHIPHI_CONGVIEC o ON o.DongKeHoachId = l.DongId
        WHERE ISNULL(CAST(o.CongViecId AS VARCHAR(36)), '') <> ISNULL(CAST(l.CongViecId AS VARCHAR(36)), '')
           OR (l.CongViecId IS NOT NULL AND ISNULL(o.HeSo, -1) <> l.HeSo);

        DELETE o FROM DUAN_KEHOACH_CHIPHI_CONGVIEC o JOIN #lk l ON l.DongId = o.DongKeHoachId WHERE l.CongViecId IS NULL;
        UPDATE o SET CongViecId = l.CongViecId, HeSo = l.HeSo, NguoiSua = ISNULL(@iUserName, 'system'), NgaySua = GETDATE()
        FROM DUAN_KEHOACH_CHIPHI_CONGVIEC o JOIN #lk l ON l.DongId = o.DongKeHoachId WHERE l.CongViecId IS NOT NULL;
        INSERT DUAN_KEHOACH_CHIPHI_CONGVIEC (DongKeHoachId, KeHoachId, CongViecId, HeSo, NguoiSua)
        SELECT l.DongId, c.KeHoachId, l.CongViecId, l.HeSo, ISNULL(@iUserName, 'system')
        FROM #lk l JOIN DUAN_KEHOACH_CHIPHI_CHITIET c ON c.Id = l.DongId
        WHERE l.CongViecId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM DUAN_KEHOACH_CHIPHI_CONGVIEC o WHERE o.DongKeHoachId = l.DongId);
        COMMIT;
        SELECT (SELECT COUNT(*) FROM #lk) SoDong, CAST(@lan AS VARCHAR(36)) LanId;
        RETURN;
    END

    /* ---------------- dự án được xem ---------------- */
    SELECT da.Id, da.MaDuAn, da.TenDuAn, ISNULL(da.GiaTriHD, 0) GiaTriHD, da.NguoiChuTriId,
           ISNULL(da.NgayBatDau, da.KyNgay) NgayBatDau, da.ThoiGianKetThuc, da.DonViId,
           ISNULL(cdt.MaToChuc, da.ChuDauTu) ChuDauTu
    INTO #da
    FROM DUAN_QUANLYDUAN da
    LEFT JOIN DM_CHUDAUTU cdt ON cdt.Id = da.ChuDauTuId AND ISNULL(cdt.IsDeleted, 0) = 0
    WHERE da.IsDeleted = 0 AND (@iDuAnId IS NULL OR da.Id = @iDuAnId)
      AND (ISNULL(@iChiDuAnDuocPhanCong, 0) = 0 OR da.NguoiChuTriId = @iTaiKhoanId
           OR EXISTS (SELECT 1 FROM DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = da.Id AND p.IsDeleted = 0 AND p.NhanSuId = @iTaiKhoanId));

    /* kế hoạch: phiên bản mới nhất mỗi dự án; «đã duyệt» = phiên bản duyệt mới nhất */
    ;WITH r AS (SELECT kh.*, ROW_NUMBER() OVER (PARTITION BY kh.DuAnId ORDER BY kh.PhienBan DESC, kh.NgaySua DESC) rn
                FROM DUAN_KEHOACH_CHIPHI kh WHERE ISNULL(kh.IsDeleted, 0) = 0)
    SELECT r.DuAnId, r.Id KeHoachId, r.TrangThai, r.PhienBan, r.NgayKeHoach, ISNULL(r.TongChiPhiKeHoach, 0) TongKeHoach,
           ISNULL(r.ChiPhiTrienKhai, 0) ChiPhiTrienKhai, ISNULL(r.ChiPhiThuong, 0) ChiPhiThuong
    INTO #kh FROM r JOIN #da da ON da.Id = r.DuAnId WHERE r.rn = 1;

    /* ---------------- GOIY: gợi ý liên kết theo tên/mã ---------------- */
    IF @iLenh IN ('CV', 'GOIY')
    BEGIN
        IF @iDuAnId IS NULL THROW 51802, N'Chọn một dự án.', 1;
        DECLARE @kh UNIQUEIDENTIFIER = (SELECT KeHoachId FROM #kh);

        SELECT c.Id DongId, c.NoiDungChi, c.DVT, ISNULL(c.SoLuong, c.KhoiLuong) SoLuongKH, c.DonGia, c.ThanhTien, c.IsDauRa,
               l.CongViecId, ISNULL(l.HeSo, 1) HeSo,
               g.Id GoiYId
        INTO #dong
        FROM DUAN_KEHOACH_CHIPHI_CHITIET c
        LEFT JOIN DUAN_KEHOACH_CHIPHI_CONGVIEC l ON l.DongKeHoachId = c.Id
        OUTER APPLY (SELECT TOP 1 d.Id FROM DM_CONGVIEC d
                     WHERE d.IsDeleted = 0 AND (LTRIM(RTRIM(d.TenGoi)) = LTRIM(RTRIM(c.NoiDungChi)) OR d.Ma = LTRIM(RTRIM(c.NoiDungChi))
                                                OR N' ' + c.NoiDungChi + N' ' LIKE N'% ' + LTRIM(RTRIM(d.TenGoi)) + N' %')
                     ORDER BY CASE WHEN LTRIM(RTRIM(d.TenGoi)) = LTRIM(RTRIM(c.NoiDungChi)) THEN 0 ELSE 1 END, LEN(d.TenGoi) DESC) g
        WHERE c.KeHoachId = @kh AND c.IsDeleted = 0;

        IF @iLenh = 'GOIY'
        BEGIN
            SELECT CAST(DongId AS VARCHAR(36)) DongId, NoiDungChi, CAST(GoiYId AS VARCHAR(36)) CongViecId, d.Ma, d.TenGoi
            FROM #dong JOIN DM_CONGVIEC d ON d.Id = #dong.GoiYId
            WHERE #dong.CongViecId IS NULL;
            RETURN;
        END

        /* thực tế theo công việc từ chấm công sản lượng (CHAMCONGNHANSUCHINHLY), lũy kế trong kỳ */
        SELECT cv.CongViecId, SUM(ISNULL(cv.KLuong, 0) + ISNULL(cv.OT_KLuong, 0)) KhoiLuong,
               SUM(ISNULL(cv.TGian, 0) + ISNULL(cv.OT_TGian, 0)) GioCong,
               SUM(ISNULL(cv.ThanhTien, 0)) ThanhTien, COUNT(DISTINCT cc.NhanSuId) SoNguoi,
               MIN(cc.NgayChamCong) TuNgay, MAX(cc.NgayChamCong) DenNgay
        INTO #tt
        FROM CHAMCONGNHANSUCHINHLY cc
        JOIN CHAMCONGNHANSUCHINHLY_CONGVIEC cv ON cv.ChamCongId = cc.Id AND ISNULL(cv.IsDeleted, 0) = 0
        WHERE ISNULL(cc.IsDeleted, 0) = 0 AND cc.DuAnId = @iDuAnId AND cc.NgayChamCong BETWEEN @d1 AND @d2
        GROUP BY cv.CongViecId;

        /* 1: dòng kế hoạch + thực tế công việc liên kết (nhiều dòng cùng công việc → thực tế chia theo tỷ lệ thành tiền KH) */
        ;WITH ds AS (
            SELECT d.*, SUM(d.ThanhTien) OVER (PARTITION BY d.CongViecId) TongKHCV,
                   COUNT(*) OVER (PARTITION BY d.CongViecId) SoDongCV
            FROM #dong d)
        SELECT CAST(ds.DongId AS VARCHAR(36)) DongId, ds.NoiDungChi, ds.DVT, ds.SoLuongKH, ds.DonGia, ds.ThanhTien ThanhTienKH, ds.IsDauRa,
               CAST(ds.CongViecId AS VARCHAR(36)) CongViecId, cv.Ma MaCongViec, cv.TenGoi TenCongViec, cv.DinhMuc DonViCongViec, ds.HeSo,
               CAST(ds.GoiYId AS VARCHAR(36)) GoiYId,
               CASE WHEN ds.CongViecId IS NULL THEN NULL
                    ELSE ISNULL(tt.KhoiLuong, 0) * CASE WHEN ds.TongKHCV > 0 THEN ds.ThanhTien / ds.TongKHCV ELSE 1.0 / ds.SoDongCV END / NULLIF(ds.HeSo, 0) END KhoiLuongTT,
               CASE WHEN ds.CongViecId IS NULL THEN NULL
                    ELSE ISNULL(tt.ThanhTien, 0) * CASE WHEN ds.TongKHCV > 0 THEN ds.ThanhTien / ds.TongKHCV ELSE 1.0 / ds.SoDongCV END END ThanhTienTT,
               tt.SoNguoi, tt.GioCong, tt.TuNgay, tt.DenNgay
        FROM ds
        LEFT JOIN DM_CONGVIEC cv ON cv.Id = ds.CongViecId
        LEFT JOIN #tt tt ON tt.CongViecId = ds.CongViecId
        ORDER BY CASE WHEN ds.CongViecId IS NULL THEN 1 ELSE 0 END, ds.NoiDungChi;

        /* 2: công việc có sản lượng nhưng KHÔNG có trong kế hoạch (phát sinh ngoài kế hoạch) */
        SELECT CAST(tt.CongViecId AS VARCHAR(36)) CongViecId, cv.Ma MaCongViec, cv.TenGoi TenCongViec, cv.DinhMuc DonViCongViec,
               tt.KhoiLuong, tt.GioCong, tt.ThanhTien, tt.SoNguoi, tt.TuNgay, tt.DenNgay
        FROM #tt tt LEFT JOIN DM_CONGVIEC cv ON cv.Id = tt.CongViecId
        WHERE NOT EXISTS (SELECT 1 FROM #dong d WHERE d.CongViecId = tt.CongViecId)
        ORDER BY tt.ThanhTien DESC;

        /* 3: danh mục công việc CL&SH để chọn liên kết */
        SELECT CAST(Id AS VARCHAR(36)) Id, Ma, TenGoi, DinhMuc, MucCongMin FROM DM_CONGVIEC WHERE IsDeleted = 0 ORDER BY TenGoi;
        RETURN;
    END

    /* ---------------- chi phí thực tế (nguồn dùng chung) ---------------- */
    SELECT f.DuAnId, f.Nguon, f.NguonId, f.Ngay, f.SoTien, f.NoiDung, f.TrangThai, f.Url,
           CASE WHEN f.TrangThai LIKE N'%chưa chi%' OR f.TrangThai LIKE N'%tạm tính%' OR f.TrangThai LIKE N'%chưa quyết toán%'
                THEN 1 ELSE 0 END DuKien
    INTO #cp
    FROM dbo.fn_DUAN_ChiPhiThucTe(@d1, @d2) f
    WHERE f.TinhVao = 1 AND f.DuAnId IN (SELECT Id FROM #da)
    OPTION (MAXRECURSION 1000);
    /* [06/12] phải trả NCC: đề xuất mua hàng đã duyệt / đã đặt / đã nhận hàng, chưa lập phiếu chi → dự kiến chi */
    IF OBJECT_ID('dbo.DM_DEXUATMUAHANG') IS NOT NULL
        INSERT #cp (DuAnId, Nguon, NguonId, Ngay, SoTien, NoiDung, TrangThai, Url, DuKien)
        SELECT m.DuAnId, 'MUAHANG', CAST(m.Id AS VARCHAR(36)), CAST(COALESCE(m.NgayDuyet, m.NgayDeXuat, m.NgayTao) AS DATE), CAST(ISNULL(m.TongTien, 0) AS DECIMAL(18, 0)),
               LEFT(CONCAT(m.SoDeXuat, N' · ', m.TieuDe), 500),
               CASE m.TrangThaiId WHEN 2 THEN N'Đã duyệt, chưa chi' WHEN 4 THEN N'Đã đặt hàng, chưa chi' ELSE N'Đã nhận hàng, chưa chi' END,
               '/KeToan/DeXuatMuaHang', 1
        FROM dbo.DM_DEXUATMUAHANG m
        WHERE ISNULL(m.IsDeleted, 0) = 0 AND m.TrangThaiId IN (2, 4, 5) AND m.PhieuChiId IS NULL AND ISNULL(m.TongTien, 0) > 0
          AND m.DuAnId IN (SELECT Id FROM #da)
          AND COALESCE(m.NgayDuyet, m.NgayDeXuat, m.NgayTao) >= @d1 AND COALESCE(m.NgayDuyet, m.NgayDeXuat, m.NgayTao) < DATEADD(DAY, 1, @d2);

    /* lương phân hệ Lương phân bổ theo giờ công (chỉ mức xem 2) — y như sp_DUAN_LaiLo_GetList */
    CREATE TABLE #pb(Nam INT, Thang INT, NhanSuId UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, HoTen NVARCHAR(255),
        DuAnId UNIQUEIDENTIFIER, MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), Loai VARCHAR(10), SoGio FLOAT,
        TongGioThang FLOAT, GioChuan FLOAT, ChiPhiLuong DECIMAL(18,0), ChiPhiBHCongTy DECIMAL(18,0),
        TongChiPhiThang DECIMAL(18,0), DonGiaGio DECIMAL(18,2), ChiPhiPhanBo DECIMAL(18,0), NguonChiPhi VARCHAR(20));
    IF ISNULL(@iMucXem, 0) >= 2 AND @iLenh IN ('DS', 'NGUON', 'CANHBAO')
    BEGIN
        DECLARE @m DATE = DATEFROMPARTS(YEAR(@d1), MONTH(@d1), 1), @y INT, @t INT;
        WHILE @m <= @d2
        BEGIN
            SELECT @y = YEAR(@m), @t = MONTH(@m);
            IF EXISTS (SELECT 1 FROM DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @y AND Thang = @t AND IsDeleted = 0)
                INSERT #pb(Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, ChiPhiPhanBo)
                SELECT Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, ChiPhiPhanBo
                FROM DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @y AND Thang = @t AND IsDeleted = 0;
            ELSE IF EXISTS (SELECT 1 FROM HR_BANGLUONG_THANG WHERE Nam = @y AND Thang = @t)
                EXEC sp_DUAN_PhanBoChiPhiNhanSu_Tinh @iNam = @y, @iThang = @t, @iGhi = 0;
            SET @m = DATEADD(MONTH, 1, @m);
        END
        /* [06/12] tháng cuối kỳ chưa có bảng lương / chốt → ước tính theo giờ công đã ghi × đơn giá giờ tháng gần nhất có bảng lương */
        DECLARE @mc DATE = DATEFROMPARTS(YEAR(@d2), MONTH(@d2), 1);
        IF NOT EXISTS (SELECT 1 FROM #pb WHERE Nam = YEAR(@mc) AND Thang = MONTH(@mc))
        BEGIN
            DECLARE @ny INT, @nt INT;
            SELECT TOP 1 @ny = Nam, @nt = Thang FROM HR_BANGLUONG_THANG
            WHERE IsDeleted = 0 AND Nam * 12 + Thang < YEAR(@mc) * 12 + MONTH(@mc) ORDER BY Nam DESC, Thang DESC;
            IF @ny IS NOT NULL
            BEGIN
                SELECT * INTO #pbGiu FROM #pb;
                DELETE #pb;
                IF EXISTS (SELECT 1 FROM DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @ny AND Thang = @nt AND IsDeleted = 0)
                    INSERT #pb(Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, DonGiaGio, ChiPhiPhanBo, NguonChiPhi)
                    SELECT Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, DonGiaGio, ChiPhiPhanBo, NguonChiPhi
                    FROM DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @ny AND Thang = @nt AND IsDeleted = 0;
                ELSE
                    EXEC sp_DUAN_PhanBoChiPhiNhanSu_Tinh @iNam = @ny, @iThang = @nt, @iGhi = 0;
                SELECT NhanSuId, MAX(DonGiaGio) DonGia INTO #dg FROM #pb
                WHERE NhanSuId IS NOT NULL AND NguonChiPhi IN ('BANGLUONG', 'KHOAN') AND DonGiaGio > 0 GROUP BY NhanSuId;
                DELETE #pb;
                INSERT #pb SELECT * FROM #pbGiu;
                INSERT #pb(Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, DonGiaGio, ChiPhiPhanBo, NguonChiPhi)
                SELECT YEAR(@mc), MONTH(@mc), g.NhanSuId, MAX(g.TaiKhoanId), g.DuAnId, 'DUAN', SUM(g.SoGio), MAX(d.DonGia), ROUND(SUM(g.SoGio) * MAX(d.DonGia), 0), 'UOCTINH'
                FROM dbo.fn_DUAN_GioCong_ThongKe(@mc, @d2) g JOIN #dg d ON d.NhanSuId = g.NhanSuId
                WHERE g.DuAnId IS NOT NULL AND ISNULL(g.SoGio, 0) > 0
                GROUP BY g.NhanSuId, g.DuAnId;
            END
        END
    END
    SELECT DuAnId, Nam, Thang, SUM(ChiPhiPhanBo) ChiPhiLuong, SUM(SoGio) SoGio, COUNT(DISTINCT COALESCE(NhanSuId, TaiKhoanId)) SoNguoi,
           MAX(CASE WHEN NguonChiPhi = 'UOCTINH' THEN 2 ELSE 0 END) TamTinh
    INTO #lb FROM #pb WHERE Loai = 'DUAN' AND DuAnId IN (SELECT Id FROM #da) GROUP BY DuAnId, Nam, Thang;
    /* [06/12] 0 đã chi (bảng lương tháng đã chi) · 1 tạm tính (bảng lương chưa chi) · 2 ước tính (chưa có bảng lương) */
    UPDATE l SET TamTinh = 1 FROM #lb l
    WHERE l.TamTinh = 0 AND NOT EXISTS (SELECT 1 FROM HR_BANGLUONG_THANG b WHERE b.IsDeleted = 0 AND b.Nam = l.Nam AND b.Thang = l.Thang AND b.TrangThaiDuyet = 3);

    /* ---------------- NGUON: chi tiết một dự án theo nguồn · tháng · khoản ---------------- */
    IF @iLenh = 'NGUON'
    BEGIN
        IF @iDuAnId IS NULL THROW 51802, N'Chọn một dự án.', 1;
        -- 1: theo nguồn
        SELECT x.Nguon, x.TenNguon, SUM(x.DaChi) DaChi, SUM(x.DuKien) DuKien, SUM(x.SoKhoan) SoKhoan FROM (
            SELECT Nguon, CASE Nguon WHEN 'TUCHI' THEN N'Tự chi / CTV' WHEN 'THOIVU' THEN N'Thời vụ (bảng lương chỉnh lý / chứng từ)'
                                     WHEN 'GHINHAN' THEN N'Ghi nhận chi phí thực tế / chấm công sản lượng' WHEN 'DNTT' THEN N'Đề nghị thanh toán'
                                     WHEN 'CONGTAC' THEN N'Tạm ứng công tác' WHEN 'PHIEUCHI' THEN N'Phiếu chi' WHEN 'THUCHIEN' THEN N'Chi phí thực hiện (360)'
                                     WHEN 'DINHKY' THEN N'Định kỳ (Server/License)'
                                     WHEN 'MUAHANG' THEN N'Phải trả nhà cung cấp (mua hàng đã duyệt, chưa chi)'
                                     WHEN 'TAISAN' THEN N'Tài sản / thiết bị giao dự án' WHEN 'XE' THEN N'Xe công ty (chi phí phát sinh)' ELSE Nguon END TenNguon,
                   CASE WHEN DuKien = 0 THEN SoTien ELSE 0 END DaChi, CASE WHEN DuKien = 1 THEN SoTien ELSE 0 END DuKien, 1 SoKhoan
            FROM #cp
            UNION ALL
            SELECT 'LUONG', N'Lương nhân viên công ty (phân hệ Lương, phân bổ theo giờ công)',
                   CASE WHEN TamTinh = 0 THEN ChiPhiLuong ELSE 0 END, CASE WHEN TamTinh = 1 THEN ChiPhiLuong ELSE 0 END, 0 FROM #lb WHERE TamTinh < 2
            UNION ALL
            SELECT 'LUONG_UOC', N'Lương tháng đang chạy (ước tính: giờ đã ghi × đơn giá giờ tháng trước)', 0, ChiPhiLuong, 0 FROM #lb WHERE TamTinh = 2
        ) x GROUP BY x.Nguon, x.TenNguon ORDER BY SUM(x.DaChi) + SUM(x.DuKien) DESC;
        -- 2: theo tháng
        SELECT YEAR(Ngay) Nam, MONTH(Ngay) Thang, SUM(CASE WHEN DuKien = 0 THEN SoTien ELSE 0 END) DaChi,
               SUM(CASE WHEN DuKien = 1 THEN SoTien ELSE 0 END) DuKien, CAST(0 AS DECIMAL(18,0)) Luong
        INTO #th FROM #cp GROUP BY YEAR(Ngay), MONTH(Ngay);
        MERGE #th t USING (SELECT Nam, Thang, SUM(ChiPhiLuong) L FROM #lb GROUP BY Nam, Thang) s ON t.Nam = s.Nam AND t.Thang = s.Thang
        WHEN MATCHED THEN UPDATE SET Luong = s.L
        WHEN NOT MATCHED THEN INSERT (Nam, Thang, DaChi, DuKien, Luong) VALUES (s.Nam, s.Thang, 0, 0, s.L);
        SELECT * FROM #th ORDER BY Nam, Thang;
        -- 3: các khoản (mới nhất trước)
        SELECT TOP 500 Nguon, CAST(NguonId AS VARCHAR(50)) NguonId, Ngay, SoTien, NoiDung, TrangThai, Url, DuKien FROM #cp ORDER BY Ngay DESC;
        RETURN;
    END

    /* ---------------- tổng hợp từng dự án ---------------- */
    SELECT DuAnId, SUM(CASE WHEN DuKien = 0 THEN SoTien ELSE 0 END) DaChi, SUM(CASE WHEN DuKien = 1 THEN SoTien ELSE 0 END) DuKienChi,
           SUM(CASE WHEN Nguon IN ('THOIVU', 'GHINHAN') THEN SoTien ELSE 0 END) NhanCongThoiVu,
           MAX(Ngay) NgayChiCuoi
    INTO #cpd FROM #cp GROUP BY DuAnId;
    SELECT DuAnId, SUM(ChiPhiLuong) ChiPhiLuong, SUM(CASE WHEN TamTinh > 0 THEN ChiPhiLuong ELSE 0 END) LuongTamTinh INTO #lbd FROM #lb GROUP BY DuAnId;
    SELECT DuAnId, SUM(SoTien) PhaiTraNCC INTO #ncc FROM #cp WHERE Nguon = 'MUAHANG' GROUP BY DuAnId;

    SELECT d.DuAnId, SUM(ISNULL(d.SoTien, 0) * COALESCE(d.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(d.MaTienTe, h.MaTienTe), COALESCE(d.NgayNghiemThu, d.NgayThucTe)), 1)) DoanhThu
    INTO #dt FROM DUAN_QUANLYDUAN_DOTTHANHTOAN d LEFT JOIN DUAN_QUANLYDUAN_HOPDONG h ON h.Id = d.HopDongId
    WHERE d.IsDeleted = 0 AND COALESCE(d.NgayNghiemThu, d.NgayThucTe) BETWEEN @d1 AND @d2 AND d.DuAnId IN (SELECT Id FROM #da)
    GROUP BY d.DuAnId;
    SELECT DuAnId, SUM(ISNULL(TongThu, 0)) ThucThu INTO #thu FROM TAICHINH_QUANLYTHU
    WHERE IsDeleted = 0 AND COALESCE(NgayChungTu, NgayTao) BETWEEN @d1 AND DATEADD(DAY, 1, @d2) AND DuAnId IN (SELECT Id FROM #da)
    GROUP BY DuAnId;

    SELECT da.Id DuAnId, da.MaDuAn, da.TenDuAn, da.ChuDauTu, da.NgayBatDau, da.ThoiGianKetThuc, da.GiaTriHD, da.NguoiChuTriId, da.DonViId,
           kh.KeHoachId, kh.TrangThai TrangThaiKH, kh.PhienBan, kh.NgayKeHoach,
           CASE kh.TrangThai WHEN 0 THEN N'Chưa gửi' WHEN 1 THEN N'Chờ duyệt' WHEN 2 THEN N'Đã duyệt' WHEN 3 THEN N'Từ chối' END TrangThaiKHText,
           ISNULL(kh.TongKeHoach, 0) KeHoach,
           ISNULL(cp.DaChi, 0) DaChi, ISNULL(cp.DuKienChi, 0) DuKienChi, ISNULL(cp.NhanCongThoiVu, 0) NhanCongThoiVu,
           CASE WHEN @iMucXem >= 2 THEN ISNULL(lb.ChiPhiLuong, 0) END ChiPhiLuong,
           ISNULL(cp.DaChi, 0) + ISNULL(cp.DuKienChi, 0) + CASE WHEN @iMucXem >= 2 THEN ISNULL(lb.ChiPhiLuong, 0) ELSE 0 END TongThucTe,
           ISNULL(dt.DoanhThu, 0) DoanhThu, ISNULL(th.ThucThu, 0) ThucThu, cp.NgayChiCuoi,
           CASE WHEN @iMucXem >= 2 THEN ISNULL(lb.LuongTamTinh, 0) END LuongTamTinh, ISNULL(ncc.PhaiTraNCC, 0) PhaiTraNCC,
           CASE WHEN ISNULL(dt.DoanhThu, 0) > ISNULL(th.ThucThu, 0) THEN ISNULL(dt.DoanhThu, 0) - ISNULL(th.ThucThu, 0) ELSE 0 END PhaiThuKH
    INTO #kq
    FROM #da da
    LEFT JOIN #kh kh ON kh.DuAnId = da.Id
    LEFT JOIN #cpd cp ON cp.DuAnId = da.Id
    LEFT JOIN #lbd lb ON lb.DuAnId = da.Id
    LEFT JOIN #dt dt ON dt.DuAnId = da.Id
    LEFT JOIN #thu th ON th.DuAnId = da.Id
    LEFT JOIN #ncc ncc ON ncc.DuAnId = da.Id;

    SELECT k.*,
           CASE WHEN k.KeHoach > 0 THEN ROUND(100.0 * k.TongThucTe / k.KeHoach, 1) END TyLeDung,
           CASE WHEN k.KeHoachId IS NULL AND k.TongThucTe <= 0 THEN 'CHUA_KH'
                WHEN k.KeHoachId IS NULL THEN 'PS_KHONG_KH'
                WHEN k.TongThucTe <= 0 THEN 'CHUA_PS'
                WHEN k.KeHoach > 0 AND k.TongThucTe > k.KeHoach THEN 'VUOT'
                WHEN k.KeHoach > 0 AND k.TongThucTe >= 0.8 * k.KeHoach THEN 'SAP_VUOT'
                ELSE 'TRONG_NS' END TinhTrang,
           CASE WHEN @iMucXem >= 2 THEN k.DoanhThu - k.TongThucTe END LoiNhuanThucTe,
           /* ước lợi nhuận khi kết thúc: giá trị HĐ (chưa có → doanh thu) − MAX(kế hoạch, thực tế + dự kiến) */
           CASE WHEN @iMucXem >= 2 AND (k.GiaTriHD > 0 OR k.DoanhThu > 0)
                THEN CASE WHEN k.GiaTriHD > 0 THEN k.GiaTriHD ELSE k.DoanhThu END
                     - CASE WHEN k.KeHoach > k.TongThucTe THEN k.KeHoach ELSE k.TongThucTe END END LoiNhuanUoc
    INTO #ds FROM #kq k;

    IF @iLenh = 'CANHBAO'
    BEGIN
        /* nơi gọi đã tạo #cb (sp_DUAN_KHCP_CanhBao_GuiNhac) → ghi thẳng, tránh INSERT…EXEC lồng (Tinh có INSERT…EXEC bên trong) */
        IF OBJECT_ID('tempdb..#cb') IS NOT NULL
        BEGIN
            INSERT #cb (DuAnId, MaDuAn, TenDuAn, NguoiChuTriId, TinhTrang, KeHoach, TongThucTe, DuKienChi, TyLeDung, LoiNhuanUoc, MucDo, LyDo)
            SELECT CAST(DuAnId AS VARCHAR(36)), MaDuAn, TenDuAn, NguoiChuTriId, TinhTrang, KeHoach, TongThucTe, DuKienChi, TyLeDung, LoiNhuanUoc,
                   CASE TinhTrang WHEN 'VUOT' THEN 'bad' WHEN 'PS_KHONG_KH' THEN 'bad' ELSE 'warn' END,
                   CASE TinhTrang WHEN 'VUOT' THEN N'Vượt kế hoạch chi phí' WHEN 'SAP_VUOT' THEN N'Sắp vượt kế hoạch (≥ 80%)'
                                  WHEN 'PS_KHONG_KH' THEN N'Phát sinh chi phí nhưng chưa lập kế hoạch dự trù' ELSE N'Ước lỗ khi kết thúc' END
            FROM #ds WHERE TinhTrang IN ('VUOT', 'SAP_VUOT', 'PS_KHONG_KH') OR LoiNhuanUoc < 0;
            RETURN;
        END
        SELECT CAST(DuAnId AS VARCHAR(36)) DuAnId, MaDuAn, TenDuAn, NguoiChuTriId, TinhTrang, KeHoach, TongThucTe, DuKienChi, TyLeDung, LoiNhuanUoc,
               CASE TinhTrang WHEN 'VUOT' THEN 'bad' WHEN 'PS_KHONG_KH' THEN 'bad' ELSE 'warn' END MucDo,
               CASE TinhTrang WHEN 'VUOT' THEN N'Vượt kế hoạch chi phí'
                              WHEN 'SAP_VUOT' THEN N'Sắp vượt kế hoạch (≥ 80%)'
                              WHEN 'PS_KHONG_KH' THEN N'Phát sinh chi phí nhưng chưa lập kế hoạch dự trù'
                              ELSE N'Ước lỗ khi kết thúc' END LyDo
        FROM #ds
        WHERE TinhTrang IN ('VUOT', 'SAP_VUOT', 'PS_KHONG_KH') OR LoiNhuanUoc < 0
        ORDER BY CASE TinhTrang WHEN 'VUOT' THEN 0 WHEN 'PS_KHONG_KH' THEN 1 WHEN 'SAP_VUOT' THEN 2 ELSE 3 END, TongThucTe DESC;
        RETURN;
    END

    /* DS: 1 danh sách dự án · 2 tổng · 3 đếm theo tình trạng */
    SELECT CAST(DuAnId AS VARCHAR(36)) DuAnId, MaDuAn, TenDuAn, ChuDauTu, NgayBatDau, ThoiGianKetThuc, GiaTriHD,
           CAST(KeHoachId AS VARCHAR(36)) KeHoachId, TrangThaiKH, TrangThaiKHText, PhienBan, NgayKeHoach, KeHoach,
           DaChi, DuKienChi, NhanCongThoiVu, ChiPhiLuong, TongThucTe, TyLeDung, TinhTrang,
           CASE WHEN @iMucXem >= 1 THEN DoanhThu END DoanhThu, CASE WHEN @iMucXem >= 1 THEN ThucThu END ThucThu,
           LoiNhuanThucTe, LoiNhuanUoc, NgayChiCuoi,
           LuongTamTinh, PhaiTraNCC, CASE WHEN @iMucXem >= 1 THEN PhaiThuKH END PhaiThuKH
    FROM #ds
    WHERE NOT (TinhTrang = 'CHUA_KH' AND ThoiGianKetThuc IS NOT NULL AND ThoiGianKetThuc < DATEADD(YEAR, -1, @homNay))
    ORDER BY CASE TinhTrang WHEN 'VUOT' THEN 0 WHEN 'PS_KHONG_KH' THEN 1 WHEN 'SAP_VUOT' THEN 2 WHEN 'TRONG_NS' THEN 3 WHEN 'CHUA_PS' THEN 4 ELSE 5 END,
             TongThucTe DESC, MaDuAn;

    SELECT COUNT(*) SoDuAn, SUM(CASE WHEN KeHoachId IS NOT NULL THEN 1 ELSE 0 END) SoCoKeHoach,
           SUM(KeHoach) KeHoach, SUM(DaChi) DaChi, SUM(DuKienChi) DuKienChi, SUM(ISNULL(ChiPhiLuong, 0)) ChiPhiLuong,
           SUM(TongThucTe) TongThucTe, SUM(DoanhThu) DoanhThu, SUM(ThucThu) ThucThu,
           CASE WHEN @iMucXem >= 2 THEN SUM(DoanhThu) - SUM(TongThucTe) END LoiNhuanThucTe,
           CASE WHEN @iMucXem >= 2 THEN SUM(ISNULL(LoiNhuanUoc, 0)) END LoiNhuanUoc,
           @d1 TuNgay, @d2 DenNgay, @iMucXem MucXem,
           CASE WHEN @iMucXem >= 2 THEN SUM(ISNULL(LuongTamTinh, 0)) END LuongTamTinh, SUM(PhaiTraNCC) PhaiTraNCC, SUM(PhaiThuKH) PhaiThuKH
    FROM #ds;

    SELECT TinhTrang, COUNT(*) SoDuAn, SUM(TongThucTe) TongThucTe FROM #ds GROUP BY TinhTrang;
END
GO


/* ===================================================================================================================
   ĐỌC — 8 kết quả:
     1 TỔNG      (1 dòng)           2 DỰ ÁN (mỗi dự án 1 dòng)        3 THÁNG (dòng tiền trong kỳ)
     4 NHẮC VIỆC (cảnh báo + nhắc)   5 KHOẢN (chi tiết thu/chi trong kỳ — khi chọn 1 dự án)
     6 NHÂN CÔNG theo người (khi chọn 1 dự án, mức xem 2)          7 ĐỢT THU theo hợp đồng (khi chọn 1 dự án)
     8 CÔNG NỢ (phải thu / phải trả / tạm ứng chưa hoàn ứng, tuổi nợ — tại thời điểm hiện tại)
   Mức xem như sp_DUAN_LaiLo_GetList: 0 = không xem tiền; 1 = doanh thu + chi phí ngoài lương; 2 = đầy đủ (lương, LN, thưởng)
   Kỳ = [@iTuNgay, @iDenNgay]; LŨY KẾ = từ @iLuyKeTu đến @iDenNgay (so ngân sách, phải thu, quỹ thưởng); KỲ TRƯỚC = cùng độ dài liền trước.
   =================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_DieuHanhTaiChinh
    @iTuNgay DATE, @iDenNgay DATE,
    @iDuAnId UNIQUEIDENTIFIER = NULL,
    @iTaiKhoanId UNIQUEIDENTIFIER = NULL,
    @iChiDuAnDuocPhanCong BIT = 0,
    @iMucXem INT = 2,
    @iLuyKeTu DATE = '2025-01-01'
AS
BEGIN
    SET NOCOUNT ON;
    IF @iDenNgay < @iTuNgay BEGIN DECLARE @tmp DATE = @iTuNgay; SET @iTuNgay = @iDenNgay; SET @iDenNgay = @tmp; END;
    DECLARE @e DATE = DATEADD(DAY, 1, @iDenNgay);                               -- cuối kỳ (không gồm)
    DECLARE @len INT = DATEDIFF(DAY, @iTuNgay, @iDenNgay) + 1;
    DECLARE @p1 DATE = DATEADD(DAY, -@len, @iTuNgay), @p2 DATE = @iTuNgay;       -- kỳ trước [@p1, @p2)
    DECLARE @lk1 DATE = CASE WHEN @iLuyKeTu < @p1 THEN @iLuyKeTu ELSE @p1 END;   -- đầu dữ liệu cần đọc
    DECLARE @homNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @tlMd DECIMAL(9, 4) = ISNULL((SELECT TOP 1 TRY_CAST(JSON_VALUE(ThamSoJson, '$.quy.tyLeTrichMacDinh') AS DECIMAL(9, 4))
                                          FROM dbo.fn_DIEMTHANG_CauHinh(@iDenNgay)), 10);

    /* ---------- dự án được xem ---------- */
    SELECT da.Id, da.MaDuAn, da.TenDuAn, da.NguoiChuTriId, ISNULL(da.TienDo, 0) TienDo, da.ThoiGianKetThuc, da.BaoHanh_DenNgay,
           CAST(ISNULL(da.GiaTriHD, 0) AS DECIMAL(18, 0)) GiaTriHDDuAn,
           LTRIM(RTRIM(ISNULL(ct.HoLot, N'') + N' ' + ISNULL(ct.Ten, N''))) ChuTri
    INTO #da
    FROM dbo.DUAN_QUANLYDUAN da
    LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = da.NguoiChuTriId
    WHERE ISNULL(da.IsDeleted, 0) = 0 AND (@iDuAnId IS NULL OR da.Id = @iDuAnId)
      AND (@iChiDuAnDuocPhanCong = 0 OR da.NguoiChuTriId = @iTaiKhoanId
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = da.Id AND ISNULL(p.IsDeleted, 0) = 0 AND p.NhanSuId = @iTaiKhoanId));
    CREATE UNIQUE CLUSTERED INDEX IX_da ON #da (Id);

    /* ---------- các khoản CHI (đã ghi nhận) ---------- */
    CREATE TABLE #cp (DuAnId UNIQUEIDENTIFIER, Ngay DATE, Nguon VARCHAR(10), SoTien DECIMAL(18, 0), NguonId UNIQUEIDENTIFIER NULL, NoiDung NVARCHAR(500) NULL, TrangThai NVARCHAR(100) NULL);

    -- nhân công nội bộ (lương phân bổ theo giờ công) — chỉ mức 2
    CREATE TABLE #pb (Nam INT, Thang INT, NhanSuId UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, HoTen NVARCHAR(255),
        DuAnId UNIQUEIDENTIFIER, MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), Loai VARCHAR(10), SoGio FLOAT,
        TongGioThang FLOAT, GioChuan FLOAT, ChiPhiLuong DECIMAL(18, 0), ChiPhiBHCongTy DECIMAL(18, 0),
        TongChiPhiThang DECIMAL(18, 0), DonGiaGio DECIMAL(18, 2), ChiPhiPhanBo DECIMAL(18, 0), NguonChiPhi VARCHAR(20));
    IF @iMucXem >= 2
    BEGIN
        DECLARE @m DATE = DATEFROMPARTS(YEAR(@lk1), MONTH(@lk1), 1), @mCuoi DATE = DATEFROMPARTS(YEAR(@iDenNgay), MONTH(@iDenNgay), 1), @y INT, @t INT;
        IF @mCuoi > DATEFROMPARTS(YEAR(@homNay), MONTH(@homNay), 1) SET @mCuoi = DATEFROMPARTS(YEAR(@homNay), MONTH(@homNay), 1);   -- tháng tương lai chưa có lương
        WHILE @m <= @mCuoi
        BEGIN
            SELECT @y = YEAR(@m), @t = MONTH(@m);
            IF EXISTS (SELECT 1 FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @y AND Thang = @t AND IsDeleted = 0)
                INSERT #pb (Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, ChiPhiPhanBo)
                SELECT Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, ChiPhiPhanBo FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @y AND Thang = @t AND IsDeleted = 0;
            ELSE
                EXEC dbo.sp_DUAN_PhanBoChiPhiNhanSu_Tinh @iNam = @y, @iThang = @t, @iGhi = 0;   -- tự ghi vào #pb
            SET @m = DATEADD(MONTH, 1, @m);
        END
        INSERT #cp (DuAnId, Ngay, Nguon, SoTien, NoiDung)
        SELECT p.DuAnId, DATEFROMPARTS(p.Nam, p.Thang, 1), 'NC', SUM(ISNULL(p.ChiPhiPhanBo, 0)),
               CONCAT(N'Lương phân bổ T', p.Thang, N'/', p.Nam, N' · ', COUNT(DISTINCT COALESCE(p.NhanSuId, p.TaiKhoanId)), N' người · ', FORMAT(SUM(ISNULL(p.SoGio, 0)), 'N1'), N' giờ')
        FROM #pb p JOIN #da d ON d.Id = p.DuAnId
        WHERE p.Loai = 'DUAN'
        GROUP BY p.DuAnId, p.Nam, p.Thang;
    END

    IF @iMucXem >= 1
    BEGIN
        -- 03/12/2026: mọi khoản chi thực tế từ NGUỒN DÙNG CHUNG fn_DUAN_ChiPhiThucTe (như Lãi/lỗ) — thay 4 khối tự cộng bảng.
        -- Mã hiển thị giữ nguyên: CTV (tự chi + chứng từ thời vụ + ghi nhận thực tế + QLDA 360, có ghi chú nguồn) · DNTT · CTP · CHI. Định kỳ giữ khối riêng bên dưới.
        INSERT #cp SELECT f.DuAnId, f.Ngay,
               CASE f.Nguon WHEN 'DNTT' THEN 'DNTT' WHEN 'CONGTAC' THEN 'CTP' WHEN 'PHIEUCHI' THEN 'CHI' ELSE 'CTV' END,
               f.SoTien, TRY_CAST(f.NguonId AS UNIQUEIDENTIFIER),
               LEFT(CASE f.Nguon WHEN 'THOIVU' THEN N'[Chứng từ thời vụ] ' WHEN 'GHINHAN' THEN N'[Ghi nhận thực tế] ' WHEN 'THUCHIEN' THEN N'[QLDA 360] ' WHEN 'TAISAN' THEN N'[Tài sản giao dự án] ' WHEN 'XE' THEN N'[Xe công ty] ' ELSE N'' END + ISNULL(f.NoiDung, N''), 500),
               CASE WHEN f.Nguon = 'TUCHI' THEN NULL ELSE f.TrangThai END
        FROM dbo.fn_DUAN_ChiPhiThucTe(@lk1, DATEADD(DAY, -1, @e)) f JOIN #da d ON d.Id = f.DuAnId
        WHERE f.TinhVao = 1 AND f.Nguon <> 'DINHKY'
        OPTION (MAXRECURSION 1000);
        -- server / license định kỳ: phân bổ đều theo tháng (chu kỳ 0 = một lần vào tháng bắt đầu)
        ;WITH th AS (SELECT DATEFROMPARTS(YEAR(@lk1), MONTH(@lk1), 1) T UNION ALL SELECT DATEADD(MONTH, 1, T) FROM th WHERE DATEADD(MONTH, 1, T) < @e)
        INSERT #cp SELECT c.DuAnId, th.T, 'DK',
               CAST(ROUND(CASE WHEN c.ChuKyThang = 0 THEN c.SoTienNguyenTe ELSE c.SoTienNguyenTe / c.ChuKyThang END
                          * COALESCE(c.TyGia, dbo.fn_TyGia(c.MaTienTe, th.T), 1), 0) AS DECIMAL(18, 0)), c.Id, NULL, NULL
        FROM dbo.DUAN_CHIPHI_DINHKY c JOIN #da d ON d.Id = c.DuAnId
        JOIN th ON th.T >= DATEFROMPARTS(YEAR(c.TuNgay), MONTH(c.TuNgay), 1)
               AND (c.ChuKyThang <> 0 OR th.T = DATEFROMPARTS(YEAR(c.TuNgay), MONTH(c.TuNgay), 1))
               AND (c.DenNgay IS NULL OR th.T <= c.DenNgay)
        WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.IsActived = 1
        OPTION (MAXRECURSION 400);
    END
    CREATE CLUSTERED INDEX IX_cp ON #cp (DuAnId, Ngay);

    /* ---------- DOANH THU / THU ---------- */
    CREATE TABLE #dt (DuAnId UNIQUEIDENTIFIER, Ngay DATE, Loai VARCHAR(4), SoTien DECIMAL(18, 0), NguonId UNIQUEIDENTIFIER NULL, NoiDung NVARCHAR(500) NULL);
    IF @iMucXem >= 1
    BEGIN
        INSERT #dt SELECT x.DuAnId, CAST(COALESCE(x.NgayNghiemThu, x.NgayThucTe) AS DATE), 'NT',
               CAST(ISNULL(x.SoTien, 0) * COALESCE(x.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(x.MaTienTe, h.MaTienTe), COALESCE(x.NgayNghiemThu, x.NgayThucTe)), 1) AS DECIMAL(18, 0)),
               x.Id, x.TenDot
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #da d ON d.Id = x.DuAnId
        LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = x.HopDongId
        WHERE ISNULL(x.IsDeleted, 0) = 0 AND COALESCE(x.NgayNghiemThu, x.NgayThucTe) >= @lk1 AND COALESCE(x.NgayNghiemThu, x.NgayThucTe) < @e;
        -- đợt thu đã thu (có ngày thu thực tế / đã thanh toán) mà chưa có phiếu thu liên kết (KT_HOPDONG_THUTRUOC) → thực thu
        INSERT #dt SELECT x.DuAnId, CAST(COALESCE(x.NgayThucTe, x.NgayNghiemThu, x.NgayDuKien) AS DATE), 'THU',
               CAST(ISNULL(x.SoTien, 0) * COALESCE(x.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(x.MaTienTe, h.MaTienTe), COALESCE(x.NgayThucTe, x.NgayDuKien)), 1) AS DECIMAL(18, 0)),
               x.Id, CONCAT(N'Đợt thu: ', x.TenDot)
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #da d ON d.Id = x.DuAnId
        LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = x.HopDongId
        WHERE ISNULL(x.IsDeleted, 0) = 0 AND (x.NgayThucTe IS NOT NULL OR x.DaThanhToan = 1)
          AND COALESCE(x.NgayThucTe, x.NgayNghiemThu, x.NgayDuKien) >= @lk1 AND COALESCE(x.NgayThucTe, x.NgayNghiemThu, x.NgayDuKien) < @e
          AND NOT EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.DotThanhToanId = x.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.PhieuThuId IS NOT NULL);
        INSERT #dt SELECT t.DuAnId, CAST(COALESCE(t.NgayChungTu, t.NgayTao) AS DATE), 'THU', ISNULL(t.TongThu, 0), t.Id, LEFT(ISNULL(t.NoiDungThu, t.LyDo), 500)
        FROM dbo.TAICHINH_QUANLYTHU t JOIN #da d ON d.Id = t.DuAnId
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND COALESCE(t.NgayChungTu, t.NgayTao) >= @lk1 AND COALESCE(t.NgayChungTu, t.NgayTao) < @e;
    END

    /* ---------- ngân sách (kế hoạch chi phí mới nhất, ưu tiên đã duyệt) · hợp đồng · chờ duyệt · tỷ lệ thưởng ---------- */
    SELECT k.DuAnId, k.Id KeHoachId, CAST(ISNULL(k.TongChiPhiKeHoach, 0) AS DECIMAL(18, 0)) NganSach, CAST(ISNULL(k.ChiPhiThuong, 0) AS DECIMAL(18, 0)) ThuongKeHoach,
           k.TrangThai TrangThaiKeHoach, k.PhienBan
    INTO #ns
    FROM (SELECT k.*, ROW_NUMBER() OVER (PARTITION BY k.DuAnId ORDER BY CASE WHEN k.TrangThai = 2 THEN 0 ELSE 1 END, k.PhienBan DESC, k.NgayKeHoach DESC, k.NgayTao DESC) rn
          FROM dbo.DUAN_KEHOACH_CHIPHI k JOIN #da d ON d.Id = k.DuAnId WHERE ISNULL(k.IsDeleted, 0) = 0) k
    WHERE k.rn = 1;

    SELECT h.DuAnId, CAST(SUM(ISNULL(h.GiaTriHopDong, 0) * COALESCE(h.TyGia, dbo.fn_TyGia(h.MaTienTe, h.NgayKy), 1)) AS DECIMAL(18, 0)) GiaTri, COUNT(*) SoHD
    INTO #hd FROM dbo.DUAN_QUANLYDUAN_HOPDONG h JOIN #da d ON d.Id = h.DuAnId WHERE ISNULL(h.IsDeleted, 0) = 0 GROUP BY h.DuAnId;

    SELECT DuAnId, SUM(SoTien) SoTien, COUNT(*) SoPhieu INTO #cd FROM (
        SELECT x.DuAnId, ISNULL(x.SoTienThanhToan, 0) SoTien FROM dbo.DM_QUANLYDENGHITHANHTOAN x JOIN #da d ON d.Id = x.DuAnId WHERE ISNULL(x.isDeleted, 0) = 0 AND ISNULL(x.IsDuyet, 0) = 0
        UNION ALL
        SELECT u.DuAnId, ISNULL(u.SoTienTamUng, 0) FROM dbo.DM_QUANLYTAMUNG u JOIN #da d ON d.Id = u.DuAnId WHERE ISNULL(u.isDeleted, 0) = 0 AND ISNULL(u.IsDuyet, 0) = 0
    ) z GROUP BY DuAnId;

    /* ---------- tổng hợp theo dự án ---------- */
    SELECT d.Id DuAnId, d.MaDuAn, d.TenDuAn, d.ChuTri, d.NguoiChuTriId, d.TienDo, d.ThoiGianKetThuc, d.BaoHanh_DenNgay,
           CASE WHEN ISNULL(h.GiaTri, 0) > 0 THEN h.GiaTri ELSE d.GiaTriHDDuAn END GiaTriHD, ISNULL(h.SoHD, 0) SoHopDong,
           ns.KeHoachId, ISNULL(ns.NganSach, 0) NganSach, ISNULL(ns.ThuongKeHoach, 0) ThuongKeHoach, ns.TrangThaiKeHoach,
           -- kỳ
           ISNULL(k.NT, 0) NghiemThuKy, ISNULL(k.THU, 0) ThucThuKy,
           ISNULL(k.NC, 0) NhanCongKy, ISNULL(k.CTV, 0) CTVKy, ISNULL(k.DNTT, 0) DeNghiTTKy, ISNULL(k.CTP, 0) CongTacPhiKy, ISNULL(k.CHI, 0) PhieuChiKy, ISNULL(k.DK, 0) DinhKyKy,
           ISNULL(k.NC, 0) + ISNULL(k.CTV, 0) + ISNULL(k.DNTT, 0) + ISNULL(k.CTP, 0) + ISNULL(k.CHI, 0) + ISNULL(k.DK, 0) ChiPhiKy,
           ISNULL(kt.CP, 0) ChiPhiKyTruoc, ISNULL(kt.DT, 0) DoanhThuKyTruoc,
           -- lũy kế
           ISNULL(l.NT, 0) NghiemThuLK, ISNULL(l.THU, 0) ThucThuLK, ISNULL(l.CP, 0) ChiPhiLK,
           ISNULL(cd.SoTien, 0) ChoDuyet, ISNULL(cd.SoPhieu, 0) SoPhieuChoDuyet,
           ISNULL(g.SoGio, 0) SoGioKy,
           COALESCE(qt.TyLe, @tlMd) TyLeThuong, CASE WHEN qt.TyLe IS NULL THEN 0 ELSE 1 END TyLeThuongRieng
    INTO #kq
    FROM #da d
    LEFT JOIN #hd h ON h.DuAnId = d.Id
    LEFT JOIN #ns ns ON ns.DuAnId = d.Id
    LEFT JOIN #cd cd ON cd.DuAnId = d.Id
    OUTER APPLY (SELECT SUM(CASE WHEN c.Nguon = 'NC' THEN c.SoTien END) NC, SUM(CASE WHEN c.Nguon = 'CTV' THEN c.SoTien END) CTV,
                        SUM(CASE WHEN c.Nguon = 'DNTT' THEN c.SoTien END) DNTT, SUM(CASE WHEN c.Nguon = 'CTP' THEN c.SoTien END) CTP,
                        SUM(CASE WHEN c.Nguon = 'CHI' THEN c.SoTien END) CHI, SUM(CASE WHEN c.Nguon = 'DK' THEN c.SoTien END) DK,
                        (SELECT SUM(CASE WHEN r.Loai = 'NT' THEN r.SoTien END) FROM #dt r WHERE r.DuAnId = d.Id AND r.Ngay >= @iTuNgay AND r.Ngay < @e) NT,
                        (SELECT SUM(CASE WHEN r.Loai = 'THU' THEN r.SoTien END) FROM #dt r WHERE r.DuAnId = d.Id AND r.Ngay >= @iTuNgay AND r.Ngay < @e) THU
                 FROM #cp c WHERE c.DuAnId = d.Id AND c.Ngay >= @iTuNgay AND c.Ngay < @e) k
    OUTER APPLY (SELECT (SELECT SUM(c.SoTien) FROM #cp c WHERE c.DuAnId = d.Id AND c.Ngay >= @p1 AND c.Ngay < @p2) CP,
                        (SELECT SUM(r.SoTien) FROM #dt r WHERE r.DuAnId = d.Id AND r.Ngay >= @p1 AND r.Ngay < @p2 AND r.Loai = 'NT') DT) kt
    OUTER APPLY (SELECT (SELECT SUM(c.SoTien) FROM #cp c WHERE c.DuAnId = d.Id AND c.Ngay >= @iLuyKeTu) CP,
                        (SELECT SUM(r.SoTien) FROM #dt r WHERE r.DuAnId = d.Id AND r.Ngay >= @iLuyKeTu AND r.Loai = 'NT') NT,
                        (SELECT SUM(r.SoTien) FROM #dt r WHERE r.DuAnId = d.Id AND r.Ngay >= @iLuyKeTu AND r.Loai = 'THU') THU) l
    OUTER APPLY (SELECT SUM(p.SoGio) SoGio FROM #pb p WHERE p.DuAnId = d.Id AND p.Loai = 'DUAN' AND DATEFROMPARTS(p.Nam, p.Thang, 1) >= DATEFROMPARTS(YEAR(@iTuNgay), MONTH(@iTuNgay), 1) AND DATEFROMPARTS(p.Nam, p.Thang, 1) < @e) g
    OUTER APPLY (SELECT TOP 1 q.TyLeTrichRieng TyLe FROM dbo.DUAN_QUYTHUONG_CAUHINH q WHERE q.DuAnId = d.Id AND ISNULL(q.IsDeleted, 0) = 0 AND q.HieuLucTu <= @iDenNgay AND q.TyLeTrichRieng IS NOT NULL ORDER BY q.HieuLucTu DESC, q.NgayTao DESC) qt;

    -- chỉ giữ dự án có số liệu (hoặc đang xem 1 dự án)
    DELETE FROM #kq WHERE @iDuAnId IS NULL AND GiaTriHD = 0 AND NganSach = 0 AND ChiPhiLK = 0 AND NghiemThuLK = 0 AND ThucThuLK = 0 AND ChoDuyet = 0 AND ChiPhiKyTruoc = 0;

    -- đợt thu quá hạn / đến hạn (cho sức khỏe + nhắc)
    SELECT x.Id, x.DuAnId, x.TenDot, x.SoDot, CAST(ISNULL(x.SoTien, 0) AS DECIMAL(18, 0)) SoTien, CAST(x.NgayDuKien AS DATE) NgayDuKien, DATEDIFF(DAY, x.NgayDuKien, @homNay) TreNgay
    INTO #dot
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #kq k ON k.DuAnId = x.DuAnId
    WHERE ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.DaThanhToan, 0) = 0 AND x.NgayThucTe IS NULL AND x.NgayDuKien IS NOT NULL AND x.NgayDuKien < DATEADD(DAY, 8, @homNay);

    /* chỉ số dẫn xuất (doanh thu ghi nhận = nghiệm thu, chưa có nghiệm thu thì lấy thực thu) */
    SELECT k.*,
           CASE WHEN k.NghiemThuKy > 0 THEN k.NghiemThuKy ELSE k.ThucThuKy END DoanhThuKy,
           CASE WHEN k.NghiemThuLK > 0 THEN k.NghiemThuLK ELSE k.ThucThuLK END DoanhThuLK,
           CASE WHEN k.NghiemThuLK > k.ThucThuLK THEN k.NghiemThuLK - k.ThucThuLK ELSE 0 END PhaiThu,
           CASE WHEN k.NganSach > 0 THEN ROUND(100.0 * k.ChiPhiLK / k.NganSach, 1) END TyLeNganSach,
           CASE WHEN k.TienDo >= 5 AND k.TienDo <= 100 THEN CAST(ROUND(k.ChiPhiLK * 100.0 / k.TienDo, 0) AS DECIMAL(18, 0)) END DuBaoChiPhi,
           (SELECT COUNT(*) FROM #dot o WHERE o.DuAnId = k.DuAnId AND o.TreNgay > 0) SoDotQuaHan,
           (SELECT SUM(o.SoTien) FROM #dot o WHERE o.DuAnId = k.DuAnId AND o.TreNgay > 0) TienDotQuaHan
    INTO #kq2 FROM #kq k;

    SELECT k.*,
           CASE WHEN @iMucXem >= 2 THEN k.DoanhThuKy - k.ChiPhiKy END LoiNhuanKy,
           CASE WHEN @iMucXem >= 2 AND k.DoanhThuKy <> 0 THEN ROUND(100.0 * (k.DoanhThuKy - k.ChiPhiKy) / k.DoanhThuKy, 1) END BienLoiNhuanKy,
           CASE WHEN @iMucXem >= 2 THEN k.DoanhThuLK - k.ChiPhiLK END LoiNhuanLK,
           CASE WHEN @iMucXem >= 2 AND k.DuBaoChiPhi IS NOT NULL AND k.GiaTriHD > 0 THEN k.GiaTriHD - k.DuBaoChiPhi END DuBaoLoiNhuan,
           CASE WHEN @iMucXem >= 2 THEN CAST(ROUND(CASE WHEN k.DoanhThuLK - k.ChiPhiLK > 0 THEN (k.DoanhThuLK - k.ChiPhiLK) * k.TyLeThuong / 100.0 ELSE 0 END, 0) AS DECIMAL(18, 0)) END QuyThuong,
           CASE WHEN k.ChiPhiKyTruoc > 0 THEN ROUND(100.0 * (k.ChiPhiKy - k.ChiPhiKyTruoc) / k.ChiPhiKyTruoc, 1) END TangChiPhi
    INTO #kq3 FROM #kq2 k;

    /* đèn sức khỏe: Đỏ / Vàng / Xanh + lý do */
    SELECT k.*,
           CASE WHEN (@iMucXem >= 2 AND k.DoanhThuLK > 0 AND k.LoiNhuanLK < 0) OR k.TyLeNganSach >= 100 OR (@iMucXem >= 2 AND k.DuBaoLoiNhuan < 0) OR k.SoDotQuaHan > 0 THEN 'DO'
                WHEN k.TyLeNganSach >= 80 OR (k.ChiPhiLK > 0 AND k.DoanhThuLK = 0) OR k.ChoDuyet > 0 OR (k.ThoiGianKetThuc < @homNay AND k.TienDo < 100 AND k.ChiPhiKy > 0) THEN 'VANG'
                ELSE 'XANH' END SucKhoe,
           STUFF(CONCAT(
                CASE WHEN @iMucXem >= 2 AND k.DoanhThuLK > 0 AND k.LoiNhuanLK < 0 THEN N' · Đang lỗ' END,
                CASE WHEN k.TyLeNganSach >= 100 THEN CONCAT(N' · Vượt ngân sách (', FORMAT(k.TyLeNganSach, 'N0'), N'%)') WHEN k.TyLeNganSach >= 80 THEN CONCAT(N' · Đã dùng ', FORMAT(k.TyLeNganSach, 'N0'), N'% ngân sách') END,
                CASE WHEN @iMucXem >= 2 AND k.DuBaoLoiNhuan < 0 THEN N' · Dự báo lỗ khi hoàn thành' END,
                CASE WHEN k.SoDotQuaHan > 0 THEN CONCAT(N' · ', k.SoDotQuaHan, N' đợt thu quá hạn') END,
                CASE WHEN k.ChiPhiLK > 0 AND k.DoanhThuLK = 0 THEN N' · Có chi, chưa có doanh thu' END,
                CASE WHEN k.ChoDuyet > 0 THEN CONCAT(N' · ', k.SoPhieuChoDuyet, N' phiếu chờ duyệt') END,
                CASE WHEN k.ThoiGianKetThuc < @homNay AND k.TienDo < 100 AND k.ChiPhiKy > 0 THEN N' · Quá hạn kết thúc' END), 1, 3, N'') LyDo
    INTO #kq4 FROM #kq3 k;

    /* ===== 1. TỔNG ===== */
    SELECT COUNT(*) SoDuAn,
           SUM(CASE WHEN SucKhoe = 'DO' THEN 1 ELSE 0 END) SoDo, SUM(CASE WHEN SucKhoe = 'VANG' THEN 1 ELSE 0 END) SoVang, SUM(CASE WHEN SucKhoe = 'XANH' THEN 1 ELSE 0 END) SoXanh,
           SUM(GiaTriHD) GiaTriHD, SUM(NganSach) NganSach, SUM(DoanhThuKy) DoanhThuKy, SUM(ThucThuKy) ThucThuKy,
           SUM(NhanCongKy) NhanCongKy, SUM(CTVKy) CTVKy, SUM(DeNghiTTKy) DeNghiTTKy, SUM(CongTacPhiKy) CongTacPhiKy, SUM(PhieuChiKy) PhieuChiKy, SUM(DinhKyKy) DinhKyKy,
           SUM(ChiPhiKy) ChiPhiKy, SUM(ChiPhiKyTruoc) ChiPhiKyTruoc, SUM(DoanhThuKyTruoc) DoanhThuKyTruoc,
           SUM(LoiNhuanKy) LoiNhuanKy, CASE WHEN SUM(DoanhThuKy) <> 0 AND @iMucXem >= 2 THEN ROUND(100.0 * SUM(LoiNhuanKy) / SUM(DoanhThuKy), 1) END BienLoiNhuanKy,
           SUM(DoanhThuLK) DoanhThuLK, SUM(ThucThuLK) ThucThuLK, SUM(ChiPhiLK) ChiPhiLK, SUM(LoiNhuanLK) LoiNhuanLK, SUM(PhaiThu) PhaiThu,
           SUM(ChoDuyet) ChoDuyet, SUM(SoPhieuChoDuyet) SoPhieuChoDuyet, SUM(QuyThuong) QuyThuong, SUM(ThuongKeHoach) ThuongKeHoach, SUM(SoGioKy) SoGioKy,
           CASE WHEN SUM(SoGioKy) > 0 AND @iMucXem >= 2 THEN ROUND(SUM(NhanCongKy) / SUM(SoGioKy), 0) END ChiPhiMoiGio,
           @iMucXem MucXem, @tlMd TyLeThuongMacDinh, @iTuNgay TuNgay, @iDenNgay DenNgay, @p1 KyTruocTu, DATEADD(DAY, -1, @p2) KyTruocDen, @iLuyKeTu LuyKeTu
    FROM #kq4;

    /* ===== 2. DỰ ÁN ===== */
    SELECT * FROM #kq4
    ORDER BY CASE SucKhoe WHEN 'DO' THEN 0 WHEN 'VANG' THEN 1 ELSE 2 END, ChiPhiKy DESC, ChiPhiLK DESC;

    /* ===== 3. THÁNG (dòng tiền trong kỳ) ===== */
    ;WITH th AS (SELECT DATEFROMPARTS(YEAR(@iTuNgay), MONTH(@iTuNgay), 1) T UNION ALL SELECT DATEADD(MONTH, 1, T) FROM th WHERE DATEADD(MONTH, 1, T) < @e)
    SELECT YEAR(th.T) Nam, MONTH(th.T) Thang,
           ISNULL((SELECT SUM(r.SoTien) FROM #dt r JOIN #kq4 k ON k.DuAnId = r.DuAnId WHERE r.Loai = 'NT' AND r.Ngay >= th.T AND r.Ngay < DATEADD(MONTH, 1, th.T) AND r.Ngay >= @iTuNgay AND r.Ngay < @e), 0) NghiemThu,
           ISNULL((SELECT SUM(r.SoTien) FROM #dt r JOIN #kq4 k ON k.DuAnId = r.DuAnId WHERE r.Loai = 'THU' AND r.Ngay >= th.T AND r.Ngay < DATEADD(MONTH, 1, th.T) AND r.Ngay >= @iTuNgay AND r.Ngay < @e), 0) ThucThu,
           ISNULL(SUM(CASE WHEN c.Nguon = 'NC' THEN c.SoTien END), 0) NhanCong, ISNULL(SUM(CASE WHEN c.Nguon = 'CTV' THEN c.SoTien END), 0) CTV,
           ISNULL(SUM(CASE WHEN c.Nguon = 'DNTT' THEN c.SoTien END), 0) DeNghiTT, ISNULL(SUM(CASE WHEN c.Nguon = 'CTP' THEN c.SoTien END), 0) CongTacPhi,
           ISNULL(SUM(CASE WHEN c.Nguon = 'CHI' THEN c.SoTien END), 0) PhieuChi, ISNULL(SUM(CASE WHEN c.Nguon = 'DK' THEN c.SoTien END), 0) DinhKy,
           ISNULL(SUM(c.SoTien), 0) ChiPhi
    FROM th
    LEFT JOIN (SELECT c.* FROM #cp c JOIN #kq4 k ON k.DuAnId = c.DuAnId) c ON c.Ngay >= th.T AND c.Ngay < DATEADD(MONTH, 1, th.T) AND c.Ngay >= @iTuNgay AND c.Ngay < @e
    GROUP BY th.T ORDER BY th.T
    OPTION (MAXRECURSION 400);

    /* ===== 4. NHẮC VIỆC / CẢNH BÁO ===== */
    CREATE TABLE #nhac (Loai VARCHAR(30), MucDo VARCHAR(6), DuAnId UNIQUEIDENTIFIER NULL, MaDuAn NVARCHAR(255) NULL, TenDuAn NVARCHAR(MAX) NULL,
                        TieuDe NVARCHAR(300), NoiDung NVARCHAR(1000), SoTien DECIMAL(18, 0) NULL, Han DATE NULL, SoNgay INT NULL,
                        NguonId UNIQUEIDENTIFIER NULL, Url NVARCHAR(300) NULL);
    IF @iMucXem >= 1
    BEGIN
        -- đề nghị thanh toán chờ duyệt
        INSERT #nhac SELECT 'DNTT_CHODUYET', CASE WHEN DATEDIFF(DAY, COALESCE(x.NgayDeNghi, x.NgayTao), @homNay) > 7 THEN 'DO' WHEN DATEDIFF(DAY, COALESCE(x.NgayDeNghi, x.NgayTao), @homNay) > 3 THEN 'CAM' ELSE 'XANH' END,
               x.DuAnId, d.MaDuAn, d.TenDuAn, CONCAT(N'Đề nghị thanh toán chờ duyệt · ', ISNULL(x.NguoiDeNghi, N'')),
               CONCAT(LEFT(ISNULL(x.LyDo, x.GhiChu), 200), N' — chờ ', DATEDIFF(DAY, COALESCE(x.NgayDeNghi, x.NgayTao), @homNay), N' ngày (bước ', ISNULL(x.Level, 1), N')'),
               ISNULL(x.SoTienThanhToan, 0), CAST(COALESCE(x.NgayDeNghi, x.NgayTao) AS DATE), DATEDIFF(DAY, COALESCE(x.NgayDeNghi, x.NgayTao), @homNay), x.Id, '/QuanLyDeNghiThanhToan/Index'
        FROM dbo.DM_QUANLYDENGHITHANHTOAN x JOIN #da d ON d.Id = x.DuAnId WHERE ISNULL(x.isDeleted, 0) = 0 AND ISNULL(x.IsDuyet, 0) = 0;
        -- tạm ứng chờ duyệt
        INSERT #nhac SELECT 'TU_CHODUYET', CASE WHEN DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay) > 7 THEN 'DO' WHEN DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay) > 3 THEN 'CAM' ELSE 'XANH' END,
               u.DuAnId, d.MaDuAn, d.TenDuAn, CONCAT(N'Tạm ứng chờ duyệt · ', ISNULL(u.NguoiYeuCau, N'')),
               CONCAT(LEFT(u.LyDo, 200), N' — chờ ', DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay), N' ngày'),
               ISNULL(u.SoTienTamUng, 0), CAST(COALESCE(u.NgayTamUng, u.NgayTao) AS DATE), DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay), u.Id, '/QuanLyTamUng/Index'
        FROM dbo.DM_QUANLYTAMUNG u JOIN #da d ON d.Id = u.DuAnId WHERE ISNULL(u.isDeleted, 0) = 0 AND ISNULL(u.IsDuyet, 0) = 0;
        -- đã duyệt, chưa chi
        INSERT #nhac SELECT 'DNTT_CHUACHI', 'CAM', x.DuAnId, d.MaDuAn, d.TenDuAn, CONCAT(N'Đã duyệt, chưa chi · ', ISNULL(x.NguoiDeNghi, N'')),
               LEFT(ISNULL(x.LyDo, x.GhiChu), 300), ISNULL(x.SoTienThanhToan, 0), CAST(COALESCE(x.NgayDeNghi, x.NgayTao) AS DATE),
               DATEDIFF(DAY, COALESCE(x.NgayDeNghi, x.NgayTao), @homNay), x.Id, '/QuanLyDeNghiThanhToan/Index'
        FROM dbo.DM_QUANLYDENGHITHANHTOAN x JOIN #da d ON d.Id = x.DuAnId WHERE ISNULL(x.isDeleted, 0) = 0 AND x.IsDuyet = 1 AND ISNULL(x.TrangThaiChiId, 0) <> 1;
        -- tạm ứng đã chi > 30 ngày chưa quyết toán
        INSERT #nhac SELECT 'TU_CHUAQT', CASE WHEN DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay) > 60 THEN 'DO' ELSE 'CAM' END,
               u.DuAnId, d.MaDuAn, d.TenDuAn, CONCAT(N'Tạm ứng chưa quyết toán · ', ISNULL(u.NguoiYeuCau, N'')),
               CONCAT(LEFT(u.LyDo, 200), N' — đã ', DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay), N' ngày'),
               ISNULL(u.SoTienTamUng, 0), CAST(COALESCE(u.NgayTamUng, u.NgayTao) AS DATE), DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay), u.Id, '/QuanLyThanhToanTamUng/Index'
        FROM dbo.DM_QUANLYTAMUNG u JOIN #da d ON d.Id = u.DuAnId
        WHERE ISNULL(u.isDeleted, 0) = 0 AND u.IsDuyet = 1 AND u.TrangThaiChiId = 1 AND ISNULL(u.IsTamUngLuong, 0) = 0
          AND DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay) > 30
          AND NOT EXISTS (SELECT 1 FROM dbo.DM_QUANLYTHANHTOANTAMUNG t WHERE t.TamUngId = u.Id AND ISNULL(t.isDeleted, 0) = 0);
        -- đợt thu hợp đồng quá hạn / đến hạn trong 7 ngày
        INSERT #nhac SELECT 'DOT_THU', CASE WHEN o.TreNgay > 0 THEN 'DO' ELSE 'CAM' END, o.DuAnId, k.MaDuAn, k.TenDuAn,
               CASE WHEN o.TreNgay > 0 THEN CONCAT(N'Đợt thu quá hạn ', o.TreNgay, N' ngày') ELSE CONCAT(N'Đợt thu đến hạn ', FORMAT(o.NgayDuKien, 'dd/MM')) END,
               CONCAT(N'Đợt ', ISNULL(CAST(o.SoDot AS NVARCHAR(10)), N''), N' ', ISNULL(o.TenDot, N''), N' — chưa thu'), o.SoTien, o.NgayDuKien, o.TreNgay, o.Id, '/DashBoardTaiChinh/Index#dieu-hanh'
        FROM #dot o JOIN #kq4 k ON k.DuAnId = o.DuAnId;
        -- dự án: vượt / sát ngân sách
        INSERT #nhac SELECT 'VUOT_NS', CASE WHEN k.TyLeNganSach >= 100 THEN 'DO' ELSE 'CAM' END, k.DuAnId, k.MaDuAn, k.TenDuAn,
               CASE WHEN k.TyLeNganSach >= 100 THEN N'Vượt ngân sách' ELSE N'Sắp hết ngân sách' END,
               CONCAT(N'Đã chi ', FORMAT(k.ChiPhiLK, 'N0'), N' / ngân sách ', FORMAT(k.NganSach, 'N0'), N' (', FORMAT(k.TyLeNganSach, 'N0'), N'%)'),
               k.ChiPhiLK - k.NganSach, NULL, NULL, k.KeHoachId, '/KeHoachChiPhi/Index'
        FROM #kq4 k WHERE k.TyLeNganSach >= 80;
        -- dự án lỗ / dự báo lỗ (mức 2)
        INSERT #nhac SELECT 'LO', 'DO', k.DuAnId, k.MaDuAn, k.TenDuAn,
               CASE WHEN k.DoanhThuLK > 0 AND k.LoiNhuanLK < 0 THEN N'Dự án đang lỗ' ELSE N'Dự báo lỗ khi hoàn thành' END,
               CASE WHEN k.DoanhThuLK > 0 AND k.LoiNhuanLK < 0 THEN CONCAT(N'Doanh thu ', FORMAT(k.DoanhThuLK, 'N0'), N' · chi phí ', FORMAT(k.ChiPhiLK, 'N0'))
                    ELSE CONCAT(N'Tiến độ ', FORMAT(k.TienDo, 'N0'), N'% đã chi ', FORMAT(k.ChiPhiLK, 'N0'), N' → ước ', FORMAT(k.DuBaoChiPhi, 'N0'), N' trên HĐ ', FORMAT(k.GiaTriHD, 'N0')) END,
               CASE WHEN k.DoanhThuLK > 0 AND k.LoiNhuanLK < 0 THEN k.LoiNhuanLK ELSE k.DuBaoLoiNhuan END, NULL, NULL, NULL, '/DashBoardTaiChinh/Index#dieu-hanh'
        FROM #kq4 k WHERE @iMucXem >= 2 AND ((k.DoanhThuLK > 0 AND k.LoiNhuanLK < 0) OR k.DuBaoLoiNhuan < 0);
        -- có chi nhưng chưa có thu (nhắc thu tiền)
        INSERT #nhac SELECT 'CHI_CHUA_THU', 'CAM', k.DuAnId, k.MaDuAn, k.TenDuAn, N'Đã chi nhưng chưa có doanh thu / thu',
               CONCAT(N'Đã chi ', FORMAT(k.ChiPhiLK, 'N0'), CASE WHEN k.GiaTriHD > 0 THEN CONCAT(N' · HĐ ', FORMAT(k.GiaTriHD, 'N0')) ELSE N' · chưa có giá trị HĐ' END, N' — lập đợt thu / nghiệm thu'),
               k.ChiPhiLK, NULL, NULL, NULL, '/DashBoardTaiChinh/Index#dieu-hanh'
        FROM #kq4 k WHERE k.ChiPhiKy > 0 AND k.DoanhThuLK = 0;   -- chỉ dự án có chi trong kỳ (đang chạy)
        -- hợp đồng / dự án sắp hết hạn hoặc quá hạn kết thúc
        INSERT #nhac SELECT 'DA_HETHAN', CASE WHEN k.ThoiGianKetThuc < @homNay THEN 'DO' ELSE 'CAM' END, k.DuAnId, k.MaDuAn, k.TenDuAn,
               CASE WHEN k.ThoiGianKetThuc < @homNay THEN CONCAT(N'Quá hạn kết thúc ', DATEDIFF(DAY, k.ThoiGianKetThuc, @homNay), N' ngày') ELSE CONCAT(N'Sắp hết hạn ', FORMAT(k.ThoiGianKetThuc, 'dd/MM/yyyy')) END,
               CONCAT(N'Tiến độ ', FORMAT(k.TienDo, 'N0'), N'% — gia hạn hoặc nghiệm thu, thanh lý'), NULL, CAST(k.ThoiGianKetThuc AS DATE),
               DATEDIFF(DAY, k.ThoiGianKetThuc, @homNay), NULL, '/QuanLyDuAn/Index'
        FROM #kq4 k WHERE k.TienDo < 100 AND k.ThoiGianKetThuc IS NOT NULL AND k.ThoiGianKetThuc < DATEADD(DAY, 31, @homNay) AND k.ThoiGianKetThuc > DATEADD(DAY, -365, @homNay)
          AND (k.ChiPhiKy > 0 OR k.ChoDuyet > 0);   -- chỉ dự án còn phát sinh
        -- bảo hành sắp hết
        INSERT #nhac SELECT 'DA_BAOHANH', 'XANH', k.DuAnId, k.MaDuAn, k.TenDuAn, CONCAT(N'Bảo hành hết hạn ', FORMAT(k.BaoHanh_DenNgay, 'dd/MM/yyyy')),
               N'Rà soát thu hồi bảo lãnh bảo hành / thanh lý hợp đồng', NULL, CAST(k.BaoHanh_DenNgay AS DATE), DATEDIFF(DAY, k.BaoHanh_DenNgay, @homNay), NULL, '/QuanLyDuAn/Index'
        FROM #kq4 k WHERE k.BaoHanh_DenNgay BETWEEN @homNay AND DATEADD(DAY, 30, @homNay);
    END
    SELECT n.*, CONCAT(n.Loai, '|', ISNULL(CAST(n.NguonId AS VARCHAR(36)), CAST(n.DuAnId AS VARCHAR(36)))) Khoa,
           -- đã gửi nhắc hôm nay chưa (chống gửi trùng)
           CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC t WHERE t.LoaiNhac = 'TAICHINH' AND t.NgayTao >= @homNay
                                  AND JSON_VALUE(t.NoiDung, '$.Khoa') = CONCAT('DH|', n.Loai, '|', ISNULL(CAST(n.NguonId AS VARCHAR(36)), CAST(n.DuAnId AS VARCHAR(36))))) THEN 1 ELSE 0 END AS BIT) DaGuiHomNay,
           (SELECT STRING_AGG(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N', ') FROM dbo.fn_DUAN_DH_NguoiNhan(n.Loai, n.NguonId, n.DuAnId) f JOIN dbo.TAIKHOAN t ON t.Id = f.UserId) NguoiNhan
    FROM #nhac n
    ORDER BY CASE n.MucDo WHEN 'DO' THEN 0 WHEN 'CAM' THEN 1 ELSE 2 END, ABS(ISNULL(n.SoTien, 0)) DESC;

    /* ===== 5. KHOẢN THU/CHI trong kỳ (1 dự án) ===== */
    IF @iDuAnId IS NOT NULL
        SELECT TOP 2000 x.* FROM (
            SELECT c.Ngay, c.Nguon, CAST(-c.SoTien AS DECIMAL(18, 0)) SoTien, c.NguonId, c.NoiDung, c.TrangThai FROM #cp c WHERE c.DuAnId = @iDuAnId AND c.Ngay >= @iTuNgay AND c.Ngay < @e
            UNION ALL
            SELECT r.Ngay, r.Loai, r.SoTien, r.NguonId, r.NoiDung, NULL FROM #dt r WHERE r.DuAnId = @iDuAnId AND r.Ngay >= @iTuNgay AND r.Ngay < @e
        ) x ORDER BY x.Ngay DESC;
    ELSE SELECT TOP 0 CAST(NULL AS DATE) Ngay, CAST(NULL AS VARCHAR(10)) Nguon, CAST(NULL AS DECIMAL(18, 0)) SoTien, CAST(NULL AS UNIQUEIDENTIFIER) NguonId, CAST(NULL AS NVARCHAR(500)) NoiDung, CAST(NULL AS NVARCHAR(100)) TrangThai;

    /* ===== 6. NHÂN CÔNG theo người trong kỳ (1 dự án, mức 2) ===== */
    IF @iDuAnId IS NOT NULL AND @iMucXem >= 2
        SELECT COALESCE(n.HoTen, m.HoTen, p.HoTen) HoTen, SUM(ISNULL(p.SoGio, 0)) SoGio, SUM(ISNULL(p.ChiPhiPhanBo, 0)) ChiPhi,
               CASE WHEN SUM(ISNULL(p.SoGio, 0)) > 0 THEN ROUND(SUM(ISNULL(p.ChiPhiPhanBo, 0)) / SUM(p.SoGio), 0) END DonGiaGio
        FROM #pb p
        LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = p.NhanSuId
        LEFT JOIN dbo.fn_DUAN_TaiKhoanNhanSu() m ON m.TaiKhoanId = p.TaiKhoanId AND p.NhanSuId IS NULL
        WHERE p.Loai = 'DUAN' AND p.DuAnId = @iDuAnId AND DATEFROMPARTS(p.Nam, p.Thang, 1) >= DATEFROMPARTS(YEAR(@iTuNgay), MONTH(@iTuNgay), 1) AND DATEFROMPARTS(p.Nam, p.Thang, 1) < @e
        GROUP BY COALESCE(n.HoTen, m.HoTen, p.HoTen)
        ORDER BY ChiPhi DESC;
    ELSE SELECT TOP 0 CAST(NULL AS NVARCHAR(255)) HoTen, CAST(NULL AS FLOAT) SoGio, CAST(NULL AS DECIMAL(18, 0)) ChiPhi, CAST(NULL AS DECIMAL(18, 0)) DonGiaGio;

    /* ===== 7. ĐỢT THU theo hợp đồng (1 dự án) ===== */
    IF @iDuAnId IS NOT NULL AND @iMucXem >= 1
        SELECT x.Id, x.HopDongId, h.SoHopDong, x.SoDot, x.TenDot, x.MocDieuKien, CAST(ISNULL(x.SoTien, 0) AS DECIMAL(18, 0)) SoTien, x.TyLePhanTram,
               CAST(x.NgayDuKien AS DATE) NgayDuKien, x.NgayNghiemThu, CAST(x.NgayThucTe AS DATE) NgayThucTe, x.DaThanhToan, x.SoHoaDon, x.NgayXuatHoaDon, x.GhiChu,
               CASE WHEN ISNULL(x.DaThanhToan, 0) = 1 OR x.NgayThucTe IS NOT NULL THEN N'Đã thu' WHEN x.NgayDuKien < @homNay THEN N'Quá hạn' WHEN x.NgayNghiemThu IS NOT NULL THEN N'Đã nghiệm thu' ELSE N'Chưa đến hạn' END TrangThai
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = x.HopDongId
        WHERE x.DuAnId = @iDuAnId AND ISNULL(x.IsDeleted, 0) = 0
        ORDER BY ISNULL(x.SoDot, 999), x.NgayDuKien;
    ELSE SELECT TOP 0 CAST(NULL AS UNIQUEIDENTIFIER) Id;

    /* ===== 8. CÔNG NỢ (03/12/2026): phải thu khách hàng · phải trả · tạm ứng chưa hoàn ứng — tuổi nợ theo hạn ===== */
    IF @iMucXem >= 1
    BEGIN
        SELECT z.*, CASE WHEN z.Han IS NULL OR z.Han >= @homNay THEN 'CHUADEN' WHEN DATEDIFF(DAY, z.Han, @homNay) <= 30 THEN 'D30'
                         WHEN DATEDIFF(DAY, z.Han, @homNay) <= 60 THEN 'D60' WHEN DATEDIFF(DAY, z.Han, @homNay) <= 90 THEN 'D90' ELSE 'TREN90' END TuoiNo,
               CASE WHEN z.Han < @homNay THEN DATEDIFF(DAY, z.Han, @homNay) END SoNgayQuaHan,
               CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC t WHERE t.LoaiNhac = 'TAICHINH' AND t.NgayTao >= @homNay
                                      AND JSON_VALUE(t.NoiDung, '$.Khoa') = CONCAT('DH|', z.LoaiNhac, '|', CAST(z.NguonId AS VARCHAR(36)))) THEN 1 ELSE 0 END AS BIT) DaGuiHomNay
        FROM (
            -- phải thu: đợt thu hợp đồng chưa thu (đã nghiệm thu = đến hạn đòi tiền)
            SELECT 'PHAITHU' Nhom, 'DOT_THU' LoaiNhac, x.DuAnId, d.MaDuAn, d.TenDuAn, ISNULL(cdt.TenToChuc, da.ChuDauTu) DoiTuong,
                   CONCAT(N'Đợt ', x.SoDot, N' · ', ISNULL(x.TenDot, N''), CASE WHEN x.NgayNghiemThu IS NOT NULL THEN N' · đã nghiệm thu' END) NoiDung,
                   CAST(ISNULL(x.SoTien, 0) AS DECIMAL(18, 0)) SoTien, CAST(COALESCE(x.NgayDuKien, x.NgayNghiemThu) AS DATE) Han, x.Id NguonId, '/DashBoardTaiChinh/Index#dieu-hanh' Url,
                   CASE WHEN x.NgayNghiemThu IS NOT NULL THEN N'Đã nghiệm thu, chưa thu' ELSE N'Chưa nghiệm thu' END TrangThai
            FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #da d ON d.Id = x.DuAnId
            JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = x.DuAnId LEFT JOIN dbo.DM_CHUDAUTU cdt ON cdt.Id = da.ChuDauTuId
            WHERE ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.DaThanhToan, 0) = 0 AND x.NgayThucTe IS NULL AND ISNULL(x.SoTien, 0) > 0
            UNION ALL
            -- phải trả: đề nghị thanh toán đã duyệt chưa chi + đang chờ duyệt (cam kết chi)
            SELECT 'PHAITRA', CASE WHEN x.IsDuyet = 1 THEN 'DNTT_CHUACHI' ELSE 'DNTT_CHODUYET' END, x.DuAnId, d.MaDuAn, d.TenDuAn,
                   CONCAT(ISNULL(x.NguoiDeNghi, N''), CASE WHEN x.BoPhan IS NOT NULL THEN CONCAT(N' · ', x.BoPhan) END), LEFT(ISNULL(x.LyDo, x.GhiChu), 300),
                   CAST(ISNULL(x.SoTienThanhToan, 0) AS DECIMAL(18, 0)), CAST(COALESCE(x.NgayDeNghi, x.NgayTao) AS DATE), x.Id, '/QuanLyDeNghiThanhToan/Index',
                   CASE WHEN x.IsDuyet = 1 THEN N'Đã duyệt, chưa chi' ELSE N'Chờ duyệt' END
            FROM dbo.DM_QUANLYDENGHITHANHTOAN x JOIN #da d ON d.Id = x.DuAnId
            WHERE ISNULL(x.isDeleted, 0) = 0 AND (ISNULL(x.IsDuyet, 0) = 0 OR ISNULL(x.TrangThaiChiId, 0) <> 1)
            UNION ALL
            -- tạm ứng đã chi, chưa hoàn ứng hết (nhân viên còn nợ công ty) — hạn hoàn ứng 30 ngày
            SELECT 'TAMUNG', 'TU_CHUAQT', u.DuAnId, d.MaDuAn, d.TenDuAn, u.NguoiYeuCau, LEFT(u.LyDo, 300),
                   CAST(ISNULL(u.SoTienTamUng, 0) - ISNULL(qt.SoQT, 0) AS DECIMAL(18, 0)), CAST(DATEADD(DAY, 30, COALESCE(u.NgayTamUng, u.NgayTao)) AS DATE), u.Id, '/QuanLyThanhToanTamUng/Index',
                   CASE WHEN qt.SoQT IS NULL THEN N'Chưa quyết toán' ELSE N'Quyết toán một phần' END
            FROM dbo.DM_QUANLYTAMUNG u JOIN #da d ON d.Id = u.DuAnId
            OUTER APPLY (SELECT SUM(ISNULL(t.SoTienThanhToanTamUngDeNghi, 0)) SoQT FROM dbo.DM_QUANLYTHANHTOANTAMUNG t WHERE t.TamUngId = u.Id AND ISNULL(t.isDeleted, 0) = 0 AND t.IsDuyet = 1) qt
            WHERE ISNULL(u.isDeleted, 0) = 0 AND u.IsDuyet = 1 AND u.TrangThaiChiId = 1 AND ISNULL(u.IsTamUngLuong, 0) = 0
              AND ISNULL(u.SoTienTamUng, 0) - ISNULL(qt.SoQT, 0) > 0
        ) z
        ORDER BY z.Nhom, CASE WHEN z.Han IS NULL THEN 1 ELSE 0 END, z.Han;
    END
    ELSE SELECT TOP 0 CAST(NULL AS VARCHAR(10)) Nhom;

    DROP TABLE #pb;
END
GO
