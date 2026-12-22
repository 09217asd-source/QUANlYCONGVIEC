/* =====================================================================================
   14/12/2026 — Đề xuất QLCV P0-A phần 2: «DỌN VIỆC TỒN» (việc không động > N ngày, mặc định 60)
   Tệp: DOCUMENTS/CongViec/qcv_donviec_ton_14-12.sql — idempotent (CREATE OR ALTER / IF NOT EXISTS)
   Chủ dự án 14/12: ai dọn việc của người khác = CHỨC NĂNG SYS_MENU MỚI «Công việc · Dọn việc tồn» (admin bật / tắt),
     cấp sẵn Điều hành (CEO) · Ban Giám đốc · Trưởng phòng · Nhóm Quản lý công việc phòng · Nhóm Dự án – Điều phối · Quản trị / Admin.
   · Phạm vi (khi có chức năng): CEO đơn vị / quyền toàn công ty (như sp_QCV_ConLai) → mọi việc; còn lại → việc của cấp dưới
     (chuỗi NguoiQuanLyId tới 6 cấp) + việc trong dự án mình chủ trì (fn_DUAN_LaChuTri). Không có chức năng → chỉ việc của chính mình.
   · Thao tác (không đổi KPI, theo P0-D PA1):
       - 'xoa'  : xoá mềm việc CHƯA CÓ GIỜ khai, không có việc con, không đang chờ duyệt (4); lý do bắt buộc; ghi nhật ký theo lô.
       - 'nhac' : việc ĐÃ CÓ GIỜ → chuông cho người thực hiện «Trình duyệt hoặc báo hoàn thành» (sp_HT_Nhac_Gui, chống trùng 40 ngày).
       - 'phuchoi' : phục hồi một lô xoá (chỉ việc lô đó đã xoá, chưa bị sửa lại) — người làm lô hoặc người có chức năng toàn công ty.
       - 'ds' danh sách · 'lo' các lô gần đây.
   Đã chạy: DEV + PROD 14/12/2026 (chủ dự án «Chạy PROD»; md5 OBJECT_DEFINITION khớp — chú thích nằm trong tệp, sửa thì chạy lại cả hai bên)
   PHỤC HỒI: dùng lệnh 'phuchoi' theo lô; gỡ hẳn: DROP PROCEDURE dbo.sp_QCV_DonViec; DROP TABLE dbo.QCV_DONVIEC_LS;
             DELETE dbo.PHANQUYEN WHERE ControllerName = 'quanlycongviec_donvieccontroller';
             DELETE dbo.SYS_MENU WHERE ControllerName = 'quanlycongviec_donvieccontroller';
   ===================================================================================== */
