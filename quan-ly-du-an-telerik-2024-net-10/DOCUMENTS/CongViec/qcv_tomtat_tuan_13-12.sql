/* =====================================================================================================================
   13/12/2026 — QLCV P2-B: TÓM TẮT TUẦN TỰ ĐỘNG + DỰ BÁO TRỄ HẠN (chủ dự án chọn «P2-B tóm tắt tuần»; chỉ thêm mới)
   sp_QCV_TomTatTuan (@iLenh, @iJson, @iNguoi → JSON) qua /ChamCongNhanVien/ChamNhanhApi/ttt-*:
     ttt-nguoi {UserName?, Tuan?} — tóm tắt một người một tuần (mặc định: tôi, tuần này): tổng giờ / OT / số ngày khai, theo dự án,
               theo mã công việc chuẩn, việc đã làm (nội dung dòng giờ), việc xong trong tuần, việc quá hạn, NGUY CƠ TRỄ HẠN, lần đã gửi.
     ttt-nhom  {Tuan?} — người quản lý: mọi người trong phạm vi (cùng quy tắc sp_QCV_ConLai «nhom»: ceo đơn vị / Duyệt-Xoá Quản lý chấm công /
               Xem Lương = toàn công ty; còn lại cấp dưới theo TAIKHOAN.NguoiQuanLyId 6 cấp) — giờ, việc xong, quá hạn, nguy cơ, đã gửi tóm tắt chưa.
     ttt-gui   {Tuan?, NoiDung} — gửi tóm tắt (người dùng sửa được trước khi gửi) cho người quản lý trực tiếp (TAIKHOAN.NguoiQuanLyId) qua chuông
               (sp_HT_Nhac_Gui, nguồn «qcv-ttt», link mở thẳng tóm tắt người đó); lưu QCV_TOMTAT_TUAN; gửi lại được (mỗi lần một chuông).
     ttt-cc    {Ngay?} — (bản 2, 13/12) gợi ý giờ theo chấm công cho form ghi giờ: giờ có mặt (CHAMCONG, dbo.fn_CC_GioCoMat; hôm nay chưa
               chấm ra thì tính đến giờ hiện tại) so với giờ đã khai trong ngày (không tính OT) → còn chưa khai. Chỉ của mình.
     ttt-nguoi bản 2 thêm giờ có mặt theo ngày (TheoNgay.CoMat, Tong.CoMat).
   Dự báo trễ hạn (chỉ gợi ý, không đổi dữ liệu) — việc chưa xong, chưa trình (trạng thái ≠ 4/5/6), hạn trong 14 ngày tới:
     · CHAM   : phần đã làm (giờ đã khai ÷ giờ dự kiến, không có thì cột Tiến độ) thấp hơn phần thời gian đã qua > 25 điểm;
     · KHONGGIO: còn ≤ 3 ngày mà 7 ngày qua không ghi giờ (và chưa làm ≥ 80%);
     · THIEUGIO: giờ dự kiến còn lại > 8 giờ × số ngày làm việc (Thứ Hai–Sáu) còn lại.
   Chỉ đọc trừ ttt-gui. Người xem người khác ngoài phạm vi → 52861.
   Chạy: bản 1 DEV + PROD 13/12/2026 · bản 2 (ttt-cc + giờ có mặt) DEV + PROD 13/12/2026.
   Phục hồi: DROP PROCEDURE dbo.sp_QCV_TomTatTuan; DROP TABLE dbo.QCV_TOMTAT_TUAN;
             chuông đã gửi: DUAN_THONGBAO_NHACVIEC WHERE NguoiTao = N'he-thong:nhacbs-qcv-ttt'.
   ===================================================================================================================== */
SET NOCOUNT ON;
GO
IF OBJECT_ID('dbo.QCV_TOMTAT_TUAN') IS NULL
CREATE TABLE dbo.QCV_TOMTAT_TUAN (
    Id          BIGINT IDENTITY(1,1) CONSTRAINT PK_QCV_TOMTAT_TUAN PRIMARY KEY,
    UserId      UNIQUEIDENTIFIER NOT NULL,
    Tuan        DATE NOT NULL,
    NguoiNhanId UNIQUEIDENTIFIER NULL,
    NoiDung     NVARCHAR(MAX) NULL,
    NgayGui     DATETIME NOT NULL CONSTRAINT DF_QCV_TOMTAT_TUAN_N DEFAULT GETDATE());
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_QCV_TOMTAT_TUAN_UT' AND object_id = OBJECT_ID('dbo.QCV_TOMTAT_TUAN'))
    CREATE INDEX IX_QCV_TOMTAT_TUAN_UT ON dbo.QCV_TOMTAT_TUAN (UserId, Tuan);
