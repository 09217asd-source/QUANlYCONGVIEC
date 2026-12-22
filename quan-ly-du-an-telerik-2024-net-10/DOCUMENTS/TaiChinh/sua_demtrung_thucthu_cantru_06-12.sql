/* =====================================================================================================
   SỬA ĐẾM TRÙNG THỰC THU — đợt thu đã gắn phiếu thu (cấn trừ) bị cộng thêm vào thực thu (06/12/2026)

   Ràng buộc CK_KT_HDTT_LOAI của KT_HOPDONG_THUTRUOC: dòng THU chỉ có PhieuThuId, dòng CANTRU chỉ có DotThanhToanId
   → điều kiện cũ «t.DotThanhToanId = x.Id AND t.PhieuThuId IS NOT NULL» KHÔNG BAO GIỜ đúng, nên đợt đã thu bằng phiếu thu
   (qua cấn trừ) vẫn bị cộng thêm SoTien của đợt, trong khi phiếu thu đã được tính → thực thu tăng gấp đôi phần đó.
   Sửa: đợt «đã liên kết phiếu thu» = có dòng CANTRU (t.Loai = 'CANTRU') — cùng quy tắc sp_DUAN_KHCP_Thu.

   Chỉ đổi đúng 1 điều kiện ở 4 đối tượng (còn lại giữ nguyên bản PROD):
     · sp_DUAN_DieuHanhTaiChinh  (màn Điều hành tài chính — thực thu kỳ/lũy kế, dòng tiền tháng)
     · fn_DUAN_ThucThu           (thực thu lũy kế dự án — dùng ở sp_DUAN_ChiThuong_*, sp_TaiChinhCaNhan)
     · sp_TC_VanHanh_TinhThang   (Vận hành — thực thu theo tháng)
     · sp_TC_VanHanh             (cờ CoPhieuThu của đợt)
   Lúc sửa DEV + PROD đều CHƯA có dòng KT_HOPDONG_THUTRUOC nào → số hiện tại không đổi; chặn lệch khi bắt đầu gắn phiếu.
   Sao lưu bản cũ: _saoluu_thucthu_4doituong_truoc_suadem_06-12.sql
   Đã chạy: DEV 06/12/2026 (thử: đợt đã thu 300k + gắn phiếu 300k → fn_DUAN_ThucThu/Điều hành 13,9tr → 13,6tr, đã dọn) · PROD 06/12/2026 (chủ dự án «Chạy PROD»; thực thu 240 dự án không đổi vì PROD chưa có dòng THUTRUOC; md5 4 đối tượng DEV = PROD)
   ===================================================================================================== */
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
          AND NOT EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.DotThanhToanId = x.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.Loai = 'CANTRU');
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