IF OBJECT_ID('dbo.QCV_DONVIEC_LS') IS NULL
CREATE TABLE dbo.QCV_DONVIEC_LS (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_QCV_DONVIEC_LS PRIMARY KEY DEFAULT NEWID(),
    LoId UNIQUEIDENTIFIER NOT NULL,
    CongViecId UNIQUEIDENTIFIER NOT NULL,
    Lenh VARCHAR(10) NOT NULL,              -- XOA | NHAC
    LyDo NVARCHAR(500) NULL,
    TenCongViec NVARCHAR(500) NULL,
    Nguoi VARCHAR(256) NOT NULL,
    Ngay DATETIME NOT NULL DEFAULT GETDATE(),
    PhucHoi BIT NOT NULL DEFAULT 0,
    NguoiPhucHoi VARCHAR(256) NULL,
    NgayPhucHoi DATETIME NULL
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_QCV_DONVIEC_LS_Lo')
    CREATE INDEX IX_QCV_DONVIEC_LS_Lo ON dbo.QCV_DONVIEC_LS (LoId) INCLUDE (CongViecId, Lenh, PhucHoi);
GO
CREATE OR ALTER PROCEDURE dbo.sp_QCV_DonViec
    @iUserName VARCHAR(256), @iLenh VARCHAR(20) = 'ds', @iQuyen BIT = 0, @iDuLieu NVARCHAR(MAX) = NULL
AS
BEGIN
    /* 14/12/2026 «Dọn việc tồn» — xem đầu tệp qcv_donviec_ton_14-12.sql. @iQuyen = BE đã kiểm chức năng quanlycongviec_donvieccontroller (Cập nhật). */
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @u VARCHAR(256) = LTRIM(RTRIM(ISNULL(@iUserName, '')));
    DECLARE @j NVARCHAR(MAX) = CASE WHEN ISJSON(@iDuLieu) = 1 THEN @iDuLieu ELSE N'{}' END;
    DECLARE @TkMe UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    IF @TkMe IS NULL THROW 51901, N'Không xác định được tài khoản.', 1;
    IF @iLenh NOT IN ('ds', 'xoa', 'nhac', 'lo', 'phuchoi') THROW 51902, N'Lệnh không hợp lệ.', 1;

    DECLARE @SoNgay INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.SoNgay')), 60);
    IF @SoNgay < 30 SET @SoNgay = 30;
    DECLARE @Moc DATETIME = DATEADD(DAY, -@SoNgay, CAST(GETDATE() AS DATE));

    /* ---------- phạm vi ---------- */
    DECLARE @ToanCty BIT = CASE WHEN @iQuyen = 1 AND (dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0
                                     OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1) THEN 1 ELSE 0 END;
    CREATE TABLE #pv (Id UNIQUEIDENTIFIER PRIMARY KEY);       -- người (TAIKHOAN.Id) trong phạm vi
    CREATE TABLE #da (Id UNIQUEIDENTIFIER PRIMARY KEY);       -- dự án mình chủ trì
    IF @ToanCty = 0
    BEGIN
        INSERT #pv VALUES (@TkMe);
        IF @iQuyen = 1
        BEGIN
            ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkMe AND ISNULL(a.IsDeleted, 0) = 0
                          UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
            INSERT #pv SELECT DISTINCT Id FROM cap WHERE Id <> @TkMe OPTION (MAXRECURSION 10);
            INSERT #da SELECT d.Id FROM dbo.DUAN_QUANLYDUAN d WHERE d.NguoiChuTriId = @TkMe AND ISNULL(d.IsDeleted, 0) = 0;
        END
    END

    /* ---------- việc tồn trong phạm vi ---------- */
    CREATE TABLE #v (Id UNIQUEIDENTIFIER PRIMARY KEY, Ten NVARCHAR(MAX), DuAnId UNIQUEIDENTIFIER, NguoiId UNIQUEIDENTIFIER, TrangThaiId INT,
                     LanCuoi DATETIME, DuKienDenNgay DATE, GioKhai FLOAT, CoCon BIT);
    IF @iLenh IN ('ds', 'xoa', 'nhac')
    BEGIN
        INSERT #v (Id, Ten, DuAnId, NguoiId, TrangThaiId, LanCuoi, DuKienDenNgay, GioKhai, CoCon)
        SELECT v.Id, v.TenCongViec, v.DuAnId, v.NguoiThucHienId, ISNULL(v.TrangThaiId, 0),
               CASE WHEN ISNULL(v.NgaySua, v.NgayTao) > v.NgayTao THEN v.NgaySua ELSE v.NgayTao END, CAST(v.DuKienDenNgay AS DATE), 0, 0
        FROM dbo.DUAN_QUANLYCONGVIEC v
        WHERE ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) <> 6
          AND (CASE WHEN ISNULL(v.NgaySua, v.NgayTao) > v.NgayTao THEN v.NgaySua ELSE v.NgayTao END) < @Moc
          AND (@ToanCty = 1 OR EXISTS (SELECT 1 FROM #pv p WHERE p.Id = v.NguoiThucHienId) OR EXISTS (SELECT 1 FROM #da d WHERE d.Id = v.DuAnId));
        -- lần ghi giờ cuối cũng là «động»
        ;WITH g AS (SELECT c.CongViecId, SUM(CAST(ISNULL(c.SoGioCong, 0) AS FLOAT)) Gio, MAX(ISNULL(c.NgaySua, c.NgayTao)) Cuoi
                    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c JOIN #v ON #v.Id = c.CongViecId WHERE ISNULL(c.IsDeleted, 0) = 0 GROUP BY c.CongViecId)
        UPDATE v SET GioKhai = g.Gio, LanCuoi = CASE WHEN g.Cuoi > v.LanCuoi THEN g.Cuoi ELSE v.LanCuoi END FROM #v v JOIN g ON g.CongViecId = v.Id;
        DELETE #v WHERE LanCuoi >= @Moc;
        UPDATE v SET CoCon = 1 FROM #v v WHERE EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = v.Id AND ISNULL(x.IsDeleted, 0) = 0);
    END

    IF @iLenh = 'ds'
    BEGIN
        SELECT TOP 1000 CAST(v.Id AS VARCHAR(36)) AS Id, v.Ten AS TenCongViec, ISNULL(d.MaDuAn, d.TenDuAn) AS DuAn,
               ISNULL(NULLIF(t.Ten, ''), t.UserName) AS NguoiThucHien, v.TrangThaiId, s.TenGoi AS TrangThai,
               CONVERT(VARCHAR(10), v.LanCuoi, 23) AS LanCuoi, DATEDIFF(DAY, v.LanCuoi, GETDATE()) AS SoNgay,
               CONVERT(VARCHAR(10), v.DuKienDenNgay, 23) AS Han, ROUND(v.GioKhai, 2) AS GioKhai,
               CAST(CASE WHEN v.GioKhai = 0 AND v.CoCon = 0 AND v.TrangThaiId <> 4 THEN 1 ELSE 0 END AS BIT) AS CoXoa,
               CAST(CASE WHEN v.GioKhai > 0 THEN 1 ELSE 0 END AS BIT) AS CoNhac
        FROM #v v
        LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = v.DuAnId
        LEFT JOIN dbo.TAIKHOAN t ON t.Id = v.NguoiId
        LEFT JOIN dbo.SYS_TRANGTHAICONGVIEC s ON s.Id = v.TrangThaiId
        ORDER BY v.LanCuoi;
        SELECT COUNT(*) AS Tong, SUM(CASE WHEN GioKhai = 0 AND CoCon = 0 AND TrangThaiId <> 4 THEN 1 ELSE 0 END) AS XoaDuoc,
               SUM(CASE WHEN GioKhai > 0 THEN 1 ELSE 0 END) AS CoGio, @SoNgay AS SoNgay,
               CASE WHEN @ToanCty = 1 THEN 'TOANCTY' WHEN @iQuyen = 1 THEN 'PHAMVI' ELSE 'CANHAN' END AS PhamVi
        FROM #v;
        RETURN;
    END

    IF @iLenh IN ('xoa', 'nhac')
    BEGIN
        DECLARE @ids TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @ids SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@j, '$.Ids') WHERE TRY_CONVERT(UNIQUEIDENTIFIER, value) IS NOT NULL;
        IF NOT EXISTS (SELECT 1 FROM @ids) THROW 51903, N'Chưa chọn việc nào.', 1;
        IF (SELECT COUNT(*) FROM @ids) > 500 THROW 51904, N'Mỗi lần tối đa 500 việc.', 1;
        DECLARE @LyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N'');
        DECLARE @Lo UNIQUEIDENTIFIER = NEWID(), @Bay DATETIME = GETDATE();

        IF @iLenh = 'xoa'
        BEGIN
            IF @LyDo IS NULL THROW 51905, N'Nhập lý do dọn việc.', 1;
            DECLARE @x TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, Ten NVARCHAR(500));
            INSERT @x SELECT v.Id, LEFT(v.Ten, 500) FROM #v v JOIN @ids i ON i.Id = v.Id WHERE v.GioKhai = 0 AND v.CoCon = 0 AND v.TrangThaiId <> 4;
            BEGIN TRAN;
                UPDATE c SET IsDeleted = 1, NgayXoa = @Bay, NguoiXoa = @u
                FROM dbo.DUAN_QUANLYCONGVIEC c JOIN @x x ON x.Id = c.Id WHERE ISNULL(c.IsDeleted, 0) = 0;
                INSERT dbo.QCV_DONVIEC_LS (LoId, CongViecId, Lenh, LyDo, TenCongViec, Nguoi, Ngay)
                SELECT @Lo, Id, 'XOA', @LyDo, Ten, @u, @Bay FROM @x;
            COMMIT;
            SELECT CAST(@Lo AS VARCHAR(36)) AS LoId, (SELECT COUNT(*) FROM @x) AS SoViec, (SELECT COUNT(*) FROM @ids) - (SELECT COUNT(*) FROM @x) AS BoQua;
            RETURN;
        END

        /* nhac */
        CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(3000), Url NVARCHAR(1000), MucDo VARCHAR(10), Khoa NVARCHAR(200));
        INSERT #NhacGui (UserId, TieuDe, Nd, Url, MucDo, Khoa)
        SELECT v.NguoiId, N'Việc lâu không cập nhật: ' + LEFT(v.Ten, 200),
               N'Việc «' + LEFT(v.Ten, 300) + N'» đã khai ' + CAST(ROUND(v.GioKhai, 2) AS NVARCHAR(20)) + N' giờ, không cập nhật '
                 + CAST(DATEDIFF(DAY, v.LanCuoi, @Bay) AS NVARCHAR(10)) + N' ngày. Nếu đã xong, hãy Trình duyệt / báo hoàn thành để giờ được tính.'
                 + ISNULL(N' Ghi chú: ' + @LyDo, N''),
               N'/XuLyCongViec/XuLy', 'warn', N'donviec|' + CAST(v.Id AS VARCHAR(36))
        FROM #v v JOIN @ids i ON i.Id = v.Id WHERE v.GioKhai > 0 AND v.NguoiId IS NOT NULL;
        DECLARE @kq TABLE (SoChuong INT);
        INSERT @kq EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'qcv-donviec';
        INSERT dbo.QCV_DONVIEC_LS (LoId, CongViecId, Lenh, LyDo, TenCongViec, Nguoi, Ngay)
        SELECT @Lo, v.Id, 'NHAC', @LyDo, LEFT(v.Ten, 500), @u, @Bay FROM #v v JOIN @ids i ON i.Id = v.Id WHERE v.GioKhai > 0 AND v.NguoiId IS NOT NULL;
        SELECT CAST(@Lo AS VARCHAR(36)) AS LoId, (SELECT COUNT(*) FROM #NhacGui) AS SoViec, ISNULL((SELECT TOP 1 SoChuong FROM @kq), 0) AS SoChuong;
        RETURN;
    END

    IF @iLenh = 'lo'
    BEGIN
        SELECT TOP 30 CAST(l.LoId AS VARCHAR(36)) AS LoId, MIN(l.Lenh) AS Lenh, MIN(l.Nguoi) AS Nguoi, CONVERT(VARCHAR(16), MIN(l.Ngay), 120) AS Ngay,
               MIN(l.LyDo) AS LyDo, COUNT(*) AS SoViec, SUM(CASE WHEN l.PhucHoi = 1 THEN 1 ELSE 0 END) AS DaPhucHoi
        FROM dbo.QCV_DONVIEC_LS l
        WHERE l.Nguoi = @u OR @ToanCty = 1
        GROUP BY l.LoId ORDER BY MIN(l.Ngay) DESC;
        RETURN;
    END

    /* phuchoi */
    DECLARE @LoPh UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.LoId'));
    IF @LoPh IS NULL THROW 51906, N'Thiếu lô cần phục hồi.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.QCV_DONVIEC_LS WHERE LoId = @LoPh AND Lenh = 'XOA' AND (Nguoi = @u OR @ToanCty = 1))
        THROW 51907, N'Không có lô xoá này hoặc bạn không được phục hồi.', 1;
    BEGIN TRAN;
        UPDATE c SET IsDeleted = 0, NgayXoa = NULL, NguoiXoa = NULL
        FROM dbo.DUAN_QUANLYCONGVIEC c JOIN dbo.QCV_DONVIEC_LS l ON l.CongViecId = c.Id AND l.LoId = @LoPh AND l.Lenh = 'XOA' AND l.PhucHoi = 0
        WHERE c.IsDeleted = 1 AND c.NguoiXoa = l.Nguoi AND c.NgayXoa = l.Ngay;   -- chỉ việc lô này đã xoá, chưa bị xoá / sửa lại bởi thao tác khác
        DECLARE @n INT = @@ROWCOUNT;
        UPDATE dbo.QCV_DONVIEC_LS SET PhucHoi = 1, NguoiPhucHoi = @u, NgayPhucHoi = GETDATE() WHERE LoId = @LoPh AND Lenh = 'XOA' AND PhucHoi = 0;
    COMMIT;
    SELECT @n AS SoViec;
END
GO

/* ---------- chức năng SYS_MENU (admin bật / tắt ở Phân quyền) ---------- */
SET XACT_ABORT ON;
BEGIN TRAN;
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'quanlycongviec_donvieccontroller')
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    SELECT 'quanlycongviec_donvieccontroller', 'quanlycongviec', 'donviec', N'Công việc · Dọn việc tồn (việc cấp dưới / dự án chủ trì)', g.NhomQuyenId, 90, 1, 0, 1, 0, 0, 0, 1, 0
    FROM dbo.SYS_MENU g WHERE g.ControllerName = 'quanlycongvieccontroller';
INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), v.Id, 'quanlycongviec_donvieccontroller', 1, 0, 1, 0, 0, 0
FROM dbo.VAITRO v
WHERE ISNULL(v.IsDeleted, 0) = 0
  AND (v.Ma IN ('BAN_GIAM_DOC', 'TRUONG_PHONG', 'QUAN_LY_DU_AN', 'ADMIN', 'ADMIN_TOANQUYEN')
       OR v.TenGoi IN (N'Điều hành (CEO)', N'Trưởng phòng'))
  AND EXISTS (SELECT 1 FROM dbo.SYS_MENU m WHERE m.ControllerName = 'quanlycongviec_donvieccontroller')
  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.VaiTroId = v.Id AND x.ControllerName = 'quanlycongviec_donvieccontroller');
PRINT N'Cấp chức năng Dọn việc tồn: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));
COMMIT;
GO
