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
           CAST(CASE WHEN ISNULL(d.TrangThaiDuAnId, 0) = 6 OR (ISNULL(d.TrangThaiDuAnId, 0) NOT BETWEEN 1 AND 7 AND ISNULL(d.IsActived, 1) = 0) THEN 1 ELSE 0 END AS bit) DaDong,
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
