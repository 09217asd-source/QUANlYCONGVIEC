/* =====================================================================================================================
   ĐỐI TƯỢNG CHI PHÍ — ĐỢT F (13/12/2026): báo cáo «Lời / lỗ dự án» (Định mức chi phí) thêm phân bổ cuối tháng của Đợt C
   · sp_DUAN_QuanTriChiPhi_LoiLo (bản Đợt 8 đang chạy, md5 AFC7646E DEV = PROD) CHỈ THÊM trường, không đổi trường cũ:
     ViecChungGan (lương việc ở dự án chung đã gán về hợp đồng — Loai GAN) · PhanBoVanHanh (PB tầng 1) · PhanBoQuanTri (PB tầng 2)
     · LoiNhuanSauPhanBo = giá trị HĐ sau thuế − chi phí thực tế − việc chung gán − phân bổ vận hành − phân bổ quản trị (chỉ khi có tháng đã chốt)
     · tổng TongPhanBo + ThangChot (danh sách tháng đã chốt trong khoảng). Chỉ đọc ảnh chụp DUAN_PHANBO_TT (tháng ĐÃ CHỐT) — tháng chưa chốt không tính
       (tính trực tiếp 3–5 s / tháng). Khoảng Từ–Đến của báo cáo lọc theo tháng.
   PHỤC HỒI: chạy lại thủ tục sp_DUAN_QuanTriChiPhi_LoiLo trong duan_quantri_chiphi_dot8_phanloai_13-12.sql (bản Đợt 8).
   Đã chạy: DEV 13/12/2026 · PROD 13/12/2026 (md5 B81AF8A9 khớp)
   ===================================================================================================================== */
