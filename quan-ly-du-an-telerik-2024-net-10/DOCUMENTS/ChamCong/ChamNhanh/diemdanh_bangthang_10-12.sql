/* 10/12/2026 (chủ dự án): tab «Điểm danh» có BẢNG THÁNG người lao động × ngày (như Bảng công NV công ty).
   Gọi lệnh sẵn có 'dd-ds' kèm "Thang":"yyyy-MM" → trả bảng tháng (không thêm lệnh mới ⇒ không sửa danh sách lệnh BE/FE, chỉ SQL + FE JS).
   Dữ liệu một ô: điểm danh đã lưu (CL_CHAMNHANH_DIEMDANH) + giờ công đã ghi ở dự án (CHAMCONGNHANSUCHINHLY) + tự chấm QR (CL_CHAMNHANH_NGAY) + vào/ra (CHINHLY_DULIEUCHAMCONG).
   Chỉ đọc. Idempotent: đọc OBJECT_DEFINITION, chèn khối trước «IF @iLenh = 'dd-ds'» một lần (dấu BANG-THANG-DD-1012).
   Đã chạy: DEV 10/12/2026 (md5 sau = 88344A87…, chạy SAU diemdanh_khongde_gio_daco_10-12.sql) · PROD ✓ 10/12/2026 (chủ dự án «Chạy PROD»; md5 PROD = DEV = 88344A87377863119629BD49E9001685; sao lưu ChamCong/ChamNhanh/_bk_sp_CL_CHAMNHANH_PROD_20261210.sql) */
SET NOCOUNT ON;
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_CL_CHAMNHANH'));
IF @d LIKE N'%BANG-THANG-DD-1012%' BEGIN PRINT N'Đã có bảng tháng từ trước'; RETURN; END
DECLARE @moc NVARCHAR(100) = N'IF @iLenh = ''dd-ds''';
IF (LEN(@d) - LEN(REPLACE(@d, @moc, N''))) / LEN(@moc) <> 1 THROW 51993, N'Không tìm thấy đúng một chỗ IF @iLenh = ''dd-ds''', 1;
DECLARE @khoi NVARCHAR(MAX) = N'/* BANG-THANG-DD-1012 — 10/12/2026 (chủ dự án): BẢNG THÁNG điểm danh người lao động × ngày; gọi ''dd-ds'' kèm "Thang":"yyyy-MM" (chỉ đọc) */
    IF @iLenh = ''dd-ds'' AND JSON_VALUE(@j, ''$.Thang'') IS NOT NULL
    BEGIN
        DECLARE @btT DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, ''$.Thang'') + ''-01'');
        IF @btT IS NULL THROW 51992, N''Tháng không hợp lệ.'', 1;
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
        SELECT (SELECT CONVERT(VARCHAR(7), @btT, 23) AS Thang, DAY(@btC) AS SoNgay, CONVERT(VARCHAR(10), @HomNay, 23) AS HomNay,
                       JSON_QUERY(ISNULL((SELECT CAST(t.Id AS VARCHAR(36)) AS Id, t.HoTen, ISNULL(pb.TenGoi, N''Chưa phân tổ'') AS TenTo, x.Khoi
                                          FROM @btNg x JOIN dbo.THONGTINNHANSU t ON t.Id = x.NhanSuId
                                          LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = TRY_CONVERT(UNIQUEIDENTIFIER, x.ToId)
                                          ORDER BY pb.TenGoi, t.HoTen FOR JSON PATH), N''[]'')) AS Ng,
                       JSON_QUERY(ISNULL((SELECT CAST(o.NhanSuId AS VARCHAR(36)) AS Id, DAY(o.Ngay) AS N, RTRIM(dd.TrangThai) AS TT, CAST(ISNULL(dd.DiMuon, 0) AS INT) AS Muon, dd.GioOT AS OT,
                                                 g.Gio, dbo.fn_CL_CHAMNHANH_TenNguoi(dd.NguoiCham) AS NguoiCham, CONVERT(VARCHAR(16), dd.NgayCham, 120) AS LucCham,
                                                 ng.TrangThai AS TuCham, CONVERT(VARCHAR(5), dl.GioVao, 108) AS Vao, CONVERT(VARCHAR(5), dl.GioRa, 108) AS Ra
                                          FROM @btO o
                                          LEFT JOIN dbo.CL_CHAMNHANH_DIEMDANH dd ON dd.DuAnId = @DuAnId AND dd.Ngay = o.Ngay AND dd.NhanSuId = o.NhanSuId
                                          LEFT JOIN @btG g ON g.NhanSuId = o.NhanSuId AND g.Ngay = o.Ngay
                                          OUTER APPLY (SELECT TOP 1 n.TrangThai FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = o.NhanSuId AND n.Ngay = o.Ngay AND n.DangKyId IS NULL) ng
                                          OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG c WHERE c.NhanSuId = o.NhanSuId AND CAST(c.Ngay AS DATE) = o.Ngay AND ISNULL(c.IsDeleted, 0) = 0) dl
                                          FOR JSON PATH), N''[]'')) AS O
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    ';
SET @d = REPLACE(@d, @moc, @khoi + @moc);
DECLARE @p INT = PATINDEX(N'%CREATE%PROCEDURE%', @d);
SET @d = STUFF(@d, @p, CHARINDEX(N'PROCEDURE', @d, @p) - @p, N'ALTER ');
EXEC (@d);
PRINT N'Đã thêm bảng tháng điểm danh';
