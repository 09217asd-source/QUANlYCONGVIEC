/* =====================================================================================================================
   16/12/2026 — «TUẦN NÀY AI LÀM GÌ» (tab ở Dashboard công việc /DashBoardCongViec/Index#tuan)
   Chủ dự án: «Có chức năng nào tổng hợp từng cá nhân, cả phòng kết quả công việc theo tuần, theo thời gian không? lãnh đạo muốn biết đã làm gì?
   ai không làm...» → «Làm tab này» + «nhớ dùng AI phân tích cho chính xác».
   dbo.sp_QCV_TuanAiLamGi @iLenh, @iJson, @iNguoi → một chuỗi JSON (BE api/quanlycongviec/tuanlamgi-*):
     tal-quyen                           → {Xem, MoiPhong} (có hiện tab không)
     tal-ds   {TuNgay, DenNgay}          → mỗi người một dòng: tình trạng + có mặt + giờ khai + so kỳ trước + việc đã làm (tối đa 12)
     tal-ct   {TkId, TuNgay, DenNgay}    → từng ngày của một người: vào / ra, dòng giờ, việc xong, việc tạo
     tal-canlam {TkId, Can: 1|0|null}    → đặt người «cần khai» / «không cần khai» / về mặc định (chỉ người xem mọi phòng; nhật ký HT_CAUHINH_CHUNG_LS)
   Tình trạng (KHÔNG kết luận «không làm», chỉ nói dữ liệu có gì):
     KHONGDL chưa khai, không thấy chấm công · COMAT có chấm công, chưa khai · COVIEC chưa ghi giờ nhưng có việc xong / duyệt / tạo việc / chấm công dự án
     KHAIIT khai < 50 % giờ ngày làm · NGHI nghỉ phép cả kỳ · DAKHAI
   Giờ tự động («Nhập liệu tự động…») tách riêng, không tính là đã khai. Giờ = việc cấp lá, như «Bảng giờ công tuần».
   Quyền: chức năng SYS_MENU «Tuần này ai làm gì · xem mọi phòng» (dashboardcongviec_tuanmoiphongcontroller, Xem) = mọi người của đơn vị đang chọn;
     không có → người mình quản lý (TAIKHOAN.NguoiQuanLyId, tối đa 6 cấp); không quản lý ai → không có tab.
   Chỉ đọc, trừ tal-canlam (một khoá cấu hình CV_TUAN_CANKHAI). KHÔNG gửi nhắc — nhắc do lãnh đạo bấm, qua cửa sổ Nhắc việc sẵn có.
   Đã chạy: DEV 16/12/2026 · PROD 16/12/2026 (chủ dự án «Chạy PROD»; md5 khớp 430F89FC)
   PHỤC HỒI: DROP PROCEDURE dbo.sp_QCV_TuanAiLamGi; DELETE dbo.PHANQUYEN WHERE ControllerName='dashboardcongviec_tuanmoiphongcontroller';
             DELETE dbo.SYS_MENU WHERE ControllerName='dashboardcongviec_tuanmoiphongcontroller'; DELETE dbo.HT_CAUHINH_CHUNG WHERE Khoa='CV_TUAN_CANKHAI';
   ===================================================================================================================== */