GO
CREATE OR ALTER PROCEDURE dbo.sp_QCV_TomTatTuan
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @u VARCHAR(256) = LTRIM(RTRIM(ISNULL(@iNguoi, ''))), @kq NVARCHAR(MAX);
    DECLARE @TkMe UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    IF @TkMe IS NULL THROW 52801, N'Chưa đăng nhập.', 1;
    IF @iLenh NOT IN ('ttt-nguoi', 'ttt-nhom', 'ttt-gui', 'ttt-cc') THROW 52811, N'Lệnh không hợp lệ.', 1;
    SET @iJson = CASE WHEN ISJSON(ISNULL(NULLIF(@iJson, ''), '{}')) = 1 THEN ISNULL(NULLIF(@iJson, ''), '{}') ELSE '{}' END;

    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @Ngay DATE = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Tuan') AS DATE), @HomNay);
    IF @Ngay > @HomNay SET @Ngay = @HomNay;
    DECLARE @DauTuan DATE = DATEADD(DAY, -((DATEPART(WEEKDAY, @Ngay) + @@DATEFIRST - 2) % 7), @Ngay);   -- Thứ Hai
    DECLARE @CuoiTuan DATE = DATEADD(DAY, 6, @DauTuan);

    /* ---------- ttt-cc: giờ có mặt (chấm công) ↔ giờ đã khai một ngày, chỉ của mình ---------- */
    IF @iLenh = 'ttt-cc'
    BEGIN
        DECLARE @nCc DATE = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Ngay') AS DATE), @HomNay);
        IF @nCc > @HomNay SET @nCc = @HomNay;
        DECLARE @coMat DECIMAL(8, 2), @soLuot INT, @dangLam BIT = 0, @thieuRa BIT = 0, @vao DATETIME, @ra DATETIME;
        SELECT @soLuot = COUNT(*), @vao = MIN(c.GioVao), @ra = MAX(c.GioRa),
               @coMat = SUM(g.Gio),
               @dangLam = MAX(CASE WHEN c.GioRa IS NULL AND @nCc = @HomNay THEN 1 ELSE 0 END),
               @thieuRa = MAX(CASE WHEN c.GioRa IS NULL AND @nCc < @HomNay THEN 1 ELSE 0 END)
        FROM dbo.CHAMCONG c
        CROSS APPLY dbo.fn_CC_GioCoMat(c.GioVao, CASE WHEN c.GioRa IS NULL AND @nCc = @HomNay THEN GETDATE() ELSE c.GioRa END) g
        WHERE c.NhanVienId = @TkMe AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayThang >= @nCc AND c.NgayThang < DATEADD(DAY, 1, @nCc);
        DECLARE @khai FLOAT = (SELECT SUM(CAST(ISNULL(SoGioCong, 0) AS FLOAT)) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET
                               WHERE NguoiTao = @u AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsOT, 0) = 0 AND NgayHoanThanh >= @nCc AND NgayHoanThanh < DATEADD(DAY, 1, @nCc));
        SELECT @kq = (SELECT Ngay = @nCc, CoChamCong = CAST(CASE WHEN @soLuot > 0 THEN 1 ELSE 0 END AS BIT), DangLam = ISNULL(@dangLam, 0), ThieuRa = ISNULL(@thieuRa, 0),
                             Vao = CONVERT(VARCHAR(5), @vao, 108), Ra = CONVERT(VARCHAR(5), @ra, 108),
                             CoMat = ISNULL(@coMat, 0), DaKhai = ISNULL(@khai, 0),
                             Con = CASE WHEN ISNULL(@coMat, 0) - ISNULL(@khai, 0) >= 0.25 THEN FLOOR((ISNULL(@coMat, 0) - ISNULL(@khai, 0)) * 4) / 4.0 ELSE 0 END
                      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    /* ---------- phạm vi (giống sp_QCV_ConLai «nhom») ---------- */
    DECLARE @ToanCty BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0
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

    /* ---------- người cần tính ---------- */
    CREATE TABLE #ng (Id UNIQUEIDENTIFIER PRIMARY KEY, UserName VARCHAR(256), HoTen NVARCHAR(256));
    IF @iLenh = 'ttt-nhom'
    BEGIN
        /* chỉ người còn hoạt động có giờ trong tuần hoặc có việc mở */
        INSERT #ng SELECT t.Id, t.UserName, ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName)
        FROM dbo.TAIKHOAN t JOIN @Pv p ON p.Id = t.Id
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1
          AND (EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.NguoiTao = t.UserName AND ISNULL(c.IsDeleted, 0) = 0
                       AND c.NgayHoanThanh >= @DauTuan AND c.NgayHoanThanh < DATEADD(DAY, 1, @CuoiTuan))
            OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC v WHERE v.NguoiThucHienId = t.Id AND ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) <> 6));
    END
    ELSE
    BEGIN
        DECLARE @ai VARCHAR(256) = CASE WHEN @iLenh = 'ttt-gui' THEN @u ELSE ISNULL(NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.UserName'))), ''), @u) END;
        INSERT #ng SELECT TOP 1 t.Id, t.UserName, ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName) FROM dbo.TAIKHOAN t WHERE t.UserName = @ai AND ISNULL(t.IsDeleted, 0) = 0;
        IF NOT EXISTS (SELECT 1 FROM #ng) THROW 52860, N'Không tìm thấy người này.', 1;
        IF NOT EXISTS (SELECT 1 FROM #ng n JOIN @Pv p ON p.Id = n.Id) THROW 52861, N'Bạn chỉ xem được tóm tắt của mình và người mình quản lý.', 1;
    END

    /* ---------- dòng giờ trong tuần ---------- */
    CREATE TABLE #d (NguoiId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, Ngay DATE, Gio FLOAT, IsOT BIT, NoiDung NVARCHAR(500));
    INSERT #d
    SELECT n.Id, c.CongViecId, CAST(c.NgayHoanThanh AS DATE), CAST(ISNULL(c.SoGioCong, 0) AS FLOAT), ISNULL(c.IsOT, 0), LEFT(LTRIM(RTRIM(c.TenCongViecCon)), 500)
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c JOIN #ng n ON n.UserName = c.NguoiTao
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayHoanThanh >= @DauTuan AND c.NgayHoanThanh < DATEADD(DAY, 1, @CuoiTuan);

    /* ---------- việc mở + dự báo trễ hạn ---------- */
    CREATE TABLE #v (Id UNIQUEIDENTIFIER PRIMARY KEY, NguoiId UNIQUEIDENTIFIER, Ten NVARCHAR(MAX), DuAnId UNIQUEIDENTIFIER, TrangThaiId INT,
                     TuNgay DATE, DenNgay DATE, GioDuKien FLOAT, TienDo FLOAT, GioDaKhai FLOAT, LanGhiCuoi DATE,
                     PhanLam FLOAT, PhanTg FLOAT, NgayLamCon INT, NguyCo VARCHAR(10));
    INSERT #v (Id, NguoiId, Ten, DuAnId, TrangThaiId, TuNgay, DenNgay, GioDuKien, TienDo)
    SELECT v.Id, v.NguoiThucHienId, v.TenCongViec, v.DuAnId, ISNULL(v.TrangThaiId, 0), CAST(v.DuKienTuNgay AS DATE), CAST(v.DuKienDenNgay AS DATE),
           CAST(v.GioCongDuKien AS FLOAT), CAST(v.TienDo AS FLOAT)
    FROM dbo.DUAN_QUANLYCONGVIEC v JOIN #ng n ON n.Id = v.NguoiThucHienId
    WHERE ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) <> 6;
    ;WITH g AS (SELECT c.CongViecId, SUM(CAST(ISNULL(c.SoGioCong, 0) AS FLOAT)) Gio, MAX(CAST(c.NgayHoanThanh AS DATE)) Lc
                FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c JOIN #v ON #v.Id = c.CongViecId WHERE ISNULL(c.IsDeleted, 0) = 0 GROUP BY c.CongViecId)
    UPDATE v SET GioDaKhai = g.Gio, LanGhiCuoi = g.Lc FROM #v v JOIN g ON g.CongViecId = v.Id;
    UPDATE #v SET
        PhanLam = CASE WHEN GioDuKien > 0 THEN ISNULL(GioDaKhai, 0) / GioDuKien WHEN TienDo IS NOT NULL THEN CASE WHEN TienDo > 1 THEN TienDo / 100 ELSE TienDo END END,
        PhanTg  = CASE WHEN TuNgay IS NOT NULL AND DenNgay >= TuNgay
                       THEN CAST(DATEDIFF(DAY, TuNgay, @HomNay) + 1 AS FLOAT) / (DATEDIFF(DAY, TuNgay, DenNgay) + 1) END,
        NgayLamCon = CASE WHEN DenNgay >= @HomNay THEN
                       (SELECT COUNT(*) FROM (SELECT TOP (DATEDIFF(DAY, @HomNay, DenNgay) + 1) d = DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 0)) - 1, @HomNay)
                                              FROM sys.all_objects) x WHERE (DATEPART(WEEKDAY, x.d) + @@DATEFIRST - 2) % 7 < 5) END
    WHERE DenNgay IS NOT NULL;
    UPDATE #v SET NguyCo =
        CASE WHEN PhanLam IS NOT NULL AND PhanTg IS NOT NULL AND PhanLam + 0.25 < PhanTg THEN 'CHAM'
             WHEN GioDuKien > 0 AND GioDuKien - ISNULL(GioDaKhai, 0) > 8.0 * ISNULL(NgayLamCon, 0) THEN 'THIEUGIO'
             WHEN DATEDIFF(DAY, @HomNay, DenNgay) <= 3 AND (LanGhiCuoi IS NULL OR LanGhiCuoi < DATEADD(DAY, -7, @HomNay)) AND ISNULL(PhanLam, 0) < 0.8 THEN 'KHONGGIO' END
    WHERE DenNgay >= @HomNay AND DenNgay <= DATEADD(DAY, 14, @HomNay) AND TrangThaiId NOT IN (4, 5);

    /* việc xong trong tuần (trình / hoàn thành có ngày hoàn thành trong tuần) */
    CREATE TABLE #x (Id UNIQUEIDENTIFIER PRIMARY KEY, NguoiId UNIQUEIDENTIFIER, Ten NVARCHAR(MAX), DuAnId UNIQUEIDENTIFIER, TrangThaiId INT, NgayHT DATE);
    INSERT #x SELECT v.Id, v.NguoiThucHienId, v.TenCongViec, v.DuAnId, v.TrangThaiId, CAST(v.NgayHoanThanh AS DATE)
    FROM dbo.DUAN_QUANLYCONGVIEC v JOIN #ng n ON n.Id = v.NguoiThucHienId
    WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.TrangThaiId IN (4, 5, 6) AND v.NgayHoanThanh >= @DauTuan AND v.NgayHoanThanh < DATEADD(DAY, 1, @CuoiTuan);

    IF @iLenh = 'ttt-nhom'
    BEGIN
        SELECT @kq = (SELECT PhamVi = CASE WHEN @ToanCty = 1 THEN 'TOANCTY' ELSE 'CAPDUOI' END, Tu = @DauTuan, Den = @CuoiTuan,
            Nguoi = (SELECT n.UserName, n.HoTen, LaToi = CAST(CASE WHEN n.Id = @TkMe THEN 1 ELSE 0 END AS BIT),
                            Gio = ISNULL((SELECT SUM(Gio) FROM #d WHERE NguoiId = n.Id), 0),
                            GioOT = ISNULL((SELECT SUM(Gio) FROM #d WHERE NguoiId = n.Id AND IsOT = 1), 0),
                            SoNgay = (SELECT COUNT(DISTINCT Ngay) FROM #d WHERE NguoiId = n.Id),
                            Xong = (SELECT COUNT(*) FROM #x WHERE NguoiId = n.Id),
                            QuaHan = (SELECT COUNT(*) FROM #v WHERE NguoiId = n.Id AND DenNgay < @HomNay),
                            NguyCo = (SELECT COUNT(*) FROM #v WHERE NguoiId = n.Id AND NguyCo IS NOT NULL),
                            DaGui = (SELECT MAX(g.NgayGui) FROM dbo.QCV_TOMTAT_TUAN g WHERE g.UserId = n.Id AND g.Tuan = @DauTuan)
                     FROM #ng n ORDER BY (SELECT COUNT(*) FROM #v WHERE NguoiId = n.Id AND (NguyCo IS NOT NULL OR DenNgay < @HomNay)) DESC, n.HoTen
                     FOR JSON PATH, INCLUDE_NULL_VALUES)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    DECLARE @nId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM #ng);
    IF @iLenh = 'ttt-gui'
    BEGIN
        DECLARE @nd NVARCHAR(MAX) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.NoiDung'))), N'');
        IF @nd IS NULL THROW 52862, N'Nội dung tóm tắt trống.', 1;
        DECLARE @ql UNIQUEIDENTIFIER = (SELECT NguoiQuanLyId FROM dbo.TAIKHOAN WHERE Id = @TkMe);
        IF @ql IS NULL OR @ql = @TkMe OR NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @ql AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1)
            THROW 52863, N'Bạn chưa có người quản lý trực tiếp (Hồ sơ tài khoản) — chép nội dung để gửi theo cách khác.', 1;
        DECLARE @ten NVARCHAR(256) = (SELECT HoTen FROM #ng), @id BIGINT;
        BEGIN TRAN;
        INSERT dbo.QCV_TOMTAT_TUAN (UserId, Tuan, NguoiNhanId, NoiDung) VALUES (@TkMe, @DauTuan, @ql, @nd);
        SET @id = SCOPE_IDENTITY();
        CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo VARCHAR(10), Khoa NVARCHAR(200));
        INSERT #NhacGui VALUES (@ql, N'Tóm tắt tuần ' + FORMAT(@DauTuan, 'dd/MM') + N'–' + FORMAT(@CuoiTuan, 'dd/MM') + N' của ' + @ten, @nd,
            N'/QuanLyCongViec/Index?module=phanViec&sbttt=' + @u + N'&tuan=' + CONVERT(VARCHAR(10), @DauTuan, 23), 'info', N'qcv-ttt-' + CAST(@id AS NVARCHAR(20)));
        DECLARE @sc TABLE (n INT);
        INSERT @sc EXEC dbo.sp_HT_Nhac_Gui N'qcv-ttt', N'NHAC';
        COMMIT;
        SELECT @kq = (SELECT Ok = 1, NguoiNhan = (SELECT ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(HoLot, N'') + N' ' + ISNULL(Ten, N''))), N''), UserName) FROM dbo.TAIKHOAN WHERE Id = @ql) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        SELECT @kq; RETURN;
    END

    /* ---------- ttt-nguoi ---------- */
    CREATE TABLE #cm (Ngay DATE PRIMARY KEY, CoMat FLOAT);
    INSERT #cm
    SELECT CAST(c.NgayThang AS DATE), SUM(CAST(g.Gio AS FLOAT))
    FROM dbo.CHAMCONG c
    CROSS APPLY dbo.fn_CC_GioCoMat(c.GioVao, CASE WHEN c.GioRa IS NULL AND CAST(c.NgayThang AS DATE) = @HomNay THEN GETDATE() ELSE c.GioRa END) g
    WHERE c.NhanVienId = @nId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayThang >= @DauTuan AND c.NgayThang < DATEADD(DAY, 1, @CuoiTuan)
    GROUP BY CAST(c.NgayThang AS DATE);
    SELECT @kq = (SELECT
        Nguoi = JSON_QUERY((SELECT n.UserName, n.HoTen, LaToi = CAST(CASE WHEN n.Id = @TkMe THEN 1 ELSE 0 END AS BIT),
                                   QuanLy = (SELECT ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(q.HoLot, N'') + N' ' + ISNULL(q.Ten, N''))), N''), q.UserName) FROM dbo.TAIKHOAN t JOIN dbo.TAIKHOAN q ON q.Id = t.NguoiQuanLyId AND q.Id <> t.Id AND ISNULL(q.IsDeleted, 0) = 0 WHERE t.Id = n.Id)
                            FROM #ng n FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)),
        Tu = @DauTuan, Den = @CuoiTuan, LaTuanNay = CAST(CASE WHEN @HomNay <= @CuoiTuan THEN 1 ELSE 0 END AS BIT),
        Tong = JSON_QUERY((SELECT Gio = ISNULL(SUM(Gio), 0), GioOT = ISNULL(SUM(CASE WHEN IsOT = 1 THEN Gio END), 0), SoNgay = COUNT(DISTINCT Ngay), SoDong = COUNT(*),
                                  SoViec = COUNT(DISTINCT CongViecId), Xong = (SELECT COUNT(*) FROM #x),
                                  CoMat = (SELECT SUM(CoMat) FROM #cm),
                                  QuaHan = (SELECT COUNT(*) FROM #v WHERE DenNgay < @HomNay), NguyCo = (SELECT COUNT(*) FROM #v WHERE NguyCo IS NOT NULL)
                           FROM #d FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
        TheoNgay = (SELECT Ngay = ISNULL(a.Ngay, cm.Ngay), Gio = ISNULL(a.Gio, 0), CoMat = cm.CoMat
                    FROM (SELECT Ngay, Gio = SUM(Gio) FROM #d GROUP BY Ngay) a FULL JOIN #cm cm ON cm.Ngay = a.Ngay
                    ORDER BY ISNULL(a.Ngay, cm.Ngay) FOR JSON PATH, INCLUDE_NULL_VALUES),
        DuAn = (SELECT TOP 10 da.MaDuAn, da.TenDuAn, Gio = SUM(d.Gio) FROM #d d JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = d.CongViecId
                LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId GROUP BY da.MaDuAn, da.TenDuAn ORDER BY SUM(d.Gio) DESC FOR JSON PATH, INCLUDE_NULL_VALUES),
        MaChuan = (SELECT TOP 8 Ma = ISNULL(mm.Ma, N'—'), TenGoi = ISNULL(mt.TenGoi, N'Chưa gắn mã chuẩn'), Gio = SUM(d.Gio)
                   FROM #d d LEFT JOIN dbo.DUAN_CONGVIEC_MAUMA mm ON mm.CongViecId = d.CongViecId
                   OUTER APPLY (SELECT TOP 1 m.TenGoi FROM dbo.DUAN_CONGVIEC_MAU m WHERE m.Ma = mm.Ma ORDER BY m.IsActived DESC, m.NgaySua DESC) mt
                   GROUP BY mm.Ma, mt.TenGoi ORDER BY SUM(d.Gio) DESC FOR JSON PATH, INCLUDE_NULL_VALUES),
        Viec = (SELECT TOP 30 Id = CAST(v.Id AS VARCHAR(36)), v.TenCongViec, da.MaDuAn, Gio = SUM(d.Gio), v.TrangThaiId,
                       Xong = CAST(CASE WHEN EXISTS (SELECT 1 FROM #x WHERE #x.Id = v.Id) THEN 1 ELSE 0 END AS BIT),
                       NoiDung = (SELECT STRING_AGG(z.NoiDung, N' · ') FROM (SELECT DISTINCT TOP 5 d2.NoiDung FROM #d d2 WHERE d2.CongViecId = v.Id AND d2.NoiDung <> N'' AND d2.NoiDung <> v.TenCongViec) z)
                FROM #d d JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = d.CongViecId LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId
                GROUP BY v.Id, v.TenCongViec, da.MaDuAn, v.TrangThaiId ORDER BY SUM(d.Gio) DESC FOR JSON PATH, INCLUDE_NULL_VALUES),
        XongKhacGio = (SELECT Id = CAST(x.Id AS VARCHAR(36)), Ten = x.Ten, da.MaDuAn, x.NgayHT FROM #x x LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = x.DuAnId
                       WHERE NOT EXISTS (SELECT 1 FROM #d WHERE #d.CongViecId = x.Id) FOR JSON PATH, INCLUDE_NULL_VALUES),
        NguyCo = (SELECT Id = CAST(v.Id AS VARCHAR(36)), v.Ten, da.MaDuAn, v.DenNgay, v.NguyCo, v.GioDuKien, v.GioDaKhai,
                         PhanLam = ROUND(v.PhanLam * 100, 0), PhanTg = ROUND(v.PhanTg * 100, 0), v.NgayLamCon, v.LanGhiCuoi
                  FROM #v v LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId WHERE v.NguyCo IS NOT NULL ORDER BY v.DenNgay FOR JSON PATH, INCLUDE_NULL_VALUES),
        QuaHan = (SELECT TOP 20 Id = CAST(v.Id AS VARCHAR(36)), v.Ten, da.MaDuAn, v.DenNgay FROM #v v LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId
                  WHERE v.DenNgay < @HomNay ORDER BY v.DenNgay FOR JSON PATH, INCLUDE_NULL_VALUES),
        DaGui = (SELECT g.NgayGui, NguoiNhan = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(q.HoLot, N'') + N' ' + ISNULL(q.Ten, N''))), N''), q.UserName), g.NoiDung FROM dbo.QCV_TOMTAT_TUAN g LEFT JOIN dbo.TAIKHOAN q ON q.Id = g.NguoiNhanId
                 WHERE g.UserId = @nId AND g.Tuan = @DauTuan ORDER BY g.Id DESC FOR JSON PATH, INCLUDE_NULL_VALUES)
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
    SELECT @kq;
END
GO
