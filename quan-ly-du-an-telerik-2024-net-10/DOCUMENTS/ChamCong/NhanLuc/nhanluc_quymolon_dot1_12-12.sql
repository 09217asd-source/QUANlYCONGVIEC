/* =====================================================================================
   nhanluc_quymolon_dot1_12-12.sql — «Nhân lực dự án» cho dự án lớn (>1000 người) — ĐỢT 1 (12/12/2026)
   Chủ dự án duyệt 12/12 («Duyệt, làm Đợt 1») theo DOCUMENTS/ChamCong/DeXuat_ToChucLai_NhanLuc_ChamCong_QuyMoLon_12-12.md.
   ĐÃ CHẠY: DEV ✓ 12/12 (thử 1.204 người: tq 1,5 s · nl-ds 0,4–0,6 s/trang · hàng loạt 275 người 0,45 s · phục hồi ✓). PROD ✓ 12/12 (chủ dự án «Chạy PROD»; md5 sp_CL_NHANLUC DEV = PROD 8839A0AC).
   Bỏ người khỏi dự án (hl Kieu=bo) BE cần quyền Xoá (route nhanluc-xoa-bo).

   Thêm (KHÔNG sửa bảng EF / SP cũ):
     · CL_DUAN_TO           — tổ trong dự án (tên, tổ trưởng, thứ tự)
     · CL_DUAN_TO_NGUOI     — người (NHANSUCHINHLY.Id) thuộc tổ nào (mỗi người một tổ)
     · CL_NHANLUC_LS        — nhật ký thao tác hàng loạt theo LẦN (phục hồi theo lần)
     · dbo.sp_CL_NHANLUC    — cổng JSON (@iLenh, @iJson, @iNguoi):
         xem: tq · nl-ds · nl-ids · cv-ds · ns-tim · dan-xem · ls
         ghi: to-luu · to-xoa · hl · them · dan-luu · phuchoi
   Quyền: BE màn «Nhân lực dự án» (nhansuchinhlycontroller): xem = Xem, ghi = Thêm (như Phân bổ nhanh);
          SP thêm phạm vi dự án cho người chỉ quản lý theo phân công (fn_CL_PhamViChiPhanCong + fn_CL_SL_Quyen) — cùng cách sp_DUAN_PHANBO_CONGVIEC.
          «dan-luu» tạo hồ sơ qua sp_CL_DUAN_CuaToi 'dact-themnld' (cùng chống trùng + quyền & 2 như nút «Thêm người lao động» sẵn có).
   Giao việc hàng loạt: FE gọi Phân bổ nhanh «luu» sẵn có (sp_DUAN_PHANBO_CONGVIEC, có lịch sử riêng) — SP này không ghi việc.
   Idempotent: chạy lại được. Đã chạy: DEV 12/12 (chờ) · PROD: CHƯA (chỉ khi chủ dự án nói «chạy PROD»).
   Phục hồi: DROP PROCEDURE dbo.sp_CL_NHANLUC; bảng mới để nguyên (không ảnh hưởng màn khác) hoặc DROP 3 bảng nếu chưa dùng.
   ===================================================================================== */
IF OBJECT_ID('dbo.CL_DUAN_TO') IS NULL
BEGIN
    CREATE TABLE dbo.CL_DUAN_TO (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_CL_DUAN_TO PRIMARY KEY DEFAULT NEWID(),
        DuAnId UNIQUEIDENTIFIER NOT NULL,
        TenTo NVARCHAR(100) NOT NULL,
        ToTruongId UNIQUEIDENTIFIER NULL,          -- THONGTINNHANSU.Id
        ThuTu INT NOT NULL CONSTRAINT DF_CL_DUAN_TO_ThuTu DEFAULT 0,
        IsDeleted BIT NOT NULL CONSTRAINT DF_CL_DUAN_TO_Del DEFAULT 0,
        NgayTao DATETIME NOT NULL CONSTRAINT DF_CL_DUAN_TO_NgayTao DEFAULT GETDATE(),
        NguoiTao NVARCHAR(100) NULL,
        NgaySua DATETIME NULL,
        NguoiSua NVARCHAR(100) NULL
    );
    CREATE INDEX IX_CL_DUAN_TO_DuAn ON dbo.CL_DUAN_TO (DuAnId, IsDeleted);
END
GO
IF OBJECT_ID('dbo.CL_DUAN_TO_NGUOI') IS NULL
BEGIN
    CREATE TABLE dbo.CL_DUAN_TO_NGUOI (
        NhanSuChinhLyId UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_CL_DUAN_TO_NGUOI PRIMARY KEY,
        ToId UNIQUEIDENTIFIER NOT NULL,
        NgaySua DATETIME NOT NULL CONSTRAINT DF_CL_DUAN_TO_NGUOI_NgaySua DEFAULT GETDATE(),
        NguoiSua NVARCHAR(100) NULL
    );
    CREATE INDEX IX_CL_DUAN_TO_NGUOI_To ON dbo.CL_DUAN_TO_NGUOI (ToId);