SET NOCOUNT ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_QuanTriChiPhi_LoiLo @iDanhSach NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
        DECLARE @llTu DATE = TRY_CAST(JSON_VALUE(@iDanhSach, '$.TuNgay') AS DATE), @llDen DATE = TRY_CAST(JSON_VALUE(@iDanhSach, '$.DenNgay') AS DATE),
                @llCa BIT = ISNULL(TRY_CAST(JSON_VALUE(@iDanhSach, '$.CaChuaDuTru') AS BIT), 0);
        -- số Kế hoạch / thực tế cùng nguồn màn Kế hoạch chi phí (sp_DUAN_KHCP_TheoDoi TATCA cả công ty)
        CREATE TABLE #tatca (DuAnId VARCHAR(36), MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), NguoiChuTriId UNIQUEIDENTIFIER, TinhTrang VARCHAR(20),
                             KeHoach FLOAT, TongThucTe FLOAT, TyLeDung FLOAT, LoiNhuanUoc FLOAT);
        EXEC dbo.sp_DUAN_KHCP_TheoDoi @iLenh = 'TATCA', @iDuAnId = NULL, @iMucXem = 2;
        CREATE TABLE #ll (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), TinhTrang VARCHAR(20), KeHoach DECIMAL(19, 0), ThucTe DECIMAL(19, 0),
                          GiaTri DECIMAL(19, 0), GioDaLam DECIMAL(18, 2), QuyGio DECIMAL(18, 1), TienDo DECIMAL(9, 2), TienDoTu VARCHAR(20),
                          Thue DECIMAL(9, 2), CDT DECIMAL(19, 0), GiaTriSauThue DECIMAL(19, 0), XTVH DECIMAL(19, 0),
                          GAN DECIMAL(19, 0), PB1 DECIMAL(19, 0), PB2 DECIMAL(19, 0));
        INSERT #ll (DuAnId, MaDuAn, TenDuAn, TinhTrang, KeHoach, ThucTe)
        SELECT TRY_CAST(a.DuAnId AS UNIQUEIDENTIFIER), a.MaDuAn, a.TenDuAn, a.TinhTrang, ISNULL(a.KeHoach, 0), ISNULL(a.TongThucTe, 0)
        FROM #tatca a LEFT JOIN dbo.DUAN_QUANTRI_CO q ON CAST(q.DuAnId AS VARCHAR(36)) = a.DuAnId
        WHERE TRY_CAST(a.DuAnId AS UNIQUEIDENTIFIER) IS NOT NULL AND ISNULL(q.LaNoiBo, 0) = 0
          AND (@llCa = 1 OR a.TinhTrang NOT IN ('CHUA_KH', 'PS_KHONG_KH')
               OR EXISTS (SELECT 1 FROM dbo.DUAN_GIO_VUOT g WHERE CAST(g.DuAnId AS VARCHAR(36)) = a.DuAnId));
        DECLARE @thueChuan DECIMAL(9, 2) = COALESCE((SELECT TyLe FROM dbo.DUAN_KHOAN_TYLE WHERE LoaiDuAnId = '00000000-0000-0000-0000-000000000000'), 17);
        UPDATE l SET GiaTri = s.GiaTri, GioDaLam = s.GioDaLam, CDT = COALESCE(NULLIF(s.TranDinhMuc, 0), NULLIF(l.KeHoach, 0)),
                     Thue = COALESCE(k.TyLeDuPhongThue, @thueChuan)
        FROM #ll l CROSS APPLY dbo.fn_DUAN_SucKhoe(l.DuAnId) s LEFT JOIN dbo.DUAN_KHOAN k ON k.DuAnId = l.DuAnId;
        UPDATE #ll SET GiaTriSauThue = CASE WHEN GiaTri > 0 THEN ROUND(GiaTri * (1 - Thue / 100.0), 0) END;
        -- Đợt 8: xúc tiến / vận hành thực tế (khoản chi đã phân loại) ra khỏi triển khai
        IF EXISTS (SELECT 1 FROM dbo.DUAN_CHIPHI_PHANLOAI WHERE Khoan IN ('XT_A', 'XT_B', 'VH'))
            UPDATE l SET XTVH = x.Tien FROM #ll l JOIN (
                SELECT f.DuAnId, SUM(f.SoTien) Tien FROM dbo.fn_DUAN_ChiPhiThucTe('2000-01-01', CAST(GETDATE() AS DATE)) f
                JOIN dbo.DUAN_CHIPHI_PHANLOAI p ON p.Nguon = f.Nguon AND p.NguonId = f.NguonId AND p.Khoan IN ('XT_A', 'XT_B', 'VH')
                WHERE f.TinhVao = 1 GROUP BY f.DuAnId) x ON x.DuAnId = l.DuAnId OPTION (MAXRECURSION 1000);
        -- Đợt F (13/12): phân bổ cuối tháng (Đối tượng chi phí Đợt C) — chỉ các tháng ĐÃ CHỐT (ảnh chụp DUAN_PHANBO_TT), trong khoảng Từ–Đến nếu có
        DECLARE @kyTu INT = CASE WHEN @llTu IS NULL THEN 0 ELSE YEAR(@llTu) * 100 + MONTH(@llTu) END,
                @kyDen INT = CASE WHEN @llDen IS NULL THEN 999999 ELSE YEAR(@llDen) * 100 + MONTH(@llDen) END;
        UPDATE l SET GAN = p.Gan, PB1 = p.PB1, PB2 = p.PB2 FROM #ll l JOIN (
            SELECT DuAnId, Gan = SUM(CASE WHEN Loai = 'GAN' THEN ChiPhi ELSE 0 END),
                   PB1 = SUM(CASE WHEN Loai = 'PB' AND Tang = 1 THEN ChiPhi ELSE 0 END), PB2 = SUM(CASE WHEN Loai = 'PB' AND Tang = 2 THEN ChiPhi ELSE 0 END)
            FROM dbo.DUAN_PHANBO_TT WHERE Loai IN ('GAN', 'PB') AND DuAnId IS NOT NULL AND Nam * 100 + Thang BETWEEN @kyTu AND @kyDen
            GROUP BY DuAnId) p ON p.DuAnId = l.DuAnId;
        UPDATE l SET TienDo = e.TienDo, TienDoTu = e.TienDoTu FROM #ll l CROSS APPLY dbo.fn_DUAN_TienDoEAC(l.DuAnId) e;
        UPDATE l SET QuyGio = q.QuyGio FROM #ll l CROSS APPLY dbo.fn_DUAN_QuyGio(l.DuAnId, l.KeHoach) q WHERE q.LaTong = 1 AND l.KeHoach > 0;
        SELECT (SELECT DuAn = (SELECT l.DuAnId, l.MaDuAn, l.TenDuAn, l.TinhTrang, l.GiaTri, l.KeHoach, l.ThucTe, l.GioDaLam, l.QuyGio, l.TienDo, l.TienDoTu,
                                      LoiLoKeHoach = CASE WHEN l.GiaTri > 0 AND l.KeHoach > 0 THEN l.GiaTri - l.KeHoach END,
                                      LoiLoHienTai = CASE WHEN l.GiaTri > 0 THEN l.GiaTri - l.ThucTe END,
                                      EACTien = CASE WHEN l.TienDo >= 10 AND l.ThucTe > 0 THEN ROUND(l.ThucTe * 100.0 / l.TienDo, 0) END,
                                      LoiLoDuBao = CASE WHEN l.GiaTri > 0 AND l.TienDo >= 10 AND l.ThucTe > 0 THEN l.GiaTri - ROUND(l.ThucTe * 100.0 / l.TienDo, 0) END,
                                      -- Đợt 6: lợi nhuận 2 cấp (chi khác chưa phân loại tính vào triển khai — quyết định 13/12)
                                      l.Thue, l.CDT, l.GiaTriSauThue,
                                      LoiNhuanTrienKhai = CASE WHEN l.CDT > 0 THEN l.CDT - (l.ThucTe - ISNULL(l.XTVH, 0)) END, XucTienVanHanh = l.XTVH,
                                      LoiNhuanRong = CASE WHEN l.GiaTriSauThue > 0 THEN l.GiaTriSauThue - l.ThucTe END,
                                      -- Đợt F: phân bổ cuối tháng (tháng đã chốt): việc chung gán về · vận hành (tầng 1) · quản trị (tầng 2)
                                      ViecChungGan = l.GAN, PhanBoVanHanh = l.PB1, PhanBoQuanTri = l.PB2,
                                      LoiNhuanSauPhanBo = CASE WHEN l.GiaTriSauThue > 0 AND (l.GAN IS NOT NULL OR l.PB1 IS NOT NULL OR l.PB2 IS NOT NULL)
                                                               THEN l.GiaTriSauThue - l.ThucTe - ISNULL(l.GAN, 0) - ISNULL(l.PB1, 0) - ISNULL(l.PB2, 0) END,
                                      LoiNhuanRongDuBao = CASE WHEN l.GiaTriSauThue > 0 AND l.TienDo >= 10 AND l.ThucTe > 0 THEN l.GiaTriSauThue - ROUND(l.ThucTe * 100.0 / l.TienDo, 0) END,
                                      GioVuot = (SELECT SUM(g.GioVuot) FROM dbo.DUAN_GIO_VUOT g WHERE g.DuAnId = l.DuAnId
                                                 AND (@llTu IS NULL OR g.NgayTao >= @llTu) AND (@llDen IS NULL OR g.NgayTao < DATEADD(DAY, 1, @llDen))),
                                      TienVuot = (SELECT SUM(g.TienVuot) FROM dbo.DUAN_GIO_VUOT g WHERE g.DuAnId = l.DuAnId
                                                  AND (@llTu IS NULL OR g.NgayTao >= @llTu) AND (@llDen IS NULL OR g.NgayTao < DATEADD(DAY, 1, @llDen))),
                                      HangMuc = JSON_QUERY((SELECT h.TenLoai, V = SUM(ISNULL(h.V, 0)), C = SUM(ISNULL(h.C, 0)), SoDong = COUNT(*)
                                                 FROM dbo.fn_DUAN_DuTruTrienKhai(l.DuAnId) h GROUP BY h.TenLoai ORDER BY SUM(ISNULL(h.V, 0)) DESC FOR JSON PATH)),
                                      NguyenNhan = JSON_QUERY((SELECT y.TenGoi, SoLan = COUNT(*), GioVuot = SUM(ISNULL(g.GioVuot, 0)), TienVuot = SUM(ISNULL(g.TienVuot, 0))
                                                 FROM dbo.DUAN_GIO_VUOT g JOIN dbo.DM_LYDO_VUOTGIO y ON y.Id = g.LyDoId
                                                 WHERE g.DuAnId = l.DuAnId AND (@llTu IS NULL OR g.NgayTao >= @llTu) AND (@llDen IS NULL OR g.NgayTao < DATEADD(DAY, 1, @llDen))
                                                 GROUP BY y.TenGoi, y.ThuTu ORDER BY y.ThuTu FOR JSON PATH))
                               FROM #ll l
                               ORDER BY CASE WHEN l.GiaTri > 0 THEN 0 ELSE 1 END, CASE WHEN l.GiaTriSauThue > 0 THEN l.GiaTriSauThue - l.ThucTe END, l.ThucTe DESC, l.MaDuAn FOR JSON PATH),
                       TongGiaTri = (SELECT SUM(GiaTri) FROM #ll), TongKeHoach = (SELECT SUM(KeHoach) FROM #ll), TongThucTe = (SELECT SUM(ThucTe) FROM #ll),
                       TongGiaTriSauThue = (SELECT SUM(GiaTriSauThue) FROM #ll), TongCDT = (SELECT SUM(CDT) FROM #ll),
                       SoLo = (SELECT COUNT(*) FROM #ll WHERE GiaTriSauThue > 0 AND ThucTe > GiaTriSauThue),
                       SoLoTrienKhai = (SELECT COUNT(*) FROM #ll WHERE CDT > 0 AND ThucTe - ISNULL(XTVH, 0) > CDT),
                       TongPhanBo = (SELECT SUM(ISNULL(GAN, 0) + ISNULL(PB1, 0) + ISNULL(PB2, 0)) FROM #ll),
                       ThangChot = JSON_QUERY(ISNULL((SELECT DISTINCT Ky = RIGHT('0' + CAST(Thang AS VARCHAR(2)), 2) + '/' + CAST(Nam AS VARCHAR(4)), Nam, Thang
                                                FROM dbo.DUAN_PHANBO_TT WHERE Nam * 100 + Thang BETWEEN @kyTu AND @kyDen ORDER BY Nam, Thang FOR JSON PATH), '[]'))
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
END
GO
