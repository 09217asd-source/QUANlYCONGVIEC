/* =====================================================================================
   06/12/2026 — TẠM ỨNG CÔNG TÁC TRONG KẾ HOẠCH CHI PHÍ (chủ dự án: «Phần chi tạm ứng cũng đưa vào kế hoạch» ·
   «Phần thu hồi tạm ứng thì trừ ra, cũng thống kê trong kế hoạch»)
   1) fn_DUAN_ChiPhiThucTe nhánh CONGTAC: phiếu đã quyết toán (DM_QUANLYTHANHTOANTAMUNG duyệt) → chi phí = tạm ứng + đề nghị chi thêm − thừa
      (thu hồi) — khớp SoTienThanhToanTamUng 13/13 phiếu PROD. Trước đây chỉ lấy phần «đề nghị chi thêm» (vd tạm ứng 4,45tr thu hồi 166k → tính 0đ).
      Không trùng phiếu chi (đã kiểm 0 phiếu chi gắn quyết toán / tạm ứng). Sao lưu: _saoluu_fn_DUAN_ChiPhiThucTe_truoc_tamung_06-12.sql.
   2) dbo.sp_DUAN_KHCP_TamUng @iLenh, @iDuAnId, @iNguoi, @iTaiKhoanId, @iChiDuAnDuocPhanCong
        'THONGKE' — phiếu tạm ứng của dự án (tạm ứng / đã chi / quyết toán / chi thêm / thu hồi / chi phí thuần) + tổng + Id dòng kế hoạch «Tạm ứng công tác».
        'TUTHEM'  — dự án có tạm ứng đã chi + có kế hoạch mà kế hoạch mới nhất chưa có dòng «Tạm ứng công tác…» → thêm dòng 0đ
                    (nhóm «Chi phí công tác phí và lưu trú»), không đổi tổng / trạng thái kế hoạch. Không trả result set.
      BE: route khcp-tam-ung (XEM) + chạy TUTHEM mỗi 30' trong ChuaChiScheduler.
   Idempotent / CREATE OR ALTER.
   Đã chạy: DEV 06/12/2026 (thử THONGKE + TUTHEM trong giao dịch huỷ; chạy lại không thêm trùng) · PROD 06/12/2026 (chủ dự án «Chạy PROD»; md5 khớp DEV: fn B6FA807C…, SP E1913941…; TUTHEM thêm 2 dòng 0đ: IB2600446273, SVH_DT_GD02; tổng CONGTAC PROD 243.563.307đ)
   Gỡ: chạy tệp sao lưu fn; DROP PROCEDURE dbo.sp_DUAN_KHCP_TamUng;
   Phục hồi dòng tự thêm: UPDATE dbo.DUAN_KEHOACH_CHIPHI_CHITIET SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = 'phuc-hoi:khcp-tamung'
                          WHERE NguoiTao IN ('tu-dong:tamung', 'claude:khcp-tamung-0612') AND NoiDungChi LIKE N'Tạm ứng công tác%' AND IsDeleted = 0;
   ===================================================================================== */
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
               -- 06/12/2026: đã quyết toán → chi thật = tạm ứng + đề nghị chi thêm − thừa (thu hồi) (= SoTienThanhToanTamUng); trước đây lấy nhầm chỉ phần đề nghị chi thêm
               CAST(CASE WHEN qt.SoQT IS NOT NULL THEN ISNULL(u.SoTienTamUng, 0) + qt.SoQT - qt.ThuHoi ELSE ISNULL(u.SoTienTamUng, 0) END AS DECIMAL(18, 0)),
               LEFT(ISNULL(u.LyDo, u.GhiChu), 500),
               CASE WHEN qt.SoQT IS NOT NULL THEN N'Đã quyết toán' + CASE WHEN qt.ThuHoi > 0 THEN N' · thu hồi ' + FORMAT(qt.ThuHoi, 'N0', 'vi-VN') ELSE N'' END ELSE N'Tạm ứng · chưa quyết toán' END,
               '/QuanLyTamUng/Index', 0, 1
        FROM dbo.DM_QUANLYTAMUNG u
        OUTER APPLY (SELECT SUM(ISNULL(t.SoTienThanhToanTamUngDeNghi, 0)) SoQT, SUM(ISNULL(t.SoTienThanhToanTamUngThua, 0)) ThuHoi
                     FROM dbo.DM_QUANLYTHANHTOANTAMUNG t WHERE t.TamUngId = u.Id AND ISNULL(t.isDeleted, 0) = 0 AND t.IsDuyet = 1) qt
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
                    WHEN q.ChiThem IS NOT NULL THEN N'Đã quyết toán' WHEN q.ChoDuyet > 0 THEN N'Quyết toán chờ duyệt' ELSE N'Chưa quyết toán' END AS TrangThai,
               CASE WHEN q.ChiThem IS NOT NULL THEN 1 ELSE 0 END AS DaQuyetToan,
               ISNULL(q.ChiThem, 0) AS ChiThem, ISNULL(q.ThuHoi, 0) AS ThuHoi,
               CASE WHEN t.IsDuyet = 1 AND t.TrangThaiChiId = 1
                    THEN ISNULL(t.SoTienTamUng, 0) + ISNULL(q.ChiThem, 0) - ISNULL(q.ThuHoi, 0) ELSE 0 END AS ChiPhi,
               CASE WHEN EXISTS (SELECT 1 FROM dbo.TAICHINH_QUANLYCHI c WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.ChungTuId = t.Id) THEN 1 ELSE 0 END AS CoPhieuChi
        INTO #p
        FROM dbo.DM_QUANLYTAMUNG t
        OUTER APPLY (SELECT SUM(CASE WHEN x.IsDuyet = 1 THEN ISNULL(x.SoTienThanhToanTamUngDeNghi, 0) END) ChiThem,
                            SUM(CASE WHEN x.IsDuyet = 1 THEN ISNULL(x.SoTienThanhToanTamUngThua, 0) END) ThuHoi,
                            SUM(CASE WHEN ISNULL(x.IsDuyet, 0) = 0 THEN 1 ELSE 0 END) ChoDuyet
                     FROM dbo.DM_QUANLYTHANHTOANTAMUNG x WHERE x.TamUngId = t.Id AND ISNULL(x.isDeleted, 0) = 0) q
        WHERE t.DuAnId = @iDuAnId AND ISNULL(t.isDeleted, 0) = 0 AND ISNULL(t.IsTamUngLuong, 0) = 0;

        SELECT * FROM #p ORDER BY Ngay DESC;
        SELECT COUNT(*) SoPhieu,
               SUM(CASE WHEN DaChi = 1 THEN TamUng ELSE 0 END) DaTamUng,
               SUM(CASE WHEN DaChi = 1 THEN ChiThem ELSE 0 END) ChiThem,
               SUM(CASE WHEN DaChi = 1 THEN ThuHoi ELSE 0 END) ThuHoi,
               SUM(ChiPhi) ChiPhi,
               SUM(CASE WHEN DaChi = 1 AND DaQuyetToan = 0 THEN TamUng ELSE 0 END) ChuaQuyetToan,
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