CREATE OR ALTER PROCEDURE dbo.sp_TC_VanHanh
    @Lenh VARCHAR(40),
    @Json NVARCHAR(MAX),
    @Nguoi NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @u NVARCHAR(100) = LOWER(LTRIM(RTRIM(ISNULL(@Nguoi, N''))));
    DECLARE @j NVARCHAR(MAX) = ISNULL(@Json, N'{}');
    DECLARE @Vt UNIQUEIDENTIFIER = (SELECT TOP 1 VaiTroId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @Ceo BIT = CASE WHEN dbo.fn_HT_LaCeo(@u) = 1 THEN 1 ELSE 0 END;
    DECLARE @Xem BIT = CASE WHEN @Ceo = 1 OR EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @Vt AND p.IsXem = 1 AND p.ControllerName IN ('dashboardtaichinhcontroller', 'payrollcontroller')) THEN 1 ELSE 0 END;
    DECLARE @Sua BIT = CASE WHEN @Ceo = 1 OR EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @Vt AND p.IsCapNhat = 1 AND p.ControllerName = 'dashboardtaichinhcontroller') THEN 1 ELSE 0 END;
    IF @Xem = 0 THROW 51400, N'Vận hành tháng chỉ dành cho ceo / người có quyền xem «Dashboard tài chính» hoặc «Lương».', 1;
    IF @Lenh IN ('vh-cpc-luu', 'vh-cpc-xoa', 'vh-cpc-chep', 'vh-dt-luu', 'vh-phuchoi') AND @Sua = 0
        THROW 51401, N'Cần quyền Cập nhật «Dashboard tài chính» để sửa chi phí chung / doanh thu.', 1;

    DECLARE @Th DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Thang') + '-01');
    IF @Th IS NULL SET @Th = DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1);
    DECLARE @Th2 DATE = DATEADD(MONTH, 1, @Th);
    DECLARE @LyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N'');
    DECLARE @Id UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id'));
    DECLARE @Cu NVARCHAR(MAX), @Moi NVARCHAR(MAX);

    /* ================= CHI PHÍ CHUNG ================= */
    IF @Lenh = 'vh-cpc-luu'
    BEGIN
        DECLARE @Khoan NVARCHAR(150) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Khoan'))), N'');
        DECLARE @SoTien DECIMAL(18, 0) = TRY_CONVERT(DECIMAL(18, 0), JSON_VALUE(@j, '$.SoTien'));
        IF @Khoan IS NULL THROW 51402, N'Chưa nhập khoản chi phí.', 1;
        IF @SoTien IS NULL OR @SoTien < 0 THROW 51403, N'Số tiền không hợp lệ.', 1;
        DECLARE @Dv UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DonViId'));
        IF @Id IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.TC_CHIPHICHUNG WHERE Id = @Id)
        BEGIN
            SELECT @Cu = (SELECT Id, CONVERT(CHAR(7), Thang, 120) Thang, DonViId, Khoan, NoiDung, SoTien, GhiChu, IsDeleted FROM dbo.TC_CHIPHICHUNG WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            UPDATE dbo.TC_CHIPHICHUNG SET DonViId = @Dv, Khoan = @Khoan, NoiDung = JSON_VALUE(@j, '$.NoiDung'), SoTien = @SoTien,
                   GhiChu = JSON_VALUE(@j, '$.GhiChu'), IsDeleted = 0, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @Id;
        END
        ELSE
        BEGIN
            SET @Id = ISNULL(@Id, NEWID());
            INSERT dbo.TC_CHIPHICHUNG (Id, Thang, DonViId, Khoan, NoiDung, SoTien, GhiChu, NguoiTao)
            VALUES (@Id, @Th, @Dv, @Khoan, JSON_VALUE(@j, '$.NoiDung'), @SoTien, JSON_VALUE(@j, '$.GhiChu'), @u);
        END
        SELECT @Moi = (SELECT Id, CONVERT(CHAR(7), Thang, 120) Thang, DonViId, Khoan, NoiDung, SoTien, GhiChu, IsDeleted FROM dbo.TC_CHIPHICHUNG WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        INSERT dbo.TC_VANHANH_LS (Bang, BanGhiId, Thang, HanhDong, DuLieuCu, DuLieuMoi, LyDo, Nguoi)
        SELECT 'CPC', @Id, Thang, CASE WHEN @Cu IS NULL THEN 'THEM' ELSE 'SUA' END, @Cu, @Moi, @LyDo, @u FROM dbo.TC_CHIPHICHUNG WHERE Id = @Id;
        SELECT (SELECT CAST(1 AS BIT) Ok, @Id Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-cpc-xoa'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.TC_CHIPHICHUNG WHERE Id = @Id AND IsDeleted = 0) THROW 51404, N'Không tìm thấy dòng chi phí chung.', 1;
        SELECT @Cu = (SELECT Id, CONVERT(CHAR(7), Thang, 120) Thang, DonViId, Khoan, NoiDung, SoTien, GhiChu, IsDeleted FROM dbo.TC_CHIPHICHUNG WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        UPDATE dbo.TC_CHIPHICHUNG SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @Id;
        INSERT dbo.TC_VANHANH_LS (Bang, BanGhiId, Thang, HanhDong, DuLieuCu, DuLieuMoi, LyDo, Nguoi)
        SELECT 'CPC', @Id, Thang, 'XOA', @Cu, NULL, @LyDo, @u FROM dbo.TC_CHIPHICHUNG WHERE Id = @Id;
        SELECT (SELECT CAST(1 AS BIT) Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-cpc-chep'   -- chép các khoản tháng trước (khoản định kỳ) sang tháng đang xem, bỏ qua khoản đã có (cùng Khoản + Nội dung + Đơn vị)
    BEGIN
        DECLARE @Tr DATE = DATEADD(MONTH, -1, @Th);
        DECLARE @chep TABLE (Id UNIQUEIDENTIFIER, Nguon UNIQUEIDENTIFIER);
        INSERT dbo.TC_CHIPHICHUNG (Id, Thang, DonViId, Khoan, NoiDung, SoTien, GhiChu, NguonChep, NguoiTao)
        OUTPUT inserted.Id, inserted.NguonChep INTO @chep
        SELECT NEWID(), @Th, c.DonViId, c.Khoan, c.NoiDung, c.SoTien, c.GhiChu, c.Id, @u
        FROM dbo.TC_CHIPHICHUNG c
        WHERE c.Thang = @Tr AND c.IsDeleted = 0
          AND NOT EXISTS (SELECT 1 FROM dbo.TC_CHIPHICHUNG d WHERE d.Thang = @Th AND d.IsDeleted = 0 AND d.Khoan = c.Khoan
                          AND ISNULL(d.NoiDung, N'') = ISNULL(c.NoiDung, N'') AND ISNULL(d.DonViId, '00000000-0000-0000-0000-000000000000') = ISNULL(c.DonViId, '00000000-0000-0000-0000-000000000000'));
        INSERT dbo.TC_VANHANH_LS (Bang, BanGhiId, Thang, HanhDong, DuLieuCu, DuLieuMoi, LyDo, Nguoi)
        SELECT 'CPC', c.Id, @Th, 'CHEP', NULL,
               (SELECT x.Id, CONVERT(CHAR(7), x.Thang, 120) Thang, x.DonViId, x.Khoan, x.NoiDung, x.SoTien, x.GhiChu, x.IsDeleted FROM dbo.TC_CHIPHICHUNG x WHERE x.Id = c.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               N'Chép từ tháng ' + CONVERT(CHAR(7), @Tr, 120), @u
        FROM @chep c;
        SELECT (SELECT CAST(1 AS BIT) Ok, (SELECT COUNT(*) FROM @chep) SoDong FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-cauhinh'   -- đọc (không có CachPhanBo) / lưu cách phân bổ (chỉ ceo/admin)
    BEGIN
        DECLARE @Cach VARCHAR(20) = UPPER(JSON_VALUE(@j, '$.CachPhanBo'));
        IF @Cach IS NOT NULL
        BEGIN
            IF @Ceo = 0 THROW 51405, N'Chỉ ceo đổi được cách phân bổ chi phí chung.', 1;
            IF @Cach NOT IN ('GIO', 'NHANCONG', 'DOANHTHU') THROW 51406, N'Cách phân bổ không hợp lệ.', 1;
            SELECT @Cu = GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'VH_PHANBO_CPC';
            UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = JSON_MODIFY(ISNULL(GiaTri, N'{}'), '$.CachPhanBo', @Cach), NguoiSua = @u, NgaySua = GETDATE() WHERE Khoa = 'VH_PHANBO_CPC';
            IF @@ROWCOUNT = 0 INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua) VALUES ('VH_PHANBO_CPC', N'{"CachPhanBo":"' + @Cach + N'"}', N'Vận hành tháng: cơ sở phân bổ chi phí chung', @u, GETDATE());
            INSERT dbo.TC_VANHANH_LS (Bang, BanGhiId, Thang, HanhDong, DuLieuCu, DuLieuMoi, LyDo, Nguoi)
            SELECT 'CAUHINH', NULL, NULL, 'CAUHINH', @Cu, GiaTri, @LyDo, @u FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'VH_PHANBO_CPC';
        END
        SELECT (SELECT ISNULL(JSON_VALUE(GiaTri, '$.CachPhanBo'), 'GIO') CachPhanBo, @Ceo LaCeo FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'VH_PHANBO_CPC' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- doanh thu tháng theo dự án (cùng quy tắc «Điều hành»): dùng cho vh-cpc-ds (cơ sở DOANHTHU) và vh-dt-ds ---------- */
    /* ---------- số của tháng: MỘT nơi tính (sp_TC_VanHanh_TinhThang) cho chi phí chung / doanh thu / lời lãi ---------- */
    IF @Lenh IN ('vh-cpc-ds', 'vh-dt-ds', 'vh-xuhuong')   -- vh-lailo / báo cáo tự tạo bảng riêng trong sp_TC_VanHanh_LaiLoJson (không trùng tên lồng nhau)
    BEGIN
    CREATE TABLE #vhDa (DuAnId UNIQUEIDENTIFIER, DonViId UNIQUEIDENTIFIER, NghiemThu DECIMAL(18, 0), ThucThu DECIMAL(18, 0), DoanhThu DECIMAL(18, 0),
                        CpTrucTiep DECIMAL(18, 0), NhanCong DECIMAL(18, 0), SoGio FLOAT, CoSo FLOAT, CpChung DECIMAL(18, 2));
    CREATE TABLE #vhTong (Thang DATE, CachPhanBo VARCHAR(20), ThangCoSo DATE, NguonNc VARCHAR(10), CpChungTong DECIMAL(18, 0), CpChungDaPB DECIMAL(18, 0), SoDongCpc INT,
                          NcDuAn DECIMAL(18, 0), NcNoiBo DECIMAL(18, 0), NcBench DECIMAL(18, 0), SoNguoi INT, SoTamTinh INT);
    END
    IF @Lenh IN ('vh-cpc-ds', 'vh-dt-ds')
        EXEC dbo.sp_TC_VanHanh_TinhThang @Th;

    IF @Lenh = 'vh-cpc-ds'
    BEGIN
        DECLARE @Tong DECIMAL(18, 0), @DaPB DECIMAL(18, 0), @CachPB VARCHAR(20), @ThCs DATE;
        SELECT @Tong = CpChungTong, @DaPB = CpChungDaPB, @CachPB = CachPhanBo, @ThCs = ThangCoSo FROM #vhTong;
        SELECT (SELECT CONVERT(CHAR(7), @Th, 120) Thang, @CachPB CachPhanBo, CONVERT(CHAR(7), @ThCs, 120) ThangCoSo, @Sua QuyenSua, @Ceo LaCeo,
                       @Tong Tong, @DaPB DaPhanBo, @Tong - @DaPB ChuaPhanBo,
                       ISNULL((SELECT SUM(SoTien) FROM dbo.TC_CHIPHICHUNG WHERE Thang = DATEADD(MONTH, -1, @Th) AND IsDeleted = 0), 0) ThangTruoc,
                       (SELECT COUNT(*) FROM dbo.TC_CHIPHICHUNG WHERE Thang = DATEADD(MONTH, -1, @Th) AND IsDeleted = 0) SoDongThangTruoc,
                       (SELECT c.Id, c.Khoan, c.NoiDung, c.SoTien, c.DonViId, dv.TenGoi TenDonVi, c.GhiChu, ISNULL(c.NguoiSua, c.NguoiTao) NguoiSua,
                               CONVERT(VARCHAR(16), ISNULL(c.NgaySua, c.NgayTao), 120) NgaySua, CASE WHEN c.NguonChep IS NULL THEN 0 ELSE 1 END DaChep
                        FROM dbo.TC_CHIPHICHUNG c LEFT JOIN dbo.DM_DONVI dv ON dv.Id = c.DonViId
                        WHERE c.Thang = @Th AND c.IsDeleted = 0 ORDER BY c.Khoan, c.NoiDung FOR JSON PATH) Dong,
                       (SELECT Khoan, SUM(SoTien) SoTien, COUNT(*) SoDong FROM dbo.TC_CHIPHICHUNG WHERE Thang = @Th AND IsDeleted = 0 GROUP BY Khoan ORDER BY SUM(SoTien) DESC FOR JSON PATH) TheoKhoan,
                       (SELECT p.DuAnId, d.MaDuAn, d.TenDuAn, ROUND(p.CoSo, 2) CoSo,
                               CAST(ROUND(100.0 * p.CpChung / NULLIF(@Tong, 0), 1) AS DECIMAL(6, 1)) TyLe, CAST(ROUND(p.CpChung, 0) AS DECIMAL(18, 0)) SoTien
                        FROM #vhDa p JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = p.DuAnId
                        WHERE p.CpChung > 0 ORDER BY p.CpChung DESC FOR JSON PATH) PhanBo,
                       (SELECT Id, TenGoi FROM dbo.DM_DONVI WHERE ISNULL(IsDeleted, 0) = 0 ORDER BY TenGoi FOR JSON PATH) DonVi,
                       (SELECT DISTINCT TOP 50 Khoan FROM dbo.TC_CHIPHICHUNG WHERE IsDeleted = 0 ORDER BY Khoan FOR JSON PATH) KhoanDaDung
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ================= DOANH THU ================= */
    IF @Lenh = 'vh-dt-ds'
    BEGIN
        SELECT (SELECT CONVERT(CHAR(7), @Th, 120) Thang, @Sua QuyenSua,
                       ISNULL((SELECT SUM(NghiemThu) FROM #vhDa), 0) NghiemThu, ISNULL((SELECT SUM(ThucThu) FROM #vhDa), 0) ThucThu, ISNULL((SELECT SUM(DoanhThu) FROM #vhDa), 0) DoanhThu,
                       (SELECT x.Id, x.DuAnId, d.MaDuAn, d.TenDuAn, x.HopDongId, h.SoHopDong, h.TenHopDong, x.SoDot, x.TenDot,
                               CAST(ISNULL(x.SoTien, 0) AS DECIMAL(18, 0)) SoTien, ISNULL(x.MaTienTe, h.MaTienTe) MaTienTe,
                               CONVERT(CHAR(10), x.NgayDuKien, 120) NgayDuKien, CONVERT(CHAR(10), x.NgayNghiemThu, 120) NgayNghiemThu, CONVERT(CHAR(10), x.NgayThucTe, 120) NgayThucTe,
                               x.DaThanhToan, CONVERT(CHAR(10), x.NgayXuatHoaDon, 120) NgayXuatHoaDon, x.SoHoaDon, x.GhiChu,
                               CASE WHEN ISNULL(x.DaThanhToan, 0) = 1 OR x.NgayThucTe IS NOT NULL THEN N'Đã thu'
                                    WHEN x.NgayNghiemThu IS NOT NULL THEN N'Đã nghiệm thu, chưa thu'
                                    WHEN x.NgayDuKien < CAST(GETDATE() AS DATE) THEN N'Quá hạn' ELSE N'Chưa đến hạn' END TrangThai,
                               CASE WHEN COALESCE(x.NgayNghiemThu, x.NgayThucTe) >= @Th AND COALESCE(x.NgayNghiemThu, x.NgayThucTe) < @Th2 THEN 1
                                    WHEN x.NgayThucTe >= @Th AND x.NgayThucTe < @Th2 THEN 1 ELSE 0 END TrongThang,
                               CASE WHEN EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.DotThanhToanId = x.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.Loai = 'CANTRU') THEN 1 ELSE 0 END CoPhieuThu
                        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x
                        JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.DuAnId
                        LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = x.HopDongId
                        WHERE ISNULL(x.IsDeleted, 0) = 0
                          AND ((COALESCE(x.NgayNghiemThu, x.NgayThucTe) >= @Th AND COALESCE(x.NgayNghiemThu, x.NgayThucTe) < @Th2)
                               OR (x.NgayThucTe >= @Th AND x.NgayThucTe < @Th2)
                               OR (ISNULL(x.DaThanhToan, 0) = 0 AND x.NgayThucTe IS NULL AND (x.NgayDuKien IS NULL OR x.NgayDuKien < @Th2)))
                        ORDER BY CASE WHEN ISNULL(x.DaThanhToan, 0) = 0 AND x.NgayThucTe IS NULL THEN 0 ELSE 1 END, x.NgayDuKien, d.MaDuAn, x.SoDot FOR JSON PATH) Dot,
                       (SELECT t.Id, d.MaDuAn, d.TenDuAn, CONVERT(CHAR(10), COALESCE(t.NgayChungTu, t.NgayTao), 120) Ngay, ISNULL(t.TongThu, 0) SoTien, LEFT(ISNULL(t.NoiDungThu, t.LyDo), 300) NoiDung
                        FROM dbo.TAICHINH_QUANLYTHU t JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = t.DuAnId
                        WHERE ISNULL(t.IsDeleted, 0) = 0 AND COALESCE(t.NgayChungTu, t.NgayTao) >= @Th AND COALESCE(t.NgayChungTu, t.NgayTao) < @Th2
                        ORDER BY COALESCE(t.NgayChungTu, t.NgayTao) FOR JSON PATH) PhieuThu,
                       (SELECT h.Id, h.DuAnId, d.MaDuAn, d.TenDuAn, h.SoHopDong, h.TenHopDong, CAST(ISNULL(h.GiaTriHopDong, 0) AS DECIMAL(18, 0)) GiaTri, h.MaTienTe,
                               ISNULL((SELECT MAX(SoDot) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.HopDongId = h.Id AND ISNULL(x.IsDeleted, 0) = 0), 0) DotCuoi
                        FROM dbo.DUAN_QUANLYDUAN_HOPDONG h JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = h.DuAnId AND ISNULL(d.IsDeleted, 0) = 0
                        WHERE ISNULL(h.IsDeleted, 0) = 0 ORDER BY d.MaDuAn, h.SoHopDong FOR JSON PATH) HopDong,
                       -- dự án có chi phí trong tháng (trực tiếp hoặc nhân công) nhưng CHƯA có doanh thu nào (đợt thanh toán / phiếu thu) → gợi ý nhập
                       (SELECT c.DuAnId, d.MaDuAn, d.TenDuAn, CAST(c.CpTrucTiep + c.NhanCong AS DECIMAL(18, 0)) ChiPhi,
                               CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = c.DuAnId AND ISNULL(h.IsDeleted, 0) = 0) THEN 1 ELSE 0 END CoHopDong
                        FROM #vhDa c JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId
                        WHERE c.CpTrucTiep + c.NhanCong > 0
                          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.DuAnId = c.DuAnId AND ISNULL(x.IsDeleted, 0) = 0)
                          AND NOT EXISTS (SELECT 1 FROM dbo.TAICHINH_QUANLYTHU t WHERE t.DuAnId = c.DuAnId AND ISNULL(t.IsDeleted, 0) = 0)
                        ORDER BY c.CpTrucTiep + c.NhanCong DESC FOR JSON PATH) ThieuDoanhThu
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ================= ĐỢT 6: LỜI LÃI VẬN HÀNH · XU HƯỚNG · BÁO CÁO ĐỊNH KỲ ================= */
    IF @Lenh = 'vh-lailo'
    BEGIN
        DECLARE @LL NVARCHAR(MAX);
        EXEC dbo.sp_TC_VanHanh_LaiLoJson @Th, @LL OUTPUT;
        SELECT JSON_MODIFY(JSON_MODIFY(@LL, '$.LaCeo', CAST(@Ceo AS BIT)), '$.QuyenSua', CAST(@Sua AS BIT)) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-xuhuong'   -- tính theo nút (nặng: mỗi tháng một lượt tính) — N tháng kết thúc ở tháng đang xem
    BEGIN
        DECLARE @SoTh INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.SoThang')), 6), @k INT, @Tk DATE;
        IF @SoTh < 2 SET @SoTh = 2; IF @SoTh > 12 SET @SoTh = 12;
        CREATE TABLE #xh (Thang DATE, DoanhThu DECIMAL(18, 0), CpTrucTiep DECIMAL(18, 0), NhanCong DECIMAL(18, 0), CpChung DECIMAL(18, 0), SoTamTinh INT);
        SET @k = @SoTh - 1;
        WHILE @k >= 0
        BEGIN
            SET @Tk = DATEADD(MONTH, -@k, @Th);
            TRUNCATE TABLE #vhDa; TRUNCATE TABLE #vhTong;
            EXEC dbo.sp_TC_VanHanh_TinhThang @Tk;
            INSERT #xh SELECT @Tk, ISNULL((SELECT SUM(DoanhThu) FROM #vhDa), 0), ISNULL((SELECT SUM(CpTrucTiep) FROM #vhDa), 0),
                              t.NcDuAn + t.NcNoiBo + t.NcBench, t.CpChungTong, t.SoTamTinh FROM #vhTong t;
            SET @k -= 1;
        END
        SELECT (SELECT CONVERT(CHAR(7), Thang, 120) Thang, DoanhThu, CpTrucTiep, NhanCong, CpChung, DoanhThu - CpTrucTiep - NhanCong - CpChung LoiNhuan, SoTamTinh
                FROM #xh ORDER BY Thang FOR JSON PATH) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-baocao-cauhinh'   -- đọc / lưu cấu hình báo cáo định kỳ (lưu: chỉ ceo)
    BEGIN
        IF JSON_QUERY(@j, '$.CauHinh') IS NOT NULL
        BEGIN
            IF @Ceo = 0 THROW 51412, N'Chỉ ceo đổi được cấu hình báo cáo định kỳ.', 1;
            DECLARE @ch NVARCHAR(MAX) = JSON_QUERY(@j, '$.CauHinh');
            DECLARE @chMoi NVARCHAR(MAX) = (SELECT CAST(CASE WHEN JSON_VALUE(@ch, '$.Bat') = 'false' THEN 0 ELSE 1 END AS BIT) Bat,
                                                   JSON_QUERY(ISNULL((SELECT '[' + STRING_AGG('"' + CAST(t.Id AS VARCHAR(36)) + '"', ',') + ']'
                                                                      FROM OPENJSON(@ch, '$.NguoiNhan') x JOIN dbo.TAIKHOAN t ON t.Id = TRY_CAST(x.value AS UNIQUEIDENTIFIER)), '[]')) NguoiNhan,
                                                   CASE WHEN TRY_CAST(JSON_VALUE(@ch, '$.NgayThang') AS INT) BETWEEN 1 AND 28 THEN TRY_CAST(JSON_VALUE(@ch, '$.NgayThang') AS INT) ELSE 5 END NgayThang,
                                                   CASE WHEN TRY_CAST(JSON_VALUE(@ch, '$.Gio') AS INT) BETWEEN 0 AND 23 THEN TRY_CAST(JSON_VALUE(@ch, '$.Gio') AS INT) ELSE 8 END Gio,
                                                   CAST(CASE WHEN JSON_VALUE(@ch, '$.HangTuan') = 'false' THEN 0 ELSE 1 END AS BIT) HangTuan,
                                                   CAST(CASE WHEN JSON_VALUE(@ch, '$.Email') = 'false' THEN 0 ELSE 1 END AS BIT) Email
                                            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            SELECT @Cu = GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'VH_BAOCAO';
            UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = @chMoi, NguoiSua = @u, NgaySua = GETDATE() WHERE Khoa = 'VH_BAOCAO';
            IF @@ROWCOUNT = 0 INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua) VALUES ('VH_BAOCAO', @chMoi, N'Vận hành tháng: báo cáo lời lãi định kỳ', @u, GETDATE());
            INSERT dbo.TC_VANHANH_LS (Bang, BanGhiId, Thang, HanhDong, DuLieuCu, DuLieuMoi, LyDo, Nguoi) VALUES ('CAUHINH', NULL, NULL, 'CAUHINH', @Cu, @chMoi, N'Báo cáo định kỳ', @u);
        END
        SELECT (SELECT JSON_QUERY(ISNULL((SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'VH_BAOCAO' AND ISJSON(GiaTri) = 1), N'{}')) CauHinh, @Ceo LaCeo,
                       (SELECT CAST(t.Id AS VARCHAR(36)) Id, t.UserName, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen, CASE WHEN NULLIF(LTRIM(t.Email), '') IS NULL THEN 0 ELSE 1 END CoEmail
                        FROM dbo.TAIKHOAN t WHERE @Ceo = 1 AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND t.UserName NOT LIKE N'ns:%'
                        ORDER BY t.Ten, t.HoLot FOR JSON PATH) TaiKhoan,
                       (SELECT TOP 10 g.Khoa, CONVERT(VARCHAR(16), MAX(g.NgayGui), 120) NgayGui, COUNT(*) SoNguoi, SUM(CASE WHEN g.NgayEmail IS NOT NULL AND g.EmailLoi IS NULL THEN 1 ELSE 0 END) SoThu,
                               MAX(g.EmailLoi) EmailLoi
                        FROM dbo.TC_VANHANH_GUI g GROUP BY g.Khoa ORDER BY MAX(g.NgayGui) DESC FOR JSON PATH) LanGui
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-baocao-gui'   -- «Gửi ngay» báo cáo tháng đang xem cho người nhận (chuông ngay; thư gửi ở lượt BE kế tiếp)
    BEGIN
        IF @Ceo = 0 THROW 51413, N'Chỉ ceo gửi được báo cáo định kỳ.', 1;
        EXEC dbo.sp_TC_VanHanh_BaoCao_Gui @iCheDo = 'GUINGAY', @iChiGhi = 1, @iNguoi = @u, @iThang = @Th;
        SELECT (SELECT CAST(1 AS BIT) Ok, (SELECT COUNT(*) FROM dbo.fn_TC_VanHanh_NguoiNhan()) SoNguoi,
                       (SELECT COUNT(*) FROM dbo.fn_TC_VanHanh_NguoiNhan() WHERE Email IS NOT NULL) SoCoEmail FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-dt-luu'   -- sửa đợt thanh toán có sẵn (Id) hoặc thêm đợt mới vào hợp đồng (HopDongId)
    BEGIN
        DECLARE @Hd UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.HopDongId'));
        DECLARE @DtTien FLOAT = TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.SoTien'));
        DECLARE @NNT DATE = TRY_CONVERT(DATE, NULLIF(JSON_VALUE(@j, '$.NgayNghiemThu'), '')),
                @NTT DATE = TRY_CONVERT(DATE, NULLIF(JSON_VALUE(@j, '$.NgayThucTe'), '')),
                @NDK DATE = TRY_CONVERT(DATE, NULLIF(JSON_VALUE(@j, '$.NgayDuKien'), '')),
                @NHD DATE = TRY_CONVERT(DATE, NULLIF(JSON_VALUE(@j, '$.NgayXuatHoaDon'), ''));
        DECLARE @DaTT BIT = CASE WHEN @NTT IS NOT NULL THEN 1 ELSE ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.DaThanhToan')), 0) END;
        IF @DtTien IS NULL OR @DtTien < 0 THROW 51407, N'Số tiền đợt thanh toán không hợp lệ.', 1;
        IF @Id IS NOT NULL
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE Id = @Id AND ISNULL(IsDeleted, 0) = 0) THROW 51408, N'Không tìm thấy đợt thanh toán.', 1;
            SELECT @Cu = (SELECT Id, HopDongId, DuAnId, SoDot, TenDot, SoTien, CONVERT(CHAR(10), NgayDuKien, 120) NgayDuKien, CONVERT(CHAR(10), NgayNghiemThu, 120) NgayNghiemThu,
                                 CONVERT(CHAR(10), NgayThucTe, 120) NgayThucTe, DaThanhToan, CONVERT(CHAR(10), NgayXuatHoaDon, 120) NgayXuatHoaDon, SoHoaDon, GhiChu
                          FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            UPDATE dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN
            SET TenDot = ISNULL(NULLIF(JSON_VALUE(@j, '$.TenDot'), N''), TenDot), SoTien = @DtTien, NgayDuKien = @NDK, NgayNghiemThu = @NNT, NgayThucTe = @NTT,
                DaThanhToan = @DaTT, NgayXuatHoaDon = @NHD, SoHoaDon = NULLIF(JSON_VALUE(@j, '$.SoHoaDon'), N''), GhiChu = JSON_VALUE(@j, '$.GhiChu'),
                NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50)
            WHERE Id = @Id;
        END
        ELSE
        BEGIN
            DECLARE @HdDa UNIQUEIDENTIFIER = (SELECT DuAnId FROM dbo.DUAN_QUANLYDUAN_HOPDONG WHERE Id = @Hd AND ISNULL(IsDeleted, 0) = 0);
            IF @HdDa IS NULL THROW 51409, N'Chọn hợp đồng để thêm đợt thanh toán.', 1;
            SET @Id = NEWID();
            INSERT dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN (Id, HopDongId, DuAnId, SoDot, TenDot, SoTien, NgayDuKien, NgayNghiemThu, NgayThucTe, DaThanhToan, NgayXuatHoaDon, SoHoaDon, GhiChu, NguoiTao)
            VALUES (@Id, @Hd, @HdDa, ISNULL((SELECT MAX(SoDot) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE HopDongId = @Hd AND ISNULL(IsDeleted, 0) = 0), 0) + 1,
                    ISNULL(NULLIF(JSON_VALUE(@j, '$.TenDot'), N''), N'Đợt thanh toán'), @DtTien, @NDK, @NNT, @NTT, @DaTT, @NHD, NULLIF(JSON_VALUE(@j, '$.SoHoaDon'), N''), JSON_VALUE(@j, '$.GhiChu'), LEFT(@u, 50));
        END
        SELECT @Moi = (SELECT Id, HopDongId, DuAnId, SoDot, TenDot, SoTien, CONVERT(CHAR(10), NgayDuKien, 120) NgayDuKien, CONVERT(CHAR(10), NgayNghiemThu, 120) NgayNghiemThu,
                              CONVERT(CHAR(10), NgayThucTe, 120) NgayThucTe, DaThanhToan, CONVERT(CHAR(10), NgayXuatHoaDon, 120) NgayXuatHoaDon, SoHoaDon, GhiChu
                       FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        INSERT dbo.TC_VANHANH_LS (Bang, BanGhiId, Thang, HanhDong, DuLieuCu, DuLieuMoi, LyDo, Nguoi)
        VALUES ('DT', @Id, @Th, CASE WHEN @Cu IS NULL THEN 'THEM' ELSE 'SUA' END, @Cu, @Moi, @LyDo, @u);
        SELECT (SELECT CAST(1 AS BIT) Ok, @Id Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ================= LỊCH SỬ + PHỤC HỒI THEO LẦN ================= */
    IF @Lenh = 'vh-ls'
    BEGIN
        SELECT (SELECT TOP 300 l.Id, l.Bang, l.BanGhiId, CONVERT(CHAR(7), l.Thang, 120) Thang, l.HanhDong, l.DuLieuCu, l.DuLieuMoi, l.LyDo, l.Nguoi,
                       CONVERT(VARCHAR(16), l.Ngay, 120) Ngay
                FROM dbo.TC_VANHANH_LS l
                WHERE (@Id IS NOT NULL AND l.BanGhiId = @Id)
                   OR (@Id IS NULL AND (l.Thang = @Th OR l.Bang = 'CAUHINH') AND (JSON_VALUE(@j, '$.Bang') IS NULL OR l.Bang = JSON_VALUE(@j, '$.Bang')))
                ORDER BY l.Id DESC FOR JSON PATH) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-phuchoi'   -- đưa bản ghi về trạng thái TRƯỚC lần thay đổi LsId (DuLieuCu); lần THEM/CHEP → xoá mềm (CPC)
    BEGIN
        DECLARE @Ls BIGINT = TRY_CONVERT(BIGINT, JSON_VALUE(@j, '$.LsId'));
        DECLARE @Bang VARCHAR(20), @Bg UNIQUEIDENTIFIER, @Old NVARCHAR(MAX), @Hdg VARCHAR(20), @LsTh DATE;
        SELECT @Bang = Bang, @Bg = BanGhiId, @Old = DuLieuCu, @Hdg = HanhDong, @LsTh = Thang FROM dbo.TC_VANHANH_LS WHERE Id = @Ls;
        IF @Bang IS NULL OR @Bang NOT IN ('CPC', 'DT') THROW 51410, N'Không tìm thấy lần thay đổi để phục hồi.', 1;
        IF @Bang = 'DT' AND @Old IS NULL THROW 51411, N'Đợt thanh toán thêm mới không phục hồi về «chưa có» tại đây — xoá đợt ở màn Hợp đồng.', 1;
        IF @Bang = 'CPC'
        BEGIN
            SELECT @Cu = (SELECT Id, CONVERT(CHAR(7), Thang, 120) Thang, DonViId, Khoan, NoiDung, SoTien, GhiChu, IsDeleted FROM dbo.TC_CHIPHICHUNG WHERE Id = @Bg FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            IF @Old IS NULL
                UPDATE dbo.TC_CHIPHICHUNG SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @Bg;
            ELSE
                UPDATE dbo.TC_CHIPHICHUNG SET DonViId = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@Old, '$.DonViId')), Khoan = JSON_VALUE(@Old, '$.Khoan'),
                       NoiDung = JSON_VALUE(@Old, '$.NoiDung'), SoTien = TRY_CONVERT(DECIMAL(18, 0), JSON_VALUE(@Old, '$.SoTien')), GhiChu = JSON_VALUE(@Old, '$.GhiChu'),
                       IsDeleted = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@Old, '$.IsDeleted')), 0), NgaySua = GETDATE(), NguoiSua = @u
                WHERE Id = @Bg;
            SELECT @Moi = (SELECT Id, CONVERT(CHAR(7), Thang, 120) Thang, DonViId, Khoan, NoiDung, SoTien, GhiChu, IsDeleted FROM dbo.TC_CHIPHICHUNG WHERE Id = @Bg FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        END
        ELSE
        BEGIN
            SELECT @Cu = (SELECT Id, HopDongId, DuAnId, SoDot, TenDot, SoTien, CONVERT(CHAR(10), NgayDuKien, 120) NgayDuKien, CONVERT(CHAR(10), NgayNghiemThu, 120) NgayNghiemThu,
                                 CONVERT(CHAR(10), NgayThucTe, 120) NgayThucTe, DaThanhToan, CONVERT(CHAR(10), NgayXuatHoaDon, 120) NgayXuatHoaDon, SoHoaDon, GhiChu
                          FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE Id = @Bg FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            UPDATE dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN
            SET TenDot = JSON_VALUE(@Old, '$.TenDot'), SoTien = TRY_CONVERT(FLOAT, JSON_VALUE(@Old, '$.SoTien')),
                NgayDuKien = TRY_CONVERT(DATE, JSON_VALUE(@Old, '$.NgayDuKien')), NgayNghiemThu = TRY_CONVERT(DATE, JSON_VALUE(@Old, '$.NgayNghiemThu')),
                NgayThucTe = TRY_CONVERT(DATE, JSON_VALUE(@Old, '$.NgayThucTe')), DaThanhToan = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@Old, '$.DaThanhToan')), 0),
                NgayXuatHoaDon = TRY_CONVERT(DATE, JSON_VALUE(@Old, '$.NgayXuatHoaDon')), SoHoaDon = JSON_VALUE(@Old, '$.SoHoaDon'), GhiChu = JSON_VALUE(@Old, '$.GhiChu'),
                NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50)
            WHERE Id = @Bg;
            SELECT @Moi = (SELECT Id, HopDongId, DuAnId, SoDot, TenDot, SoTien, CONVERT(CHAR(10), NgayDuKien, 120) NgayDuKien, CONVERT(CHAR(10), NgayNghiemThu, 120) NgayNghiemThu,
                                  CONVERT(CHAR(10), NgayThucTe, 120) NgayThucTe, DaThanhToan, CONVERT(CHAR(10), NgayXuatHoaDon, 120) NgayXuatHoaDon, SoHoaDon, GhiChu
                           FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE Id = @Bg FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        END
        INSERT dbo.TC_VANHANH_LS (Bang, BanGhiId, Thang, HanhDong, DuLieuCu, DuLieuMoi, LyDo, Nguoi)
        VALUES (@Bang, @Bg, @LsTh, 'PHUCHOI', @Cu, @Moi, ISNULL(@LyDo, N'Phục hồi về trước lần #' + CAST(@Ls AS NVARCHAR(20))), @u);
        SELECT (SELECT CAST(1 AS BIT) Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    ;THROW 51499, N'Lệnh vận hành không hợp lệ.', 1;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_TC_VanHanh_TinhThang
    @Th DATE      -- nơi gọi tạo sẵn #vhDa, #vhTong (xem sp_TC_VanHanh)
AS
BEGIN
    SET NOCOUNT ON;
    SET @Th = DATEFROMPARTS(YEAR(@Th), MONTH(@Th), 1);
    DECLARE @Th2 DATE = DATEADD(MONTH, 1, @Th), @Cuoi DATE = EOMONTH(@Th);
    DECLARE @CachPB VARCHAR(20) = ISNULL((SELECT UPPER(JSON_VALUE(GiaTri, '$.CachPhanBo')) FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'VH_PHANBO_CPC'), 'GIO');
    IF @CachPB NOT IN ('GIO', 'NHANCONG', 'DOANHTHU') SET @CachPB = 'GIO';
    DECLARE @Nam INT, @T INT, @NguonNc VARCHAR(10) = NULL, @ThCs DATE = @Th, @Lui INT;

    -- ---------- nhân công (sp phân bổ ghi thẳng vào #pb) ----------
    CREATE TABLE #pb (Nam INT, Thang INT, NhanSuId UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, HoTen NVARCHAR(300), DuAnId UNIQUEIDENTIFIER, MaDuAn NVARCHAR(200), TenDuAn NVARCHAR(1000),
                      Loai VARCHAR(20), SoGio FLOAT, TongGioThang FLOAT, GioChuan FLOAT, ChiPhiLuong DECIMAL(18, 0), ChiPhiBHCongTy DECIMAL(18, 0), TongChiPhiThang DECIMAL(18, 0),
                      DonGiaGio DECIMAL(18, 2), ChiPhiPhanBo DECIMAL(18, 0), NguonChiPhi VARCHAR(20));
    IF @Th <= GETDATE()
    BEGIN
        SELECT @Nam = YEAR(@Th), @T = MONTH(@Th);
        IF EXISTS (SELECT 1 FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @Nam AND Thang = @T AND IsDeleted = 0)
        BEGIN
            INSERT #pb (Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, ChiPhiPhanBo, NguonChiPhi)
            SELECT Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, ChiPhiPhanBo, NguonChiPhi FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @Nam AND Thang = @T AND IsDeleted = 0;
            SET @NguonNc = 'CHOT';
        END
        ELSE
        BEGIN
            EXEC dbo.sp_DUAN_PhanBoChiPhiNhanSu_Tinh @iNam = @Nam, @iThang = @T, @iGhi = 0;
            SET @NguonNc = 'SONG';
        END
    END
    SELECT DuAnId, SUM(ISNULL(SoGio, 0)) SoGio, SUM(ISNULL(ChiPhiPhanBo, 0)) Nc INTO #ncda FROM #pb WHERE Loai = 'DUAN' AND DuAnId IS NOT NULL GROUP BY DuAnId;
    DECLARE @NcDuAn DECIMAL(18, 0) = ISNULL((SELECT SUM(Nc) FROM #ncda), 0),
            @NcNoiBo DECIMAL(18, 0) = ISNULL((SELECT SUM(ISNULL(ChiPhiPhanBo, 0)) FROM #pb WHERE Loai = 'NOIBO' OR (Loai = 'DUAN' AND DuAnId IS NULL)), 0),
            @NcBench DECIMAL(18, 0) = ISNULL((SELECT SUM(ISNULL(ChiPhiPhanBo, 0)) FROM #pb WHERE Loai = 'BENCH'), 0),
            @SoNguoi INT = (SELECT COUNT(DISTINCT COALESCE(NhanSuId, TaiKhoanId)) FROM #pb),
            @SoTamTinh INT = (SELECT COUNT(DISTINCT p.NhanSuId) FROM #pb p WHERE p.NguonChiPhi = 'BANGLUONG' AND p.NhanSuId IS NOT NULL
                              AND NOT EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG b WHERE b.IsDeleted = 0 AND b.Nam = @Nam AND b.Thang = @T AND b.NhanSuId = p.NhanSuId AND b.TrangThaiDuyet IN (2, 3)));

    -- ---------- doanh thu ----------
    CREATE TABLE #dt (DuAnId UNIQUEIDENTIFIER, Loai VARCHAR(4), SoTien DECIMAL(18, 0));
    INSERT #dt SELECT x.DuAnId, 'NT', CAST(ISNULL(x.SoTien, 0) * COALESCE(x.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(x.MaTienTe, h.MaTienTe), COALESCE(x.NgayNghiemThu, x.NgayThucTe)), 1) AS DECIMAL(18, 0))
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = x.HopDongId
    WHERE ISNULL(x.IsDeleted, 0) = 0 AND COALESCE(x.NgayNghiemThu, x.NgayThucTe) >= @Th AND COALESCE(x.NgayNghiemThu, x.NgayThucTe) < @Th2;
    INSERT #dt SELECT x.DuAnId, 'THU', CAST(ISNULL(x.SoTien, 0) * COALESCE(x.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(x.MaTienTe, h.MaTienTe), COALESCE(x.NgayThucTe, x.NgayDuKien)), 1) AS DECIMAL(18, 0))
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = x.HopDongId
    WHERE ISNULL(x.IsDeleted, 0) = 0 AND (x.NgayThucTe IS NOT NULL OR x.DaThanhToan = 1)
      AND COALESCE(x.NgayThucTe, x.NgayNghiemThu, x.NgayDuKien) >= @Th AND COALESCE(x.NgayThucTe, x.NgayNghiemThu, x.NgayDuKien) < @Th2
      AND NOT EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.DotThanhToanId = x.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.Loai = 'CANTRU');
    INSERT #dt SELECT t.DuAnId, 'THU', ISNULL(t.TongThu, 0)
    FROM dbo.TAICHINH_QUANLYTHU t
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND COALESCE(t.NgayChungTu, t.NgayTao) >= @Th AND COALESCE(t.NgayChungTu, t.NgayTao) < @Th2;
    SELECT DuAnId, SUM(CASE WHEN Loai = 'NT' THEN SoTien ELSE 0 END) NT, SUM(CASE WHEN Loai = 'THU' THEN SoTien ELSE 0 END) THU
    INTO #dtda FROM #dt WHERE DuAnId IS NOT NULL GROUP BY DuAnId;

    -- ---------- chi phí trực tiếp (nguồn dùng chung, như «Điều hành») ----------
    CREATE TABLE #tt (DuAnId UNIQUEIDENTIFIER, SoTien DECIMAL(18, 0));
    INSERT #tt SELECT f.DuAnId, f.SoTien FROM dbo.fn_DUAN_ChiPhiThucTe(@Th, @Cuoi) f
    WHERE f.TinhVao = 1 AND f.Nguon <> 'DINHKY' AND f.DuAnId IS NOT NULL OPTION (MAXRECURSION 1000);
    INSERT #tt SELECT c.DuAnId, CAST(ROUND(CASE WHEN c.ChuKyThang = 0 THEN c.SoTienNguyenTe ELSE c.SoTienNguyenTe / c.ChuKyThang END * COALESCE(c.TyGia, dbo.fn_TyGia(c.MaTienTe, @Th), 1), 0) AS DECIMAL(18, 0))
    FROM dbo.DUAN_CHIPHI_DINHKY c
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.IsActived = 1 AND DATEFROMPARTS(YEAR(c.TuNgay), MONTH(c.TuNgay), 1) <= @Th
      AND (c.ChuKyThang <> 0 OR DATEFROMPARTS(YEAR(c.TuNgay), MONTH(c.TuNgay), 1) = @Th) AND (c.DenNgay IS NULL OR @Th <= c.DenNgay);

    -- ---------- cơ sở phân bổ chi phí chung ----------
    CREATE TABLE #cs (DuAnId UNIQUEIDENTIFIER, CoSo FLOAT);
    IF @CachPB = 'DOANHTHU'
        INSERT #cs SELECT DuAnId, CASE WHEN NT > 0 THEN NT ELSE THU END FROM #dtda WHERE NT > 0 OR THU > 0;
    ELSE
    BEGIN
        INSERT #cs SELECT DuAnId, CASE @CachPB WHEN 'GIO' THEN SoGio ELSE Nc END FROM #ncda WHERE (CASE @CachPB WHEN 'GIO' THEN SoGio ELSE Nc END) > 0;
        SET @Lui = 1;   -- tháng đang chạy chưa có giờ công → tạm theo cơ sở tháng gần nhất (≤ 3 tháng)
        WHILE NOT EXISTS (SELECT 1 FROM #cs) AND @Lui <= 3
        BEGIN
            SET @ThCs = DATEADD(MONTH, -@Lui, @Th);
            IF @ThCs <= GETDATE()
            BEGIN
                SELECT @Nam = YEAR(@ThCs), @T = MONTH(@ThCs);
                TRUNCATE TABLE #pb;
                IF EXISTS (SELECT 1 FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @Nam AND Thang = @T AND IsDeleted = 0)
                    INSERT #pb (Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, ChiPhiPhanBo, NguonChiPhi)
                    SELECT Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, ChiPhiPhanBo, NguonChiPhi FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @Nam AND Thang = @T AND IsDeleted = 0;
                ELSE
                    EXEC dbo.sp_DUAN_PhanBoChiPhiNhanSu_Tinh @iNam = @Nam, @iThang = @T, @iGhi = 0;
                INSERT #cs SELECT DuAnId, SUM(CASE @CachPB WHEN 'GIO' THEN ISNULL(SoGio, 0) ELSE ISNULL(ChiPhiPhanBo, 0) END)
                FROM #pb WHERE Loai = 'DUAN' AND DuAnId IS NOT NULL GROUP BY DuAnId HAVING SUM(CASE @CachPB WHEN 'GIO' THEN ISNULL(SoGio, 0) ELSE ISNULL(ChiPhiPhanBo, 0) END) > 0;
            END
            SET @Lui += 1;
        END
        IF NOT EXISTS (SELECT 1 FROM #cs) SET @ThCs = @Th;
    END

    -- ---------- phân bổ chi phí chung: dòng gắn đơn vị chia trong đơn vị (đơn vị chưa có cơ sở → toàn công ty) ----------
    SELECT c.DuAnId, d.DonViId, c.CoSo INTO #csd FROM #cs c JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId;
    SELECT DonViId, SUM(SoTien) Tien INTO #nhom FROM dbo.TC_CHIPHICHUNG WHERE Thang = @Th AND IsDeleted = 0 GROUP BY DonViId;
    DECLARE @Sall FLOAT = (SELECT SUM(CoSo) FROM #csd);
    CREATE TABLE #pbc (DuAnId UNIQUEIDENTIFIER, SoTien DECIMAL(18, 2));
    ;WITH e AS (SELECT n.DonViId NDv, n.Tien, c.DuAnId, c.CoSo FROM #nhom n JOIN #csd c ON n.DonViId IS NULL OR c.DonViId = n.DonViId),
          s AS (SELECT NDv, SUM(CoSo) S FROM e GROUP BY NDv)
    INSERT #pbc SELECT e.DuAnId, e.Tien * e.CoSo / s.S FROM e JOIN s ON (s.NDv = e.NDv OR (s.NDv IS NULL AND e.NDv IS NULL)) WHERE s.S > 0;
    INSERT #pbc SELECT c.DuAnId, n.Tien * c.CoSo / @Sall
    FROM #nhom n CROSS JOIN #csd c
    WHERE @Sall > 0 AND n.DonViId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM #csd x WHERE x.DonViId = n.DonViId);

    -- ---------- kết quả theo dự án ----------
    INSERT #vhDa (DuAnId, DonViId, NghiemThu, ThucThu, DoanhThu, CpTrucTiep, NhanCong, SoGio, CoSo, CpChung)
    SELECT a.DuAnId, d.DonViId, ISNULL(dt.NT, 0), ISNULL(dt.THU, 0), CASE WHEN ISNULL(dt.NT, 0) > 0 THEN dt.NT ELSE ISNULL(dt.THU, 0) END,
           ISNULL(tt.SoTien, 0), ISNULL(nc.Nc, 0), ISNULL(nc.SoGio, 0), cs.CoSo, ISNULL(pc.SoTien, 0)
    FROM (SELECT DuAnId FROM #dtda UNION SELECT DuAnId FROM #tt UNION SELECT DuAnId FROM #ncda UNION SELECT DuAnId FROM #pbc) a
    JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = a.DuAnId
    LEFT JOIN #dtda dt ON dt.DuAnId = a.DuAnId
    LEFT JOIN (SELECT DuAnId, SUM(SoTien) SoTien FROM #tt GROUP BY DuAnId) tt ON tt.DuAnId = a.DuAnId
    LEFT JOIN #ncda nc ON nc.DuAnId = a.DuAnId
    LEFT JOIN #cs cs ON cs.DuAnId = a.DuAnId
    LEFT JOIN (SELECT DuAnId, SUM(SoTien) SoTien FROM #pbc GROUP BY DuAnId) pc ON pc.DuAnId = a.DuAnId;

    INSERT #vhTong (Thang, CachPhanBo, ThangCoSo, NguonNc, CpChungTong, CpChungDaPB, SoDongCpc, NcDuAn, NcNoiBo, NcBench, SoNguoi, SoTamTinh)
    SELECT @Th, @CachPB, @ThCs, @NguonNc, ISNULL((SELECT SUM(Tien) FROM #nhom), 0), ISNULL((SELECT ROUND(SUM(SoTien), 0) FROM #pbc), 0),
           (SELECT COUNT(*) FROM dbo.TC_CHIPHICHUNG WHERE Thang = @Th AND IsDeleted = 0), @NcDuAn, @NcNoiBo, @NcBench, ISNULL(@SoNguoi, 0), ISNULL(@SoTamTinh, 0);
END
GO

/* thực thu lũy kế dự án = phiếu thu + đợt thu đã thu chưa có phiếu thu liên kết (như sp_DUAN_DieuHanhTaiChinh) */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_ThucThu (@DuAnId UNIQUEIDENTIFIER)
RETURNS DECIMAL(18, 0)
AS
BEGIN
    RETURN ISNULL((SELECT SUM(ISNULL(TongThu, 0)) FROM dbo.TAICHINH_QUANLYTHU WHERE DuAnId = @DuAnId AND ISNULL(IsDeleted, 0) = 0), 0)
         + ISNULL((SELECT SUM(ISNULL(x.SoTien, 0)) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.DuAnId = @DuAnId AND ISNULL(x.IsDeleted, 0) = 0
                   AND (x.NgayThucTe IS NOT NULL OR x.DaThanhToan = 1)
                   AND NOT EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.DotThanhToanId = x.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.Loai = 'CANTRU')), 0);
END
GO
