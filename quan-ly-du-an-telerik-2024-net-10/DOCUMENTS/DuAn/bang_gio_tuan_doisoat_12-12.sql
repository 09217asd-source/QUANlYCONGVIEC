/* =====================================================================================================
   12/12/2026 — ĐỢT 1 «BẢNG GIỜ CÔNG TUẦN + ĐỐI SOÁT CHẤM CÔNG» (chỉ đọc, kiểu timesheet công ty lớn)
   Báo cáo: DOCUMENTS/DuAn/RaSoat_CongViec_BoChuan_ChamCong_12-12.md (mục 5.0, 5.7, 7 — Đợt 1)
   Nguyên tắc chủ dự án 12/12: linh hoạt giờ công, KHÔNG siết nhân viên — chỉ GỢI Ý, xét theo tuần / tháng,
   không chặn, không trừ điểm; dòng > 8 giờ / nhập trễ không phải lỗi; ngưỡng sửa ở Cấu hình chung.

   dbo.sp_CV_BangGioTuan @iLenh, @iJson, @iNguoi   (3 tham số, BE api/chamcongnhanvien/chamnhanh-bgt-*)
     bgt-ds : {TuNgay, DenNgay}            → người × tuần (+ tháng): giờ có mặt, giờ khai, OT, dòng gộp, % gắn mã chuẩn, chênh, mức gợi ý
     bgt-ct : {TkId, TuNgay, DenNgay}      → từng ngày của một người: vào / ra, nơi làm, nghỉ, các dòng giờ đã khai
   Phạm vi xem (quyền sẵn có, không tạo quyền mới):
     - toàn công ty: ceo, quyền Duyệt / Xoá «Quản lý chấm công» (quanlychamcongcontroller & 20) hoặc Xem Lương (payrollcontroller & 1) — như ctytd-tonghop;
     - người quản lý: cấp dưới (NguoiQuanLyId, tối đa 6 cấp) + bản thân;
     - mọi người: chỉ bản thân.
   Nguồn (chỉ đọc): DUAN_QUANLYCONGVIEC(_CHITIET) việc cấp lá · giờ quy về NguoiThucHienId theo NgayHoanThanh (như fn_CV_GioCongNgay);
     CHAMCONG + CC_MAY_LUOTCHAM (giờ có mặt văn phòng) · CHAMCONGNHANSUCHINHLY (chấm công dự án / QR = đủ chứng minh có mặt, Q7);
     NS_LAMVIECTAINHA (từ xa, đã duyệt) · DANGKYLICHCONGTAC (công tác, đã duyệt) · NS_NGHIPHEP (đã duyệt) · fn_CC_CongTy_LichNgay (ngày nghỉ / lễ);
     DUAN_CONGVIEC_MAUMA (mã chuẩn). Ngưỡng: HT_CAUHINH_CHUNG khoá CV_DOISOAT_GIOCONG (không có thì mặc định, SP KHÔNG ghi).
   Mức: '' bình thường · 'GOIY' gợi ý xem lại (chỉ người làm thấy là chính) · 'LON' lệch lớn và lặp lại (tháng) — trưởng phòng mới cần xem.

   Đã chạy: DEV + PROD 12/12/2026 (md5 ghi ở ghi chú rasoat-congviec-bochuan-chamcong-1212)
   Phục hồi: DROP PROCEDURE dbo.sp_CV_BangGioTuan (đối tượng mới, không đổi dữ liệu)
   ===================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_CV_BangGioTuan
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}');
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @Rong UNIQUEIDENTIFIER = '00000000-0000-0000-0000-000000000000';

    IF @iLenh NOT IN ('bgt-ds', 'bgt-ct') THROW 52601, N'Lệnh bảng giờ công tuần không hợp lệ.', 1;

    DECLARE @TkMe UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    IF @TkMe IS NULL THROW 52602, N'Cần đăng nhập tài khoản.', 1;

    /* ---------- ngưỡng (Cấu hình chung, sửa được — mặc định nếu chưa khai) ---------- */
    DECLARE @cfg NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CV_DOISOAT_GIOCONG');
    IF ISJSON(@cfg) <> 1 SET @cfg = N'{}';
    DECLARE @NghiTrua DECIMAL(5, 2) = ISNULL(TRY_CONVERT(DECIMAL(5, 2), JSON_VALUE(@cfg, '$.NghiTrua')), 1),         -- giờ nghỉ trưa trừ khi vào trước 13:00 và ra sau 12:00
            @DungSaiTuan DECIMAL(6, 2) = ISNULL(TRY_CONVERT(DECIMAL(6, 2), JSON_VALUE(@cfg, '$.DungSaiTuan')), 4),  -- tuần: khai vượt có mặt quá X giờ → gợi ý
            @LonThang DECIMAL(6, 2) = ISNULL(TRY_CONVERT(DECIMAL(6, 2), JSON_VALUE(@cfg, '$.LonThang')), 16),       -- tháng: khai vượt có mặt quá X giờ → lớn
            @LonKhongCC INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@cfg, '$.LonKhongCC')), 5),                        -- tháng: ≥ X ngày khai giờ không có chấm công / QR / đơn → lớn
            @LonOtNghi INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@cfg, '$.LonOtNghi')), 3),                          -- tháng: ≥ X ngày OT ngày nghỉ không có chấm công → lớn
            @GioGop DECIMAL(5, 2) = ISNULL(TRY_CONVERT(DECIMAL(5, 2), JSON_VALUE(@cfg, '$.GioDongGop')), 8);        -- dòng giờ > X = ghi gộp nhiều ngày (không so theo ngày)

    /* ---------- phạm vi ---------- */
    DECLARE @ToanCty BIT = CASE WHEN dbo.fn_HT_LaCeo(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0
                                     OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1 THEN 1 ELSE 0 END;
    DECLARE @Pv TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    IF @ToanCty = 1
        INSERT @Pv SELECT Id FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0;
    ELSE
    BEGIN
        ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkMe AND ISNULL(a.IsDeleted, 0) = 0
                      UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
        INSERT @Pv SELECT DISTINCT Id FROM cap WHERE Id <> @TkMe OPTION (MAXRECURSION 10);
        INSERT @Pv VALUES (@TkMe);
    END
    DECLARE @PhamVi VARCHAR(10) = CASE WHEN @ToanCty = 1 THEN 'TOANCTY' WHEN (SELECT COUNT(*) FROM @Pv) > 1 THEN 'CAPDUOI' ELSE 'CANHAN' END;

    /* ---------- khoảng ngày ---------- */
    DECLARE @Tu DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay')), @Den DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.DenNgay'));
    IF @Den IS NULL OR @Den > @HomNay SET @Den = @HomNay;
    IF @Tu IS NULL SET @Tu = DATEADD(DAY, 1 - DAY(@Den), @Den);
    IF @Tu < '2024-01-01' SET @Tu = '2024-01-01';
    IF @Tu > @Den THROW 52603, N'Từ ngày phải trước đến ngày.', 1;
    DECLARE @TkCt UNIQUEIDENTIFIER = NULL;
    IF @iLenh = 'bgt-ct'
    BEGIN
        SET @TkCt = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.TkId'));
        IF @TkCt IS NULL SET @TkCt = @TkMe;
        IF NOT EXISTS (SELECT 1 FROM @Pv WHERE Id = @TkCt) THROW 52604, N'Bạn chỉ xem được bảng giờ của mình và người mình quản lý.', 1;
        IF DATEDIFF(DAY, @Tu, @Den) > 62 SET @Tu = DATEADD(DAY, -62, @Den);
        DELETE @Pv WHERE Id <> @TkCt;
    END
    ELSE IF DATEDIFF(DAY, @Tu, @Den) > 185 THROW 52605, N'Chọn tối đa 6 tháng (186 ngày) mỗi lần.', 1;
    -- lọc một người (bgt-ds) nếu có
    DECLARE @TkLoc UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.LocTkId'));
    IF @iLenh = 'bgt-ds' AND @TkLoc IS NOT NULL DELETE @Pv WHERE Id <> @TkLoc;

    DECLARE @Lich TABLE (Ngay DATE PRIMARY KEY, HeSo DECIMAL(4, 2), TenNghi NVARCHAR(200));
    ;WITH k AS (SELECT @Tu AS Ngay UNION ALL SELECT DATEADD(DAY, 1, Ngay) FROM k WHERE Ngay < @Den)
    INSERT @Lich SELECT k.Ngay, f.HeSo, f.TenNghi FROM k CROSS APPLY dbo.fn_CC_CongTy_LichNgay(k.Ngay) f OPTION (MAXRECURSION 400);

    /* ---------- giờ đã khai: dòng việc con của việc cấp lá ---------- */
    DECLARE @Dong TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, TkId UNIQUEIDENTIFIER, Ngay DATE, Gio DECIMAL(9, 2), OT BIT, Gop BIT, CoMa BIT, CongViecId UNIQUEIDENTIFIER);
    INSERT @Dong
    SELECT ct.Id, c.NguoiThucHienId, CAST(ct.NgayHoanThanh AS DATE), CAST(ct.SoGioCong AS DECIMAL(9, 2)), ISNULL(ct.IsOT, 0),
           CASE WHEN ct.SoGioCong > @GioGop THEN 1 ELSE 0 END,
           CASE WHEN m.CongViecId IS NULL THEN 0 ELSE 1 END, c.Id
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
    JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = ct.CongViecId AND ISNULL(c.IsDeleted, 0) = 0
    JOIN @Pv p ON p.Id = c.NguoiThucHienId
    LEFT JOIN dbo.DUAN_CONGVIEC_MAUMA m ON m.CongViecId = c.Id
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ct.SoGioCong > 0
      AND ct.NgayHoanThanh >= @Tu AND ct.NgayHoanThanh < DATEADD(DAY, 1, @Den)
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = c.Id AND ISNULL(x.IsDeleted, 0) = 0);

    /* ---------- có mặt theo ngày ---------- */
    DECLARE @Ngay TABLE (TkId UNIQUEIDENTIFIER, Ngay DATE, Vao DATETIME, Ra DATETIME, GioDuAn DECIMAL(7, 2), Noi VARCHAR(5), Nghi BIT,
                         PRIMARY KEY (TkId, Ngay));
    ;WITH vp AS (
        SELECT c.NhanVienId AS TkId, CAST(c.NgayThang AS DATE) AS Ngay, c.GioVao AS Vao,
               CASE WHEN CAST(c.GioRa AS DATE) = CAST(c.NgayThang AS DATE) THEN c.GioRa END AS Ra
        FROM dbo.CHAMCONG c JOIN @Pv p ON p.Id = c.NhanVienId
        WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayThang >= @Tu AND c.NgayThang < DATEADD(DAY, 1, @Den) AND c.NhanVienId <> @Rong
        UNION ALL
        SELECT l.TaiKhoanId, CAST(l.ThoiGian AS DATE), MIN(l.ThoiGian), CASE WHEN COUNT(*) > 1 THEN MAX(l.ThoiGian) END
        FROM dbo.CC_MAY_LUOTCHAM l JOIN @Pv p ON p.Id = l.TaiKhoanId
        WHERE l.ThoiGian >= @Tu AND l.ThoiGian < DATEADD(DAY, 1, @Den)
        GROUP BY l.TaiKhoanId, CAST(l.ThoiGian AS DATE)),
    vp2 AS (SELECT TkId, Ngay, MIN(Vao) AS Vao, MAX(Ra) AS Ra FROM vp GROUP BY TkId, Ngay),
    da AS (
        SELECT t.Id AS TkId, CAST(cc.NgayChamCong AS DATE) AS Ngay, SUM(ISNULL(v.TGian, 0)) AS Gio
        FROM dbo.CHAMCONGNHANSUCHINHLY cc
        JOIN dbo.TAIKHOAN t ON t.NhanSuId = cc.NhanSuId AND t.NhanSuId IS NOT NULL
        JOIN @Pv p ON p.Id = t.Id
        LEFT JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = cc.Id AND ISNULL(v.IsDeleted, 0) = 0
        WHERE ISNULL(cc.IsDeleted, 0) = 0 AND cc.NgayChamCong >= @Tu AND cc.NgayChamCong < DATEADD(DAY, 1, @Den)
        GROUP BY t.Id, CAST(cc.NgayChamCong AS DATE)),
    ngoai AS (
        SELECT w.UserId AS TkId, CAST(w.ThoiGian AS DATE) AS Ngay, 'WFH' AS Noi
        FROM dbo.NS_LAMVIECTAINHA w JOIN @Pv p ON p.Id = w.UserId
        WHERE ISNULL(w.IsDeleted, 0) = 0 AND w.TrangThaiDuyetId = 2 AND w.ThoiGian >= @Tu AND w.ThoiGian < DATEADD(DAY, 1, @Den)
        UNION ALL
        SELECT tp.ThanhPhanId, l.Ngay, 'CT'
        FROM dbo.DANGKYLICHCONGTAC d
        JOIN dbo.DANGKYLICHCONGTAC_THANHPHAN tp ON tp.LienKetID = d.Id
        JOIN @Pv p ON p.Id = tp.ThanhPhanId
        JOIN @Lich l ON l.Ngay BETWEEN CAST(d.ThoiGianDi AS DATE) AND CAST(ISNULL(d.ThoiGianVe, d.ThoiGianDi) AS DATE)
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1 AND d.QuanTriDuyetId = 1),
    nghi AS (
        SELECT DISTINCT n.UserId AS TkId, l.Ngay
        FROM dbo.NS_NGHIPHEP n JOIN @Pv p ON p.Id = n.UserId
        JOIN @Lich l ON l.Ngay BETWEEN CAST(n.TuNgay AS DATE) AND CAST(n.DenNgay AS DATE)
        WHERE ISNULL(n.IsDeleted, 0) = 0 AND n.TrangThaiDuyetId = 2),
    khoa AS (SELECT TkId, Ngay FROM vp2 UNION SELECT TkId, Ngay FROM da UNION SELECT TkId, Ngay FROM ngoai UNION SELECT TkId, Ngay FROM nghi
             UNION SELECT TkId, Ngay FROM @Dong)
    INSERT @Ngay
    SELECT k.TkId, k.Ngay, v.Vao, v.Ra, d.Gio,
           CASE WHEN d.TkId IS NOT NULL THEN 'DA' WHEN v.TkId IS NOT NULL THEN 'VP'
                ELSE (SELECT TOP 1 o.Noi FROM ngoai o WHERE o.TkId = k.TkId AND o.Ngay = k.Ngay ORDER BY o.Noi) END,
           CASE WHEN n.TkId IS NULL THEN 0 ELSE 1 END
    FROM khoa k
    LEFT JOIN vp2 v ON v.TkId = k.TkId AND v.Ngay = k.Ngay
    LEFT JOIN da d ON d.TkId = k.TkId AND d.Ngay = k.Ngay
    LEFT JOIN nghi n ON n.TkId = k.TkId AND n.Ngay = k.Ngay;

    /* ---------- tổng theo người × ngày ---------- */
    DECLARE @N TABLE (TkId UNIQUEIDENTIFIER, Ngay DATE, Tuan DATE, Thang CHAR(7), HeSo DECIMAL(4, 2), Vao DATETIME, Ra DATETIME, Noi VARCHAR(5), Nghi BIT,
                      CoMat DECIMAL(7, 2), Khai DECIMAL(9, 2), KhaiNgay DECIMAL(9, 2), OT DECIMAL(9, 2), Gop DECIMAL(9, 2), CoMa DECIMAL(9, 2),
                      KhongCC BIT, OtNghiKhongCC BIT, PRIMARY KEY (TkId, Ngay));
    INSERT @N
    SELECT n.TkId, n.Ngay, DATEADD(DAY, -((DATEPART(WEEKDAY, n.Ngay) + @@DATEFIRST - 2) % 7), n.Ngay), CONVERT(CHAR(7), n.Ngay, 126), l.HeSo,
           n.Vao, n.Ra, n.Noi, n.Nghi,
           CASE WHEN n.Ra IS NOT NULL AND n.Vao IS NOT NULL AND n.Ra > n.Vao
                THEN CAST(DATEDIFF(MINUTE, n.Vao, n.Ra) / 60.0 AS DECIMAL(7, 2))
                     - CASE WHEN CAST(n.Vao AS TIME) < '13:00' AND CAST(n.Ra AS TIME) > '12:00' THEN @NghiTrua ELSE 0 END
                WHEN n.Noi = 'DA' AND n.GioDuAn > 0 THEN n.GioDuAn END,
           ISNULL(g.Khai, 0), ISNULL(g.KhaiNgay, 0), ISNULL(g.OT, 0), ISNULL(g.Gop, 0), ISNULL(g.CoMa, 0),
           CASE WHEN ISNULL(g.KhaiNgay, 0) > 0 AND n.Noi IS NULL AND n.Nghi = 0 THEN 1 ELSE 0 END,
           CASE WHEN l.HeSo = 0 AND ISNULL(g.OT, 0) > 0 AND n.Noi IS NULL THEN 1 ELSE 0 END
    FROM @Ngay n JOIN @Lich l ON l.Ngay = n.Ngay
    OUTER APPLY (SELECT SUM(d.Gio) AS Khai, SUM(CASE WHEN d.Gop = 0 THEN d.Gio ELSE 0 END) AS KhaiNgay,
                        SUM(CASE WHEN d.OT = 1 THEN d.Gio ELSE 0 END) AS OT, SUM(CASE WHEN d.Gop = 1 THEN d.Gio ELSE 0 END) AS Gop,
                        SUM(CASE WHEN d.CoMa = 1 THEN d.Gio ELSE 0 END) AS CoMa
                 FROM @Dong d WHERE d.TkId = n.TkId AND d.Ngay = n.Ngay) g;
    -- chênh chỉ tính ngày có giờ có mặt đo được (văn phòng đủ vào / ra, hoặc dự án có giờ); ngày từ xa / công tác / thiếu giờ ra không so

    IF @iLenh = 'bgt-ct'
    BEGIN
        SELECT (SELECT CAST(@TkCt AS VARCHAR(36)) AS TkId,
                       (SELECT LTRIM(RTRIM(ISNULL(HoLot, '') + ' ' + ISNULL(Ten, ''))) FROM dbo.TAIKHOAN WHERE Id = @TkCt) AS HoTen,
                       CONVERT(VARCHAR(10), @Tu, 23) AS TuNgay, CONVERT(VARCHAR(10), @Den, 23) AS DenNgay,
                       CASE WHEN @TkCt = @TkMe THEN 1 ELSE 0 END AS LaToi,
                       JSON_QUERY(ISNULL((
                           SELECT CONVERT(VARCHAR(10), l.Ngay, 23) AS Ngay, l.HeSo, l.TenNghi,
                                  CONVERT(VARCHAR(5), n.Vao, 108) AS Vao, CONVERT(VARCHAR(5), n.Ra, 108) AS Ra, n.Noi, n.Nghi, n.CoMat,
                                  n.Khai, n.OT, n.Gop, n.KhongCC, n.OtNghiKhongCC,
                                  CASE WHEN n.CoMat IS NOT NULL THEN n.KhaiNgay - n.CoMat END AS Chenh,
                                  JSON_QUERY(ISNULL((
                                      SELECT CAST(d.CongViecId AS VARCHAR(36)) AS CongViecId, c.TenCongViec, ct.TenCongViecCon AS TenCon,
                                             d.Gio, d.OT, d.Gop, m.Ma, da.MaDuAn,
                                             CONVERT(VARCHAR(10), ct.NgayTao, 23) AS NgayNhap
                                      FROM @Dong d
                                      JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET ct ON ct.Id = d.Id
                                      JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = d.CongViecId
                                      LEFT JOIN dbo.DUAN_CONGVIEC_MAUMA m ON m.CongViecId = d.CongViecId
                                      LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = c.DuAnId
                                      WHERE d.TkId = @TkCt AND d.Ngay = l.Ngay ORDER BY d.Gio DESC FOR JSON PATH), N'[]')) AS Dong
                           FROM @Lich l LEFT JOIN @N n ON n.Ngay = l.Ngay AND n.TkId = @TkCt
                           ORDER BY l.Ngay FOR JSON PATH), N'[]')) AS Ngay
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- bgt-ds: người × tuần + người × tháng ---------- */
    DECLARE @T TABLE (TkId UNIQUEIDENTIFIER, Tuan DATE, NgayCoMat INT, NgayDuAn INT, NgayNgoai INT, NgayNghi INT, CoMat DECIMAL(9, 2),
                      KhaiSo DECIMAL(9, 2), Khai DECIMAL(9, 2), OT DECIMAL(9, 2), Gop DECIMAL(9, 2), CoMa DECIMAL(9, 2), KhongCC INT, OtNghiKhongCC INT,
                      Chenh DECIMAL(9, 2), PRIMARY KEY (TkId, Tuan));
    INSERT @T
    SELECT TkId, Tuan,
           SUM(CASE WHEN Noi IN ('VP', 'DA') THEN 1 ELSE 0 END), SUM(CASE WHEN Noi = 'DA' THEN 1 ELSE 0 END),
           SUM(CASE WHEN Noi IN ('WFH', 'CT') THEN 1 ELSE 0 END), SUM(CAST(Nghi AS INT)),
           SUM(CASE WHEN CoMat IS NOT NULL THEN CoMat ELSE 0 END), SUM(CASE WHEN CoMat IS NOT NULL THEN KhaiNgay ELSE 0 END),
           SUM(Khai), SUM(OT), SUM(Gop), SUM(CoMa), SUM(CAST(KhongCC AS INT)), SUM(CAST(OtNghiKhongCC AS INT)),
           SUM(CASE WHEN CoMat IS NOT NULL THEN KhaiNgay - CoMat ELSE 0 END)
    FROM @N GROUP BY TkId, Tuan;

    DECLARE @M TABLE (TkId UNIQUEIDENTIFIER, Thang CHAR(7), Khai DECIMAL(9, 2), CoMat DECIMAL(9, 2), Chenh DECIMAL(9, 2), KhongCC INT, OtNghiKhongCC INT,
                      Gop DECIMAL(9, 2), CoMa DECIMAL(9, 2), Muc VARCHAR(5), PRIMARY KEY (TkId, Thang));
    INSERT @M
    SELECT TkId, Thang, SUM(Khai), SUM(CASE WHEN CoMat IS NOT NULL THEN CoMat ELSE 0 END),
           SUM(CASE WHEN CoMat IS NOT NULL THEN KhaiNgay - CoMat ELSE 0 END), SUM(CAST(KhongCC AS INT)), SUM(CAST(OtNghiKhongCC AS INT)),
           SUM(Gop), SUM(CoMa), ''
    FROM @N GROUP BY TkId, Thang;
    UPDATE @M SET Muc = CASE WHEN Chenh > @LonThang OR KhongCC >= @LonKhongCC OR OtNghiKhongCC >= @LonOtNghi THEN 'LON'
                             WHEN Chenh > @DungSaiTuan OR KhongCC > 0 OR OtNghiKhongCC > 0 OR Gop > 0 THEN 'GOIY' ELSE '' END;

    SELECT (SELECT CONVERT(VARCHAR(10), @Tu, 23) AS TuNgay, CONVERT(VARCHAR(10), @Den, 23) AS DenNgay, @PhamVi AS PhamVi,
                   CAST(@TkMe AS VARCHAR(36)) AS TkToi,
                   JSON_QUERY((SELECT @NghiTrua AS NghiTrua, @DungSaiTuan AS DungSaiTuan, @LonThang AS LonThang, @LonKhongCC AS LonKhongCC,
                                      @LonOtNghi AS LonOtNghi, @GioGop AS GioDongGop FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS CauHinh,
                   JSON_QUERY(ISNULL((SELECT CONVERT(VARCHAR(10), x.Tuan, 23) AS Tuan FROM (SELECT DISTINCT DATEADD(DAY, -((DATEPART(WEEKDAY, Ngay) + @@DATEFIRST - 2) % 7), Ngay) AS Tuan FROM @Lich) x
                                      ORDER BY x.Tuan FOR JSON PATH), N'[]')) AS Tuan,
                   JSON_QUERY(ISNULL((
                       SELECT CAST(t.Id AS VARCHAR(36)) AS TkId, t.UserName, LTRIM(RTRIM(ISNULL(t.HoLot, '') + ' ' + ISNULL(t.Ten, ''))) AS HoTen,
                              pb.TenGoi AS PhongBan,
                              (SELECT SUM(Khai) FROM @T WHERE TkId = t.Id) AS Khai, (SELECT SUM(OT) FROM @T WHERE TkId = t.Id) AS OT,
                              (SELECT SUM(CoMat) FROM @T WHERE TkId = t.Id) AS CoMat, (SELECT SUM(Gop) FROM @T WHERE TkId = t.Id) AS Gop,
                              (SELECT SUM(CoMa) FROM @T WHERE TkId = t.Id) AS CoMa, (SELECT SUM(NgayCoMat) FROM @T WHERE TkId = t.Id) AS NgayCoMat,
                              (SELECT COUNT(*) FROM @M WHERE TkId = t.Id AND Muc = 'LON') AS ThangLon,
                              (SELECT COUNT(*) FROM @M WHERE TkId = t.Id AND Muc = 'GOIY') AS ThangGoiY,
                              JSON_QUERY(ISNULL((SELECT CONVERT(VARCHAR(10), w.Tuan, 23) AS Tuan, w.NgayCoMat, w.NgayDuAn, w.NgayNgoai, w.NgayNghi, w.CoMat,
                                                        w.Khai, w.OT, w.Gop, w.CoMa, w.KhongCC, w.OtNghiKhongCC, w.Chenh,
                                                        CASE WHEN w.Chenh > @DungSaiTuan OR w.KhongCC > 0 OR w.OtNghiKhongCC > 0 OR w.Gop > 0 THEN 'GOIY' ELSE '' END AS Muc
                                                 FROM @T w WHERE w.TkId = t.Id ORDER BY w.Tuan FOR JSON PATH), N'[]')) AS Tuans,
                              JSON_QUERY(ISNULL((SELECT m.Thang, m.Khai, m.CoMat, m.Chenh, m.KhongCC, m.OtNghiKhongCC, m.Gop, m.CoMa, m.Muc
                                                 FROM @M m WHERE m.TkId = t.Id ORDER BY m.Thang FOR JSON PATH), N'[]')) AS Thangs
                       FROM dbo.TAIKHOAN t
                       LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
                       WHERE t.Id IN (SELECT TkId FROM @T)
                       ORDER BY (SELECT COUNT(*) FROM @M WHERE TkId = t.Id AND Muc = 'LON') DESC, pb.TenGoi, t.Ten
                       FOR JSON PATH), N'[]')) AS Nguoi
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