END
GO
IF OBJECT_ID('dbo.CL_NHANLUC_LS') IS NULL
BEGIN
    CREATE TABLE dbo.CL_NHANLUC_LS (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_CL_NHANLUC_LS PRIMARY KEY,
        LanId UNIQUEIDENTIFIER NOT NULL,
        DuAnId UNIQUEIDENTIFIER NOT NULL,
        Kieu VARCHAR(10) NOT NULL,                 -- TO · HESO · NOI+ · NOI- · BO · THEM · TOXOA
        NclId UNIQUEIDENTIFIER NULL,               -- NHANSUCHINHLY.Id
        RowId UNIQUEIDENTIFIER NULL,               -- dòng NHANSUCHINHLY_NOILAMVIEC / CL_DUAN_TO
        Cu NVARCHAR(200) NULL,
        Moi NVARCHAR(200) NULL,
        MoTa NVARCHAR(300) NULL,
        Nguoi NVARCHAR(100) NULL,
        Ngay DATETIME NOT NULL CONSTRAINT DF_CL_NHANLUC_LS_Ngay DEFAULT GETDATE(),
        DaPhucHoi BIT NOT NULL CONSTRAINT DF_CL_NHANLUC_LS_PH DEFAULT 0
    );
    CREATE INDEX IX_CL_NHANLUC_LS_Lan ON dbo.CL_NHANLUC_LS (LanId);
    CREATE INDEX IX_CL_NHANLUC_LS_DuAn ON dbo.CL_NHANLUC_LS (DuAnId, Ngay);
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_CL_NHANLUC
    @iLenh  VARCHAR(20),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    /* 12/12/2026 — Nhân lực dự án quy mô lớn (Đợt 1). Xem đầu tệp nhanluc_quymolon_dot1_12-12.sql */
    SET NOCOUNT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}'), @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @u NVARCHAR(100) = NULLIF(LTRIM(RTRIM(ISNULL(@iNguoi, N''))), N'');
    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
    IF @u IS NULL THROW 52001, N'Vui lòng đăng nhập.', 1;
    IF @DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId) THROW 52002, N'Chọn dự án.', 1;
    DECLARE @Ghi BIT = CASE WHEN @iLenh IN ('to-luu', 'to-xoa', 'hl', 'them', 'dan-luu', 'phuchoi') THEN 1 ELSE 0 END;
    IF dbo.fn_CL_PhamViChiPhanCong(@u) = 1
       AND ISNULL((SELECT x.Quyen FROM dbo.fn_CL_SL_Quyen(@u, @DuAnId) x), 0) & CASE WHEN @Ghi = 1 THEN 2 ELSE 1 END = 0
        THROW 52003, N'Bạn chưa được phân công quản lý chấm công dự án này.', 1;
    DECLARE @u50 VARCHAR(50) = LEFT(@u, 50);

    /* ---------- tập người của dự án (mỗi hồ sơ một dòng NHANSUCHINHLY mới nhất) + cờ để lọc / đếm ---------- */
    IF @iLenh IN ('tq', 'nl-ds', 'nl-ids', 'hl')
    BEGIN
        CREATE TABLE #b (NclId UNIQUEIDENTIFIER PRIMARY KEY, NhanSuId UNIQUEIDENTIFIER, Ma NVARCHAR(200), HoTen NVARCHAR(400), CCCD NVARCHAR(100), SDT NVARCHAR(100),
                         ToId UNIQUEIDENTIFIER NULL, SoViec INT, SoNoi INT, ThieuCC BIT, ThieuSD BIT, NgayTao DATETIME, HeSoOT FLOAT, HeSoCN FLOAT, Khoa NVARCHAR(600));
        INSERT #b
        SELECT n.Id, n.NhanSuId, t.MaNhanSu, t.HoTen, t.CCCD, t.SoDienThoai, tn.ToId,
               (SELECT COUNT(DISTINCT v.CongViecId) FROM dbo.NHANSUCHINHLY_CONGVIEC v WHERE v.NhanSuChinhLyId = n.Id AND v.IsDeleted = 0 AND v.CongViecId IS NOT NULL),
               (SELECT COUNT(*) FROM dbo.NHANSUCHINHLY_NOILAMVIEC l WHERE l.NhanSuChinhLyId = n.Id AND l.IsDeleted = 0),
               CASE WHEN LEN(dbo.fn_CL_NS_ChuanSo(t.CCCD, 'CCCD')) IN (9, 12) THEN 0 ELSE 1 END,
               CASE WHEN LEN(dbo.fn_CL_NS_ChuanSo(t.SoDienThoai, 'SDT')) BETWEEN 10 AND 11 THEN 0 ELSE 1 END,
               n.NgayTao, n.HeSoOT, n.HeSoCN,
               ISNULL(t.MaNhanSu, N'') + N' ' + ISNULL(t.HoTen, N'') + N' ' + ISNULL(dbo.fn_CL_NS_ChuanSo(t.CCCD, 'CCCD'), '') + N' ' + ISNULL(dbo.fn_CL_NS_ChuanSo(t.SoDienThoai, 'SDT'), '')
        FROM (SELECT x.*, ROW_NUMBER() OVER (PARTITION BY x.NhanSuId ORDER BY x.NgayTao DESC) rn FROM dbo.NHANSUCHINHLY x
              WHERE x.DuAnId = @DuAnId AND x.IsDeleted = 0 AND x.NhanSuId IS NOT NULL) n
        JOIN dbo.THONGTINNHANSU t ON t.Id = n.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0
        LEFT JOIN dbo.CL_DUAN_TO_NGUOI tn ON tn.NhanSuChinhLyId = n.Id
              AND EXISTS (SELECT 1 FROM dbo.CL_DUAN_TO o WHERE o.Id = tn.ToId AND o.IsDeleted = 0 AND o.DuAnId = @DuAnId)
        WHERE n.rn = 1;

        /* bộ lọc dùng chung nl-ds / nl-ids / hl (TatCa = 1) */
        -- hl: bộ lọc nằm trong BoLoc (vì ToId của hl là tổ đích)
        DECLARE @jf NVARCHAR(MAX) = CASE WHEN @iLenh = 'hl' THEN ISNULL(JSON_QUERY(@j, '$.BoLoc'), N'{}') ELSE @j END;
        DECLARE @fTo NVARCHAR(50) = NULLIF(JSON_VALUE(@jf, '$.ToId'), N''), @fLoc VARCHAR(20) = NULLIF(JSON_VALUE(@jf, '$.Loc'), ''),
                @fTim NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@jf, '$.Tim'))), N'');
        DECLARE @fTim2 NVARCHAR(200) = CASE WHEN @fTim IS NOT NULL AND @fTim NOT LIKE N'%[^0-9 .+-]%' THEN dbo.fn_CL_NS_ChuanSo(@fTim, 'SDT') END;
        CREATE TABLE #f (NclId UNIQUEIDENTIFIER PRIMARY KEY);
        IF @iLenh <> 'tq'
            INSERT #f SELECT b.NclId FROM #b b
            WHERE (@fTo IS NULL OR (@fTo = 'chua' AND b.ToId IS NULL) OR b.ToId = TRY_CONVERT(UNIQUEIDENTIFIER, @fTo))
              AND (@fLoc IS NULL
                   OR (@fLoc = 'thieu' AND (b.ThieuCC = 1 OR b.ThieuSD = 1))
                   OR (@fLoc = 'chuaviec' AND b.SoViec = 0)
                   OR (@fLoc = 'chuanoi' AND b.SoNoi = 0)
                   OR (@fLoc = 'moi' AND b.NgayTao >= DATEADD(DAY, -7, @HomNay)))
              AND (@fTim IS NULL OR b.Khoa LIKE N'%' + @fTim + N'%' COLLATE Latin1_General_CI_AI
                   OR (@fTim2 IS NOT NULL AND LEN(@fTim2) >= 3 AND b.Khoa LIKE N'%' + @fTim2 + N'%'));
    END

    /* ---------- TỔNG QUAN: số người + theo tổ + ngoại lệ + tổ ---------- */
    IF @iLenh = 'tq'
    BEGIN
        SELECT (SELECT d.MaDuAn, d.TenDuAn,
                       (SELECT COUNT(*) FROM #b) AS Tong,
                       (SELECT COUNT(*) FROM #b WHERE ToId IS NULL) AS ChuaTo,
                       (SELECT COUNT(*) FROM #b WHERE ThieuCC = 1 OR ThieuSD = 1) AS Thieu,
                       (SELECT COUNT(*) FROM #b WHERE SoViec = 0) AS ChuaViec,
                       (SELECT COUNT(*) FROM #b WHERE SoNoi = 0) AS ChuaNoi,
                       (SELECT COUNT(*) FROM #b WHERE NgayTao >= DATEADD(DAY, -7, @HomNay)) AS Moi,
                       -- ở Phân công dự án (HR_NHANSU_DUAN) đang hiệu lực mà chưa vào nhân lực chấm công
                       (SELECT COUNT(DISTINCT h.NhanSuId) FROM dbo.HR_NHANSU_DUAN h JOIN dbo.THONGTINNHANSU t ON t.Id = h.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0
                        WHERE h.DuAnId = @DuAnId AND ISNULL(h.IsDeleted, 0) = 0 AND ISNULL(h.TuNgay, '19000101') <= @HomNay AND ISNULL(h.DenNgay, '99991231') >= @HomNay
                          AND NOT EXISTS (SELECT 1 FROM #b b WHERE b.NhanSuId = h.NhanSuId)) AS ChuaVaoNhanLuc,
                       JSON_QUERY(ISNULL((SELECT CAST(o.Id AS VARCHAR(36)) AS Id, o.TenTo, o.ThuTu, CAST(o.ToTruongId AS VARCHAR(36)) AS ToTruongId, tt.HoTen AS ToTruong,
                                                 (SELECT COUNT(*) FROM #b b WHERE b.ToId = o.Id) AS SoNguoi,
                                                 (SELECT COUNT(*) FROM #b b WHERE b.ToId = o.Id AND (b.ThieuCC = 1 OR b.ThieuSD = 1 OR b.SoViec = 0 OR b.SoNoi = 0)) AS SoVanDe
                                          FROM dbo.CL_DUAN_TO o LEFT JOIN dbo.THONGTINNHANSU tt ON tt.Id = o.ToTruongId
                                          WHERE o.DuAnId = @DuAnId AND o.IsDeleted = 0 ORDER BY o.ThuTu, o.TenTo FOR JSON PATH), N'[]')) AS DsTo,
                       JSON_QUERY(ISNULL((SELECT CAST(l.Id AS VARCHAR(36)) AS Id, l.TenGoi FROM dbo.DM_NOILAMVIECCHINHLY l WHERE l.IsDeleted = 0
                                          AND EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n JOIN dbo.NHANSUCHINHLY_NOILAMVIEC v ON v.NhanSuChinhLyId = n.Id AND v.IsDeleted = 0
                                                      WHERE n.DuAnId = @DuAnId AND n.IsDeleted = 0 AND v.NoiLamViecId = l.Id)
                                          ORDER BY l.TenGoi FOR JSON PATH), N'[]')) AS NoiDuAn,
                       ISNULL((SELECT x.Quyen FROM dbo.fn_CL_SL_Quyen(@u, @DuAnId) x), 0) AS QuyenSL,
                       (SELECT COUNT(DISTINCT LanId) FROM dbo.CL_NHANLUC_LS WHERE DuAnId = @DuAnId AND DaPhucHoi = 0) AS SoLan
                FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- DANH SÁCH phân trang máy chủ ---------- */
    IF @iLenh = 'nl-ds'
    BEGIN
        DECLARE @Trang INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.Trang')), 1), @Co INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.CoTrang')), 50),
                @Sap VARCHAR(10) = ISNULL(NULLIF(JSON_VALUE(@j, '$.Sap'), ''), 'to');
        IF @Trang < 1 SET @Trang = 1; IF @Co NOT BETWEEN 10 AND 500 SET @Co = 50;
        DECLARE @TongL INT = (SELECT COUNT(*) FROM #f);
        IF (@Trang - 1) * @Co >= @TongL AND @TongL > 0 SET @Trang = (@TongL - 1) / @Co + 1;
        ;WITH p AS (
            SELECT b.*, o.TenTo, o.ThuTu
            FROM #f f JOIN #b b ON b.NclId = f.NclId LEFT JOIN dbo.CL_DUAN_TO o ON o.Id = b.ToId
            ORDER BY CASE WHEN @Sap = 'to' THEN CASE WHEN b.ToId IS NULL THEN 1 ELSE 0 END END, CASE WHEN @Sap = 'to' THEN o.ThuTu END, CASE WHEN @Sap = 'to' THEN o.TenTo END,
                     CASE WHEN @Sap = 'moi' THEN b.NgayTao END DESC, CASE WHEN @Sap = 'ma' THEN b.Ma END, b.HoTen, b.NclId
            OFFSET (@Trang - 1) * @Co ROWS FETCH NEXT @Co ROWS ONLY)
        SELECT (SELECT @TongL AS Tong, @Trang AS Trang, @Co AS CoTrang,
                       JSON_QUERY(ISNULL((
                SELECT CAST(p.NclId AS VARCHAR(36)) AS NclId, CAST(p.NhanSuId AS VARCHAR(36)) AS NhanSuId, p.Ma, p.HoTen, p.CCCD, p.SDT, p.ThieuCC, p.ThieuSD,
                       CAST(p.ToId AS VARCHAR(36)) AS ToId, p.TenTo, p.SoViec, p.SoNoi, p.HeSoOT, p.HeSoCN, CONVERT(VARCHAR(10), p.NgayTao, 23) AS NgayVao,
                       (SELECT STRING_AGG(c.TenGoi, N' · ') FROM (SELECT DISTINCT v.CongViecId FROM dbo.NHANSUCHINHLY_CONGVIEC v
                                                                 WHERE v.NhanSuChinhLyId = p.NclId AND v.IsDeleted = 0 AND v.CongViecId IS NOT NULL) z
                        JOIN dbo.DM_CONGVIEC c ON c.Id = z.CongViecId) AS Viec,
                       (SELECT STRING_AGG(l.TenGoi, N' · ') FROM dbo.NHANSUCHINHLY_NOILAMVIEC v JOIN dbo.DM_NOILAMVIECCHINHLY l ON l.Id = v.NoiLamViecId
                        WHERE v.NhanSuChinhLyId = p.NclId AND v.IsDeleted = 0) AS Noi,
                       (SELECT MIN(CAST(c.NgayChamCong AS DATE)) FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = @DuAnId AND c.NhanSuId = p.NhanSuId AND c.IsDeleted = 0) AS CongDau,
                       (SELECT MAX(CAST(c.NgayChamCong AS DATE)) FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = @DuAnId AND c.NhanSuId = p.NhanSuId AND c.IsDeleted = 0) AS CongCuoi
                FROM p FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS Dong
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- id mọi người theo bộ lọc (chọn cả kết quả lọc để giao việc hàng loạt) ---------- */
    IF @iLenh = 'nl-ids'
    BEGIN
        SELECT (SELECT (SELECT COUNT(*) FROM #f) AS Tong,
                       JSON_QUERY(ISNULL((SELECT TOP 5000 CAST(b.NclId AS VARCHAR(36)) AS NclId, CAST(b.NhanSuId AS VARCHAR(36)) AS NhanSuId
                                          FROM #f f JOIN #b b ON b.NclId = f.NclId FOR JSON PATH), N'[]')) AS Ds
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- danh mục công việc (giao việc hàng loạt qua Phân bổ nhanh «luu»): việc dự án đang dùng lên đầu + mức công hay dùng ---------- */
    IF @iLenh = 'cv-ds'
    BEGIN
        SELECT ISNULL((
            SELECT CAST(c.Id AS VARCHAR(36)) AS Id, c.Ma, c.TenGoi, c.MucCongMin, x.MucDuAn, ISNULL(x.SoNguoi, 0) AS SoNguoi
            FROM dbo.DM_CONGVIEC c
            OUTER APPLY (SELECT COUNT(DISTINCT n.Id) AS SoNguoi,
                                (SELECT TOP 1 v2.MucCong FROM dbo.NHANSUCHINHLY n2 JOIN dbo.NHANSUCHINHLY_CONGVIEC v2 ON v2.NhanSuChinhLyId = n2.Id AND v2.IsDeleted = 0
                                 WHERE n2.DuAnId = @DuAnId AND n2.IsDeleted = 0 AND v2.CongViecId = c.Id AND v2.MucCong IS NOT NULL GROUP BY v2.MucCong ORDER BY COUNT(*) DESC, v2.MucCong DESC) AS MucDuAn
                         FROM dbo.NHANSUCHINHLY n JOIN dbo.NHANSUCHINHLY_CONGVIEC v ON v.NhanSuChinhLyId = n.Id AND v.IsDeleted = 0
                         WHERE n.DuAnId = @DuAnId AND n.IsDeleted = 0 AND v.CongViecId = c.Id) x
            WHERE c.IsDeleted = 0
            ORDER BY CASE WHEN ISNULL(x.SoNguoi, 0) > 0 THEN 0 ELSE 1 END, ISNULL(x.SoNguoi, 0) DESC, c.TenGoi FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END

    /* ---------- tìm hồ sơ công ty chưa ở dự án (thêm từ công ty) ---------- */
    IF @iLenh = 'ns-tim'
    BEGIN
        DECLARE @Tim NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Tim'))), N'');
        IF @Tim IS NULL OR LEN(@Tim) < 2 BEGIN SELECT N'[]' AS Json; RETURN; END
        DECLARE @TimSo NVARCHAR(200) = CASE WHEN @Tim NOT LIKE N'%[^0-9 .+-]%' THEN dbo.fn_CL_NS_ChuanSo(@Tim, 'SDT') END;
        SELECT ISNULL((
            SELECT TOP 30 CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.MaNhanSu AS Ma, t.HoTen, t.CCCD, t.SoDienThoai AS SDT, pb.TenGoi AS PhongBan,
                   (SELECT TOP 1 d.MaDuAn FROM dbo.NHANSUCHINHLY n JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = n.DuAnId
                    WHERE n.NhanSuId = t.Id AND n.IsDeleted = 0 ORDER BY n.NgayTao DESC) AS DuAnGanNhat
            FROM dbo.THONGTINNHANSU t LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
            WHERE ISNULL(t.IsDeleted, 0) = 0
              AND NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = t.Id AND n.IsDeleted = 0)
              AND (t.HoTen LIKE N'%' + @Tim + N'%' COLLATE Latin1_General_CI_AI OR t.MaNhanSu LIKE N'%' + @Tim + N'%' COLLATE Latin1_General_CI_AI
                   OR (@TimSo IS NOT NULL AND LEN(@TimSo) >= 3 AND (dbo.fn_CL_NS_ChuanSo(t.CCCD, 'CCCD') LIKE '%' + @TimSo + '%' OR dbo.fn_CL_NS_ChuanSo(t.SoDienThoai, 'SDT') LIKE '%' + @TimSo + '%')))
            ORDER BY t.HoTen FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END

    /* ---------- TỔ: thêm / đổi tên / tổ trưởng / thứ tự ---------- */
    IF @iLenh = 'to-luu'
    BEGIN
        DECLARE @ToIdL UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')),
                @TenL NVARCHAR(100) = NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(@j, '$.TenTo'), 100))), N''),
                @TtL UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.ToTruongId')),
                @TtuL INT = TRY_CONVERT(INT, JSON_VALUE(@j, '$.ThuTu'));
        IF @TenL IS NULL THROW 52010, N'Nhập tên tổ.', 1;
        IF EXISTS (SELECT 1 FROM dbo.CL_DUAN_TO WHERE DuAnId = @DuAnId AND IsDeleted = 0 AND TenTo = @TenL COLLATE Latin1_General_CI_AI AND Id <> ISNULL(@ToIdL, '00000000-0000-0000-0000-000000000000'))
            THROW 52011, N'Dự án đã có tổ cùng tên.', 1;
        IF @TtL IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = @TtL AND IsDeleted = 0)
            THROW 52012, N'Tổ trưởng phải là người trong nhân lực dự án.', 1;
        IF @ToIdL IS NULL
        BEGIN
            SET @ToIdL = NEWID();
            INSERT dbo.CL_DUAN_TO (Id, DuAnId, TenTo, ToTruongId, ThuTu, NguoiTao, NgaySua, NguoiSua)
            VALUES (@ToIdL, @DuAnId, @TenL, @TtL, ISNULL(@TtuL, ISNULL((SELECT MAX(ThuTu) FROM dbo.CL_DUAN_TO WHERE DuAnId = @DuAnId), 0) + 1), @u, GETDATE(), @u);
        END
        ELSE
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.CL_DUAN_TO WHERE Id = @ToIdL AND DuAnId = @DuAnId AND IsDeleted = 0) THROW 52013, N'Không tìm thấy tổ.', 1;
            UPDATE dbo.CL_DUAN_TO SET TenTo = @TenL, ToTruongId = @TtL, ThuTu = ISNULL(@TtuL, ThuTu), NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @ToIdL;
        END
        -- tổ trưởng tự vào tổ của mình nếu chưa có tổ
        IF @TtL IS NOT NULL
            INSERT dbo.CL_DUAN_TO_NGUOI (NhanSuChinhLyId, ToId, NguoiSua)
            SELECT TOP 1 n.Id, @ToIdL, @u FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = @TtL AND n.IsDeleted = 0
              AND NOT EXISTS (SELECT 1 FROM dbo.CL_DUAN_TO_NGUOI x WHERE x.NhanSuChinhLyId = n.Id) ORDER BY n.NgayTao DESC;
        SELECT (SELECT CAST(@ToIdL AS VARCHAR(36)) AS Id, @TenL AS TenTo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @iLenh = 'to-xoa'
    BEGIN
        DECLARE @ToX UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')), @LanX UNIQUEIDENTIFIER = NEWID();
        IF NOT EXISTS (SELECT 1 FROM dbo.CL_DUAN_TO WHERE Id = @ToX AND DuAnId = @DuAnId AND IsDeleted = 0) THROW 52013, N'Không tìm thấy tổ.', 1;
        SET XACT_ABORT ON;
        BEGIN TRAN;
        INSERT dbo.CL_NHANLUC_LS (LanId, DuAnId, Kieu, NclId, Cu, Moi, MoTa, Nguoi)
        SELECT @LanX, @DuAnId, 'TO', tn.NhanSuChinhLyId, CAST(@ToX AS VARCHAR(36)), NULL, N'Xoá tổ', @u FROM dbo.CL_DUAN_TO_NGUOI tn WHERE tn.ToId = @ToX;
        DELETE dbo.CL_DUAN_TO_NGUOI WHERE ToId = @ToX;
        INSERT dbo.CL_NHANLUC_LS (LanId, DuAnId, Kieu, RowId, MoTa, Nguoi)
        SELECT @LanX, @DuAnId, 'TOXOA', @ToX, N'Xoá tổ «' + TenTo + N'»', @u FROM dbo.CL_DUAN_TO WHERE Id = @ToX;
        UPDATE dbo.CL_DUAN_TO SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @ToX;
        COMMIT;
        SELECT (SELECT CAST(@LanX AS VARCHAR(36)) AS LanId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- HÀNG LOẠT: tổ · nơi làm việc · hệ số · bỏ khỏi dự án (một lần, có nhật ký phục hồi) ---------- */
    IF @iLenh = 'hl'
    BEGIN
        DECLARE @Kieu VARCHAR(10) = JSON_VALUE(@j, '$.Kieu'), @Lan UNIQUEIDENTIFIER = NEWID(), @So INT = 0, @BoQua INT = 0;
        CREATE TABLE #s (NclId UNIQUEIDENTIFIER PRIMARY KEY);
        IF ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.TatCa')), 0) = 1
            INSERT #s SELECT NclId FROM #f;
        ELSE
            INSERT #s SELECT DISTINCT b.NclId FROM OPENJSON(@j, '$.NclIds') x JOIN #b b ON b.NclId = TRY_CONVERT(UNIQUEIDENTIFIER, x.value);
        IF NOT EXISTS (SELECT 1 FROM #s) THROW 52020, N'Chưa chọn người nào.', 1;
        SET XACT_ABORT ON;

        IF @Kieu = 'to'
        BEGIN
            DECLARE @ToH UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, NULLIF(JSON_VALUE(@j, '$.ToId'), ''));
            IF @ToH IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.CL_DUAN_TO WHERE Id = @ToH AND DuAnId = @DuAnId AND IsDeleted = 0) THROW 52013, N'Không tìm thấy tổ.', 1;
            BEGIN TRAN;
            INSERT dbo.CL_NHANLUC_LS (LanId, DuAnId, Kieu, NclId, Cu, Moi, MoTa, Nguoi)
            SELECT @Lan, @DuAnId, 'TO', s.NclId, CAST(b.ToId AS VARCHAR(36)), CAST(@ToH AS VARCHAR(36)),
                   CASE WHEN @ToH IS NULL THEN N'Bỏ tổ' ELSE N'Chuyển tổ «' + (SELECT TenTo FROM dbo.CL_DUAN_TO WHERE Id = @ToH) + N'»' END, @u
            FROM #s s JOIN #b b ON b.NclId = s.NclId WHERE ISNULL(CAST(b.ToId AS VARCHAR(36)), '') <> ISNULL(CAST(@ToH AS VARCHAR(36)), '');
            SET @So = @@ROWCOUNT;
            DELETE tn FROM dbo.CL_DUAN_TO_NGUOI tn JOIN dbo.CL_NHANLUC_LS l ON l.LanId = @Lan AND l.NclId = tn.NhanSuChinhLyId;
            IF @ToH IS NOT NULL
                INSERT dbo.CL_DUAN_TO_NGUOI (NhanSuChinhLyId, ToId, NguoiSua) SELECT l.NclId, @ToH, @u FROM dbo.CL_NHANLUC_LS l WHERE l.LanId = @Lan;
            COMMIT;
        END
        ELSE IF @Kieu = 'heso'
        BEGIN
            DECLARE @Ot FLOAT = TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.HeSoOT')), @Cn FLOAT = TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.HeSoCN'));
            IF @Ot IS NULL AND @Cn IS NULL THROW 52021, N'Nhập hệ số OT hoặc hệ số CN.', 1;
            IF (@Ot IS NOT NULL AND (@Ot < 1 OR @Ot > 5)) OR (@Cn IS NOT NULL AND (@Cn < 1 OR @Cn > 5)) THROW 52022, N'Hệ số OT / CN phải từ 1 đến 5.', 1;
            BEGIN TRAN;
            INSERT dbo.CL_NHANLUC_LS (LanId, DuAnId, Kieu, NclId, Cu, Moi, MoTa, Nguoi)
            SELECT @Lan, @DuAnId, 'HESO', s.NclId,
                   ISNULL(CONVERT(VARCHAR(30), b.HeSoOT), '') + '|' + ISNULL(CONVERT(VARCHAR(30), b.HeSoCN), ''),
                   ISNULL(CONVERT(VARCHAR(30), ISNULL(@Ot, b.HeSoOT)), '') + '|' + ISNULL(CONVERT(VARCHAR(30), ISNULL(@Cn, b.HeSoCN)), ''), N'Hệ số OT / CN', @u
            FROM #s s JOIN #b b ON b.NclId = s.NclId
            WHERE (@Ot IS NOT NULL AND ISNULL(b.HeSoOT, -1) <> @Ot) OR (@Cn IS NOT NULL AND ISNULL(b.HeSoCN, -1) <> @Cn);
            SET @So = @@ROWCOUNT;
            UPDATE n SET HeSoOT = ISNULL(@Ot, n.HeSoOT), HeSoCN = ISNULL(@Cn, n.HeSoCN), NgaySua = GETDATE(), NguoiSua = @u50
            FROM dbo.NHANSUCHINHLY n JOIN dbo.CL_NHANLUC_LS l ON l.LanId = @Lan AND l.NclId = n.Id;
            COMMIT;
        END
        ELSE IF @Kieu = 'noi'
        BEGIN
            DECLARE @Noi UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NoiLamViecId')),
                    @Thay BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.ThayNoi')), 0);
            IF @Noi IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DM_NOILAMVIECCHINHLY WHERE Id = @Noi AND IsDeleted = 0) THROW 52023, N'Chọn nơi làm việc hợp lệ.', 1;
            BEGIN TRAN;
            IF @Thay = 1
            BEGIN
                INSERT dbo.CL_NHANLUC_LS (LanId, DuAnId, Kieu, NclId, RowId, Cu, MoTa, Nguoi)
                SELECT @Lan, @DuAnId, 'NOI-', v.NhanSuChinhLyId, v.Id, CAST(v.NoiLamViecId AS VARCHAR(36)), N'Bỏ nơi cũ', @u
                FROM #s s JOIN dbo.NHANSUCHINHLY_NOILAMVIEC v ON v.NhanSuChinhLyId = s.NclId AND v.IsDeleted = 0 AND v.NoiLamViecId <> @Noi;
                UPDATE v SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = @u50
                FROM dbo.NHANSUCHINHLY_NOILAMVIEC v JOIN dbo.CL_NHANLUC_LS l ON l.LanId = @Lan AND l.Kieu = 'NOI-' AND l.RowId = v.Id;
            END
            DECLARE @Them TABLE (RowId UNIQUEIDENTIFIER, NclId UNIQUEIDENTIFIER);
            INSERT @Them SELECT NEWID(), s.NclId FROM #s s
            WHERE NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY_NOILAMVIEC v WHERE v.NhanSuChinhLyId = s.NclId AND v.NoiLamViecId = @Noi AND v.IsDeleted = 0);
            INSERT dbo.NHANSUCHINHLY_NOILAMVIEC (Id, NhanSuChinhLyId, NoiLamViecId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
            SELECT RowId, NclId, @Noi, GETDATE(), @u50, GETDATE(), @u50, 0 FROM @Them;
            INSERT dbo.CL_NHANLUC_LS (LanId, DuAnId, Kieu, NclId, RowId, Moi, MoTa, Nguoi)
            SELECT @Lan, @DuAnId, 'NOI+', NclId, RowId, CAST(@Noi AS VARCHAR(36)), N'Nơi «' + (SELECT TenGoi FROM dbo.DM_NOILAMVIECCHINHLY WHERE Id = @Noi) + N'»', @u FROM @Them;
            SET @So = (SELECT COUNT(DISTINCT NclId) FROM dbo.CL_NHANLUC_LS WHERE LanId = @Lan);
            COMMIT;
        END
        ELSE IF @Kieu = 'bo'
        BEGIN
            -- chỉ bỏ người CHƯA có chấm công ở dự án (đã có công → giữ để bảng công / tiền công không mất người)
            BEGIN TRAN;
            INSERT dbo.CL_NHANLUC_LS (LanId, DuAnId, Kieu, NclId, MoTa, Nguoi)
            SELECT @Lan, @DuAnId, 'BO', s.NclId, N'Bỏ khỏi nhân lực dự án', @u
            FROM #s s JOIN #b b ON b.NclId = s.NclId
            WHERE NOT EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = @DuAnId AND c.NhanSuId = b.NhanSuId AND c.IsDeleted = 0);
            SET @So = @@ROWCOUNT;
            SET @BoQua = (SELECT COUNT(*) FROM #s) - @So;
            UPDATE n SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = @u50
            FROM dbo.NHANSUCHINHLY n JOIN dbo.CL_NHANLUC_LS l ON l.LanId = @Lan AND l.Kieu = 'BO' AND l.NclId = n.Id;
            COMMIT;
        END
        ELSE BEGIN; THROW 52024, N'Thao tác hàng loạt không hợp lệ.', 1; END

        SELECT (SELECT CASE WHEN @So > 0 THEN CAST(@Lan AS VARCHAR(36)) END AS LanId, @So AS So, @BoQua AS BoQua FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- THÊM hồ sơ có sẵn của công ty vào dự án ---------- */
    IF @iLenh = 'them'
    BEGIN
        DECLARE @LanT UNIQUEIDENTIFIER = NEWID(), @ToT UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, NULLIF(JSON_VALUE(@j, '$.ToId'), ''));
        IF @ToT IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.CL_DUAN_TO WHERE Id = @ToT AND DuAnId = @DuAnId AND IsDeleted = 0) THROW 52013, N'Không tìm thấy tổ.', 1;
        DECLARE @NsT TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, NclId UNIQUEIDENTIFIER);
        INSERT @NsT SELECT DISTINCT t.Id, NEWID() FROM OPENJSON(@j, '$.NhanSuIds') x JOIN dbo.THONGTINNHANSU t ON t.Id = TRY_CONVERT(UNIQUEIDENTIFIER, x.value) AND ISNULL(t.IsDeleted, 0) = 0
        WHERE NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = t.Id AND n.IsDeleted = 0);
        IF NOT EXISTS (SELECT 1 FROM @NsT) THROW 52025, N'Những người đã chọn đều đã ở dự án.', 1;
        -- tổ (phòng ban) + nơi làm việc theo số đông dự án — cùng cách Phân bổ nhanh
        DECLARE @PbT UNIQUEIDENTIFIER = (SELECT TOP 1 PhongBanId FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND IsDeleted = 0 AND PhongBanId IS NOT NULL GROUP BY PhongBanId ORDER BY COUNT(*) DESC);
        DECLARE @NlvT UNIQUEIDENTIFIER = (SELECT TOP 1 v.NoiLamViecId FROM dbo.NHANSUCHINHLY n JOIN dbo.NHANSUCHINHLY_NOILAMVIEC v ON v.NhanSuChinhLyId = n.Id AND v.IsDeleted = 0
                                          WHERE n.DuAnId = @DuAnId AND n.IsDeleted = 0 GROUP BY v.NoiLamViecId ORDER BY COUNT(*) DESC);
        SET XACT_ABORT ON;
        BEGIN TRAN;
        INSERT dbo.NHANSUCHINHLY (Id, DuAnId, PhongBanId, NhanSuId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
        SELECT m.NclId, @DuAnId, ISNULL(@PbT, t.PhongBanId), m.NhanSuId, GETDATE(), @u50, GETDATE(), @u50, 0 FROM @NsT m JOIN dbo.THONGTINNHANSU t ON t.Id = m.NhanSuId;
        IF @NlvT IS NOT NULL
            INSERT dbo.NHANSUCHINHLY_NOILAMVIEC (Id, NhanSuChinhLyId, NoiLamViecId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
            SELECT NEWID(), m.NclId, @NlvT, GETDATE(), @u50, GETDATE(), @u50, 0 FROM @NsT m;
        IF @ToT IS NOT NULL INSERT dbo.CL_DUAN_TO_NGUOI (NhanSuChinhLyId, ToId, NguoiSua) SELECT NclId, @ToT, @u FROM @NsT;
        INSERT dbo.CL_NHANLUC_LS (LanId, DuAnId, Kieu, NclId, Moi, MoTa, Nguoi) SELECT @LanT, @DuAnId, 'THEM', NclId, CAST(@ToT AS VARCHAR(36)), N'Thêm vào dự án', @u FROM @NsT;
        COMMIT;
        SELECT (SELECT CAST(@LanT AS VARCHAR(36)) AS LanId, (SELECT COUNT(*) FROM @NsT) AS So FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- DÁN DANH SÁCH (Excel): xem trước ---------- */
    IF @iLenh IN ('dan-xem', 'dan-luu')
    BEGIN
        CREATE TABLE #d (STT INT PRIMARY KEY, HoTen NVARCHAR(200), CCCD VARCHAR(20), SDT VARCHAR(20), NoiO NVARCHAR(500), TenTo NVARCHAR(100),
                         KQ VARCHAR(10), LyDo NVARCHAR(300), NhanSuId UNIQUEIDENTIFIER, TenCu NVARCHAR(400), ToId UNIQUEIDENTIFIER);
        INSERT #d (STT, HoTen, CCCD, SDT, NoiO, TenTo)
        SELECT TOP 2000 CAST(x.[key] AS INT) + 1,
               dbo.fn_CL_CHAMNHANH_ChuanTen(LEFT(JSON_VALUE(x.value, '$.HoTen'), 200)),
               dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(x.value, '$.CCCD')),
               dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(x.value, '$.SDT')),
               NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(x.value, '$.NoiO'), 500))), N''),
               NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(x.value, '$.To'), 100))), N'')
        FROM OPENJSON(@j, '$.Dong') x ORDER BY CAST(x.[key] AS INT);
        IF NOT EXISTS (SELECT 1 FROM #d) THROW 52030, N'Chưa có dòng nào.', 1;
        -- kiểm dạng (cùng quy tắc dact-themnld)
        UPDATE #d SET KQ = 'LOI', LyDo = N'Thiếu họ và tên đầy đủ' WHERE LEN(ISNULL(HoTen, N'')) < 4 OR CHARINDEX(N' ', HoTen) = 0;
        UPDATE #d SET KQ = 'LOI', LyDo = N'SĐT phải 10–11 số' WHERE KQ IS NULL AND SDT IS NOT NULL AND LEN(SDT) NOT BETWEEN 10 AND 11;
        UPDATE #d SET KQ = 'LOI', LyDo = N'CCCD phải 12 số (CMND 9 số)' WHERE KQ IS NULL AND CCCD IS NOT NULL AND LEN(CCCD) NOT IN (9, 12);
        UPDATE d SET KQ = 'LOI', LyDo = N'Trùng CCCD với dòng ' + CAST(x.STT AS NVARCHAR(10)) FROM #d d JOIN #d x ON x.CCCD = d.CCCD AND x.STT < d.STT WHERE d.KQ IS NULL AND d.CCCD IS NOT NULL;
        UPDATE d SET KQ = 'LOI', LyDo = N'Trùng SĐT với dòng ' + CAST(x.STT AS NVARCHAR(10)) FROM #d d JOIN #d x ON x.SDT = d.SDT AND x.STT < d.STT WHERE d.KQ IS NULL AND d.SDT IS NOT NULL;
        -- khớp hồ sơ sẵn có: CCCD → SĐT (đúng 1 hồ sơ) → (không số) trùng tên trong dự án
        UPDATE d SET NhanSuId = t.Id, TenCu = t.HoTen FROM #d d
        CROSS APPLY (SELECT TOP 1 Id, HoTen FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND dbo.fn_CL_CHAMNHANH_SoDT(CCCD) = d.CCCD ORDER BY NgayTao) t
        WHERE d.KQ IS NULL AND d.CCCD IS NOT NULL;
        UPDATE d SET KQ = CASE WHEN s.So > 1 OR d.CCCD IS NOT NULL THEN 'LOI' END,
                     LyDo = CASE WHEN s.So > 1 OR d.CCCD IS NOT NULL THEN N'SĐT đã thuộc hồ sơ «' + s.Ten + N'»' + CASE WHEN d.CCCD IS NOT NULL THEN N' (CCCD khác)' ELSE N' và người khác' END END,
                     NhanSuId = CASE WHEN s.So = 1 AND d.CCCD IS NULL THEN s.Id END, TenCu = CASE WHEN s.So = 1 AND d.CCCD IS NULL THEN s.Ten END
        FROM #d d CROSS APPLY (SELECT COUNT(*) So, MIN(CAST(Id AS VARCHAR(36))) Id, MIN(HoTen) Ten FROM dbo.THONGTINNHANSU
                               WHERE ISNULL(IsDeleted, 0) = 0 AND dbo.fn_CL_CHAMNHANH_SoDT(SoDienThoai) = d.SDT) s
        WHERE d.KQ IS NULL AND d.NhanSuId IS NULL AND d.SDT IS NOT NULL AND s.So > 0;
        UPDATE d SET NhanSuId = t.Id, TenCu = t.HoTen FROM #d d
        CROSS APPLY (SELECT TOP 1 tt.Id, tt.HoTen FROM dbo.NHANSUCHINHLY n JOIN dbo.THONGTINNHANSU tt ON tt.Id = n.NhanSuId AND ISNULL(tt.IsDeleted, 0) = 0
                     WHERE n.DuAnId = @DuAnId AND n.IsDeleted = 0 AND dbo.fn_CL_CHAMNHANH_ChuanTen(tt.HoTen) = d.HoTen ORDER BY n.NgayTao) t
        WHERE d.KQ IS NULL AND d.NhanSuId IS NULL AND d.CCCD IS NULL AND d.SDT IS NULL;
        UPDATE d SET KQ = CASE WHEN d.NhanSuId IS NULL THEN 'MOI'
                               WHEN EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = d.NhanSuId AND n.IsDeleted = 0) THEN 'DACO'
                               ELSE 'HOSO' END
        FROM #d d WHERE d.KQ IS NULL;
        UPDATE d SET ToId = o.Id FROM #d d JOIN dbo.CL_DUAN_TO o ON o.DuAnId = @DuAnId AND o.IsDeleted = 0 AND o.TenTo = d.TenTo COLLATE Latin1_General_CI_AI;

        IF @iLenh = 'dan-xem'
        BEGIN
            SELECT (SELECT (SELECT COUNT(*) FROM #d WHERE KQ = 'MOI') AS SoMoi, (SELECT COUNT(*) FROM #d WHERE KQ = 'HOSO') AS SoHoSo,
                           (SELECT COUNT(*) FROM #d WHERE KQ = 'DACO') AS SoDaCo, (SELECT COUNT(*) FROM #d WHERE KQ = 'LOI') AS SoLoi,
                           (SELECT COUNT(DISTINCT TenTo) FROM #d WHERE TenTo IS NOT NULL AND ToId IS NULL AND KQ <> 'LOI') AS SoToMoi,
                           JSON_QUERY(ISNULL((SELECT STT, HoTen, CCCD, SDT, TenTo, KQ, LyDo, TenCu, CASE WHEN TenTo IS NOT NULL AND ToId IS NULL THEN 1 ELSE 0 END AS ToMoi
                                              FROM #d ORDER BY STT FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS Dong
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        /* dan-luu: bỏ qua dòng LOI; dòng DACO chỉ xếp tổ; HOSO / MOI thêm qua dact-themnld (cùng chống trùng + quyền & 2). Tất cả hoặc không. */
        DECLARE @LanD UNIQUEIDENTIFIER = NEWID(), @i INT, @Jd NVARCHAR(MAX), @Kq NVARCHAR(MAX), @Loi NVARCHAR(400);
        DECLARE @R TABLE (Json NVARCHAR(MAX));
        SET XACT_ABORT OFF;
        BEGIN TRY
            BEGIN TRAN;
            -- tổ mới theo tên
            INSERT dbo.CL_DUAN_TO (Id, DuAnId, TenTo, ThuTu, NguoiTao, NgaySua, NguoiSua)
            SELECT NEWID(), @DuAnId, z.TenTo, ISNULL((SELECT MAX(ThuTu) FROM dbo.CL_DUAN_TO WHERE DuAnId = @DuAnId), 0) + ROW_NUMBER() OVER (ORDER BY MIN(z.STT)), @u, GETDATE(), @u
            FROM #d z WHERE z.TenTo IS NOT NULL AND z.ToId IS NULL AND z.KQ <> 'LOI' GROUP BY z.TenTo;
            UPDATE d SET ToId = o.Id FROM #d d JOIN dbo.CL_DUAN_TO o ON o.DuAnId = @DuAnId AND o.IsDeleted = 0 AND o.TenTo = d.TenTo COLLATE Latin1_General_CI_AI WHERE d.ToId IS NULL;
            DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT STT FROM #d WHERE KQ IN ('MOI', 'HOSO') ORDER BY STT;
            OPEN c; FETCH NEXT FROM c INTO @i;
            WHILE @@FETCH_STATUS = 0
            BEGIN
                SELECT @Jd = (SELECT CAST(@DuAnId AS VARCHAR(36)) AS DuAnId, HoTen, CCCD, SDT, NoiO FROM #d WHERE STT = @i FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                DELETE @R;
                BEGIN TRY
                    INSERT @R EXEC dbo.sp_CL_DUAN_CuaToi @iLenh = 'dact-themnld', @iJson = @Jd, @iNguoi = @u;
                END TRY
                BEGIN CATCH
                    SET @Loi = N'Dòng ' + CAST(@i AS NVARCHAR(10)) + N': ' + ERROR_MESSAGE();
                    THROW 52031, @Loi, 1;
                END CATCH
                SELECT @Kq = Json FROM @R;
                UPDATE #d SET NhanSuId = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@Kq, '$.NhanSuId')) WHERE STT = @i;
                FETCH NEXT FROM c INTO @i;
            END
            CLOSE c; DEALLOCATE c;
            -- nhật ký «THEM» cho người mới vào dự án lần này + xếp tổ
            INSERT dbo.CL_NHANLUC_LS (LanId, DuAnId, Kieu, NclId, Moi, MoTa, Nguoi)
            SELECT @LanD, @DuAnId, 'THEM', n.Id, CAST(d.ToId AS VARCHAR(36)), N'Dán danh sách', @u
            FROM #d d CROSS APPLY (SELECT TOP 1 Id FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = d.NhanSuId AND IsDeleted = 0 ORDER BY NgayTao DESC) n
            WHERE d.KQ IN ('MOI', 'HOSO') AND d.NhanSuId IS NOT NULL;
            INSERT dbo.CL_NHANLUC_LS (LanId, DuAnId, Kieu, NclId, Cu, Moi, MoTa, Nguoi)
            SELECT @LanD, @DuAnId, 'TO', n.Id, CAST(tn.ToId AS VARCHAR(36)), CAST(d.ToId AS VARCHAR(36)), N'Dán danh sách — xếp tổ', @u
            FROM #d d CROSS APPLY (SELECT TOP 1 Id FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = d.NhanSuId AND IsDeleted = 0 ORDER BY NgayTao DESC) n
            LEFT JOIN dbo.CL_DUAN_TO_NGUOI tn ON tn.NhanSuChinhLyId = n.Id
            WHERE d.KQ IN ('MOI', 'HOSO', 'DACO') AND d.ToId IS NOT NULL AND d.NhanSuId IS NOT NULL AND ISNULL(tn.ToId, '00000000-0000-0000-0000-000000000000') <> d.ToId;
            DELETE tn FROM dbo.CL_DUAN_TO_NGUOI tn JOIN dbo.CL_NHANLUC_LS l ON l.LanId = @LanD AND l.Kieu = 'TO' AND l.NclId = tn.NhanSuChinhLyId;
            INSERT dbo.CL_DUAN_TO_NGUOI (NhanSuChinhLyId, ToId, NguoiSua)
            SELECT l.NclId, TRY_CONVERT(UNIQUEIDENTIFIER, l.Moi), @u FROM dbo.CL_NHANLUC_LS l WHERE l.LanId = @LanD AND l.Kieu = 'TO';
            COMMIT;
        END TRY
        BEGIN CATCH
            IF @@TRANCOUNT > 0 ROLLBACK;
            IF CURSOR_STATUS('local', 'c') >= -1 BEGIN BEGIN TRY CLOSE c; END TRY BEGIN CATCH END CATCH; DEALLOCATE c; END;
            THROW;
        END CATCH
        SELECT (SELECT CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_NHANLUC_LS WHERE LanId = @LanD) THEN CAST(@LanD AS VARCHAR(36)) END AS LanId,
                       (SELECT COUNT(*) FROM #d WHERE KQ = 'MOI') AS SoMoi, (SELECT COUNT(*) FROM #d WHERE KQ = 'HOSO') AS SoHoSo,
                       (SELECT COUNT(*) FROM #d WHERE KQ = 'DACO') AS SoDaCo, (SELECT COUNT(*) FROM #d WHERE KQ = 'LOI') AS SoBoQua
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- LỊCH SỬ theo lần ---------- */
    IF @iLenh = 'ls'
    BEGIN
        SELECT ISNULL((SELECT TOP 40 CAST(l.LanId AS VARCHAR(36)) AS LanId, MIN(l.Kieu) AS Kieu, MAX(l.MoTa) AS MoTa, COUNT(DISTINCT l.NclId) AS SoNguoi,
                              MAX(l.Nguoi) AS Nguoi, CONVERT(VARCHAR(16), MAX(l.Ngay), 120) AS Ngay, CAST(MAX(CAST(l.DaPhucHoi AS INT)) AS BIT) AS DaPhucHoi
                       FROM dbo.CL_NHANLUC_LS l WHERE l.DuAnId = @DuAnId GROUP BY l.LanId ORDER BY MAX(l.Ngay) DESC FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END

    /* ---------- PHỤC HỒI một lần ---------- */
    IF @iLenh = 'phuchoi'
    BEGIN
        DECLARE @LanP UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.LanId'));
        IF NOT EXISTS (SELECT 1 FROM dbo.CL_NHANLUC_LS WHERE LanId = @LanP AND DuAnId = @DuAnId) THROW 52040, N'Không tìm thấy lần thao tác.', 1;
        IF EXISTS (SELECT 1 FROM dbo.CL_NHANLUC_LS WHERE LanId = @LanP AND DaPhucHoi = 1) THROW 52041, N'Lần này đã được phục hồi.', 1;
        -- lần sau đã đụng cùng người cùng loại → phục hồi lần sau trước
        IF EXISTS (SELECT 1 FROM dbo.CL_NHANLUC_LS a JOIN dbo.CL_NHANLUC_LS b ON b.DuAnId = a.DuAnId AND b.NclId = a.NclId AND b.Id > a.Id AND b.DaPhucHoi = 0 AND b.LanId <> a.LanId
                   AND (b.Kieu = a.Kieu OR (a.Kieu IN ('NOI+', 'NOI-') AND b.Kieu IN ('NOI+', 'NOI-')) OR b.Kieu = 'BO' OR a.Kieu IN ('THEM', 'BO'))
                   WHERE a.LanId = @LanP)
            THROW 52042, N'Có người của lần này đã được sửa ở lần sau — phục hồi lần sau trước.', 1;
        SET XACT_ABORT ON;
        BEGIN TRAN;
        -- tổ
        DELETE tn FROM dbo.CL_DUAN_TO_NGUOI tn JOIN dbo.CL_NHANLUC_LS l ON l.LanId = @LanP AND l.Kieu = 'TO' AND l.NclId = tn.NhanSuChinhLyId;
        INSERT dbo.CL_DUAN_TO_NGUOI (NhanSuChinhLyId, ToId, NguoiSua)
        SELECT l.NclId, TRY_CONVERT(UNIQUEIDENTIFIER, l.Cu), @u FROM dbo.CL_NHANLUC_LS l WHERE l.LanId = @LanP AND l.Kieu = 'TO' AND TRY_CONVERT(UNIQUEIDENTIFIER, l.Cu) IS NOT NULL;
        UPDATE o SET IsDeleted = 0, NgaySua = GETDATE(), NguoiSua = @u FROM dbo.CL_DUAN_TO o JOIN dbo.CL_NHANLUC_LS l ON l.LanId = @LanP AND l.Kieu = 'TOXOA' AND l.RowId = o.Id;
        -- hệ số
        UPDATE n SET HeSoOT = TRY_CONVERT(FLOAT, NULLIF(LEFT(l.Cu, CHARINDEX('|', l.Cu) - 1), '')), HeSoCN = TRY_CONVERT(FLOAT, NULLIF(SUBSTRING(l.Cu, CHARINDEX('|', l.Cu) + 1, 30), '')),
                     NgaySua = GETDATE(), NguoiSua = @u50
        FROM dbo.NHANSUCHINHLY n JOIN dbo.CL_NHANLUC_LS l ON l.LanId = @LanP AND l.Kieu = 'HESO' AND l.NclId = n.Id;
        -- nơi làm việc
        UPDATE v SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = @u50 FROM dbo.NHANSUCHINHLY_NOILAMVIEC v JOIN dbo.CL_NHANLUC_LS l ON l.LanId = @LanP AND l.Kieu = 'NOI+' AND l.RowId = v.Id;
        UPDATE v SET IsDeleted = 0, NgayXoa = NULL, NguoiXoa = NULL, NgaySua = GETDATE(), NguoiSua = @u50 FROM dbo.NHANSUCHINHLY_NOILAMVIEC v JOIN dbo.CL_NHANLUC_LS l ON l.LanId = @LanP AND l.Kieu = 'NOI-' AND l.RowId = v.Id;
        -- bỏ khỏi dự án → đưa lại
        UPDATE n SET IsDeleted = 0, NgayXoa = NULL, NguoiXoa = NULL, NgaySua = GETDATE(), NguoiSua = @u50 FROM dbo.NHANSUCHINHLY n JOIN dbo.CL_NHANLUC_LS l ON l.LanId = @LanP AND l.Kieu = 'BO' AND l.NclId = n.Id;
        -- thêm → bỏ lại (chỉ khi chưa có chấm công)
        IF EXISTS (SELECT 1 FROM dbo.CL_NHANLUC_LS l JOIN dbo.NHANSUCHINHLY n ON n.Id = l.NclId
                   WHERE l.LanId = @LanP AND l.Kieu = 'THEM' AND EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = @DuAnId AND c.NhanSuId = n.NhanSuId AND c.IsDeleted = 0))
            THROW 52043, N'Có người thêm ở lần này đã có chấm công — không phục hồi được.', 1;
        UPDATE n SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = @u50 FROM dbo.NHANSUCHINHLY n JOIN dbo.CL_NHANLUC_LS l ON l.LanId = @LanP AND l.Kieu = 'THEM' AND l.NclId = n.Id;
        DELETE tn FROM dbo.CL_DUAN_TO_NGUOI tn JOIN dbo.CL_NHANLUC_LS l ON l.LanId = @LanP AND l.Kieu = 'THEM' AND l.NclId = tn.NhanSuChinhLyId;
        UPDATE dbo.CL_NHANLUC_LS SET DaPhucHoi = 1 WHERE LanId = @LanP;
        COMMIT;
        SELECT (SELECT CAST(@LanP AS VARCHAR(36)) AS LanId, 1 AS Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;

    THROW 52099, N'Lệnh không hợp lệ.', 1;
END
GO
