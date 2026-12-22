/* P1-1 đợt 2 (12/12/2026) — BẢN MỚI — sinh bằng sysmenu_chucnang_dot2_sinh.py DEV từ định nghĩa sống QUANLYDUAN_2024_DEV.
   Kèm sysmenu_chucnang_dot2_12-12.sql (chạy trước). */
SET NOCOUNT ON;
GO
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
           CAST(CASE WHEN ISNULL(d.TrangThaiDuAnId, 0) = 6 OR (ISNULL(d.TrangThaiDuAnId, 0) NOT BETWEEN 1 AND 7 AND ISNULL(d.IsActived, 1) = 0) THEN 1 ELSE 0 END AS bit) DaDong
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
               ISNULL(d.SoTien, 0) * COALESCE(d.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(d.MaTienTe, h.MaTienTe), COALESCE(d.NgayNghiemThu, d.NgayThucTe)), 1)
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
           CAST(CASE WHEN ISNULL(d.TrangThaiDuAnId, 0) = 6 OR (ISNULL(d.TrangThaiDuAnId, 0) NOT BETWEEN 1 AND 7 AND ISNULL(d.IsActived, 1) = 0) THEN 1 ELSE 0 END AS bit) DaDong,
           CAST(d.HoanThanh_NgayNghiemThu AS date) NgayNghiemThu,
           COALESCE(CAST(d.BaoHanh_DenNgay AS date), (SELECT MAX(CAST(h.BaoHanh_DenNgay AS date)) FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = d.Id AND ISNULL(h.IsDeleted, 0) = 0)) HetBaoHanh,
           CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = d.Id AND ISNULL(h.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS bit) CoHD,
           CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = d.Id AND ISNULL(h.IsDeleted, 0) = 0 AND ISNULL(h.ChuKyThueBaoThang, 0) > 0) THEN 1 ELSE 0 END AS bit) ThueBao,
           CAST(CASE WHEN d.ChuDauTuId IS NULL AND NULLIF(LTRIM(RTRIM(d.ChuDauTu)), N'') IS NULL THEN 1 ELSE 0 END AS bit) NoiBo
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
                         WHEN KetThuc IS NOT NULL AND KetThuc < @nay THEN 'TRE'
                         WHEN (KeHoach IS NOT NULL AND TienDo + 10 < KeHoach) OR (KetThuc IS NOT NULL AND KetThuc <= DATEADD(DAY, 14, @nay)) THEN 'SAP'
                         ELSE 'DUNG' END,
        GiaiDoan = CASE WHEN NoiBo = 1 THEN 'DAUTU'
                        WHEN GiaTriHD = 0 AND CoHD = 0 THEN 'CHUAHD'
                        WHEN ThueBao = 1 OR ((NgayNghiemThu IS NOT NULL OR DaDong = 1) AND HetBaoHanh >= @nay) THEN 'BAOHANH'
                        WHEN NgayNghiemThu IS NOT NULL OR DaDong = 1 THEN 'NGHIEMTHU'
                        ELSE 'DANGTH' END;

    CREATE TABLE #t (DuAnId uniqueidentifier PRIMARY KEY, DoanhThu decimal(18, 0), ChiPhi decimal(18, 0), ThucThu decimal(18, 0), ThucChi decimal(18, 0));
    IF @iXemTien = 1
    BEGIN
        INSERT #t (DuAnId) SELECT Id FROM #r;
        UPDATE t SET DoanhThu = x.S FROM #t t CROSS APPLY (SELECT SUM(ISNULL(d.SoTien, 0) * COALESCE(d.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(d.MaTienTe, h.MaTienTe), COALESCE(d.NgayNghiemThu, d.NgayThucTe)), 1)) S
            FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = d.HopDongId
            WHERE d.DuAnId = t.DuAnId AND ISNULL(d.IsDeleted, 0) = 0 AND COALESCE(d.NgayNghiemThu, d.NgayThucTe) BETWEEN @tu AND @den) x;
        UPDATE t SET ChiPhi = x.S, ThucChi = x.M FROM #t t JOIN (SELECT f.DuAnId, SUM(f.SoTien) S, SUM(CASE WHEN f.Nguon IN ('GHINHAN', 'DINHKY', 'THUCHIEN') THEN 0 ELSE f.SoTien END) M
            FROM dbo.fn_DUAN_ChiPhiThucTe(@tu, @den) f WHERE ISNULL(f.TinhVao, 1) = 1 GROUP BY f.DuAnId) x ON x.DuAnId = t.DuAnId;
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

/* ============================================================================
   QLDA › 05. Báo cáo & Thống kê — hình 26 (bổ sung) · 27 · 29 «Mô tả smartbee» (11/12/2026). CHỈ ĐỌC, không tạo bảng.
   @iLenh:
     'tonghop'  bổ sung tab Tổng hợp chung: số tệp hồ sơ / hồ sơ chưa hoàn thiện / hồ sơ sắp hết hạn theo dự án + mốc công việc 30 ngày tới
     'baocao'   danh sách báo cáo tiến độ (DUAN_BAOCAO_TIENDO) mọi dự án trong phạm vi + danh sách dự án để lọc / tạo báo cáo
     'thongke'  một dự án: tiến độ KH vs TT theo tháng, phân loại hồ sơ, chi phí / thu theo tháng, bảng chỉ tiêu KH / TT
   Phạm vi: @iToanBo (BE: XemToanBoDuAn) hoặc fn_DUAN_TrongPhamVi. Tiền chỉ khi @iXemTien (BE: CanViewProjectContract). ceo = toàn bộ.
   Nội dung báo cáo: @iXemBaoCao (BE: toàn bộ dự án hoặc quyền Xem «Tiến độ dự án»); không có → chỉ báo cáo của dự án mình chủ trì / mình lập.
   Báo cáo nháp (TrangThai 0) chỉ người lập thấy — như sp_DUAN_BaoCaoTienDo.
   Tệp hồ sơ: vw_HT_HOSO_TEP theo DuAnId, BỎ tệp cá nhân (CCCD, lương).
   ĐÃ CHẠY: DEV + PROD 11/12 ✓ (chủ dự án «Chạy PROD»)
   Phục hồi: DROP PROCEDURE dbo.sp_QLDA_BaoCaoThongKe;
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.sp_QLDA_BaoCaoThongKe
    @iUserName varchar(256), @iLenh varchar(20) = 'tonghop', @iToanBo bit = 0, @iXemTien bit = 0, @iXemBaoCao bit = 0,
    @iDuAnId uniqueidentifier = NULL, @iTuNgay date = NULL, @iDenNgay date = NULL,
    @iLoai varchar(20) = NULL, @iTrangThai varchar(10) = NULL, @iTuKhoa nvarchar(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    DECLARE @nay date = CAST(GETDATE() AS date);
    DECLARE @tu date = ISNULL(@iTuNgay, DATEFROMPARTS(YEAR(@nay), 1, 1)), @den date = ISNULL(@iDenNgay, DATEFROMPARTS(YEAR(@nay), 12, 31));
    IF @den < @tu THROW 50611, N'Khoảng ngày không hợp lệ.', 1;
    IF dbo.fn_HT_LaCeoDonVi(@iUserName) = 1 OR dbo.fn_HT_CoChucNang(@iUserName, 'duan_moiduancontroller') = 1 SELECT @iToanBo = 1, @iXemTien = 1, @iXemBaoCao = 1;
    IF @iToanBo = 1 SET @iXemBaoCao = 1;
    SET @iLenh = LOWER(ISNULL(@iLenh, 'tonghop'));
    DECLARE @toi uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @k nvarchar(210) = N'%' + NULLIF(LTRIM(RTRIM(@iTuKhoa)), N'') + N'%';

    /* dự án trong phạm vi */
    SELECT d.Id, d.MaDuAn, d.TenDuAn, d.NguoiChuTriId
    INTO #pv FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND (@iToanBo = 1 OR dbo.fn_DUAN_TrongPhamVi(@iUserName, d.Id) = 1)
      AND (@iDuAnId IS NULL OR d.Id = @iDuAnId);
    CREATE UNIQUE CLUSTERED INDEX ix ON #pv (Id);

    /* tệp hồ sơ của dự án, gom nhóm hiển thị (bỏ tệp cá nhân) */
    IF @iLenh IN ('tonghop', 'thongke')
        SELECT t.DuAnId,
               CASE WHEN t.Nguon IN ('VIEC', 'LOI', 'HOSO', 'YEUCAU') THEN N'Kỹ thuật – công việc'
                    WHEN t.Nguon IN ('DNTT', 'DNTTCT', 'TTTU', 'TTTUCT', 'TAMUNG', 'CHUNGTU', 'CHI', 'THU', 'CPCAY', 'CPTUCHI') THEN N'Tài chính – thanh toán'
                    WHEN t.Nguon = 'VANBAN' THEN N'Văn bản – pháp lý'
                    WHEN t.Nguon = 'CHAMCONG' THEN N'Chấm công hiện trường'
                    ELSE N'Khác' END Nhom
        INTO #tep FROM dbo.vw_HT_HOSO_TEP t JOIN #pv p ON p.Id = t.DuAnId
        WHERE ISNULL(t.Nguon, '') NOT IN ('CCCD', 'LUONGCT', 'KTLUONG');

    IF @iLenh = 'tonghop'
    BEGIN
        /* 1. số liệu hồ sơ theo dự án */
        SELECT CAST(p.Id AS varchar(36)) DuAnId,
               (SELECT COUNT(*) FROM #tep t WHERE t.DuAnId = p.Id) SoTep,
               (SELECT COUNT(*) FROM dbo.DUAN_HOSO_THEODOI h WHERE h.DuAnId = p.Id AND ISNULL(h.TrangThai, '') NOT IN ('HT')) HoSoChuaHT,
               (SELECT COUNT(*) FROM dbo.DUAN_HOSO_THEODOI h WHERE h.DuAnId = p.Id AND ISNULL(h.TrangThai, '') NOT IN ('HT') AND h.HanHoanThanh < @nay) HoSoQuaHan,
               (SELECT COUNT(*) FROM dbo.DUAN_HOSO_HAN h WHERE h.DuAnId = p.Id AND ISNULL(h.VinhVien, 0) = 0 AND h.HanSuDung BETWEEN @nay AND DATEADD(DAY, 30, @nay)) HoSoDenHan
        FROM #pv p;
        /* 2. mốc công việc 30 ngày tới (việc lá chưa hoàn thành) */
        SELECT TOP 40 CAST(c.Id AS varchar(36)) Id, c.TenCongViec, CAST(c.DuAnId AS varchar(36)) DuAnId, p.MaDuAn, p.TenDuAn,
               CAST(c.DuKienDenNgay AS date) Han, LTRIM(ISNULL(t.HoLot, '') + ' ' + ISNULL(t.Ten, '')) NguoiThucHien
        FROM dbo.DUAN_QUANLYCONGVIEC c JOIN #pv p ON p.Id = c.DuAnId
        LEFT JOIN dbo.TAIKHOAN t ON t.Id = c.NguoiThucHienId
        WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.TrangThaiId, 0) <> 6
          AND CAST(c.DuKienDenNgay AS date) BETWEEN @nay AND DATEADD(DAY, 30, @nay)
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = c.Id AND ISNULL(x.IsDeleted, 0) = 0)
        ORDER BY c.DuKienDenNgay, p.MaDuAn;
        RETURN;
    END

    IF @iLenh = 'baocao'
    BEGIN
        SELECT TOP 500 CAST(b.Id AS varchar(36)) Id, CAST(b.DuAnId AS varchar(36)) DuAnId, p.MaDuAn, p.TenDuAn, ISNULL(b.Loai, 'TUAN') Loai,
               b.TuNgay, b.DenNgay, CAST(b.TienDo AS decimal(9, 1)) TienDo, b.DanhGia,
               CASE WHEN ISNULL(b.TrangThai, 1) = 0 THEN 'NHAP' WHEN b.NgayXem IS NULL THEN 'CHO' ELSE 'DAXEM' END TrangThai,
               b.NgayXem, COALESCE(NULLIF(LTRIM(ISNULL(tx.HoLot, '') + ' ' + ISNULL(tx.Ten, '')), ''), b.NguoiXem) NguoiXem,
               COALESCE(NULLIF(LTRIM(ISNULL(tt.HoLot, '') + ' ' + ISNULL(tt.Ten, '')), ''), b.NguoiTao) NguoiLap,
               ISNULL(b.NgaySua, b.NgayTao) NgayCapNhat, b.NoiDung, b.KhoKhan, b.KeHoachTiep, b.KhoiLuong
        FROM dbo.DUAN_BAOCAO_TIENDO b JOIN #pv p ON p.Id = b.DuAnId
        LEFT JOIN dbo.TAIKHOAN tt ON tt.UserName = b.NguoiTao AND ISNULL(tt.IsDeleted, 0) = 0
        LEFT JOIN dbo.TAIKHOAN tx ON tx.UserName = b.NguoiXem AND ISNULL(tx.IsDeleted, 0) = 0
        WHERE ISNULL(b.IsDeleted, 0) = 0
          AND (ISNULL(b.TrangThai, 1) <> 0 OR b.NguoiTao = @iUserName)
          AND (@iXemBaoCao = 1 OR p.NguoiChuTriId = @toi OR b.LeaderId = @toi OR b.NguoiTao = @iUserName)
          AND (@iLoai IS NULL OR ISNULL(b.Loai, 'TUAN') = @iLoai)
          AND ISNULL(b.TuNgay, CAST(b.NgayTao AS date)) <= @den AND ISNULL(b.DenNgay, CAST(b.NgayTao AS date)) >= @tu
          AND (@iTrangThai IS NULL OR @iTrangThai = CASE WHEN ISNULL(b.TrangThai, 1) = 0 THEN 'NHAP' WHEN b.NgayXem IS NULL THEN 'CHO' ELSE 'DAXEM' END)
          AND (@k IS NULL OR p.MaDuAn LIKE @k COLLATE Latin1_General_CI_AI OR p.TenDuAn LIKE @k COLLATE Latin1_General_CI_AI
               OR b.NoiDung LIKE @k COLLATE Latin1_General_CI_AI OR b.NguoiTao LIKE @k COLLATE Latin1_General_CI_AI)
        ORDER BY ISNULL(b.DenNgay, CAST(b.NgayTao AS date)) DESC, ISNULL(b.NgaySua, b.NgayTao) DESC;
        SELECT CAST(Id AS varchar(36)) Id, MaDuAn, TenDuAn FROM #pv ORDER BY MaDuAn;
        SELECT @iXemBaoCao XemBaoCao;
        RETURN;
    END

    IF @iLenh = 'thongke'
    BEGIN
        IF @iDuAnId IS NULL THROW 50612, N'Chọn dự án.', 1;
        IF NOT EXISTS (SELECT 1 FROM #pv) THROW 50613, N'Bạn không có quyền xem dự án này.', 1;
        IF DATEDIFF(MONTH, @tu, @den) > 35 THROW 50614, N'Khoảng thời gian tối đa 36 tháng.', 1;
        DECLARE @bd date, @kt date, @gthd decimal(18, 0), @tdNhap float;
        SELECT @bd = CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date), @kt = CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date),
               @gthd = CAST(ISNULL(d.GiaTriHD, 0) AS decimal(18, 0)), @tdNhap = ISNULL(d.TienDo, 0)
        FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @iDuAnId;

        /* việc lá của dự án */
        SELECT c.Id, CAST(c.NgayHoanThanh AS date) Xong, ISNULL(c.TrangThaiId, 0) TrangThaiId, c.NguoiThucHienId,
               CAST(COALESCE(c.ThucTeTuNgay, c.DuKienTuNgay, c.NgayTao) AS date) Tu, CAST(COALESCE(c.ThucTeDenNgay, c.NgayHoanThanh, c.DuKienDenNgay, c.NgayTao) AS date) Den
        INTO #cv FROM dbo.DUAN_QUANLYCONGVIEC c
        WHERE c.DuAnId = @iDuAnId AND ISNULL(c.IsDeleted, 0) = 0
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = c.Id AND ISNULL(x.IsDeleted, 0) = 0);
        DECLARE @tongCv int = (SELECT COUNT(*) FROM #cv);

        /* tháng trong khoảng */
        ;WITH m AS (SELECT DATEFROMPARTS(YEAR(@tu), MONTH(@tu), 1) T UNION ALL SELECT DATEADD(MONTH, 1, T) FROM m WHERE DATEADD(MONTH, 1, T) <= @den)
        SELECT T, CASE WHEN EOMONTH(T) > @den THEN @den ELSE EOMONTH(T) END C INTO #m FROM m OPTION (MAXRECURSION 40);

        CREATE TABLE #cp (Ngay date, SoTien decimal(18, 0));
        IF @iXemTien = 1
            INSERT #cp SELECT f.Ngay, f.SoTien FROM dbo.fn_DUAN_ChiPhiThucTe(@tu, @den) f WHERE f.DuAnId = @iDuAnId AND ISNULL(f.TinhVao, 1) = 1;

        /* 1. thông tin */
        SELECT CAST(p.Id AS varchar(36)) Id, p.MaDuAn, p.TenDuAn, @bd BatDau, @kt KetThuc, CASE WHEN @iXemTien = 1 THEN @gthd END GiaTriHD, @iXemTien XemTien, @tongCv SoViec
        FROM #pv p;

        /* 2. theo tháng */
        SELECT m.T Thang,
               CAST(CASE WHEN @kt IS NULL OR @bd IS NULL OR @kt <= @bd THEN NULL WHEN m.C >= @kt THEN 100.0 WHEN m.C <= @bd THEN 0.0
                         ELSE 100.0 * DATEDIFF(DAY, @bd, m.C) / DATEDIFF(DAY, @bd, @kt) END AS decimal(9, 1)) KeHoach,
               (SELECT TOP 1 CAST(r.TienDo AS decimal(9, 1)) FROM dbo.DUAN_BAOCAO_TIENDO r
                 WHERE r.DuAnId = @iDuAnId AND ISNULL(r.IsDeleted, 0) = 0 AND ISNULL(r.TrangThai, 1) <> 0 AND r.TienDo IS NOT NULL
                   AND ISNULL(r.DenNgay, CAST(r.NgayTao AS date)) <= m.C ORDER BY ISNULL(r.DenNgay, r.NgayTao) DESC, r.NgayTao DESC) TienDoBaoCao,
               CAST(CASE WHEN @tongCv = 0 THEN NULL ELSE 100.0 * (SELECT COUNT(*) FROM #cv c WHERE c.TrangThaiId = 6 AND ISNULL(c.Xong, c.Den) <= m.C) / @tongCv END AS decimal(9, 1)) TienDoCongViec,
               CASE WHEN @iXemTien = 1 THEN ISNULL((SELECT SUM(SoTien) FROM #cp WHERE Ngay BETWEEN m.T AND m.C), 0) END ChiPhi,
               CASE WHEN @iXemTien = 1 THEN ISNULL((SELECT SUM(ISNULL(x.SoTien, 0)) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.DuAnId = @iDuAnId AND ISNULL(x.IsDeleted, 0) = 0
                                                     AND CAST(x.NgayDuKien AS date) BETWEEN m.T AND m.C), 0) END ThuKeHoach,
               CASE WHEN @iXemTien = 1 THEN ISNULL((SELECT SUM(ISNULL(x.SoTien, 0)) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.DuAnId = @iDuAnId AND ISNULL(x.IsDeleted, 0) = 0
                                                     AND (x.NgayThucTe IS NOT NULL OR x.DaThanhToan = 1) AND CAST(COALESCE(x.NgayThucTe, x.NgayDuKien) AS date) BETWEEN m.T AND m.C), 0)
                                          + ISNULL((SELECT SUM(ISNULL(q.TongThu, 0)) FROM dbo.TAICHINH_QUANLYTHU q WHERE q.DuAnId = @iDuAnId AND ISNULL(q.IsDeleted, 0) = 0
                                                     AND CAST(COALESCE(q.NgayChungTu, q.NgayTao) AS date) BETWEEN m.T AND m.C), 0) END ThucThu
        FROM #m m ORDER BY m.T;

        /* 3. phân loại hồ sơ */
        SELECT Nhom, COUNT(*) SoTep FROM #tep GROUP BY Nhom ORDER BY COUNT(*) DESC;

        /* 4. chỉ tiêu KH / TT trong khoảng */
        DECLARE @tdTT decimal(9, 1) = (SELECT TOP 1 CAST(r.TienDo AS decimal(9, 1)) FROM dbo.DUAN_BAOCAO_TIENDO r
                                        WHERE r.DuAnId = @iDuAnId AND ISNULL(r.IsDeleted, 0) = 0 AND ISNULL(r.TrangThai, 1) <> 0 AND r.TienDo IS NOT NULL
                                          AND ISNULL(r.DenNgay, CAST(r.NgayTao AS date)) <= @den ORDER BY ISNULL(r.DenNgay, r.NgayTao) DESC, r.NgayTao DESC);
        IF @tdTT IS NULL AND @tongCv > 0 SET @tdTT = CAST(100.0 * (SELECT COUNT(*) FROM #cv WHERE TrangThaiId = 6 AND ISNULL(Xong, Den) <= @den) / @tongCv AS decimal(9, 1));
        IF @tdTT IS NULL SET @tdTT = @tdNhap;
        DECLARE @mocTD date = CASE WHEN @den > @nay THEN @nay ELSE @den END;
        DECLARE @tdKH decimal(9, 1) = CASE WHEN @kt IS NULL OR @bd IS NULL OR @kt <= @bd THEN NULL WHEN @mocTD >= @kt THEN 100.0 WHEN @mocTD <= @bd THEN 0.0
                                           ELSE 100.0 * DATEDIFF(DAY, @bd, @mocTD) / DATEDIFF(DAY, @bd, @kt) END;
        DECLARE @dtTT decimal(18, 0), @cpKH decimal(18, 0), @cpTT decimal(18, 0);
        IF @iXemTien = 1
        BEGIN
            SELECT @dtTT = ISNULL(SUM(ISNULL(d.SoTien, 0) * COALESCE(d.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(d.MaTienTe, h.MaTienTe), COALESCE(d.NgayNghiemThu, d.NgayThucTe)), 1)), 0)
            FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = d.HopDongId
            WHERE d.DuAnId = @iDuAnId AND ISNULL(d.IsDeleted, 0) = 0 AND COALESCE(d.NgayNghiemThu, d.NgayThucTe) BETWEEN @tu AND @den;
            SELECT TOP 1 @cpKH = CAST(k.TongChiPhiKeHoach AS decimal(18, 0)) FROM dbo.DUAN_KEHOACH_CHIPHI k
            WHERE k.DuAnId = @iDuAnId AND ISNULL(k.IsDeleted, 0) = 0 ORDER BY k.NgayTao DESC;
            SELECT @cpTT = ISNULL(SUM(SoTien), 0) FROM #cp;
        END
        DECLARE @ct TABLE (Thu int, Ma varchar(10), ChiTieu nvarchar(100), DonVi nvarchar(20), KeHoach decimal(18, 1), ThucTe decimal(18, 1));
        INSERT @ct VALUES (1, 'TIENDO', N'Tiến độ', N'%', @tdKH, @tdTT);
        IF @iXemTien = 1
            INSERT @ct VALUES (2, 'DOANHTHU', N'Doanh thu (nghiệm thu)', N'đ', NULLIF(@gthd, 0), @dtTT),
                              (3, 'CHIPHI', N'Chi phí', N'đ', @cpKH, @cpTT),
                              (4, 'LOINHUAN', N'Lợi nhuận', N'đ', NULLIF(@gthd, 0) - @cpKH, @dtTT - @cpTT);
        INSERT @ct VALUES
            (5, 'NHANSU', N'Nhân sự (phân công · có làm việc trong kỳ)', N'người',
                (SELECT COUNT(DISTINCT NhanSuId) FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU WHERE DuAnId = @iDuAnId AND ISNULL(IsDeleted, 0) = 0),
                (SELECT COUNT(DISTINCT NguoiThucHienId) FROM #cv WHERE NguoiThucHienId IS NOT NULL AND Tu <= @den AND Den >= @tu)),
            (6, 'LAODONG', N'Lao động chấm công trong kỳ', N'người', NULL,
                (SELECT COUNT(DISTINCT NhanSuId) FROM dbo.CHAMCONGNHANSUCHINHLY WHERE DuAnId = @iDuAnId AND ISNULL(IsDeleted, 0) = 0 AND CAST(NgayChamCong AS date) BETWEEN @tu AND @den)),
            (7, 'TAISAN', N'Máy móc, tài sản đang ở dự án', N'cái', NULL,
                (SELECT COUNT(*) FROM dbo.THONGTINTAISAN WHERE DuAnHienTaiId = @iDuAnId AND ISNULL(IsDeleted, 0) = 0)),
            (8, 'CONGVIEC', N'Công việc hoàn thành / tổng', N'việc', @tongCv,
                (SELECT COUNT(*) FROM #cv WHERE TrangThaiId = 6));
        SELECT Ma, ChiTieu, DonVi, KeHoach, ThucTe FROM @ct ORDER BY Thu;
        RETURN;
    END
    ;THROW 50610, N'Lệnh không hợp lệ.', 1;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_QLDA_ThongTinThem
    @iUserName varchar(256), @iLenh varchar(10), @iDuAnId uniqueidentifier, @iDichVu nvarchar(400) = NULL, @iPhongBanId uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF @iLenh = 'luu'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND ISNULL(IsDeleted, 0) = 0) THROW 50621, N'Không tìm thấy dự án.', 1;
        IF dbo.fn_HT_LaCeoDonVi(@iUserName) = 0 AND dbo.fn_HT_CoChucNang(@iUserName, 'duan_moiduancontroller') = 0 AND dbo.fn_DUAN_TrongPhamVi(@iUserName, @iDuAnId) = 0 THROW 50622, N'Bạn không có quyền cập nhật dự án này.', 1;
        SET @iDichVu = NULLIF(LTRIM(RTRIM(@iDichVu)), N'');
        BEGIN TRAN;
        INSERT dbo.DUAN_QUANLYDUAN_THONGTINTHEM_LS (DuAnId, DichVuCu, PhongBanIdCu, DichVuMoi, PhongBanIdMoi, Nguoi)
        SELECT @iDuAnId, t.DichVu, t.PhongBanId, @iDichVu, @iPhongBanId, @iUserName
        FROM (SELECT 1 x) a LEFT JOIN dbo.DUAN_QUANLYDUAN_THONGTINTHEM t ON t.DuAnId = @iDuAnId
        WHERE ISNULL(t.DichVu, N'') <> ISNULL(@iDichVu, N'') OR ISNULL(t.PhongBanId, '00000000-0000-0000-0000-000000000000') <> ISNULL(@iPhongBanId, '00000000-0000-0000-0000-000000000000');
        MERGE dbo.DUAN_QUANLYDUAN_THONGTINTHEM AS d USING (SELECT @iDuAnId DuAnId) s ON d.DuAnId = s.DuAnId
        WHEN MATCHED THEN UPDATE SET DichVu = @iDichVu, PhongBanId = @iPhongBanId, NguoiCapNhat = @iUserName, NgayCapNhat = GETDATE()
        WHEN NOT MATCHED THEN INSERT (DuAnId, DichVu, PhongBanId, NguoiCapNhat) VALUES (@iDuAnId, @iDichVu, @iPhongBanId, @iUserName);
        COMMIT;
    END
    SELECT CAST(t.DuAnId AS varchar(36)) DuAnId, t.DichVu, CAST(t.PhongBanId AS varchar(36)) PhongBanId, t.NguoiCapNhat, t.NgayCapNhat
    FROM dbo.DUAN_QUANLYDUAN_THONGTINTHEM t WHERE t.DuAnId = @iDuAnId;
END
GO

/* 09/12/2026 gộp lại (hồi quy 08/12): fn_CL_CHAMNHANH_Quyen ← uq_chamcong_nhieucap_06-12 → quyen_hieuluc_sp_nghiepvu_07-12 */
CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMNHANH_Quyen (@iNguoi NVARCHAR(100), @iDuAnId UNIQUEIDENTIFIER)
RETURNS TINYINT
AS
BEGIN
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    IF @u = N'' RETURN 0;
    IF dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_CoChucNang(@u, 'chamcongchinhly_moiduancontroller') = 1 RETURN 15;
    DECLARE @ns UNIQUEIDENTIFIER, @vt UNIQUEIDENTIFIER, @m TINYINT = 0, @HomNay DATE = CAST(GETDATE() AS DATE);
    IF @u LIKE N'ns:%' SET @ns = TRY_CONVERT(UNIQUEIDENTIFIER, SUBSTRING(@u, 4, 36));
    ELSE
    BEGIN
        SELECT TOP 1 @vt = VaiTroId, @ns = NhanSuId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1;
        IF @vt IS NOT NULL
            -- 07/12: quyền HIỆU LỰC (vai trò ∪ nhóm ∪ cấp thêm − hạn chế riêng), không chỉ vai trò chính
            SELECT @m = @m | CASE WHEN x.q & 23 <> 0 THEN 1 ELSE 0 END | CASE WHEN x.q & 6 <> 0 THEN 2 ELSE 0 END | CASE WHEN x.q & 16 = 16 THEN 4 ELSE 0 END
            FROM (SELECT dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'chamcongchinhlycontroller') | dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'chamcongnhansuchinhlycontroller') AS q) x;
    END
    /* 04/12: CHỈ người được CEO PHÂN CÔNG (CL_CHAMNHANH_QUANLY: từng dự án hoặc tất cả dự án) mới thấy dự án.
       Phân quyền chức năng (PHANQUYEN) chỉ quyết định thao tác (chấm hộ / duyệt) trên dự án đã được phân công. */
    IF @ns IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @ns AND q.TrangThai = 1
                                    AND (@iDuAnId IS NULL OR q.DuAnId IS NULL OR q.DuAnId = @iDuAnId)
                                    AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HomNay) = 1)) RETURN 0;
    SELECT @m = ISNULL(@m, 0) | ISNULL(MAX(CASE WHEN q.Quyen & 2 = 2 THEN 3 ELSE 1 END), 0) | ISNULL(MAX(q.Quyen & 4), 0)
              | CASE WHEN @u LIKE N'ns:%' THEN 0 ELSE ISNULL(MAX(q.Quyen & 8), 0) END
    FROM dbo.CL_CHAMNHANH_QUANLY q
    WHERE q.NhanSuId = @ns AND q.TrangThai = 1 AND (q.DuAnId IS NULL OR q.DuAnId = @iDuAnId OR @iDuAnId IS NULL)
      AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HomNay) = 1);
    RETURN ISNULL(@m, 0);
END
GO

/* =====================================================================================================================
   phamvi_chiphancong_bm12_10-12.sql (10/12/2026) — PHẠM VI DỰ ÁN cho người chỉ có màn Chấm công lao động nhờ «Nhóm · Quản lý chấm công dự án»
   Phát hiện khi rà thaoltt88: sổ «Chấm công dự án» (sp_CL_BM12) không xét dự án → thấy + sửa sổ MỌI dự án. Chủ dự án đã chọn «Chỉ dự án được giao»
   (cùng quyết định với fn_CL_SL_Quyen_nhomqlcc_10-12.sql). Người có quyền màn từ vai trò chính / nhóm khác / cấp thêm riêng / ceo: KHÔNG đổi.
   Sao lưu: BM12/_saoluu_sp_CL_BM12_truoc_phamvi_10-12.sql (md5 2B5BB33C DEV = PROD). Phục hồi: chạy tệp sao lưu (CREATE → CREATE OR ALTER), DROP FUNCTION dbo.fn_CL_PhamViChiPhanCong.
   + BE ChamCongNhanSuDuAnController.PhamVi.cs (lưới chấm công sản lượng: đọc/ghi/xoá + ô chọn dự án) dùng cùng hàm — BE cũ vẫn chạy.
   PROD giả lập 10/12: chỉ thaoltt88 = 1.
   Đã chạy: DEV 10/12 ✓ (thaoltt88: sổ dự án giao OK, dự án khác chặn 51210, danh sách 1 dự án; sontc/ceo 59 dự án như cũ) · PROD — CHƯA (chờ «chạy PROD»)
   ===================================================================================================================== */
CREATE OR ALTER FUNCTION dbo.fn_CL_PhamViChiPhanCong (@iNguoi NVARCHAR(100))
RETURNS BIT
AS
BEGIN
    /* 1 = tài khoản (không phải ceo) chỉ có quyền màn Chấm công lao động / Chấm công sản lượng nhờ «Nhóm · Quản lý chấm công dự án»
           → dữ liệu chỉ trong dự án được phân công (CL_CHAMNHANH_QUANLY). 0 = như cũ. */
    DECLARE @Id UNIQUEIDENTIFIER, @Vt UNIQUEIDENTIFIER;
    SELECT TOP 1 @Id = Id, @Vt = VaiTroId FROM dbo.TAIKHOAN
    WHERE UserName = LTRIM(RTRIM(ISNULL(@iNguoi, N''))) AND ISNULL(@iNguoi, N'') NOT LIKE N'ns:%' AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1;
    IF @Id IS NULL RETURN 0;
    IF dbo.fn_HT_LaCeoDonVi(@iNguoi) = 1 OR dbo.fn_HT_QuyenRieng_MienTru(@iNguoi) = 1 OR dbo.fn_HT_CoChucNang(@iNguoi, 'chamcongchinhly_moiduancontroller') = 1 RETURN 0;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_HT_NhomQuyen_CongDon(@Id) n JOIN dbo.VAITRO v ON v.Id = n.VaiTroId WHERE v.TenGoi = N'Nhóm · Quản lý chấm công dự án') RETURN 0;
    IF EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @Vt AND p.IsXem = 1
                 AND p.ControllerName IN ('chamcongchinhlycontroller', 'chamcongnhansuchinhlycontroller'))
       OR EXISTS (SELECT 1 FROM dbo.fn_HT_NhomQuyen_CongDon(@Id) n JOIN dbo.PHANQUYEN p ON p.VaiTroId = n.VaiTroId JOIN dbo.VAITRO v ON v.Id = n.VaiTroId
                  WHERE p.IsXem = 1 AND p.ControllerName IN ('chamcongchinhlycontroller', 'chamcongnhansuchinhlycontroller')
                    AND v.TenGoi <> N'Nhóm · Quản lý chấm công dự án')
       OR EXISTS (SELECT 1 FROM dbo.fn_HT_QuyenRieng_Them(@Id) h WHERE (h.MaThem & 1) = 1
                    AND h.ControllerName IN ('chamcongchinhlycontroller', 'chamcongnhansuchinhlycontroller'))
        RETURN 0;
    RETURN 1;
END
GO

/* =====================================================================================================================
   08/12/2026 — BƯỚC 5 «Dữ liệu chấm công lao động»: KHOÁ THEO «DỰ ÁN CỦA TÔI» KHI KHÔNG CHỌN DỰ ÁN
   Yêu cầu chủ dự án: trong module Chấm công – Sản lượng, mỗi màn chỉ hiện dự án người dùng được giao quản lý chấm công.
   Trước nay sp_CHAMCONGCHINHLY_GetListPaging khi @iDuAnId = NULL (ô «Tất cả dự án») trả về MỌI dự án → lỗ hổng cho
   người quản lý chấm công chỉ phụ trách vài dự án.
   CHÍNH SÁCH (an toàn, không phá kế toán toàn quyền):
     - Thêm tham số @iUserName NVARCHAR(100) = NULL (đặt TRƯỚC @oTotalRow; truyền theo tên ở service).
     - CHỈ lọc khi: @iDuAnId IS NULL  VÀ  @iUserName không rỗng  VÀ  dbo.fn_HT_LaCeoDonVi(@iUserName) = 0
       VÀ người dùng CÓ overlay quản lý chấm công còn hiệu lực (CL_CHAMNHANH_QUANLY).
       → chỉ giữ lượt thuộc dự án họ quản lý (q.DuAnId = dự án, hoặc q.DuAnId IS NULL = quản lý mọi dự án → vẫn thấy tất cả).
     - ceo/admin (fn_HT_LaCeo=1) và người KHÔNG có overlay (kế toán thường) → KHÔNG đổi, thấy toàn bộ như trước.
     - Chọn một dự án cụ thể (@iDuAnId != NULL) → giữ nguyên nhánh cũ.
   LƯU Ý: dùng chung fn_HT_LaCeo + fn_CL_CHAMNHANH_QL_HopLe (đã có, dùng trong sp_CL_DUAN_CuaToi).
   Reversible: bỏ khối «08/12» là về hành vi cũ. CREATE OR ALTER — chạy y hệt DEV + PROD.
   DEV: ĐÃ CHẠY 08/12. PROD: CHƯA — chỉ khi chủ dự án nói rõ «Chạy lên PROD» (chạy SQL PROD TRƯỚC khi deploy BE truyền @iUserName).
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE [dbo].[sp_CHAMCONGCHINHLY_GetListPaging]
    @iTuNgay      DATETIME = NULL,
    @iDenNgay     DATETIME = NULL,
    @iTextSearch  NVARCHAR(4000),
    @iPageIndex   INT,
    @iRowsPerPage INT,
    @iDuAnId      UNIQUEIDENTIFIER = NULL,   -- 06/12: lọc dự án (NULL = tất cả)
    @iUserName    NVARCHAR(100) = NULL,      -- 08/12: lọc theo «dự án của tôi» khi là quản lý chấm công (không phải ceo)
    @oTotalRow    BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @CaVao TIME = '08:00', @CaRa TIME = '17:15';
    SELECT TOP 1 @CaVao = ISNULL(ThoiGianBatDau, @CaVao), @CaRa = ISNULL(ThoiGianKetThuc, @CaRa)
    FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1
    ORDER BY CASE WHEN KyHieu = 'HC' THEN 0 ELSE 1 END, NgayTao;

    -- 1) dữ liệu giờ vào/ra thật (máy chấm công / nhập file) — như trước
    SELECT DL.Id, DL.NhanSuId, DL.MaNhanSu, DL.Ngay, DL.GioVao, DL.GioRa, DL.NgayTao, DL.NguoiTao, DL.NgaySua, DL.NguoiSua,
           DL.NgayXoa, DL.NguoiXoa, DL.IsDeleted, DL.CCCD, ns.HoTen, CAST(N'Máy chấm công / nhập file' AS NVARCHAR(400)) AS Nguon,
           CAST(NULL AS NVARCHAR(400)) AS MaDuAn   -- 06/12
    INTO #TEMP
    FROM CHINHLY_DULIEUCHAMCONG DL
    LEFT JOIN dbo.THONGTINNHANSU AS ns ON ns.Id = DL.NhanSuId AND ns.IsDeleted = 0
    WHERE ISNULL(DL.IsDeleted, 0) = 0
      AND (ISNULL(@iTextSearch, '') = '' OR DL.MaNhanSu LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI OR ns.HoTen LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI OR DL.CCCD LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI)
      AND (@iTuNgay IS NULL OR CAST(DL.Ngay AS DATE) >= CAST(@iTuNgay AS DATE))
      AND (@iDenNgay IS NULL OR CAST(DL.Ngay AS DATE) <= CAST(@iDenNgay AS DATE));

    -- 2) có sản lượng / giờ công ở «Chấm công nhân sự chỉnh lý» mà chưa có giờ vào/ra → chấm công theo ca
    INSERT #TEMP
    SELECT CAST(MIN(CAST(c.Id AS CHAR(36))) AS UNIQUEIDENTIFIER), c.NhanSuId, ISNULL(MAX(ns.MaNhanSu), N''), CAST(CAST(c.NgayChamCong AS DATE) AS DATETIME),
           CAST(CAST(c.NgayChamCong AS DATE) AS DATETIME) + CAST(@CaVao AS DATETIME), CAST(CAST(c.NgayChamCong AS DATE) AS DATETIME) + CAST(@CaRa AS DATETIME),
           ISNULL(MIN(c.NgayTao), GETDATE()), N'theo-ca', ISNULL(MAX(c.NgaySua), ISNULL(MIN(c.NgayTao), GETDATE())), ISNULL(MAX(c.NguoiSua), N'theo-ca'), NULL, NULL, CAST(0 AS BIT), MAX(ns.CCCD), MAX(ns.HoTen),
           LEFT(N'Theo ca (có sản lượng: ' + STRING_AGG(CAST(d.MaDuAn AS NVARCHAR(MAX)), N', ') WITHIN GROUP (ORDER BY d.MaDuAn) + N')', 400),
           CAST(NULL AS NVARCHAR(400))
    FROM dbo.CHAMCONGNHANSUCHINHLY c
    JOIN dbo.THONGTINNHANSU ns ON ns.Id = c.NhanSuId AND ns.IsDeleted = 0
    LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId
    WHERE c.IsDeleted = 0
      AND EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v WHERE v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                  AND ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0) + ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) > 0)
      AND NOT EXISTS (SELECT 1 FROM #TEMP t WHERE (t.NhanSuId = c.NhanSuId OR (NULLIF(t.CCCD, N'') IS NOT NULL AND t.CCCD = ns.CCCD)) AND CAST(t.Ngay AS DATE) = CAST(c.NgayChamCong AS DATE))   -- dữ liệu máy có thể chỉ có CCCD
      AND (ISNULL(@iTextSearch, '') = '' OR ns.MaNhanSu LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI OR ns.HoTen LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI OR ns.CCCD LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI)
      AND (@iTuNgay IS NULL OR CAST(c.NgayChamCong AS DATE) >= CAST(@iTuNgay AS DATE))
      AND (@iDenNgay IS NULL OR CAST(c.NgayChamCong AS DATE) <= CAST(@iDenNgay AS DATE))
    GROUP BY c.NhanSuId, CAST(c.NgayChamCong AS DATE);

    -- 3) 06/12: dự án của từng lượt (xem đầu tệp) + nhãn nguồn chấm nhanh / QR
    SELECT t.Id, CAST(t.Ngay AS DATE) AS Ngay,
           ISNULL(t.NhanSuId, (SELECT TOP 1 x.Id FROM dbo.THONGTINNHANSU x WHERE x.IsDeleted = 0 AND NULLIF(t.CCCD, N'') IS NOT NULL AND x.CCCD = t.CCCD ORDER BY x.NgayTao)) AS NsId
    INTO #LUOT FROM #TEMP t;

    CREATE TABLE #DA (Id UNIQUEIDENTIFIER NOT NULL, DuAnId UNIQUEIDENTIFIER NOT NULL);
    INSERT #DA (Id, DuAnId)
    SELECT DISTINCT u.Id, x.DuAnId
    FROM #LUOT u
    CROSS APPLY (
        SELECT l.DuAnId FROM dbo.CL_CHAMNHANH_LOG l
        WHERE l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA') AND l.DuAnId IS NOT NULL
          AND (l.DuLieuChamCongId = u.Id OR (u.NsId IS NOT NULL AND l.NhanSuId = u.NsId AND l.Ngay = u.Ngay))
        UNION
        SELECT n.DuAnId FROM dbo.CL_CHAMNHANH_NGAY n
        WHERE u.NsId IS NOT NULL AND n.NhanSuId = u.NsId AND n.Ngay = u.Ngay AND ISNULL(n.TrangThai, 0) <> 9 AND n.DuAnId IS NOT NULL
        UNION
        SELECT c.DuAnId FROM dbo.CHAMCONGNHANSUCHINHLY c
        WHERE u.NsId IS NOT NULL AND c.NhanSuId = u.NsId AND c.IsDeleted = 0 AND c.DuAnId IS NOT NULL AND CAST(c.NgayChamCong AS DATE) = u.Ngay
          AND EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v WHERE v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                      AND ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0) + ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) > 0)
    ) x;

    IF @iDuAnId IS NOT NULL
        DELETE t FROM #TEMP t WHERE NOT EXISTS (SELECT 1 FROM #DA a WHERE a.Id = t.Id AND a.DuAnId = @iDuAnId);

    /* 08/12/2026: khong chon du an + nguoi dung la QUAN LY CHAM CONG DU AN (khong phai ceo) -> chi giu lot thuoc du an ho quan ly.
       ceo/admin + nguoi khong co overlay giu nguyen toan bo. */
    IF @iDuAnId IS NULL AND NULLIF(LTRIM(RTRIM(ISNULL(@iUserName, N''))), N'') IS NOT NULL AND dbo.fn_HT_LaCeoDonVi(@iUserName) = 0 AND dbo.fn_HT_CoChucNang(@iUserName, 'chamcongchinhly_moiduancontroller') = 0
    BEGIN
        DECLARE @nsQL UNIQUEIDENTIFIER = (SELECT TOP 1 NhanSuId FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1);
        DECLARE @HnQL DATE = CAST(GETDATE() AS DATE);
        IF @nsQL IS NOT NULL AND EXISTS (
                SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q
                WHERE q.NhanSuId = @nsQL AND q.TrangThai = 1
                  AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HnQL) = 1))
            DELETE t FROM #TEMP t
            WHERE NOT EXISTS (
                SELECT 1 FROM #DA a
                WHERE a.Id = t.Id
                  AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q
                              WHERE q.NhanSuId = @nsQL AND q.TrangThai = 1
                                AND (q.DuAnId IS NULL OR q.DuAnId = a.DuAnId)
                                AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HnQL) = 1)));
    END

    UPDATE t SET MaDuAn = LEFT(m.Ma, 400)
    FROM #TEMP t
    CROSS APPLY (SELECT STRING_AGG(CAST(q.MaDuAn AS NVARCHAR(MAX)), N', ') WITHIN GROUP (ORDER BY q.MaDuAn) AS Ma
                 FROM (SELECT DISTINCT d.MaDuAn FROM #DA a JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = a.DuAnId
                       WHERE a.Id = t.Id AND NULLIF(d.MaDuAn, N'') IS NOT NULL) q) m;

    UPDATE t SET Nguon = LEFT(N'Chấm nhanh (' + m.Cach + N')', 400)
    FROM #TEMP t
    JOIN #LUOT u ON u.Id = t.Id
    CROSS APPLY (SELECT STRING_AGG(CAST(q.Ten AS NVARCHAR(MAX)), N', ') AS Cach
                 FROM (SELECT DISTINCT CASE l.CachCham WHEN 'QR' THEN N'thẻ QR' WHEN 'DIEM' THEN N'QR điểm chung' WHEN 'HO' THEN N'chấm hộ'
                                                        WHEN 'TK' THEN N'điện thoại' ELSE l.CachCham END AS Ten
                       FROM dbo.CL_CHAMNHANH_LOG l
                       WHERE l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA')
                         AND (l.DuLieuChamCongId = t.Id OR (u.NsId IS NOT NULL AND l.NhanSuId = u.NsId AND l.Ngay = u.Ngay))) q) m
    WHERE ISNULL(t.NguoiTao, '') <> 'theo-ca' AND m.Cach IS NOT NULL;

    SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);

    SELECT *
    FROM #TEMP
    ORDER BY Ngay DESC, MaNhanSu, HoTen
    OFFSET @iPageIndex * @iRowsPerPage ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;
END
GO

/* 10/12/2026 — fn_CL_SL_Quyen: Duyệt chỉ từ «Nhóm · Quản lý chấm công dự án» không còn là LANHDAO (mọi dự án) ở Nhập nhanh sản lượng.
   Phát hiện khi thử thaoltt88: nhóm có Duyệt Chấm công lao động / sản lượng → hàm cũ cho Quyen 7 MỌI dự án dù chỉ được giao 5.
   Chủ dự án chọn «Chỉ dự án được giao». Ảnh hưởng PROD (kiểm 10/12): chỉ thaoltt88 (sontc vẫn LANHDAO qua «Dự án – Điều phối»).
   Sao lưu: _saoluu_fn_CL_SL_Quyen_truoc_10-12.sql (md5 13F8EE5F… DEV = PROD). Phục hồi: chạy tệp sao lưu (đổi CREATE → CREATE OR ALTER).
   Đã chạy: DEV 10/12 ✓ (md5 B4093CC3…, thaoltt88: dự án giao 15/QUANLY, không giao 0 — chặn; sontc/hienltt vẫn LANHDAO) · PROD 10/12 ✓ (chủ dự án «Chạy PROD»; LANHDAO 15 → 14, chỉ thaoltt88 ra, 5 dự án giao vẫn 15/QUANLY) */
/* =====================================================================================
   07/12/2026 — QUYỀN NHẬP NHANH SẢN LƯỢNG: một nguồn + lý do (dbo.fn_CL_SL_Quyen) + lệnh «quyen» (ai được nhập dự án này)
   Chủ dự án 07/12: «người được phân quản lý chấm công thì mới được nhập trực tiếp trong đây, còn không thì cá nhân tự khai từ QR code»;
   «Lãnh đạo được phép thao tác chỉnh sửa» → chọn «CEO + vai trò có quyền Duyệt» (Duyệt màn Chấm công chỉnh lý, quyền hiệu lực);
   «Bổ sung những quyền kiểm soát các chức năng này thật khoa học, dễ quản lý nhất» → không thêm quyền mới, dùng Duyệt + phân công sẵn có,
   SP trả lý do quyền (NguonQuyen) + danh sách người có quyền để màn hiện «Quyền của bạn» / «Ai được nhập?».
   + 07/12 «thiết lập công thức cho phù hợp và tự động điền cho đúng»: «ds» trả Cach + TheoGio từng công việc (đúng fn_CL_QuyDoi) → màn tự nhập
     đúng trường (Trong giờ: KL hoặc Giờ · Tăng ca: OT KL hoặc OT giờ) theo cách tính của việc.
   Thay đổi so với trước: (1) vai trò Duyệt = lãnh đạo, sửa MỌI dự án dù chưa phân công (PROD xem trước 07/12: 13 TK + ceo);
   (2) quyền Thêm/Cập nhật của VAI TRÒ không còn tự cho nhập khi phân công chỉ xem; (3) báo lỗi 51452 hướng dẫn tự khai QR.
   BE + FE: thêm «quyen» vào danh sách lệnh (ChamCongChinhLyController.SanLuongNhanh.cs hai bên) — BE/FE cũ vẫn chạy (không gọi «quyen»).
   Sao lưu bản cũ: _saoluu_sp_CL_SANLUONG_NHANH_truoc_quyen_07-12.sql (md5 BF5AE641 cả DEV + PROD).
   ĐÃ CHẠY: DEV 07/12 · PROD 07/12 (chủ dự án «Chạy PROD»; trước đó PROD = bản cũ BF5AE641, không có fn)
   ===================================================================================================== */
/* Quyền NHẬP NHANH SẢN LƯỢNG trên 1 dự án — MỘT NGUỒN, trả kèm LÝ DO để quản lý dễ.
   Bit: 1 xem · 2 nhập / sửa · 4 duyệt · 8 duyệt cuối. Nguon:
     CEO        ceo / admin (fn_HT_LaCeo, fn_HT_QuyenRieng_MienTru)                                   → 15, mọi dự án
     LANHDAO    vai trò (quyền HIỆU LỰC: vai trò + nhóm cộng dồn + cấp thêm − thu hẹp riêng) có DUYỆT
                màn Chấm công chỉnh lý / Chấm công NS chỉnh lý                                         → 7 (+ bit phân công), mọi dự án
     QUANLY     được CEO PHÂN CÔNG quản lý chấm công (CL_CHAMNHANH_QUANLY, dự án này hoặc tất cả, có quyền chấm hộ,
                uỷ quyền nhiều cấp còn hiệu lực cả chuỗi)                                               → 3 (+4/8 theo phân công)
     QUANLY_XEM được phân công nhưng chỉ xem                                                            → 1
     PHUTRACH   tổ trưởng được quản lý giao phụ trách người lao động (CL_CHAMNHANH_PHUTRACH) — nhập trong phạm vi, PhamVi = 1 → 3
     ''         không có → người lao động tự khai qua mã QR.
   Khác fn_CL_CHAMNHANH_Quyen (07/12): quyền Thêm/Cập nhật của VAI TRÒ KHÔNG còn tự cho nhập — phải được phân công hoặc là lãnh đạo (Duyệt). */
CREATE OR ALTER FUNCTION dbo.fn_CL_SL_Quyen (@iNguoi NVARCHAR(100), @iDuAnId UNIQUEIDENTIFIER)
RETURNS TABLE
AS RETURN
    WITH tk AS (SELECT TOP 1 Id, NhanSuId FROM dbo.TAIKHOAN
                WHERE UserName = LTRIM(RTRIM(ISNULL(@iNguoi, N''))) AND @iNguoi NOT LIKE N'ns:%' AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1),
    x AS (
        SELECT CAST(CASE WHEN EXISTS (SELECT 1 FROM tk) AND (dbo.fn_HT_LaCeoDonVi(@iNguoi) = 1 OR dbo.fn_HT_QuyenRieng_MienTru(@iNguoi) = 1 OR dbo.fn_HT_CoChucNang(@iNguoi, 'chamcongchinhly_moiduancontroller') = 1) THEN 1 ELSE 0 END AS INT) AS Ceo,
               /* 10/12/2026 (chủ dự án «Chỉ dự án được giao»): Duyệt chỉ đến từ «Nhóm · Quản lý chấm công dự án» KHÔNG tính lãnh đạo —
                  nhóm đó mở màn + duyệt bảng công, phạm vi dữ liệu vẫn theo phân công (CL_CHAMNHANH_QUANLY). Lãnh đạo = Duyệt hiệu lực
                  (đã trừ thu hẹp riêng) VÀ có Duyệt từ nguồn khác: vai trò chính, nhóm cộng dồn khác, hoặc cấp thêm riêng. */
               CAST(CASE WHEN EXISTS (SELECT 1 FROM tk CROSS APPLY dbo.fn_HT_UYQUYEN_QuyenVaiTro(tk.Id) q
                                      WHERE q.IsDuyet = 1 AND q.ControllerName IN ('chamcongchinhlycontroller', 'chamcongnhansuchinhlycontroller')
                                        AND (EXISTS (SELECT 1 FROM dbo.TAIKHOAN a JOIN dbo.PHANQUYEN p ON p.VaiTroId = a.VaiTroId
                                                     WHERE a.Id = tk.Id AND p.ControllerName = q.ControllerName AND p.IsDuyet = 1)
                                          OR EXISTS (SELECT 1 FROM dbo.fn_HT_NhomQuyen_CongDon(tk.Id) n JOIN dbo.PHANQUYEN p ON p.VaiTroId = n.VaiTroId
                                                     JOIN dbo.VAITRO v ON v.Id = n.VaiTroId
                                                     WHERE p.ControllerName = q.ControllerName AND p.IsDuyet = 1 AND v.TenGoi <> N'Nhóm · Quản lý chấm công dự án')
                                          OR EXISTS (SELECT 1 FROM dbo.fn_HT_QuyenRieng_Them(tk.Id) h WHERE h.ControllerName = q.ControllerName AND (h.MaThem & 16) = 16)))
                    THEN 1 ELSE 0 END AS INT) AS LanhDao,
               ISNULL((SELECT ISNULL(MAX(CASE WHEN q.Quyen & 2 = 2 THEN 3 ELSE 1 END), 0) | ISNULL(MAX(q.Quyen & 4), 0) | ISNULL(MAX(q.Quyen & 8), 0)
                       FROM dbo.CL_CHAMNHANH_QUANLY q JOIN tk ON tk.NhanSuId = q.NhanSuId
                       WHERE q.TrangThai = 1 AND (q.DuAnId IS NULL OR q.DuAnId = @iDuAnId OR @iDuAnId IS NULL)
                         AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, CAST(GETDATE() AS DATE)) = 1)), 0) AS PhanCong,
               CAST(CASE WHEN @iDuAnId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_PHUTRACH p JOIN tk ON tk.NhanSuId = p.NguoiChamId
                                                               WHERE p.DuAnId = @iDuAnId AND p.TrangThai = 1) THEN 1 ELSE 0 END AS INT) AS PhuTrach)
    SELECT CAST(CASE WHEN Ceo = 1 THEN 15
                     ELSE CASE WHEN LanhDao = 1 THEN 7 ELSE 0 END | PhanCong | CASE WHEN LanhDao = 0 AND PhanCong = 0 AND PhuTrach = 1 THEN 3 ELSE 0 END END AS TINYINT) AS Quyen,
           CAST(CASE WHEN Ceo = 1 THEN 'CEO' WHEN LanhDao = 1 THEN 'LANHDAO' WHEN PhanCong & 2 = 2 THEN 'QUANLY' WHEN PhanCong & 1 = 1 THEN 'QUANLY_XEM'
                     WHEN PhuTrach = 1 THEN 'PHUTRACH' ELSE '' END AS VARCHAR(20)) AS Nguon,
           CAST(CASE WHEN Ceo = 0 AND LanhDao = 0 AND PhanCong = 0 AND PhuTrach = 1 THEN 1 ELSE 0 END AS BIT) AS PhamVi
    FROM x;
GO

/* ===================== LỆNH uq-* (cổng sp_CL_CHAMNHANH: tài khoản «chamnhanh-uq-…», quét mã không tài khoản «ql-uq-…») =====================
   uq-ds     {DuAnId, LichSu}           cây uỷ quyền của dự án + lượt chấm gần đây của người được uỷ quyền + quyền của tôi
   uq-tim    {DuAnId, Q}                người có thể nhận: TK → mọi người trong Thông tin nhân sự; QR → người lao động đang phân công ở dự án
   uq-cap    {DuAnId, NhanSuId, HieuLucTu, HetHan | VinhVien=1, Quyen 2|6, GhiChu}
   uq-thuhoi {DuAnId, Id, LyDo}         thu hồi cả nhánh dưới (người uỷ quyền / cấp trên trong chuỗi / người nhận tự trả lại / ceo / người duyệt cuối dự án) */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_UYQUYEN @iLenh VARCHAR(30), @iJson NVARCHAR(MAX), @iNguoi NVARCHAR(100), @iDuAnId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}'), @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N''))), @HomNay DATE = CAST(GETDATE() AS DATE), @kq NVARCHAR(MAX);
    IF @u = N'' THROW 51310, N'Vui lòng đăng nhập.', 1;
    IF @iDuAnId IS NULL THROW 51480, N'Chưa chọn dự án.', 1;
    DECLARE @QR BIT = CASE WHEN @u LIKE N'ns:%' THEN 1 ELSE 0 END;
    DECLARE @Ceo BIT = CASE WHEN @QR = 0 AND (dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_CoChucNang(@u, 'chamcongchinhly_moiduancontroller') = 1) THEN 1 ELSE 0 END;
    DECLARE @Ns UNIQUEIDENTIFIER = CASE WHEN @QR = 1 THEN TRY_CONVERT(UNIQUEIDENTIFIER, SUBSTRING(@u, 4, 36))
                                        ELSE (SELECT TOP 1 NhanSuId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1) END;
    DECLARE @Q TINYINT = dbo.fn_CL_CHAMNHANH_Quyen(@u, @iDuAnId);
    IF (@Q & 1) = 0 THROW 51481, N'Bạn không có quyền chấm công ở dự án này (chưa được phân công / uỷ quyền, hoặc uỷ quyền đã hết hạn).', 1;
    EXEC dbo.sp_CL_CHAMNHANH_UQ_DonDep;

    -- dòng quyền của TÔI ở dự án (gốc CEO giao hoặc được uỷ quyền), còn hiệu lực: rộng nhất, lâu nhất
    DECLARE @MyId UNIQUEIDENTIFIER, @MyQ TINYINT, @MyCap INT, @MyTu DATE, @MyDen DATE;
    SELECT TOP 1 @MyId = q.Id, @MyQ = q.Quyen, @MyCap = q.Cap, @MyTu = q.HieuLucTu, @MyDen = q.HetHan
    FROM dbo.CL_CHAMNHANH_QUANLY q
    WHERE @Ns IS NOT NULL AND q.NhanSuId = @Ns AND q.TrangThai = 1 AND (q.DuAnId = @iDuAnId OR q.DuAnId IS NULL) AND dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HomNay) = 1
    ORDER BY q.Quyen & 6 DESC, CASE WHEN q.HetHan IS NULL THEN 0 ELSE 1 END, q.HetHan DESC, CASE WHEN q.UyQuyenTuId IS NULL THEN 0 ELSE 1 END;
    DECLARE @SoDangUqQr INT = (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_QUANLY c JOIN dbo.CL_CHAMNHANH_QUANLY p ON p.Id = c.UyQuyenTuId
                               WHERE c.TrangThai = 1 AND c.DuAnId = @iDuAnId AND p.NhanSuId = @Ns AND c.Kenh = 'QR');

    /* ---------- danh sách: cây uỷ quyền + lượt chấm của người được uỷ quyền ---------- */
    IF @iLenh = 'uq-ds'
    BEGIN
        DECLARE @LichSu BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.LichSu')), 0);
        DECLARE @cay TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, ChaId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, Cap INT);
        INSERT @cay SELECT q.Id, q.UyQuyenTuId, q.NhanSuId, q.Cap FROM dbo.CL_CHAMNHANH_QUANLY q
        WHERE (q.DuAnId = @iDuAnId AND (q.TrangThai = 1 OR @LichSu = 1 OR q.UyQuyenTuId IS NOT NULL AND q.NgayThuHoi >= DATEADD(DAY, -30, GETDATE())))
           OR (q.DuAnId IS NULL AND q.UyQuyenTuId IS NULL AND q.TrangThai = 1);
        -- gốc «mọi dự án» chỉ giữ khi có nhánh ở dự án này, để cây gọn
        DELETE c FROM @cay c JOIN dbo.CL_CHAMNHANH_QUANLY q ON q.Id = c.Id
        WHERE q.DuAnId IS NULL AND NOT EXISTS (SELECT 1 FROM @cay x WHERE x.ChaId = c.Id);
        -- dòng của TÔI + cả nhánh dưới tôi (được thu hồi)
        DECLARE @duoi TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        ;WITH d AS (SELECT q.Id FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @Ns AND q.TrangThai = 1 AND (q.DuAnId = @iDuAnId OR q.DuAnId IS NULL)
                    UNION ALL SELECT c.Id FROM dbo.CL_CHAMNHANH_QUANLY c JOIN d ON c.UyQuyenTuId = d.Id)
        INSERT @duoi SELECT DISTINCT Id FROM d OPTION (MAXRECURSION 100);
        -- danh tính của người được uỷ quyền (tài khoản + 'ns:') để lọc nhật ký
        DECLARE @dt TABLE (Nguoi NVARCHAR(256) PRIMARY KEY);
        INSERT @dt SELECT DISTINCT N'ns:' + LOWER(CAST(q.NhanSuId AS VARCHAR(36))) FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId = @iDuAnId AND q.UyQuyenTuId IS NOT NULL;
        INSERT @dt SELECT DISTINCT a.UserName FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId
        WHERE q.DuAnId = @iDuAnId AND q.UyQuyenTuId IS NOT NULL AND a.UserName IS NOT NULL AND NOT EXISTS (SELECT 1 FROM @dt x WHERE x.Nguoi = a.UserName);
        SET @kq = (
            SELECT (SELECT CAST(q.Id AS VARCHAR(36)) AS Id, CAST(q.UyQuyenTuId AS VARCHAR(36)) AS ChaId, q.Cap, CAST(q.NhanSuId AS VARCHAR(36)) AS NhanSuId,
                           t.HoTen, t.MaNhanSu AS MaNV, a.UserName AS TaiKhoan,
                           CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'THIETBI' AND x.TrangThai = 1 AND x.NhanSuId = q.NhanSuId) THEN 1 ELSE 0 END AS DaKhoaDT,
                           CASE WHEN q.DuAnId IS NULL THEN 1 ELSE 0 END AS MoiDuAn, q.Kenh, q.Quyen,
                           CONVERT(VARCHAR(10), q.HieuLucTu, 23) AS HieuLucTu, CONVERT(VARCHAR(10), q.HetHan, 23) AS HetHan, q.TrangThai,
                           CASE WHEN q.TrangThai <> 1 THEN 'THUHOI' WHEN q.HieuLucTu > @HomNay THEN 'CHO' WHEN dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HomNay) = 1 THEN 'HL' ELSE 'MAT' END AS TinhTrang,
                           dbo.fn_CL_CHAMNHANH_TenNguoi(q.NguoiCap) AS NguoiCap, CONVERT(VARCHAR(16), q.NgayCap, 120) AS NgayCap,
                           dbo.fn_CL_CHAMNHANH_TenNguoi(q.NguoiThuHoi) AS NguoiThuHoi, CONVERT(VARCHAR(16), q.NgayThuHoi, 120) AS NgayThuHoi, q.LyDoThuHoi, q.GhiChu,
                           CASE WHEN q.NhanSuId = @Ns THEN 1 ELSE 0 END AS LaToi,
                           CASE WHEN q.UyQuyenTuId IS NOT NULL AND q.TrangThai = 1 AND (@Ceo = 1 OR (@Q & 8) = 8 OR q.NhanSuId = @Ns
                                     OR (EXISTS (SELECT 1 FROM @duoi x WHERE x.Id = q.Id) AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY m WHERE m.Id = q.Id AND m.NhanSuId = @Ns AND m.UyQuyenTuId IS NULL)))
                                THEN 1 ELSE 0 END AS CoTheThuHoi,
                           (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = @iDuAnId AND l.KetQua = 'OK' AND l.ThoiGian >= q.NgayCap AND l.ThoiGian < ISNULL(q.NgayThuHoi, '9999-12-31')
                              AND (l.NguoiCham = N'ns:' + LOWER(CAST(q.NhanSuId AS VARCHAR(36))) OR l.NguoiCham = a.UserName)) AS SoLuotCham
                    FROM @cay c JOIN dbo.CL_CHAMNHANH_QUANLY q ON q.Id = c.Id LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId
                    OUTER APPLY (SELECT TOP 1 x.UserName FROM dbo.TAIKHOAN x WHERE x.NhanSuId = q.NhanSuId AND ISNULL(x.IsDeleted, 0) = 0 ORDER BY ISNULL(x.IsActived, 1) DESC) a
                    ORDER BY q.Cap, t.HoTen FOR JSON PATH) AS Cay,
                   (SELECT TOP 60 l.Id, CONVERT(VARCHAR(16), l.ThoiGian, 120) AS ThoiGian, CONVERT(VARCHAR(10), l.Ngay, 23) AS Ngay, l.Loai, l.CachCham, l.LyDo,
                           COALESCE(t.HoTen, k.HoTen) AS NguoiDuocCham, dbo.fn_CL_CHAMNHANH_TenNguoi(l.NguoiCham) AS NguoiCham,
                           dbo.fn_CL_CHAMNHANH_UQ_NguoiCham(l.NguoiCham, l.DuAnId, l.ThoiGian) AS UyQuyen
                    FROM dbo.CL_CHAMNHANH_LOG l JOIN @dt x ON x.Nguoi = l.NguoiCham
                    LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = l.DangKyId
                    WHERE l.DuAnId = @iDuAnId AND l.KetQua = 'OK' AND l.ThoiGian >= DATEADD(DAY, -30, GETDATE())
                      AND dbo.fn_CL_CHAMNHANH_UQ_NguoiCham(l.NguoiCham, l.DuAnId, l.ThoiGian) IS NOT NULL
                    ORDER BY l.Id DESC FOR JSON PATH) AS LuotCham,
                   JSON_QUERY((SELECT CASE WHEN @MyId IS NOT NULL AND (@MyQ & 2) = 2 AND (@QR = 0 OR @SoDangUqQr = 0) THEN 1 ELSE 0 END AS CoTheUyQuyen,
                           CASE WHEN @QR = 1 THEN 'QR' ELSE 'TK' END AS Kenh, @Q AS Quyen, CAST(@MyId AS VARCHAR(36)) AS MyId,
                           CONVERT(VARCHAR(10), @MyDen, 23) AS MyHetHan, @SoDangUqQr AS SoDangUqQr, @Ceo AS LaCeo,
                           CASE WHEN @MyId IS NULL THEN N'Bạn chưa được phân công / uỷ quyền quản lý chấm công ở dự án này.'
                                WHEN (@MyQ & 2) = 0 THEN N'Quyền của bạn chỉ để xem — không uỷ quyền tiếp được.'
                                WHEN @QR = 1 AND @SoDangUqQr > 0 THEN N'Quét mã chỉ uỷ quyền cho 1 người — thu hồi người đang được uỷ quyền trước khi chọn người khác.' END AS LyDoKhong
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Toi,
                   JSON_QUERY((SELECT TenDuAn, MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS DuAn
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        SELECT @kq AS Json; RETURN;
    END

    /* ---------- tìm người nhận ---------- */
    IF @iLenh = 'uq-tim'
    BEGIN
        DECLARE @tk NVARCHAR(100) = LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Q'), N'')));
        DECLARE @nl TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, VaiTro NVARCHAR(200));
        INSERT @nl SELECT nl.NhanSuId, MAX(nl.VaiTro) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@iDuAnId, @HomNay) nl WHERE nl.NhanSuId IS NOT NULL GROUP BY nl.NhanSuId;
        IF @QR = 0 AND LEN(@tk) < 2 THROW 51372, N'Nhập ít nhất 2 ký tự (tên, CCCD, SĐT hoặc mã NV).', 1;
        SET @kq = (SELECT TOP 30 CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, t.MaNhanSu AS MaNV, RIGHT(NULLIF(LTRIM(RTRIM(t.CCCD)), N''), 4) AS CCCD4,
                          CASE WHEN LEN(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai)) >= 9 THEN N'…' + RIGHT(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai), 3) END AS SDT3,
                          (SELECT TOP 1 a.UserName FROM dbo.TAIKHOAN a WHERE a.NhanSuId = t.Id AND ISNULL(a.IsDeleted, 0) = 0) AS TaiKhoan,
                          n.VaiTro, CASE WHEN n.NhanSuId IS NULL THEN 0 ELSE 1 END AS TrongDuAn,
                          (SELECT TOP 1 pb.TenGoi FROM dbo.DM_PHONGBAN pb WHERE pb.Id = t.PhongBanId) AS PhongBan,
                          CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = t.Id AND q.TrangThai = 1 AND (q.DuAnId = @iDuAnId OR q.DuAnId IS NULL)) THEN 1 ELSE 0 END AS DaCoQuyen,
                          CASE WHEN NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NOT NULL AND LEN(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai)) >= 9 THEN 1 ELSE 0 END AS DuDinhDanh
                   FROM dbo.THONGTINNHANSU t LEFT JOIN @nl n ON n.NhanSuId = t.Id
                   WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.Id <> ISNULL(@Ns, '00000000-0000-0000-0000-000000000000')
                     AND (@QR = 0 OR n.NhanSuId IS NOT NULL)
                     AND (@tk = N'' OR t.HoTen COLLATE Latin1_General_CI_AI LIKE N'%' + REPLACE(@tk, N' ', N'%') + N'%' COLLATE Latin1_General_CI_AI
                          OR t.CCCD LIKE (N'%' + @tk + N'%') COLLATE Latin1_General_CI_AI OR dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) LIKE N'%' + REPLACE(@tk, N' ', N'') + N'%' OR t.MaNhanSu LIKE (N'%' + @tk + N'%') COLLATE Latin1_General_CI_AI)
                   ORDER BY CASE WHEN n.NhanSuId IS NULL THEN 1 ELSE 0 END, t.HoTen FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    /* ---------- uỷ quyền ---------- */
    IF @iLenh = 'uq-cap'
    BEGIN
        IF @MyId IS NULL THROW 51482, N'Chỉ người quản lý chấm công của dự án (được CEO phân công hoặc được uỷ quyền, còn hiệu lực) mới uỷ quyền được.', 1;
        IF (@MyQ & 2) = 0 THROW 51482, N'Quyền của bạn chỉ để xem — không uỷ quyền chấm công tiếp được.', 1;
        DECLARE @NsN UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
        IF @NsN IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @NsN AND ISNULL(IsDeleted, 0) = 0)
            THROW 51483, N'Người nhận uỷ quyền phải có trong Thông tin nhân sự.', 1;
        IF @NsN = @Ns THROW 51484, N'Không tự uỷ quyền cho chính mình.', 1;
        IF @QR = 1
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@iDuAnId, @HomNay) WHERE NhanSuId = @NsN)
                THROW 51485, N'Quét mã chỉ uỷ quyền được cho người lao động đang được phân công ở dự án này.', 1;
            IF @SoDangUqQr > 0 THROW 51486, N'Quét mã chỉ uỷ quyền cho 1 người — thu hồi người đang được uỷ quyền trước khi chọn người khác.', 1;
        END
        IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @NsN AND q.TrangThai = 1 AND (q.DuAnId = @iDuAnId OR q.DuAnId IS NULL))
        BEGIN
            DECLARE @mCo NVARCHAR(300) = (SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @NsN) + N' đã có quyền quản lý / được uỷ quyền chấm công ở dự án này (thu hồi trước nếu muốn uỷ quyền lại).';
            THROW 51488, @mCo, 1;
        END
        DECLARE @VinhVien BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.VinhVien')), 0);
        DECLARE @Tu DATE = ISNULL(TRY_CONVERT(DATE, NULLIF(JSON_VALUE(@j, '$.HieuLucTu'), '')), @HomNay);
        DECLARE @Den DATE = CASE WHEN @VinhVien = 1 THEN NULL ELSE TRY_CONVERT(DATE, NULLIF(JSON_VALUE(@j, '$.HetHan'), '')) END;
        IF @VinhVien = 0 AND @Den IS NULL THROW 51489, N'Chọn ngày hết hạn uỷ quyền, hoặc chọn «Vĩnh viễn».', 1;
        IF @Tu < @HomNay THROW 51489, N'Ngày bắt đầu uỷ quyền không được trước hôm nay.', 1;
        IF @Den IS NOT NULL AND @Den < @Tu THROW 51489, N'Ngày hết hạn phải từ ngày bắt đầu trở đi.', 1;
        DECLARE @Cat NVARCHAR(200) = NULL;
        IF @MyTu IS NOT NULL AND @MyTu > @Tu SET @Tu = @MyTu;
        IF @MyDen IS NOT NULL AND (@Den IS NULL OR @Den > @MyDen)
            SELECT @Den = @MyDen, @Cat = N'Thời hạn được rút về ' + CONVERT(VARCHAR(10), @MyDen, 103) + N' — không vượt thời hạn uỷ quyền của bạn.';
        DECLARE @QN TINYINT = (@MyQ & ISNULL(TRY_CONVERT(TINYINT, JSON_VALUE(@j, '$.Quyen')), 6) & 6) | 2;
        DECLARE @IdMoi UNIQUEIDENTIFIER = NEWID();
        INSERT dbo.CL_CHAMNHANH_QUANLY (Id, NhanSuId, DuAnId, Quyen, TrangThai, GhiChu, NgayCap, NguoiCap, UyQuyenTuId, Cap, HieuLucTu, HetHan, Kenh)
        VALUES (@IdMoi, @NsN, @iDuAnId, @QN, 1, LEFT(NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.GhiChu'))), N''), 300), GETDATE(), @u, @MyId, ISNULL(@MyCap, 0) + 1,
                CASE WHEN @Tu > @HomNay THEN @Tu ELSE @HomNay END, @Den, CASE WHEN @QR = 1 THEN 'QR' ELSE 'TK' END);
        -- thông báo chuông: người nhận (nếu có tài khoản) + mọi người phía trên trong chuỗi có tài khoản → ai cũng thấy «ai uỷ quyền cho ai»
        BEGIN TRY
            DECLARE @Chuoi NVARCHAR(1000) = dbo.fn_CL_CHAMNHANH_QL_Chuoi(@IdMoi), @Ma NVARCHAR(100) = (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId);
            DECLARE @TieuDe NVARCHAR(300) = LEFT(N'Uỷ quyền chấm công ' + ISNULL(@Ma, N'') + N': ' + ISNULL(@Chuoi, N''), 300);
            DECLARE @Nd NVARCHAR(MAX) = (SELECT Nd = (SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @Ns) + N' uỷ quyền chấm công cho ' + (SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @NsN)
                                                    + CASE WHEN @Den IS NULL THEN N' — vĩnh viễn' ELSE N' — từ ' + CONVERT(VARCHAR(10), @Tu, 103) + N' đến ' + CONVERT(VARCHAR(10), @Den, 103) END
                                                    + CASE WHEN @QR = 1 THEN N' (qua quét mã)' ELSE N'' END + N'. Chuỗi: ' + ISNULL(@Chuoi, N''), Kieu = 'MOTLAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            DECLARE @Url NVARCHAR(400) = N'/ChamCongChinhLy?chamnhanh=1&tab=uq&duAnId=' + LOWER(CAST(@iDuAnId AS VARCHAR(36)));
            DECLARE @Den2 TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY);
            ;WITH up AS (SELECT q.Id, q.NhanSuId, q.UyQuyenTuId, 0 AS i FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.Id = @IdMoi
                         UNION ALL SELECT p.Id, p.NhanSuId, p.UyQuyenTuId, up.i + 1 FROM dbo.CL_CHAMNHANH_QUANLY p JOIN up ON p.Id = up.UyQuyenTuId WHERE up.i < 60)
            INSERT @Den2 SELECT DISTINCT a.Id FROM up JOIN dbo.TAIKHOAN a ON a.NhanSuId = up.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
            WHERE a.UserName <> @u OPTION (MAXRECURSION 100);
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), '00000000-0000-0000-0000-000000000000', d.UserId, 'NHAC', @TieuDe, @Nd, @Url, 'info', 0, 0, GETDATE(), LEFT(@u, 100), GETDATE() FROM @Den2 d;
        END TRY BEGIN CATCH END CATCH
        SELECT (SELECT 1 AS Ok, CAST(@IdMoi AS VARCHAR(36)) AS Id, CONVERT(VARCHAR(10), @Tu, 23) AS HieuLucTu, CONVERT(VARCHAR(10), @Den, 23) AS HetHan, @Cat AS GhiChuHan,
                       dbo.fn_CL_CHAMNHANH_QL_Chuoi(@IdMoi) AS Chuoi,
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.NhanSuId = @NsN AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1) THEN 1 ELSE 0 END AS CoTaiKhoan,
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU t WHERE t.Id = @NsN AND NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NOT NULL AND LEN(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai)) >= 9) THEN 1 ELSE 0 END AS DuDinhDanh
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- thu hồi (cả nhánh dưới) ---------- */
    IF @iLenh = 'uq-thuhoi'
    BEGIN
        DECLARE @IdT UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')), @NsT UNIQUEIDENTIFIER;
        SELECT @NsT = NhanSuId FROM dbo.CL_CHAMNHANH_QUANLY WHERE Id = @IdT AND DuAnId = @iDuAnId AND UyQuyenTuId IS NOT NULL AND TrangThai = 1;
        IF @NsT IS NULL THROW 51490, N'Uỷ quyền không còn hiệu lực hoặc không thuộc dự án này (phân công gốc do CEO thu hồi ở tab Phân công).', 1;
        -- được thu hồi: ceo, người duyệt cuối dự án, người nhận tự trả lại, hoặc bất kỳ ai PHÍA TRÊN trong chuỗi
        DECLARE @DuocThu BIT = CASE WHEN @Ceo = 1 OR (@Q & 8) = 8 OR @NsT = @Ns THEN 1 ELSE 0 END;
        IF @DuocThu = 0 AND @Ns IS NOT NULL
        BEGIN
            ;WITH up AS (SELECT p.Id, p.NhanSuId, p.UyQuyenTuId, 0 AS i FROM dbo.CL_CHAMNHANH_QUANLY c JOIN dbo.CL_CHAMNHANH_QUANLY p ON p.Id = c.UyQuyenTuId WHERE c.Id = @IdT
                         UNION ALL SELECT p.Id, p.NhanSuId, p.UyQuyenTuId, up.i + 1 FROM dbo.CL_CHAMNHANH_QUANLY p JOIN up ON p.Id = up.UyQuyenTuId WHERE up.i < 60)
            SELECT @DuocThu = 1 FROM up WHERE up.NhanSuId = @Ns OPTION (MAXRECURSION 100);
        END
        IF @DuocThu = 0 THROW 51491, N'Chỉ người uỷ quyền (hoặc cấp trên trong chuỗi), người được uỷ quyền tự trả lại, người duyệt cuối dự án hoặc ceo mới thu hồi được.', 1;
        DECLARE @LyDo NVARCHAR(300) = LEFT(NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N''), 300);
        DECLARE @nh TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        ;WITH d AS (SELECT Id FROM dbo.CL_CHAMNHANH_QUANLY WHERE Id = @IdT UNION ALL SELECT c.Id FROM dbo.CL_CHAMNHANH_QUANLY c JOIN d ON c.UyQuyenTuId = d.Id)
        INSERT @nh SELECT DISTINCT Id FROM d OPTION (MAXRECURSION 100);
        UPDATE q SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u,
                     LyDoThuHoi = CASE WHEN q.Id = @IdT THEN ISNULL(@LyDo, CASE WHEN @NsT = @Ns THEN N'Tự trả lại uỷ quyền' ELSE N'Thu hồi uỷ quyền' END) ELSE N'Người uỷ quyền đã bị thu hồi' END
        FROM dbo.CL_CHAMNHANH_QUANLY q JOIN @nh n ON n.Id = q.Id WHERE q.TrangThai = 1;
        SELECT (SELECT @@ROWCOUNT AS SoThuHoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END
    ;THROW 51319, N'Lệnh không hợp lệ.', 1;
END
GO

/* CHẶN DÒ MÃ: GIỮ NGUYÊN giới hạn, THÊM báo người quản lý + nhắc người dùng (12/12/2026, chủ dự án) — DOMA-1212
   Giữ: ≥ 10 lần sai (mã sai / tra cứu SĐT-CCCD sai) trên cùng IP trong 10 phút → khoá tạm (THROW 51301).
   Thêm:
   - Lần khoá đầu (một lần / IP / 10 phút): ghi CL_CHAMNHANH_LOG CachCham 'TB', KetQua 'KHOA' (không tính vào giới hạn) + chuông cho người
     có thẩm quyền dự án: thông báo RIÊNG mức khẩn, Url chấm công (&sk=khoatam) → tự bật ở cửa sổ nhắc nhỏ góc dưới phải (#sbNhac, nhóm «quan trọng»),
     không bị gộp vào «N ngày chờ kiểm tra»; đuôi SĐT đã thử + gợi ý kiểm tra hồ sơ / điểm danh hộ / đổi mã QR nếu bị dò.
   - Người dùng: lời khoá ghi rõ còn khoảng mấy phút, kiểm tra gì, báo ai («đã được thông báo»).
   - Sai SĐT/CCCD (51332): còn ≤ 5 lần thì nhắc «Còn N lần thử trước khi bị khoá tạm 10 phút».
   Không đổi FE / BE (trang QR hiện nguyên văn lời lỗi). Vá chuỗi trên định nghĩa sống (vachuoi_doma_baoquanly_12-12.py), bản gốc 161D9833.
   Phục hồi: _saoluu_sp_CL_CHAMNHANH_truoc_doma_12-12.sql.
   Đã chạy: DEV 12/12/2026 (sau vá md5 AC5B3E0F; thử 12 lần sai cùng IP: nhắc «Còn 5…1 lần», lần 11 khoá + lời rõ, 1 dòng KHOA, thông báo khẩn riêng cho người có thẩm quyền dự án; dữ liệu thử đã dọn)  ·  PROD ✓ 12/12 («chạy PROD»; trước 161D9833, sau md5 DEV = PROD AC5B3E0F)
*/

/* CỔNG JSON: @iNguoi = tài khoản đăng nhập (trống = trang công khai). Lệnh:
   CÔNG KHAI (chỉ bằng token):  qr-xem | qr-cham | qr-khai           (Token = thẻ QR cá nhân, hoặc ThietBi = điện thoại đã khoá + Hash)
                                diem-xem | diem-tim | diem-kichhoat | diem-dangky   (Diem = QR điểm chấm công dự án)
   CÁ NHÂN (tài khoản):         toi | toi-cham | toi-khai
   NGƯỜI CÓ THẨM QUYỀN:         duan | ds | cham | vitri | the-ds | the-cap | the-thuhoi | diem-the | log
                                dd-ds | dd-luu (điểm danh nhanh cả tổ) | tk-ds | tk-ct (chứng từ tự khai) | tk-duyet | tk-tuchoi (duyệt tự chấm / tự khai)
                                dk-ds | dk-anh | dk-duyet | dk-tuchoi (nhân sự mới đăng ký) | tb-go (gỡ khoá điện thoại) */
/* 09/12/2026 — GỘP LẠI CÁC NHÁNH BỊ MẤT 08/12 (gop_lai_hoiquy_chamnhanh_09-12.sql): uq-* (uỷ quyền nhiều cấp) · the-han · the-ma ·
   dd-anh · dx-ds/dx-duyet/dx-tuchoi · qr-dx · toi-dx* · diem-dx* · fn_HT_LaCeo · điểm danh Muộn — trên nền bản đang chạy (giữ vitri-ds/them/xoa
   nhiều điểm, thời vụ đình chỉ/phản hồi 08/12, TUKHAI_LS + CHICANTEN 09/12). Gộp 3 chiều: gốc = chamnhanh_thoivu_04-12.sql (git 07/12). */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH
    @iLenh    VARCHAR(30),
    @iJson    NVARCHAR(MAX) = NULL,
    @iNguoi   NVARCHAR(100) = NULL,
    @iIP      VARCHAR(64) = NULL,
    @iThietBi NVARCHAR(400) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}'), @kq NVARCHAR(MAX), @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @u NVARCHAR(100) = NULLIF(LTRIM(RTRIM(ISNULL(@iNguoi, N''))), N'');
    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
    DECLARE @Ngay DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), @HomNay);
    DECLARE @CaId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.CaId'));
    DECLARE @Lat DECIMAL(12,8) = TRY_CONVERT(DECIMAL(12,8), JSON_VALUE(@j, '$.Lat')), @Lon DECIMAL(12,8) = TRY_CONVERT(DECIMAL(12,8), JSON_VALUE(@j, '$.Lon'));
    DECLARE @DoCX INT = TRY_CONVERT(INT, TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.DoChinhXac')));
    IF @Lat IS NOT NULL AND (ABS(@Lat) > 90 OR ABS(@Lon) > 180 OR (@Lat = 0 AND @Lon = 0)) SELECT @Lat = NULL, @Lon = NULL;
    SET @iIP = LEFT(@iIP, 64); SET @iThietBi = LEFT(@iThietBi, 400);
    IF @CaId IS NULL SELECT TOP 1 @CaId = Id FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau;
    DECLARE @Hash VARCHAR(64) = LEFT(LOWER(ISNULL(JSON_VALUE(@j, '$.Hash'), '')), 64);

    /* =============================== CÔNG KHAI =============================== */
    IF @iLenh LIKE 'qr-%' OR (@iLenh LIKE 'diem-%' AND @iLenh <> 'diem-the') OR @iLenh LIKE 'ql-%'   -- ql-*: người quản lý được CEO phân công, quét mã (không tài khoản)
    BEGIN
        -- chặn dò mã: IP có ≥ 10 lần mã sai / tra cứu sai trong 10 phút
        IF @iIP IS NOT NULL AND (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG WHERE IP = @iIP AND ThoiGian > DATEADD(MINUTE, -10, GETDATE()) AND KetQua = 'TUCHOI'
                                 AND (TheId IS NULL OR LyDo LIKE N'Tra cứu:%') AND CachCham IN ('QR', 'DIEM')) >= 10
        BEGIN
            -- 12/12 DOMA-1212 (chủ dự án): GIỮ giới hạn; khoá tạm thì BÁO người quản lý dự án (một lần / IP / 10 phút) + nói rõ cho người dùng còn bao lâu, làm gì
            DECLARE @DmDa UNIQUEIDENTIFIER, @DmMo INT, @DmSdt NVARCHAR(100), @DmMsg NVARCHAR(600);
            SELECT TOP 1 @DmDa = DuAnId FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'DIEM' AND Token = LEFT(ISNULL(JSON_VALUE(@j, '$.Diem'), ''), 64) AND ISNULL(JSON_VALUE(@j, '$.Diem'), '') <> '';
            IF @DmDa IS NULL SELECT TOP 1 @DmDa = DuAnId FROM dbo.CL_CHAMNHANH_LOG WHERE IP = @iIP AND KetQua = 'TUCHOI' AND DuAnId IS NOT NULL AND ThoiGian > DATEADD(MINUTE, -10, GETDATE()) ORDER BY Id DESC;
            SELECT @DmMo = DATEDIFF(MINUTE, GETDATE(), DATEADD(MINUTE, 10, MIN(x.ThoiGian))) + 1
            FROM (SELECT TOP 10 ThoiGian FROM dbo.CL_CHAMNHANH_LOG WHERE IP = @iIP AND ThoiGian > DATEADD(MINUTE, -10, GETDATE()) AND KetQua = 'TUCHOI'
                  AND (TheId IS NULL OR LyDo LIKE N'Tra cứu:%') AND CachCham IN ('QR', 'DIEM') ORDER BY ThoiGian DESC) x;
            IF @DmMo IS NULL OR @DmMo < 1 SET @DmMo = 1; IF @DmMo > 10 SET @DmMo = 10;
            IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG WHERE IP = @iIP AND CachCham = 'TB' AND KetQua = 'KHOA' AND ThoiGian > DATEADD(MINUTE, -10, GETDATE()))
            BEGIN
                SET @DmSdt = STUFF((SELECT DISTINCT N', …' + RIGHT(LyDo, 3) FROM dbo.CL_CHAMNHANH_LOG
                                    WHERE IP = @iIP AND KetQua = 'TUCHOI' AND LyDo LIKE N'Tra cứu: không khớp SĐT %' AND ThoiGian > DATEADD(MINUTE, -10, GETDATE())
                                    FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 2, N'');
                INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, IP, ThietBi, CanhBao)
                VALUES ('TB', 'KHOA', LEFT(N'Khoá tạm ' + CAST(@DmMo AS NVARCHAR(5)) + N' phút: nhập sai SĐT / CCCD ≥ 10 lần trong 10 phút' + ISNULL(N' (đuôi SĐT đã thử: ' + @DmSdt + N')', N''), 300),
                        @DmDa, @HomNay, @iIP, @iThietBi, N'Khoá tạm do nhập sai nhiều lần');
                IF @DmDa IS NOT NULL
                BEGIN TRY
                    -- thông báo RIÊNG mức khẩn (bad) + Url chấm công → «quan trọng»: tự bật trong cửa sổ nhắc nhỏ góc dưới phải (#sbNhac) của người quản lý,
                    -- không bị gộp / ghi đè bởi thông báo «N ngày chờ kiểm tra» (Url có &sk=khoatam)
                    DECLARE @DmDen TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY);
                    INSERT @DmDen SELECT DISTINCT t.UserId FROM dbo.fn_DUAN_NguoiThamQuyen(@DmDa, @HomNay) t WHERE t.ChiDoiTac = 0 AND t.UserId IS NOT NULL;
                    INSERT @DmDen SELECT DISTINCT a.Id FROM dbo.TAIKHOAN a JOIN dbo.CL_CHAMNHANH_QUANLY q ON q.NhanSuId = a.NhanSuId AND q.TrangThai = 1 AND q.Quyen & 4 = 4 AND (q.DuAnId IS NULL OR q.DuAnId = @DmDa)
                    WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND NOT EXISTS (SELECT 1 FROM @DmDen d WHERE d.UserId = a.Id);
                    DELETE FROM @DmDen WHERE dbo.fn_DUAN_TB_CheDo(UserId, @DmDa, 'DAYDU') = 'TAT';
                    IF NOT EXISTS (SELECT 1 FROM @DmDen) INSERT @DmDen SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0;
                    DECLARE @DmMa NVARCHAR(200) = (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DmDa);
                    DECLARE @DmTd NVARCHAR(300) = LEFT(N'⚠ Chấm công QR ' + ISNULL(@DmMa, N'') + N': khoá tạm do nhập sai SĐT / CCCD nhiều lần', 300);
                    DECLARE @DmNd NVARCHAR(MAX) = (SELECT Nd = N'Lúc ' + CONVERT(VARCHAR(5), GETDATE(), 108) + N' một điện thoại / mạng hiện trường nhập sai SĐT hoặc 4 số cuối CCCD 10 lần trong 10 phút nên bị khoá tạm ~'
                        + CAST(@DmMo AS NVARCHAR(5)) + N' phút' + ISNULL(N' (đuôi SĐT đã thử: ' + @DmSdt + N')', N'')
                        + N'. Có thể người lao động nhớ sai hoặc hồ sơ sai SĐT / CCCD: kiểm tra, sửa hồ sơ hoặc điểm danh hộ. Nếu không phải người của dự án → có thể có người dò mã, cân nhắc đổi mã QR điểm chấm công.',
                        Kieu = 'MOTLAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', d.UserId, 'NHAC', @DmTd, @DmNd,
                           N'/ChamCongChinhLy?chamnhanh=1&tab=duyet&duAnId=' + LOWER(CAST(@DmDa AS VARCHAR(36))) + N'&sk=khoatam', 'bad', 0, 0, GETDATE(), N'chamnhanh', GETDATE()
                    FROM @DmDen d;
                END TRY
                BEGIN CATCH END CATCH   -- thông báo lỗi không được làm hỏng lời khoá
            END
            SET @DmMsg = N'Bạn đã nhập sai số điện thoại / 4 số cuối CCCD quá nhiều lần nên tạm khoá. Thử lại sau khoảng ' + CAST(@DmMo AS NVARCHAR(5))
                       + N' phút. Kiểm tra lại số điện thoại đã đăng ký và 4 số cuối CCCD; nếu vẫn không được, báo tổ trưởng / người quản lý chấm công'
                       + CASE WHEN @DmDa IS NOT NULL THEN N' (đã được thông báo).' ELSE N'.' END;
            THROW 51301, @DmMsg, 1;
        END
        DECLARE @tok VARCHAR(64), @TheId UNIQUEIDENTIFIER, @NsQ UNIQUEIDENTIFIER, @DkQ UNIQUEIDENTIFIER, @DaQ UNIQUEIDENTIFIER, @Lech BIT = 0, @Cach VARCHAR(10) = 'QR';
        DECLARE @DiemId UNIQUEIDENTIFIER, @DaDiem UNIQUEIDENTIFIER, @HanTu DATE, @HanDen DATE, @HanMsg NVARCHAR(400), @LaTB BIT = 0;
        SET @tok = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Diem'), ''))));
        IF @iLenh LIKE 'diem-%' OR (@iLenh LIKE 'ql-%' AND @tok <> '')
        BEGIN
            IF LEN(@tok) = 40 AND @tok NOT LIKE '%[^0-9a-f]%' SELECT @DiemId = Id, @DaDiem = DuAnId FROM dbo.CL_CHAMNHANH_THE WHERE Token = @tok AND TrangThai = 1 AND Loai = 'DIEM';
            IF @DiemId IS NULL
            BEGIN
                INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, IP, ThietBi, NguoiCham) VALUES ('DIEM', 'TUCHOI', N'Mã điểm chấm công không hợp lệ', @iIP, @iThietBi, @u);
                THROW 51307, N'Mã QR điểm chấm công không hợp lệ hoặc đã đổi. Hỏi tổ trưởng mã mới.', 1;
            END
            -- 06/12 THỜI HẠN: mã điểm ngoài thời hạn hiệu lực → báo rõ, không cho chấm
            SELECT @HanTu = HieuLucTu, @HanDen = HetHan FROM dbo.CL_CHAMNHANH_THE WHERE Id = @DiemId;
            IF @HanDen < @HomNay OR @HanTu > @HomNay
            BEGIN
                SET @HanMsg = CASE WHEN @HanDen < @HomNay THEN N'Mã QR điểm chấm công của dự án đã hết hạn ngày ' + CONVERT(VARCHAR(10), @HanDen, 103) + N'. Liên hệ quản lý dự án để gia hạn hoặc lấy mã mới.'
                                   ELSE N'Mã QR điểm chấm công chỉ có hiệu lực từ ngày ' + CONVERT(VARCHAR(10), @HanTu, 103) + N'. Chưa chấm công được bằng mã này.' END;
                -- 06/12 (lượt 7): ghi kèm người giữ điện thoại đã khoá (nếu có) để quản lý biết AI đang bị chặn (tab Nhật ký)
                DECLARE @HanNs UNIQUEIDENTIFIER, @HanDk UNIQUEIDENTIFIER, @HanTb VARCHAR(64) = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.ThietBi'), ''))));
                IF LEN(@HanTb) = 40 AND @HanTb NOT LIKE '%[^0-9a-f]%'
                    SELECT TOP 1 @HanNs = NhanSuId, @HanDk = CASE WHEN NhanSuId IS NULL THEN DangKyId END FROM dbo.CL_CHAMNHANH_THE WHERE Token = @HanTb AND TrangThai = 1 AND Loai = 'THIETBI';
                INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DangKyId, DuAnId, TheId, IP, ThietBi, NguoiCham) VALUES ('DIEM', 'TUCHOI', LEFT(N'Mã điểm ngoài thời hạn: ' + @HanMsg, 300), @HanNs, @HanDk, @DaDiem, @DiemId, @iIP, @iThietBi, @u);
                THROW 51355, @HanMsg, 1;
            END
            SET @Cach = 'DIEM';
        END
        -- danh tính: thẻ QR cá nhân (Token) hoặc điện thoại đã khoá (ThietBi)
        SET @tok = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Token'), ''))));
        IF LEN(@tok) = 40 AND @tok NOT LIKE '%[^0-9a-f]%'
            SELECT @TheId = Id, @NsQ = NhanSuId, @DaQ = DuAnId FROM dbo.CL_CHAMNHANH_THE WHERE Token = @tok AND TrangThai = 1 AND Loai = 'CANHAN';
        -- 06/12 THỜI HẠN: thẻ QR riêng ngoài thời hạn hiệu lực
        IF @TheId IS NOT NULL
        BEGIN
            SELECT @HanTu = HieuLucTu, @HanDen = HetHan FROM dbo.CL_CHAMNHANH_THE WHERE Id = @TheId;
            IF @HanDen < @HomNay OR @HanTu > @HomNay
            BEGIN
                SET @HanMsg = CASE WHEN @HanDen < @HomNay THEN N'Thẻ QR chấm công của bạn đã hết hạn ngày ' + CONVERT(VARCHAR(10), @HanDen, 103) + N'. Liên hệ quản lý / tổ trưởng để gia hạn hoặc cấp thẻ mới.'
                                   ELSE N'Thẻ QR chấm công của bạn chỉ có hiệu lực từ ngày ' + CONVERT(VARCHAR(10), @HanTu, 103) + N'. Chưa chấm công được bằng thẻ này.' END;
                INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, TheId, IP, ThietBi, NguoiCham) VALUES ('QR', 'TUCHOI', LEFT(N'Thẻ ngoài thời hạn: ' + @HanMsg, 300), @NsQ, @DaQ, @TheId, @iIP, @iThietBi, @u);
                THROW 51356, @HanMsg, 1;
            END
        END
        IF @TheId IS NULL
        BEGIN
            SET @tok = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.ThietBi'), ''))));
            IF LEN(@tok) = 40 AND @tok NOT LIKE '%[^0-9a-f]%'
                SELECT @TheId = Id, @NsQ = NhanSuId, @DkQ = CASE WHEN NhanSuId IS NULL THEN DangKyId END, @DaQ = DuAnId,
                       @Lech = CASE WHEN ISNULL(HardwareHash, '') <> '' AND HardwareHash <> @Hash THEN 1 ELSE 0 END
                FROM dbo.CL_CHAMNHANH_THE WHERE Token = @tok AND TrangThai = 1 AND Loai = 'THIETBI';
            IF @TheId IS NOT NULL AND @Cach = 'QR' SET @Cach = 'DIEM';
            IF @TheId IS NOT NULL SET @LaTB = 1;
        END
        IF @DaDiem IS NOT NULL SET @DaQ = @DaDiem;   -- quét QR điểm của dự án nào thì chấm vào dự án đó
        -- 06/12 THỜI HẠN: điện thoại đã khoá chấm thẳng (không quét mã) — mã điểm đang dùng của dự án ngoài thời hạn thì không cho chấm / khai
        IF @LaTB = 1 AND @DiemId IS NULL AND @DaQ IS NOT NULL AND @iLenh IN ('qr-cham', 'diem-cham', 'qr-khai', 'diem-khai')
        BEGIN
            SELECT @HanTu = NULL, @HanDen = NULL;
            SELECT TOP 1 @HanTu = HieuLucTu, @HanDen = HetHan FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'DIEM' AND DuAnId = @DaQ AND TrangThai = 1 ORDER BY NgayCap DESC;
            IF @HanDen < @HomNay OR @HanTu > @HomNay
            BEGIN
                SET @HanMsg = CASE WHEN @HanDen < @HomNay THEN N'Mã QR chấm công của dự án đã hết hạn ngày ' + CONVERT(VARCHAR(10), @HanDen, 103) + N'. Liên hệ quản lý dự án để gia hạn.'
                                   ELSE N'Mã QR chấm công của dự án chỉ có hiệu lực từ ngày ' + CONVERT(VARCHAR(10), @HanTu, 103) + N'.' END;
                INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DangKyId, DuAnId, TheId, IP, ThietBi, NguoiCham) VALUES ('DIEM', 'TUCHOI', LEFT(N'Mã dự án ngoài thời hạn: ' + @HanMsg, 300), @NsQ, @DkQ, @DaQ, @TheId, @iIP, @iThietBi, @u);
                THROW 51355, @HanMsg, 1;
            END
        END
        -- CHỐNG CHẤM HỘ — 12/12 DUNG-CHUNG-MAY-1212 (chủ dự án): nhiều người lao động được DÙNG CHUNG một điện thoại → chỉ cảnh báo + ghi nhật ký «Dùng chung máy»;
        --   Cấu hình chung khoá CL_DUNGCHUNG_MAY {"Bat":false} → chặn chấm công như cũ (51338). Không nới xác minh SĐT + CCCD, hạn QR, GPS, ảnh.
        DECLARE @DcmTen NVARCHAR(400) = CASE WHEN @NsQ IS NOT NULL AND @Hash <> '' AND (@iLenh LIKE '%cham' OR @iLenh LIKE '%khai' OR @iLenh LIKE '%xem')
                                             THEN dbo.fn_CL_CHAMNHANH_DungChungMay(@Hash, @NsQ) END;
        IF @iLenh LIKE '%cham' AND @DcmTen IS NOT NULL AND dbo.fn_CL_CHAMNHANH_ChoDungChungMay() = 0
            THROW 51338, N'Điện thoại này vừa chấm công cho người khác trong 12 giờ qua. Mỗi người chấm bằng điện thoại của mình — nhờ tổ trưởng chấm hộ nếu hết pin / hỏng máy.', 1;
        -- người quản lý (đang đăng nhập, có phân quyền) quét mã chung: kèm lối mở Điểm danh / Duyệt của dự án này
        --   (có tài khoản đang đăng nhập → mở popup hệ thống; không tài khoản nhưng được CEO phân công → mở quản lý ngay trên trang quét mã)
        DECLARE @QL TINYINT = CASE WHEN @DaDiem IS NULL THEN 0 WHEN @u IS NOT NULL THEN dbo.fn_CL_CHAMNHANH_Quyen(@u, @DaDiem)
                                   WHEN @NsQ IS NOT NULL AND @TheId IS NOT NULL THEN dbo.fn_CL_CHAMNHANH_Quyen(N'ns:' + CAST(@NsQ AS VARCHAR(36)), @DaDiem) ELSE 0 END;
        DECLARE @ThemQL NVARCHAR(MAX) = CASE WHEN @QL > 0 THEN (SELECT @QL AS QuanLy, LOWER(CAST(@DaDiem AS VARCHAR(36))) AS DuAnId, CASE WHEN @u IS NULL THEN 1 END AS KhongTaiKhoan FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) END;
        IF @TheId IS NOT NULL AND @DkQ IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkQ AND TrangThai IN (0, 3) AND DuAnId = @DaQ)
            SELECT @TheId = NULL, @DkQ = NULL;
        -- điện thoại của người đã bị TỪ CHỐI tham gia: báo lý do mỗi lần quét (không cho chấm, không đăng ký lại)
        IF @TheId IS NULL AND LEN(@tok) = 40 AND @tok NOT LIKE '%[^0-9a-f]%'
        BEGIN
            DECLARE @TcTen NVARCHAR(200), @TcLyDo NVARCHAR(300), @TcDa UNIQUEIDENTIFIER, @TcLuc DATETIME, @TcDinhChi BIT = 0;
            SELECT TOP 1 @TcTen = k.HoTen, @TcLyDo = CASE WHEN k.TrangThai = 8 THEN k.LyDoDinhChi ELSE k.LyDo END, @TcDa = k.DuAnId,
                         @TcLuc = CASE WHEN k.TrangThai = 8 THEN k.NgayDinhChi ELSE k.NgayDuyet END, @TcDinhChi = CASE WHEN k.TrangThai = 8 THEN 1 ELSE 0 END
            FROM dbo.CL_CHAMNHANH_THE x JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = x.DangKyId
            WHERE x.Token = @tok AND x.Loai = 'THIETBI' AND k.TrangThai IN (8, 9) AND (@DaDiem IS NULL OR k.DuAnId = @DaDiem);
            IF @TcTen IS NOT NULL
            BEGIN
                SELECT (SELECT 1 AS TuChoi, @TcDinhChi AS DinhChi, @TcTen AS HoTen, @TcLyDo AS LyDo, CONVERT(VARCHAR(10), @TcLuc, 103) AS Ngay, d.TenDuAn, d.MaDuAn
                        FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @TcDa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
                RETURN;
            END
        END
        IF @TheId IS NOT NULL AND @NsQ IS NOT NULL AND @DaDiem IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DaQ, @HomNay) WHERE NhanSuId = @NsQ)
           AND dbo.fn_CL_CHAMNHANH_Quyen(N'ns:' + CAST(@NsQ AS VARCHAR(36)), @DaQ) = 0
            THROW 51308, N'Bạn chưa có trong danh sách nhân lực của dự án này. Liên hệ tổ trưởng.', 1;

        /* ---- 08/12: PHẢN HỒI 2 CHIỀU phía NGƯỜI LAO ĐỘNG (xem tin quản lý + gửi phản hồi), xác định theo thẻ ---- */
        IF @iLenh IN ('qr-ph-xem', 'qr-ph-noi')
        BEGIN
            IF @NsQ IS NULL AND @DkQ IS NULL THROW 51369, N'Chưa xác định được bạn — quét lại thẻ.', 1;
            IF @iLenh = 'qr-ph-noi'
            BEGIN
                DECLARE @phwNd NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.NoiDung'))), N'');
                IF @phwNd IS NULL THROW 51368, N'Nhập nội dung phản hồi.', 1;
                INSERT dbo.CL_CHAMNHANH_PHANHOI (DuAnId, NhanSuId, DangKyId, VaiTro, Nguoi, NoiDung, DaDocNL)
                SELECT @DaQ, @NsQ, @DkQ, 'NL', (SELECT TOP 1 HoTen FROM dbo.CL_CHAMNHANH_DANGKY WHERE ((@NsQ IS NOT NULL AND NhanSuId = @NsQ) OR (@DkQ IS NOT NULL AND Id = @DkQ)) AND DuAnId = @DaQ ORDER BY NgayTao DESC), LEFT(@phwNd, 1000), 1;
            END
            UPDATE dbo.CL_CHAMNHANH_PHANHOI SET DaDocNL = 1 WHERE DuAnId = @DaQ AND VaiTro = 'QL' AND DaDocNL = 0 AND ((@NsQ IS NOT NULL AND NhanSuId = @NsQ) OR (@DkQ IS NOT NULL AND DangKyId = @DkQ));
            SELECT (SELECT VaiTro, Nguoi, NoiDung, CONVERT(VARCHAR(16), NgayGui, 120) AS NgayGui FROM dbo.CL_CHAMNHANH_PHANHOI
                    WHERE DuAnId = @DaQ AND ((@NsQ IS NOT NULL AND NhanSuId = @NsQ) OR (@DkQ IS NOT NULL AND DangKyId = @DkQ)) ORDER BY NgayGui FOR JSON PATH) AS Json; RETURN;
        END

        /* ---- NGƯỜI QUẢN LÝ KHÔNG TÀI KHOẢN (CEO phân công) — điện thoại đã khoá với hồ sơ: dùng lệnh quản lý của dự án theo đúng quyền được giao ---- */
        IF @iLenh LIKE 'ql-%'
        BEGIN
            IF @TheId IS NULL OR @NsQ IS NULL THROW 51380, N'Điện thoại chưa xác nhận người quản lý — quét mã dự án và xác nhận SĐT + 4 số cuối CCCD trước.', 1;
            SET @iLenh = SUBSTRING(@iLenh, 4, 30);
            IF @iLenh NOT IN ('duan', 'tq', 'dd-ds', 'dd-luu', 'dd-anh', 'dx-ds', 'dx-duyet', 'dx-tuchoi', 'ds', 'cham', 'vitri', 'tk-ds', 'tk-ct', 'tk-duyet', 'tk-tuchoi', 'dk-ds', 'dk-anh', 'dk-duyet', 'dk-tuchoi', 'anh-ngay', 'anh-log', 'anh-bat', 'log', 'hau-kiem', 'chot-ds', 'uq-ds', 'uq-tim', 'uq-cap', 'uq-thuhoi')
                THROW 51319, N'Lệnh không hợp lệ.', 1;
            SET @u = N'ns:' + LOWER(CAST(@NsQ AS VARCHAR(36)));
            IF @DuAnId IS NULL SET @DuAnId = @DaDiem;
            GOTO CanTaiKhoan;
        END

        /* ---- QR điểm: chưa định danh → trả danh sách tổ trưởng cho bước đăng ký ---- */
        IF @iLenh = 'diem-xem' AND @TheId IS NULL
        BEGIN
            SELECT (SELECT 1 AS CanDinhDanh, d.TenDuAn, d.MaDuAn, JSON_QUERY(@ThemQL) AS Them,
                           JSON_QUERY(ISNULL((SELECT u.Id, MAX(u.HoTen) AS HoTen, MAX(u.VaiTro) AS VaiTro FROM (SELECT CAST(t.Id AS VARCHAR(36)) AS Id, t.HoTen, nl.VaiTro FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DaQ, @HomNay) nl JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
                                              WHERE nl.VaiTro LIKE N'%trưởng%' OR nl.VaiTro LIKE N'%chỉ huy%' OR nl.VaiTro LIKE N'%quản lý%' OR nl.VaiTro LIKE N'%CHT%' OR nl.VaiTro LIKE N'%giám sát%'
                                              UNION SELECT CAST(t.Id AS VARCHAR(36)), t.HoTen, N'Quản lý dự án' FROM dbo.DUAN_QUANLYDUAN dd JOIN dbo.TAIKHOAN a ON a.Id = dd.NguoiChuTriId JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId WHERE dd.Id = @DaQ
                                              -- 07/12 Đợt 3: người CEO phân công quản lý chấm công dự án này (người thực sự duyệt đăng ký) — trước đây bị sót
                                              UNION SELECT CAST(t.Id AS VARCHAR(36)), t.HoTen, N'Quản lý chấm công' FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId
                                              WHERE q.DuAnId = @DaQ AND q.TrangThai = 1 AND (q.Quyen & 4) = 4
                                                AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HomNay) = 1)
                                              ) u GROUP BY u.Id ORDER BY MAX(u.HoTen) FOR JSON PATH), N'[]')) AS ToTruong
                    FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DaQ FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        /* ---- LUỒNG 1: tra SĐT + 4 số cuối CCCD (định danh kép) ---- */
        IF @iLenh IN ('diem-tim', 'diem-kichhoat')
        BEGIN
            DECLARE @Sdt VARCHAR(20) = dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.SDT')), @C4 VARCHAR(4) = RIGHT(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.CCCD4'), ''))), 4);
            IF @Sdt IS NULL OR LEN(@Sdt) < 9 OR LEN(@C4) <> 4 THROW 51330, N'Nhập đủ số điện thoại và 4 số cuối CCCD.', 1;
            DECLARE @NsT UNIQUEIDENTIFIER, @SoKhop INT;
            -- khớp cả hai; nhiều hồ sơ khớp thì ưu tiên người có trong nhân lực dự án này
            DECLARE @khop TABLE (Id UNIQUEIDENTIFIER, TrongDA BIT);
            INSERT @khop SELECT t.Id, CASE WHEN EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DaQ, @HomNay) nl WHERE nl.NhanSuId = t.Id)
                                             OR dbo.fn_CL_CHAMNHANH_Quyen(N'ns:' + CAST(t.Id AS VARCHAR(36)), @DaQ) > 0
                                             OR dbo.fn_CL_CHAMNHANH_TkCongTy(t.Id) IS NOT NULL THEN 1 ELSE 0 END   -- nhân viên công ty: quét mã mọi dự án
            FROM dbo.THONGTINNHANSU t WHERE ISNULL(t.IsDeleted, 0) = 0 AND dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) = @Sdt AND RIGHT(LTRIM(RTRIM(t.CCCD)), 4) = @C4;
            IF (SELECT COUNT(*) FROM @khop WHERE TrongDA = 1) >= 1 DELETE @khop WHERE TrongDA = 0;
            SELECT @SoKhop = COUNT(*), @NsT = MAX(CAST(Id AS VARCHAR(36))) FROM @khop;
            IF ISNULL(@SoKhop, 0) = 0
            BEGIN
                INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, IP, ThietBi) VALUES ('DIEM', 'TUCHOI', N'Tra cứu: không khớp SĐT ' + RIGHT(@Sdt, 3), @DaQ, @iIP, @iThietBi);
                IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE SDT = @Sdt AND TrangThai IN (0, 3)) THROW 51331, N'Số điện thoại này đã đăng ký và đang chờ tổ trưởng duyệt.', 1;
                IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND dbo.fn_CL_CHAMNHANH_SoDT(SoDienThoai) = @Sdt)
                BEGIN
                    -- 12/12 DOMA-1212: nhắc còn mấy lần trước khi khoá tạm
                    DECLARE @DmCon INT = 10 - (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG WHERE IP = @iIP AND ThoiGian > DATEADD(MINUTE, -10, GETDATE()) AND KetQua = 'TUCHOI'
                                               AND (TheId IS NULL OR LyDo LIKE N'Tra cứu:%') AND CachCham IN ('QR', 'DIEM'));
                    DECLARE @DmMs2 NVARCHAR(400) = N'Số điện thoại và 4 số cuối CCCD không khớp hồ sơ.'
                        + CASE WHEN @iIP IS NOT NULL AND @DmCon BETWEEN 1 AND 5 THEN N' Còn ' + CAST(@DmCon AS NVARCHAR(5)) + N' lần thử trên máy / mạng này trước khi bị khoá tạm 10 phút — kiểm tra kỹ 4 số cuối CCCD.'
                               WHEN @iIP IS NOT NULL AND @DmCon <= 0 THEN N' Máy / mạng này sẽ bị khoá tạm 10 phút; người quản lý chấm công đã được thông báo nếu tiếp tục sai.' ELSE N'' END;
                    THROW 51332, @DmMs2, 1;
                END
                SELECT (SELECT 1 AS ChuaCo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
            END
            IF @SoKhop > 1 THROW 51333, N'Có nhiều hồ sơ trùng thông tin. Liên hệ tổ trưởng.', 1;
            IF NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DaQ, @HomNay) WHERE NhanSuId = @NsT) AND dbo.fn_CL_CHAMNHANH_Quyen(N'ns:' + CAST(@NsT AS VARCHAR(36)), @DaQ) = 0
               AND dbo.fn_CL_CHAMNHANH_TkCongTy(@NsT) IS NULL
                THROW 51334, N'Hồ sơ của bạn chưa được phân vào dự án này. Liên hệ tổ trưởng.', 1;
            -- đổi điện thoại / xoá lịch sử trình duyệt: KHÔNG chặn — cho kích hoạt lại, gắn cờ «Đổi thiết bị» để tổ trưởng kiểm tra 1 lần
            --   DUNG-CHUNG-MAY-1212: thẻ cũ nằm trên CHÍNH điện thoại này (cùng mã máy) → kích hoạt lại không phải «đổi thiết bị» (nhiều người dùng chung máy, đổi qua lại)
            DECLARE @DoiTB BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'THIETBI' AND TrangThai = 1 AND NhanSuId = @NsT
                                                     AND NOT (@Hash <> '' AND ISNULL(HardwareHash, '') = @Hash)) THEN 1 ELSE 0 END;
            -- chống chấm hộ → DUNG-CHUNG-MAY-1212: mặc định chỉ cảnh báo «dùng chung máy»; Cấu hình chung CL_DUNGCHUNG_MAY {"Bat":false} thì chặn như cũ
            DECLARE @DcmTen2 NVARCHAR(400) = CASE WHEN @Hash <> '' THEN dbo.fn_CL_CHAMNHANH_DungChungMay(@Hash, @NsT) END;
            IF @DcmTen2 IS NOT NULL AND dbo.fn_CL_CHAMNHANH_ChoDungChungMay() = 0
                THROW 51338, N'Điện thoại này vừa dùng chấm công cho người khác trong 12 giờ qua. Mỗi người dùng điện thoại của mình.', 1;
            IF @iLenh = 'diem-tim'
            BEGIN
                SELECT (SELECT 1 AS TimThay, t.HoTen, t.MaNhanSu AS MaNV, @DoiTB AS DoiThietBi, @DcmTen2 AS DungChungMay, (SELECT TOP 1 nl.VaiTro FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DaQ, @HomNay) nl WHERE nl.NhanSuId = t.Id) AS VaiTro, d.TenDuAn, d.MaDuAn FROM dbo.THONGTINNHANSU t, dbo.DUAN_QUANLYDUAN d WHERE t.Id = @NsT AND d.Id = @DaQ FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
                RETURN;
            END
            -- xác nhận + ảnh chân dung gốc → khoá vào điện thoại này
            DECLARE @j2 VARCHAR(MAX) = (SELECT AnhMat FROM OPENJSON(@j) WITH (AnhMat VARCHAR(MAX) '$.AnhMat'));   -- JSON_VALUE cắt ở 4000 ký tự
            DECLARE @AnhMat VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@j2"))', 'VARBINARY(MAX)');
            IF DATALENGTH(@AnhMat) < 3000 SET @AnhMat = NULL;   -- kích hoạt nhanh: không bắt chụp ảnh (mỗi lượt chấm đã chụp ảnh tại chỗ)
            IF DATALENGTH(@AnhMat) > 1500000 THROW 51337, N'Ảnh quá lớn.', 1;
            DECLARE @TokTB VARCHAR(40) = LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)), @TbMoi UNIQUEIDENTIFIER = NEWID();
            BEGIN TRAN;
            -- DUNG-CHUNG-MAY-1212: thẻ cũ cùng máy cũng thu hồi (mỗi người một thẻ điện thoại đang dùng), không báo «đổi thiết bị»
            UPDATE dbo.CL_CHAMNHANH_THE SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = CASE WHEN @DoiTB = 1 THEN N'doi-thiet-bi' ELSE N'kich-hoat-lai' END,
                   LyDoThuHoi = CASE WHEN @DoiTB = 1 THEN N'Kích hoạt lại trên điện thoại khác' ELSE N'Kích hoạt lại trên cùng điện thoại' END
            WHERE Loai = 'THIETBI' AND TrangThai = 1 AND NhanSuId = @NsT;
            INSERT dbo.CL_CHAMNHANH_THE (Id, Loai, NhanSuId, DuAnId, Token, NguoiCap, HardwareHash, SDT) VALUES (@TbMoi, 'THIETBI', @NsT, @DaQ, @TokTB, N'tu-kich-hoat', NULLIF(@Hash, ''), @Sdt);
            IF @AnhMat IS NOT NULL INSERT dbo.CL_CHAMNHANH_ANH (Loai, NhanSuId, TheId, Data) VALUES ('CHANDUNG', @NsT, @TbMoi, @AnhMat);
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, TheId, Ngay, IP, ThietBi, LAT, LON, DoChinhXacM, CanhBao)
            VALUES ('DIEM', 'OK', CASE WHEN @DoiTB = 1 THEN N'Đổi thiết bị: kích hoạt lại (SĐT + CCCD)' ELSE N'Kích hoạt điện thoại (định danh SĐT + CCCD)' END, @NsT, @DaQ, @TbMoi, @HomNay, @iIP, @iThietBi, @Lat, @Lon, @DoCX,
                    CASE WHEN @DoiTB = 1 THEN N'Đổi thiết bị' END);
            IF @DcmTen2 IS NOT NULL
                INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, Ngay, IP, ThietBi, CanhBao)
                VALUES ('TB', 'CANHBAO', LEFT(N'Dùng chung máy (xác nhận SĐT + CCCD) — 12 giờ qua máy này đã dùng cho: ' + @DcmTen2, 300), @NsT, @DaQ, @HomNay, @iIP, @iThietBi, N'Dùng chung máy');
            COMMIT;
            IF @DoiTB = 1
            BEGIN
                DECLARE @SkTB NVARCHAR(300) = (SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @NsT) + N' ĐỔI THIẾT BỊ (kích hoạt lại trên điện thoại khác) — kiểm tra lại 1 lần';
                EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DaQ, @SkTB, @u;
            END
            DECLARE @QL1 TINYINT = CASE WHEN @u IS NOT NULL THEN dbo.fn_CL_CHAMNHANH_Quyen(@u, @DaQ) ELSE dbo.fn_CL_CHAMNHANH_Quyen(N'ns:' + CAST(@NsT AS VARCHAR(36)), @DaQ) END;
            DECLARE @Them1 NVARCHAR(MAX) = (SELECT @TokTB AS ThietBi, NULLIF(@QL1, 0) AS QuanLy, CASE WHEN @QL1 > 0 THEN LOWER(CAST(@DaQ AS VARCHAR(36))) END AS DuAnId,
                                                   CASE WHEN @QL1 > 0 AND @u IS NULL THEN 1 END AS KhongTaiKhoan FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            EXEC dbo.sp_CL_CHAMNHANH_CaNhan 'xem', @NsT, NULL, @DaQ, @TbMoi, 'DIEM', @u, @iIP, @iThietBi, @j, 0, @Them1;
            RETURN;
        END

        /* ---- LUỒNG 2: đăng ký nhân sự mới (tạm duyệt) ---- */
        IF @iLenh = 'diem-dangky'
        BEGIN
            DECLARE @HoTenDk NVARCHAR(200) = dbo.fn_CL_CHAMNHANH_ChuanTen(LEFT(JSON_VALUE(@j, '$.HoTen'), 200)), @SdtDk VARCHAR(20) = dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.SDT')),
                    @CccdDk VARCHAR(20) = dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.CCCD')), @ToTr UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.ToTruongId'));
            IF LEN(@HoTenDk) < 4 OR CHARINDEX(N' ', @HoTenDk) = 0 THROW 51340, N'Nhập đầy đủ họ và tên.', 1;
            IF @SdtDk IS NULL OR LEN(@SdtDk) NOT BETWEEN 10 AND 11 THROW 51341, N'Số điện thoại không hợp lệ.', 1;
            IF @CccdDk IS NULL OR LEN(@CccdDk) NOT IN (9, 12) THROW 51342, N'Số CCCD phải có 12 số (CMND cũ 9 số).', 1;
            IF @ToTr IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @ToTr AND ISNULL(IsDeleted, 0) = 0) THROW 51343, N'Tổ trưởng không hợp lệ.', 1;
            IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND (dbo.fn_CL_CHAMNHANH_SoDT(SoDienThoai) = @SdtDk OR dbo.fn_CL_CHAMNHANH_SoDT(CCCD) = @CccdDk))
                THROW 51344, N'Số điện thoại hoặc CCCD đã có trên hệ thống — dùng «Xác nhận hồ sơ» thay vì đăng ký mới.', 1;
            IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE TrangThai IN (0, 3) AND (SDT = @SdtDk OR CCCD = @CccdDk))
                THROW 51345, N'Số điện thoại hoặc CCCD này đã đăng ký, đang chờ duyệt.', 1;
            IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE TrangThai = 9 AND DuAnId = @DaQ AND (SDT = @SdtDk OR CCCD = @CccdDk))
                THROW 51348, N'Đăng ký với số điện thoại / CCCD này đã bị từ chối tham gia dự án. Liên hệ tổ trưởng nếu có nhầm lẫn.', 1;
            -- 12/12 DANGKY-IP-1212 (chủ dự án): cả tổ đăng ký mới trên MỘT điện thoại / cùng mạng hiện trường → nới giới hạn theo IP:
            --   cho dùng chung máy (CL_DUNGCHUNG_MAY.Bat ≠ false) = $.DangKyMoiIPGio (mặc định 30 / giờ); chặn dùng chung = 5 / giờ như cũ.
            DECLARE @GhDkIP INT = CASE WHEN dbo.fn_CL_CHAMNHANH_ChoDungChungMay() = 1
                                       THEN ISNULL(TRY_CONVERT(INT, JSON_VALUE((SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CL_DUNGCHUNG_MAY' AND ISJSON(GiaTri) = 1), '$.DangKyMoiIPGio')), 30)
                                       ELSE 5 END;
            IF @GhDkIP < 1 SET @GhDkIP = 1;
            IF @iIP IS NOT NULL AND (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY WHERE IP = @iIP AND NgayTao > DATEADD(HOUR, -1, GETDATE())) >= @GhDkIP
                THROW 51346, N'Thiết bị / mạng này đã đăng ký quá nhiều lần trong 1 giờ. Thử lại sau, hoặc nhờ tổ trưởng thêm người lao động.', 1;
            DECLARE @b1 VARCHAR(MAX), @b2 VARCHAR(MAX);
            SELECT @b1 = AnhMat, @b2 = AnhCCCD FROM OPENJSON(@j) WITH (AnhMat VARCHAR(MAX) '$.AnhMat', AnhCCCD VARCHAR(MAX) '$.AnhCCCD');
            DECLARE @AnhM VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@b1"))', 'VARBINARY(MAX)'),
                    @AnhC VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@b2"))', 'VARBINARY(MAX)');
            IF ISNULL(DATALENGTH(@AnhM), 0) < 3000 OR ISNULL(DATALENGTH(@AnhC), 0) < 3000 THROW 51347, N'Cần chụp ảnh mặt trước CCCD và ảnh chân dung.', 1;
            IF DATALENGTH(@AnhM) > 1500000 OR DATALENGTH(@AnhC) > 1500000 THROW 51337, N'Ảnh quá lớn.', 1;
            DECLARE @DkMoi UNIQUEIDENTIFIER = NEWID(), @TbDk UNIQUEIDENTIFIER = NEWID(), @TokDk VARCHAR(40) = LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2));
            BEGIN TRAN;
            INSERT dbo.CL_CHAMNHANH_DANGKY (Id, DuAnId, HoTen, SDT, CCCD, ToTruongId, IP, ThietBi, MaXacNhan, LAT, LON, DoChinhXacM)
            VALUES (@DkMoi, @DaQ, @HoTenDk, @SdtDk, @CccdDk, @ToTr, @iIP, @iThietBi, LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)), @Lat, @Lon, @DoCX);
            INSERT dbo.CL_CHAMNHANH_THE (Id, Loai, DangKyId, DuAnId, Token, NguoiCap, HardwareHash, SDT) VALUES (@TbDk, 'THIETBI', @DkMoi, @DaQ, @TokDk, N'tu-dang-ky', NULLIF(@Hash, ''), @SdtDk);
            INSERT dbo.CL_CHAMNHANH_ANH (Loai, DangKyId, TheId, Data) VALUES ('CHANDUNG', @DkMoi, @TbDk, @AnhM), ('CCCD', @DkMoi, @TbDk, @AnhC);
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DangKyId, DuAnId, TheId, Ngay, IP, ThietBi, LAT, LON, DoChinhXacM, KhoangCachM)
            VALUES ('DIEM', 'OK', N'Đăng ký nhân sự mới (tạm duyệt)', @DkMoi, @DaQ, @TbDk, @HomNay, @iIP, @iThietBi, @Lat, @Lon, @DoCX,
                    dbo.fn_CL_CHAMNHANH_KhoangCach((SELECT TOP 1 LAT FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DaQ), (SELECT TOP 1 LON FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DaQ), @Lat, @Lon));
            COMMIT;
            DECLARE @SkDk NVARCHAR(300) = N'Nhân sự mới đăng ký: ' + @HoTenDk + N' (SĐT ' + @SdtDk + N') — cần đối chiếu ảnh CCCD';
            EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DaQ, @SkDk, @u, @ToTr, 1;
            DECLARE @Them2 NVARCHAR(MAX) = (SELECT @TokDk AS ThietBi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            EXEC dbo.sp_CL_CHAMNHANH_CaNhan 'xem', NULL, @DkMoi, @DaQ, @TbDk, 'DIEM', @u, @iIP, @iThietBi, @j, 0, @Them2;
            RETURN;
        END

        /* ---- người đăng ký SỬA LẠI đăng ký bị trả về (hoặc đang chờ) — chỉ bằng điện thoại đã khoá với đăng ký đó ---- */
        IF @iLenh = 'diem-sua'
        BEGIN
            IF @TheId IS NULL OR @DkQ IS NULL THROW 51349, N'Không tìm thấy đăng ký trên điện thoại này.', 1;
            DECLARE @HtS NVARCHAR(200) = dbo.fn_CL_CHAMNHANH_ChuanTen(LEFT(JSON_VALUE(@j, '$.HoTen'), 200)), @SdS VARCHAR(20) = dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.SDT')),
                    @CcS VARCHAR(20) = dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.CCCD')), @TtS UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.ToTruongId'));
            IF LEN(@HtS) < 4 OR CHARINDEX(N' ', @HtS) = 0 THROW 51340, N'Nhập đầy đủ họ và tên.', 1;
            IF @SdS IS NULL OR LEN(@SdS) NOT BETWEEN 10 AND 11 THROW 51341, N'Số điện thoại không hợp lệ.', 1;
            IF @CcS IS NULL OR LEN(@CcS) NOT IN (9, 12) THROW 51342, N'Số CCCD phải có 12 số (CMND cũ 9 số).', 1;
            IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND (dbo.fn_CL_CHAMNHANH_SoDT(SoDienThoai) = @SdS OR dbo.fn_CL_CHAMNHANH_SoDT(CCCD) = @CcS))
                THROW 51344, N'Số điện thoại hoặc CCCD đã có trên hệ thống — dùng «Xác nhận hồ sơ» thay vì đăng ký mới.', 1;
            IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id <> @DkQ AND TrangThai IN (0, 3) AND (SDT = @SdS OR CCCD = @CcS))
                THROW 51345, N'Số điện thoại hoặc CCCD này đã có đăng ký khác đang chờ duyệt.', 1;
            DECLARE @s1 VARCHAR(MAX), @s2 VARCHAR(MAX);
            SELECT @s1 = AnhMat, @s2 = AnhCCCD FROM OPENJSON(@j) WITH (AnhMat VARCHAR(MAX) '$.AnhMat', AnhCCCD VARCHAR(MAX) '$.AnhCCCD');
            DECLARE @AnhM2 VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@s1"))', 'VARBINARY(MAX)'),
                    @AnhC2 VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@s2"))', 'VARBINARY(MAX)');
            IF DATALENGTH(@AnhM2) > 1500000 OR DATALENGTH(@AnhC2) > 1500000 THROW 51337, N'Ảnh quá lớn.', 1;
            BEGIN TRAN;
            UPDATE dbo.CL_CHAMNHANH_DANGKY SET HoTen = @HtS, SDT = @SdS, CCCD = @CcS, ToTruongId = ISNULL(@TtS, ToTruongId), TrangThai = 0, LyDo = NULL, NguoiDuyet = NULL, NgayDuyet = NULL,
                   LAT = ISNULL(@Lat, LAT), LON = ISNULL(@Lon, LON), DoChinhXacM = CASE WHEN @Lat IS NULL THEN DoChinhXacM ELSE @DoCX END,
                   MaXacNhan = ISNULL(MaXacNhan, LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)))
            WHERE Id = @DkQ;
            IF DATALENGTH(@AnhM2) >= 3000 BEGIN UPDATE dbo.CL_CHAMNHANH_ANH SET Data = NULL WHERE DangKyId = @DkQ AND Loai = 'CHANDUNG'; INSERT dbo.CL_CHAMNHANH_ANH (Loai, DangKyId, TheId, Data) VALUES ('CHANDUNG', @DkQ, @TheId, @AnhM2); END
            IF DATALENGTH(@AnhC2) >= 3000 BEGIN UPDATE dbo.CL_CHAMNHANH_ANH SET Data = NULL WHERE DangKyId = @DkQ AND Loai = 'CCCD'; INSERT dbo.CL_CHAMNHANH_ANH (Loai, DangKyId, TheId, Data) VALUES ('CCCD', @DkQ, @TheId, @AnhC2); END
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DangKyId, DuAnId, TheId, Ngay, IP, ThietBi) VALUES ('DIEM', 'OK', N'Sửa và gửi lại đăng ký', @DkQ, @DaQ, @TheId, @HomNay, @iIP, @iThietBi);
            COMMIT;
            DECLARE @SkS NVARCHAR(300) = N'Nhân sự mới gửi lại đăng ký đã sửa: ' + @HtS + N' (SĐT ' + @SdS + N')';
            EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DaQ, @SkS, @u, @TtS, 1;
            EXEC dbo.sp_CL_CHAMNHANH_CaNhan 'xem', NULL, @DkQ, @DaQ, @TheId, 'DIEM', @u, @iIP, @iThietBi, @j, 0, @ThemQL;
            RETURN;
        END

        IF @TheId IS NULL
        BEGIN
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, IP, ThietBi, NguoiCham) VALUES (@Cach, 'TUCHOI', N'Thẻ / thiết bị không hợp lệ hoặc đã thu hồi', @iIP, @iThietBi, @u);
            THROW 51302, N'Thẻ chấm công không hợp lệ hoặc đã bị thu hồi. Liên hệ tổ trưởng để cấp lại.', 1;
        END
        /* 07/12 đợt 3: ĐỀ XUẤT tăng ca / nghỉ / chuyển tổ của người lao động (trang quét mã) → sp_CL_DEXUAT */
        IF @iLenh IN ('qr-dx', 'diem-dx', 'qr-dx-ds', 'diem-dx-ds', 'qr-dx-huy', 'diem-dx-huy')
        BEGIN
            IF @NsQ IS NULL OR @DaQ IS NULL THROW 51481, N'Điện thoại / thẻ chưa gắn với hồ sơ người lao động của dự án — chưa gửi đề xuất được.', 1;
            DECLARE @LenhDx VARCHAR(20) = CASE WHEN @iLenh LIKE '%-ds' THEN 'cua-toi' WHEN @iLenh LIKE '%-huy' THEN 'huy' ELSE 'gui' END;
            DECLARE @NguoiDx NVARCHAR(100) = ISNULL(@u, N'ns:' + LOWER(CAST(@NsQ AS VARCHAR(36))));
            EXEC dbo.sp_CL_DEXUAT @LenhDx, @j, @NguoiDx, @NsQ, @DaQ;
            RETURN;
        END
        -- 06/12 (lượt 6) THỜI HẠN: mã / thẻ đang dùng còn ≤ 7 ngày → báo trước cho người lao động trên trang quét (Them.HanDen / HanLoai: THE | MA)
        DECLARE @HanThe DATE = (SELECT HetHan FROM dbo.CL_CHAMNHANH_THE WHERE Id = @TheId AND Loai = 'CANHAN'),
                @HanMa DATE = CASE WHEN @Cach = 'DIEM' AND @DaQ IS NOT NULL THEN (SELECT TOP 1 HetHan FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'DIEM' AND DuAnId = @DaQ AND TrangThai = 1 ORDER BY NgayCap DESC) END;
        DECLARE @HanBao DATE = CASE WHEN @HanThe IS NOT NULL AND (@HanMa IS NULL OR @HanThe <= @HanMa) THEN @HanThe ELSE @HanMa END;
        IF @HanBao >= @HomNay AND @HanBao <= DATEADD(DAY, 7, @HomNay)
            SET @ThemQL = JSON_MODIFY(JSON_MODIFY(ISNULL(@ThemQL, N'{}'), '$.HanDen', CONVERT(VARCHAR(10), @HanBao, 23)), '$.HanLoai', CASE WHEN @HanBao = @HanThe THEN 'THE' ELSE 'MA' END);
        DECLARE @Mode VARCHAR(10) = CASE WHEN @iLenh IN ('qr-cham', 'diem-cham') THEN 'cham' WHEN @iLenh IN ('qr-khai', 'diem-khai') THEN 'khai' ELSE 'xem' END;
        IF @DcmTen IS NOT NULL SET @ThemQL = JSON_MODIFY(ISNULL(@ThemQL, N'{}'), '$.DungChungMay', @DcmTen);   -- DUNG-CHUNG-MAY-1212: trang quét hiện cảnh báo vàng
        EXEC dbo.sp_CL_CHAMNHANH_CaNhan @Mode, @NsQ, @DkQ, @DaQ, @TheId, @Cach, @u, @iIP, @iThietBi, @j, @Lech, @ThemQL;
        IF @DcmTen IS NOT NULL AND @Mode IN ('cham', 'khai')
           AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG WHERE CachCham = 'TB' AND NhanSuId = @NsQ AND ThoiGian > DATEADD(MINUTE, -10, GETDATE()) AND LyDo LIKE N'Dùng chung máy (' + CASE @Mode WHEN 'cham' THEN N'chấm' ELSE N'khai' END + N'%')
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, TheId, Ngay, IP, ThietBi, CanhBao)
            VALUES ('TB', 'CANHBAO', LEFT(N'Dùng chung máy (' + CASE @Mode WHEN 'cham' THEN N'chấm công' ELSE N'khai sản lượng' END + N') — 12 giờ qua máy này đã dùng cho: ' + @DcmTen, 300),
                    @NsQ, @DaQ, NULL, @HomNay, @iIP, @iThietBi, N'Dùng chung máy');
        RETURN;
    END

    /* =============================== CẦN TÀI KHOẢN (hoặc người quản lý quét mã: @u = 'ns:<NhanSuId>') =============================== */
    CanTaiKhoan:
    IF @u IS NULL THROW 51310, N'Vui lòng đăng nhập.', 1;
    /* 06/12: UỶ QUYỀN CHẤM CÔNG NHIỀU CẤP (uq_chamcong_nhieucap_06-12.sql) — tài khoản (chamnhanh-uq-*) và người quản lý quét mã (ql-uq-*) */
    IF @iLenh LIKE 'uq-%' BEGIN EXEC dbo.sp_CL_CHAMNHANH_UYQUYEN @iLenh, @j, @u, @DuAnId; RETURN; END

    /* ---------- cá nhân có tài khoản: bảng chấm công của mình + tự chấm / tự khai ---------- */
    IF @iLenh IN ('toi', 'toi-cham', 'toi-khai', 'toi-dx', 'toi-dx-ds', 'toi-dx-huy')
    BEGIN
        DECLARE @NsTk UNIQUEIDENTIFIER = (SELECT TOP 1 NhanSuId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
        IF @NsTk IS NULL THROW 51350, N'Tài khoản chưa gắn hồ sơ nhân sự.', 1;
        DECLARE @dsDa TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @dsDa SELECT DISTINCT n.DuAnId FROM dbo.NHANSUCHINHLY n WHERE n.NhanSuId = @NsTk AND ISNULL(n.IsDeleted, 0) = 0 AND n.DuAnId IS NOT NULL
        UNION SELECT n.DuAnId FROM dbo.HR_NHANSU_DUAN n WHERE n.NhanSuId = @NsTk AND ISNULL(n.IsDeleted, 0) = 0 AND n.DuAnId IS NOT NULL
              AND ISNULL(n.TuNgay, '1900-01-01') <= @HomNay AND ISNULL(n.DenNgay, '9999-12-31') >= @HomNay;
        -- nhân viên công ty: chấm ở dự án vừa quét mã dù không có trong nhân lực dự án
        IF @DuAnId IS NOT NULL AND dbo.fn_CL_CHAMNHANH_TkCongTy(@NsTk) IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND ISNULL(IsDeleted, 0) = 0)
            INSERT @dsDa SELECT @DuAnId WHERE NOT EXISTS (SELECT 1 FROM @dsDa WHERE Id = @DuAnId);
        IF @DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM @dsDa WHERE Id = @DuAnId)
            SET @DuAnId = (SELECT TOP 1 x.Id FROM @dsDa x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.Id ORDER BY dbo.fn_CL_BM12_LaSoHoa(d.Id) DESC, d.MaDuAn);
        IF @DuAnId IS NULL THROW 51351, N'Bạn chưa thuộc dự án số hoá – chỉnh lý nào.', 1;
        IF @iLenh LIKE 'toi-dx%'   -- 07/12 đợt 3: đề xuất tăng ca / nghỉ / chuyển tổ
        BEGIN
            DECLARE @LenhDxT VARCHAR(20) = CASE @iLenh WHEN 'toi-dx-ds' THEN 'cua-toi' WHEN 'toi-dx-huy' THEN 'huy' ELSE 'gui' END;
            EXEC dbo.sp_CL_DEXUAT @LenhDxT, @j, @u, @NsTk, @DuAnId;
            RETURN;
        END
        DECLARE @ThemTk NVARCHAR(MAX) = (SELECT JSON_QUERY((SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn FROM @dsDa x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.Id ORDER BY d.MaDuAn FOR JSON PATH)) AS DuAn,
                                                CAST(@DuAnId AS VARCHAR(36)) AS DuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        DECLARE @ModeTk VARCHAR(10) = CASE @iLenh WHEN 'toi-cham' THEN 'cham' WHEN 'toi-khai' THEN 'khai' ELSE 'xem' END;
        EXEC dbo.sp_CL_CHAMNHANH_CaNhan @ModeTk, @NsTk, NULL, @DuAnId, NULL, 'TK', @u, @iIP, @iThietBi, @j, 0, @ThemTk;
        RETURN;
    END

    /* ---------- 05/12: BẢNG CÔNG THÁNG (đợt 3) — bc-thang · bc-sua · bc-chot · bc-mokhoa ----------
       Phạm vi như «Hôm nay»: ceo / quản trị / quyền xem «Quản lý chấm công» → toàn công ty; còn lại → cấp dưới (nhiều cấp).
       Chốt 3 cấp: 1 trưởng phòng (người quản lý của người đó) · 2 kế toán (quyền Duyệt / Cập nhật «Quản lý chấm công») · 3 ceo (khoá). Sửa tay ngày (có lý do) → bỏ duyệt dòng đó, ghi nhật ký. */
    /* 05/12 đợt 4: CHI PHÍ NHÂN CÔNG TẠM TÍNH (chỉ đọc) — quyền kiểm trong sp_HR_ChiPhiNhanCong_Thang (ceo / quyền xem Lương hoặc Dashboard tài chính) */
    /* 05/12 đợt 5: VẬN HÀNH THÁNG — chi phí chung công ty + nhập doanh thu nhanh (quyền kiểm trong sp_TC_VanHanh: ceo / Dashboard tài chính / Lương) */
    IF @iLenh LIKE 'vh-%'
    BEGIN
        IF @u IS NULL OR @u LIKE N'ns:%' THROW 51380, N'Cần đăng nhập tài khoản.', 1;
        EXEC dbo.sp_TC_VanHanh @iLenh, @j, @u;
        RETURN;
    END
    IF @iLenh = 'bc-chiphi'
    BEGIN
        IF @u IS NULL OR @u LIKE N'ns:%' THROW 51380, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @ThCp DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Thang') + '-01'), DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1));
        EXEC dbo.sp_HR_ChiPhiNhanCong_Thang @ThCp, @u;
        RETURN;
    END
    IF @iLenh IN ('bc-thang', 'bc-sua', 'bc-chot', 'bc-mokhoa')
    BEGIN
        IF @u IS NULL OR @u LIKE N'ns:%' THROW 51380, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @TkC3 UNIQUEIDENTIFIER, @VtC3 UNIQUEIDENTIFIER;
        SELECT TOP 1 @TkC3 = Id, @VtC3 = VaiTroId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0;
        DECLARE @LaCeo3 BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 THEN 1 ELSE 0 END;
        DECLARE @LaKt3 BIT = CASE WHEN @LaCeo3 = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 THEN 1 ELSE 0 END;
        DECLARE @XemHet3 BIT = CASE WHEN @LaKt3 = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1   /* 07/12: xem TOÀN công ty = Sửa/Duyệt «Quản lý chấm công» hoặc Xem «Lương» (Xem QLCC nằm trong nhóm mặc định — chỉ thấy cấp dưới) */ THEN 1 ELSE 0 END;
        DECLARE @Th3 DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Thang') + '-01'), DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1));
        SET @Th3 = DATEFROMPARTS(YEAR(@Th3), MONTH(@Th3), 1);
        DECLARE @Th3b DATE = EOMONTH(@Th3);
        -- người trong phạm vi (NV công ty, có làm trong tháng, thuộc diện chấm công)
        DECLARE @Pv3 TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, LaCapDuoi BIT);
        ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkC3 AND ISNULL(a.IsDeleted, 0) = 0
                      UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
        INSERT @Pv3
        SELECT a.Id, CASE WHEN a.Id IN (SELECT Id FROM cap) THEN 1 ELSE 0 END
        FROM dbo.TAIKHOAN a
        JOIN dbo.THONGTINNHANSU t ON t.Id = ISNULL(a.NhanSuId, (SELECT TOP 1 x.Id FROM dbo.THONGTINNHANSU x WHERE x.MaNhanSu = a.UserName AND ISNULL(x.IsDeleted, 0) = 0)) AND ISNULL(t.IsDeleted, 0) = 0
        CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(t.Id, @Th3, @Th3b) lk
        WHERE ISNULL(a.IsDeleted, 0) = 0 AND LOWER(a.UserName) NOT IN (N'ceo', N'admin') AND ISNULL(t.IsChamCong, 1) = 1 AND lk.CoLam = 1 AND ISNULL(t.LoaiNhanVienId, 0) <> 9
          AND (@XemHet3 = 1 OR a.Id IN (SELECT Id FROM cap))
        OPTION (MAXRECURSION 10);
        IF NOT EXISTS (SELECT 1 FROM @Pv3) THROW 51381, N'Bạn chưa quản lý nhân viên công ty nào (không có cấp dưới, không có quyền xem «Quản lý chấm công»).', 1;
        DECLARE @Ids3 NVARCHAR(MAX);

        IF @iLenh = 'bc-sua'
        BEGIN
            DECLARE @TkS UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.TaiKhoanId')), @NgS DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')),
                    @MaS VARCHAR(5) = UPPER(ISNULL(JSON_VALUE(@j, '$.Ma'), '')), @LyS NVARCHAR(500) = LTRIM(RTRIM(LEFT(ISNULL(JSON_VALUE(@j, '$.LyDo'), N''), 500)));
            IF NOT EXISTS (SELECT 1 FROM @Pv3 WHERE TkId = @TkS) THROW 51382, N'Người này không thuộc phạm vi bạn quản lý.', 1;
            IF @TkS = @TkC3 AND @LaCeo3 = 0 THROW 51383, N'Không tự sửa công của mình — gửi đơn bổ sung công.', 1;
            IF @LaKt3 = 0 AND dbo.fn_HR_LaQuanLyCua(@u, @TkS) = 0 THROW 51384, N'Chỉ người quản lý trực tiếp / kế toán / ceo được sửa.', 1;
            IF @NgS IS NULL OR @NgS < @Th3 OR @NgS > @Th3b THROW 51385, N'Ngày không thuộc tháng đang xem.', 1;
            IF @MaS NOT IN ('X', 'NP', 'KL', 'WFH', 'CT', 'V', 'BO') THROW 51386, N'Mã không hợp lệ (X đủ công · NP nghỉ phép · KL không lương · WFH tại nhà · CT công tác · V vắng · BO bỏ sửa tay).', 1;
            IF EXISTS (SELECT 1 FROM dbo.HR_CONG_THANG WHERE Thang = @Th3 AND TaiKhoanId = @TkS AND TrangThai = 3) THROW 51387, N'Tháng của người này đã ceo chốt (khoá) — cần ceo mở khoá.', 1;
            DECLARE @SauChiS BIT = ISNULL(dbo.fn_HR_LUONG_KhoaChiTra(YEAR(@Th3), MONTH(@Th3)), 0);   -- 10/12 Đợt 6: lương tháng đã chốt chi trả → chỉ ceo sửa công, ghi «sau chi trả»
            IF @SauChiS = 1 AND @LaCeo3 = 0 THROW 51378, N'Tháng này đã chốt chi trả lương — chỉ ceo được sửa công (có lý do, lưu lịch sử).', 1;
            IF @MaS <> 'BO' AND LEN(@LyS) < 5 THROW 51389, N'Ghi rõ lý do sửa (ít nhất 5 ký tự).', 1;
            UPDATE dbo.HR_CONG_THANG_SUA SET DaHuy = 1, NguoiHuy = @u, NgayHuy = GETDATE() WHERE TaiKhoanId = @TkS AND Ngay = @NgS AND DaHuy = 0;
            IF @MaS <> 'BO' INSERT dbo.HR_CONG_THANG_SUA (TaiKhoanId, Ngay, Ma, LyDo, NguoiSua) VALUES (@TkS, @NgS, @MaS, @LyS, @u);
            UPDATE dbo.HR_CONG_THANG SET TrangThai = 0, NguoiDuyet1 = NULL, NgayDuyet1 = NULL, NguoiDuyet2 = NULL, NgayDuyet2 = NULL WHERE Thang = @Th3 AND TaiKhoanId = @TkS AND TrangThai IN (1, 2);
            INSERT dbo.HR_CONG_THANG_LS (Thang, TaiKhoanId, HanhDong, NoiDung, Nguoi) VALUES (@Th3, @TkS, 'SUA', CONVERT(VARCHAR(10), @NgS, 103) + N' → ' + @MaS + ISNULL(N': ' + NULLIF(@LyS, N''), N'') + CASE WHEN @SauChiS = 1 THEN N' (sửa sau chi trả)' ELSE N'' END, @u);
            SET @Ids3 = (SELECT JSON_QUERY('["' + CAST(@TkS AS VARCHAR(36)) + '"]'));
            EXEC dbo.sp_HR_CongThang_TongHop @Th3, @Ids3, @u;
            SELECT (SELECT 1 AS Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END

        IF @iLenh IN ('bc-chot', 'bc-mokhoa')
        BEGIN
            DECLARE @Chon3 TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY);
            IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TatCa')), 0) = 1 INSERT @Chon3 SELECT TkId FROM @Pv3;
            ELSE INSERT @Chon3 SELECT DISTINCT p.TkId FROM OPENJSON(@j, '$.Ids') x JOIN @Pv3 p ON p.TkId = TRY_CONVERT(UNIQUEIDENTIFIER, x.value);
            DECLARE @SoC3 INT = 0;
            IF @iLenh = 'bc-mokhoa'
            BEGIN
                IF @LaCeo3 = 0 THROW 51379, N'Chỉ ceo mở khoá bảng công đã chốt.', 1;
                UPDATE c SET TrangThai = 0, NguoiChot = NULL, NgayChot = NULL, NguoiDuyet2 = NULL, NgayDuyet2 = NULL, NguoiDuyet1 = NULL, NgayDuyet1 = NULL
                FROM dbo.HR_CONG_THANG c JOIN @Chon3 x ON x.TkId = c.TaiKhoanId WHERE c.Thang = @Th3 AND c.TrangThai > 0;
                SET @SoC3 = @@ROWCOUNT;
                INSERT dbo.HR_CONG_THANG_LS (Thang, HanhDong, NoiDung, Nguoi) VALUES (@Th3, 'MOKHOA', CAST(@SoC3 AS NVARCHAR(10)) + N' người — ' + ISNULL(LEFT(JSON_VALUE(@j, '$.LyDo'), 300), N''), @u);
                SELECT (SELECT @SoC3 AS SoXuLy FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
            END
            -- tổng hợp lại trước khi chốt (dòng tạm tính lấy số mới nhất)
            SET @Ids3 = (SELECT '[' + STRING_AGG('"' + CAST(TkId AS VARCHAR(36)) + '"', ',') + ']' FROM @Chon3);
            IF @Ids3 IS NOT NULL EXEC dbo.sp_HR_CongThang_TongHop @Th3, @Ids3, @u;
            -- 10/12 Đợt 7: nhân viên khiếu nại bảng công chưa được xử lý → không duyệt / chốt người đó (xử lý khiếu nại trước)
            DECLARE @SoKn3 INT = 0;
            DELETE x FROM @Chon3 x WHERE EXISTS (SELECT 1 FROM dbo.HR_CONG_THANG_NVXN v WHERE v.Thang = @Th3 AND v.TaiKhoanId = x.TkId AND v.TrangThai = 'KHIEUNAI' AND v.NgayXuLy IS NULL);
            SET @SoKn3 = @@ROWCOUNT;
            IF @LaCeo3 = 1
                UPDATE c SET TrangThai = 3, NguoiChot = @u, NgayChot = GETDATE(), LechSauChot = 0 FROM dbo.HR_CONG_THANG c JOIN @Chon3 x ON x.TkId = c.TaiKhoanId WHERE c.Thang = @Th3 AND c.TrangThai < 3;
            ELSE IF @LaKt3 = 1
                UPDATE c SET TrangThai = 2, NguoiDuyet2 = @u, NgayDuyet2 = GETDATE() FROM dbo.HR_CONG_THANG c JOIN @Chon3 x ON x.TkId = c.TaiKhoanId WHERE c.Thang = @Th3 AND c.TrangThai < 2 AND c.TaiKhoanId <> @TkC3;
            ELSE
                UPDATE c SET TrangThai = 1, NguoiDuyet1 = @u, NgayDuyet1 = GETDATE() FROM dbo.HR_CONG_THANG c JOIN @Chon3 x ON x.TkId = c.TaiKhoanId
                WHERE c.Thang = @Th3 AND c.TrangThai = 0 AND c.TaiKhoanId <> @TkC3 AND dbo.fn_HR_LaQuanLyCua(@u, c.TaiKhoanId) = 1;
            SET @SoC3 = @@ROWCOUNT;
            INSERT dbo.HR_CONG_THANG_LS (Thang, HanhDong, NoiDung, Nguoi) VALUES (@Th3, CASE WHEN @LaCeo3 = 1 THEN 'CHOT' WHEN @LaKt3 = 1 THEN 'DUYET_KT' ELSE 'DUYET_TP' END, CAST(@SoC3 AS NVARCHAR(10)) + N' người', @u);
            SELECT (SELECT @SoC3 AS SoXuLy, CASE WHEN @LaCeo3 = 1 THEN 3 WHEN @LaKt3 = 1 THEN 2 ELSE 1 END AS Cap, @SoKn3 AS SoKhieuNai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END

        -- bc-thang: tổng hợp lại dòng tạm tính rồi trả bảng
        SET @Ids3 = (SELECT '[' + STRING_AGG('"' + CAST(TkId AS VARCHAR(36)) + '"', ',') + ']' FROM @Pv3);
        IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.KhongTongHop')), 0) = 0 EXEC dbo.sp_HR_CongThang_TongHop @Th3, @Ids3, @u;
        SELECT (SELECT CONVERT(VARCHAR(7), @Th3, 126) AS Thang, @LaCeo3 AS LaCeo, @LaKt3 AS LaKeToan,
                       CASE WHEN @LaCeo3 = 1 OR (dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') | dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'dashboardtaichinhcontroller')) & 1 = 1 THEN 1 ELSE 0 END AS XemChiPhi,
                       (SELECT TOP 1 CongChuan FROM dbo.HR_CONG_THANG WHERE Thang = @Th3) AS CongChuan,
                       CONVERT(VARCHAR(10), dbo.fn_CC_BangCong_HanXn(@Th3), 23) AS HanXacNhan,
                       (SELECT COUNT(*) FROM dbo.HR_CC_DOICA d WHERE d.TrangThai = 'CHO' AND d.TaiKhoanId <> @TkC3 AND (@LaKt3 = 1 OR dbo.fn_HR_LaQuanLyCua(@u, d.TaiKhoanId) = 1)) AS DoiCaCho,   -- Đợt 8   -- Đợt 7: hạn nhân viên xác nhận (quá hạn không phản hồi = đồng ý)
                       JSON_QUERY(ISNULL((SELECT CAST(c.TaiKhoanId AS VARCHAR(36)) AS TkId, c.HoTen, c.PhongBan, c.CongChuan, c.NgayCong, c.GioCong, c.GioOT, c.SoMuon, c.PhutMuon, c.ThieuRa, c.Vang,
                                                 c.NghiPhep, c.NghiKhongLuong, c.LamTaiNha, c.CongTac, c.TrangThai, c.LechSauChot, c.NguoiDuyet1, c.NguoiDuyet2, c.NguoiChot,
                                                 (SELECT TOP (1) l.LoaiNhanVienId FROM dbo.TAIKHOAN t JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId OR (t.NhanSuId IS NULL AND n.MaNhanSu IN (t.MaNV, t.UserName) AND ISNULL(n.IsDeleted, 0) = 0)
                                                  CROSS APPLY dbo.fn_HR_NhanSu_LoaiTaiNgay(n.Id, @Th3b) l WHERE t.Id = c.TaiKhoanId) AS LoaiNv, (SELECT TOP (1) tk.MaNV FROM dbo.TAIKHOAN tk WHERE tk.Id = c.TaiKhoanId) AS MaNv,
                                                 p.LaCapDuoi, CASE WHEN c.TaiKhoanId = @TkC3 THEN 1 ELSE 0 END AS LaToi, JSON_QUERY(c.ChiTiet) AS Ngay,
                                                 c.OtKhai, c.OtLech, xn.TrangThai AS NvXn, v.NoiDung AS NvNoiDung, v.TraLoi AS NvTraLoi, v.NguoiXuLy AS NvNguoiXuLy,   -- Đợt 7
                                                 CONVERT(VARCHAR(16), v.NgayGui, 120) AS NvNgayGui,
                                                 (SELECT SUM(pn.ConLai) FROM dbo.fn_HR_PhepNam(YEAR(@Th3), c.TaiKhoanId) pn WHERE pn.LaPhepNam = 1) AS PhepConLai,   -- Đợt 8: phép năm còn (giờ)
                                                 ot.GioDuyet AS OtDuyet, ot.GioChoCon AS OtChoCon, ot.GioChoHt AS OtChoHt   -- Đợt 8: OT theo luồng duyệt việc con / hoàn thành
                                          FROM dbo.HR_CONG_THANG c JOIN @Pv3 p ON p.TkId = c.TaiKhoanId
                                          LEFT JOIN dbo.HR_CONG_THANG_NVXN v ON v.Thang = c.Thang AND v.TaiKhoanId = c.TaiKhoanId
                                          CROSS APPLY dbo.fn_CC_BangCong_NvXn(c.Thang, c.TaiKhoanId) xn
                                          OUTER APPLY (SELECT SUM(GioDuyet) AS GioDuyet, SUM(GioChoCon) AS GioChoCon, SUM(GioChoHt) AS GioChoHt FROM dbo.fn_CC_OT_TrangThai(@Th3, EOMONTH(@Th3), c.TaiKhoanId)) ot
                                          WHERE c.Thang = @Th3
                                          ORDER BY c.PhongBan, c.HoTen FOR JSON PATH), N'[]')) AS Ds,
                       JSON_QUERY(ISNULL((SELECT TOP 30 CONVERT(VARCHAR(16), l.Luc, 120) AS Luc, l.Nguoi, l.HanhDong, l.NoiDung, (SELECT TOP 1 HoTen FROM dbo.HR_CONG_THANG x WHERE x.Thang = @Th3 AND x.TaiKhoanId = l.TaiKhoanId) AS HoTen
                                          FROM dbo.HR_CONG_THANG_LS l WHERE l.Thang = @Th3 AND (l.TaiKhoanId IS NULL OR l.TaiKhoanId IN (SELECT TkId FROM @Pv3)) ORDER BY l.Id DESC FOR JSON PATH), N'[]')) AS NhatKy
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- 05/12: CHẤM CÔNG CỦA TÔI (nhân viên tự phục vụ) + ĐƠN BỔ SUNG CÔNG ----------
       ct-thang       : lịch tháng của tôi (Thang = 'yyyy-MM'): giờ vào / ra (công ty hoặc mã QR dự án), muộn, thiếu ra, nghỉ phép, làm tại nhà, đơn bổ sung.
       ct-bosung      : gửi / sửa đơn bổ sung công một ngày (quên vào / ra, công tác…) → báo người quản lý trực tiếp.
       ct-bosung-huy  : tự huỷ đơn đang chờ.
       hn-bosung      : (người quản lý) đơn chờ duyệt trong phạm vi.  hn-bosung-duyet: duyệt / từ chối nhiều đơn → ghi CHAMCONG (bản cũ vào CHAMCONG_LICHSU), báo người gửi. */
    IF @iLenh IN ('ct-thang', 'ct-bosung', 'ct-bosung-huy', 'hn-bosung', 'hn-bosung-duyet')
    BEGIN
        IF @u IS NULL OR @u LIKE N'ns:%' THROW 51392, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @TkB UNIQUEIDENTIFIER, @NsB UNIQUEIDENTIFIER, @VtB UNIQUEIDENTIFIER;
        SELECT TOP 1 @TkB = a.Id, @VtB = a.VaiTroId, @NsB = ISNULL(a.NhanSuId, (SELECT TOP 1 x.Id FROM dbo.THONGTINNHANSU x WHERE x.MaNhanSu = a.UserName AND ISNULL(x.IsDeleted, 0) = 0))
        FROM dbo.TAIKHOAN a WHERE a.UserName = @u AND ISNULL(a.IsDeleted, 0) = 0;
        DECLARE @CaB UNIQUEIDENTIFIER, @CaBdB TIME, @CaKtB TIME;
        SELECT TOP 1 @CaB = Id, @CaBdB = ThoiGianBatDau, @CaKtB = ThoiGianKetThuc FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau;
        DECLARE @LaSep BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 THEN 1 ELSE 0 END;

        IF @iLenh = 'ct-thang'
        BEGIN
            DECLARE @T1 DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Thang') + '-01'), DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1));
            SET @T1 = DATEFROMPARTS(YEAR(@T1), MONTH(@T1), 1);
            DECLARE @T2 DATE = EOMONTH(@T1);
            DECLARE @Ng TABLE (Ngay DATE PRIMARY KEY);
            ;WITH n AS (SELECT 0 AS i UNION ALL SELECT i + 1 FROM n WHERE i < 30) INSERT @Ng SELECT DATEADD(DAY, i, @T1) FROM n WHERE DATEADD(DAY, i, @T1) <= @T2;
            DECLARE @NgKq NVARCHAR(MAX) = (
                SELECT CONVERT(VARCHAR(10), g.Ngay, 23) AS Ngay, DATEPART(WEEKDAY, g.Ngay) AS Thu, (DATEDIFF(DAY, '19000101', g.Ngay) % 7) AS T0,   -- T0: 0 = thứ Hai … 6 = Chủ nhật
                       CASE WHEN g.Ngay > @HomNay THEN 1 ELSE 0 END AS TuongLai,
                       CONVERT(VARCHAR(5), cc.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), cc.GioRa, 108) AS GioRa, cc.Nguon,
                       CASE WHEN cc.GioVao IS NOT NULL AND CAST(cc.GioVao AS TIME) > DATEADD(MINUTE, 15, ISNULL(@CaBdB, '08:00')) THEN DATEDIFF(MINUTE, ISNULL(@CaBdB, '08:00'), CAST(cc.GioVao AS TIME)) ELSE 0 END AS Muon,
                       CASE WHEN cc.GioVao IS NOT NULL AND cc.GioRa IS NULL AND (g.Ngay < @HomNay OR CAST(GETDATE() AS TIME) > DATEADD(MINUTE, 60, ISNULL(@CaKtB, '17:15'))) THEN 1 ELSE 0 END AS ThieuRa,
                       np.TrangThaiDuyetId AS Nghi, CAST(np.Id AS VARCHAR(36)) AS NghiId, wf.TrangThaiDuyetId AS Wfh,
                       bs.TrangThai AS BoSung, CAST(bs.Id AS VARCHAR(36)) AS BoSungId, CONVERT(VARCHAR(5), bs.GioVao, 108) AS BsVao, CONVERT(VARCHAR(5), bs.GioRa, 108) AS BsRa, bs.LyDo AS BsLyDo, bs.GhiChuDuyet AS BsGhiChu
                FROM @Ng g
                OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa, 'CTY' AS Nguon FROM dbo.CHAMCONG c WHERE c.NhanVienId = @TkB AND CAST(c.NgayThang AS DATE) = g.Ngay AND ISNULL(c.IsDeleted, 0) = 0 ORDER BY c.GioVao) c0
                OUTER APPLY (SELECT MIN(CASE WHEN l.Loai = 'VAO' THEN l.GioGhi END) AS GioVao, MAX(CASE WHEN l.Loai = 'RA' THEN l.GioGhi END) AS GioRa
                             FROM dbo.CL_CHAMNHANH_LOG l WHERE c0.GioVao IS NULL AND @NsB IS NOT NULL AND l.NhanSuId = @NsB AND l.Ngay = g.Ngay AND l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA')) c1
                CROSS APPLY (SELECT ISNULL(c0.GioVao, c1.GioVao) AS GioVao, CASE WHEN c0.GioVao IS NOT NULL THEN c0.GioRa ELSE c1.GioRa END AS GioRa,
                                    CASE WHEN c0.GioVao IS NOT NULL THEN 'CTY' WHEN c1.GioVao IS NOT NULL THEN 'DUAN' END AS Nguon) cc
                OUTER APPLY (SELECT TOP 1 n.Id, n.TrangThaiDuyetId FROM dbo.NS_NGHIPHEP n WHERE n.UserId = @TkB AND ISNULL(n.IsDeleted, 0) = 0 AND n.TrangThaiDuyetId IN (0, 1, 2)
                               AND CAST(n.TuNgay AS DATE) <= g.Ngay AND CAST(ISNULL(n.DenNgay, n.TuNgay) AS DATE) >= g.Ngay ORDER BY n.TrangThaiDuyetId DESC) np
                OUTER APPLY (SELECT TOP 1 w.TrangThaiDuyetId FROM dbo.NS_LAMVIECTAINHA w WHERE w.UserId = @TkB AND ISNULL(w.IsDeleted, 0) = 0 AND w.TrangThaiDuyetId IN (0, 1, 2) AND CAST(w.ThoiGian AS DATE) = g.Ngay ORDER BY w.TrangThaiDuyetId DESC) wf
                OUTER APPLY (SELECT TOP 1 b.Id, b.TrangThai, b.GioVao, b.GioRa, b.LyDo, b.GhiChuDuyet FROM dbo.HR_CHAMCONG_BOSUNG b WHERE b.TaiKhoanId = @TkB AND b.Ngay = g.Ngay AND b.TrangThai IN (0, 1, 9) ORDER BY b.NgayTao DESC) bs
                ORDER BY g.Ngay FOR JSON PATH);
            SELECT (SELECT CONVERT(VARCHAR(7), @T1, 126) AS Thang, CONVERT(VARCHAR(10), @HomNay, 23) AS HomNay, CONVERT(VARCHAR(5), @CaBdB, 108) AS CaBatDau, CONVERT(VARCHAR(5), @CaKtB, 108) AS CaKetThuc,
                           (SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @NsB) AS HoTen,
                           (SELECT TOP 1 q.UserName FROM dbo.TAIKHOAN a JOIN dbo.TAIKHOAN q ON q.Id = a.NguoiQuanLyId WHERE a.Id = @TkB) AS QuanLy,
                           JSON_QUERY(ISNULL(@NgKq, N'[]')) AS Ngay FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        IF @iLenh = 'ct-bosung'
        BEGIN
            DECLARE @NgB DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), @VaoB TIME = TRY_CONVERT(TIME, NULLIF(JSON_VALUE(@j, '$.GioVao'), '')), @RaB TIME = TRY_CONVERT(TIME, NULLIF(JSON_VALUE(@j, '$.GioRa'), ''));
            DECLARE @LoaiB VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@j, '$.Loai'), 'KHAC')), @LyDoB NVARCHAR(500) = LTRIM(RTRIM(LEFT(ISNULL(JSON_VALUE(@j, '$.LyDo'), N''), 500)));
            IF @TkB IS NULL THROW 51393, N'Không tìm thấy tài khoản.', 1;
            IF @NgB IS NULL OR @NgB > @HomNay THROW 51394, N'Chọn ngày cần bổ sung (không quá hôm nay).', 1;
            IF @NgB < DATEADD(DAY, -35, @HomNay) THROW 51395, N'Chỉ xin bổ sung công trong vòng 35 ngày.', 1;
            IF @LoaiB = 'GIAITRINH' SELECT @VaoB = NULL, @RaB = NULL;   -- 10/12 Đợt 5: giải trình đi muộn / về sớm — không đổi giờ
            ELSE IF @VaoB IS NULL AND @RaB IS NULL THROW 51396, N'Nhập giờ vào hoặc giờ ra cần bổ sung.', 1;
            IF @VaoB IS NOT NULL AND @RaB IS NOT NULL AND @RaB <= @VaoB THROW 51397, N'Giờ ra phải sau giờ vào.', 1;
            IF LEN(@LyDoB) < 5 THROW 51398, N'Ghi rõ lý do (ít nhất 5 ký tự).', 1;
            IF @LoaiB NOT IN ('QUENVAO', 'QUENRA', 'CONGTAC', 'KHAC', 'GIAITRINH') SET @LoaiB = 'KHAC';
            DECLARE @IdB UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.HR_CHAMCONG_BOSUNG WHERE TaiKhoanId = @TkB AND Ngay = @NgB AND TrangThai = 0);
            IF @IdB IS NOT NULL UPDATE dbo.HR_CHAMCONG_BOSUNG SET GioVao = @VaoB, GioRa = @RaB, Loai = @LoaiB, LyDo = @LyDoB, NgayTao = GETDATE() WHERE Id = @IdB;
            ELSE BEGIN SET @IdB = NEWID(); INSERT dbo.HR_CHAMCONG_BOSUNG (Id, TaiKhoanId, Ngay, GioVao, GioRa, Loai, LyDo, NguoiTao) VALUES (@IdB, @TkB, @NgB, @VaoB, @RaB, @LoaiB, @LyDoB, @u); END
            DECLARE @TenB NVARCHAR(200) = ISNULL((SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @NsB), @u);
            DECLARE @TdB NVARCHAR(300) = LEFT(@TenB + CASE WHEN @LoaiB = 'GIAITRINH' THEN N' giải trình đi muộn / về sớm ngày ' ELSE N' xin bổ sung công ngày ' END + CONVERT(VARCHAR(10), @NgB, 103), 300);
            DECLARE @NdBs NVARCHAR(600) = LEFT(ISNULL(N'Vào ' + CONVERT(VARCHAR(5), @VaoB, 108), N'') + ISNULL(N' · ra ' + CONVERT(VARCHAR(5), @RaB, 108), N'') + N' — ' + @LyDoB, 600);
            EXEC dbo.sp_CL_CHAMNHANH_BaoQuanLy @TkB, @TdB, @NdBs, N'/Home/Index?tab=chamcong', @u, 'warn';
            SELECT (SELECT CAST(@IdB AS VARCHAR(36)) AS Id, (SELECT TOP 1 q.UserName FROM dbo.TAIKHOAN a JOIN dbo.TAIKHOAN q ON q.Id = a.NguoiQuanLyId WHERE a.Id = @TkB) AS GuiToi, dbo.fn_HR_LUONG_KhoaChiTra(YEAR(@NgB), MONTH(@NgB)) AS KhoaChiTra FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END

        IF @iLenh = 'ct-bosung-huy'
        BEGIN
            UPDATE dbo.HR_CHAMCONG_BOSUNG SET TrangThai = 8, NgayDuyet = GETDATE(), NguoiDuyet = @u WHERE Id = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')) AND TaiKhoanId = @TkB AND TrangThai = 0;
            SELECT (SELECT @@ROWCOUNT AS SoHuy FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END

        -- người quản lý: đơn trong phạm vi = ceo / quyền duyệt Quản lý chấm công → tất cả; còn lại → đơn của cấp dưới (nhiều cấp)
        DECLARE @DsB TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @DsB SELECT b.Id FROM dbo.HR_CHAMCONG_BOSUNG b WHERE b.TrangThai = 0 AND b.TaiKhoanId <> ISNULL(@TkB, '00000000-0000-0000-0000-000000000000')
            AND (@LaSep = 1 OR dbo.fn_HR_LaQuanLyCua(@u, b.TaiKhoanId) = 1);
        IF @iLenh = 'hn-bosung'
        BEGIN
            SET @kq = (SELECT CAST(b.Id AS VARCHAR(36)) AS Id, CAST(b.TaiKhoanId AS VARCHAR(36)) AS TkId, a.UserName, ISNULL(t.HoTen, a.UserName) AS HoTen,
                              (SELECT TOP 1 p.TenGoi FROM dbo.DM_PHONGBAN p WHERE p.Id = ISNULL(t.PhongBanId, a.PhongBanId)) AS PhongBan,
                              CONVERT(VARCHAR(10), b.Ngay, 23) AS Ngay, CONVERT(VARCHAR(5), b.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), b.GioRa, 108) AS GioRa, b.Loai, b.LyDo,
                              CONVERT(VARCHAR(16), b.NgayTao, 120) AS NgayTao,
                              (SELECT TOP 1 CONVERT(VARCHAR(5), c.GioVao, 108) + ISNULL(N' – ' + CONVERT(VARCHAR(5), c.GioRa, 108), N' – ?') FROM dbo.CHAMCONG c WHERE c.NhanVienId = b.TaiKhoanId AND CAST(c.NgayThang AS DATE) = b.Ngay AND ISNULL(c.IsDeleted, 0) = 0) AS HienCo
                       FROM @DsB x JOIN dbo.HR_CHAMCONG_BOSUNG b ON b.Id = x.Id JOIN dbo.TAIKHOAN a ON a.Id = b.TaiKhoanId
                       LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = ISNULL(a.NhanSuId, (SELECT TOP 1 y.Id FROM dbo.THONGTINNHANSU y WHERE y.MaNhanSu = a.UserName AND ISNULL(y.IsDeleted, 0) = 0))
                       ORDER BY b.Ngay DESC, b.NgayTao FOR JSON PATH);
            SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
        END
        -- hn-bosung-duyet
        DECLARE @DuyetB BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Duyet')), 1), @GcB NVARCHAR(500) = LEFT(JSON_VALUE(@j, '$.GhiChu'), 500);
        IF @DuyetB = 0 AND LEN(ISNULL(@GcB, N'')) < 3 THROW 51399, N'Từ chối cần ghi lý do.', 1;
        DECLARE @ChonB TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @ChonB SELECT DISTINCT x.Id FROM OPENJSON(@j, '$.Ids') j JOIN @DsB x ON x.Id = TRY_CONVERT(UNIQUEIDENTIFIER, j.value);
        IF NOT EXISTS (SELECT 1 FROM @ChonB) THROW 51388, N'Không có đơn nào bạn được duyệt (đã xử lý, hoặc không thuộc người bạn quản lý).', 1;
        DECLARE @bId UNIQUEIDENTIFIER, @bTk UNIQUEIDENTIFIER, @bNg DATE, @bV TIME, @bR TIME, @bLy NVARCHAR(500), @ccId UNIQUEIDENTIFIER, @SoB INT = 0, @bLoai VARCHAR(10), @bKhoa BIT, @BoQuaB INT = 0, @CeoB BIT = dbo.fn_HT_LaCeoDonVi(@u);
        DECLARE cb CURSOR LOCAL FAST_FORWARD FOR SELECT b.Id, b.TaiKhoanId, b.Ngay, b.GioVao, b.GioRa, b.LyDo, b.Loai FROM @ChonB x JOIN dbo.HR_CHAMCONG_BOSUNG b ON b.Id = x.Id;
        OPEN cb; FETCH NEXT FROM cb INTO @bId, @bTk, @bNg, @bV, @bR, @bLy, @bLoai;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @bKhoa = dbo.fn_HR_LUONG_KhoaChiTra(YEAR(@bNg), MONTH(@bNg));   -- 10/12 Đợt 5: tháng đã chốt chi trả → chỉ ceo duyệt (ghi «sau chi trả»)
            IF @DuyetB = 1 AND @bKhoa = 1 AND @CeoB = 0
            BEGIN
                SET @BoQuaB += 1;
                FETCH NEXT FROM cb INTO @bId, @bTk, @bNg, @bV, @bR, @bLy, @bLoai;
                CONTINUE;
            END
            IF @bKhoa = 1 SET @bLy = LEFT(@bLy + N' (duyệt sau chi trả)', 500);
            BEGIN TRAN;
            SET @ccId = NULL;
            IF @DuyetB = 1 AND ISNULL(@bLoai, '') <> 'GIAITRINH'
            BEGIN
                SELECT TOP 1 @ccId = Id FROM dbo.CHAMCONG WHERE NhanVienId = @bTk AND CAST(NgayThang AS DATE) = @bNg AND ISNULL(IsDeleted, 0) = 0 ORDER BY GioVao;
                IF @ccId IS NOT NULL
                BEGIN
                    INSERT dbo.CHAMCONG_LICHSU (Id, LienKetId, NhanVienId, NgayThang, CaLamViecId, GioVao, GioRa, LAT, LON, GhiChu, NgayTao, NguoiTao, NgaySua, NguoiSua)
                    SELECT NEWID(), Id, NhanVienId, NgayThang, CaLamViecId, GioVao, GioRa, LAT, LON, GhiChu, GETDATE(), LEFT(@u, 50), GETDATE(), LEFT(@u, 50) FROM dbo.CHAMCONG WHERE Id = @ccId;
                    UPDATE dbo.CHAMCONG SET GioVao = ISNULL(CAST(@bNg AS DATETIME) + CAST(@bV AS DATETIME), GioVao), GioRa = ISNULL(CAST(@bNg AS DATETIME) + CAST(@bR AS DATETIME), GioRa),
                           GhiChu = LEFT(ISNULL(GhiChu + N' · ', N'') + N'Bổ sung công (duyệt ' + @u + N'): ' + @bLy, 1000), NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50)
                    WHERE Id = @ccId;
                END
                ELSE
                BEGIN
                    SET @ccId = NEWID();
                    INSERT dbo.CHAMCONG (Id, NhanVienId, NgayThang, CaLamViecId, GioVao, GioRa, GhiChu, NgayTao, NguoiTao, IsDeleted, IsChamCongTaiHienTruong)
                    VALUES (@ccId, @bTk, CAST(@bNg AS DATETIME), @CaB, CASE WHEN @bV IS NOT NULL THEN CAST(@bNg AS DATETIME) + CAST(@bV AS DATETIME) END, CASE WHEN @bR IS NOT NULL THEN CAST(@bNg AS DATETIME) + CAST(@bR AS DATETIME) END,
                            LEFT(N'Bổ sung công (duyệt ' + @u + N'): ' + @bLy, 1000), GETDATE(), LEFT(@u, 50), 0, 0);
                END
            END
            UPDATE dbo.HR_CHAMCONG_BOSUNG SET TrangThai = CASE WHEN @DuyetB = 1 THEN 1 ELSE 9 END, NguoiDuyet = @u, NgayDuyet = GETDATE(), GhiChuDuyet = @GcB, ChamCongId = @ccId WHERE Id = @bId;
            DECLARE @NdKq NVARCHAR(MAX) = (SELECT Nd = CASE WHEN @bLoai = 'GIAITRINH' THEN N'Giải trình ngày ' ELSE N'Đơn bổ sung công ngày ' END + CONVERT(VARCHAR(10), @bNg, 103) + CASE WHEN @DuyetB = 1 THEN N' đã được duyệt.' ELSE N' bị từ chối: ' + ISNULL(@GcB, N'') END, Kieu = 'MOTLAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @bTk, 'NHAC', CASE WHEN @DuyetB = 1 THEN N'Bổ sung công đã duyệt' ELSE N'Bổ sung công bị từ chối' END, @NdKq, N'/Home/Index?tab=congtoi', CASE WHEN @DuyetB = 1 THEN 'info' ELSE 'bad' END, 0, 0, GETDATE(), LEFT(@u, 100), GETDATE());
            COMMIT;
            SET @SoB += 1;
            FETCH NEXT FROM cb INTO @bId, @bTk, @bNg, @bV, @bR, @bLy, @bLoai;
        END
        CLOSE cb; DEALLOCATE cb;
        SELECT (SELECT @SoB AS SoXuLy, @BoQuaB AS SoBoQua FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- 05/12: BẢNG ĐIỀU HÀNH CHẤM CÔNG HÔM NAY (người quản lý / ceo) ----------
       hn-tongquan: một màn gom NV công ty (CHAMCONG) + nghỉ phép (NS_NGHIPHEP) + làm tại nhà (NS_LAMVIECTAINHA) + thời vụ theo dự án (CL_CHAMNHANH_*).
         Phạm vi: ceo / quản trị / có quyền XEM «Quản lý chấm công» → toàn công ty; còn lại → cấp dưới (TAIKHOAN.NguoiQuanLyId, nhiều cấp).
         Trạng thái mỗi người: CHUA chưa chấm · VAO đã vào (chưa ra) · DU đủ vào/ra · NGHI nghỉ phép đã duyệt · XINNGHI xin nghỉ chờ duyệt · WFH làm tại nhà.
         Đi muộn: giờ vào > giờ bắt đầu ca + 15 phút. Thiếu ra: chưa ra khi đã qua giờ kết thúc ca + 60 phút (hoặc ngày đã qua).
       hn-nhac: nhắc người CHƯA chấm (Ids = tài khoản, hoặc TatCa = 1) — chuông thông báo, mỗi người tối đa 1 lần / ngày. */
    IF @iLenh IN ('hn-tongquan', 'hn-nhac')
    BEGIN
        IF @u IS NULL OR @u LIKE N'ns:%' THROW 51390, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @TkH UNIQUEIDENTIFIER, @VtH UNIQUEIDENTIFIER;
        SELECT TOP 1 @TkH = Id, @VtH = VaiTroId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0;
        DECLARE @HnTatCa BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1 THEN 1 ELSE 0 END;   /* 07/12: toàn công ty = Sửa/Duyệt QLCC hoặc Xem Lương */
        DECLARE @HnSua BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 THEN 1 ELSE 0 END;   -- 07/12: tính một lần
        DECLARE @CaBd TIME, @CaKt TIME;
        SELECT TOP 1 @CaBd = ThoiGianBatDau, @CaKt = ThoiGianKetThuc FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau;
        SELECT @CaBd = ISNULL(@CaBd, '08:00'), @CaKt = ISNULL(@CaKt, '17:15');
        DECLARE @QuaRa BIT = CASE WHEN @Ngay < @HomNay OR CAST(GETDATE() AS TIME) > DATEADD(MINUTE, 60, @CaKt) THEN 1 ELSE 0 END;
        DECLARE @KhoaNhac NVARCHAR(40) = N'NHACCC|' + CONVERT(VARCHAR(10), @Ngay, 23);
        -- người trong phạm vi
        DECLARE @Pv TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, NsId UNIQUEIDENTIFIER, UserName NVARCHAR(100), HoTen NVARCHAR(200), PhongBan NVARCHAR(300), QuanLy NVARCHAR(100));
        ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkH AND ISNULL(a.IsDeleted, 0) = 0
                      UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
        INSERT @Pv
        SELECT a.Id, t.Id, a.UserName, ISNULL(NULLIF(LTRIM(RTRIM(t.HoTen)), N''), a.UserName),
               (SELECT TOP 1 p.TenGoi FROM dbo.DM_PHONGBAN p WHERE p.Id = ISNULL(t.PhongBanId, a.PhongBanId)),
               (SELECT TOP 1 q.UserName FROM dbo.TAIKHOAN q WHERE q.Id = a.NguoiQuanLyId)
        FROM dbo.TAIKHOAN a
        JOIN dbo.THONGTINNHANSU t ON t.Id = ISNULL(a.NhanSuId, (SELECT TOP 1 x.Id FROM dbo.THONGTINNHANSU x WHERE x.MaNhanSu = a.UserName AND ISNULL(x.IsDeleted, 0) = 0)) AND ISNULL(t.IsDeleted, 0) = 0   -- TK chưa gắn hồ sơ: khớp mã
        CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(t.Id, @Ngay, @Ngay) lk
        WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND LOWER(a.UserName) NOT IN (N'ceo', N'admin')
          AND ISNULL(t.IsChamCong, 1) = 1 AND lk.CoLam = 1 AND ISNULL(t.LoaiNhanVienId, 0) <> 9
          AND (@HnTatCa = 1 OR a.Id IN (SELECT Id FROM cap))
        OPTION (MAXRECURSION 10);
        DECLARE @Hn TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, TrangThai VARCHAR(10), GioVao DATETIME, GioRa DATETIME, Muon INT, ThieuRa BIT, HienTruong NVARCHAR(200), NghiId UNIQUEIDENTIFIER, WfhId UNIQUEIDENTIFIER, DaNhac BIT);
        INSERT @Hn
        SELECT p.TkId,
               CASE WHEN np.Id IS NOT NULL AND np.TrangThaiDuyetId = 2 AND cc.GioVao IS NULL THEN 'NGHI'
                    WHEN wf.Id IS NOT NULL AND cc.GioVao IS NULL THEN 'WFH'
                    WHEN cc.GioVao IS NULL AND np.Id IS NOT NULL THEN 'XINNGHI'
                    WHEN cc.GioVao IS NULL THEN 'CHUA'
                    WHEN cc.GioRa IS NULL THEN 'VAO' ELSE 'DU' END,
               cc.GioVao, cc.GioRa,
               CASE WHEN cc.GioVao IS NOT NULL AND ctx.Loai IS NULL AND CAST(cc.GioVao AS TIME) > DATEADD(MINUTE, 15, ISNULL(ca.ThoiGianBatDau, @CaBd)) THEN DATEDIFF(MINUTE, ISNULL(ca.ThoiGianBatDau, @CaBd), CAST(cc.GioVao AS TIME)) ELSE 0 END,
               CASE WHEN cc.GioVao IS NOT NULL AND cc.GioRa IS NULL AND @QuaRa = 1 THEN 1 ELSE 0 END,
               CASE WHEN cc.GhiChu LIKE N'%hiện trường%' OR cc.GhiChu LIKE N'%Quét mã dự án%' OR cc.GhiChu LIKE N'Dự án %' THEN LEFT(cc.GhiChu, 200) WHEN cc.IsChamCongTaiHienTruong = 1 THEN N'tại hiện trường' END,
               CASE WHEN np.Id IS NOT NULL THEN np.Id END, wf.Id,
               CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.UserId = p.TkId AND x.LoaiNhac = 'NHAC' AND x.NgayTao >= CAST(@Ngay AS DATETIME) AND x.NoiDung LIKE N'%' + @KhoaNhac + N'%') THEN 1 ELSE 0 END
        FROM @Pv p
        OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa, c.GhiChu, c.IsChamCongTaiHienTruong, c.CaLamViecId FROM dbo.CHAMCONG c WHERE c.NhanVienId = p.TkId AND CAST(c.NgayThang AS DATE) = @Ngay AND ISNULL(c.IsDeleted, 0) = 0 ORDER BY c.GioVao) c0
        -- 05/12: CTV / nhân viên chấm bằng mã QR dự án (chấm công nhanh) — không có dòng CHAMCONG → lấy giờ vào / ra từ nhật ký dự án
        OUTER APPLY (SELECT MIN(CASE WHEN l.Loai = 'VAO' THEN l.GioGhi END) AS GioVao, MAX(CASE WHEN l.Loai = 'RA' THEN l.GioGhi END) AS GioRa,
                            N'Dự án ' + MAX(d.MaDuAn) AS GhiChu
                     FROM dbo.CL_CHAMNHANH_LOG l LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = l.DuAnId
                     WHERE c0.GioVao IS NULL AND l.NhanSuId = p.NsId AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA')) c1
        CROSS APPLY (SELECT ISNULL(c0.GioVao, c1.GioVao) AS GioVao, CASE WHEN c0.GioVao IS NOT NULL THEN c0.GioRa ELSE c1.GioRa END AS GioRa,
                            CASE WHEN c0.GioVao IS NOT NULL THEN c0.GhiChu ELSE c1.GhiChu END AS GhiChu,
                            CASE WHEN c0.GioVao IS NOT NULL THEN c0.IsChamCongTaiHienTruong WHEN c1.GioVao IS NOT NULL THEN 1 END AS IsChamCongTaiHienTruong, c0.CaLamViecId) cc
        LEFT JOIN dbo.DM_CALAMVIEC ca ON ca.Id = cc.CaLamViecId
        OUTER APPLY (SELECT TOP 1 n.Id, n.TrangThaiDuyetId FROM dbo.NS_NGHIPHEP n WHERE n.UserId = p.TkId AND ISNULL(n.IsDeleted, 0) = 0 AND n.TrangThaiDuyetId IN (1, 2)
                       AND CAST(n.TuNgay AS DATE) <= @Ngay AND CAST(ISNULL(n.DenNgay, n.TuNgay) AS DATE) >= @Ngay ORDER BY n.TrangThaiDuyetId DESC) np
        OUTER APPLY (SELECT TOP 1 w.Id FROM dbo.NS_LAMVIECTAINHA w WHERE w.UserId = p.TkId AND ISNULL(w.IsDeleted, 0) = 0 AND w.TrangThaiDuyetId = 2 AND CAST(w.ThoiGian AS DATE) = @Ngay) wf
        -- 06/12/2026: ngày đi / về công tác đã duyệt không tính đi muộn
        OUTER APPLY (SELECT TOP 1 x.Loai FROM dbo.fn_CC_DangKyNgay(p.TkId, @Ngay) x WHERE x.Loai = 'CONGTAC' AND x.NgayDiVe = 1) ctx;

        IF @iLenh = 'hn-nhac'
        BEGIN
            DECLARE @NhacIds TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
            IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TatCa')), 0) = 1 INSERT @NhacIds SELECT TkId FROM @Hn WHERE TrangThai = 'CHUA' AND DaNhac = 0;
            ELSE INSERT @NhacIds SELECT DISTINCT h.TkId FROM OPENJSON(@j, '$.Ids') x JOIN @Hn h ON h.TkId = TRY_CONVERT(UNIQUEIDENTIFIER, x.value) WHERE h.TrangThai IN ('CHUA', 'VAO') AND h.DaNhac = 0;
            DECLARE @NdN NVARCHAR(MAX) = (SELECT Nd = N'Bạn chưa chấm công ' + CASE WHEN @Ngay = @HomNay THEN N'hôm nay' ELSE N'ngày ' + CONVERT(VARCHAR(10), @Ngay, 103) END
                                                  + N'. Mở «Chấm công tại hiện trường» trên điện thoại (công ty hoặc hiện trường dự án) để chấm.', Kieu = 'MOTLAN', Khoa = @KhoaNhac FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), '00000000-0000-0000-0000-000000000000', Id, 'NHAC', N'Nhắc chấm công ' + CONVERT(VARCHAR(5), @Ngay, 103), @NdN, N'/ChamCongTaiHienTruong/Index', 'warn', 0, 0, GETDATE(), LEFT(@u, 100), GETDATE() FROM @NhacIds;
            SELECT (SELECT @@ROWCOUNT AS SoNhac FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        -- thời vụ theo dự án được phân công (cùng quyền Chấm công nhanh)
        DECLARE @HnDa NVARCHAR(MAX) = (
            SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn, nl.SoNhanLuc AS NhanLuc,
                   (SELECT COUNT(DISTINCT ISNULL(CAST(l.NhanSuId AS VARCHAR(36)), CAST(l.DangKyId AS VARCHAR(36)))) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai = 'VAO') AS DaVao,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.DuAnId = d.Id AND dd.Ngay = @Ngay AND dd.TrangThai IN ('CM', 'NN')) AS DiemDanh,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND l.HopLe = 0) AS GanCo,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = d.Id AND g.TrangThai IN (0, 2)) AS ChoDuyet,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id AND k.TrangThai = 0) AS DangKyCho
            FROM dbo.DUAN_QUANLYDUAN d
            OUTER APPLY (SELECT COUNT(*) AS SoNhanLuc FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @Ngay)) nl
            WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1 AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id) & 1) = 1
              AND (nl.SoNhanLuc > 0 OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.Ngay = @Ngay) OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = d.Id AND g.TrangThai IN (0, 2)))
            ORDER BY d.MaDuAn FOR JSON PATH);
        IF @HnTatCa = 0 AND NOT EXISTS (SELECT 1 FROM @Pv) AND @HnDa IS NULL
            THROW 51391, N'Bạn chưa quản lý nhân sự nào (chưa là người quản lý trực tiếp, chưa được giao quản lý chấm công dự án).', 1;
        SELECT (SELECT CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay, @HnTatCa AS TatCa, CONVERT(VARCHAR(5), @CaBd, 108) AS CaBatDau, CONVERT(VARCHAR(5), @CaKt, 108) AS CaKetThuc,
                       CASE WHEN DATEPART(WEEKDAY, @Ngay) = 1 OR (@@DATEFIRST = 7 AND DATEPART(WEEKDAY, @Ngay) = 1) THEN 1 ELSE 0 END AS ChuNhat,
                       JSON_QUERY((SELECT COUNT(*) AS NhanVien, SUM(CASE WHEN TrangThai IN ('VAO', 'DU') THEN 1 ELSE 0 END) AS DaCham, SUM(CASE WHEN TrangThai = 'CHUA' THEN 1 ELSE 0 END) AS ChuaCham,
                               SUM(CASE WHEN Muon > 0 THEN 1 ELSE 0 END) AS DiMuon, SUM(CASE WHEN ThieuRa = 1 THEN 1 ELSE 0 END) AS ThieuRa,
                               SUM(CASE WHEN TrangThai = 'NGHI' THEN 1 ELSE 0 END) AS NghiPhep, SUM(CASE WHEN TrangThai = 'XINNGHI' THEN 1 ELSE 0 END) AS XinNghi,
                               SUM(CASE WHEN TrangThai = 'WFH' THEN 1 ELSE 0 END) AS LamTaiNha, SUM(CASE WHEN HienTruong IS NOT NULL THEN 1 ELSE 0 END) AS HienTruong
                        FROM @Hn FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Tong,
                       JSON_QUERY(ISNULL((SELECT CAST(p.TkId AS VARCHAR(36)) AS TkId, CAST(p.NsId AS VARCHAR(36)) AS NsId, p.UserName, p.HoTen, p.PhongBan, p.QuanLy, h.TrangThai,
                                                 CONVERT(VARCHAR(5), h.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), h.GioRa, 108) AS GioRa, h.Muon, h.ThieuRa, h.HienTruong,
                                                 CAST(h.NghiId AS VARCHAR(36)) AS NghiId, CAST(h.WfhId AS VARCHAR(36)) AS WfhId, h.DaNhac
                                          FROM @Pv p JOIN @Hn h ON h.TkId = p.TkId
                                          ORDER BY CASE h.TrangThai WHEN 'CHUA' THEN 0 WHEN 'XINNGHI' THEN 1 WHEN 'VAO' THEN 2 ELSE 3 END, h.ThieuRa DESC, h.Muon DESC, p.PhongBan, p.HoTen FOR JSON PATH), N'[]')) AS Ds,
                       JSON_QUERY(ISNULL(@HnDa, N'[]')) AS DuAn,
                       (SELECT COUNT(*) FROM dbo.HR_CHAMCONG_BOSUNG b WHERE b.TrangThai = 0 AND b.TaiKhoanId <> ISNULL(@TkH, '00000000-0000-0000-0000-000000000000')
                          AND (@HnSua = 1
                               OR dbo.fn_HR_LaQuanLyCua(@u, b.TaiKhoanId) = 1)) AS SoBoSungCho
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- 04/12: CHẤM CÔNG BẰNG ĐIỆN THOẠI (tài khoản, Chấm công tại hiện trường): TH1 công ty · TH2 hiện trường dự án ---------- */
    IF @iLenh IN ('cty-duan', 'cty-cham')
    BEGIN
        IF @u LIKE N'ns:%' THROW 51319, N'Lệnh không hợp lệ.', 1;
        DECLARE @TkC UNIQUEIDENTIFIER, @NsC UNIQUEIDENTIFIER;
        SELECT TOP 1 @TkC = Id, @NsC = NhanSuId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0;
        IF @TkC IS NULL THROW 51350, N'Không tìm thấy tài khoản.', 1;
        -- dự án ĐƯỢC PHÂN CÔNG: nhân lực dự án (thời vụ / nhân sự chỉnh lý / HR_NHANSU_DUAN), phân công nhân sự dự án, chủ trì, người quản lý chấm công
        DECLARE @ctyDa TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @ctyDa SELECT DISTINCT d.Id FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1 AND (
              d.NguoiChuTriId = @TkC
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = d.Id AND p.NhanSuId = @TkC AND ISNULL(p.IsDeleted, 0) = 0)
           OR (@NsC IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = d.Id AND n.NhanSuId = @NsC AND ISNULL(n.IsDeleted, 0) = 0))
           OR (@NsC IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DUAN n WHERE n.DuAnId = d.Id AND n.NhanSuId = @NsC AND ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(n.DenNgay, '9999-12-31') >= @HomNay))
           OR (@NsC IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @NsC AND q.TrangThai = 1 AND q.DuAnId = d.Id)));
        IF @iLenh = 'cty-duan'
        BEGIN
            SET @kq = (SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn, v.LAT AS Lat, v.LON AS Lon, ISNULL(v.BanKinhM, 300) AS BanKinhM,
                              JSON_QUERY((SELECT q.Id, q.Ten, q.Lat, q.Lon, q.BanKinhM, q.MacDinh FROM (
                                          SELECT CAST(v.Id AS VARCHAR(36)) AS Id, v.Ten, v.LAT AS Lat, v.LON AS Lon, ISNULL(v.BanKinhM, 300) AS BanKinhM, 1 AS MacDinh, 0 AS Uu
                                          FROM dbo.HT_VITRI_MACDINH v WHERE v.Loai = 'DUAN' AND v.RefId = d.Id AND v.LAT IS NOT NULL
                                          UNION ALL
                                          SELECT CAST(p.Id AS VARCHAR(36)), p.Ten, p.LAT, p.LON, ISNULL(p.BanKinhM, 300), 0, 1
                                          FROM dbo.CL_DUAN_DIEMTHICONG p WHERE p.DuAnId = d.Id AND ISNULL(p.IsDeleted, 0) = 0 AND p.LAT IS NOT NULL
                                          ) q ORDER BY q.Uu, q.Ten FOR JSON PATH)) AS Diem
                       FROM @ctyDa x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.Id OUTER APPLY (SELECT TOP 1 LAT, LON, BanKinhM FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = d.Id) v
                       ORDER BY d.MaDuAn FOR JSON PATH);
            SELECT (SELECT JSON_QUERY(ISNULL(@kq, N'[]')) AS DuAn, (SELECT TOP 1 q.UserName FROM dbo.TAIKHOAN a JOIN dbo.TAIKHOAN q ON q.Id = a.NguoiQuanLyId WHERE a.Id = @TkC) AS QuanLy,
                           (SELECT x.Loai, x.DiaDiem, x.NgayDiVe, CONVERT(VARCHAR(10), x.TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), x.DenNgay, 23) AS DenNgay, x.NoiDung FROM dbo.fn_CC_DangKyNgay(@TkC, @HomNay) x FOR JSON PATH) AS DangKy
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        -- cty-cham: gọi NGAY SAU khi lượt chấm (ảnh + GPS) đã ghi CHAMCONG theo cách cũ thành công
        DECLARE @KieuC VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@j, '$.Kieu'), 'CTY')), @VaoC BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.IsCheckIn')), 1);
        DECLARE @TenC NVARCHAR(200) = COALESCE((SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @NsC), @u), @GioC DATETIME = GETDATE();
        DECLARE @CcC UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.CHAMCONG WHERE NhanVienId = @TkC AND CAST(NgayThang AS DATE) = @HomNay AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao);
        -- 06/12/2026: TH3 LÀM TỪ XA (đơn «Làm việc tại nhà» đã duyệt, bắt buộc tóm tắt đầu việc) · TH4 CÔNG TÁC (lịch công tác lãnh đạo đã duyệt, có tên trong thành phần)
        IF @KieuC IN ('WFH', 'CONGTAC')
        BEGIN
            DECLARE @DkC NVARCHAR(500) = (SELECT TOP 1 ISNULL(x.DiaDiem, N'') FROM dbo.fn_CC_DangKyNgay(@TkC, @HomNay) x WHERE x.Loai = @KieuC);
            IF @DkC IS NULL THROW 51353, N'Hôm nay bạn chưa có đơn đã duyệt cho hình thức này (Làm việc tại nhà / Lịch công tác).', 1;
            DECLARE @TtC NVARCHAR(800) = LEFT(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.TomTat'), N''))), 800);
            IF @KieuC = 'WFH' AND LEN(@TtC) < 5 THROW 51354, N'Ghi tóm tắt đầu việc (ít nhất 5 ký tự) để trưởng phòng đối soát.', 1;
            DECLARE @NhC NVARCHAR(200) = CASE WHEN @KieuC = 'WFH' THEN N'làm từ xa' ELSE N'công tác' + CASE WHEN @DkC <> N'' THEN N' ' + @DkC ELSE N'' END END;
            IF @CcC IS NOT NULL UPDATE dbo.CHAMCONG SET GhiChu = LEFT(ISNULL(GhiChu + N' · ', N'') + CASE WHEN @VaoC = 1 THEN N'VÀO' ELSE N'RA' END + N': ' + @NhC + CASE WHEN @TtC <> N'' THEN N' — ' + @TtC ELSE N'' END, 2000) WHERE Id = @CcC;
            DECLARE @Td3 NVARCHAR(300) = LEFT(@TenC + N' chấm ' + CASE WHEN @VaoC = 1 THEN N'VÀO' ELSE N'RA' END + N' ' + CONVERT(VARCHAR(5), @GioC, 108) + N' · ' + @NhC, 300);
            DECLARE @Nd3 NVARCHAR(600) = LEFT(CASE WHEN @TtC <> N'' THEN N'Đầu việc: ' + @TtC + N'. ' ELSE N'' END + N'Chấm công bằng điện thoại (ảnh + vị trí) theo đơn đã duyệt. Đối soát ở Quản lý chấm công.', 600);
            EXEC dbo.sp_CL_CHAMNHANH_BaoQuanLy @TkC, @Td3, @Nd3, N'/QuanLyChamCong/Index', @u, 'info';
            SELECT (SELECT 1 AS Ok, N'Đã ghi nhận ' + @NhC + N' và báo người quản lý trực tiếp.' AS ThongBao FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        IF @KieuC <> 'DUAN'
        BEGIN   -- TH1 LÀM VIỆC CÔNG TY: dữ liệu như cũ, chỉ báo trưởng phòng / quản lý trực tiếp
            DECLARE @Td1 NVARCHAR(300) = LEFT(@TenC + N' chấm ' + CASE WHEN @VaoC = 1 THEN N'VÀO' ELSE N'RA' END + N' ' + CONVERT(VARCHAR(5), @GioC, 108) + N' · làm việc công ty', 300);
            DECLARE @Nd1 NVARCHAR(600) = N'Chấm công bằng điện thoại tại công ty (ảnh + vị trí). Xem ở Quản lý chấm công.';
            EXEC dbo.sp_CL_CHAMNHANH_BaoQuanLy @TkC, @Td1, @Nd1, N'/QuanLyChamCong/Index', @u, 'info';
            SELECT (SELECT 1 AS Ok, N'Đã báo người quản lý trực tiếp.' AS ThongBao FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        -- TH2 TẠI HIỆN TRƯỜNG DỰ ÁN: chịu quản lý như lao động thời vụ của dự án (nhật ký chấm, so bán kính, gắn cờ, theo dõi + thông báo tức thì)
        DECLARE @DaC UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
        IF @DaC IS NULL OR NOT EXISTS (SELECT 1 FROM @ctyDa WHERE Id = @DaC) THROW 51352, N'Chọn dự án bạn được phân công.', 1;
        DECLARE @LatC DECIMAL(12,8) = TRY_CONVERT(DECIMAL(12,8), JSON_VALUE(@j, '$.Lat')), @LonC DECIMAL(12,8) = TRY_CONVERT(DECIMAL(12,8), JSON_VALUE(@j, '$.Lon'));
        DECLARE @DoC INT = TRY_CONVERT(INT, TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.DoChinhXac'))), @VLatC FLOAT, @VLonC FLOAT, @BkC INT, @MaC NVARCHAR(200) = (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DaC);
        SELECT @VLatC = Lat, @VLonC = Lon, @BkC = BanKinhM FROM dbo.fn_CL_CHAMNHANH_DiemGan(@DaC, @LatC, @LonC);   -- 08/12: điểm thi công GẦN NHẤT (nhiều điểm/dự án), linh hoạt chỉ cảnh báo
        IF @BkC IS NULL SET @BkC = 300;
        DECLARE @KcC INT = dbo.fn_CL_CHAMNHANH_KhoangCach(@VLatC, @VLonC, @LatC, @LonC), @CbC NVARCHAR(300) = NULL;
        IF @LatC IS NULL SET @CbC = N'không có vị trí GPS';
        ELSE IF @KcC IS NOT NULL AND @KcC > @BkC + CASE WHEN ISNULL(@DoC, 0) > 100 THEN 100 ELSE ISNULL(@DoC, 0) END SET @CbC = N'ngoài bán kính: cách ' + FORMAT(@KcC, 'N0', 'vi-VN') + N' m (bán kính ' + CAST(@BkC AS NVARCHAR(10)) + N' m)';
        ELSE IF @DoC > 100 SET @CbC = N'sai số GPS ±' + CAST(@DoC AS NVARCHAR(10)) + N' m';
        INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, Ngay, Loai, GioGhi, NguoiCham, LAT, LON, DoChinhXacM, KhoangCachM, NgoaiPhamVi, IP, ThietBi, CoAnh, HopLe, CanhBao, ChamCongCtyId)
        VALUES ('TK', 'OK', LEFT(CASE WHEN @VaoC = 1 THEN N'Vào ca ' ELSE N'Ra ca ' END + CONVERT(VARCHAR(5), @GioC, 108) + N' — chấm công bằng điện thoại tại hiện trường (NV công ty)', 300), @NsC, @DaC, @HomNay,
                CASE WHEN @VaoC = 1 THEN 'VAO' ELSE 'RA' END, @GioC, @u, @LatC, @LonC, @DoC, @KcC, CASE WHEN @CbC LIKE N'ngoài%' OR @CbC LIKE N'không có vị trí%' THEN 1 ELSE 0 END,
                @iIP, @iThietBi, 1, CASE WHEN @CbC IS NULL THEN 1 ELSE 0 END, @CbC, @CcC);
        IF @CcC IS NOT NULL UPDATE dbo.CHAMCONG SET GhiChu = LEFT(ISNULL(GhiChu + N' · ', N'') + CASE WHEN @VaoC = 1 THEN N'VÀO' ELSE N'RA' END + N': hiện trường ' + ISNULL(@MaC, N'') + CASE WHEN @CbC IS NOT NULL THEN N' ⚠ ' + @CbC ELSE N'' END, 500) WHERE Id = @CcC;
        DECLARE @Td2 NVARCHAR(300) = LEFT(@TenC + N' chấm ' + CASE WHEN @VaoC = 1 THEN N'VÀO' ELSE N'RA' END + N' ' + CONVERT(VARCHAR(5), @GioC, 108) + N' tại hiện trường ' + ISNULL(@MaC, N''), 300);
        DECLARE @Nd2 NVARCHAR(600) = LEFT(N'Chấm công bằng điện thoại tại hiện trường dự án ' + ISNULL(@MaC, N'') + CASE WHEN @KcC IS NOT NULL THEN N' (cách công trường ' + CAST(@KcC AS NVARCHAR(10)) + N' m)' ELSE N'' END
                                         + CASE WHEN @CbC IS NOT NULL THEN N'. ⚠ ' + @CbC ELSE N'' END + N'.', 600);
        DECLARE @Url2 NVARCHAR(400) = N'/ChamCongChinhLy?chamnhanh=1&tab=log&duAnId=' + LOWER(CAST(@DaC AS VARCHAR(36))), @Md2 VARCHAR(10) = CASE WHEN @CbC IS NOT NULL THEN 'bad' ELSE 'info' END;
        EXEC dbo.sp_CL_CHAMNHANH_BaoQuanLy @TkC, @Td2, @Nd2, @Url2, @u, @Md2, @DaC;   -- trưởng phòng / quản lý trực tiếp + người quản lý dự án
        SELECT (SELECT 1 AS Ok, CASE WHEN @CbC IS NULL THEN N'Đã ghi nhận tại hiện trường ' + ISNULL(@MaC, N'') ELSE N'Đã ghi nhận — ⚠ ' + @CbC END AS ThongBao, @KcC AS KhoangCachM FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- dự án được chấm hộ / duyệt ---------- */
    IF @iLenh = 'duan' EXEC dbo.sp_CL_CHAMNHANH_UQ_DonDep;   -- 06/12: uỷ quyền hết hạn / cấp trên hết quyền → đóng dòng
    IF @iLenh = 'duan'
    BEGIN
        DECLARE @Q0 TINYINT = dbo.fn_CL_CHAMNHANH_Quyen(@u, NULL);
        SET @kq = (
            SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn, dbo.fn_CL_BM12_LaSoHoa(d.Id) AS LaSoHoa,
                   (SELECT COUNT(*) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @HomNay)) AS SoNguoi,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = d.Id AND g.TrangThai = 0 AND g.NhanSuId IS NOT NULL) AS SoChoDuyet,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id AND k.TrangThai = 0) AS SoDangKy,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.Ngay = @HomNay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL) AS LuotHomNay,
                   (SELECT COUNT(DISTINCT l.NhanSuId) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.Ngay = @HomNay AND l.KetQua = 'OK' AND l.Loai = 'VAO') AS NguoiVaoHomNay,
                   v.LAT AS Lat, v.LON AS Lon, v.BanKinhM, dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id) AS Quyen,
                   CAST(ISNULL((SELECT TOP 1 ISNULL(b.BatBuoc, 1) FROM dbo.CL_CHAMNHANH_BATANH b WHERE b.TrangThai = 1 AND b.NhanSuId IS NULL AND b.DuAnId = d.Id ORDER BY b.Id DESC), 1) AS INT) AS BatAnhDuAn,   -- 06/12: chưa cấu hình = bắt buộc
                   CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_BATANH b WHERE b.TrangThai = 1 AND b.NhanSuId IS NULL AND b.DuAnId = d.Id) THEN 0 ELSE 1 END AS BatAnhMacDinh,
                   -- 07/12 Đợt 3: lúc người lao động phát sinh sự kiện gần nhất (quét / khai / đăng ký / đề xuất / dòng chấm công lao động) → FE tự chọn dự án mới nhất
                   CONVERT(VARCHAR(19), (SELECT MAX(z.Luc) FROM (
                        SELECT MAX(l.ThoiGian) AS Luc FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.KetQua = 'OK'
                        UNION ALL SELECT MAX(ISNULL(g.NgaySua, g.NgayTao)) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = d.Id
                        UNION ALL SELECT MAX(k.NgayTao) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id
                        UNION ALL SELECT MAX(x.NgayGui) FROM dbo.CL_DEXUAT x WHERE x.DuAnId = d.Id
                        UNION ALL SELECT MAX(ISNULL(c.NgaySua, c.NgayTao)) FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = d.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayTao <= GETDATE()) z), 120) AS SuKienCuoi
            FROM dbo.DUAN_QUANLYDUAN d
            OUTER APPLY (SELECT TOP 1 LAT, LON, BanKinhM FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = d.Id) v
            WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1   -- mọi dự án công ty (dự án có nhân lực lên đầu)
              AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id) & 1) = 1   -- chỉ dự án được CEO phân công (ceo/admin: tất cả)
            ORDER BY CASE WHEN EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @HomNay)) THEN 0 ELSE 1 END, d.MaDuAn
            FOR JSON PATH);
        SELECT (SELECT JSON_QUERY(ISNULL(@kq, N'[]')) AS DuAn,
                       (SELECT CAST(Id AS VARCHAR(36)) AS Id, TenCa, CONVERT(VARCHAR(5), ThoiGianBatDau, 108) AS BatDau, CONVERT(VARCHAR(5), ThoiGianKetThuc, 108) AS KetThuc
                        FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau FOR JSON PATH) AS Ca,
                       @Q0 AS Quyen, CASE WHEN @u LIKE N'ns:%' THEN 1 ELSE 0 END AS KhongTaiKhoan, CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_CoChucNang(@u, 'chamcongchinhly_moiduancontroller') = 1 THEN 1 ELSE 0 END AS LaCeo,
                       -- 05/12: người quản lý nhân sự công ty (ceo / quản trị / quyền xem «Quản lý chấm công» / có cấp dưới) → thấy «Chấm công hôm nay»
                       CASE WHEN @u NOT LIKE N'ns:%' AND (dbo.fn_HT_LaCeoDonVi(@u) = 1
                                 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1
                                 OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN a JOIN dbo.TAIKHOAN c ON c.NguoiQuanLyId = a.Id AND ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.IsActived, 1) = 1 WHERE a.UserName = @u AND ISNULL(a.IsDeleted, 0) = 0))
                            THEN 1 ELSE 0 END AS QuanLyNs,
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN a JOIN dbo.NHANSUCHINHLY n ON n.NhanSuId = a.NhanSuId AND ISNULL(n.IsDeleted, 0) = 0 WHERE a.UserName = @u AND ISNULL(a.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS CaNhan
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- CEO PHÂN CÔNG người theo dõi / quản lý chấm công (người trong ThongTinNhanSu, không cần tài khoản) ---------- */
    IF @iLenh LIKE 'pq-%'
    BEGIN
        -- ceo / quản trị: mọi dự án. NGƯỜI ĐƯỢC CEO UỶ QUYỀN (quyền Duyệt cuối — bit 8, có tài khoản): chỉ phân công trong dự án mình được uỷ quyền
        DECLARE @pqCeo BIT = CASE WHEN @u NOT LIKE N'ns:%' AND (dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_CoChucNang(@u, 'chamcongchinhly_moiduancontroller') = 1) THEN 1 ELSE 0 END;
        DECLARE @pqUq BIT = CASE WHEN @pqCeo = 0 AND @u NOT LIKE N'ns:%' AND @DuAnId IS NOT NULL AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId) & 8) = 8 THEN 1 ELSE 0 END;
        IF @iLenh = 'pq-thuhoi' AND @pqCeo = 0
            SET @pqUq = CASE WHEN @u NOT LIKE N'ns:%' AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.Id = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')) AND q.DuAnId IS NOT NULL
                                                                     AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, q.DuAnId) & 8) = 8) THEN 1 ELSE 0 END;
        IF @iLenh = 'pq-tim' AND @pqCeo = 0
            SET @pqUq = CASE WHEN @u NOT LIKE N'ns:%' AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId AND a.UserName = @u AND ISNULL(a.IsDeleted, 0) = 0
                                                                     WHERE q.TrangThai = 1 AND q.Quyen & 8 = 8) THEN 1 ELSE 0 END;
        IF @pqCeo = 0 AND @pqUq = 0 THROW 51371, N'Chỉ ceo / quản trị hoặc người được CEO uỷ quyền (duyệt cuối) của dự án mới phân công người quản lý chấm công.', 1;
        IF @pqCeo = 0 AND (ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TatCa')), 0) = 1) THROW 51374, N'Chỉ ceo / quản trị phân công «mọi dự án» hoặc xem phân công mọi dự án.', 1;
        IF @iLenh = 'pq-ds'
        BEGIN
            SET @kq = (SELECT CAST(q.Id AS VARCHAR(36)) AS Id, CAST(q.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.HoTen, RIGHT(NULLIF(LTRIM(RTRIM(t.CCCD)), N''), 4) AS CCCD4,
                              CASE WHEN LEN(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai)) >= 9 THEN N'…' + RIGHT(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai), 3) END AS SDT3, dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) AS SDT,   /* 06/12: số đầy đủ cho nút «Zalo» (lệnh chỉ cho ceo / người được uỷ quyền) */
                              CASE WHEN NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NOT NULL AND LEN(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai)) >= 9 THEN 1 ELSE 0 END AS DuThongTin,
                              NULLIF(dbo.fn_CL_CHAMNHANH_ThieuTTNS(q.NhanSuId), N'') AS ThieuTTNS,
                              (SELECT TOP 1 a.UserName FROM dbo.TAIKHOAN a WHERE a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0) AS TaiKhoan,
                              CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'THIETBI' AND x.TrangThai = 1 AND x.NhanSuId = q.NhanSuId) THEN 1 ELSE 0 END AS DaKhoaDT,
                              CAST(q.DuAnId AS VARCHAR(36)) AS DuAnId, d.MaDuAn, d.TenDuAn, q.Quyen, q.GhiChu, CONVERT(VARCHAR(10), q.NgayCap, 23) AS NgayCap, q.NguoiCap
                       FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = q.DuAnId
                       WHERE q.TrangThai = 1 AND q.UyQuyenTuId IS NULL AND (@DuAnId IS NULL OR ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TatCa')), 0) = 1 OR q.DuAnId IS NULL OR q.DuAnId = @DuAnId)
                       ORDER BY CASE WHEN q.DuAnId IS NULL THEN 0 ELSE 1 END, d.MaDuAn, t.HoTen FOR JSON PATH);
            SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
        END
        IF @iLenh = 'pq-tim'
        BEGIN
            DECLARE @tk2 NVARCHAR(100) = LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Q'), N'')));
            IF LEN(@tk2) < 2 THROW 51372, N'Nhập ít nhất 2 ký tự (tên, CCCD hoặc SĐT).', 1;
            SET @kq = (SELECT TOP 20 CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, RIGHT(NULLIF(LTRIM(RTRIM(t.CCCD)), N''), 4) AS CCCD4,
                              CASE WHEN LEN(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai)) >= 9 THEN N'…' + RIGHT(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai), 3) END AS SDT3, dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) AS SDT,   /* 06/12: số đầy đủ cho nút «Zalo» (lệnh chỉ cho ceo / người được uỷ quyền) */
                              CASE WHEN NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NOT NULL AND LEN(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai)) >= 9 THEN 1 ELSE 0 END AS DuThongTin,
                              (SELECT TOP 1 a.UserName FROM dbo.TAIKHOAN a WHERE a.NhanSuId = t.Id AND ISNULL(a.IsDeleted, 0) = 0) AS TaiKhoan,
                              dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) AS Khoi,
                              NULLIF(dbo.fn_CL_CHAMNHANH_ThieuTTNS(t.Id), N'') AS ThieuTTNS,   -- 04/12: chỉ hồ sơ đủ thông tin mới được giao
                              (SELECT TOP 1 pb.TenGoi FROM dbo.DM_PHONGBAN pb WHERE pb.Id = t.PhongBanId) AS PhongBan
                       FROM dbo.THONGTINNHANSU t
                       -- 04/12: tìm KHÔNG DẤU, nhiều chữ theo thứ tự («ho huu hieu», «hieu»), CCCD / SĐT / mã NV; trả 20 người khớp nhất (đủ nhanh với hàng chục nghìn hồ sơ)   -- 04/12 tối: Latin1_General_CI_AI (Vietnamese_CI_AI coi â ư ơ ă ê ô đ là chữ riêng → «xuan» không ra «Xuân»)
                       WHERE ISNULL(t.IsDeleted, 0) = 0 AND (t.HoTen COLLATE Latin1_General_CI_AI LIKE N'%' + REPLACE(@tk2, N' ', N'%') + N'%' COLLATE Latin1_General_CI_AI
                              OR t.CCCD LIKE (N'%' + @tk2 + N'%') COLLATE Latin1_General_CI_AI OR dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) LIKE N'%' + REPLACE(@tk2, N' ', N'') + N'%' OR t.MaNhanSu LIKE (N'%' + @tk2 + N'%') COLLATE Latin1_General_CI_AI)
                       -- 04/12: ƯU TIÊN người của công ty (có tài khoản hoặc khối chính thức), rồi hồ sơ đủ thông tin, rồi khớp tên liền
                       ORDER BY CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.NhanSuId = t.Id AND ISNULL(a.IsDeleted, 0) = 0) OR dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) = 'CHINHTHUC' THEN 0 ELSE 1 END,
                                CASE WHEN dbo.fn_CL_CHAMNHANH_ThieuTTNS(t.Id) = N'' THEN 0 ELSE 1 END,
                                CASE WHEN t.HoTen COLLATE Latin1_General_CI_AI LIKE N'%' + @tk2 + N'%' COLLATE Latin1_General_CI_AI THEN 0 ELSE 1 END, t.HoTen FOR JSON PATH);
            SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
        END
        IF @iLenh = 'pq-cap'
        BEGIN
            DECLARE @NsP UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId')), @QP TINYINT = ISNULL(TRY_CONVERT(TINYINT, JSON_VALUE(@j, '$.Quyen')), 2);
            DECLARE @TatCaDA BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TatCa')), 0);
            IF @NsP IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @NsP AND ISNULL(IsDeleted, 0) = 0) THROW 51373, N'Chọn người trong Thông tin nhân sự.', 1;
            IF @TatCaDA = 0 AND (@DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId)) THROW 51311, N'Chưa chọn dự án.', 1;
            -- 04/12: chỉ người có hồ sơ ĐẦY ĐỦ trong Thông tin nhân sự mới được giao quản lý chấm công dự án
            DECLARE @thieuP NVARCHAR(200) = dbo.fn_CL_CHAMNHANH_ThieuTTNS(@NsP);
            IF 1 = 0 /* 09/12 CHICANTEN: chỉ cần có tên trong Thông tin nhân sự — thiếu hồ sơ không chặn, FE gắn nhãn */ AND @thieuP <> N'' BEGIN DECLARE @mThieu NVARCHAR(400) = N'Hồ sơ chưa đủ thông tin (thiếu ' + @thieuP + N'). Bổ sung trong Thông tin nhân sự rồi giao lại.'; THROW 51375, @mThieu, 1; END
            -- 04/12: THAY người (ThayId = phân công cũ cùng phạm vi): người mới nhận quyền của người cũ, người cũ bị thu hồi. Dữ liệu chấm công / duyệt đã ghi giữ nguyên.
            DECLARE @ThayId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.ThayId')), @QCu TINYINT;
            IF @ThayId IS NOT NULL
            BEGIN
                SELECT @QCu = Quyen FROM dbo.CL_CHAMNHANH_QUANLY WHERE Id = @ThayId AND TrangThai = 1
                   AND ((@TatCaDA = 0 AND DuAnId = @DuAnId) OR (@TatCaDA = 1 AND DuAnId IS NULL));
                IF @QCu IS NULL THROW 51376, N'Phân công cần thay không còn hiệu lực (đã thu hồi / khác dự án).', 1;
                IF JSON_VALUE(@j, '$.Quyen') IS NULL SET @QP = @QCu;
            END
            SET @QP = @QP & 30; IF @QP = 0 SET @QP = 2;   -- 2 chấm hộ/điểm danh · 4 duyệt (không TK: chỉ kiểm tra) · 8 duyệt cuối (cần TK) · 16 theo dõi chi phí
            DECLARE @DaP UNIQUEIDENTIFIER = CASE WHEN @TatCaDA = 1 THEN NULL ELSE @DuAnId END;
            IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY WHERE NhanSuId = @NsP AND TrangThai = 1 AND ((DuAnId = @DaP) OR (DuAnId IS NULL AND @DaP IS NULL)))
                UPDATE dbo.CL_CHAMNHANH_QUANLY SET Quyen = @QP, GhiChu = ISNULL(LEFT(JSON_VALUE(@j, '$.GhiChu'), 300), GhiChu), NgayCap = GETDATE(), NguoiCap = @u,
                       UyQuyenTuId = NULL, Cap = 0, HieuLucTu = NULL, HetHan = NULL, Kenh = NULL   -- 06/12: CEO giao trực tiếp → thành phân công gốc
                WHERE NhanSuId = @NsP AND TrangThai = 1 AND ((DuAnId = @DaP) OR (DuAnId IS NULL AND @DaP IS NULL));
            ELSE INSERT dbo.CL_CHAMNHANH_QUANLY (NhanSuId, DuAnId, Quyen, GhiChu, NguoiCap) VALUES (@NsP, @DaP, @QP, LEFT(JSON_VALUE(@j, '$.GhiChu'), 300), @u);
            IF @ThayId IS NOT NULL
                UPDATE dbo.CL_CHAMNHANH_QUANLY SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u
                WHERE Id = @ThayId AND TrangThai = 1 AND NhanSuId <> @NsP;
            SELECT (SELECT 1 AS Ok, CASE WHEN @ThayId IS NOT NULL THEN 1 ELSE 0 END AS DaThay FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        IF @iLenh = 'pq-thuhoi'
        BEGIN
            UPDATE dbo.CL_CHAMNHANH_QUANLY SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u WHERE Id = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')) AND TrangThai = 1;
            SELECT (SELECT @@ROWCOUNT AS SoThuHoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        ;THROW 51319, N'Lệnh không hợp lệ.', 1;
    END

    /* ---------- HẬU KIỂM chạy tay bất cứ lúc nào (quyền Duyệt); BackgroundService BE cũng chạy định kỳ ---------- */
    IF @iLenh = 'hau-kiem'
    BEGIN
        IF (dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId) & 4) = 0 OR @u LIKE N'ns:%' THROW 51370, N'Cần tài khoản có quyền Duyệt «Chấm công lao động» để chạy hậu kiểm.', 1;
        EXEC dbo.sp_CL_CHAMNHANH_HauKiem @Ngay, @u, @DuAnId;   -- bất cứ lúc nào; có dự án thì chỉ dự án đó
        RETURN;
    END

    /* ---------- 07/12: THẺ RIÊNG THEO DANH SÁCH NGƯỜI (helper SBChamNhanh.qrNguoi ở hồ sơ / ngăn xem / NSCL — màn không có dự án) ----------
       CHỈ ĐỌC, không sinh token; chỉ thẻ CANHAN đang hiệu lực thuộc dự án người xem có quyền chấm công (bit 1). Tối đa 500 người / lần. */
    IF @iLenh = 'the-ma'
    BEGIN
        IF @u LIKE N'ns:%' THROW 51319, N'Lệnh không hợp lệ.', 1;
        DECLARE @tmNs TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @tmNs SELECT DISTINCT TOP (500) x.Id FROM OPENJSON(@j, '$.NhanSuIds') o
            CROSS APPLY (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, o.value) AS Id) x WHERE x.Id IS NOT NULL;
        SET @kq = (
            SELECT CAST(th.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.HoTen, th.Token, CONVERT(VARCHAR(10), th.HieuLucTu, 23) AS HieuLucTu, CONVERT(VARCHAR(10), th.HetHan, 23) AS HetHan,
                   CAST(th.DuAnId AS VARCHAR(36)) AS DuAnId, d.MaDuAn, d.TenDuAn
            FROM @tmNs n
            CROSS APPLY (SELECT TOP 1 x.NhanSuId, x.Token, x.HieuLucTu, x.HetHan, x.DuAnId FROM dbo.CL_CHAMNHANH_THE x
                         WHERE x.NhanSuId = n.NhanSuId AND x.TrangThai = 1 AND x.Loai = 'CANHAN' ORDER BY x.NgayCap DESC) th
            JOIN dbo.THONGTINNHANSU t ON t.Id = th.NhanSuId
            LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = th.DuAnId
            WHERE th.DuAnId IS NOT NULL AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, th.DuAnId) & 1) = 1
            FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    /* ---------- QUẢN LÝ MÃ CHẤM CÔNG CÁC DỰ ÁN CÔNG TY: mọi dự án đang hoạt động + tình trạng mã chung / vị trí / nhân lực ---------- */
    IF @iLenh = 'ma-ds'
    BEGIN
        IF (dbo.fn_CL_CHAMNHANH_Quyen(@u, NULL) & 1) = 0 THROW 51312, N'Bạn chưa được phân quyền «Chấm công lao động». Liên hệ quản trị phân quyền.', 1;
        EXEC dbo.sp_CL_CHAMNHANH_TaoMaThieu NULL, NULL;   -- dự án mới tạo: tự phát sinh mã
        SET @kq = (
            SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn, dbo.fn_CL_BM12_LaSoHoa(d.Id) AS LaSoHoa,
                   (SELECT COUNT(*) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @HomNay)) AS SoNguoi,
                   m.Token, CONVERT(VARCHAR(10), m.NgayCap, 23) AS NgayCap, m.NguoiCap, CONVERT(VARCHAR(10), m.HieuLucTu, 23) AS HieuLucTu, CONVERT(VARCHAR(10), m.HetHan, 23) AS HetHan,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'THIETBI' AND x.TrangThai = 1 AND x.DuAnId = d.Id) AS SoDienThoai,
                   v.LAT AS Lat, v.LON AS Lon, v.BanKinhM,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.Ngay = @HomNay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL) AS LuotHomNay,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = d.Id AND n.TrangThai IN (0, 2)) AS ChoDuyet,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id AND k.TrangThai = 0) AS DangKyCho,
                   -- người quản lý được CEO phân công riêng cho dự án (không tính người phân công «tất cả dự án»)
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId = d.Id AND q.TrangThai = 1) AS SoQuanLy,
                   STUFF((SELECT TOP 3 N', ' + t.HoTen FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId
                          WHERE q.DuAnId = d.Id AND q.TrangThai = 1 ORDER BY q.NgayCap FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 2, N'') AS TenQuanLy
            FROM dbo.DUAN_QUANLYDUAN d
            OUTER APPLY (SELECT TOP 1 x.Token, x.NgayCap, x.NguoiCap, x.HieuLucTu, x.HetHan FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'DIEM' AND x.DuAnId = d.Id AND x.TrangThai = 1 ORDER BY x.NgayCap DESC) m
            OUTER APPLY (SELECT TOP 1 LAT, LON, BanKinhM FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = d.Id) v
            WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1
              AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id) & 1) = 1   -- chỉ dự án được phân công (ceo/admin: tất cả)
            ORDER BY CASE WHEN m.Token IS NOT NULL THEN 0 ELSE 1 END, (SELECT COUNT(*) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @HomNay)) DESC, d.MaDuAn
            FOR JSON PATH);
        SELECT (SELECT JSON_QUERY(ISNULL(@kq, N'[]')) AS DuAn, dbo.fn_CL_CHAMNHANH_Quyen(@u, NULL) AS Quyen,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId IS NULL AND q.TrangThai = 1) AS SoQuanLyTatCa,
                       CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 THEN 1 ELSE 0 END AS LaCeo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- quét MÃ XÁC NHẬN của người đăng ký (tổ trưởng / quản lý duyệt tại chỗ) ---------- */
    IF @iLenh = 'dk-ma'
    BEGIN
        DECLARE @MaXn VARCHAR(64) = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Ma'), '')))), @DkXn UNIQUEIDENTIFIER, @DaXn UNIQUEIDENTIFIER;
        IF LEN(@MaXn) = 40 AND @MaXn NOT LIKE '%[^0-9a-f]%' SELECT @DkXn = Id, @DaXn = DuAnId FROM dbo.CL_CHAMNHANH_DANGKY WHERE MaXacNhan = @MaXn;
        IF @DkXn IS NULL THROW 51365, N'Mã xác nhận không hợp lệ.', 1;
        IF (dbo.fn_CL_CHAMNHANH_Quyen(@u, @DaXn) & 1) = 0 THROW 51312, N'Bạn chưa được phân quyền «Chấm công lao động». Liên hệ quản trị phân quyền.', 1;
        SELECT (SELECT CAST(k.Id AS VARCHAR(36)) AS Id, LOWER(CAST(k.DuAnId AS VARCHAR(36))) AS DuAnId, d.TenDuAn, d.MaDuAn, k.HoTen, k.SDT, k.CCCD, k.TrangThai, k.LyDo, k.NguoiDuyet,
                       CONVERT(VARCHAR(16), k.NgayTao, 120) AS NgayTao, CONVERT(VARCHAR(16), k.NgayDuyet, 120) AS NgayDuyet, tt.HoTen AS ToTruong,
                       k.LAT AS Lat, k.LON AS Lon, k.DoChinhXacM,
                       dbo.fn_CL_CHAMNHANH_KhoangCach((SELECT TOP 1 LAT FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = k.DuAnId), (SELECT TOP 1 LON FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = k.DuAnId), k.LAT, k.LON) AS KhoangCachM,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DangKyId = k.Id) AS SoNgay,
                       (SELECT SUM(x.KLuong) FROM dbo.CL_CHAMNHANH_NGAY g JOIN dbo.CL_CHAMNHANH_TUKHAI x ON x.NgayId = g.Id WHERE g.DangKyId = k.Id) AS TongKLuong,
                       dbo.fn_CL_CHAMNHANH_Quyen(@u, k.DuAnId) AS Quyen,
                       JSON_QUERY(ISNULL((SELECT a.Loai, CAST(N'' AS XML).value('xs:base64Binary(sql:column("a.Data"))', 'VARCHAR(MAX)') AS B64
                                          FROM dbo.CL_CHAMNHANH_ANH a WHERE a.DangKyId = k.Id AND a.Data IS NOT NULL ORDER BY a.Loai FOR JSON PATH), N'[]')) AS Anh
                FROM dbo.CL_CHAMNHANH_DANGKY k LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = k.DuAnId LEFT JOIN dbo.THONGTINNHANSU tt ON tt.Id = k.ToTruongId
                WHERE k.Id = @DkXn FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- THEO DÕI (04/12): gắn ở Thông tin nhân sự + Trang chủ — mọi dự án người dùng được phân công (ceo / quản trị: tất cả)
         Kieu 'cham'  : người VỪA CHẤM CÔNG trong ngày (mới nhất trước) + tổng theo dự án
         Kieu 'dangky': người ĐĂNG KÝ LÀM VIỆC (người mới chưa có hồ sơ) — chờ xác nhận / trả lại / đã duyệt / từ chối ---------- */
    IF @iLenh = 'theo-doi'
    BEGIN
        IF @u LIKE N'ns:%' THROW 51319, N'Lệnh không hợp lệ.', 1;
        DECLARE @tdDa TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, MaDuAn NVARCHAR(200), TenDuAn NVARCHAR(500));
        INSERT @tdDa SELECT d.Id, d.MaDuAn, d.TenDuAn FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND (@DuAnId IS NULL OR d.Id = @DuAnId) AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id) & 1) = 1;
        DECLARE @tdKieu VARCHAR(10) = LOWER(ISNULL(JSON_VALUE(@j, '$.Kieu'), 'cham'));
        -- 'moi': THÔNG BÁO TỨC THÌ trên màn hình quản lý / ceo — chỉ các lượt chấm MỚI hơn lượt đã thấy (TuLogId); lần đầu chỉ trả mốc MaxId
        IF @tdKieu = 'moi'
        BEGIN
            DECLARE @tuLog BIGINT = TRY_CONVERT(BIGINT, JSON_VALUE(@j, '$.TuLogId'));
            SELECT (SELECT (SELECT MAX(l.Id) FROM dbo.CL_CHAMNHANH_LOG l JOIN @tdDa x ON x.Id = l.DuAnId WHERE l.Ngay >= DATEADD(DAY, -1, @HomNay) AND l.KetQua = 'OK' AND l.Loai IS NOT NULL) AS MaxId,
                           JSON_QUERY(CASE WHEN @tuLog IS NULL THEN N'[]' ELSE ISNULL((SELECT TOP 20 l.Id AS LogId, CAST(l.DuAnId AS VARCHAR(36)) AS DuAnId, x.MaDuAn, COALESCE(t.HoTen, k.HoTen) AS HoTen, l.Loai,
                                                 CONVERT(VARCHAR(5), l.GioGhi, 108) AS Gio, l.CachCham, CASE WHEN l.CanhBao IS NOT NULL THEN 1 ELSE 0 END AS GanCo, CASE WHEN l.DangKyId IS NOT NULL AND l.NhanSuId IS NULL THEN 1 ELSE 0 END AS NguoiMoi
                                          FROM dbo.CL_CHAMNHANH_LOG l JOIN @tdDa x ON x.Id = l.DuAnId LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = l.DangKyId
                                          WHERE l.Id > @tuLog AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND (@u <> l.NguoiCham OR l.NguoiCham IS NULL)
                                          ORDER BY l.Id DESC FOR JSON PATH), N'[]') END) AS Ds,
                           (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @tdDa x ON x.Id = k.DuAnId WHERE k.TrangThai = 0 AND (@tuLog IS NOT NULL AND k.NgayTao > DATEADD(MINUTE, -2, GETDATE()))) AS DangKyMoi
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        IF @tdKieu = 'dangky'
        BEGIN
            DECLARE @tdTT INT = TRY_CONVERT(INT, JSON_VALUE(@j, '$.TrangThai'));   -- NULL = mọi trạng thái (30 ngày gần nhất + mọi đăng ký còn chờ)
            SET @kq = (SELECT TOP 300 CAST(k.Id AS VARCHAR(36)) AS Id, CAST(k.DuAnId AS VARCHAR(36)) AS DuAnId, x.MaDuAn, x.TenDuAn, k.HoTen,
                              CASE WHEN LEN(k.SDT) >= 9 THEN N'…' + RIGHT(k.SDT, 3) END AS SDT3, dbo.fn_CL_CHAMNHANH_SoDT(k.SDT) AS SDT,   /* 06/12: nút «Zalo» (theo-doi chặn ns:) */ RIGHT(k.CCCD, 4) AS CCCD4, k.TrangThai, k.LyDo,
                              CONVERT(VARCHAR(16), k.NgayTao, 120) AS NgayTao, CONVERT(VARCHAR(16), k.NgayDuyet, 120) AS NgayDuyet, dbo.fn_CL_CHAMNHANH_TenNguoi(k.NguoiDuyet) AS NguoiDuyet,
                              ISNULL(k.NguoiDuyetTT, dbo.fn_CL_CHAMNHANH_TtNguoiDuyet(k.NguoiDuyet, k.DuAnId)) AS NguoiDuyetTT,
                              tt.HoTen AS ToTruong, CASE WHEN k.LAT IS NOT NULL THEN 1 ELSE 0 END AS CoViTri,
                              (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DangKyId = k.Id) AS SoNgay
                       FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @tdDa x ON x.Id = k.DuAnId LEFT JOIN dbo.THONGTINNHANSU tt ON tt.Id = k.ToTruongId
                       WHERE (@tdTT IS NULL AND (k.TrangThai IN (0, 3) OR k.NgayTao >= DATEADD(DAY, -30, GETDATE()))) OR k.TrangThai = @tdTT
                       ORDER BY CASE WHEN k.TrangThai = 0 THEN 0 WHEN k.TrangThai = 3 THEN 1 ELSE 2 END, k.NgayTao DESC FOR JSON PATH);
            SELECT (SELECT JSON_QUERY(ISNULL(@kq, N'[]')) AS Ds,
                           (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @tdDa x ON x.Id = k.DuAnId WHERE k.TrangThai = 0) AS SoCho,
                           (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @tdDa x ON x.Id = k.DuAnId WHERE k.TrangThai = 3) AS SoTraLai
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        SET @kq = (SELECT TOP 500 l.Id AS LogId, CAST(l.DuAnId AS VARCHAR(36)) AS DuAnId, x.MaDuAn, COALESCE(t.HoTen, k.HoTen) AS HoTen, l.Loai,
                          CONVERT(VARCHAR(5), l.GioGhi, 108) AS Gio, CONVERT(VARCHAR(5), l.ThoiGian, 108) AS LucGui, l.CachCham,
                          CASE WHEN l.CachCham = 'HO' THEN dbo.fn_CL_CHAMNHANH_TenNguoi(l.NguoiCham) + ISNULL(N' · ' + dbo.fn_CL_CHAMNHANH_UQ_NguoiCham(l.NguoiCham, l.DuAnId, l.ThoiGian), N'') END AS NguoiChamHo,
                          CAST(l.HopLe AS INT) AS HopLe, l.CanhBao, l.KhoangCachM, l.NgoaiPhamVi,
                          CASE WHEN l.DangKyId IS NOT NULL AND l.NhanSuId IS NULL THEN 1 ELSE 0 END AS NguoiMoi, CASE WHEN l.ChamCongCtyId IS NOT NULL THEN 1 ELSE 0 END AS CongTy,
                          CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_ANH a WHERE a.LogId = l.Id) THEN 1 ELSE 0 END AS CoAnh,
                          -- ngày công (đầu ngày) để DUYỆT / TỪ CHỐI NHIỀU ngay trên danh sách: TrangThai 0 chờ kiểm tra, 2 tạm tính (người mới), 1 đã duyệt, 9 từ chối
                          CASE WHEN l.ChamCongCtyId IS NULL THEN CAST(ng.Id AS VARCHAR(36)) END AS NgayId, CASE WHEN l.ChamCongCtyId IS NULL THEN ng.TrangThai END AS NgayTT,
                          -- 04/12: ai duyệt / kiểm tra ngày công này (thông tin chốt lúc duyệt)
                          CASE WHEN l.ChamCongCtyId IS NULL AND ng.TrangThai IN (1, 9) THEN ISNULL(ng.NguoiDuyetTT, dbo.fn_CL_CHAMNHANH_TtNguoiDuyet(ng.NguoiDuyet, l.DuAnId)) END AS NguoiDuyetTT,
                          CASE WHEN l.ChamCongCtyId IS NULL AND ng.TrangThai IN (1, 9) THEN CONVERT(VARCHAR(16), ng.NgayDuyet, 120) END AS NgayDuyet,
                          CASE WHEN l.ChamCongCtyId IS NULL AND ng.TrangThai NOT IN (1, 9) THEN ng.NguoiKiemTraTT END AS NguoiKiemTraTT
                   FROM dbo.CL_CHAMNHANH_LOG l JOIN @tdDa x ON x.Id = l.DuAnId
                   LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = l.DangKyId
                   OUTER APPLY (SELECT TOP 1 g.Id, g.TrangThai, g.NguoiDuyet, g.NguoiDuyetTT, g.NgayDuyet, g.NguoiKiemTraTT FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = l.DuAnId AND g.Ngay = l.Ngay
                                  AND ((l.NhanSuId IS NOT NULL AND g.NhanSuId = l.NhanSuId AND g.DangKyId IS NULL) OR (l.NhanSuId IS NULL AND l.DangKyId IS NOT NULL AND g.DangKyId = l.DangKyId AND g.NhanSuId IS NULL))) ng
                   WHERE l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL
                   ORDER BY l.Id DESC FOR JSON PATH);
        SELECT (SELECT CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay, JSON_QUERY(ISNULL(@kq, N'[]')) AS Ds,
                       JSON_QUERY(ISNULL((SELECT CAST(x.Id AS VARCHAR(36)) AS DuAnId, x.MaDuAn, x.TenDuAn,
                                                 COUNT(DISTINCT CASE WHEN l.Loai = 'VAO' THEN ISNULL(CAST(l.NhanSuId AS VARCHAR(36)), CAST(l.DangKyId AS VARCHAR(36))) END) AS SoVao,
                                                 COUNT(DISTINCT CASE WHEN l.Loai = 'RA' THEN ISNULL(CAST(l.NhanSuId AS VARCHAR(36)), CAST(l.DangKyId AS VARCHAR(36))) END) AS SoRa,
                                                 SUM(CASE WHEN l.CanhBao IS NOT NULL THEN 1 ELSE 0 END) AS SoCo, COUNT(*) AS SoLuot
                                          FROM dbo.CL_CHAMNHANH_LOG l JOIN @tdDa x ON x.Id = l.DuAnId
                                          WHERE l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL
                                          GROUP BY x.Id, x.MaDuAn, x.TenDuAn ORDER BY COUNT(*) DESC FOR JSON PATH), N'[]')) AS DuAn,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @tdDa x ON x.Id = k.DuAnId WHERE k.TrangThai = 0) AS SoDangKyCho,
                       (SELECT COUNT(*) FROM @tdDa) AS SoDuAn
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND ISNULL(IsDeleted, 0) = 0) THROW 51311, N'Chưa chọn dự án.', 1;
    EXEC dbo.sp_CL_CHAMNHANH_TaoMaThieu @DuAnId, NULL;   -- mã chung tự phát sinh nếu dự án chưa có
    DECLARE @Q TINYINT = dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId);
    -- quyền theo PHÂN QUYỀN CHỨC NĂNG: xem (1) / chấm hộ – điểm danh – thẻ (2) / duyệt (4)
    /* ---------- DUYỆT CUỐI THÁNG (ra chi phí, thanh toán): người CEO uỷ quyền (bit 8) hoặc ceo; cần tài khoản ---------- */
    IF @iLenh LIKE 'chot-%'
    BEGIN
        DECLARE @ThC DATE = DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1);
        IF @iLenh IN ('chot-duyet', 'chot-huy') AND ((@Q & 8) = 0 OR @u LIKE N'ns:%') THROW 51391, N'Chỉ người được CEO uỷ quyền duyệt cuối (hoặc ceo) mới duyệt cuối / hủy duyệt cuối.', 1;
        IF (@Q & 1) = 0 THROW 51312, N'Bạn chưa được phân công dự án này.', 1;
        IF @iLenh = 'chot-duyet'
        BEGIN
            DECLARE @ConCho INT = (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY WHERE DuAnId = @DuAnId AND TrangThai IN (0, 2) AND Ngay >= @ThC AND Ngay <= EOMONTH(@ThC));
            IF @ConCho > 0 AND ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.BoQuaCho')), 0) = 0
                THROW 51392, N'Tháng này còn ngày công chờ duyệt — duyệt / từ chối hết trước, hoặc chọn «Vẫn duyệt cuối» (bỏ qua ngày chờ).', 1;
            UPDATE dbo.CL_CHAMNHANH_CHOT SET TrangThai = 0, NguoiHuy = @u, NgayHuy = GETDATE() WHERE DuAnId = @DuAnId AND Thang = @ThC AND TrangThai = 1;
            INSERT dbo.CL_CHAMNHANH_CHOT (DuAnId, Thang, TrangThai, SoTien, SoNguoi, GioCong, KhoiLuong, GhiChu, NguoiChot)
            SELECT @DuAnId, @ThC, 1, SUM(ISNULL(v.ThanhTien, 0)), COUNT(DISTINCT c.NhanSuId), SUM(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0)), SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)),
                   LEFT(JSON_VALUE(@j, '$.GhiChu'), 300), @u
            FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
            WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @ThC AND c.NgayChamCong < DATEADD(DAY, 1, CAST(EOMONTH(@ThC) AS DATETIME));
            EXEC dbo.sp_CL_CHAMNHANH_DongBoChiPhi @DuAnId, @ThC, @u;
            UPDATE dbo.CL_CHAMNHANH_CHOT SET SoKhoanChi = (SELECT COUNT(*) FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN dbo.DUAN_KEHOACH_CHIPHI h ON h.Id = k.KeHoachId
                                                          WHERE h.DuAnId = @DuAnId AND k.GhiChu LIKE N'[[]chamnhanh:' + CONVERT(VARCHAR(7), @ThC, 23) + N':%')
            WHERE DuAnId = @DuAnId AND Thang = @ThC AND TrangThai = 1;
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, IP, ThietBi) VALUES ('HO', 'OK', N'Duyệt cuối tháng ' + RIGHT(CONVERT(VARCHAR(10), @ThC, 103), 7), @DuAnId, @HomNay, @u, @iIP, @iThietBi);
        END
        IF @iLenh = 'chot-huy'
        BEGIN
            UPDATE dbo.CL_CHAMNHANH_CHOT SET TrangThai = 0, NguoiHuy = @u, NgayHuy = GETDATE() WHERE DuAnId = @DuAnId AND Thang = @ThC AND TrangThai = 1;
            EXEC dbo.sp_CL_CHAMNHANH_DongBoChiPhi @DuAnId, @ThC, @u;
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, IP, ThietBi) VALUES ('HO', 'OK', N'Hủy duyệt cuối tháng ' + RIGHT(CONVERT(VARCHAR(10), @ThC, 103), 7), @DuAnId, @HomNay, @u, @iIP, @iThietBi);
        END
        -- chot-ds (và kết quả sau duyệt / hủy): tổng hợp tháng theo công việc + trạng thái
        SELECT (SELECT CONVERT(VARCHAR(7), @ThC, 23) AS Thang, CAST(CASE WHEN (@Q & 8) = 8 AND @u NOT LIKE N'ns:%' THEN 1 ELSE 0 END AS BIT) AS DuocChot,
                       JSON_QUERY((SELECT TOP 1 TrangThai, SoTien, SoNguoi, GioCong, KhoiLuong, SoKhoanChi, NguoiChot, CONVERT(VARCHAR(16), NgayChot, 120) AS NgayChot
                                   FROM dbo.CL_CHAMNHANH_CHOT WHERE DuAnId = @DuAnId AND Thang = @ThC ORDER BY NgayChot DESC FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Chot,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY WHERE DuAnId = @DuAnId AND TrangThai IN (0, 2) AND Ngay >= @ThC AND Ngay <= EOMONTH(@ThC)) AS SoCho,
                       JSON_QUERY(ISNULL((SELECT MAX(cv.TenGoi) AS CongViec, COUNT(DISTINCT c.NhanSuId) AS SoNguoi, SUM(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0)) AS Gio,
                                                 SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) AS KLuong, SUM(ISNULL(v.ThanhTien, 0)) AS ThanhTien
                                          FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                                          LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = v.CongViecId
                                          WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @ThC AND c.NgayChamCong < DATEADD(DAY, 1, CAST(EOMONTH(@ThC) AS DATETIME))
                                          GROUP BY v.CongViecId ORDER BY SUM(ISNULL(v.ThanhTien, 0)) DESC FOR JSON PATH), N'[]')) AS CongViec,
                       (SELECT TOP 1 CanhBao FROM dbo.CL_CHAMNHANH_CHIPHI_TB WHERE DuAnId = @DuAnId AND Thang = @ThC) AS CanhBaoChiPhi
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF (@Q & 1) = 0 THROW 51312, N'Bạn chưa được phân quyền «Chấm công lao động». Liên hệ quản trị phân quyền.', 1;
    IF (@Q & 2) = 0 AND (@iLenh IN ('cham', 'dd-luu', 'dd-anh', 'vitri', 'vitri-them', 'vitri-xoa', 'the-cap', 'the-thuhoi', 'tb-go') OR (@iLenh = 'the-han' AND ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Xem')), 0) = 0) OR (@iLenh = 'diem-the' AND ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.CapLai')), 0) = 1)
                         OR (@iLenh = 'diem-the' AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'DIEM' AND DuAnId = @DuAnId AND TrangThai = 1)))
        THROW 51317, N'Bạn chưa có quyền Thêm / Cập nhật «Chấm công lao động» (chấm hộ, điểm danh, thẻ QR). Liên hệ quản trị phân quyền.', 1;
    IF (@Q & 4) = 0 AND @iLenh IN ('tk-duyet', 'tk-tuchoi', 'dk-duyet', 'dk-tuchoi', 'dk-dinhchi', 'dk-mo')
        THROW 51318, N'Bạn chưa có quyền Duyệt «Chấm công lao động». Liên hệ quản trị phân quyền.', 1;
    IF (@Q & 2) = 0 AND @iLenh = 'ph-gui'
        THROW 51317, N'Bạn chưa có quyền nhắn phản hồi cho người lao động (cần quyền Thêm/Cập nhật chấm công).', 1;
    -- người quản lý KHÔNG tài khoản: được kiểm tra / xác nhận điểm danh và khối lượng, KHÔNG chốt (từ chối, duyệt người mới cần người có tài khoản)
    IF @u LIKE N'ns:%' AND @iLenh IN ('tk-tuchoi', 'dk-duyet', 'dk-tuchoi', 'dk-dinhchi', 'dk-mo')
        THROW 51381, N'Người quản lý chưa có tài khoản chỉ được kiểm tra / xác nhận, không chốt kết quả — việc này cần người có tài khoản được quyền duyệt.', 1;
    /* 07/12 đợt 3: ĐỀ XUẤT tăng ca / nghỉ / chuyển tổ — xem (1) · duyệt / từ chối (4); người quản lý quét mã không từ chối (như tk-tuchoi), không duyệt chuyển tổ */
    IF @iLenh IN ('dx-ds', 'dx-duyet', 'dx-tuchoi')
    BEGIN
        IF (@Q & 4) = 0 AND @iLenh <> 'dx-ds' THROW 51318, N'Bạn chưa có quyền Duyệt «Chấm công lao động». Liên hệ quản trị phân quyền.', 1;
        IF @u LIKE N'ns:%' AND @iLenh = 'dx-tuchoi'
            THROW 51381, N'Người quản lý chưa có tài khoản chỉ được kiểm tra / xác nhận, không chốt kết quả — việc này cần người có tài khoản được quyền duyệt.', 1;
        DECLARE @LenhDxQ VARCHAR(20) = SUBSTRING(@iLenh, 4, 20);
        EXEC dbo.sp_CL_DEXUAT @LenhDxQ, @j, @u, NULL, @DuAnId, @Q;
        RETURN;
    END

    /* ---------- TỔNG QUAN cho người quản lý: từng ngày trong tháng (của ngày đang chọn) + số liệu đang chờ ---------- */
    IF @iLenh = 'tq'
    BEGIN
        DECLARE @Dau DATE = DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1), @Cuoi DATE = EOMONTH(@Ngay);
        IF @Cuoi > @HomNay SET @Cuoi = @HomNay;
        DECLARE @tqNgay TABLE (Ngay DATE PRIMARY KEY);
        INSERT @tqNgay SELECT DATEADD(DAY, v.number, @Dau) FROM master.dbo.spt_values v WHERE v.type = 'P' AND v.number BETWEEN 0 AND DATEDIFF(DAY, @Dau, @Cuoi);
        DECLARE @tq TABLE (Ngay DATE PRIMARY KEY, NhanLuc INT, CoMat INT, NuaNgay INT, Vang INT, Phep INT, GhiNhan INT, ChoDuyet INT, TuChoi INT, XaCT INT, KhongGps INT, Gio FLOAT, GioOT FLOAT, SL FLOAT, Tien FLOAT);
        INSERT @tq
        SELECT g.Ngay,
               (SELECT COUNT(*) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, g.Ngay)),
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @DuAnId AND d.Ngay = g.Ngay AND d.TrangThai = 'CM'),
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @DuAnId AND d.Ngay = g.Ngay AND d.TrangThai = 'NN'),
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @DuAnId AND d.Ngay = g.Ngay AND d.TrangThai = 'V'),
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @DuAnId AND d.Ngay = g.Ngay AND d.TrangThai = 'P'),
               -- có ghi nhận làm việc: điểm danh có mặt / nửa ngày, giờ vào trong dữ liệu chấm công chỉnh lý, hoặc có giờ trong bảng công
               (SELECT COUNT(DISTINCT x.NhanSuId) FROM (
                    SELECT d.NhanSuId FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @DuAnId AND d.Ngay = g.Ngay AND d.TrangThai IN ('CM', 'NN')
                    UNION SELECT c.NhanSuId FROM dbo.CHINHLY_DULIEUCHAMCONG c JOIN dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, g.Ngay) nl ON nl.NhanSuId = c.NhanSuId
                          WHERE ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.Ngay AS DATE) = g.Ngay AND c.GioVao IS NOT NULL
                    UNION SELECT c.NhanSuId FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                          WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS DATE) = g.Ngay AND ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) > 0) x),
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.Ngay = g.Ngay AND n.TrangThai IN (0, 2)),
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.Ngay = g.Ngay AND n.TrangThai = 9),
               (SELECT COUNT(DISTINCT COALESCE(CAST(l.NhanSuId AS VARCHAR(36)), CAST(l.DangKyId AS VARCHAR(36)))) FROM dbo.CL_CHAMNHANH_LOG l
                 WHERE l.DuAnId = @DuAnId AND l.Ngay = g.Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND l.CachCham <> 'HO' AND l.NgoaiPhamVi = 1 AND l.LAT IS NOT NULL),
               (SELECT COUNT(DISTINCT COALESCE(CAST(l.NhanSuId AS VARCHAR(36)), CAST(l.DangKyId AS VARCHAR(36)))) FROM dbo.CL_CHAMNHANH_LOG l
                 WHERE l.DuAnId = @DuAnId AND l.Ngay = g.Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND l.CachCham <> 'HO' AND l.LAT IS NULL),
               b.Gio, b.GioOT, b.SL, b.Tien
        FROM @tqNgay g
        OUTER APPLY (SELECT SUM(v.TGian) AS Gio, SUM(v.OT_TGian) AS GioOT, SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) AS SL, SUM(v.ThanhTien) AS Tien
                     FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                     WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS DATE) = g.Ngay) b;
        SELECT (SELECT CONVERT(VARCHAR(7), @Dau, 23) AS Thang, CONVERT(VARCHAR(10), @Ngay, 23) AS NgayChon,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = @DuAnId AND k.TrangThai = 0) AS DangKyCho,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = @DuAnId AND k.TrangThai = 3) AS DangKyTraLai,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.TrangThai IN (0, 2)) AS ChoDuyetTong,
                       (SELECT MIN(CONVERT(VARCHAR(10), n.Ngay, 23)) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.TrangThai IN (0, 2)) AS ChoDuyetTuNgay,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'THIETBI' AND x.TrangThai = 1 AND x.DuAnId = @DuAnId) AS DienThoaiKhoa,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_THE x JOIN dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) nl ON nl.NhanSuId = x.NhanSuId WHERE x.Loai = 'CANHAN' AND x.TrangThai = 1) AS TheRieng,
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DuAnId) THEN 1 ELSE 0 END AS CoViTri,
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'DIEM' AND DuAnId = @DuAnId AND TrangThai = 1) THEN 1 ELSE 0 END AS CoMaChung,
                       (SELECT TOP 1 CONVERT(VARCHAR(10), x.HetHan, 23) FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'DIEM' AND x.DuAnId = @DuAnId AND x.TrangThai = 1 ORDER BY x.NgayCap DESC) AS MaChungHetHan,
                       JSON_QUERY(ISNULL((SELECT CONVERT(VARCHAR(10), Ngay, 23) AS Ngay, NhanLuc, CoMat, NuaNgay, Vang, Phep, GhiNhan,
                                                 CASE WHEN NhanLuc - GhiNhan - Vang - Phep > 0 THEN NhanLuc - GhiNhan - Vang - Phep ELSE 0 END AS ChuaCham,
                                                 ChoDuyet, TuChoi, XaCT, KhongGps, Gio, GioOT, SL, Tien
                                          FROM @tq ORDER BY Ngay DESC FOR JSON PATH), N'[]')) AS Ngay
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- danh sách người + trạng thái ngày (chấm hộ vào / ra) ---------- */
    /* ---------- 04/12: BẮT / BỎ CHỤP ẢNH khi chấm công cho từng người (quản lý có quyền chấm hộ) ---------- */
    IF @iLenh = 'anh-bat'
    BEGIN
        IF (@Q & 2) = 0 THROW 51312, N'Cần quyền chấm hộ / điểm danh của dự án này.', 1;
        -- 06/12: Xem = 1 → LỊCH SỬ bật / tắt chụp ảnh của dự án (ai, khi nào, cũ → mới, lý do; cả dự án + riêng từng người)
        IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Xem')), 0) = 1
        BEGIN
            SET @kq = (SELECT TOP 200 CASE WHEN b.NhanSuId IS NULL THEN N'Cả dự án' ELSE ISNULL(t.HoTen, N'(người)') END AS DoiTuong,
                              CAST(ISNULL(b.BatBuoc, 1) AS INT) AS BatBuoc, CAST(b.GiaTriCu AS INT) AS GiaTriCu, b.LyDo, CAST(b.TrangThai AS INT) AS ConHieuLuc,
                              dbo.fn_CL_CHAMNHANH_TenNguoi(b.NguoiDat) AS NguoiDat, CONVERT(VARCHAR(16), b.NgayDat, 120) AS NgayDat,
                              dbo.fn_CL_CHAMNHANH_TenNguoi(b.NguoiBo) AS NguoiBo, CONVERT(VARCHAR(16), b.NgayBo, 120) AS NgayBo
                       FROM dbo.CL_CHAMNHANH_BATANH b LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = b.NhanSuId
                       WHERE b.DuAnId = @DuAnId ORDER BY b.Id DESC FOR JSON PATH);
            SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
        END
        DECLARE @BatA BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Bat')), 1), @SoA INT = 0, @LyDoA NVARCHAR(300) = NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(@j, '$.LyDo'), 300))), N'');
        DECLARE @dsBatA TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, Cu BIT);
        IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.CaDuAn')), 0) = 1
        BEGIN   -- CẤU HÌNH CẢ DỰ ÁN (NhanSuId NULL). 06/12: chưa cấu hình = BẮT BUỘC; mỗi lần bật / tắt thêm 1 dòng (BatBuoc mới, GiaTriCu, NguoiDat, NgayDat, LyDo), dòng trước đóng (NguoiBo, NgayBo)
            IF @BatA = 0 AND @LyDoA IS NULL THROW 51341, N'Nhập lý do tắt bắt buộc chụp ảnh của dự án.', 1;
            DECLARE @CuDA BIT = ISNULL((SELECT TOP 1 ISNULL(BatBuoc, 1) FROM dbo.CL_CHAMNHANH_BATANH WHERE TrangThai = 1 AND NhanSuId IS NULL AND DuAnId = @DuAnId ORDER BY Id DESC), 1);
            UPDATE dbo.CL_CHAMNHANH_BATANH SET TrangThai = 0, NguoiBo = @u, NgayBo = GETDATE() WHERE TrangThai = 1 AND NhanSuId IS NULL AND DuAnId = @DuAnId;
            INSERT dbo.CL_CHAMNHANH_BATANH (NhanSuId, DuAnId, LyDo, NguoiDat, BatBuoc, GiaTriCu) VALUES (NULL, @DuAnId, @LyDoA, @u, @BatA, @CuDA);
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, IP, ThietBi)
            VALUES ('HO', 'OK', LEFT(N'Cấu hình dự án — chụp ảnh khi tự chấm: ' + CASE WHEN @CuDA = 1 THEN N'bắt buộc' ELSE N'không bắt buộc' END + N' → '
                    + CASE WHEN @BatA = 1 THEN N'BẮT BUỘC' ELSE N'KHÔNG bắt buộc (chỉ cần vị trí)' END + ISNULL(N'. Lý do: ' + @LyDoA, N''), 300), @DuAnId, @HomNay, @u, @iIP, @iThietBi);
            SELECT (SELECT 1 AS CaDuAn, @BatA AS Bat, @CuDA AS Cu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        INSERT @dsBatA (Id) SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@j, '$.NhanSuIds') WHERE TRY_CONVERT(UNIQUEIDENTIFIER, value) IS NOT NULL;
        UPDATE @dsBatA SET Cu = dbo.fn_CL_CHAMNHANH_BatAnh(Id, @DuAnId);   -- giá trị trước khi đổi (lịch sử)
        UPDATE b SET TrangThai = 0, NguoiBo = @u, NgayBo = GETDATE() FROM dbo.CL_CHAMNHANH_BATANH b JOIN @dsBatA x ON x.Id = b.NhanSuId WHERE b.TrangThai = 1 AND b.DuAnId = @DuAnId;
        IF @BatA = 1 INSERT dbo.CL_CHAMNHANH_BATANH (NhanSuId, DuAnId, LyDo, NguoiDat, BatBuoc, GiaTriCu) SELECT Id, @DuAnId, @LyDoA, @u, 1, Cu FROM @dsBatA;
        SET @SoA = (SELECT COUNT(*) FROM @dsBatA);
        INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, IP, ThietBi)
        VALUES ('HO', 'OK', LEFT(CASE WHEN @BatA = 1 THEN N'Yêu cầu chụp ảnh khi chấm công: ' ELSE N'Bỏ yêu cầu chụp ảnh riêng: ' END + CAST(@SoA AS NVARCHAR(10)) + N' người' + ISNULL(N'. Lý do: ' + @LyDoA, N''), 300), @DuAnId, @HomNay, @u, @iIP, @iThietBi);
        SELECT (SELECT @SoA AS SoNguoi, @BatA AS Bat FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END
    IF @iLenh = 'ds'
    BEGIN
        SET @kq = (
            SELECT CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, nl.VaiTro, nl.Khoi, RIGHT(NULLIF(LTRIM(RTRIM(t.CCCD)), N''), 4) AS CCCD4,
                   CASE WHEN @u NOT LIKE N'ns:%' THEN dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) END AS SDT,   -- 06/12: SĐT đầy đủ cho nút «Zalo» (chỉ tài khoản quản lý, không trả cho trang QR công khai)
                   CONVERT(VARCHAR(5), dl.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), dl.GioRa, 108) AS GioRa,
                   lg.CachCham, dbo.fn_CL_CHAMNHANH_TenNguoi(lg.NguoiCham) + ISNULL(N' · ' + dbo.fn_CL_CHAMNHANH_UQ_NguoiCham(lg.NguoiCham, lg.DuAnId, lg.ThoiGian), N'') AS NguoiCham, lg.NgoaiPhamVi, lg.KhoangCachM,
                   CASE WHEN th.Id IS NULL THEN 0 ELSE 1 END AS CoThe, CONVERT(VARCHAR(10), th.NgayCap, 23) AS NgayCapThe, dbo.fn_CL_CHAMNHANH_BatAnh(t.Id, @DuAnId) AS BatAnh
            FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Ngay) nl
            JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
            OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG c
                         WHERE ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.Ngay AS DATE) = @Ngay
                           AND (c.NhanSuId = t.Id OR (c.NhanSuId IS NULL AND NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NOT NULL AND c.CCCD = LTRIM(RTRIM(t.CCCD))))
                         ORDER BY CASE WHEN c.NhanSuId = t.Id THEN 0 ELSE 1 END, c.NgayTao) dl
            OUTER APPLY (SELECT TOP 1 l.CachCham, l.NguoiCham, l.NgoaiPhamVi, l.KhoangCachM, l.DuAnId, l.ThoiGian FROM dbo.CL_CHAMNHANH_LOG l
                         WHERE l.NhanSuId = t.Id AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL ORDER BY l.Id DESC) lg
            OUTER APPLY (SELECT TOP 1 x.Id, x.NgayCap FROM dbo.CL_CHAMNHANH_THE x WHERE x.NhanSuId = t.Id AND x.TrangThai = 1 AND x.Loai = 'CANHAN' ORDER BY x.NgayCap DESC) th
            ORDER BY t.HoTen
            FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    /* ---------- chấm hộ vào / ra: nhiều người, 1 lần chạm ---------- */
    IF @iLenh = 'cham'
    BEGIN
        DECLARE @LoaiH VARCHAR(5) = UPPER(ISNULL(JSON_VALUE(@j, '$.Loai'), 'TU'));
        IF @Ngay > @HomNay THROW 51313, N'Không chấm trước cho ngày sau.', 1;
        IF @Ngay < DATEADD(DAY, -31, @HomNay) THROW 51314, N'Chỉ chấm hộ trong vòng 31 ngày.', 1;
        DECLARE @VLat FLOAT, @VLon FLOAT, @BK INT;
        SELECT TOP 1 @VLat = LAT, @VLon = LON, @BK = ISNULL(BanKinhM, 300) FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DuAnId;
        DECLARE @KcH INT = dbo.fn_CL_CHAMNHANH_KhoangCach(@VLat, @VLon, @Lat, @Lon);
        DECLARE @NpvH BIT = CASE WHEN @KcH > @BK THEN 1 ELSE 0 END;
        -- ẢNH TẠI CHỖ khi tổ trưởng chấm hộ hôm nay (người / nhóm đứng tại nơi làm việc, có in giờ + toạ độ) — gắn vào lượt chấm của từng người
        DECLARE @b64H VARCHAR(MAX) = (SELECT Anh FROM OPENJSON(@j) WITH (Anh VARCHAR(MAX) '$.Anh'));
        DECLARE @AnhH VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@b64H"))', 'VARBINARY(MAX)');
        IF DATALENGTH(@AnhH) > 1500000 THROW 51337, N'Ảnh quá lớn.', 1;
        IF DATALENGTH(@AnhH) < 3000 SET @AnhH = NULL;
        -- 04/12: chấm hộ KHÔNG bắt chụp ảnh (chỉ cần toạ độ vị trí); ảnh gửi kèm (nếu có) vẫn lưu theo lượt
        DECLARE @CoAnhH BIT = CASE WHEN @AnhH IS NULL THEN 0 ELSE 1 END, @LogH BIGINT;
        DECLARE @kqH TABLE (NhanSuId UNIQUEIDENTIFIER, Ok BIT, ThongBao NVARCHAR(300), Loai VARCHAR(5), Gio VARCHAR(5));
        DECLARE @ns UNIQUEIDENTIFIER, @k1 VARCHAR(10), @l1 NVARCHAR(300), @lo1 VARCHAR(5), @g1 DATETIME;
        DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
            SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@j, '$.NhanSuIds') WHERE TRY_CONVERT(UNIQUEIDENTIFIER, value) IS NOT NULL;
        OPEN cur; FETCH NEXT FROM cur INTO @ns;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Ngay) WHERE NhanSuId = @ns)
                INSERT @kqH VALUES (@ns, 0, N'Không thuộc nhân lực dự án ngày này.', NULL, NULL);
            ELSE
            BEGIN
                BEGIN TRAN;
                SET @LogH = NULL;
                EXEC dbo.sp_CL_CHAMNHANH_Ghi @ns, @DuAnId, @Ngay, @CaId, @LoaiH, 'HO', @u, NULL, @Lat, @Lon, @DoCX, @KcH, @NpvH, @iIP, @iThietBi, @k1 OUTPUT, @l1 OUTPUT, @lo1 OUTPUT, @g1 OUTPUT,
                     @CoAnh = @CoAnhH, @oLogId = @LogH OUTPUT;
                IF @k1 = 'OK' AND @AnhH IS NOT NULL AND @LogH IS NOT NULL INSERT dbo.CL_CHAMNHANH_ANH (Loai, NhanSuId, LogId, Data) VALUES ('CHAM', @ns, @LogH, @AnhH);
                COMMIT;
                INSERT @kqH VALUES (@ns, CASE WHEN @k1 = 'OK' THEN 1 ELSE 0 END, @l1, @lo1, CONVERT(VARCHAR(5), @g1, 108));
            END
            FETCH NEXT FROM cur INTO @ns;
        END
        CLOSE cur; DEALLOCATE cur;
        EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @DuAnId, @Ngay, @u;   -- chi phí thời gian thực → Ghi nhận chi phí thực tế dự án
        SELECT (SELECT (SELECT CAST(NhanSuId AS VARCHAR(36)) AS NhanSuId, Ok, ThongBao, Loai, Gio FROM @kqH FOR JSON PATH) AS KetQua,
                       (SELECT COUNT(*) FROM @kqH WHERE Ok = 1) AS SoOk, (SELECT COUNT(*) FROM @kqH WHERE Ok = 0) AS SoLoi,
                       @KcH AS KhoangCachM, @NpvH AS NgoaiPhamVi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- ĐIỂM DANH NHANH: mặc định cả tổ có mặt, chỉ chạm người vắng / nghỉ ---------- */
    /* BANG-THANG-DD-1012 — 10/12/2026 (chủ dự án): BẢNG THÁNG điểm danh người lao động × ngày; gọi 'dd-ds' kèm "Thang":"yyyy-MM" (chỉ đọc) */
    IF @iLenh = 'dd-ds' AND JSON_VALUE(@j, '$.Thang') IS NOT NULL
    BEGIN
        DECLARE @btT DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Thang') + '-01');
        IF @btT IS NULL THROW 51992, N'Tháng không hợp lệ.', 1;
        DECLARE @btC DATE = EOMONTH(@btT);
        DECLARE @btM DATE = CASE WHEN @btC > @HomNay THEN @HomNay ELSE @btC END;
        IF @btM < @btT SET @btM = @btT;
        DECLARE @btNg TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, ToId VARCHAR(36), Khoi VARCHAR(20));
        INSERT @btNg SELECT NhanSuId, ToId, Khoi FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @btM);
        INSERT @btNg (NhanSuId) SELECT DISTINCT d.NhanSuId FROM dbo.CL_CHAMNHANH_DIEMDANH d
            WHERE d.DuAnId = @DuAnId AND d.Ngay BETWEEN @btT AND @btC AND NOT EXISTS (SELECT 1 FROM @btNg x WHERE x.NhanSuId = d.NhanSuId);
        DECLARE @btG TABLE (NhanSuId UNIQUEIDENTIFIER, Ngay DATE, Gio FLOAT, PRIMARY KEY (NhanSuId, Ngay));
        INSERT @btG SELECT c.NhanSuId, CAST(c.NgayChamCong AS DATE), SUM(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0))
            FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
            WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NhanSuId IS NOT NULL
              AND c.NgayChamCong >= @btT AND c.NgayChamCong < DATEADD(DAY, 1, CAST(@btC AS DATETIME))
            GROUP BY c.NhanSuId, CAST(c.NgayChamCong AS DATE);
        INSERT @btNg (NhanSuId) SELECT DISTINCT g.NhanSuId FROM @btG g WHERE NOT EXISTS (SELECT 1 FROM @btNg x WHERE x.NhanSuId = g.NhanSuId);
        DECLARE @btO TABLE (NhanSuId UNIQUEIDENTIFIER, Ngay DATE, PRIMARY KEY (NhanSuId, Ngay));
        INSERT @btO SELECT NhanSuId, Ngay FROM dbo.CL_CHAMNHANH_DIEMDANH WHERE DuAnId = @DuAnId AND Ngay BETWEEN @btT AND @btC
        UNION SELECT NhanSuId, Ngay FROM @btG
        UNION SELECT n.NhanSuId, n.Ngay FROM dbo.CL_CHAMNHANH_NGAY n JOIN @btNg x ON x.NhanSuId = n.NhanSuId WHERE n.DuAnId = @DuAnId AND n.DangKyId IS NULL AND n.Ngay BETWEEN @btT AND @btC
        UNION SELECT c.NhanSuId, CAST(c.Ngay AS DATE) FROM dbo.CHINHLY_DULIEUCHAMCONG c JOIN @btNg x ON x.NhanSuId = c.NhanSuId
              WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.Ngay >= @btT AND c.Ngay < DATEADD(DAY, 1, CAST(@btC AS DATETIME)) AND c.GioVao IS NOT NULL;
        SELECT (SELECT CONVERT(VARCHAR(7), @btT, 23) AS Thang, DAY(@btC) AS SoNgay, CONVERT(VARCHAR(10), @HomNay, 23) AS HomNay, dbo.fn_CL_BM12_DaChot(@DuAnId, @btT) AS DaChot /* BANG-THANG-CHOT-1012 */,
                       JSON_QUERY(ISNULL((SELECT CAST(t.Id AS VARCHAR(36)) AS Id, t.HoTen, ISNULL(pb.TenGoi, N'Chưa phân tổ') AS TenTo, x.Khoi, CONVERT(VARCHAR(10), nv.NgayVao, 23) AS Vao /* BANG-THANG-NGAYVAO-1012 */, CONVERT(VARCHAR(10), nr.NgayRa, 23) AS Ra /* BANG-THANG-NGAYRA-1012 */
                                          FROM @btNg x JOIN dbo.THONGTINNHANSU t ON t.Id = x.NhanSuId
                                          LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = TRY_CONVERT(UNIQUEIDENTIFIER, x.ToId)
                                          OUTER APPLY (SELECT MIN(a.v) AS NgayVao FROM (VALUES
                                              ((SELECT MIN(h.TuNgay) FROM dbo.HR_NHANSU_DUAN h WHERE h.DuAnId = @DuAnId AND h.NhanSuId = x.NhanSuId AND ISNULL(h.IsDeleted, 0) = 0)),
                                              ((SELECT MIN(CAST(c.NgayChamCong AS DATE)) FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = @DuAnId AND c.NhanSuId = x.NhanSuId AND ISNULL(c.IsDeleted, 0) = 0)),
                                              ((SELECT MIN(dd.Ngay) FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.DuAnId = @DuAnId AND dd.NhanSuId = x.NhanSuId)),
                                              ((SELECT MIN(n.Ngay) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = x.NhanSuId)),
                                              ((SELECT MIN(CAST(s.NgayTao AS DATE)) FROM dbo.NHANSUCHINHLY s WHERE s.DuAnId = @DuAnId AND s.NhanSuId = x.NhanSuId AND ISNULL(s.IsDeleted, 0) = 0))
                                          ) a(v)) nv
                                          OUTER APPLY (SELECT CASE WHEN h.SoDong > 0 AND h.SoDong = h.CoDen THEN h.DenMax
                                                                   WHEN lc.Cuoi < DATEADD(DAY, -7, @HomNay) THEN DATEADD(DAY, 7, lc.Cuoi) END AS NgayRa
                                                       FROM (SELECT COUNT(*) AS SoDong, COUNT(hd.DenNgay) AS CoDen, MAX(hd.DenNgay) AS DenMax FROM dbo.HR_NHANSU_DUAN hd
                                                             WHERE hd.DuAnId = @DuAnId AND hd.NhanSuId = x.NhanSuId AND ISNULL(hd.IsDeleted, 0) = 0) h
                                                       CROSS APPLY (SELECT MAX(b.v) AS Cuoi FROM (VALUES
                                                           ((SELECT MAX(CAST(c.NgayChamCong AS DATE)) FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                                                             WHERE c.DuAnId = @DuAnId AND c.NhanSuId = x.NhanSuId AND ISNULL(c.IsDeleted, 0) = 0 AND (ISNULL(v.TGian, 0) > 0 OR ISNULL(v.OT_TGian, 0) > 0))),
                                                           ((SELECT MAX(dd.Ngay) FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.DuAnId = @DuAnId AND dd.NhanSuId = x.NhanSuId AND dd.TrangThai IN ('CM', 'NN'))),
                                                           ((SELECT MAX(n.Ngay) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = x.NhanSuId))
                                                       ) b(v)) lc) nr
                                          ORDER BY pb.TenGoi, t.HoTen FOR JSON PATH), N'[]')) AS Ng,
                       JSON_QUERY(ISNULL((SELECT CAST(o.NhanSuId AS VARCHAR(36)) AS Id, DAY(o.Ngay) AS N, RTRIM(dd.TrangThai) AS TT, CAST(ISNULL(dd.DiMuon, 0) AS INT) AS Muon, dd.GioOT AS OT,
                                                 g.Gio, dbo.fn_CL_CHAMNHANH_TenNguoi(dd.NguoiCham) AS NguoiCham, CONVERT(VARCHAR(16), dd.NgayCham, 120) AS LucCham,
                                                 ng.TrangThai AS TuCham, CONVERT(VARCHAR(5), dl.GioVao, 108) AS Vao, CONVERT(VARCHAR(5), dl.GioRa, 108) AS Ra
                                          FROM @btO o
                                          LEFT JOIN dbo.CL_CHAMNHANH_DIEMDANH dd ON dd.DuAnId = @DuAnId AND dd.Ngay = o.Ngay AND dd.NhanSuId = o.NhanSuId
                                          LEFT JOIN @btG g ON g.NhanSuId = o.NhanSuId AND g.Ngay = o.Ngay
                                          OUTER APPLY (SELECT TOP 1 n.TrangThai FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = o.NhanSuId AND n.Ngay = o.Ngay AND n.DangKyId IS NULL) ng
                                          OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG c WHERE c.NhanSuId = o.NhanSuId AND CAST(c.Ngay AS DATE) = o.Ngay AND ISNULL(c.IsDeleted, 0) = 0) dl
                                          FOR JSON PATH), N'[]')) AS O
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @iLenh = 'dd-ds'
    BEGIN
        SET @kq = (
            SELECT CAST(t.Id AS VARCHAR(36)) AS Id, t.HoTen, nl.VaiTro, nl.Khoi, nl.ToId, pb.TenGoi AS TenTo,
                   CASE WHEN @u NOT LIKE N'ns:%' THEN dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) END AS SDT,   -- 06/12: SĐT đầy đủ cho nút «Zalo» (chỉ tài khoản quản lý, không trả cho trang QR công khai)
                   RTRIM(dd.TrangThai) AS TT, dd.SoGio, CAST(ISNULL(dd.DiMuon, 0) AS INT) AS Muon, dd.GioOT AS OT, dbo.fn_CL_CHAMNHANH_TenNguoi(dd.NguoiCham) + ISNULL(N' · ' + dbo.fn_CL_CHAMNHANH_UQ_NguoiCham(dd.NguoiCham, dd.DuAnId, dd.NgayCham), N'') AS NguoiCham, CONVERT(VARCHAR(5), dd.NgayCham, 108) AS LucCham,
                   CONVERT(VARCHAR(5), dl.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), dl.GioRa, 108) AS GioRa, ng.TrangThai AS TuCham,
                   dc.CcVao, dc.CcRa, dc.CcHienTruong, dc.TaiNha
            FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Ngay) nl
            JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
            LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = TRY_CONVERT(UNIQUEIDENTIFIER, nl.ToId)
            LEFT JOIN dbo.CL_CHAMNHANH_DIEMDANH dd ON dd.DuAnId = @DuAnId AND dd.Ngay = @Ngay AND dd.NhanSuId = t.Id
            LEFT JOIN dbo.CL_CHAMNHANH_NGAY ng ON ng.DuAnId = @DuAnId AND ng.Ngay = @Ngay AND ng.NhanSuId = t.Id AND ng.DangKyId IS NULL
            OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG c WHERE c.NhanSuId = t.Id AND CAST(c.Ngay AS DATE) = @Ngay AND ISNULL(c.IsDeleted, 0) = 0) dl
            OUTER APPLY dbo.fn_CL_CHAMNHANH_DoiChieu(t.Id, @DuAnId, @Ngay) dc
            ORDER BY pb.TenGoi, t.HoTen FOR JSON PATH);
        SELECT (SELECT JSON_QUERY(ISNULL(@kq, N'[]')) AS Ds,
                       (SELECT TOP 1 CASE WHEN DATEDIFF(MINUTE, ThoiGianBatDau, ThoiGianKetThuc) / 60.0 - 1 > 8 THEN 8 ELSE DATEDIFF(MINUTE, ThoiGianBatDau, ThoiGianKetThuc) / 60.0 - 1 END
                        FROM dbo.DM_CALAMVIEC WHERE Id = @CaId) AS SoGioCa,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DIEMDANH WHERE DuAnId = @DuAnId AND Ngay = @Ngay) AS DaLuu
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    /* 07/12 đợt 2 — ẢNH TẬP THỂ khi điểm danh (chủ dự án bỏ nhận diện khuôn mặt): ảnh đã ĐÓNG DẤU giờ máy chủ + GPS + dự án trên máy,
       lưu làm MINH CHỨNG của ngày (không nhận diện ai). Một dòng nhật ký 'HO' + CL_CHAMNHANH_ANH Loai 'TAPTHE' → xem ở tab Nhật ký (anh-log). */
    IF @iLenh = 'dd-anh'
    BEGIN
        IF @Ngay > @HomNay THROW 51313, N'Không chấm trước cho ngày sau.', 1;
        IF @Ngay < DATEADD(DAY, -31, @HomNay) THROW 51314, N'Chỉ điểm danh trong vòng 31 ngày.', 1;
        DECLARE @ttB64 VARCHAR(MAX), @ttSo INT = TRY_CONVERT(INT, JSON_VALUE(@j, '$.SoNguoi'));
        SELECT @ttB64 = Anh FROM OPENJSON(@j) WITH (Anh VARCHAR(MAX) '$.Anh');
        DECLARE @ttAnh VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@ttB64"))', 'VARBINARY(MAX)');
        IF @ttAnh IS NULL OR DATALENGTH(@ttAnh) < 3000 THROW 51476, N'Ảnh tập thể không hợp lệ — chụp lại.', 1;
        IF DATALENGTH(@ttAnh) > 3000000 THROW 51477, N'Ảnh quá lớn (tối đa 3 MB).', 1;
        DECLARE @ttLat FLOAT = TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.Lat')), @ttLon FLOAT = TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.Lon')), @ttDcx INT = TRY_CONVERT(INT, JSON_VALUE(@j, '$.DoChinhXac'));
        DECLARE @ttKc FLOAT = dbo.fn_CL_CHAMNHANH_KhoangCach((SELECT TOP 1 LAT FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DuAnId), (SELECT TOP 1 LON FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DuAnId), @ttLat, @ttLon);
        DECLARE @ttLog TABLE (Id BIGINT);
        BEGIN TRAN;
        INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, LAT, LON, DoChinhXacM, KhoangCachM, IP, ThietBi, CoAnh)
        OUTPUT inserted.Id INTO @ttLog
        VALUES ('HO', 'OK', N'Ảnh tập thể điểm danh (minh chứng)' + ISNULL(N' · ' + CONVERT(NVARCHAR(10), @ttSo) + N' người', N''), @DuAnId, @Ngay, @u, @ttLat, @ttLon, @ttDcx, @ttKc, @iIP, @iThietBi, 1);
        INSERT dbo.CL_CHAMNHANH_ANH (Loai, Data, LogId) SELECT 'TAPTHE', @ttAnh, Id FROM @ttLog;
        COMMIT;
        SELECT (SELECT (SELECT TOP 1 Id FROM @ttLog) AS LogId, CONVERT(VARCHAR(19), GETDATE(), 120) AS Luc, @ttKc AS KhoangCachM FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @iLenh = 'dd-luu'
    BEGIN
        -- 07/12 đợt 3 OFFLINE: thao tác gửi lại từ hàng đợi trên máy (cùng KhoaCl) đã ghi rồi → bỏ qua, không ghi trùng
        DECLARE @KhoaDd UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.KhoaCl'));
        IF @KhoaDd IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_KHOACL WHERE Khoa = @KhoaDd)
        BEGIN SELECT (SELECT 1 AS DaGhi, 1 AS Trung FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN; END
        IF @Ngay > @HomNay THROW 51313, N'Không chấm trước cho ngày sau.', 1;
        /* DD-XOA-1012: bỏ giới hạn 31 ngày — chặn bằng sổ chốt / duyệt cuối */
        IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT WHERE DuAnId = @DuAnId AND Thang = DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1) AND TrangThai = 1)   /* DD-DUYETCUOI-1012 */
            THROW 51390, N'Tháng này của dự án đã DUYỆT CUỐI (đã ra chi phí) — muốn sửa điểm danh / công phải hủy duyệt cuối trước.', 1;
        DECLARE @GioCa FLOAT = (SELECT TOP 1 CASE WHEN DATEDIFF(MINUTE, ThoiGianBatDau, ThoiGianKetThuc) / 60.0 - 1 > 8 THEN 8 ELSE DATEDIFF(MINUTE, ThoiGianBatDau, ThoiGianKetThuc) / 60.0 - 1 END FROM dbo.DM_CALAMVIEC WHERE Id = @CaId);
        SET @GioCa = ISNULL(NULLIF(@GioCa, 0), 8);
        -- 07/12 đợt 1: «Muộn» (TT 'M' = có mặt đủ giờ ca + đánh dấu đi muộn) và giờ tăng ca theo người (OT 0–8 giờ, chỉ khi có mặt / ½ ngày)
        DECLARE @dd TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, TT CHAR(2), SoGio FLOAT, Cu CHAR(2) NULL, Muon BIT, OT FLOAT, CuMuon BIT, CuOT FLOAT);
        INSERT @dd (NhanSuId, TT, SoGio, Muon, OT)
        SELECT x.Id, CASE WHEN x.TT = 'M' THEN 'CM' ELSE x.TT END, CASE WHEN x.TT IN ('CM', 'M') THEN @GioCa WHEN x.TT = 'NN' THEN @GioCa / 2 ELSE 0 END,
               CASE WHEN x.TT = 'M' OR (x.TT IN ('CM', 'NN') AND ISNULL(x.Muon, 0) = 1) THEN 1 ELSE 0 END,
               CASE WHEN x.TT IN ('CM', 'M', 'NN') AND x.OT > 0 THEN CASE WHEN x.OT > 8 THEN 8 ELSE ROUND(x.OT * 4, 0) / 4 END ELSE 0 END
        FROM (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, Id) AS Id, MAX(UPPER(RTRIM(LEFT(TT, 2)))) AS TT, MAX(CAST(ISNULL(Muon, 0) AS INT)) AS Muon, MAX(ISNULL(OT, 0)) AS OT
              FROM OPENJSON(@j, '$.Ds') WITH (Id NVARCHAR(50), TT NVARCHAR(5), Muon BIT, OT FLOAT) GROUP BY TRY_CONVERT(UNIQUEIDENTIFIER, Id)) x
        WHERE (x.Id IN (SELECT NhanSuId FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Ngay))
               OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DIEMDANH e WHERE e.DuAnId = @DuAnId AND e.Ngay = @Ngay AND e.NhanSuId = x.Id)
               OR EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY e WHERE e.DuAnId = @DuAnId AND e.NhanSuId = x.Id AND ISNULL(e.IsDeleted, 0) = 0
                            AND e.NgayChamCong >= @Ngay AND e.NgayChamCong < DATEADD(DAY, 1, CAST(@Ngay AS DATETIME))))
          AND x.TT IN ('CM', 'NN', 'V', 'P', 'M', 'X');   /* DD-XOA-1012 */
        IF NOT EXISTS (SELECT 1 FROM @dd) THROW 51360, N'Danh sách điểm danh trống.', 1;
        IF dbo.fn_CL_BM12_DaChot(@DuAnId, @Ngay) = 1 BEGIN DECLARE @mChotDd NVARCHAR(400) = N'Sổ chấm công dự án tháng ' + CONVERT(VARCHAR(7), @Ngay, 23) + N' đã CHỐT (đã chi) — không ghi / duyệt / sửa công được. Người có quyền mở khoá sổ trước nếu cần điều chỉnh.'; THROW 51204, @mChotDd, 1; END   -- 07/12
        UPDATE d SET Cu = o.TrangThai, CuMuon = ISNULL(o.DiMuon, 0), CuOT = ISNULL(o.GioOT, 0) FROM @dd d JOIN dbo.CL_CHAMNHANH_DIEMDANH o ON o.DuAnId = @DuAnId AND o.Ngay = @Ngay AND o.NhanSuId = d.NhanSuId;
        -- 07/12 đợt 3 OFFLINE: bản trên máy soạn lúc TaiLuc (giờ máy, đổi sang giờ máy chủ theo GuiLuc) — người khác đã sửa khác sau đó thì bản máy chủ thắng, báo lại
        DECLARE @TaiDd DATETIME = TRY_CONVERT(DATETIME, LEFT(JSON_VALUE(@j, '$.TaiLuc'), 19), 126), @GuiDd DATETIME = TRY_CONVERT(DATETIME, LEFT(JSON_VALUE(@j, '$.GuiLuc'), 19), 126);
        IF @TaiDd IS NOT NULL AND ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.GhiDe')), 0) = 0
        BEGIN
            SET @TaiDd = DATEADD(SECOND, -ABS(DATEDIFF(SECOND, @TaiDd, ISNULL(@GuiDd, @TaiDd))) - 2, GETDATE());
            DECLARE @xdDd NVARCHAR(1500);
            SELECT @xdDd = STRING_AGG(x.Ten, N'; ') FROM (SELECT TOP 12 ISNULL(t.HoTen, N'?') + N' (' + CASE RTRIM(o.TrangThai) WHEN 'CM' THEN N'có mặt' WHEN 'NN' THEN N'½ ngày' WHEN 'V' THEN N'vắng' WHEN 'P' THEN N'phép' ELSE RTRIM(o.TrangThai) END
                                                  + CASE WHEN ISNULL(o.GioOT, 0) > 0 THEN N' +' + REPLACE(CONVERT(VARCHAR(10), o.GioOT), '.', ',') + N'h' ELSE N'' END + N' · ' + ISNULL(o.NguoiCham, N'?') + N' ' + CONVERT(VARCHAR(5), o.NgayCham, 108) + N')' AS Ten
                FROM @dd d JOIN dbo.CL_CHAMNHANH_DIEMDANH o ON o.DuAnId = @DuAnId AND o.Ngay = @Ngay AND o.NhanSuId = d.NhanSuId LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = d.NhanSuId
                WHERE o.NgayCham > @TaiDd AND ISNULL(o.NguoiCham, N'') <> @u AND (o.TrangThai <> d.TT OR ISNULL(o.GioOT, 0) <> d.OT OR ISNULL(o.DiMuon, 0) <> d.Muon)) x;
            IF @xdDd IS NOT NULL
            BEGIN
                DECLARE @mDd NVARCHAR(2000) = N'[XUNG_DOT] Trong lúc bạn mất mạng, người khác đã điểm danh khác: ' + @xdDd + N'. Bản trên máy chủ được giữ.';
                THROW 51480, @mDd, 1;
            END
        END
        DECLARE @nsD UNIQUEIDENTIFIER, @ttD CHAR(2), @sgD FLOAT, @cuD CHAR(2), @cvD UNIQUEIDENTIFIER, @SoGhi INT = 0;
        BEGIN TRAN;
        /* DD-XOA-1012: TT 'X' = xoá điểm danh (giờ công ngày đó về 0, giữ sản lượng; lưu vết trạng thái cũ vào CL_CHAMNHANH_LOG) */
        DECLARE @xoaDd TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, Cu CHAR(2) NULL, CuMuon BIT NULL, CuOT FLOAT NULL);
        INSERT @xoaDd SELECT NhanSuId, Cu, CuMuon, CuOT FROM @dd WHERE TT = 'X';
        DELETE @dd WHERE TT = 'X';
        IF EXISTS (SELECT 1 FROM @xoaDd)
        BEGIN
            IF @u LIKE N'ns:%' THROW 51361, N'Người quản lý chấm công không có tài khoản không xoá được điểm danh.', 1;
            DECLARE @nsX UNIQUEIDENTIFIER, @cvX UNIQUEIDENTIFIER;
            DECLARE cx CURSOR LOCAL FAST_FORWARD FOR SELECT NhanSuId FROM @xoaDd;
            OPEN cx; FETCH NEXT FROM cx INTO @nsX;
            WHILE @@FETCH_STATUS = 0
            BEGIN
                DECLARE cvx CURSOR LOCAL FAST_FORWARD FOR
                    SELECT DISTINCT v.CongViecId FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                    WHERE c.NhanSuId = @nsX AND c.DuAnId = @DuAnId AND CAST(c.NgayChamCong AS DATE) = @Ngay AND ISNULL(c.IsDeleted, 0) = 0 AND (ISNULL(v.TGian, 0) > 0 OR ISNULL(v.OT_TGian, 0) > 0);
                OPEN cvx; FETCH NEXT FROM cvx INTO @cvX;
                WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_CHAMNHANH_GhiCong @nsX, @DuAnId, @Ngay, @cvX, 0, 0, NULL, NULL, NULL, @u; FETCH NEXT FROM cvx INTO @cvX; END
                CLOSE cvx; DEALLOCATE cvx;
                SET @SoGhi = @SoGhi + 1;
                FETCH NEXT FROM cx INTO @nsX;
            END
            CLOSE cx; DEALLOCATE cx;
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, LAT, LON, DoChinhXacM, IP, ThietBi)
            SELECT 'HO', 'OK', LEFT(N'Xoá điểm danh: ' + STRING_AGG(CAST(ISNULL(t.HoTen, N'?') + N' (cũ: ' + ISNULL(CASE RTRIM(x.Cu) WHEN 'CM' THEN CASE WHEN x.CuMuon = 1 THEN N'có mặt, đi muộn' ELSE N'có mặt' END WHEN 'NN' THEN N'½ ngày' WHEN 'V' THEN N'vắng' WHEN 'P' THEN N'phép' ELSE RTRIM(x.Cu) END, N'chưa điểm danh')
                       + CASE WHEN ISNULL(x.CuOT, 0) > 0 THEN N' +' + REPLACE(CONVERT(VARCHAR(10), x.CuOT), '.', ',') + N'h' ELSE N'' END + N')' AS NVARCHAR(MAX)), N'; '), 300),
                   @DuAnId, @Ngay, @u, @Lat, @Lon, @DoCX, @iIP, @iThietBi
            FROM @xoaDd x LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = x.NhanSuId;
            DELETE o FROM dbo.CL_CHAMNHANH_DIEMDANH o JOIN @xoaDd x ON x.NhanSuId = o.NhanSuId WHERE o.DuAnId = @DuAnId AND o.Ngay = @Ngay;
        END
        MERGE dbo.CL_CHAMNHANH_DIEMDANH AS o USING @dd AS s ON o.DuAnId = @DuAnId AND o.Ngay = @Ngay AND o.NhanSuId = s.NhanSuId
        WHEN MATCHED AND (o.TrangThai <> s.TT OR ISNULL(o.DiMuon, 0) <> s.Muon OR ISNULL(o.GioOT, 0) <> s.OT) THEN UPDATE SET TrangThai = s.TT, SoGio = s.SoGio, DiMuon = s.Muon, GioOT = s.OT, NguoiCham = @u, NgayCham = GETDATE()
        WHEN NOT MATCHED THEN INSERT (DuAnId, Ngay, NhanSuId, TrangThai, SoGio, DiMuon, GioOT, NguoiCham) VALUES (@DuAnId, @Ngay, s.NhanSuId, s.TT, s.SoGio, s.Muon, s.OT, @u);
        -- ghi giờ công vào bảng công: người mới điểm danh / đổi trạng thái (không đụng người giữ nguyên để khỏi đè số đã sửa tay)
        DECLARE cd CURSOR LOCAL FAST_FORWARD FOR SELECT NhanSuId, TT, SoGio, Cu FROM @dd WHERE Cu IS NULL OR Cu <> TT;
        OPEN cd; FETCH NEXT FROM cd INTO @nsD, @ttD, @sgD, @cuD;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @cvD = (SELECT TOP 1 CongViecId FROM dbo.fn_CL_CHAMNHANH_CongViec(@nsD, @DuAnId, @Ngay) ORDER BY DaGan DESC, NgayApDung DESC, Ma);
            IF @u LIKE N'ns:%'
            BEGIN   -- điểm danh bởi người quản lý KHÔNG tài khoản: chỉ là xác nhận cấp 1 → ngày công chờ người có tài khoản duyệt (chưa vào bảng công)
                DECLARE @ngP UNIQUEIDENTIFIER = (SELECT Id FROM dbo.CL_CHAMNHANH_NGAY WHERE DuAnId = @DuAnId AND Ngay = @Ngay AND NhanSuId = @nsD AND DangKyId IS NULL);
                IF @ngP IS NULL
                BEGIN
                    SET @ngP = NEWID();
                    INSERT dbo.CL_CHAMNHANH_NGAY (Id, DuAnId, NhanSuId, Ngay, TrangThai, Nguon, NguoiKiemTra, NgayKiemTra, CanhBao)
                    VALUES (@ngP, @DuAnId, @nsD, @Ngay, 0, 'DIEMDANH', @u, GETDATE(), N'điểm danh bởi người quản lý quét mã — chờ duyệt');
                END
                ELSE UPDATE dbo.CL_CHAMNHANH_NGAY SET NguoiKiemTra = @u, NgayKiemTra = GETDATE(), TrangThai = CASE WHEN TrangThai IN (1, 9) THEN TrangThai ELSE 0 END WHERE Id = @ngP;
                IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY WHERE Id = @ngP AND TrangThai = 1)
                BEGIN
                    DELETE dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @ngP AND TuDong = 1;
                    IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @ngP AND ISNULL(TGian, 0) > 0)
                        INSERT dbo.CL_CHAMNHANH_TUKHAI (NgayId, CongViecId, TGian, TuDong, GhiChu) VALUES (@ngP, @cvD, @sgD, 1, N'Điểm danh: ' + RTRIM(@ttD));
                END
                SET @SoGhi = @SoGhi + 1;
                FETCH NEXT FROM cd INTO @nsD, @ttD, @sgD, @cuD;
                CONTINUE;
            END
            -- có mặt / nửa ngày: chỉ ghi giờ ca khi trong ngày CHƯA có giờ nào (giờ đã chấm vào–ra / đã duyệt tự khai thì giữ nguyên, không cộng chồng)
            IF @ttD IN ('CM', 'NN')
            BEGIN
                IF NOT EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                               WHERE c.NhanSuId = @nsD AND c.DuAnId = @DuAnId AND CAST(c.NgayChamCong AS DATE) = @Ngay AND ISNULL(c.IsDeleted, 0) = 0
                                 AND ISNULL(v.TGian, 0) > 0 AND NOT (ISNULL(@cuD, '') IN ('CM', 'NN') AND v.CongViecId = @cvD))
                    EXEC dbo.sp_CL_CHAMNHANH_GhiCong @nsD, @DuAnId, @Ngay, @cvD, @sgD, NULL, NULL, NULL, NULL, @u;
            END
            ELSE
            BEGIN   -- vắng / nghỉ: mọi dòng việc trong ngày về 0 giờ, giữ sản lượng đã khai
                DECLARE @cvV UNIQUEIDENTIFIER;
                DECLARE cv0 CURSOR LOCAL FAST_FORWARD FOR
                    SELECT DISTINCT v.CongViecId FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                    WHERE c.NhanSuId = @nsD AND c.DuAnId = @DuAnId AND CAST(c.NgayChamCong AS DATE) = @Ngay AND ISNULL(c.IsDeleted, 0) = 0 AND (ISNULL(v.TGian, 0) > 0 OR ISNULL(v.OT_TGian, 0) > 0);
                OPEN cv0; FETCH NEXT FROM cv0 INTO @cvV;
                WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_CHAMNHANH_GhiCong @nsD, @DuAnId, @Ngay, @cvV, 0, 0, NULL, NULL, NULL, @u; FETCH NEXT FROM cv0 INTO @cvV; END
                CLOSE cv0; DEALLOCATE cv0;
            END
            SET @SoGhi = @SoGhi + 1;
            FETCH NEXT FROM cd INTO @nsD, @ttD, @sgD, @cuD;
        END
        CLOSE cd; DEALLOCATE cd;
        IF @u NOT LIKE N'ns:%'
        BEGIN
            DECLARE @nsO UNIQUEIDENTIFIER, @otO FLOAT, @cvO UNIQUEIDENTIFIER;
            DECLARE co CURSOR LOCAL FAST_FORWARD FOR SELECT NhanSuId, OT FROM @dd WHERE TT IN ('CM', 'NN') AND OT <> ISNULL(CuOT, 0);
            OPEN co; FETCH NEXT FROM co INTO @nsO, @otO;
            WHILE @@FETCH_STATUS = 0
            BEGIN   -- dòng việc đang có OT → dòng có giờ nhiều nhất → việc mặc định của người
                SET @cvO = (SELECT TOP 1 v.CongViecId FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                            WHERE c.NhanSuId = @nsO AND c.DuAnId = @DuAnId AND CAST(c.NgayChamCong AS DATE) = @Ngay AND ISNULL(c.IsDeleted, 0) = 0
                            ORDER BY CASE WHEN ISNULL(v.OT_TGian, 0) > 0 THEN 0 ELSE 1 END, ISNULL(v.TGian, 0) DESC);
                IF @cvO IS NULL SET @cvO = (SELECT TOP 1 CongViecId FROM dbo.fn_CL_CHAMNHANH_CongViec(@nsO, @DuAnId, @Ngay) ORDER BY DaGan DESC, NgayApDung DESC, Ma);
                EXEC dbo.sp_CL_CHAMNHANH_GhiCong @nsO, @DuAnId, @Ngay, @cvO, NULL, @otO, NULL, NULL, NULL, @u, N'Tăng ca (điểm danh nhanh)';
                FETCH NEXT FROM co INTO @nsO, @otO;
            END
            CLOSE co; DEALLOCATE co;
        END
        IF EXISTS (SELECT 1 FROM @dd) /* DD-XOA-LOG-1012 */ INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, LAT, LON, DoChinhXacM, IP, ThietBi)
        VALUES ('HO', 'OK', N'Điểm danh nhanh: ' + CAST((SELECT COUNT(*) FROM @dd WHERE TT = 'CM') AS NVARCHAR(10)) + N' có mặt, ' + CAST((SELECT COUNT(*) FROM @dd WHERE TT = 'NN') AS NVARCHAR(10)) + N' nửa ngày, '
                + CAST((SELECT COUNT(*) FROM @dd WHERE TT = 'V') AS NVARCHAR(10)) + N' vắng, ' + CAST((SELECT COUNT(*) FROM @dd WHERE TT = 'P') AS NVARCHAR(10)) + N' nghỉ phép'
                + ISNULL(N', ' + CAST(NULLIF((SELECT COUNT(*) FROM @dd WHERE Muon = 1), 0) AS NVARCHAR(10)) + N' đi muộn', N'')
                + ISNULL(N', ' + CAST(NULLIF((SELECT COUNT(*) FROM @dd WHERE OT > 0), 0) AS NVARCHAR(10)) + N' tăng ca', N''), @DuAnId, @Ngay, @u, @Lat, @Lon, @DoCX, @iIP, @iThietBi);
        IF @KhoaDd IS NOT NULL INSERT dbo.CL_KHOACL (Khoa, Lenh, Nguoi) VALUES (@KhoaDd, 'dd-luu', LEFT(@u, 100));
        COMMIT;
        EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @DuAnId, @Ngay, @u;   -- chi phí thời gian thực → Ghi nhận chi phí thực tế dự án
        SELECT (SELECT (SELECT COUNT(*) FROM @dd) + (SELECT COUNT(*) FROM @xoaDd) AS SoNguoi, (SELECT COUNT(*) FROM @xoaDd) AS Xoa, @SoGhi AS SoGhi,
                       (SELECT COUNT(*) FROM @dd WHERE TT = 'CM') AS CM, (SELECT COUNT(*) FROM @dd WHERE TT = 'NN') AS NN,
                       (SELECT COUNT(*) FROM @dd WHERE TT = 'V') AS V, (SELECT COUNT(*) FROM @dd WHERE TT = 'P') AS P,
                       (SELECT COUNT(*) FROM @dd WHERE Muon = 1) AS M, (SELECT COUNT(*) FROM @dd WHERE OT > 0) AS SoOT FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- DUYỆT tự chấm / tự khai ---------- */
    IF @iLenh = 'tk-ct'   -- 05/12/2026: chứng từ người lao động gửi kèm tự khai (KT_DINHKEM 'CNTK') của 1 ngày — xem trước khi duyệt
    BEGIN
        DECLARE @NgCt UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NgayId')), @DaCt UNIQUEIDENTIFIER;
        SELECT @DaCt = DuAnId FROM dbo.CL_CHAMNHANH_NGAY WHERE Id = @NgCt;
        IF @DaCt IS NULL OR @u IS NULL OR (dbo.fn_CL_CHAMNHANH_Quyen(@u, @DaCt) & 1) = 0 THROW 51312, N'Bạn chưa được phân quyền «Chấm công lao động». Liên hệ quản trị phân quyền.', 1;
        SELECT ISNULL((SELECT CAST(k.Id AS VARCHAR(36)) AS Id, k.TenFile AS Ten, k.LoaiFile AS Loai, k.KichThuoc, cv.TenGoi AS CongViec, CONVERT(VARCHAR(16), k.NgayTao, 120) AS NgayTao, k.NoiDung AS Data
                       FROM dbo.KT_DINHKEM k LEFT JOIN dbo.DM_CONGVIEC cv ON CAST(cv.Id AS VARCHAR(36)) = k.GhiChu
                       WHERE k.RefType = 'CNTK' AND k.RefId = @NgCt AND ISNULL(k.IsDeleted, 0) = 0 ORDER BY k.NgayTao FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END
    IF @iLenh = 'tk-ds'
    BEGIN
        DECLARE @TTloc INT = TRY_CONVERT(INT, JSON_VALUE(@j, '$.TrangThai'));   -- NULL = chờ kiểm tra
        DECLARE @TuNgay DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay')), DATEADD(DAY, -31, @HomNay));
        SET @kq = (
            SELECT TOP 500 CAST(n.Id AS VARCHAR(36)) AS Id, CONVERT(VARCHAR(10), n.Ngay, 23) AS Ngay, COALESCE(t.HoTen, k.HoTen) AS HoTen, n.NhanSuId, n.DangKyId,
                   CASE WHEN n.NhanSuId IS NULL THEN 'THOIVU' ELSE dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) END AS Khoi,
                   n.CanhBao, dbo.fn_CL_CHAMNHANH_TenNguoi(n.NguoiKiemTra) AS NguoiKiemTra, CONVERT(VARCHAR(16), n.NgayKiemTra, 120) AS NgayKiemTra,
                   ISNULL(n.NguoiKiemTraTT, dbo.fn_CL_CHAMNHANH_TtNguoiDuyet(n.NguoiKiemTra, n.DuAnId)) AS NguoiKiemTraTT,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_ANH a JOIN dbo.CL_CHAMNHANH_LOG l ON l.Id = a.LogId WHERE a.Loai = 'CHAM' AND a.Data IS NOT NULL AND l.Ngay = n.Ngay AND l.DuAnId = n.DuAnId
                      AND ((n.NhanSuId IS NOT NULL AND l.NhanSuId = n.NhanSuId) OR (n.NhanSuId IS NULL AND l.DangKyId = n.DangKyId))) AS SoAnh,
                   CONVERT(VARCHAR(5), COALESCE(n.GioVao, dl.GioVao), 108) AS GioVao, CONVERT(VARCHAR(5), COALESCE(n.GioRa, dl.GioRa), 108) AS GioRa, n.TrangThai, n.Nguon, dbo.fn_CL_CHAMNHANH_TenNguoi(n.NguoiDuyet) AS NguoiDuyet, n.LyDo,
                   (SELECT TOP 1 CAST(l.ThietBiLech AS INT) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.Ngay = n.Ngay AND ((l.NhanSuId = n.NhanSuId) OR (l.DangKyId = n.DangKyId)) AND l.ThietBiLech = 1) AS ThietBiLech,
                   (SELECT TOP 1 1 FROM dbo.CL_CHAMNHANH_LOG l WHERE l.Ngay = n.Ngay AND l.CachCham = 'TB' AND l.DuAnId = n.DuAnId AND l.NhanSuId = n.NhanSuId) AS DungChungMay,   -- DUNG-CHUNG-MAY-1212
                   (SELECT MAX(l.KhoangCachM) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.Ngay = n.Ngay AND l.KetQua = 'OK' AND ((l.NhanSuId = n.NhanSuId) OR (l.DangKyId = n.DangKyId))) AS KhoangCachM,
                   (SELECT MAX(CAST(l.NgoaiPhamVi AS INT)) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.Ngay = n.Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND ((l.NhanSuId = n.NhanSuId) OR (l.DangKyId = n.DangKyId))) AS NgoaiPhamVi,
                   (SELECT MAX(CASE WHEN l.LAT IS NULL THEN 1 ELSE 0 END) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.Ngay = n.Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND ((l.NhanSuId = n.NhanSuId) OR (l.DangKyId = n.DangKyId))) AS KhongGps,
                   (SELECT TOP 1 BanKinhM FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = n.DuAnId) AS BanKinhM,
                   JSON_QUERY((SELECT d.* FROM dbo.fn_CL_CHAMNHANH_DoiChieu(n.NhanSuId, n.DuAnId, n.Ngay) d WHERE n.NhanSuId IS NOT NULL FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS DoiChieu,
                   JSON_QUERY(ISNULL((SELECT CAST(x.Id AS VARCHAR(36)) AS Id, CAST(x.CongViecId AS VARCHAR(36)) AS CongViecId, cv.TenGoi, cv.DinhMuc AS DonViTinh, x.TGian, x.OT_TGian, x.KLuong, x.OT_KLuong, x.GhiChu AS NoiDung, x.OT_NoiDung, x.TuDong,
                                             JSON_QUERY((SELECT l.Truong, l.Cu, l.Moi, dbo.fn_CL_CHAMNHANH_TenNguoi(l.Nguoi) AS Nguoi, CONVERT(VARCHAR(16), l.ThoiGian, 120) AS Luc
                                                         FROM dbo.CL_CHAMNHANH_TUKHAI_LS l WHERE l.TuKhaiId = x.Id ORDER BY l.Id FOR JSON PATH)) AS DaSua,   /* 09/12 TUKHAI_LS */
                                             (SELECT COUNT(*) FROM dbo.KT_DINHKEM k WHERE k.RefType = 'CNTK' AND k.RefId = n.Id AND k.GhiChu = CAST(x.CongViecId AS VARCHAR(36)) AND ISNULL(k.IsDeleted, 0) = 0) AS SoChungTu,
                                             (SELECT q.ChungTu FROM dbo.DM_CONGVIEC_QUYDOI q WHERE q.CongViecId = x.CongViecId) AS ChungTu,
                                             ps.PhatSinh   -- 06/12/2026: việc phát sinh ngoài dự kiến (đề xuất) — fn_CL_CHAMNHANH_PhatSinh
                                      FROM dbo.CL_CHAMNHANH_TUKHAI x LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = x.CongViecId CROSS APPLY dbo.fn_CL_CHAMNHANH_PhatSinh(n.NhanSuId, n.DuAnId, n.Ngay, x.CongViecId, x.TuDong) ps WHERE x.NgayId = n.Id FOR JSON PATH), N'[]')) AS Dong
            FROM dbo.CL_CHAMNHANH_NGAY n
            LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = n.NhanSuId
            LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = n.DangKyId
            OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG c WHERE n.NhanSuId IS NOT NULL AND c.NhanSuId = n.NhanSuId AND CAST(c.Ngay AS DATE) = n.Ngay AND ISNULL(c.IsDeleted, 0) = 0) dl
            WHERE n.DuAnId = @DuAnId AND n.Ngay >= @TuNgay AND ((@TTloc IS NULL AND n.TrangThai IN (0, 2)) OR n.TrangThai = @TTloc)
            ORDER BY n.Ngay DESC, COALESCE(t.HoTen, k.HoTen) FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END
    IF @iLenh IN ('tk-duyet', 'tk-tuchoi')
    BEGIN
        DECLARE @ids TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @ids SELECT DISTINCT n.Id FROM OPENJSON(@j, '$.Ids') o JOIN dbo.CL_CHAMNHANH_NGAY n ON n.Id = TRY_CONVERT(UNIQUEIDENTIFIER, o.value)
        WHERE n.DuAnId = @DuAnId AND n.TrangThai IN (0, 2);
        IF NOT EXISTS (SELECT 1 FROM @ids) THROW 51361, N'Chưa chọn bản ghi chờ kiểm tra.', 1;
        DECLARE @SoDuyet INT = 0, @SoBoQua INT = 0, @nid UNIQUEIDENTIFIER;
        BEGIN TRAN;
        -- người duyệt sửa giờ / sản lượng ngay trên dòng trước khi duyệt
        /* 09/12 TUKHAI_LS: số quản lý sửa khác số tự khai → ghi lịch sử (giữ số gốc người lao động khai) */
        INSERT dbo.CL_CHAMNHANH_TUKHAI_LS (TuKhaiId, NgayId, Truong, Cu, Moi, Nguoi)
        SELECT x.Id, x.NgayId, v.Truong, v.Cu, v.Moi, LEFT(CAST(@u AS NVARCHAR(200)), 100)
        FROM dbo.CL_CHAMNHANH_TUKHAI x
        JOIN OPENJSON(@j, '$.Sua') WITH (Id UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, TGian FLOAT, OT_TGian FLOAT, KLuong FLOAT, OT_KLuong FLOAT) s ON s.Id = x.Id
        LEFT JOIN dbo.DM_CONGVIEC c1 ON c1.Id = x.CongViecId
        LEFT JOIN dbo.DM_CONGVIEC c2 ON c2.Id = ISNULL(s.CongViecId, x.CongViecId)
        CROSS APPLY (VALUES ('TGian', FORMAT(x.TGian, '0.####'), FORMAT(s.TGian, '0.####')),
                            ('OT_TGian', FORMAT(x.OT_TGian, '0.####'), FORMAT(s.OT_TGian, '0.####')),
                            ('KLuong', FORMAT(x.KLuong, '0.####'), FORMAT(s.KLuong, '0.####')),
                            ('OT_KLuong', FORMAT(x.OT_KLuong, '0.####'), FORMAT(s.OT_KLuong, '0.####')),
                            ('CongViec', CASE WHEN x.CongViecId IS NULL THEN NULL ELSE ISNULL(c1.TenGoi, N'(việc đã xoá)') END,
                                         CASE WHEN ISNULL(s.CongViecId, x.CongViecId) IS NULL THEN NULL ELSE ISNULL(c2.TenGoi, N'(việc đã xoá)') END)) v (Truong, Cu, Moi)
        WHERE @iLenh = 'tk-duyet' AND x.NgayId IN (SELECT Id FROM @ids) AND ISNULL(v.Cu, N'\0') <> ISNULL(v.Moi, N'\0');
        UPDATE x SET TGian = s.TGian, OT_TGian = s.OT_TGian, KLuong = s.KLuong, OT_KLuong = s.OT_KLuong, CongViecId = ISNULL(s.CongViecId, x.CongViecId)
        FROM dbo.CL_CHAMNHANH_TUKHAI x
        JOIN OPENJSON(@j, '$.Sua') WITH (Id UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, TGian FLOAT, OT_TGian FLOAT, KLuong FLOAT, OT_KLuong FLOAT) s ON s.Id = x.Id
        WHERE x.NgayId IN (SELECT Id FROM @ids);
        IF @u LIKE N'ns:%'
        BEGIN   -- cấp 1: KIỂM TRA / XÁC NHẬN (đã áp số sửa ở trên) — chờ người có tài khoản duyệt
            UPDATE dbo.CL_CHAMNHANH_NGAY SET NguoiKiemTra = @u, NgayKiemTra = GETDATE() WHERE Id IN (SELECT Id FROM @ids);
            SET @SoDuyet = @@ROWCOUNT;
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, IP, ThietBi)
            VALUES ('HO', 'OK', N'Kiểm tra / xác nhận ' + CAST(@SoDuyet AS NVARCHAR(10)) + N' ngày công (chờ duyệt)', @DuAnId, @HomNay, @u, @iIP, @iThietBi);
            COMMIT;
            SELECT (SELECT @SoDuyet AS SoKiemTra, 0 AS SoDuyet, 0 AS SoBoQua FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        IF @iLenh = 'tk-tuchoi'
        BEGIN
            -- /* 10/12/2026 tukhai_tughi_bangcong */ trả lại → hoàn số đã tự ghi vào bảng công (ô quản lý chưa sửa)
            DECLARE ch10 CURSOR LOCAL FAST_FORWARD FOR SELECT i.Id FROM @ids i JOIN dbo.CL_CHAMNHANH_NGAY n ON n.Id = i.Id WHERE n.NhanSuId IS NOT NULL AND n.GhiBangCong IS NOT NULL;
            OPEN ch10; FETCH NEXT FROM ch10 INTO @nid;
            WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_CHAMNHANH_HoanTuKhai @nid, @u; FETCH NEXT FROM ch10 INTO @nid; END
            CLOSE ch10; DEALLOCATE ch10;
            UPDATE dbo.CL_CHAMNHANH_NGAY SET TrangThai = 9, NguoiDuyet = @u, NgayDuyet = GETDATE(), LyDo = LEFT(JSON_VALUE(@j, '$.LyDo'), 300) WHERE Id IN (SELECT Id FROM @ids);
            SET @SoDuyet = @@ROWCOUNT;
        END
        ELSE
        BEGIN
            DECLARE cn CURSOR LOCAL FAST_FORWARD FOR SELECT i.Id FROM @ids i JOIN dbo.CL_CHAMNHANH_NGAY n ON n.Id = i.Id WHERE n.NhanSuId IS NOT NULL;
            OPEN cn; FETCH NEXT FROM cn INTO @nid;
            WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_CHAMNHANH_DuyetNgay @nid, @u; SET @SoDuyet = @SoDuyet + 1; FETCH NEXT FROM cn INTO @nid; END
            CLOSE cn; DEALLOCATE cn;
            SET @SoBoQua = (SELECT COUNT(*) FROM @ids) - @SoDuyet;   -- người mới chưa duyệt hồ sơ: phải duyệt ở «Nhân sự mới»
        END
        INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, IP, ThietBi)
        VALUES ('HO', 'OK', CASE WHEN @iLenh = 'tk-duyet' THEN N'Duyệt ' ELSE N'Từ chối ' END + CAST(@SoDuyet AS NVARCHAR(10)) + N' ngày tự chấm / tự khai', @DuAnId, @HomNay, @u, @iIP, @iThietBi);
        COMMIT;
        EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DuAnId, NULL, @u;
        EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @DuAnId, @Ngay, @u;   -- chi phí thời gian thực → Ghi nhận chi phí thực tế dự án
        SELECT (SELECT @SoDuyet AS SoDuyet, @SoBoQua AS SoBoQua FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- NHÂN SỰ MỚI đăng ký qua QR điểm ---------- */
    IF @iLenh = 'dk-ds'
    BEGIN
        SET @kq = (
            SELECT CAST(k.Id AS VARCHAR(36)) AS Id, k.HoTen, k.SDT, k.CCCD, k.TrangThai, CONVERT(VARCHAR(16), k.NgayTao, 120) AS NgayTao, tt.HoTen AS ToTruong, k.LyDo, k.NguoiDuyet, ISNULL(k.NguoiDuyetTT, dbo.fn_CL_CHAMNHANH_TtNguoiDuyet(k.NguoiDuyet, k.DuAnId)) AS NguoiDuyetTT,
                   k.LAT AS Lat, k.LON AS Lon, k.DoChinhXacM,
                   dbo.fn_CL_CHAMNHANH_KhoangCach((SELECT TOP 1 LAT FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = k.DuAnId), (SELECT TOP 1 LON FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = k.DuAnId), k.LAT, k.LON) AS KhoangCachM,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DangKyId = k.Id) AS SoNgay,
                   (SELECT SUM(x.KLuong) FROM dbo.CL_CHAMNHANH_NGAY g JOIN dbo.CL_CHAMNHANH_TUKHAI x ON x.NgayId = g.Id WHERE g.DangKyId = k.Id) AS TongKLuong,
                   CAST(k.NhanSuId AS VARCHAR(36)) AS NhanSuId, k.LyDoDinhChi, k.NguoiDinhChi, CONVERT(VARCHAR(16), k.NgayDinhChi, 120) AS NgayDinhChi
            FROM dbo.CL_CHAMNHANH_DANGKY k LEFT JOIN dbo.THONGTINNHANSU tt ON tt.Id = k.ToTruongId
            WHERE k.DuAnId = @DuAnId AND (k.TrangThai IN (0, 3, 8) OR k.NgayTao > DATEADD(DAY, -30, GETDATE()))
            ORDER BY k.TrangThai, k.NgayTao DESC FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END
    IF @iLenh = 'anh-log'   -- ảnh của 1 lượt chấm (nhật ký): chấm hộ có ảnh người được chấm tại chỗ
    BEGIN
        SELECT (SELECT TOP 1 CAST(N'' AS XML).value('xs:base64Binary(sql:column("a.Data"))', 'VARCHAR(MAX)') AS B64
                FROM dbo.CL_CHAMNHANH_ANH a JOIN dbo.CL_CHAMNHANH_LOG l ON l.Id = a.LogId
                WHERE a.LogId = TRY_CONVERT(BIGINT, JSON_VALUE(@j, '$.Id')) AND l.DuAnId = @DuAnId AND a.Data IS NOT NULL FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @iLenh = 'anh-ngay'   -- ảnh chụp thực tế + vị trí từng lượt chấm của 1 ngày (để duyệt bản gắn cờ)
    BEGIN
        DECLARE @NgA UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')), @NsA2 UNIQUEIDENTIFIER, @DkA2 UNIQUEIDENTIFIER, @NgayA DATE;
        SELECT @NsA2 = NhanSuId, @DkA2 = DangKyId, @NgayA = Ngay FROM dbo.CL_CHAMNHANH_NGAY WHERE Id = @NgA AND DuAnId = @DuAnId;
        IF @NgayA IS NULL THROW 51366, N'Không tìm thấy ngày công.', 1;
        SET @kq = (SELECT l.Loai, CONVERT(VARCHAR(5), l.GioGhi, 108) AS Gio, CONVERT(VARCHAR(16), l.ThoiGian, 120) AS LucGui, l.LAT AS Lat, l.LON AS Lon, l.DoChinhXacM, l.KhoangCachM, l.CanhBao, CAST(l.HopLe AS INT) AS HopLe,
                          (SELECT TOP 1 CAST(N'' AS XML).value('xs:base64Binary(sql:column("a.Data"))', 'VARCHAR(MAX)') FROM dbo.CL_CHAMNHANH_ANH a WHERE a.LogId = l.Id AND a.Data IS NOT NULL) AS B64
                   FROM dbo.CL_CHAMNHANH_LOG l
                   WHERE l.DuAnId = @DuAnId AND l.Ngay = @NgayA AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND ((@NsA2 IS NOT NULL AND l.NhanSuId = @NsA2) OR (@NsA2 IS NULL AND l.DangKyId = @DkA2))
                   ORDER BY l.GioGhi FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END
    IF @iLenh = 'dk-anh'
    BEGIN
        DECLARE @DkA UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')), @NsA UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
        IF @DkA IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkA AND DuAnId = @DuAnId) THROW 51362, N'Không tìm thấy đăng ký.', 1;
        IF @NsA IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) WHERE NhanSuId = @NsA) THROW 51362, N'Không thuộc dự án.', 1;
        SET @kq = (SELECT a.Loai, CONVERT(VARCHAR(16), a.NgayTao, 120) AS NgayTao, CAST(N'' AS XML).value('xs:base64Binary(sql:column("a.Data"))', 'VARCHAR(MAX)') AS B64
                   FROM dbo.CL_CHAMNHANH_ANH a WHERE a.Data IS NOT NULL AND ((@DkA IS NOT NULL AND a.DangKyId = @DkA) OR (@NsA IS NOT NULL AND a.NhanSuId = @NsA)) ORDER BY a.NgayTao DESC FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END
    IF @iLenh IN ('dk-duyet', 'dk-tuchoi')
    BEGIN
        DECLARE @DkId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id'));
        DECLARE @HT NVARCHAR(200), @SD VARCHAR(20), @CC VARCHAR(20), @TTr UNIQUEIDENTIFIER;
        SELECT @HT = HoTen, @SD = SDT, @CC = CCCD, @TTr = ToTruongId FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkId AND DuAnId = @DuAnId AND TrangThai IN (0, 3);
        IF @HT IS NULL THROW 51363, N'Đăng ký không còn ở trạng thái chờ duyệt.', 1;
        BEGIN TRAN;
        -- TRẢ LẠI ĐỂ SỬA: người đăng ký quét mã sẽ thấy lý do + nút sửa; vẫn chấm công tạm tính được
        IF @iLenh = 'dk-tuchoi' AND UPPER(ISNULL(JSON_VALUE(@j, '$.Kieu'), '')) = 'SUA'
        BEGIN
            UPDATE dbo.CL_CHAMNHANH_DANGKY SET TrangThai = 3, NguoiDuyet = @u, NgayDuyet = GETDATE(), LyDo = LEFT(ISNULL(NULLIF(JSON_VALUE(@j, '$.LyDo'), N''), N'Thông tin chưa đúng, cần sửa lại'), 300) WHERE Id = @DkId;
            COMMIT;
            EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DuAnId, NULL, @u;
            SELECT (SELECT 3 AS Duyet FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        IF @iLenh = 'dk-tuchoi'
        BEGIN   -- KHÔNG CHO THAM GIA (đăng ký ảo / sai người): huỷ toàn bộ dữ liệu; điện thoại quét lại sẽ thấy lý do
            UPDATE dbo.CL_CHAMNHANH_DANGKY SET TrangThai = 9, NguoiDuyet = @u, NgayDuyet = GETDATE(), LyDo = LEFT(ISNULL(JSON_VALUE(@j, '$.LyDo'), N'Từ chối'), 300) WHERE Id = @DkId;
            UPDATE dbo.CL_CHAMNHANH_THE SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = N'Từ chối đăng ký' WHERE DangKyId = @DkId AND TrangThai = 1;
            DELETE x FROM dbo.CL_CHAMNHANH_TUKHAI x JOIN dbo.CL_CHAMNHANH_NGAY g ON g.Id = x.NgayId WHERE g.DangKyId = @DkId;
            DELETE dbo.CL_CHAMNHANH_NGAY WHERE DangKyId = @DkId;
            UPDATE dbo.CL_CHAMNHANH_ANH SET Data = NULL WHERE DangKyId = @DkId;
            COMMIT;
            EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DuAnId, NULL, @u;
            SELECT (SELECT 0 AS Duyet FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        -- duyệt chính thức: người duyệt sửa chính tả họ tên / SĐT / CCCD nếu cần
        SET @HT = ISNULL(NULLIF(dbo.fn_CL_CHAMNHANH_ChuanTen(LEFT(JSON_VALUE(@j, '$.HoTen'), 200)), N''), @HT);
        SET @SD = ISNULL(dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.SDT')), @SD);
        SET @CC = ISNULL(dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.CCCD')), @CC);
        IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND (dbo.fn_CL_CHAMNHANH_SoDT(CCCD) = @CC OR dbo.fn_CL_CHAMNHANH_SoDT(SoDienThoai) = @SD))
        BEGIN ROLLBACK; THROW 51364, N'SĐT hoặc CCCD đã có hồ sơ — kiểm tra trùng trước khi duyệt.', 1; END
        DECLARE @NsMoi UNIQUEIDENTIFIER = NEWID(), @ToMoi UNIQUEIDENTIFIER, @DvMoi UNIQUEIDENTIFIER;
        SELECT TOP 1 @ToMoi = PhongBanId FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = @TTr AND ISNULL(IsDeleted, 0) = 0;
        IF @ToMoi IS NULL SELECT TOP 1 @ToMoi = PhongBanId FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND ISNULL(IsDeleted, 0) = 0 AND PhongBanId IS NOT NULL GROUP BY PhongBanId ORDER BY COUNT(*) DESC;
        SELECT @DvMoi = DonViId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId;
        INSERT dbo.THONGTINNHANSU (Id, MaNhanSu, HoTen, CCCD, SoDienThoai, LoaiNhanVienId, PhongBanId, DonViId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted)
        VALUES (@NsMoi, dbo.fn_HR_MaNhanSu_Moi(@HT, 9, NULL) /* 11/12/2026 mã theo quy cách NS04_<đuôi> (trước: 'CTV-' + CCCD) */, @HT, @CC, @SD, 9, @ToMoi, @DvMoi, GETDATE(), @u, GETDATE(), @u, 1, 0);
        INSERT dbo.NHANSUCHINHLY (Id, DuAnId, PhongBanId, NhanSuId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted) VALUES (NEWID(), @DuAnId, @ToMoi, @NsMoi, GETDATE(), @u, GETDATE(), @u, 0);
        UPDATE dbo.CL_CHAMNHANH_DANGKY SET TrangThai = 1, NhanSuId = @NsMoi, HoTen = @HT, SDT = @SD, CCCD = @CC, NguoiDuyet = @u, NgayDuyet = GETDATE() WHERE Id = @DkId;
        UPDATE dbo.CL_CHAMNHANH_THE SET NhanSuId = @NsMoi WHERE DangKyId = @DkId;
        UPDATE dbo.CL_CHAMNHANH_ANH SET NhanSuId = @NsMoi WHERE DangKyId = @DkId;
        UPDATE dbo.CL_CHAMNHANH_LOG SET NhanSuId = @NsMoi WHERE DangKyId = @DkId;
        -- công / sản lượng tạm tính → hợp lệ (ghi bảng công)
        UPDATE dbo.CL_CHAMNHANH_NGAY SET NhanSuId = @NsMoi, DangKyId = NULL, TrangThai = 0 WHERE DangKyId = @DkId AND TrangThai = 2;
        DECLARE @nd UNIQUEIDENTIFIER, @SoNgayDuyet INT = 0;
        DECLARE cg CURSOR LOCAL FAST_FORWARD FOR SELECT Id FROM dbo.CL_CHAMNHANH_NGAY WHERE NhanSuId = @NsMoi AND DuAnId = @DuAnId AND TrangThai = 0
            AND NOT (Ngay = CAST(GETDATE() AS DATE) AND GioVao IS NOT NULL AND GioRa IS NULL);   /* 10/12/2026 dkduyet_giuca */ -- ngày đang dở để người lao động còn tự khai, quản lý duyệt sau
        OPEN cg; FETCH NEXT FROM cg INTO @nd;
        WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_CHAMNHANH_DuyetNgay @nd, @u; SET @SoNgayDuyet = @SoNgayDuyet + 1; FETCH NEXT FROM cg INTO @nd; END
        CLOSE cg; DEALLOCATE cg;
        COMMIT;
        EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DuAnId, NULL, @u;
        EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @DuAnId, @Ngay, @u;   -- chi phí thời gian thực → Ghi nhận chi phí thực tế dự án
        SELECT (SELECT 1 AS Duyet, CAST(@NsMoi AS VARCHAR(36)) AS NhanSuId, @HT AS HoTen, @SoNgayDuyet AS SoNgay FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END
    IF @iLenh = 'tb-go'   -- gỡ khoá điện thoại để người đó kích hoạt lại trên máy mới
    BEGIN
        UPDATE x SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = N'Gỡ khoá điện thoại'
        FROM dbo.CL_CHAMNHANH_THE x
        WHERE x.Loai = 'THIETBI' AND x.TrangThai = 1 AND x.NhanSuId IN (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@j, '$.NhanSuIds'))
          AND x.NhanSuId IN (SELECT NhanSuId FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay));
        SELECT (SELECT @@ROWCOUNT AS SoGo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- 08/12: ĐÌNH CHỈ / ĐUỔI VIỆC người lao động ĐÃ DUYỆT (TrangThai 1→8) + MỞ LẠI (8→1) ---------- */
    IF @iLenh IN ('dk-dinhchi', 'dk-mo')
    BEGIN
        DECLARE @dcDk UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id'));
        DECLARE @dcNs UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
        IF @dcDk IS NULL AND @dcNs IS NOT NULL
            SELECT TOP 1 @dcDk = Id FROM dbo.CL_CHAMNHANH_DANGKY WHERE DuAnId = @DuAnId AND NhanSuId = @dcNs ORDER BY NgayDuyet DESC;
        IF @dcDk IS NULL THROW 51365, N'Thiếu người lao động cần đình chỉ / mở lại.', 1;
        IF @dcNs IS NULL SELECT @dcNs = NhanSuId FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @dcDk AND DuAnId = @DuAnId;
        IF @iLenh = 'dk-dinhchi'
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @dcDk AND DuAnId = @DuAnId AND TrangThai = 1) THROW 51366, N'Chỉ đình chỉ người đã duyệt chính thức.', 1;
            UPDATE dbo.CL_CHAMNHANH_DANGKY SET TrangThai = 8, NgayDinhChi = GETDATE(), NguoiDinhChi = @u, LyDoDinhChi = LEFT(ISNULL(NULLIF(JSON_VALUE(@j, '$.LyDo'), N''), N'Đình chỉ / đuổi việc'), 300) WHERE Id = @dcDk;
            UPDATE dbo.CL_CHAMNHANH_THE SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = N'Đình chỉ' WHERE DangKyId = @dcDk AND TrangThai = 1;
            IF @dcNs IS NOT NULL UPDATE dbo.CL_CHAMNHANH_THE SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = N'Đình chỉ' WHERE NhanSuId = @dcNs AND DuAnId = @DuAnId AND TrangThai = 1;
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DangKyId, DuAnId, Ngay, NguoiCham, IP, ThietBi) VALUES ('HO', 'OK', LEFT(N'Đình chỉ: ' + ISNULL(JSON_VALUE(@j, '$.LyDo'), N''), 300), @dcNs, @dcDk, @DuAnId, @HomNay, @u, @iIP, @iThietBi);
        END
        ELSE
        BEGIN
            UPDATE dbo.CL_CHAMNHANH_DANGKY SET TrangThai = 1, NgayDinhChi = NULL, NguoiDinhChi = NULL, LyDoDinhChi = NULL WHERE Id = @dcDk AND DuAnId = @DuAnId AND TrangThai = 8;
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DangKyId, DuAnId, Ngay, NguoiCham, IP, ThietBi) VALUES ('HO', 'OK', N'Mở lại sau đình chỉ', @dcNs, @dcDk, @DuAnId, @HomNay, @u, @iIP, @iThietBi);
        END
        SELECT (SELECT 1 AS Ok, CASE WHEN @iLenh = 'dk-dinhchi' THEN 8 ELSE 1 END AS TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- 08/12: PHẢN HỒI 2 CHIỀU quản lý ↔ người lao động (theo người / phiếu đăng ký của dự án) ---------- */
    IF @iLenh IN ('ph-ds', 'ph-gui')
    BEGIN
        DECLARE @phNs UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
        DECLARE @phDk UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DangKyId'));
        IF @phNs IS NULL AND @phDk IS NULL THROW 51367, N'Chọn người lao động để xem / gửi phản hồi.', 1;
        IF @iLenh = 'ph-gui'
        BEGIN
            DECLARE @phNd NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.NoiDung'))), N'');
            IF @phNd IS NULL THROW 51368, N'Nhập nội dung phản hồi.', 1;
            INSERT dbo.CL_CHAMNHANH_PHANHOI (DuAnId, NhanSuId, DangKyId, VaiTro, Nguoi, NoiDung, DaDocQL) VALUES (@DuAnId, @phNs, @phDk, 'QL', @u, LEFT(@phNd, 1000), 1);
        END
        UPDATE dbo.CL_CHAMNHANH_PHANHOI SET DaDocQL = 1 WHERE DuAnId = @DuAnId AND VaiTro = 'NL' AND DaDocQL = 0 AND ((@phNs IS NOT NULL AND NhanSuId = @phNs) OR (@phDk IS NOT NULL AND DangKyId = @phDk));
        SELECT (SELECT CAST(Id AS VARCHAR(36)) AS Id, VaiTro, Nguoi, NoiDung, CONVERT(VARCHAR(16), NgayGui, 120) AS NgayGui
                FROM dbo.CL_CHAMNHANH_PHANHOI WHERE DuAnId = @DuAnId AND ((@phNs IS NOT NULL AND NhanSuId = @phNs) OR (@phDk IS NOT NULL AND DangKyId = @phDk))
                ORDER BY NgayGui FOR JSON PATH) AS Json; RETURN;
    END

    /* ---------- đặt vị trí dự án (điểm chấm công tại hiện trường) ---------- */
    IF @iLenh = 'vitri'
    BEGIN
        DECLARE @BKm INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.BanKinhM')), 300);
        IF @Lat IS NULL THROW 51315, N'Chưa lấy được toạ độ.', 1;
        IF @BKm < 50 SET @BKm = 50; IF @BKm > 5000 SET @BKm = 5000;
        IF EXISTS (SELECT 1 FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DuAnId)
            UPDATE dbo.HT_VITRI_MACDINH SET LAT = @Lat, LON = @Lon, BanKinhM = @BKm, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256) WHERE Loai = 'DUAN' AND RefId = @DuAnId;
        ELSE
            INSERT dbo.HT_VITRI_MACDINH (Id, Loai, RefId, Ten, LAT, LON, BanKinhM, NgaySua, NguoiSua)
            SELECT NEWID(), 'DUAN', @DuAnId, LEFT(TenDuAn, 200), @Lat, @Lon, @BKm, GETDATE(), LEFT(@u, 256) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId;
        SELECT (SELECT @Lat AS Lat, @Lon AS Lon, @BKm AS BanKinhM FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- 08/12: NHIỀU ĐIỂM THI CÔNG của dự án (điểm phụ, ngoài điểm mặc định) — linh hoạt, chỉ để cảnh báo bán kính ---------- */
    IF @iLenh = 'vitri-ds'
    BEGIN
        SELECT (SELECT q.Id, q.Ten, q.Lat, q.Lon, q.BanKinhM, q.GhiChu, q.MacDinh FROM (
                    SELECT CAST(v.Id AS VARCHAR(36)) AS Id, v.Ten, v.LAT AS Lat, v.LON AS Lon, ISNULL(v.BanKinhM, 300) AS BanKinhM, CAST(NULL AS NVARCHAR(400)) AS GhiChu, 1 AS MacDinh, 0 AS Uu
                    FROM dbo.HT_VITRI_MACDINH v WHERE v.Loai = 'DUAN' AND v.RefId = @DuAnId
                    UNION ALL
                    SELECT CAST(p.Id AS VARCHAR(36)), p.Ten, p.LAT, p.LON, ISNULL(p.BanKinhM, 300), p.GhiChu, 0, 1
                    FROM dbo.CL_DUAN_DIEMTHICONG p WHERE p.DuAnId = @DuAnId AND ISNULL(p.IsDeleted, 0) = 0
                    ) q ORDER BY q.Uu, q.Ten FOR JSON PATH) AS Json;
        RETURN;
    END
    IF @iLenh = 'vitri-them'   -- thêm / sửa một điểm phụ (có Id = sửa); Ten bắt buộc, toạ độ bắt buộc
    BEGIN
        DECLARE @vtpId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id'));
        DECLARE @TenD NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Ten'))), N'');
        DECLARE @BKmD INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.BanKinhM')), 300);
        DECLARE @GcD NVARCHAR(400) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.GhiChu'))), N'');
        IF @TenD IS NULL THROW 51360, N'Nhập tên điểm thi công.', 1;
        IF @Lat IS NULL THROW 51315, N'Chưa lấy được toạ độ.', 1;
        IF @BKmD < 50 SET @BKmD = 50; IF @BKmD > 5000 SET @BKmD = 5000;
        IF @vtpId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_DUAN_DIEMTHICONG WHERE Id = @vtpId AND DuAnId = @DuAnId)
            UPDATE dbo.CL_DUAN_DIEMTHICONG SET Ten = @TenD, LAT = @Lat, LON = @Lon, BanKinhM = @BKmD, GhiChu = @GcD, IsDeleted = 0, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256) WHERE Id = @vtpId AND DuAnId = @DuAnId;
        ELSE
            INSERT dbo.CL_DUAN_DIEMTHICONG (Id, DuAnId, Ten, LAT, LON, BanKinhM, GhiChu, NguoiSua) VALUES (ISNULL(@vtpId, NEWID()), @DuAnId, @TenD, @Lat, @Lon, @BKmD, @GcD, LEFT(@u, 256));
        SELECT (SELECT 1 AS Ok, N'Đã lưu điểm thi công.' AS ThongBao FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END
    IF @iLenh = 'vitri-xoa'   -- xoá mềm điểm phụ (phục hồi được); không xoá điểm mặc định ở đây
    BEGIN
        DECLARE @XoaId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id'));
        IF @XoaId IS NULL THROW 51361, N'Thiếu điểm cần xoá.', 1;
        UPDATE dbo.CL_DUAN_DIEMTHICONG SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256) WHERE Id = @XoaId AND DuAnId = @DuAnId;
        SELECT (SELECT @@ROWCOUNT AS SoXoa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- QR điểm chấm công của dự án (in dán tại công trường) ---------- */
    IF @iLenh = 'diem-the'
    BEGIN
        -- 06/12 THỜI HẠN: mã mới giữ hạn của mã cũ nếu còn hiệu lực; gửi kèm HieuLucTu / HetHan (CoHan = 1) thì dùng hạn gửi kèm
        DECLARE @DtCu TABLE (Id UNIQUEIDENTIFIER, HieuLucTu DATE, HetHan DATE);
        DECLARE @DtCoHan BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.CoHan')), 0), @DtTu DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.HieuLucTu')), @DtDen DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.HetHan'));
        IF @DtCoHan = 1 AND @DtDen < @DtTu THROW 51357, N'Ngày hết hạn phải sau ngày bắt đầu hiệu lực.', 1;
        IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.CapLai')), 0) = 1
            UPDATE dbo.CL_CHAMNHANH_THE SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = LEFT(ISNULL(NULLIF(JSON_VALUE(@j, '$.LyDo'), N''), N'Đổi mã (bảo mật)'), 300)
            OUTPUT deleted.Id, deleted.HieuLucTu, deleted.HetHan INTO @DtCu
            WHERE Loai = 'DIEM' AND DuAnId = @DuAnId AND TrangThai = 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'DIEM' AND DuAnId = @DuAnId AND TrangThai = 1)
        BEGIN
            DECLARE @DtMoi UNIQUEIDENTIFIER = NEWID(), @DtCuTu DATE, @DtCuDen DATE;
            SELECT TOP 1 @DtCuTu = HieuLucTu, @DtCuDen = HetHan FROM @DtCu;
            IF @DtCoHan = 0 AND @DtCuDen < @HomNay SELECT @DtCuTu = NULL, @DtCuDen = NULL;   -- mã cũ đã hết hạn: mã mới không giới hạn (đặt hạn bằng «Gia hạn»)
            INSERT dbo.CL_CHAMNHANH_THE (Id, Loai, DuAnId, Token, NguoiCap, HieuLucTu, HetHan)
            VALUES (@DtMoi, 'DIEM', @DuAnId, LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)), @u,
                    CASE WHEN @DtCoHan = 1 THEN @DtTu ELSE @DtCuTu END, CASE WHEN @DtCoHan = 1 THEN @DtDen ELSE @DtCuDen END);
            IF @DtCoHan = 1 OR EXISTS (SELECT 1 FROM @DtCu)
                INSERT dbo.CL_CHAMNHANH_THE_HAN_LS (TheId, Loai, DuAnId, HanhDong, HieuLucTuCu, HetHanCu, HieuLucTu, HetHan, LyDo, Nguoi)
                SELECT @DtMoi, 'DIEM', @DuAnId, CASE WHEN EXISTS (SELECT 1 FROM @DtCu) THEN N'CAPLAI' ELSE N'CAPMOI' END, (SELECT TOP 1 HieuLucTu FROM @DtCu), (SELECT TOP 1 HetHan FROM @DtCu),
                       x.HieuLucTu, x.HetHan, LEFT(ISNULL(NULLIF(JSON_VALUE(@j, '$.LyDo'), N''), N'Cấp mã điểm'), 300), @u
                FROM dbo.CL_CHAMNHANH_THE x WHERE x.Id = @DtMoi;
        END
        SELECT (SELECT TOP 1 x.Token, CONVERT(VARCHAR(10), x.NgayCap, 23) AS NgayCap, x.NguoiCap, CONVERT(VARCHAR(10), x.HieuLucTu, 23) AS HieuLucTu, CONVERT(VARCHAR(10), x.HetHan, 23) AS HetHan,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_THE z WHERE z.Loai = 'THIETBI' AND z.TrangThai = 1 AND z.DuAnId = @DuAnId) AS SoThietBi
                FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'DIEM' AND x.DuAnId = @DuAnId AND x.TrangThai = 1 ORDER BY x.NgayCap DESC FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- thẻ QR cá nhân: danh sách (kèm token để in) ---------- */
    IF @iLenh = 'the-ds'
    BEGIN
        SET @kq = (
            SELECT CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, nl.VaiTro, nl.Khoi, RIGHT(NULLIF(LTRIM(RTRIM(t.CCCD)), N''), 4) AS CCCD4,
                   CASE WHEN @u NOT LIKE N'ns:%' THEN dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) END AS SDT,   -- 06/12: SĐT đầy đủ cho nút «Zalo» (chỉ tài khoản quản lý, không trả cho trang QR công khai)
                   th.Token, CONVERT(VARCHAR(10), th.NgayCap, 23) AS NgayCap, th.NguoiCap, CONVERT(VARCHAR(16), th.LanDungCuoi, 120) AS LanDungCuoi, th.SoLanDung,
                   CONVERT(VARCHAR(10), th.HieuLucTu, 23) AS HieuLucTu, CONVERT(VARCHAR(10), th.HetHan, 23) AS HetHan,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_THE z WHERE z.NhanSuId = t.Id AND z.TrangThai = 0 AND z.Loai = 'CANHAN') AS SoTheDaThuHoi,
                   (SELECT TOP 1 CONVERT(VARCHAR(10), z.NgayCap, 23) FROM dbo.CL_CHAMNHANH_THE z WHERE z.NhanSuId = t.Id AND z.TrangThai = 1 AND z.Loai = 'THIETBI') AS DienThoaiTu
            FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) nl
            JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
            OUTER APPLY (SELECT TOP 1 x.Token, x.NgayCap, x.NguoiCap, x.LanDungCuoi, x.SoLanDung, x.HieuLucTu, x.HetHan FROM dbo.CL_CHAMNHANH_THE x
                         WHERE x.NhanSuId = t.Id AND x.TrangThai = 1 AND x.Loai = 'CANHAN' ORDER BY x.NgayCap DESC) th
            ORDER BY t.HoTen FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    /* ---------- thẻ QR cá nhân: phát / cấp lại / thu hồi ---------- */
    IF @iLenh IN ('the-cap', 'the-thuhoi')
    BEGIN
        DECLARE @CapLai BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.CapLai')), 0), @LyDoTH NVARCHAR(300) = LEFT(JSON_VALUE(@j, '$.LyDo'), 300);
        DECLARE @ds TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @ds SELECT DISTINCT x.NhanSuId FROM OPENJSON(@j, '$.NhanSuIds') o
            CROSS APPLY (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, o.value) AS NhanSuId) x
            WHERE x.NhanSuId IN (SELECT NhanSuId FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay));
        IF NOT EXISTS (SELECT 1 FROM @ds) THROW 51316, N'Chưa chọn người thuộc nhân lực dự án.', 1;
        DECLARE @SoThuHoi INT = 0, @SoCap INT = 0;
        -- 06/12 THỜI HẠN: thẻ cấp lại giữ hạn thẻ cũ nếu còn hiệu lực; gửi kèm HieuLucTu / HetHan (CoHan = 1) thì dùng hạn gửi kèm
        DECLARE @TcCu TABLE (NhanSuId UNIQUEIDENTIFIER, HieuLucTu DATE, HetHan DATE); DECLARE @TcMoi TABLE (Id UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, HieuLucTu DATE, HetHan DATE);
        DECLARE @TcCoHan BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.CoHan')), 0), @TcTu DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.HieuLucTu')), @TcDen DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.HetHan'));
        IF @TcCoHan = 1 AND @TcDen < @TcTu THROW 51357, N'Ngày hết hạn phải sau ngày bắt đầu hiệu lực.', 1;
        BEGIN TRAN;
        IF @iLenh = 'the-thuhoi' OR @CapLai = 1
        BEGIN
            UPDATE x SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = ISNULL(@LyDoTH, CASE WHEN @CapLai = 1 THEN N'Cấp lại thẻ' ELSE N'Thu hồi' END)
            OUTPUT deleted.NhanSuId, deleted.HieuLucTu, deleted.HetHan INTO @TcCu
            FROM dbo.CL_CHAMNHANH_THE x JOIN @ds d ON d.NhanSuId = x.NhanSuId WHERE x.TrangThai = 1 AND x.Loai = 'CANHAN';
            SET @SoThuHoi = @@ROWCOUNT;
        END
        IF @iLenh = 'the-cap'
        BEGIN
            INSERT dbo.CL_CHAMNHANH_THE (Loai, NhanSuId, DuAnId, Token, NguoiCap, HieuLucTu, HetHan)
            OUTPUT inserted.Id, inserted.NhanSuId, inserted.HieuLucTu, inserted.HetHan INTO @TcMoi
            SELECT 'CANHAN', d.NhanSuId, @DuAnId, LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)), @u,
                   CASE WHEN @TcCoHan = 1 THEN @TcTu WHEN c.HetHan >= @HomNay THEN c.HieuLucTu END, CASE WHEN @TcCoHan = 1 THEN @TcDen WHEN c.HetHan >= @HomNay THEN c.HetHan END
            FROM @ds d OUTER APPLY (SELECT TOP 1 HieuLucTu, HetHan FROM @TcCu z WHERE z.NhanSuId = d.NhanSuId) c
            WHERE NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE x WHERE x.NhanSuId = d.NhanSuId AND x.TrangThai = 1 AND x.Loai = 'CANHAN');
            SET @SoCap = @@ROWCOUNT;
            INSERT dbo.CL_CHAMNHANH_THE_HAN_LS (TheId, Loai, DuAnId, NhanSuId, HanhDong, HieuLucTuCu, HetHanCu, HieuLucTu, HetHan, LyDo, Nguoi)
            SELECT m.Id, 'CANHAN', @DuAnId, m.NhanSuId, CASE WHEN c.NhanSuId IS NOT NULL THEN N'CAPLAI' ELSE N'CAPMOI' END, c.HieuLucTu, c.HetHan, m.HieuLucTu, m.HetHan,
                   LEFT(ISNULL(@LyDoTH, CASE WHEN c.NhanSuId IS NOT NULL THEN N'Cấp lại thẻ' ELSE N'Cấp thẻ có hạn' END), 300), @u
            FROM @TcMoi m OUTER APPLY (SELECT TOP 1 NhanSuId, HieuLucTu, HetHan FROM @TcCu z WHERE z.NhanSuId = m.NhanSuId) c
            WHERE c.NhanSuId IS NOT NULL OR @TcCoHan = 1;
            UPDATE x SET DuAnId = @DuAnId FROM dbo.CL_CHAMNHANH_THE x JOIN @ds d ON d.NhanSuId = x.NhanSuId WHERE x.TrangThai = 1 AND x.Loai = 'CANHAN' AND ISNULL(x.DuAnId, '00000000-0000-0000-0000-000000000000') <> @DuAnId;
        END
        COMMIT;
        SELECT (SELECT @SoCap AS SoCap, @SoThuHoi AS SoThuHoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- 06/12 THỜI HẠN QR: gia hạn / đặt / bỏ hạn mã điểm (Loai = DIEM) hoặc thẻ riêng (Loai = CANHAN + NhanSuIds); {Xem:1} = lịch sử ---------- */
    IF @iLenh = 'the-han'
    BEGIN
        DECLARE @HnLoai VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@j, '$.Loai'), 'DIEM'));
        IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Xem')), 0) = 1
        BEGIN
            SET @kq = (
                SELECT TOP 200 CONVERT(VARCHAR(16), l.ThoiGian, 120) AS ThoiGian, l.Loai, l.HanhDong, CAST(l.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.HoTen,
                       CONVERT(VARCHAR(10), l.HieuLucTuCu, 23) AS HieuLucTuCu, CONVERT(VARCHAR(10), l.HetHanCu, 23) AS HetHanCu,
                       CONVERT(VARCHAR(10), l.HieuLucTu, 23) AS HieuLucTu, CONVERT(VARCHAR(10), l.HetHan, 23) AS HetHan, l.LyDo, dbo.fn_CL_CHAMNHANH_TenNguoi(l.Nguoi) AS Nguoi
                FROM dbo.CL_CHAMNHANH_THE_HAN_LS l LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId
                WHERE l.DuAnId = @DuAnId AND (JSON_VALUE(@j, '$.Loai') IS NULL OR l.Loai = @HnLoai)
                  AND (TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId')) IS NULL OR l.NhanSuId = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId')))
                ORDER BY l.Id DESC FOR JSON PATH);
            SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
        END
        DECLARE @HnTu DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.HieuLucTu')), @HnDen DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.HetHan')),
                @HnLyDo NVARCHAR(300) = LEFT(NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N''), 300);
        IF @HnLoai NOT IN ('DIEM', 'CANHAN') THROW 51357, N'Loại mã không hợp lệ.', 1;
        IF @HnLyDo IS NULL THROW 51357, N'Nhập lý do gia hạn / đổi thời hạn.', 1;
        IF @HnDen < @HnTu THROW 51357, N'Ngày hết hạn phải sau ngày bắt đầu hiệu lực.', 1;
        DECLARE @HnDs TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        IF @HnLoai = 'DIEM'
            INSERT @HnDs SELECT Id FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'DIEM' AND DuAnId = @DuAnId AND TrangThai = 1;
        ELSE
            INSERT @HnDs SELECT x.Id FROM dbo.CL_CHAMNHANH_THE x
            WHERE x.Loai = 'CANHAN' AND x.TrangThai = 1
              AND x.NhanSuId IN (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, o.value) FROM OPENJSON(@j, '$.NhanSuIds') o)
              AND x.NhanSuId IN (SELECT NhanSuId FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay));
        IF NOT EXISTS (SELECT 1 FROM @HnDs) THROW 51357, N'Không có mã / thẻ đang dùng để đổi thời hạn (tạo mã / thẻ trước).', 1;
        BEGIN TRAN;
        UPDATE x SET HieuLucTu = @HnTu, HetHan = @HnDen
        OUTPUT inserted.Id, inserted.Loai, ISNULL(inserted.DuAnId, @DuAnId), inserted.NhanSuId, N'GIAHAN', deleted.HieuLucTu, deleted.HetHan, inserted.HieuLucTu, inserted.HetHan, @HnLyDo, @u
        INTO dbo.CL_CHAMNHANH_THE_HAN_LS (TheId, Loai, DuAnId, NhanSuId, HanhDong, HieuLucTuCu, HetHanCu, HieuLucTu, HetHan, LyDo, Nguoi)
        FROM dbo.CL_CHAMNHANH_THE x JOIN @HnDs d ON d.Id = x.Id;
        DECLARE @HnSo INT = @@ROWCOUNT;
        COMMIT;
        SELECT (SELECT @HnSo AS SoMa, CONVERT(VARCHAR(10), @HnTu, 23) AS HieuLucTu, CONVERT(VARCHAR(10), @HnDen, 23) AS HetHan FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- nhật ký chấm (kiểm soát gian lận) ---------- */
    IF @iLenh = 'log'
    BEGIN
        SET @kq = (
            SELECT TOP 300 l.Id, CONVERT(VARCHAR(19), l.ThoiGian, 120) AS ThoiGian, l.CachCham, l.KetQua, l.LyDo, COALESCE(t.HoTen, k.HoTen) AS HoTen, l.NhanSuId, l.Loai, CONVERT(VARCHAR(5), l.GioGhi, 108) AS GioGhi,
                   dbo.fn_CL_CHAMNHANH_TenNguoi(l.NguoiCham) + ISNULL(N' · ' + dbo.fn_CL_CHAMNHANH_UQ_NguoiCham(l.NguoiCham, l.DuAnId, l.ThoiGian), N'') AS NguoiCham, l.LAT AS Lat, l.LON AS Lon, l.DoChinhXacM, l.KhoangCachM, l.NgoaiPhamVi, l.ThietBiLech, l.IP, l.ThietBi,
                   CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_ANH a WHERE a.LogId = l.Id) THEN 1 ELSE 0 END AS CoAnh
            FROM dbo.CL_CHAMNHANH_LOG l LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = l.DangKyId
            WHERE l.DuAnId = @DuAnId AND (l.Ngay = @Ngay OR (l.Ngay IS NULL AND CAST(l.ThoiGian AS DATE) = @Ngay))
            ORDER BY l.Id DESC FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    ;THROW 51319, N'Lệnh không hợp lệ.', 1;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_NhanSu_MaChamCong
    @Lenh  VARCHAR(20),
    @Json  NVARCHAR(MAX) = NULL,
    @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@Json, N''), N'{}'), @u NVARCHAR(100) = NULLIF(LTRIM(RTRIM(@Nguoi)), N'');
    IF @u IS NULL OR @u LIKE N'ns:%' THROW 51901, N'Cần đăng nhập tài khoản.', 1;
    DECLARE @Q INT = CASE WHEN dbo.fn_HT_LaCeo(@u) = 1 OR @u LIKE N'he-thong:%' OR dbo.fn_HT_CoChucNang(@u, 'thongtinnhansu_machamcongcontroller') = 1 THEN 63 ELSE   -- 11/12 bản 3: job ràng buộc mã (sp_HR_NhanSu_MaRangBuoc) gọi bằng «he-thong:…»; BE luôn truyền tên đăng nhập thật
                         dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'thongtinnhansucontroller') END;
    IF @Q & 1 = 0 THROW 51902, N'Cần quyền Xem «Thông tin nhân sự».', 1;
    DECLARE @QuyenMay BIT = CASE WHEN dbo.fn_HT_LaCeo(@u) = 1 OR dbo.fn_HT_CoChucNang(@u, 'thongtinnhansu_machamcongcontroller') = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 THEN 1 ELSE 0 END;
    DECLARE @Tu35 DATETIME = DATEADD(DAY, -35, CAST(GETDATE() AS DATE));

    /* ---------- ds: mọi hồ sơ chưa xoá + tài khoản + mã máy đang nhận + lượt máy + mã cũ ---------- */
    IF @Lenh = 'ds'
    BEGIN
        -- 11/12 chiều: tên người trong phần mềm máy chấm công (ZKBIOTIME) để gợi ý gán; không đọc được thì bỏ qua
        CREATE TABLE #tm (MaMay NVARCHAR(50) PRIMARY KEY, TenMay NVARCHAR(200));
        IF DB_ID('ZKBIOTIME') IS NOT NULL
        BEGIN TRY
            EXEC sp_executesql N'INSERT #tm (MaMay, TenMay)
                SELECT LTRIM(RTRIM(CAST(e.emp_code AS NVARCHAR(50)))) COLLATE DATABASE_DEFAULT,
                       MAX(LTRIM(RTRIM(ISNULL(CAST(e.last_name AS NVARCHAR(100)), N'''') + N'' '' + ISNULL(CAST(e.first_name AS NVARCHAR(100)), N'''')))) COLLATE DATABASE_DEFAULT
                FROM ZKBIOTIME.dbo.personnel_employee e WHERE ISNULL(e.emp_code, N'''') <> N''''
                GROUP BY LTRIM(RTRIM(CAST(e.emp_code AS NVARCHAR(50))))';
        END TRY BEGIN CATCH END CATCH
        SELECT (SELECT
            Sua = CAST(CASE WHEN @Q & 4 = 4 THEN 1 ELSE 0 END AS BIT),
            QuyenMay = @QuyenMay,
            Ds = JSON_QUERY(ISNULL((
                SELECT n.Id, Ma = n.MaNhanSu, n.HoTen, Loai = n.LoaiNhanVienId, ChucVu = cv.TenChucVu, PhongBan = pb.TenGoi,
                       DangLam = CAST(ISNULL(n.IsActived, 0) AS BIT), NgayTao = CONVERT(VARCHAR(19), n.NgayTao, 126),
                       TkId = t.Id, t.UserName, MaNV = NULLIF(t.MaNV, N''), TkHoatDong = CAST(ISNULL(t.IsActived, 0) AS BIT),
                       MaMay = (SELECT STRING_AGG(m.MaMay, N', ') FROM dbo.CC_MAY_MA m WHERE m.TaiKhoanId = t.Id),
                       KhongDungMay = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.CC_MAY_KHONGDUNG k WHERE k.TaiKhoanId = t.Id) THEN 1 ELSE 0 END AS BIT),
                       LuotCuoi = (SELECT CONVERT(VARCHAR(16), MAX(l.ThoiGian), 126) FROM dbo.CC_MAY_LUOTCHAM l WHERE l.TaiKhoanId = t.Id),
                       Luot35 = (SELECT COUNT(*) FROM dbo.CC_MAY_LUOTCHAM l WHERE l.TaiKhoanId = t.Id AND l.ThoiGian >= @Tu35),
                       MaCu = (SELECT STRING_AGG(x.MaCu, N', ') FROM (SELECT DISTINCT h.MaCu FROM dbo.HR_NHANSU_MACU h
                                WHERE h.NhanSuId = n.Id AND h.PhucHoiLuc IS NULL AND ISNULL(h.MaCu, N'') <> N'' AND h.MaCu <> ISNULL(n.MaNhanSu, N'')) x),
                       -- 11/12 demo PROD: mã theo NHÓM CỐ ĐỊNH (HR_NHANSU_DINHDANH, cùng công thức trigger) — cờ «giữ mã» → mã hiện tại là đúng
                       NhomCoDinh = dd.Nhom,
                       MaQC = CASE WHEN dd.NhanSuId IS NULL THEN NULL WHEN dd.GiuLuc IS NOT NULL AND ISNULL(CAST(dd.GiuChucVuId AS VARCHAR(36)), '') = ISNULL(CAST(n.ChucVuId AS VARCHAR(36)), '')
                                        AND ISNULL(dd.GiuLoai, -1) = ISNULL(n.LoaiNhanVienId, -1) THEN n.MaNhanSu
                                   ELSE dbo.fn_HR_MaNhanSu_TienToNhom(dd.Nhom, n.ChucVuId) + dd.Duoi END
                FROM dbo.THONGTINNHANSU n
                LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = n.ChucVuId
                LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = n.PhongBanId
                LEFT JOIN dbo.HR_NHANSU_DINHDANH dd ON dd.NhanSuId = n.Id
                OUTER APPLY (SELECT TOP 1 a.Id, a.UserName, a.MaNV, a.IsActived FROM dbo.TAIKHOAN a
                             WHERE a.NhanSuId = n.Id AND ISNULL(a.IsDeleted, 0) = 0) t
                WHERE ISNULL(n.IsDeleted, 0) = 0
                ORDER BY n.NgayTao, n.Id
                FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')),
            -- mã của hồ sơ đã xoá + mã cũ trong lịch sử: không cấp lại cho người khác (tránh ghép nhầm dữ liệu cũ)
            MaGiu = JSON_QUERY(ISNULL((SELECT DISTINCT Ma = LOWER(x.Ma) FROM (
                        SELECT Ma = n.MaNhanSu FROM dbo.THONGTINNHANSU n WHERE ISNULL(n.IsDeleted, 0) = 1 AND ISNULL(n.MaNhanSu, N'') <> N''
                        UNION ALL SELECT h.MaCu FROM dbo.HR_NHANSU_MACU h WHERE ISNULL(h.MaCu, N'') <> N''
                        UNION ALL SELECT m.MaMay FROM dbo.CC_MAY_MA m) x FOR JSON PATH), N'[]')),
            -- mã máy chấm công có lượt nhưng chưa gắn người (gán bằng lệnh sẵn có ctytd-may-gan)
            MayChuaGan = JSON_QUERY(ISNULL((SELECT l.MaMay, TenMay = MAX(NULLIF(tm.TenMay, N'')), SoLuot = COUNT(*),
                               LuotDau = CONVERT(VARCHAR(16), MIN(l.ThoiGian), 126), LuotCuoi = CONVERT(VARCHAR(16), MAX(l.ThoiGian), 126)
                        FROM dbo.CC_MAY_LUOTCHAM l LEFT JOIN #tm tm ON tm.MaMay = l.MaMay
                        WHERE l.TrangThai = 'CHUAGAN' GROUP BY l.MaMay ORDER BY COUNT(*) DESC FOR JSON PATH), N'[]')),
            -- mã máy đang gán tay (để sửa / bỏ tại chỗ) kèm tên bên máy
            MaMayDs = JSON_QUERY(ISNULL((SELECT m.MaMay, TkId = m.TaiKhoanId, TenMay = NULLIF(tm.TenMay, N''), m.NguoiGan, NgayGan = CONVERT(VARCHAR(16), m.NgayGan, 126)
                        FROM dbo.CC_MAY_MA m LEFT JOIN #tm tm ON tm.MaMay = m.MaMay FOR JSON PATH), N'[]'))
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- ls: lịch sử đổi mã theo lần ---------- */
    IF @Lenh = 'ls'
    BEGIN
        SELECT (SELECT TOP 50 h.LanId, Nguoi = MIN(h.Nguoi), Ngay = CONVERT(VARCHAR(16), MIN(h.Ngay), 126), SoNguoi = COUNT(*),
                       SoMaMay = SUM(sm.So),
                       PhucHoiLuc = CONVERT(VARCHAR(16), MAX(h.PhucHoiLuc), 126), PhucHoiNguoi = MAX(h.PhucHoiNguoi), LyDo = MAX(h.LyDo),
                       ViDu = (SELECT STRING_AGG(v.Dong, N' · ') FROM (SELECT TOP 5 Dong = ISNULL(h2.MaCu, N'(trống)') + N' → ' + ISNULL(h2.MaMoi, N'')
                                FROM dbo.HR_NHANSU_MACU h2 WHERE h2.LanId = h.LanId ORDER BY h2.Id) v)
                FROM dbo.HR_NHANSU_MACU h CROSS APPLY (SELECT So = COUNT(*) FROM OPENJSON(ISNULL(h.MaMayThem, N'[]'))) sm
                GROUP BY h.LanId ORDER BY MIN(h.Ngay) DESC
                FOR JSON PATH) AS Json;
        RETURN;
    END

    /* ---------- may-bo: bỏ gán một mã máy { MaMay } (11/12 chiều) ---------- */
    IF @Lenh = 'may-bo'
    BEGIN
        IF NOT (dbo.fn_HT_LaCeo(@u) = 1 OR dbo.fn_HT_CoChucNang(@u, 'thongtinnhansu_machamcongcontroller') = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0)
            THROW 51910, N'Cần quyền Sửa / Duyệt «Quản lý chấm công» để bỏ gán mã máy chấm công.', 1;
        DECLARE @MaBo NVARCHAR(50) = LTRIM(RTRIM(JSON_VALUE(@j, '$.MaMay'))), @TkBo UNIQUEIDENTIFIER;
        SELECT @TkBo = TaiKhoanId FROM dbo.CC_MAY_MA WHERE MaMay = @MaBo;
        IF @TkBo IS NULL THROW 51911, N'Mã máy này chưa gán cho ai.', 1;
        SET XACT_ABORT ON; BEGIN TRAN;
            DELETE dbo.CC_MAY_MA WHERE MaMay = @MaBo;
            INSERT dbo.CC_MAY_MA_LS (MaMay, TaiKhoanCu, TaiKhoanMoi, Nguoi, Ngay) VALUES (@MaBo, @TkBo, NULL, @u, GETDATE());
        COMMIT;
        SELECT (SELECT MaMay = @MaBo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @Lenh NOT IN ('ap', 'phuchoi') THROW 51903, N'Lệnh không hợp lệ.', 1;
    IF @Q & 4 = 0 THROW 51904, N'Cần quyền Sửa «Thông tin nhân sự» để đổi mã nhân sự.', 1;

    /* ---------- ap: đổi mã một lô { Ds:[{Id, MaMoi}], LyDo } ---------- */
    IF @Lenh = 'ap'
    BEGIN
        CREATE TABLE #d (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, MaMoi NVARCHAR(50), MaCu NVARCHAR(50), TkId UNIQUEIDENTIFIER, MaNVCu NVARCHAR(100), MaMayThem NVARCHAR(MAX));
        INSERT #d (NhanSuId, MaMoi)
        SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(v.value, '$.Id')), LTRIM(RTRIM(JSON_VALUE(v.value, '$.MaMoi')))
        FROM OPENJSON(@j, '$.Ds') v
        WHERE TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(v.value, '$.Id')) IS NOT NULL;
        IF NOT EXISTS (SELECT 1 FROM #d) THROW 51905, N'Chưa chọn người cần đổi mã.', 1;
        IF (SELECT COUNT(*) FROM #d) > 1000 THROW 51906, N'Mỗi lần đổi tối đa 1.000 người.', 1;
        DECLARE @sai NVARCHAR(400) = (SELECT TOP 1 ISNULL(MaMoi, N'(trống)') FROM #d
            WHERE ISNULL(MaMoi, N'') = N'' OR LEN(MaMoi) > 50 OR MaMoi LIKE N'%[^A-Za-z0-9_]%'
               OR NOT (MaMoi LIKE N'NS01[_]NS[_]_%' OR MaMoi LIKE N'NS01[_]_%' OR MaMoi LIKE N'NS02[_]CTV[_]_%' OR MaMoi LIKE N'NS04[_]_%'));
        IF @sai IS NOT NULL BEGIN SET @sai = N'Mã «' + @sai + N'» sai quy cách (NS01_NS_… / NS01_… / NS02_CTV_… / NS04_…, chỉ chữ không dấu, số, «_»).'; THROW 51907, @sai, 1; END
        SET @sai = (SELECT TOP 1 MaMoi FROM #d GROUP BY MaMoi HAVING COUNT(*) > 1);
        IF @sai IS NOT NULL BEGIN SET @sai = N'Mã «' + @sai + N'» bị đặt cho hơn một người trong lô.'; THROW 51908, @sai, 1; END

        UPDATE d SET MaCu = n.MaNhanSu, TkId = t.Id, MaNVCu = t.MaNV
        FROM #d d JOIN dbo.THONGTINNHANSU n ON n.Id = d.NhanSuId AND ISNULL(n.IsDeleted, 0) = 0
        OUTER APPLY (SELECT TOP 1 a.Id, a.MaNV FROM dbo.TAIKHOAN a WHERE a.NhanSuId = n.Id AND ISNULL(a.IsDeleted, 0) = 0) t;
        DELETE #d WHERE NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n WHERE n.Id = #d.NhanSuId AND ISNULL(n.IsDeleted, 0) = 0);
        DELETE #d WHERE ISNULL(MaCu, N'') = MaMoi COLLATE DATABASE_DEFAULT AND ISNULL(MaNVCu, MaMoi) = MaMoi COLLATE DATABASE_DEFAULT;   -- đã đúng
        IF NOT EXISTS (SELECT 1 FROM #d) BEGIN SELECT (SELECT SoDoi = 0, SoMaMay = 0 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN; END

        -- mã mới không được trùng: hồ sơ khác (sau khi đổi), hồ sơ đã xoá, mã cũ trong lịch sử của người khác, mã máy đã gán người khác
        SET @sai = (SELECT TOP 1 d.MaMoi + N' (' + n.HoTen + N')' FROM #d d JOIN dbo.THONGTINNHANSU n ON n.MaNhanSu = d.MaMoi AND n.Id <> d.NhanSuId
                    WHERE NOT EXISTS (SELECT 1 FROM #d d2 WHERE d2.NhanSuId = n.Id AND d2.MaMoi <> d.MaMoi));
        IF @sai IS NOT NULL BEGIN SET @sai = N'Mã ' + @sai + N' đã có người dùng (kể cả hồ sơ đã xoá).'; THROW 51909, @sai, 1; END
        SET @sai = (SELECT TOP 1 d.MaMoi FROM #d d JOIN dbo.HR_NHANSU_MACU h ON h.MaCu = d.MaMoi AND h.NhanSuId <> d.NhanSuId AND h.PhucHoiLuc IS NULL);
        IF @sai IS NOT NULL BEGIN SET @sai = N'Mã «' + @sai + N'» là mã cũ của người khác — không cấp lại để tránh ghép nhầm dữ liệu cũ.'; THROW 51910, @sai, 1; END
        SET @sai = (SELECT TOP 1 d.MaMoi FROM #d d JOIN dbo.CC_MAY_MA m ON m.MaMay = d.MaMoi AND (d.TkId IS NULL OR m.TaiKhoanId <> d.TkId));
        IF @sai IS NOT NULL BEGIN SET @sai = N'Mã «' + @sai + N'» đang là mã máy chấm công của người khác.'; THROW 51911, @sai, 1; END
        SET @sai = (SELECT TOP 1 d.MaMoi FROM #d d JOIN dbo.TAIKHOAN a ON a.MaNV = d.MaMoi AND ISNULL(a.IsDeleted, 0) = 0 AND (d.TkId IS NULL OR a.Id <> d.TkId)
                    WHERE NOT EXISTS (SELECT 1 FROM #d d2 WHERE d2.TkId = a.Id));
        IF @sai IS NOT NULL BEGIN SET @sai = N'Mã «' + @sai + N'» đang là mã nhân viên (MaNV) của tài khoản khác.'; THROW 51912, @sai, 1; END

        -- mã cũ giữ cho máy chấm công: MaNV cũ + MaNhanSu cũ của người có tài khoản, chưa gán, không trùng hồ sơ / tài khoản khác
        CREATE TABLE #may (MaMay NVARCHAR(100) PRIMARY KEY, TkId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER);
        INSERT #may (MaMay, TkId, NhanSuId)
        SELECT x.Ma, MIN(CAST(x.TkId AS VARCHAR(36))), MIN(CAST(x.NhanSuId AS VARCHAR(36)))
        FROM (SELECT Ma = LTRIM(RTRIM(d.MaNVCu)), d.TkId, d.NhanSuId, d.MaMoi FROM #d d WHERE d.TkId IS NOT NULL
              UNION SELECT LTRIM(RTRIM(d.MaCu)), d.TkId, d.NhanSuId, d.MaMoi FROM #d d WHERE d.TkId IS NOT NULL) x
        WHERE ISNULL(x.Ma, N'') NOT IN (N'', N'-') AND x.Ma <> x.MaMoi
          AND NOT EXISTS (SELECT 1 FROM dbo.CC_MAY_MA m WHERE m.MaMay = x.Ma)
          AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n WHERE n.MaNhanSu = x.Ma AND n.Id <> x.NhanSuId AND ISNULL(n.IsDeleted, 0) = 0)
          AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.MaNV = x.Ma AND a.Id <> x.TkId AND ISNULL(a.IsDeleted, 0) = 0)
        GROUP BY x.Ma
        HAVING COUNT(DISTINCT x.TkId) = 1;
        UPDATE #d SET MaMayThem = (SELECT N'[' + STRING_AGG(N'"' + STRING_ESCAPE(m.MaMay, 'json') + N'"', N',') + N']' FROM #may m WHERE m.NhanSuId = #d.NhanSuId);

        DECLARE @Lan UNIQUEIDENTIFIER = NEWID(), @Ld NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N''), @Bay DATETIME = GETDATE();
        SET XACT_ABORT ON;
        BEGIN TRAN;
            INSERT dbo.HR_NHANSU_MACU (LanId, NhanSuId, MaCu, MaMoi, TaiKhoanId, MaNVCu, MaNVMoi, MaMayThem, LyDo, Nguoi, Ngay)
            SELECT @Lan, d.NhanSuId, d.MaCu, d.MaMoi, d.TkId, d.MaNVCu, CASE WHEN d.TkId IS NULL THEN NULL ELSE d.MaMoi END, d.MaMayThem,
                   ISNULL(@Ld, N'Đổi mã theo quy cách'), @u, @Bay
            FROM #d d;
            INSERT dbo.CC_MAY_MA (MaMay, TaiKhoanId, NguoiGan, NgayGan) SELECT m.MaMay, m.TkId, @u, @Bay FROM #may m;
            INSERT dbo.CC_MAY_MA_LS (MaMay, TaiKhoanCu, TaiKhoanMoi, Nguoi, Ngay) SELECT m.MaMay, NULL, m.TkId, @u + N' (giữ mã cũ khi đổi mã NS)', @Bay FROM #may m;
            UPDATE n SET MaNhanSu = d.MaMoi, NgaySua = @Bay, NguoiSua = @u FROM dbo.THONGTINNHANSU n JOIN #d d ON d.NhanSuId = n.Id;
            UPDATE a SET MaNV = d.MaMoi FROM dbo.TAIKHOAN a JOIN #d d ON d.TkId = a.Id;
            UPDATE c SET MaNhanSu = d.MaMoi FROM dbo.CHINHLY_DULIEUCHAMCONG c JOIN #d d ON d.NhanSuId = c.NhanSuId;
            -- chốt chặn cuối: không để hai hồ sơ chưa xoá cùng mã
            IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n JOIN #d d ON d.MaMoi = n.MaNhanSu WHERE ISNULL(n.IsDeleted, 0) = 0 GROUP BY n.MaNhanSu HAVING COUNT(*) > 1)
                THROW 51913, N'Sau khi đổi có hai hồ sơ trùng mã — đã huỷ cả lô.', 1;
        COMMIT;
        SELECT (SELECT LanId = @Lan, SoDoi = (SELECT COUNT(*) FROM #d), SoMaMay = (SELECT COUNT(*) FROM #may),
                       SoTaiKhoan = (SELECT COUNT(*) FROM #d WHERE TkId IS NOT NULL)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- phuchoi: trả lại mã cũ của một lần (chỉ dòng chưa bị đổi tiếp) ---------- */
    IF @Lenh = 'phuchoi'
    BEGIN
        DECLARE @LanP UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.LanId')), @Bp DATETIME = GETDATE();
        IF @LanP IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MACU WHERE LanId = @LanP AND PhucHoiLuc IS NULL) THROW 51914, N'Không có lần đổi mã cần phục hồi.', 1;
        CREATE TABLE #p (Id BIGINT PRIMARY KEY, NhanSuId UNIQUEIDENTIFIER, MaCu NVARCHAR(50), MaMoi NVARCHAR(50), TkId UNIQUEIDENTIFIER, MaNVCu NVARCHAR(100), MaMayThem NVARCHAR(MAX));
        INSERT #p SELECT h.Id, h.NhanSuId, h.MaCu, h.MaMoi, h.TaiKhoanId, h.MaNVCu, h.MaMayThem
        FROM dbo.HR_NHANSU_MACU h JOIN dbo.THONGTINNHANSU n ON n.Id = h.NhanSuId AND n.MaNhanSu = h.MaMoi
        WHERE h.LanId = @LanP AND h.PhucHoiLuc IS NULL;
        -- mã cũ đã bị người khác lấy → không trả được dòng đó
        DELETE p FROM #p p WHERE ISNULL(p.MaCu, N'') <> N'' AND EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n WHERE n.MaNhanSu = p.MaCu AND n.Id <> p.NhanSuId AND ISNULL(n.IsDeleted, 0) = 0);
        SET XACT_ABORT ON;
        BEGIN TRAN;
            UPDATE n SET MaNhanSu = p.MaCu, NgaySua = @Bp, NguoiSua = @u FROM dbo.THONGTINNHANSU n JOIN #p p ON p.NhanSuId = n.Id;
            UPDATE a SET MaNV = p.MaNVCu FROM dbo.TAIKHOAN a JOIN #p p ON p.TkId = a.Id AND a.MaNV = p.MaMoi;
            UPDATE c SET MaNhanSu = p.MaCu FROM dbo.CHINHLY_DULIEUCHAMCONG c JOIN #p p ON p.NhanSuId = c.NhanSuId;
            INSERT dbo.CC_MAY_MA_LS (MaMay, TaiKhoanCu, TaiKhoanMoi, Nguoi, Ngay)
            SELECT m.MaMay, m.TaiKhoanId, NULL, @u + N' (phục hồi đổi mã NS)', @Bp
            FROM dbo.CC_MAY_MA m JOIN #p p ON m.TaiKhoanId = p.TkId CROSS APPLY OPENJSON(ISNULL(p.MaMayThem, N'[]')) x WHERE m.MaMay = x.[value];
            DELETE m FROM dbo.CC_MAY_MA m JOIN #p p ON m.TaiKhoanId = p.TkId CROSS APPLY OPENJSON(ISNULL(p.MaMayThem, N'[]')) x WHERE m.MaMay = x.[value];
            UPDATE h SET PhucHoiLuc = @Bp, PhucHoiNguoi = @u FROM dbo.HR_NHANSU_MACU h JOIN #p p ON p.Id = h.Id;
        COMMIT;
        SELECT (SELECT SoPhucHoi = (SELECT COUNT(*) FROM #p),
                       SoBoQua = (SELECT COUNT(*) FROM dbo.HR_NHANSU_MACU h WHERE h.LanId = @LanP AND h.PhucHoiLuc IS NULL)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
END
GO

/* ======================= 5. SP ràng buộc ======================= */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NhanSu_MaRangBuoc
    @Lenh     VARCHAR(20),
    @Json     NVARCHAR(MAX) = NULL,
    @Nguoi    NVARCHAR(100) = NULL,
    @ThuKhong BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@Json, N''), N'{}'), @u NVARCHAR(100) = NULLIF(LTRIM(RTRIM(@Nguoi)), N'');
    IF @u IS NULL OR @u LIKE N'ns:%' THROW 51920, N'Cần đăng nhập tài khoản.', 1;
    DECLARE @HeThong BIT = CASE WHEN @u LIKE N'he-thong:%' THEN 1 ELSE 0 END;
    DECLARE @LaQT BIT = CASE WHEN @HeThong = 1 OR dbo.fn_HT_LaQuanTriHeThong(@u) = 1 OR ISNULL(dbo.fn_HT_LaCeo(@u), 0) = 1 OR dbo.fn_HT_CoChucNang(@u, 'thongtinnhansu_machamcongcontroller') = 1 THEN 1 ELSE 0 END;
    DECLARE @Q INT = CASE WHEN @LaQT = 1 THEN 63 ELSE ISNULL(dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'thongtinnhansucontroller'), 0) END;
    DECLARE @QuyenMay BIT = CASE WHEN @LaQT = 1 OR ISNULL(dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller'), 0) & 20 <> 0 THEN 1 ELSE 0 END;
    DECLARE @Nay DATE = CAST(GETDATE() AS DATE), @Bay DATETIME = GETDATE(), @e NVARCHAR(500);
    DECLARE @Id UNIQUEIDENTIFIER, @LyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N'');

    /* ---------- khoitao: dựng sổ từ dữ liệu hiện có (chỉ thêm dòng còn thiếu; chạy lại không trùng) ---------- */
    IF @Lenh = 'khoitao'
    BEGIN
        IF @LaQT = 0 THROW 51921, N'Chỉ quản trị.', 1;
        -- 1. sổ sở hữu: hồ sơ chưa xoá > lịch sử đổi mã > hồ sơ đã xoá (mới nhất)
        ;WITH x AS (
            SELECT Ma = n.MaNhanSu, NhanSuId = n.Id, Uu = 1, Ngay = n.NgaySua FROM dbo.THONGTINNHANSU n WHERE n.IsDeleted = 0 AND ISNULL(n.MaNhanSu, N'') <> N''
            UNION ALL SELECT h.MaMoi, h.NhanSuId, 2, h.Ngay FROM dbo.HR_NHANSU_MACU h WHERE ISNULL(h.MaMoi, N'') <> N''
            UNION ALL SELECT h.MaCu, h.NhanSuId, 2, h.Ngay FROM dbo.HR_NHANSU_MACU h WHERE ISNULL(h.MaCu, N'') <> N''
            UNION ALL SELECT n.MaNhanSu, n.Id, 3, n.NgaySua FROM dbo.THONGTINNHANSU n WHERE n.IsDeleted = 1 AND ISNULL(n.MaNhanSu, N'') <> N''),
        y AS (SELECT *, r = ROW_NUMBER() OVER (PARTITION BY Ma ORDER BY Uu, Ngay DESC) FROM x)
        INSERT dbo.HR_NHANSU_MA_SOHUU (Ma, NhanSuId, Nguon)
        SELECT y.Ma, y.NhanSuId, 'khoitao' FROM y WHERE y.r = 1 AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_SOHUU s WHERE s.Ma = y.Ma);
        -- 2. định danh: hồ sơ chưa xoá có mã đúng quy cách (đuôi chưa ai giữ)
        ;WITH c AS (SELECT n.Id, Nhom = dbo.fn_HR_NhomNS_TheoMa(n.MaNhanSu), Duoi = dbo.fn_HR_MaNhanSu_DuoiCuaMa(n.MaNhanSu),
                           r = ROW_NUMBER() OVER (PARTITION BY dbo.fn_HR_MaNhanSu_DuoiCuaMa(n.MaNhanSu) ORDER BY n.NgayTao)
                    FROM dbo.THONGTINNHANSU n WHERE n.IsDeleted = 0 AND dbo.fn_HR_NhomNS_TheoMa(n.MaNhanSu) IS NOT NULL)
        INSERT dbo.HR_NHANSU_DINHDANH (NhanSuId, Nhom, Duoi, Nguoi)
        SELECT c.Id, c.Nhom, c.Duoi, @u FROM c
        WHERE c.r = 1 AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DINHDANH d WHERE d.NhanSuId = c.Id OR d.Duoi = c.Duoi);
        -- 3. dòng thời gian mã NS: theo lịch sử đổi mã (chưa phục hồi), mã đầu từ ngày vào công ty
        ;WITH ev AS (SELECT h.NhanSuId, h.MaCu, h.MaMoi, h.LanId, Ngay = CAST(h.Ngay AS DATE),
                            r = ROW_NUMBER() OVER (PARTITION BY h.NhanSuId ORDER BY h.Ngay, h.Id),
                            k = COUNT(*) OVER (PARTITION BY h.NhanSuId)
                     FROM dbo.HR_NHANSU_MACU h WHERE h.PhucHoiLuc IS NULL),
        seg AS (
            SELECT e.NhanSuId, Ma = e.MaCu, Tu = CAST(ISNULL(n.NgayVaoCty, n.NgayTao) AS DATE), Den = DATEADD(DAY, -1, e.Ngay), LanId = CAST(NULL AS UNIQUEIDENTIFIER)
            FROM ev e JOIN dbo.THONGTINNHANSU n ON n.Id = e.NhanSuId WHERE e.r = 1 AND ISNULL(e.MaCu, N'') <> N''
            UNION ALL
            SELECT e.NhanSuId, e.MaMoi, e.Ngay, (SELECT DATEADD(DAY, -1, e2.Ngay) FROM ev e2 WHERE e2.NhanSuId = e.NhanSuId AND e2.r = e.r + 1), e.LanId
            FROM ev e)
        INSERT dbo.HR_NHANSU_MA_HIEULUC (NhanSuId, Ma, TuNgay, DenNgay, LanId, Nguon)
        SELECT s.NhanSuId, s.Ma, s.Tu, s.Den, s.LanId, N'khởi tạo theo lịch sử đổi mã'
        FROM seg s
        WHERE (s.Den IS NULL OR s.Den >= s.Tu)
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_HIEULUC h WHERE h.NhanSuId = s.NhanSuId);
        -- hồ sơ chưa có dòng nào: mã hiện tại từ ngày vào công ty
        INSERT dbo.HR_NHANSU_MA_HIEULUC (NhanSuId, Ma, TuNgay, Nguon)
        SELECT n.Id, n.MaNhanSu, CAST(ISNULL(n.NgayVaoCty, n.NgayTao) AS DATE), N'khởi tạo (mã hiện tại)'
        FROM dbo.THONGTINNHANSU n
        WHERE n.IsDeleted = 0 AND ISNULL(n.MaNhanSu, N'') <> N''
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_HIEULUC h WHERE h.NhanSuId = n.Id AND h.HuyLuc IS NULL);
        -- 4. mã máy đang gán → khoảng từ đầu (chưa ai khác từng giữ mã đó)
        INSERT dbo.CC_MAY_MA_HIEULUC (MaMay, TaiKhoanId, TuLuc, Nguon, NgayTao)
        SELECT m.MaMay, m.TaiKhoanId, '1900-01-01', ISNULL(m.NguoiGan, N'') + N' (khởi tạo)', m.NgayGan
        FROM dbo.CC_MAY_MA m
        WHERE NOT EXISTS (SELECT 1 FROM dbo.CC_MAY_MA_HIEULUC h WHERE h.MaMay = m.MaMay AND h.HuyLuc IS NULL);
        SELECT (SELECT SoHuu = (SELECT COUNT(*) FROM dbo.HR_NHANSU_MA_SOHUU), DinhDanh = (SELECT COUNT(*) FROM dbo.HR_NHANSU_DINHDANH),
                       HieuLuc = (SELECT COUNT(*) FROM dbo.HR_NHANSU_MA_HIEULUC WHERE HuyLuc IS NULL),
                       MayHieuLuc = (SELECT COUNT(*) FROM dbo.CC_MAY_MA_HIEULUC WHERE HuyLuc IS NULL)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @Q & 1 = 0 AND @QuyenMay = 0 THROW 51922, N'Cần quyền Xem «Thông tin nhân sự».', 1;

    /* ---------- kiem: ràng buộc vi phạm (chỉ đọc) ---------- */
    IF @Lenh = 'kiem'
    BEGIN
        CREATE TABLE #k (Loai VARCHAR(30), NhanSuId UNIQUEIDENTIFIER NULL, HoTen NVARCHAR(300) NULL, Ma NVARCHAR(100) NULL, ChiTiet NVARCHAR(600) NULL);
        INSERT #k SELECT 'TRUNG_MA', n.Id, n.HoTen, n.MaNhanSu, N'Mã trùng hồ sơ khác' FROM dbo.THONGTINNHANSU n
            WHERE n.IsDeleted = 0 AND EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n2 WHERE n2.MaNhanSu = n.MaNhanSu AND n2.Id <> n.Id AND n2.IsDeleted = 0);
        INSERT #k SELECT 'MANV_LECH', n.Id, n.HoTen, n.MaNhanSu, N'Tài khoản ' + a.UserName + N' có MaNV «' + ISNULL(a.MaNV, N'') + N'»'
            FROM dbo.TAIKHOAN a JOIN dbo.THONGTINNHANSU n ON n.Id = a.NhanSuId
            WHERE ISNULL(a.IsDeleted, 0) = 0 AND n.IsDeleted = 0 AND ISNULL(a.MaNV, N'') <> ISNULL(n.MaNhanSu, N'');
        INSERT #k SELECT 'SAI_QUYCACH', n.Id, n.HoTen, n.MaNhanSu, N'Mã không theo quy cách NS01_ / NS01_NS_ / NS02_CTV_ / NS04_'
            FROM dbo.THONGTINNHANSU n WHERE n.IsDeleted = 0 AND dbo.fn_HR_NhomNS_TheoMa(n.MaNhanSu) IS NULL;
        INSERT #k SELECT 'CHUA_DINHDANH', n.Id, n.HoTen, n.MaNhanSu, N'Chưa ghi nhóm / đuôi cố định (job sẽ ghi nếu mã đúng quy cách và đuôi chưa ai giữ)'
            FROM dbo.THONGTINNHANSU n WHERE n.IsDeleted = 0 AND dbo.fn_HR_NhomNS_TheoMa(n.MaNhanSu) IS NOT NULL
              AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DINHDANH d WHERE d.NhanSuId = n.Id);
        INSERT #k SELECT 'LECH_NHOM', n.Id, n.HoTen, n.MaNhanSu,
                N'Nhóm cố định ' + d.Nhom + N' nhưng loại nhân viên / chức vụ hiện tại là nhóm ' + dbo.fn_HR_NhomNS_HoSo(n.LoaiNhanVienId, n.ChucVuId)
                + N' — quản trị xác nhận «Đổi nhóm» (có lý do) hoặc sửa lại hồ sơ'
            FROM dbo.THONGTINNHANSU n JOIN dbo.HR_NHANSU_DINHDANH d ON d.NhanSuId = n.Id
            WHERE n.IsDeleted = 0 AND dbo.fn_HR_NhomNS_HoSo(n.LoaiNhanVienId, n.ChucVuId) <> d.Nhom;
        INSERT #k SELECT CASE WHEN d.GiuLuc IS NOT NULL AND ISNULL(CAST(d.GiuChucVuId AS VARCHAR(36)), '') = ISNULL(CAST(n.ChucVuId AS VARCHAR(36)), '')
                               AND ISNULL(d.GiuLoai, -1) = ISNULL(n.LoaiNhanVienId, -1) THEN 'GIU_MA' ELSE 'CHO_DOI_MA' END,
                n.Id, n.HoTen, n.MaNhanSu, N'Theo chức danh / nhóm phải là ' + m.MaDung
            FROM dbo.THONGTINNHANSU n JOIN dbo.HR_NHANSU_DINHDANH d ON d.NhanSuId = n.Id
            CROSS APPLY (SELECT MaDung = dbo.fn_HR_MaNhanSu_TienToNhom(d.Nhom, n.ChucVuId) + d.Duoi) m
            WHERE n.IsDeleted = 0 AND n.MaNhanSu <> m.MaDung AND ISNULL(dbo.fn_HR_NhomNS_HoSo(n.LoaiNhanVienId, n.ChucVuId), d.Nhom) = d.Nhom;
        INSERT #k SELECT 'DOI_NGOAI_LUONG', n.Id, n.HoTen, n.MaNhanSu, N'Mã hồ sơ khác dòng thời gian (' + h.Ma + N') — đổi không qua luồng đổi mã'
            FROM dbo.THONGTINNHANSU n JOIN dbo.HR_NHANSU_MA_HIEULUC h ON h.NhanSuId = n.Id AND h.DenNgay IS NULL AND h.HuyLuc IS NULL
            WHERE n.IsDeleted = 0 AND h.Ma <> ISNULL(n.MaNhanSu, N'');
        INSERT #k SELECT 'MA_NGUOI_KHAC', n.Id, n.HoTen, n.MaNhanSu, N'Mã thuộc hồ sơ khác trong sổ sở hữu (' + ISNULL(o.HoTen, N'?') + N', ' + CASE WHEN o.IsDeleted = 1 THEN N'đã xoá' ELSE N'đang dùng' END + N')'
            FROM dbo.THONGTINNHANSU n JOIN dbo.HR_NHANSU_MA_SOHUU s ON s.Ma = n.MaNhanSu AND s.NhanSuId <> n.Id
            LEFT JOIN dbo.THONGTINNHANSU o ON o.Id = s.NhanSuId WHERE n.IsDeleted = 0;
        INSERT #k SELECT 'MAY_CHONG', NULL, NULL, a.MaMay, N'Hai khoảng hiệu lực chồng nhau' FROM dbo.CC_MAY_MA_HIEULUC a
            JOIN dbo.CC_MAY_MA_HIEULUC b ON b.MaMay = a.MaMay AND b.Id > a.Id AND b.HuyLuc IS NULL
            WHERE a.HuyLuc IS NULL AND a.TuLuc < ISNULL(b.DenLuc, '9999-12-31') AND b.TuLuc < ISNULL(a.DenLuc, '9999-12-31');
        INSERT #k SELECT 'MAY_KHONG_KHOP', NULL, NULL, m.MaMay, N'Mã máy đang dùng (CC_MAY_MA) không có khoảng hiệu lực mở cùng người'
            FROM dbo.CC_MAY_MA m WHERE NOT EXISTS (SELECT 1 FROM dbo.CC_MAY_MA_HIEULUC h WHERE h.MaMay = m.MaMay AND h.TaiKhoanId = m.TaiKhoanId AND h.DenLuc IS NULL AND h.HuyLuc IS NULL);
        INSERT #k SELECT 'LUOT_MOCOI', NULL, NULL, l.MaMay, CAST(COUNT(*) AS NVARCHAR(10)) + N' lượt «đã ghi» nhưng dòng chấm công đã mất / khác người'
            FROM dbo.CC_MAY_LUOTCHAM l LEFT JOIN dbo.CHAMCONG c ON c.Id = l.ChamCongId AND ISNULL(c.IsDeleted, 0) = 0
            WHERE l.TrangThai = 'GHI' AND (c.Id IS NULL OR c.NhanVienId <> l.TaiKhoanId) GROUP BY l.MaMay;
        INSERT #k SELECT 'LUOT_LECH_HIEULUC', NULL, NULL, l.MaMay, CAST(COUNT(*) AS NVARCHAR(10)) + N' lượt «đã ghi» cho người khác chủ mã máy tại thời điểm chấm'
            FROM dbo.CC_MAY_LUOTCHAM l CROSS APPLY (SELECT Tk = dbo.fn_CC_May_NguoiTaiLuc(l.MaMay, l.ThoiGian)) x
            WHERE l.TrangThai = 'GHI' AND x.Tk IS NOT NULL AND x.Tk <> l.TaiKhoanId GROUP BY l.MaMay;
        SELECT (SELECT
            Dem = JSON_QUERY(ISNULL((SELECT Loai, So = COUNT(*) FROM #k GROUP BY Loai FOR JSON PATH), N'[]')),
            Ds = JSON_QUERY(ISNULL((SELECT TOP 500 * FROM #k ORDER BY Loai, HoTen FOR JSON PATH), N'[]')),
            MayChuaGan = (SELECT COUNT(DISTINCT MaMay) FROM dbo.CC_MAY_LUOTCHAM WHERE TrangThai = 'CHUAGAN'),
            QuanTri = @LaQT, QuyenMay = @QuyenMay
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- ls-nguoi: lịch sử một người ---------- */
    IF @Lenh = 'ls-nguoi'
    BEGIN
        SET @Id = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
        IF @Id IS NULL THROW 51923, N'Thiếu người.', 1;
        SELECT (SELECT
            n.HoTen, Ma = n.MaNhanSu, d.Nhom, d.Duoi, ChucVu = cv.TenChucVu, Loai = n.LoaiNhanVienId,
            NhomHoSo = dbo.fn_HR_NhomNS_HoSo(n.LoaiNhanVienId, n.ChucVuId),
            MaDung = CASE WHEN d.NhanSuId IS NULL THEN NULL ELSE dbo.fn_HR_MaNhanSu_TienToNhom(d.Nhom, n.ChucVuId) + d.Duoi END,
            GiuMa = CAST(CASE WHEN d.GiuLuc IS NULL THEN 0 ELSE 1 END AS BIT),
            HieuLuc = JSON_QUERY(ISNULL((SELECT h.Id, h.Ma, TuNgay = CONVERT(VARCHAR(10), h.TuNgay, 126), DenNgay = CONVERT(VARCHAR(10), h.DenNgay, 126),
                        h.LanId, h.Nguon, Huy = CONVERT(VARCHAR(16), h.HuyLuc, 126)
                     FROM dbo.HR_NHANSU_MA_HIEULUC h WHERE h.NhanSuId = n.Id ORDER BY h.TuNgay DESC, h.Id DESC FOR JSON PATH), N'[]')),
            DinhDanhLs = JSON_QUERY(ISNULL((SELECT l.Id, l.Truong, l.GiaTriCu, l.GiaTriMoi, l.LyDo, l.Nguoi, Ngay = CONVERT(VARCHAR(16), l.Ngay, 126),
                        PhucHoi = CONVERT(VARCHAR(16), l.PhucHoiLuc, 126)
                     FROM dbo.HR_NHANSU_DINHDANH_LS l WHERE l.NhanSuId = n.Id ORDER BY l.Ngay DESC FOR JSON PATH), N'[]')),
            MaCu = JSON_QUERY(ISNULL((SELECT s.Ma FROM dbo.HR_NHANSU_MA_SOHUU s WHERE s.NhanSuId = n.Id AND s.Ma <> ISNULL(n.MaNhanSu, N'') FOR JSON PATH), N'[]')),
            May = JSON_QUERY(ISNULL((SELECT h.Id, h.MaMay, TuLuc = CONVERT(VARCHAR(16), h.TuLuc, 126), DenLuc = CONVERT(VARCHAR(16), h.DenLuc, 126),
                        h.Nguon, h.LyDo, Huy = CONVERT(VARCHAR(16), h.HuyLuc, 126),
                        SoLuot = (SELECT COUNT(*) FROM dbo.CC_MAY_LUOTCHAM l WHERE l.MaMay = h.MaMay AND l.TaiKhoanId = h.TaiKhoanId AND l.TrangThai = 'GHI'
                                  AND l.ThoiGian >= h.TuLuc AND (h.DenLuc IS NULL OR l.ThoiGian < h.DenLuc))
                     FROM dbo.CC_MAY_MA_HIEULUC h WHERE h.TaiKhoanId = t.Id ORDER BY h.HuyLuc, h.TuLuc DESC FOR JSON PATH), N'[]')),
            TkId = t.Id, t.UserName, QuanTri = @LaQT, QuyenMay = @QuyenMay
        FROM dbo.THONGTINNHANSU n
        LEFT JOIN dbo.HR_NHANSU_DINHDANH d ON d.NhanSuId = n.Id
        LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = n.ChucVuId
        OUTER APPLY (SELECT TOP 1 a.Id, a.UserName FROM dbo.TAIKHOAN a WHERE a.NhanSuId = n.Id AND ISNULL(a.IsDeleted, 0) = 0) t
        WHERE n.Id = @Id
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- dongbo: tự đổi mã theo chức danh / chuyển nhóm; ghi nhận đổi ngoài luồng ---------- */
    IF @Lenh = 'dongbo'
    BEGIN
        IF @LaQT = 0 AND @Q & 4 = 0 THROW 51924, N'Cần quyền Sửa «Thông tin nhân sự».', 1;
        -- hồ sơ mới: ghi định danh + sổ sở hữu + dòng thời gian (giống khoitao, chỉ phần thiếu)
        IF @ThuKhong = 0
        BEGIN
            ;WITH c AS (SELECT n.Id, Nhom = dbo.fn_HR_NhomNS_TheoMa(n.MaNhanSu), Duoi = dbo.fn_HR_MaNhanSu_DuoiCuaMa(n.MaNhanSu),
                               r = ROW_NUMBER() OVER (PARTITION BY dbo.fn_HR_MaNhanSu_DuoiCuaMa(n.MaNhanSu) ORDER BY n.NgayTao)
                        FROM dbo.THONGTINNHANSU n WHERE n.IsDeleted = 0 AND dbo.fn_HR_NhomNS_TheoMa(n.MaNhanSu) IS NOT NULL
                          AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DINHDANH d WHERE d.NhanSuId = n.Id))
            INSERT dbo.HR_NHANSU_DINHDANH (NhanSuId, Nhom, Duoi, Nguoi)
            SELECT c.Id, c.Nhom, c.Duoi, @u FROM c
            WHERE c.r = 1 AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DINHDANH d WHERE d.Duoi = c.Duoi)
              AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_SOHUU s JOIN dbo.THONGTINNHANSU o ON o.Id = s.NhanSuId AND o.IsDeleted = 0
                              WHERE dbo.fn_HR_MaNhanSu_DuoiCuaMa(s.Ma) = c.Duoi AND s.NhanSuId <> c.Id);
            INSERT dbo.HR_NHANSU_MA_SOHUU (Ma, NhanSuId, Nguon)
            SELECT n.MaNhanSu, n.Id, 'hoso' FROM dbo.THONGTINNHANSU n
            WHERE n.IsDeleted = 0 AND ISNULL(n.MaNhanSu, N'') <> N''
              AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_SOHUU s WHERE s.Ma = n.MaNhanSu)
              AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_HIEULUC h WHERE h.NhanSuId = n.Id AND h.HuyLuc IS NULL);
            INSERT dbo.HR_NHANSU_MA_HIEULUC (NhanSuId, Ma, TuNgay, Nguon)
            SELECT n.Id, n.MaNhanSu, CAST(ISNULL(n.NgayVaoCty, n.NgayTao) AS DATE), N'hồ sơ mới'
            FROM dbo.THONGTINNHANSU n
            WHERE n.IsDeleted = 0 AND ISNULL(n.MaNhanSu, N'') <> N''
              AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_HIEULUC h WHERE h.NhanSuId = n.Id AND h.HuyLuc IS NULL)
              AND EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_SOHUU s WHERE s.Ma = n.MaNhanSu AND s.NhanSuId = n.Id);
            -- «giữ mã» hết hiệu lực khi chức vụ / loại đã đổi
            UPDATE d SET GiuChucVuId = NULL, GiuLoai = NULL, GiuLuc = NULL
            FROM dbo.HR_NHANSU_DINHDANH d JOIN dbo.THONGTINNHANSU n ON n.Id = d.NhanSuId
            WHERE d.GiuLuc IS NOT NULL AND (ISNULL(CAST(d.GiuChucVuId AS VARCHAR(36)), '') <> ISNULL(CAST(n.ChucVuId AS VARCHAR(36)), '')
                                         OR ISNULL(d.GiuLoai, -1) <> ISNULL(n.LoaiNhanVienId, -1));
        END

        CREATE TABLE #v (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, HoTen NVARCHAR(300), MaHS NVARCHAR(100), MaTL NVARCHAR(100), Nhom VARCHAR(4), NhomHS VARCHAR(4),
                         Duoi VARCHAR(60), ChucVuId UNIQUEIDENTIFIER, Loai INT, Viec VARCHAR(20), MaDung NVARCHAR(100), NhomMoi VARCHAR(4), TuNgay DATE,
                         LyDo NVARCHAR(500), KetQua NVARCHAR(500));
        INSERT #v (NhanSuId, HoTen, MaHS, MaTL, Nhom, NhomHS, Duoi, ChucVuId, Loai)
        SELECT n.Id, n.HoTen, n.MaNhanSu, h.Ma, d.Nhom, dbo.fn_HR_NhomNS_HoSo(n.LoaiNhanVienId, n.ChucVuId), d.Duoi, n.ChucVuId, n.LoaiNhanVienId
        FROM dbo.THONGTINNHANSU n JOIN dbo.HR_NHANSU_DINHDANH d ON d.NhanSuId = n.Id
        LEFT JOIN dbo.HR_NHANSU_MA_HIEULUC h ON h.NhanSuId = n.Id AND h.DenNgay IS NULL AND h.HuyLuc IS NULL
        WHERE n.IsDeleted = 0
          AND NOT (d.GiuLuc IS NOT NULL AND ISNULL(CAST(d.GiuChucVuId AS VARCHAR(36)), '') = ISNULL(CAST(n.ChucVuId AS VARCHAR(36)), '')
                   AND ISNULL(d.GiuLoai, -1) = ISNULL(n.LoaiNhanVienId, -1));
        -- A. đổi ngoài luồng (sửa hồ sơ trực tiếp): ghi nhận qua luồng chuẩn nếu đúng nhóm + đuôi + chủ mã
        UPDATE v SET Viec = 'GHINHAN', MaDung = v.MaHS, LyDo = N'Ghi nhận mã đã sửa trực tiếp trên hồ sơ'
        FROM #v v WHERE v.MaTL IS NOT NULL AND v.MaHS <> v.MaTL
          AND dbo.fn_HR_NhomNS_TheoMa(v.MaHS) = v.Nhom AND dbo.fn_HR_MaNhanSu_DuoiGoc(dbo.fn_HR_MaNhanSu_DuoiCuaMa(v.MaHS)) = dbo.fn_HR_MaNhanSu_DuoiGoc(v.Duoi)
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_SOHUU s WHERE s.Ma = v.MaHS AND s.NhanSuId <> v.NhanSuId);
        UPDATE v SET Viec = 'NGOAILUONG', KetQua = N'Mã hồ sơ «' + v.MaHS + N'» đổi ngoài luồng, sai nhóm / đuôi / chủ mã — cần quản trị xử lý'
        FROM #v v WHERE v.MaTL IS NOT NULL AND v.MaHS <> v.MaTL AND v.Viec IS NULL;
        -- C. lệch nhóm: chỉ nhận khi có «Chuyển nhóm» chưa hoàn tác, đúng loại hiện tại, sau lần đặt nhóm
        UPDATE v SET Viec = 'NHOM', NhomMoi = v.NhomHS, TuNgay = c.NgayChuyen,
                     LyDo = N'Chuyển nhóm ' + v.Nhom + N' → ' + v.NhomHS + N' từ ' + CONVERT(VARCHAR(10), c.NgayChuyen, 103) + ISNULL(N': ' + c.LyDo, N'')
        FROM #v v JOIN dbo.HR_NHANSU_DINHDANH d ON d.NhanSuId = v.NhanSuId
        CROSS APPLY (SELECT TOP 1 c.NgayChuyen, c.LyDo FROM dbo.HR_NHANSU_CHUYENNHOM c
                     WHERE c.NhanSuId = v.NhanSuId AND c.DaHoanTac = 0 AND c.LoaiMoi = v.Loai AND c.NgayTao > d.NgayNhom AND c.NgayChuyen <= @Nay
                     ORDER BY c.NgayTao DESC) c
        WHERE v.Viec IS NULL AND v.NhomHS IS NOT NULL AND v.NhomHS <> v.Nhom;
        UPDATE v SET Viec = 'LECHNHOM', KetQua = N'Lệch nhóm ' + v.Nhom + N' ↔ ' + v.NhomHS + N' — chờ quản trị xác nhận «Đổi nhóm»'
        FROM #v v WHERE v.Viec IS NULL AND v.NhomHS IS NOT NULL AND v.NhomHS <> v.Nhom;
        -- B. cùng nhóm, chức danh đổi tiền tố
        UPDATE v SET Viec = 'CHUCDANH', MaDung = dbo.fn_HR_MaNhanSu_TienToNhom(v.Nhom, v.ChucVuId) + v.Duoi
        FROM #v v WHERE v.Viec IS NULL AND v.MaHS = ISNULL(v.MaTL, v.MaHS) AND v.MaHS <> dbo.fn_HR_MaNhanSu_TienToNhom(v.Nhom, v.ChucVuId) + v.Duoi;
        UPDATE v SET MaDung = dbo.fn_HR_MaNhanSu_TienToNhom(v.NhomMoi, v.ChucVuId) + v.Duoi FROM #v v WHERE v.Viec = 'NHOM';
        -- ngày hiệu lực theo lịch sử hồ sơ (chức vụ / loại hiện tại có hiệu lực từ ngày…); tương lai → chờ
        UPDATE v SET TuNgay = x.Ngay,
                     LyDo = ISNULL(v.LyDo, N'Đổi theo chức danh: ' + ISNULL((SELECT TenChucVu FROM dbo.DM_CHUCVU WHERE Id = v.ChucVuId), N'(trống)'))
        FROM #v v OUTER APPLY (SELECT Ngay = MAX(l.NgayHieuLuc) FROM dbo.HR_NHANSU_LICHSU l
                               WHERE l.NhanSuId = v.NhanSuId AND ((l.Truong = 'ChucVuId' AND l.GiaTriMoi = CAST(v.ChucVuId AS NVARCHAR(36)))
                                                               OR (l.Truong = 'LoaiNhanVienId' AND l.GiaTriMoi = CAST(v.Loai AS NVARCHAR(10))))) x
        WHERE v.Viec = 'CHUCDANH';
        UPDATE #v SET Viec = 'CHOHIEULUC', KetQua = N'Chờ tới ngày hiệu lực ' + CONVERT(VARCHAR(10), TuNgay, 103) WHERE Viec = 'CHUCDANH' AND TuNgay > @Nay;
        -- đích bị người khác giữ → không đổi, báo
        UPDATE v SET Viec = 'KETMA', KetQua = N'Mã đích «' + v.MaDung + N'» đã thuộc người khác'
        FROM #v v WHERE v.Viec IN ('CHUCDANH', 'NHOM')
          AND (EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_SOHUU s WHERE s.Ma = v.MaDung AND s.NhanSuId <> v.NhanSuId)
               OR EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU o WHERE o.MaNhanSu = v.MaDung AND o.Id <> v.NhanSuId));

        IF @ThuKhong = 0
        BEGIN
            DECLARE @nId UNIQUEIDENTIFIER, @nViec VARCHAR(20), @nMa NVARCHAR(100), @nMaTL NVARCHAR(100), @nNhom VARCHAR(4), @nNhomMoi VARCHAR(4),
                    @nTu DATE, @nLd NVARCHAR(500), @nLs BIGINT, @kq NVARCHAR(MAX), @Lan UNIQUEIDENTIFIER, @ap NVARCHAR(MAX);
            CREATE TABLE #r (Json NVARCHAR(MAX));
            DECLARE cu CURSOR LOCAL FAST_FORWARD FOR
                SELECT NhanSuId, Viec, MaDung, MaTL, Nhom, NhomMoi, TuNgay, LyDo FROM #v WHERE Viec IN ('GHINHAN', 'CHUCDANH', 'NHOM');
            OPEN cu;
            FETCH NEXT FROM cu INTO @nId, @nViec, @nMa, @nMaTL, @nNhom, @nNhomMoi, @nTu, @nLd;
            WHILE @@FETCH_STATUS = 0
            BEGIN
                BEGIN TRY
                    SET XACT_ABORT ON;
                    BEGIN TRAN;
                        IF @nViec = 'GHINHAN' UPDATE dbo.THONGTINNHANSU SET MaNhanSu = @nMaTL WHERE Id = @nId;   -- trả về mã trước để luồng chuẩn đổi đủ (MaNV, mã máy, lịch sử)
                        IF @nViec = 'NHOM'
                        BEGIN
                            UPDATE dbo.HR_NHANSU_DINHDANH SET Nhom = @nNhomMoi, NgayNhom = GETDATE() WHERE NhanSuId = @nId;
                            INSERT dbo.HR_NHANSU_DINHDANH_LS (NhanSuId, Truong, GiaTriCu, GiaTriMoi, LyDo, Nguoi) VALUES (@nId, 'Nhom', @nNhom, @nNhomMoi, @nLd, @u);
                            SET @nLs = SCOPE_IDENTITY();
                        END
                        IF @nTu IS NOT NULL EXEC sys.sp_set_session_context N'mans_tungay', @nTu;
                        SET @ap = (SELECT Ds = JSON_QUERY((SELECT Id = @nId, MaMoi = @nMa FOR JSON PATH)), LyDo = @nLd FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                        DELETE #r;
                        INSERT #r EXEC dbo.sp_HR_NhanSu_MaChamCong 'ap', @ap, @u;
                        EXEC sys.sp_set_session_context N'mans_tungay', NULL;
                        SET @Lan = TRY_CONVERT(UNIQUEIDENTIFIER, (SELECT TOP 1 JSON_VALUE(Json, '$.LanId') FROM #r));
                        IF @nViec = 'NHOM' UPDATE dbo.HR_NHANSU_DINHDANH_LS SET LanId = @Lan WHERE Id = @nLs;
                    COMMIT;
                    UPDATE #v SET KetQua = N'Đã đổi → ' + @nMa + ISNULL(N' (lần ' + CAST(@Lan AS VARCHAR(36)) + N')', N'') WHERE NhanSuId = @nId;
                END TRY
                BEGIN CATCH
                    IF XACT_STATE() <> 0 ROLLBACK;
                    EXEC sys.sp_set_session_context N'mans_tungay', NULL;
                    UPDATE #v SET KetQua = N'Lỗi: ' + LEFT(ERROR_MESSAGE(), 400) WHERE NhanSuId = @nId;
                END CATCH
                FETCH NEXT FROM cu INTO @nId, @nViec, @nMa, @nMaTL, @nNhom, @nNhomMoi, @nTu, @nLd;
            END
            CLOSE cu; DEALLOCATE cu;
        END
        SELECT (SELECT ThuKhong = @ThuKhong,
                       Ds = JSON_QUERY(ISNULL((SELECT NhanSuId, HoTen, MaHS, MaDung, Viec, TuNgay = CONVERT(VARCHAR(10), TuNgay, 126), LyDo, KetQua
                                               FROM #v WHERE Viec IS NOT NULL ORDER BY Viec, HoTen FOR JSON PATH), N'[]'))
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- nhom-doi / duoi-doi: quản trị đổi nhóm / đuôi cố định (lý do bắt buộc) ---------- */
    IF @Lenh IN ('nhom-doi', 'duoi-doi')
    BEGIN
        IF @LaQT = 0 AND NOT (@Lenh = 'duoi-doi' AND @Q & 4 = 4) THROW 51925, N'Chỉ quản trị (admin / ceo) đổi nhóm NS hoặc phần chữ của đuôi mã.', 1;
        IF @LyDo IS NULL THROW 51926, N'Cần lý do.', 1;
        SET @Id = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
        DECLARE @dNhom VARCHAR(4), @dDuoi VARCHAR(60), @dCv UNIQUEIDENTIFIER, @dMa NVARCHAR(100), @gMoi VARCHAR(60), @Tu DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay'));
        SELECT @dNhom = d.Nhom, @dDuoi = d.Duoi, @dCv = n.ChucVuId, @dMa = n.MaNhanSu
        FROM dbo.HR_NHANSU_DINHDANH d JOIN dbo.THONGTINNHANSU n ON n.Id = d.NhanSuId AND n.IsDeleted = 0 WHERE d.NhanSuId = @Id;
        IF @dNhom IS NULL THROW 51927, N'Người này chưa có nhóm / đuôi cố định (mã chưa đúng quy cách).', 1;
        IF @Tu > @Nay THROW 51928, N'Ngày hiệu lực không được sau hôm nay (đổi nhóm tương lai: chờ tới ngày rồi đổi).', 1;
        IF @Lenh = 'nhom-doi'
        BEGIN
            SET @gMoi = UPPER(LTRIM(RTRIM(JSON_VALUE(@j, '$.Nhom'))));
            IF @gMoi NOT IN ('NS01', 'NS02', 'NS04') THROW 51929, N'Nhóm phải là NS01 / NS02 / NS04.', 1;
            IF @gMoi = @dNhom THROW 51929, N'Nhóm không đổi.', 1;
            SET @gMoi = @gMoi;
        END
        ELSE
        BEGIN
            SET @gMoi = LOWER(LTRIM(RTRIM(JSON_VALUE(@j, '$.Duoi'))));
            IF ISNULL(@gMoi, '') = '' OR @gMoi LIKE '%[^a-z0-9]%' OR LEN(@gMoi) > 40 THROW 51929, N'Đuôi chỉ gồm chữ thường không dấu và số (tối đa 40).', 1;
            IF @gMoi = @dDuoi THROW 51929, N'Đuôi không đổi.', 1;
            IF @LaQT = 0 AND dbo.fn_HR_MaNhanSu_DuoiGoc(@gMoi) <> dbo.fn_HR_MaNhanSu_DuoiGoc(@dDuoi)
                THROW 51925, N'Chỉ được thêm / đổi số sau đuôi; đổi phần chữ do quản trị làm.', 1;
            IF EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DINHDANH WHERE Duoi = @gMoi AND NhanSuId <> @Id)
                THROW 51929, N'Đuôi này đã là đuôi cố định của người khác.', 1;
        END
        DECLARE @MaMoi NVARCHAR(100) = CASE WHEN @Lenh = 'nhom-doi' THEN dbo.fn_HR_MaNhanSu_TienToNhom(@gMoi, @dCv) + @dDuoi
                                             ELSE dbo.fn_HR_MaNhanSu_TienToNhom(@dNhom, @dCv) + @gMoi END;
        IF EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_SOHUU WHERE Ma = @MaMoi AND NhanSuId <> @Id) OR EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE MaNhanSu = @MaMoi AND Id <> @Id)
        BEGIN SET @e = N'Mã «' + @MaMoi + N'» đã thuộc người khác.'; THROW 51929, @e, 1; END
        IF @ThuKhong = 1 BEGIN SELECT (SELECT MaCu = @dMa, MaMoi = @MaMoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN; END
        DECLARE @Ls BIGINT = NULL, @Lan2 UNIQUEIDENTIFIER, @ap2 NVARCHAR(MAX), @t0 DATETIME = DATEADD(SECOND, -1, GETDATE());
        CREATE TABLE #r2 (Json NVARCHAR(MAX));
        SET XACT_ABORT ON;
        BEGIN TRAN;
            IF @Lenh = 'nhom-doi' UPDATE dbo.HR_NHANSU_DINHDANH SET Nhom = @gMoi, NgayNhom = GETDATE() WHERE NhanSuId = @Id;
            ELSE IF dbo.fn_HR_MaNhanSu_DuoiGoc(@gMoi) <> dbo.fn_HR_MaNhanSu_DuoiGoc(@dDuoi) UPDATE dbo.HR_NHANSU_DINHDANH SET Duoi = @gMoi WHERE NhanSuId = @Id;
            IF @Lenh = 'nhom-doi' OR dbo.fn_HR_MaNhanSu_DuoiGoc(@gMoi) <> dbo.fn_HR_MaNhanSu_DuoiGoc(@dDuoi)
            BEGIN
                INSERT dbo.HR_NHANSU_DINHDANH_LS (NhanSuId, Truong, GiaTriCu, GiaTriMoi, LyDo, Nguoi)
                VALUES (@Id, CASE WHEN @Lenh = 'nhom-doi' THEN 'Nhom' ELSE 'Duoi' END, CASE WHEN @Lenh = 'nhom-doi' THEN @dNhom ELSE @dDuoi END, @gMoi, @LyDo, @u);
                SET @Ls = SCOPE_IDENTITY();
            END
            IF @Tu IS NOT NULL EXEC sys.sp_set_session_context N'mans_tungay', @Tu;
            SET @ap2 = (SELECT Ds = JSON_QUERY((SELECT Id = @Id, MaMoi = @MaMoi FOR JSON PATH)), LyDo = @LyDo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            INSERT #r2 EXEC dbo.sp_HR_NhanSu_MaChamCong 'ap', @ap2, N'he-thong:quantri';
            EXEC sys.sp_set_session_context N'mans_tungay', NULL;
            SET @Lan2 = TRY_CONVERT(UNIQUEIDENTIFIER, (SELECT TOP 1 JSON_VALUE(Json, '$.LanId') FROM #r2));
            IF @Ls IS NOT NULL UPDATE dbo.HR_NHANSU_DINHDANH_LS SET LanId = @Lan2 WHERE Id = @Ls;
            UPDATE dbo.HR_NHANSU_DINHDANH_LS SET Nguoi = @u, LyDo = @LyDo WHERE LanId = @Lan2 AND Truong = 'Duoi';
            UPDATE dbo.HR_NHANSU_MACU SET Nguoi = @u WHERE LanId = @Lan2;
            -- 11/12 demo PROD: 'ap' chạy bằng he-thong:quantri → mã máy giữ lại + dòng thời gian ghi đúng người thao tác
            UPDATE m SET NguoiGan = @u FROM dbo.CC_MAY_MA m JOIN dbo.TAIKHOAN t ON t.Id = m.TaiKhoanId
            WHERE t.NhanSuId = @Id AND m.NguoiGan = N'he-thong:quantri' AND m.NgayGan >= @t0;
            UPDATE h SET Nguon = REPLACE(h.Nguon, N'he-thong:quantri', @u) FROM dbo.CC_MAY_MA_HIEULUC h JOIN dbo.TAIKHOAN t ON t.Id = h.TaiKhoanId
            WHERE t.NhanSuId = @Id AND h.NgayTao >= @t0 AND h.Nguon LIKE N'he-thong:quantri%';
            UPDATE dbo.HR_NHANSU_MA_HIEULUC SET Nguon = REPLACE(Nguon, N'he-thong:quantri', @u)
            WHERE NhanSuId = @Id AND NgayTao >= @t0 AND Nguon LIKE N'%he-thong:quantri%';
        COMMIT;
        SELECT (SELECT MaCu = @dMa, MaMoi = @MaMoi, LanId = @Lan2 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- mã máy theo khoảng ---------- */
    IF @Lenh IN ('may-gan-hl', 'may-dong', 'may-huy')
    BEGIN
        IF @QuyenMay = 0 THROW 51935, N'Cần quyền Sửa / Duyệt «Quản lý chấm công».', 1;
        IF @LyDo IS NULL THROW 51926, N'Cần lý do.', 1;
        DECLARE @MaMay NVARCHAR(100) = LTRIM(RTRIM(JSON_VALUE(@j, '$.MaMay'))), @TkM UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.TaiKhoanId')),
                -- 11/12 demo PROD: ô datetime-local gửi «yyyy-MM-ddTHH:mm» (không giây) → style 126 trả NULL; thêm «:00»
                @TuL DATETIME = TRY_CONVERT(DATETIME, JSON_VALUE(@j, '$.TuLuc') + CASE WHEN LEN(JSON_VALUE(@j, '$.TuLuc')) = 16 THEN ':00' ELSE '' END, 126),
                @DenL DATETIME = TRY_CONVERT(DATETIME, JSON_VALUE(@j, '$.DenLuc') + CASE WHEN LEN(JSON_VALUE(@j, '$.DenLuc')) = 16 THEN ':00' ELSE '' END, 126),
                @HlId BIGINT = TRY_CONVERT(BIGINT, JSON_VALUE(@j, '$.Id')), @SoLuot INT = 0, @luot BIGINT, @kqL VARCHAR(10);

        IF @Lenh = 'may-gan-hl'
        BEGIN
            IF ISNULL(@MaMay, N'') = N'' OR @TkM IS NULL OR @TuL IS NULL THROW 51936, N'Cần mã máy, tài khoản và thời điểm bắt đầu.', 1;
            IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @TkM AND ISNULL(IsDeleted, 0) = 0) THROW 51936, N'Tài khoản không tồn tại.', 1;
            IF @DenL IS NOT NULL AND @DenL <= @TuL THROW 51936, N'Thời điểm kết thúc phải sau thời điểm bắt đầu.', 1;
            -- mã máy trùng mã NS / MaNV của người khác → không cho (tránh lượt nhảy sang người đó khi hết khoảng)
            IF EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.MaNV = @MaMay AND a.Id <> @TkM AND ISNULL(a.IsDeleted, 0) = 0)
               OR EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_SOHUU s JOIN dbo.TAIKHOAN a ON a.Id = @TkM WHERE s.Ma = @MaMay AND s.NhanSuId <> ISNULL(a.NhanSuId, '00000000-0000-0000-0000-000000000000'))
                THROW 51937, N'Mã máy này là mã nhân sự / mã nhân viên của người khác.', 1;
            -- lượt đã vào bảng công người khác trong khoảng → chặn (toàn vẹn)
            SET @SoLuot = (SELECT COUNT(*) FROM dbo.CC_MAY_LUOTCHAM WHERE MaMay = @MaMay AND TrangThai = 'GHI' AND TaiKhoanId <> @TkM
                           AND ThoiGian >= @TuL AND (@DenL IS NULL OR ThoiGian < @DenL));
            IF @SoLuot > 0 BEGIN SET @e = N'Trong khoảng này đã có ' + CAST(@SoLuot AS NVARCHAR(10)) + N' lượt của mã đã vào bảng công người khác — chọn khoảng khác.'; THROW 51938, @e, 1; END
            IF @ThuKhong = 1
            BEGIN
                SELECT (SELECT SoLuotChuaGan = (SELECT COUNT(*) FROM dbo.CC_MAY_LUOTCHAM WHERE MaMay = @MaMay AND TrangThai = 'CHUAGAN' AND ThoiGian >= @TuL AND (@DenL IS NULL OR ThoiGian < @DenL))
                        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
                RETURN;
            END
            SET XACT_ABORT ON;
            BEGIN TRAN;
                -- khoảng đang mở của người khác bắt đầu trước → đóng tại TuLuc mới (mở mới không có DenLuc)
                IF @DenL IS NULL
                    UPDATE dbo.CC_MAY_MA_HIEULUC SET DenLuc = @TuL WHERE MaMay = @MaMay AND DenLuc IS NULL AND HuyLuc IS NULL AND TuLuc < @TuL AND TaiKhoanId <> @TkM;
                INSERT dbo.CC_MAY_MA_HIEULUC (MaMay, TaiKhoanId, TuLuc, DenLuc, Nguon, LyDo)
                VALUES (@MaMay, @TkM, @TuL, @DenL, @u + N' (gán theo khoảng)', @LyDo);   -- trigger chặn chồng
                -- khoảng mở tới nay → mã đang dùng
                IF @DenL IS NULL AND @TuL <= GETDATE()
                BEGIN
                    DELETE dbo.CC_MAY_MA WHERE MaMay = @MaMay AND TaiKhoanId <> @TkM;
                    IF NOT EXISTS (SELECT 1 FROM dbo.CC_MAY_MA WHERE MaMay = @MaMay)
                    BEGIN
                        INSERT dbo.CC_MAY_MA (MaMay, TaiKhoanId, NguoiGan, NgayGan) VALUES (@MaMay, @TkM, @u, GETDATE());
                        INSERT dbo.CC_MAY_MA_LS (MaMay, TaiKhoanCu, TaiKhoanMoi, Nguoi, Ngay) VALUES (@MaMay, NULL, @TkM, @u + N' (gán theo khoảng)', GETDATE());
                    END
                END
            COMMIT;
            -- áp lại lượt chưa gắn trong khoảng
            DECLARE cl CURSOR LOCAL FAST_FORWARD FOR SELECT Id FROM dbo.CC_MAY_LUOTCHAM WHERE MaMay = @MaMay AND TrangThai = 'CHUAGAN' AND ThoiGian >= @TuL AND (@DenL IS NULL OR ThoiGian < @DenL) ORDER BY ThoiGian;
            OPEN cl; FETCH NEXT FROM cl INTO @luot; SET @SoLuot = 0;
            WHILE @@FETCH_STATUS = 0
            BEGIN
                EXEC dbo.sp_CC_May_GhiLuot @LuotId = @luot, @oKetQua = @kqL OUTPUT;
                IF @kqL = 'GHI' SET @SoLuot += 1;
                FETCH NEXT FROM cl INTO @luot;
            END
            CLOSE cl; DEALLOCATE cl;
            SELECT (SELECT MaMay = @MaMay, SoLuotGhi = @SoLuot FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        IF @Lenh = 'may-dong'   -- máy đã cập nhật mã mới: đóng mã cũ từ thời điểm (lượt sau đó của mã cũ sẽ «chưa gắn»)
        BEGIN
            IF ISNULL(@MaMay, N'') = N'' THROW 51936, N'Cần mã máy.', 1;
            SET @DenL = ISNULL(@DenL, GETDATE());
            SELECT TOP 1 @HlId = Id, @TkM = TaiKhoanId, @TuL = TuLuc FROM dbo.CC_MAY_MA_HIEULUC WHERE MaMay = @MaMay AND DenLuc IS NULL AND HuyLuc IS NULL;
            IF @HlId IS NULL THROW 51936, N'Mã máy này không có khoảng đang mở.', 1;
            IF @DenL <= @TuL THROW 51936, N'Thời điểm đóng phải sau thời điểm bắt đầu khoảng.', 1;
            SET @SoLuot = (SELECT COUNT(*) FROM dbo.CC_MAY_LUOTCHAM WHERE MaMay = @MaMay AND TrangThai = 'GHI' AND TaiKhoanId = @TkM AND ThoiGian >= @DenL);
            IF @SoLuot > 0 BEGIN SET @e = N'Sau thời điểm đóng còn ' + CAST(@SoLuot AS NVARCHAR(10)) + N' lượt của mã đã vào bảng công — chọn thời điểm sau lượt cuối.'; THROW 51938, @e, 1; END
            SET XACT_ABORT ON;
            BEGIN TRAN;
                UPDATE dbo.CC_MAY_MA_HIEULUC SET DenLuc = @DenL, LyDo = ISNULL(LyDo + N' · ', N'') + N'Đóng: ' + @LyDo WHERE Id = @HlId;
                IF EXISTS (SELECT 1 FROM dbo.CC_MAY_MA WHERE MaMay = @MaMay AND TaiKhoanId = @TkM)
                BEGIN
                    DELETE dbo.CC_MAY_MA WHERE MaMay = @MaMay AND TaiKhoanId = @TkM;
                    INSERT dbo.CC_MAY_MA_LS (MaMay, TaiKhoanCu, TaiKhoanMoi, Nguoi, Ngay) VALUES (@MaMay, @TkM, NULL, @u + N' (đóng mã cũ — máy đã cập nhật)', GETDATE());
                END
            COMMIT;
            SELECT (SELECT MaMay = @MaMay, DenLuc = CONVERT(VARCHAR(16), @DenL, 126) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        -- may-huy: huỷ một khoảng gán nhầm (chỉ khi chưa có lượt nào vào bảng công qua khoảng đó)
        SELECT @MaMay = MaMay, @TkM = TaiKhoanId, @TuL = TuLuc, @DenL = DenLuc FROM dbo.CC_MAY_MA_HIEULUC WHERE Id = @HlId AND HuyLuc IS NULL;
        IF @MaMay IS NULL THROW 51936, N'Không có khoảng cần huỷ.', 1;
        SET @SoLuot = (SELECT COUNT(*) FROM dbo.CC_MAY_LUOTCHAM WHERE MaMay = @MaMay AND TrangThai = 'GHI' AND TaiKhoanId = @TkM AND ThoiGian >= @TuL AND (@DenL IS NULL OR ThoiGian < @DenL));
        IF @SoLuot > 0 BEGIN SET @e = N'Khoảng này đã đưa ' + CAST(@SoLuot AS NVARCHAR(10)) + N' lượt vào bảng công — không huỷ được (dùng «Đóng mã» từ thời điểm sau lượt cuối, hoặc sửa bảng công có lý do).'; THROW 51938, @e, 1; END
        SET XACT_ABORT ON;
        BEGIN TRAN;
            UPDATE dbo.CC_MAY_MA_HIEULUC SET HuyLuc = GETDATE(), HuyNguoi = @u, LyDo = ISNULL(LyDo + N' · ', N'') + N'Huỷ: ' + @LyDo WHERE Id = @HlId;
            IF @DenL IS NULL AND EXISTS (SELECT 1 FROM dbo.CC_MAY_MA WHERE MaMay = @MaMay AND TaiKhoanId = @TkM)
            BEGIN
                DELETE dbo.CC_MAY_MA WHERE MaMay = @MaMay AND TaiKhoanId = @TkM;
                INSERT dbo.CC_MAY_MA_LS (MaMay, TaiKhoanCu, TaiKhoanMoi, Nguoi, Ngay) VALUES (@MaMay, @TkM, NULL, @u + N' (huỷ khoảng gán nhầm)', GETDATE());
            END
        COMMIT;
        SELECT (SELECT MaMay = @MaMay, Huy = 1 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    ;THROW 51939, N'Lệnh không hợp lệ.', 1;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_NhanSu_LichSu_DieuChinh
    @iUserName nvarchar(256), @iLenh varchar(20), @iNhanSuId uniqueidentifier = NULL, @iTruong nvarchar(100) = NULL,
    @iGiaTri nvarchar(500) = NULL, @iNgay date = NULL, @iId bigint = NULL, @iLyDo nvarchar(500) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    -- xem (ds / nhatky): ai mở được hồ sơ đều xem (quyền Xem màn Thông tin nhân sự kiểm ở BE/FE); GHI chỉ admin / ceo
    DECLARE @laQT bit = CASE WHEN dbo.fn_HT_LaQuanTriHeThong(@iUserName) = 1 OR ISNULL(dbo.fn_HT_LaCeoDonVi(@iUserName), 0) = 1 OR dbo.fn_HT_CoChucNang(@iUserName, 'thongtinnhansu_machamcongcontroller') = 1 THEN 1 ELSE 0 END;
    IF @laQT = 0 AND @iLenh NOT IN ('ds', 'nhatky')
        THROW 50470, N'Chỉ admin / ceo được điều chỉnh lịch sử nhân sự.', 1;
    DECLARE @truongs TABLE (Truong nvarchar(100) PRIMARY KEY, TenTruong nvarchar(200), Loai varchar(10));
    INSERT @truongs VALUES (N'PhongBanId', N'Phòng ban', 'PB'), (N'TK_PhongBanId', N'Phòng ban (tài khoản)', 'PB'),
                           (N'NguoiQuanLyId', N'Người quản lý trực tiếp', 'TK'), (N'ChucVuId', N'Chức vụ', 'CV'),
                           (N'DonViId', N'Công ty (đơn vị)', 'DV'), (N'LoaiNhanVienId', N'Loại nhân viên', 'LNV'), (N'IsActived', N'Đang làm việc', 'BIT');

    IF @iLenh = 'ds'
    BEGIN
        SELECT l.Id, l.Truong, l.TenTruong, l.GiaTriCu, l.GiaTriMoi, l.HienThiCu, l.HienThiMoi, l.NgayHieuLuc, l.Nguon, l.NguoiSua, l.NgaySua,
               CAST(CASE WHEN t.Truong IS NULL THEN 0 ELSE 1 END AS bit) ChoSua
        FROM dbo.HR_NHANSU_LICHSU l LEFT JOIN @truongs t ON t.Truong = l.Truong
        WHERE l.NhanSuId = @iNhanSuId
        ORDER BY l.Truong, ISNULL(l.NgayHieuLuc, '19000101'), l.Id;
        SELECT Truong, TenTruong, Loai FROM @truongs;
        SELECT 'PB' Loai, CAST(Id AS varchar(36)) Ma, TenGoi Ten FROM dbo.DM_PHONGBAN WHERE ISNULL(IsDeleted, 0) = 0
        UNION ALL SELECT 'TK', CAST(Id AS varchar(36)), LTRIM(RTRIM(ISNULL(HoLot, '') + N' ' + ISNULL(Ten, ''))) + N' (' + UserName + N')'
                  FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0
        UNION ALL SELECT 'CV', CAST(Id AS varchar(36)), TenChucVu FROM dbo.DM_CHUCVU WHERE ISNULL(IsDeleted, 0) = 0
        UNION ALL SELECT 'DV', CAST(Id AS varchar(36)), LTRIM(RTRIM(TenGoi)) FROM dbo.DM_DONVI WHERE ISNULL(IsDeleted, 0) = 0
        UNION ALL SELECT 'LNV', v.Ma, v.Ten FROM (VALUES ('1', N'Chính thức'), ('2', N'Thử việc'), ('3', N'Cộng tác viên'), ('4', N'Tập sự'), ('5', N'Thực tập'),
                  ('6', N'Không trả lương'), ('7', N'Trả lương theo ngày'), ('8', N'Khoán tháng'), ('9', N'Thời vụ')) v (Ma, Ten)
        UNION ALL SELECT 'BIT', v.Ma, v.Ten FROM (VALUES ('1', N'Đang làm'), ('0', N'Đã nghỉ')) v (Ma, Ten)
        ORDER BY 1, 3;
        SELECT @laQT AS LaQuanTri;
        RETURN;
    END
    IF @iLenh = 'nhatky'
    BEGIN
        SELECT Id, LichSuId, Truong, HanhDong, TruocJson, SauJson, LyDo, NguoiSua, NgaySua, DaPhucHoi, NguoiPhucHoi, NgayPhucHoi
        FROM dbo.HR_NHANSU_LICHSU_DC WHERE NhanSuId = @iNhanSuId ORDER BY Id DESC;
        RETURN;
    END

    IF NULLIF(LTRIM(RTRIM(@iLyDo)), N'') IS NULL AND @iLenh IN ('them', 'sua', 'xoa', 'phuchoi') THROW 50471, N'Nhập lý do điều chỉnh.', 1;
    DECLARE @dong TABLE (Id bigint, NhanSuId uniqueidentifier, Truong nvarchar(100), TenTruong nvarchar(200), GiaTriMoi nvarchar(500), HienThiMoi nvarchar(500), NgayHieuLuc date, Nguon nvarchar(50));
    IF @iId IS NOT NULL
        INSERT @dong SELECT Id, NhanSuId, Truong, TenTruong, GiaTriMoi, HienThiMoi, NgayHieuLuc, Nguon FROM dbo.HR_NHANSU_LICHSU WHERE Id = @iId;
    IF @iLenh IN ('sua', 'xoa')
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM @dong) THROW 50472, N'Không tìm thấy dòng lịch sử.', 1;
        SELECT @iNhanSuId = NhanSuId, @iTruong = Truong FROM @dong;
    END
    IF @iLenh IN ('them', 'sua') AND NOT EXISTS (SELECT 1 FROM @truongs WHERE Truong = @iTruong)
        THROW 50473, N'Trường này không điều chỉnh lịch sử ở đây.', 1;
    IF @iLenh = 'them' AND (@iNhanSuId IS NULL OR @iNgay IS NULL) THROW 50474, N'Chọn ngày hiệu lực.', 1;
    IF @iNgay > CAST(GETDATE() AS date) THROW 50475, N'Ngày hiệu lực không được sau hôm nay.', 1;

    -- hiển thị của giá trị
    DECLARE @loai varchar(10) = (SELECT Loai FROM @truongs WHERE Truong = @iTruong), @ht nvarchar(500) = NULL;
    SET @iGiaTri = NULLIF(LTRIM(RTRIM(@iGiaTri)), N'');
    IF @iGiaTri IS NOT NULL
    BEGIN
        SET @ht = CASE @loai
            WHEN 'PB' THEN (SELECT TenGoi FROM dbo.DM_PHONGBAN WHERE Id = TRY_CAST(@iGiaTri AS uniqueidentifier))
            WHEN 'TK' THEN (SELECT LTRIM(RTRIM(ISNULL(HoLot, '') + N' ' + ISNULL(Ten, ''))) + N' (' + UserName + N')' FROM dbo.TAIKHOAN WHERE Id = TRY_CAST(@iGiaTri AS uniqueidentifier))
            WHEN 'CV' THEN (SELECT TenChucVu FROM dbo.DM_CHUCVU WHERE Id = TRY_CAST(@iGiaTri AS uniqueidentifier))
            WHEN 'DV' THEN (SELECT LTRIM(RTRIM(TenGoi)) FROM dbo.DM_DONVI WHERE Id = TRY_CAST(@iGiaTri AS uniqueidentifier))
            WHEN 'LNV' THEN CASE @iGiaTri WHEN '1' THEN N'Chính thức' WHEN '2' THEN N'Thử việc' WHEN '3' THEN N'Cộng tác viên' WHEN '4' THEN N'Tập sự' WHEN '5' THEN N'Thực tập'
                                 WHEN '6' THEN N'Không trả lương' WHEN '7' THEN N'Trả lương theo ngày' WHEN '8' THEN N'Khoán tháng' WHEN '9' THEN N'Thời vụ' END
            WHEN 'BIT' THEN CASE @iGiaTri WHEN '1' THEN N'Đang làm' WHEN '0' THEN N'Đã nghỉ' END END;
        IF @ht IS NULL THROW 50476, N'Giá trị không có trong danh mục.', 1;
        IF @loai IN ('PB', 'TK', 'CV', 'DV') SET @iGiaTri = UPPER(CAST(TRY_CAST(@iGiaTri AS uniqueidentifier) AS varchar(36)));
    END

    DECLARE @truoc nvarchar(max) = (SELECT * FROM @dong FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @idMoi bigint = @iId, @hd varchar(10);
    BEGIN TRAN;
    IF @iLenh = 'them'
    BEGIN
        INSERT dbo.HR_NHANSU_LICHSU (NhanSuId, Truong, TenTruong, GiaTriCu, GiaTriMoi, HienThiCu, HienThiMoi, NgayHieuLuc, Nguon, NguoiSua)
        SELECT @iNhanSuId, @iTruong, (SELECT TenTruong FROM @truongs WHERE Truong = @iTruong), NULL, @iGiaTri, NULL, @ht, @iNgay, N'admin-dieuchinh', @iUserName;
        SET @idMoi = SCOPE_IDENTITY(); SET @hd = 'THEM';
    END
    ELSE IF @iLenh = 'sua'
    BEGIN
        UPDATE dbo.HR_NHANSU_LICHSU
        SET GiaTriMoi = CASE WHEN @iGiaTri IS NULL THEN GiaTriMoi ELSE @iGiaTri END,
            HienThiMoi = CASE WHEN @iGiaTri IS NULL THEN HienThiMoi ELSE @ht END,
            NgayHieuLuc = ISNULL(@iNgay, NgayHieuLuc)
        WHERE Id = @iId;
        SET @hd = 'SUA';
    END
    ELSE IF @iLenh = 'xoa'
    BEGIN
        DELETE dbo.HR_NHANSU_LICHSU WHERE Id = @iId;
        SET @hd = 'XOA';
    END
    ELSE IF @iLenh = 'phuchoi'
    BEGIN
        -- @iId = Id nhật ký điều chỉnh (HR_NHANSU_LICHSU_DC)
        DECLARE @dc TABLE (LichSuId bigint, NhanSuId uniqueidentifier, Truong nvarchar(100), HanhDong varchar(10), TruocJson nvarchar(max), DaPhucHoi bit);
        INSERT @dc SELECT LichSuId, NhanSuId, Truong, HanhDong, TruocJson, DaPhucHoi FROM dbo.HR_NHANSU_LICHSU_DC WHERE Id = @iId;
        IF NOT EXISTS (SELECT 1 FROM @dc) THROW 50477, N'Không tìm thấy lần điều chỉnh.', 1;
        IF EXISTS (SELECT 1 FROM @dc WHERE DaPhucHoi = 1) THROW 50478, N'Lần điều chỉnh này đã phục hồi.', 1;
        DECLARE @dcHd varchar(10), @dcLs bigint, @dcTruoc nvarchar(max);
        SELECT @dcHd = HanhDong, @dcLs = LichSuId, @dcTruoc = TruocJson, @iNhanSuId = NhanSuId, @iTruong = Truong FROM @dc;
        SET @truoc = (SELECT * FROM dbo.HR_NHANSU_LICHSU WHERE Id = @dcLs FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        IF @dcHd = 'THEM' DELETE dbo.HR_NHANSU_LICHSU WHERE Id = @dcLs;
        ELSE IF @dcHd = 'SUA'
            UPDATE dbo.HR_NHANSU_LICHSU SET GiaTriMoi = JSON_VALUE(@dcTruoc, '$.GiaTriMoi'), HienThiMoi = JSON_VALUE(@dcTruoc, '$.HienThiMoi'),
                   NgayHieuLuc = TRY_CAST(JSON_VALUE(@dcTruoc, '$.NgayHieuLuc') AS date)
            WHERE Id = @dcLs;
        ELSE IF @dcHd = 'XOA'
        BEGIN
            INSERT dbo.HR_NHANSU_LICHSU (NhanSuId, Truong, TenTruong, GiaTriMoi, HienThiMoi, NgayHieuLuc, Nguon, NguoiSua)
            SELECT @iNhanSuId, @iTruong, JSON_VALUE(@dcTruoc, '$.TenTruong'), JSON_VALUE(@dcTruoc, '$.GiaTriMoi'), JSON_VALUE(@dcTruoc, '$.HienThiMoi'),
                   TRY_CAST(JSON_VALUE(@dcTruoc, '$.NgayHieuLuc') AS date), ISNULL(JSON_VALUE(@dcTruoc, '$.Nguon'), N'phuc-hoi'), @iUserName;
            SET @dcLs = SCOPE_IDENTITY();
        END
        UPDATE dbo.HR_NHANSU_LICHSU_DC SET DaPhucHoi = 1, NguoiPhucHoi = @iUserName, NgayPhucHoi = GETDATE() WHERE Id = @iId;
        SET @idMoi = @dcLs; SET @hd = 'PHUCHOI';
    END
    ELSE THROW 50479, N'Lệnh không hợp lệ.', 1;

    -- chuẩn hoá chuỗi «cũ → mới» theo ngày hiệu lực của trường
    ;WITH x AS (SELECT l.GiaTriCu, l.HienThiCu,
                       LAG(l.GiaTriMoi) OVER (ORDER BY ISNULL(l.NgayHieuLuc, '19000101'), l.Id) AS Cu,
                       LAG(l.HienThiMoi) OVER (ORDER BY ISNULL(l.NgayHieuLuc, '19000101'), l.Id) AS HtCu
                FROM dbo.HR_NHANSU_LICHSU l WHERE l.NhanSuId = @iNhanSuId AND l.Truong = @iTruong)
    UPDATE x SET GiaTriCu = Cu, HienThiCu = HtCu
    WHERE ISNULL(GiaTriCu, N'∅') <> ISNULL(Cu, N'∅') OR ISNULL(HienThiCu, N'∅') <> ISNULL(HtCu, N'∅');

    INSERT dbo.HR_NHANSU_LICHSU_DC (LichSuId, NhanSuId, Truong, HanhDong, TruocJson, SauJson, LyDo, NguoiSua)
    SELECT @idMoi, @iNhanSuId, @iTruong, @hd, @truoc,
           (SELECT * FROM dbo.HR_NHANSU_LICHSU WHERE Id = @idMoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @iLyDo, @iUserName;
    COMMIT;
    SELECT @idMoi Id, @hd HanhDong;
END
GO