SET NOCOUNT ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_QCV_TuanAiLamGi
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @u VARCHAR(256) = LTRIM(RTRIM(ISNULL(@iNguoi, ''))), @kq NVARCHAR(MAX), @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @j NVARCHAR(MAX) = CASE WHEN ISJSON(@iJson) = 1 THEN @iJson ELSE N'{}' END;
    DECLARE @TkMe UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    IF @TkMe IS NULL THROW 53101, N'Cần đăng nhập tài khoản.', 1;
    IF @iLenh NOT IN ('tal-quyen', 'tal-ds', 'tal-ct', 'tal-canlam') THROW 53102, N'Lệnh không hợp lệ.', 1;

    /* ---------- phạm vi ---------- */
    DECLARE @Moi BIT = dbo.fn_HT_CoChucNang(@u, 'dashboardcongviec_tuanmoiphongcontroller');
    CREATE TABLE #pv (Id UNIQUEIDENTIFIER PRIMARY KEY);
    DECLARE @Dv UNIQUEIDENTIFIER = dbo.fn_DonViHienHanh();   -- xem mọi phòng = trong đơn vị đang chọn (NULL: chạy tay, không lọc)
    IF @Moi = 1
        INSERT #pv SELECT t.Id FROM dbo.TAIKHOAN t WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.IsActived = 1
            AND (@Dv IS NULL OR t.DonViId = @Dv OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = t.Id AND m.DonViId = @Dv AND m.IsActived = 1 AND t.DonViId IS NULL));
    ELSE
    BEGIN
        ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkMe AND ISNULL(a.IsDeleted, 0) = 0
                      UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
        INSERT #pv SELECT DISTINCT t.Id FROM dbo.TAIKHOAN t JOIN cap ON cap.Id = t.Id WHERE t.IsActived = 1 AND t.Id <> @TkMe OPTION (MAXRECURSION 10);
    END
    DECLARE @Xem BIT = CASE WHEN @Moi = 1 OR EXISTS (SELECT 1 FROM #pv) THEN 1 ELSE 0 END;
    IF @iLenh = 'tal-quyen' BEGIN SELECT (SELECT @Xem AS Xem, @Moi AS MoiPhong FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN; END
    IF @Xem = 0 THROW 53103, N'Bạn chưa quản lý nhân viên nào và chưa được cấp chức năng «Tuần này ai làm gì · xem mọi phòng».', 1;

    DECLARE @cfg NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CV_TUAN_CANKHAI');
    IF ISJSON(@cfg) <> 1 OR @cfg IS NULL SET @cfg = N'{}';
    DECLARE @TkCt UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.TkId'));

    /* ---------- tal-canlam ---------- */
    IF @iLenh = 'tal-canlam'
    BEGIN
        IF @Moi = 0 THROW 53104, N'Chỉ người được xem mọi phòng mới đặt được ai không cần khai.', 1;
        IF @TkCt IS NULL OR NOT EXISTS (SELECT 1 FROM #pv WHERE Id = @TkCt) THROW 53105, N'Không tìm thấy người này.', 1;
        DECLARE @can VARCHAR(5) = JSON_VALUE(@j, '$.Can'), @moiCfg NVARCHAR(MAX);
        ;WITH x AS (SELECT LOWER(a.[key]) K, a.value V FROM OPENJSON(@cfg) a WHERE LOWER(a.[key]) <> LOWER(CAST(@TkCt AS VARCHAR(36)))
                    UNION ALL SELECT LOWER(CAST(@TkCt AS VARCHAR(36))), @can WHERE @can IN ('0', '1'))
        SELECT @moiCfg = N'{' + ISNULL(STRING_AGG(CAST(CONCAT('"', K, '":', V) AS NVARCHAR(MAX)), ','), N'') + N'}' FROM x;
        SET XACT_ABORT ON; BEGIN TRAN;
        INSERT dbo.HT_CAUHINH_CHUNG_LS (Khoa, GiaTriCu, GiaTriMoi, NguoiSua, NgaySua) VALUES ('CV_TUAN_CANKHAI', @cfg, @moiCfg, @u, GETDATE());
        UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = @moiCfg, NguoiSua = @u, NgaySua = GETDATE() WHERE Khoa = 'CV_TUAN_CANKHAI';
        IF @@ROWCOUNT = 0 INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
            VALUES ('CV_TUAN_CANKHAI', @moiCfg, N'«Tuần này ai làm gì»: người cần (1) / không cần (0) khai việc, ghi đè quy tắc mặc định', @u, GETDATE());
        COMMIT;
        SELECT N'{"Ok":1}' AS Json; RETURN;
    END

    /* ---------- khoảng ngày ---------- */
    DECLARE @Tu DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay')), @Den DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.DenNgay'));
    IF @Tu IS NULL OR @Den IS NULL THROW 53106, N'Chọn từ ngày và đến ngày.', 1;
    IF @Tu > @Den THROW 53107, N'Từ ngày phải trước đến ngày.', 1;
    IF @Tu > @HomNay THROW 53108, N'Khoảng ngày này chưa tới.', 1;
    IF DATEDIFF(DAY, @Tu, @Den) > 92 THROW 53109, N'Chọn tối đa 3 tháng mỗi lần.', 1;
    DECLARE @SoNgay INT = DATEDIFF(DAY, @Tu, @Den) + 1;
    DECLARE @TuT DATE = DATEADD(DAY, -@SoNgay, @Tu), @DenT DATE = DATEADD(DAY, -1, @Tu);   -- kỳ liền trước, cùng số ngày
    DECLARE @DenTinh DATE = CASE WHEN @Den > @HomNay THEN @HomNay ELSE @Den END;           -- chỉ tính đến hôm nay
    IF @iLenh = 'tal-ct'
    BEGIN
        IF @TkCt IS NULL OR NOT EXISTS (SELECT 1 FROM #pv WHERE Id = @TkCt) THROW 53110, N'Bạn chỉ xem được người mình quản lý.', 1;
        DELETE #pv WHERE Id <> @TkCt;
    END

    CREATE TABLE #lich (Ngay DATE PRIMARY KEY, HeSo DECIMAL(4, 2), TenNghi NVARCHAR(200));
    ;WITH k AS (SELECT @Tu AS Ngay UNION ALL SELECT DATEADD(DAY, 1, Ngay) FROM k WHERE Ngay < @DenTinh)
    INSERT #lich SELECT k.Ngay, f.HeSo, f.TenNghi FROM k CROSS APPLY dbo.fn_CC_CongTy_LichNgay(k.Ngay) f OPTION (MAXRECURSION 400);

    /* ---------- dòng giờ (kỳ này + kỳ trước) ---------- */
    CREATE TABLE #d (Id UNIQUEIDENTIFIER PRIMARY KEY, TkId UNIQUEIDENTIFIER, CvId UNIQUEIDENTIFIER, Ngay DATE, Gio DECIMAL(9, 2), OT BIT, TuDong BIT, Truoc BIT, NgayNhap DATE);
    INSERT #d
    SELECT ct.Id, c.NguoiThucHienId, c.Id, CAST(ct.NgayHoanThanh AS DATE), ct.SoGioCong, ISNULL(ct.IsOT, 0),
           CASE WHEN ct.TenCongViecCon LIKE N'Nhập liệu tự động%' THEN 1 ELSE 0 END, CASE WHEN ct.NgayHoanThanh < @Tu THEN 1 ELSE 0 END, CAST(ct.NgayTao AS DATE)
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
    JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = ct.CongViecId AND ISNULL(c.IsDeleted, 0) = 0
    JOIN #pv p ON p.Id = c.NguoiThucHienId
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ct.SoGioCong > 0 AND ct.NgayHoanThanh >= @TuT AND ct.NgayHoanThanh < DATEADD(DAY, 1, @Den)
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = c.Id AND ISNULL(x.IsDeleted, 0) = 0);

    /* ---------- có mặt / nghỉ theo ngày ---------- */
    CREATE TABLE #n (TkId UNIQUEIDENTIFIER, Ngay DATE, Vao DATETIME, Ra DATETIME, Vp BIT, Da BIT, Ngoai VARCHAR(3), Nghi BIT, PRIMARY KEY (TkId, Ngay));
    CREATE TABLE #cm (TkId UNIQUEIDENTIFIER, Ngay DATE, Vao DATETIME, Ra DATETIME, Loai VARCHAR(4));
    INSERT #cm SELECT c.NhanVienId, CAST(c.NgayThang AS DATE), c.GioVao, CASE WHEN CAST(c.GioRa AS DATE) = CAST(c.NgayThang AS DATE) THEN c.GioRa END, 'VP'
        FROM dbo.CHAMCONG c JOIN #pv p ON p.Id = c.NhanVienId WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayThang >= @Tu AND c.NgayThang < DATEADD(DAY, 1, @DenTinh);
    INSERT #cm SELECT l.TaiKhoanId, CAST(l.ThoiGian AS DATE), MIN(l.ThoiGian), CASE WHEN COUNT(*) > 1 THEN MAX(l.ThoiGian) END, 'VP'
        FROM dbo.CC_MAY_LUOTCHAM l JOIN #pv p ON p.Id = l.TaiKhoanId WHERE l.ThoiGian >= @Tu AND l.ThoiGian < DATEADD(DAY, 1, @DenTinh) GROUP BY l.TaiKhoanId, CAST(l.ThoiGian AS DATE);
    INSERT #cm SELECT t.Id, CAST(cc.NgayChamCong AS DATE), NULL, NULL, 'DA'
        FROM dbo.CHAMCONGNHANSUCHINHLY cc JOIN dbo.TAIKHOAN t ON t.NhanSuId = cc.NhanSuId JOIN #pv p ON p.Id = t.Id
        WHERE ISNULL(cc.IsDeleted, 0) = 0 AND cc.NgayChamCong >= @Tu AND cc.NgayChamCong < DATEADD(DAY, 1, @DenTinh) GROUP BY t.Id, CAST(cc.NgayChamCong AS DATE);
    INSERT #cm SELECT w.UserId, CAST(w.ThoiGian AS DATE), NULL, NULL, 'WFH' FROM dbo.NS_LAMVIECTAINHA w JOIN #pv p ON p.Id = w.UserId
        WHERE ISNULL(w.IsDeleted, 0) = 0 AND w.TrangThaiDuyetId = 2 AND w.ThoiGian >= @Tu AND w.ThoiGian < DATEADD(DAY, 1, @DenTinh);
    INSERT #cm SELECT tp.ThanhPhanId, l.Ngay, NULL, NULL, 'CT' FROM dbo.DANGKYLICHCONGTAC d JOIN dbo.DANGKYLICHCONGTAC_THANHPHAN tp ON tp.LienKetID = d.Id JOIN #pv p ON p.Id = tp.ThanhPhanId
        JOIN #lich l ON l.Ngay BETWEEN CAST(d.ThoiGianDi AS DATE) AND CAST(ISNULL(d.ThoiGianVe, d.ThoiGianDi) AS DATE)
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1 AND d.QuanTriDuyetId = 1;
    INSERT #cm SELECT n.UserId, l.Ngay, NULL, NULL, 'PHEP' FROM dbo.NS_NGHIPHEP n JOIN #pv p ON p.Id = n.UserId
        JOIN #lich l ON l.Ngay BETWEEN CAST(n.TuNgay AS DATE) AND CAST(n.DenNgay AS DATE) WHERE ISNULL(n.IsDeleted, 0) = 0 AND n.TrangThaiDuyetId = 2;
    INSERT #n SELECT TkId, Ngay, MIN(Vao), MAX(Ra), MAX(CASE WHEN Loai = 'VP' THEN 1 ELSE 0 END), MAX(CASE WHEN Loai = 'DA' THEN 1 ELSE 0 END),
                     MAX(CASE WHEN Loai IN ('WFH', 'CT') THEN Loai END), MAX(CASE WHEN Loai = 'PHEP' THEN 1 ELSE 0 END) FROM #cm GROUP BY TkId, Ngay;

    /* ---------- tal-ct: một người, từng ngày ---------- */
    IF @iLenh = 'tal-ct'
    BEGIN
        SELECT (SELECT CAST(t.Id AS VARCHAR(36)) AS TkId, LTRIM(RTRIM(CONCAT(t.HoLot, N' ', t.Ten))) AS HoTen,
            JSON_QUERY(ISNULL((SELECT CONVERT(VARCHAR(10), l.Ngay, 23) AS Ngay, l.HeSo, l.TenNghi, CONVERT(VARCHAR(5), n.Vao, 108) AS Vao, CONVERT(VARCHAR(5), n.Ra, 108) AS Ra,
                    ISNULL(n.Vp, 0) AS Vp, ISNULL(n.Da, 0) AS Da, n.Ngoai, ISNULL(n.Nghi, 0) AS Nghi,
                    JSON_QUERY(ISNULL((SELECT CAST(d.CvId AS VARCHAR(36)) AS CvId, c.TenCongViec AS Ten, ct.TenCongViecCon AS Con, d.Gio, d.OT, d.TuDong, da.MaDuAn, c.TrangThaiId AS TT,
                                              CONVERT(VARCHAR(10), d.NgayNhap, 23) AS NgayNhap
                        FROM #d d JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET ct ON ct.Id = d.Id JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = d.CvId LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = c.DuAnId
                        WHERE d.TkId = t.Id AND d.Ngay = l.Ngay ORDER BY d.Gio DESC FOR JSON PATH), N'[]')) AS Dong
                FROM #lich l LEFT JOIN #n n ON n.Ngay = l.Ngay AND n.TkId = t.Id ORDER BY l.Ngay FOR JSON PATH), N'[]')) AS Ngay,
            JSON_QUERY(ISNULL((SELECT TOP 40 CAST(c.Id AS VARCHAR(36)) AS CvId, c.TenCongViec AS Ten, da.MaDuAn, CONVERT(VARCHAR(10), c.NgayHoanThanh, 23) AS Ngay
                FROM dbo.DUAN_QUANLYCONGVIEC c LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = c.DuAnId WHERE c.NguoiThucHienId = t.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.TrangThaiId = 6
                  AND c.TenCongViec NOT LIKE N'Nhập liệu: %' AND c.NgayHoanThanh >= @Tu AND c.NgayHoanThanh < DATEADD(DAY, 1, @Den) ORDER BY c.NgayHoanThanh FOR JSON PATH), N'[]')) AS ViecXong,
            JSON_QUERY(ISNULL((SELECT TOP 40 CAST(c.Id AS VARCHAR(36)) AS CvId, c.TenCongViec AS Ten, da.MaDuAn, CONVERT(VARCHAR(10), c.NgayTao, 23) AS Ngay
                FROM dbo.DUAN_QUANLYCONGVIEC c LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = c.DuAnId WHERE c.NguoiTao = t.UserName AND ISNULL(c.IsDeleted, 0) = 0
                  AND c.TenCongViec NOT LIKE N'Nhập liệu: %' AND c.NgayTao >= @Tu AND c.NgayTao < DATEADD(DAY, 1, @Den) ORDER BY c.NgayTao FOR JSON PATH), N'[]')) AS ViecTao
            FROM dbo.TAIKHOAN t WHERE t.Id = @TkCt FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- tal-ds: ai cần khai ---------- */
    CREATE TABLE #ng (Id UNIQUEIDENTIFIER PRIMARY KEY, UserName VARCHAR(256), HoTen NVARCHAR(300), PhongBan NVARCHAR(300), ChucVu NVARCHAR(300), LyDoMien NVARCHAR(60),
        NgayLam DECIMAL(6, 2), NgayVp INT, NgayDa INT, NgayNgoai INT, NgayNghi INT, NgayCoMat INT, Khai DECIMAL(9, 2), OT DECIMAL(9, 2), TuDong DECIMAL(9, 2), NgayKhai INT, KhaiTruoc DECIMAL(9, 2),
        Xong INT, Tao INT, Duyet INT, CcDa INT, QuaHan INT, NgayPm INT, CmNghi INT, KhaiCuoi DATE, TinhTrang VARCHAR(10));
    INSERT #ng (Id, UserName, HoTen, PhongBan, ChucVu, LyDoMien)
    SELECT t.Id, t.UserName, LTRIM(RTRIM(CONCAT(t.HoLot, N' ', t.Ten))), pb.TenGoi, cv.TenChucVu,
           CASE WHEN cf.V = '1' THEN NULL WHEN cf.V = '0' THEN N'Lãnh đạo đặt không cần khai'
                WHEN mi.TaiKhoanId IS NOT NULL OR pb.TenGoi COLLATE Latin1_General_CI_AI = N'Ban Giam doc' THEN N'Ban Giám đốc / miễn điểm danh'
                WHEN t.NhanSuId IS NULL OR t.PhongBanId IS NULL THEN N'Chưa gắn hồ sơ hoặc phòng ban'
                WHEN ns.LoaiNhanVienId = 9 THEN N'Thời vụ' WHEN ns.LoaiNhanVienId = 5 THEN N'Thực tập'
                WHEN pb.TenGoi LIKE N'Chỉnh lý %' THEN N'Nhân sự hiện trường dự án'
                WHEN cv.TenChucVu COLLATE Latin1_General_CI_AI IN (N'Ve sinh', N'Bao ve', N'Tap vu', N'Lai xe') THEN cv.TenChucVu END
    FROM #pv p JOIN dbo.TAIKHOAN t ON t.Id = p.Id
    LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = t.NhanSuId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = t.ChucVuID
    LEFT JOIN (SELECT DISTINCT TaiKhoanId FROM dbo.fn_CC_MienDiemDanh_Ds()) mi ON mi.TaiKhoanId = t.Id
    OUTER APPLY (SELECT TOP 1 a.value V FROM OPENJSON(@cfg) a WHERE a.[key] = LOWER(CAST(t.Id AS VARCHAR(36)))) cf;

    UPDATE g SET
        NgayLam = (SELECT ISNULL(SUM(HeSo), 0) FROM #lich), 
        NgayVp = ISNULL(c.Vp, 0), NgayDa = ISNULL(c.Da, 0), NgayNgoai = ISNULL(c.Ngoai, 0), NgayNghi = ISNULL(c.Nghi, 0), NgayCoMat = ISNULL(c.CoMat, 0),
        Khai = ISNULL(h.Khai, 0), OT = ISNULL(h.OT, 0), TuDong = ISNULL(h.TuDong, 0), NgayKhai = ISNULL(h.NgayKhai, 0), KhaiTruoc = ISNULL(h.Truoc, 0),
        Xong = ISNULL(x.N, 0), Tao = ISNULL(ta.N, 0), Duyet = ISNULL(dy.N, 0), CcDa = ISNULL(cd.N, 0), QuaHan = ISNULL(qh.N, 0), NgayPm = ISNULL(pm.N, 0), CmNghi = ISNULL(c.CmNghi, 0)
    FROM #ng g
    OUTER APPLY (SELECT SUM(CAST(n.Vp AS INT)) Vp, SUM(CAST(n.Da AS INT)) Da, COUNT(n.Ngoai) Ngoai, SUM(CASE WHEN n.Nghi = 1 AND l.HeSo > 0 THEN 1 ELSE 0 END) Nghi,
                        SUM(CASE WHEN (n.Vp = 1 OR n.Da = 1) AND l.HeSo > 0 THEN 1 ELSE 0 END) CoMat,
                        SUM(CASE WHEN (n.Vp = 1 OR n.Da = 1) AND l.HeSo = 0 THEN 1 ELSE 0 END) CmNghi FROM #n n JOIN #lich l ON l.Ngay = n.Ngay WHERE n.TkId = g.Id) c
    OUTER APPLY (SELECT SUM(CASE WHEN Truoc = 0 AND TuDong = 0 THEN Gio END) Khai, SUM(CASE WHEN Truoc = 0 AND TuDong = 0 AND OT = 1 THEN Gio END) OT, SUM(CASE WHEN Truoc = 0 AND TuDong = 1 THEN Gio END) TuDong,
                        COUNT(DISTINCT CASE WHEN Truoc = 0 AND TuDong = 0 THEN Ngay END) NgayKhai, SUM(CASE WHEN Truoc = 1 AND TuDong = 0 THEN Gio END) Truoc FROM #d WHERE TkId = g.Id) h
    OUTER APPLY (SELECT COUNT(*) N FROM dbo.DUAN_QUANLYCONGVIEC v WHERE v.NguoiThucHienId = g.Id AND ISNULL(v.IsDeleted, 0) = 0 AND v.TrangThaiId = 6 AND v.TenCongViec NOT LIKE N'Nhập liệu: %'
                 AND v.NgayHoanThanh >= @Tu AND v.NgayHoanThanh < DATEADD(DAY, 1, @Den)) x
    OUTER APPLY (SELECT COUNT(*) N FROM dbo.DUAN_QUANLYCONGVIEC v WHERE v.NguoiTao = g.UserName AND ISNULL(v.IsDeleted, 0) = 0 AND v.TenCongViec NOT LIKE N'Nhập liệu: %'
                 AND v.NgayTao >= @Tu AND v.NgayTao < DATEADD(DAY, 1, @Den)) ta
    -- giờ do người này duyệt; một loạt > 50 dòng trong cùng một phút là duyệt hàng loạt bằng công cụ, không coi là dấu vết làm việc
    OUTER APPLY (SELECT SUM(z.N) N FROM (SELECT COUNT(*) N FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET v WHERE v.NguoiDuyetGio = g.UserName AND v.NguoiTao <> g.UserName AND ISNULL(v.IsDeleted, 0) = 0 AND v.DuyetGio = 1
                 AND v.NgayDuyetGio >= @Tu AND v.NgayDuyetGio < DATEADD(DAY, 1, @Den) GROUP BY CONVERT(VARCHAR(16), v.NgayDuyetGio, 120) HAVING COUNT(*) <= 50) z) dy
    OUTER APPLY (SELECT COUNT(*) N FROM dbo.CHAMCONGNHANSUCHINHLY v WHERE v.NguoiTao = g.UserName AND ISNULL(v.IsDeleted, 0) = 0 AND v.NgayTao >= @Tu AND v.NgayTao < DATEADD(DAY, 1, @Den)) cd
    OUTER APPLY (SELECT COUNT(*) N FROM dbo.DUAN_QUANLYCONGVIEC v WHERE v.NguoiThucHienId = g.Id AND ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) <> 6
                 AND v.DuKienDenNgay >= @Tu AND v.DuKienDenNgay < DATEADD(DAY, 1, @Den) AND CAST(v.DuKienDenNgay AS DATE) < @HomNay) qh
    OUTER APPLY (SELECT COUNT(DISTINCT CAST(lg.NgayGio AS DATE)) N FROM dbo.HT_SUDUNG_LOG lg WHERE lg.UserName = g.UserName AND lg.NgayGio >= @Tu AND lg.NgayGio < DATEADD(DAY, 1, @Den)) pm;
    UPDATE g SET KhaiCuoi = (SELECT MAX(CAST(ct.NgayHoanThanh AS DATE)) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = ct.CongViecId AND ISNULL(c.IsDeleted, 0) = 0
                                WHERE c.NguoiThucHienId = g.Id AND ISNULL(ct.IsDeleted, 0) = 0 AND ct.SoGioCong > 0 AND ct.TenCongViecCon NOT LIKE N'Nhập liệu tự động%' AND ct.NgayHoanThanh <= @HomNay)
    FROM #ng g WHERE g.Khai = 0 AND g.LyDoMien IS NULL;
    UPDATE #ng SET TinhTrang = CASE
        WHEN Khai > 0 AND NgayLam - NgayNghi > 0 AND Khai < (NgayLam - NgayNghi) * 4 THEN 'KHAIIT'
        WHEN Khai > 0 THEN 'DAKHAI'
        WHEN NgayLam > 0 AND NgayNghi >= NgayLam THEN 'NGHI'
        WHEN Xong + Tao + Duyet + CcDa > 0 THEN 'COVIEC'
        WHEN NgayVp + NgayDa + NgayNgoai > 0 THEN 'COMAT'
        ELSE 'KHONGDL' END;

    /* việc đã làm: gộp theo việc, tối đa 12 việc nhiều giờ nhất mỗi người; thêm việc xong không ghi giờ */
    CREATE TABLE #v (TkId UNIQUEIDENTIFIER, CvId UNIQUEIDENTIFIER, Gio DECIMAL(9, 2), Stt INT);
    INSERT #v SELECT TkId, CvId, Gio, ROW_NUMBER() OVER (PARTITION BY TkId ORDER BY Gio DESC, CvId)
    FROM (SELECT TkId, CvId, SUM(Gio) Gio FROM #d WHERE Truoc = 0 AND TuDong = 0 GROUP BY TkId, CvId
          UNION ALL SELECT v.NguoiThucHienId, v.Id, 0 FROM dbo.DUAN_QUANLYCONGVIEC v JOIN #ng g ON g.Id = v.NguoiThucHienId
                    WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.TrangThaiId = 6 AND v.TenCongViec NOT LIKE N'Nhập liệu: %' AND v.NgayHoanThanh >= @Tu AND v.NgayHoanThanh < DATEADD(DAY, 1, @Den)
                      AND NOT EXISTS (SELECT 1 FROM #d d WHERE d.CvId = v.Id AND d.TkId = v.NguoiThucHienId AND d.Truoc = 0)) z;

    DECLARE @Muon DECIMAL(9, 1) = (SELECT AVG(1.0 * DATEDIFF(DAY, ct.NgayHoanThanh, ct.NgayTao)) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = ct.CongViecId
        JOIN #pv p ON p.Id = c.NguoiThucHienId WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ct.SoGioCong > 0 AND ct.TenCongViecCon NOT LIKE N'Nhập liệu tự động%'
        AND ct.NgayHoanThanh >= DATEADD(DAY, -45, @HomNay) AND ct.NgayHoanThanh < DATEADD(DAY, -14, @HomNay) AND ct.NgayTao >= ct.NgayHoanThanh);

    SELECT (SELECT CONVERT(VARCHAR(10), @Tu, 23) AS TuNgay, CONVERT(VARCHAR(10), @Den, 23) AS DenNgay, CONVERT(VARCHAR(10), @TuT, 23) AS TuTruoc, CONVERT(VARCHAR(10), @DenT, 23) AS DenTruoc,
                   CONVERT(VARCHAR(10), @HomNay, 23) AS HomNay, @Moi AS MoiPhong, @Muon AS KhaiMuonTB, (SELECT ISNULL(SUM(HeSo), 0) FROM #lich) AS NgayLam,
                   JSON_QUERY(ISNULL((
                       SELECT CAST(g.Id AS VARCHAR(36)) AS TkId, g.UserName, g.HoTen, g.PhongBan, g.ChucVu, g.TinhTrang, g.NgayLam, g.NgayVp, g.NgayDa, g.NgayNgoai, g.NgayNghi, g.NgayCoMat,
                              g.Khai, g.OT, g.TuDong, g.NgayKhai, g.KhaiTruoc, g.Xong, g.Tao, g.Duyet, g.CcDa, g.QuaHan, g.NgayPm, g.CmNghi, (SELECT COUNT(*) FROM dbo.TAIKHOAN q WHERE q.NguoiQuanLyId = g.Id AND ISNULL(q.IsDeleted, 0) = 0 AND q.IsActived = 1) AS SoNguoiQL, CONVERT(VARCHAR(10), g.KhaiCuoi, 23) AS KhaiCuoi,
                              (SELECT COUNT(*) FROM #v v WHERE v.TkId = g.Id) AS SoViec,
                              JSON_QUERY(ISNULL((SELECT CAST(v.CvId AS VARCHAR(36)) AS CvId, LEFT(c.TenCongViec, 200) AS Ten, v.Gio, da.MaDuAn, c.TrangThaiId AS TT,
                                     (SELECT LEFT(STRING_AGG(CAST(m.T AS NVARCHAR(MAX)), N'; '), 300) FROM (SELECT DISTINCT LEFT(LTRIM(RTRIM(ct.TenCongViecCon)), 120) T FROM #d d JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET ct ON ct.Id = d.Id
                                          WHERE d.TkId = v.TkId AND d.CvId = v.CvId AND d.Truoc = 0) m WHERE m.T <> c.TenCongViec) AS Con
                                  FROM #v v JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = v.CvId LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = c.DuAnId
                                  WHERE v.TkId = g.Id AND v.Stt <= 12 ORDER BY v.Stt FOR JSON PATH), N'[]')) AS Viec
                       FROM #ng g WHERE g.LyDoMien IS NULL OR g.Khai > 0
                       ORDER BY CASE g.TinhTrang WHEN 'KHONGDL' THEN 1 WHEN 'COMAT' THEN 2 WHEN 'COVIEC' THEN 3 WHEN 'KHAIIT' THEN 4 WHEN 'NGHI' THEN 5 ELSE 6 END, g.PhongBan, g.HoTen
                       FOR JSON PATH), N'[]')) AS Nguoi,
                   JSON_QUERY(ISNULL((SELECT CAST(g.Id AS VARCHAR(36)) AS TkId, g.HoTen, g.PhongBan, g.LyDoMien AS LyDo FROM #ng g WHERE g.LyDoMien IS NOT NULL AND g.Khai = 0
                       ORDER BY g.LyDoMien, g.HoTen FOR JSON PATH), N'[]')) AS KhongCan
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
/* ---------- chức năng SYS_MENU: admin bật / tắt ở Phân quyền; cấp sẵn Ban Giám đốc + CEO + Admin ---------- */
DECLARE @Ma VARCHAR(200) = 'dashboardcongviec_tuanmoiphongcontroller';
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @Ma)
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    SELECT TOP 1 @Ma, 'chucnang', 'tuanmoiphong', N'Tuần này ai làm gì · xem mọi phòng', NhomQuyenId, 993, 1, 0, 0, 0, 0, 0, 1, 0 FROM dbo.SYS_MENU WHERE ControllerName = 'dashboardcongvieccontroller';
INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), v.Id, @Ma, 1, 0, 0, 0, 0, 0 FROM dbo.VAITRO v
WHERE ISNULL(v.IsDeleted, 0) = 0 AND (v.Ma IN ('BAN_GIAM_DOC', 'ADMIN_TOANQUYEN') OR v.TenGoi = N'Điều hành (CEO)')
  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = v.Id AND p.ControllerName = @Ma);
GO
