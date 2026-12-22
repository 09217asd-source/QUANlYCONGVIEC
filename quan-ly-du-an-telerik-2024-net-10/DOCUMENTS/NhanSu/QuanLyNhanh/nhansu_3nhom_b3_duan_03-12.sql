/* =====================================================================================================================
   03/12/2026 — QUẢN LÝ 3 NHÓM NHÂN SỰ · BƯỚC 3: NHÂN LỰC THEO DỰ ÁN (thời vụ biến động lớn, 1 người nhiều dự án)
   - HR_NHANSU_DUAN (bảng tạo 03/12, đang trống) thêm: HinhThucTra (KHOAN/NGAY/THANG/TRONGOI), DonGia, VaiTro, LoGan, LoRa, DotMoId, DotNghiId.
     «Rời dự án» = ghi DenNgay (GIỮ dòng → lịch sử), khác «Bỏ gắn» cũ (xoá nhầm).
   - sp_HR_NSN_DuAn_NhanLuc(@iDuAnId, @iTrangThai): mọi người liên quan dự án = gắn trực tiếp ∪ chi trả thời vụ ∪ phân công tài khoản,
     kèm tình trạng làm việc, hình thức trả, đơn giá, chi trả đầu/cuối/tổng, số dự án khác đang làm, cảnh báo.
   - sp_HR_NSN_DuAn_TimDanSach(@iDanSach): dán từ Excel (mỗi dòng: CCCD [tab] Họ tên) → khớp hồ sơ theo CCCD, rồi theo họ tên duy nhất.
   - sp_HR_NSN_DuAn_NhanVao / _ChoRa: hàng loạt, có XEM TRƯỚC; tuỳ chọn mở / khép đợt làm việc (qua sp_HR_NhanSu_DotLamViec có sẵn).
   - sp_HR_NSN_DuAn_Lo / _HoanTac: các lần nhận vào / cho ra, hoàn tác cả lần.
   CREATE OR ALTER / ALTER thêm cột có điều kiện — y hệt DEV + PROD. Script không ghi dữ liệu.
   ===================================================================================================================== */
IF COL_LENGTH('dbo.HR_NHANSU_DUAN', 'HinhThucTra') IS NULL ALTER TABLE dbo.HR_NHANSU_DUAN ADD HinhThucTra VARCHAR(10) NULL;
IF COL_LENGTH('dbo.HR_NHANSU_DUAN', 'DonGia') IS NULL ALTER TABLE dbo.HR_NHANSU_DUAN ADD DonGia DECIMAL(18,0) NULL;
IF COL_LENGTH('dbo.HR_NHANSU_DUAN', 'VaiTro') IS NULL ALTER TABLE dbo.HR_NHANSU_DUAN ADD VaiTro NVARCHAR(200) NULL;
IF COL_LENGTH('dbo.HR_NHANSU_DUAN', 'LoGan') IS NULL ALTER TABLE dbo.HR_NHANSU_DUAN ADD LoGan UNIQUEIDENTIFIER NULL;
IF COL_LENGTH('dbo.HR_NHANSU_DUAN', 'LoRa') IS NULL ALTER TABLE dbo.HR_NHANSU_DUAN ADD LoRa UNIQUEIDENTIFIER NULL;
IF COL_LENGTH('dbo.HR_NHANSU_DUAN', 'DotMoId') IS NULL ALTER TABLE dbo.HR_NHANSU_DUAN ADD DotMoId UNIQUEIDENTIFIER NULL;
IF COL_LENGTH('dbo.HR_NHANSU_DUAN', 'DotNghiId') IS NULL ALTER TABLE dbo.HR_NHANSU_DUAN ADD DotNghiId UNIQUEIDENTIFIER NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_NHANSU_DUAN_DuAn' AND object_id = OBJECT_ID('dbo.HR_NHANSU_DUAN'))
    CREATE INDEX IX_HR_NHANSU_DUAN_DuAn ON dbo.HR_NHANSU_DUAN (DuAnId, NhanSuId) INCLUDE (TuNgay, DenNgay, IsDeleted);
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_DuAn_NhanLuc
    @iDuAnId UNIQUEIDENTIFIER, @iTrangThai VARCHAR(10) = 'DANGLAM'   -- DANGLAM | DARA | TATCA
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId) THROW 52231, N'Không tìm thấy dự án.', 1;
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE), @ymNay INT = YEAR(GETDATE()) * 12 + MONTH(GETDATE());
    -- gắn trực tiếp (dòng mới nhất mỗi người)
    SELECT g.NhanSuId, g.Id GanId, g.TuNgay, g.DenNgay, g.HinhThucTra, g.DonGia, g.VaiTro, g.GhiChu
    INTO #g FROM (SELECT *, ROW_NUMBER() OVER (PARTITION BY NhanSuId ORDER BY CASE WHEN DenNgay IS NULL THEN 0 ELSE 1 END, TuNgay DESC) rn
                  FROM dbo.HR_NHANSU_DUAN WHERE DuAnId = @iDuAnId AND IsDeleted = 0) g WHERE g.rn = 1;
    -- chi trả thời vụ
    SELECT c.NhanSuId, MIN(c.Nam * 12 + c.Thang - 1) ymDau, MAX(c.Nam * 12 + c.Thang - 1) ymCuoi, COUNT(DISTINCT c.Nam * 12 + c.Thang) SoThang, SUM(c.ThucNhan) TongChi
    INTO #c FROM dbo.HR_THOIVU_CHITRA c WHERE c.DuAnId = @iDuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NhanSuId IS NOT NULL GROUP BY c.NhanSuId;
    -- phân công tài khoản
    SELECT DISTINCT k.NhanSuId INTO #p FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU pc JOIN dbo.TAIKHOAN k ON k.Id = pc.NhanSuId
    WHERE pc.DuAnId = @iDuAnId AND ISNULL(pc.IsDeleted, 0) = 0 AND k.NhanSuId IS NOT NULL;
    SELECT Id INTO #ai FROM (SELECT NhanSuId Id FROM #g UNION SELECT NhanSuId FROM #c UNION SELECT NhanSuId FROM #p) u;

    SELECT CAST(t.Id AS VARCHAR(36)) Id, t.HoTen, t.MaNhanSu, t.CCCD, t.LoaiNhanVienId, dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) Khoi,
           CAST(ISNULL(lam.CoLam, 0) AS BIT) DangLamCongTy,
           CONVERT(VARCHAR(10), g.TuNgay, 23) GanTu, CONVERT(VARCHAR(10), g.DenNgay, 23) GanDen, CAST(g.GanId AS VARCHAR(36)) GanId,
           g.HinhThucTra, g.DonGia, g.VaiTro,
           CASE WHEN c.ymDau IS NULL THEN NULL ELSE CONCAT(c.ymDau % 12 + 1, '/', c.ymDau / 12) END ChiTu,
           CASE WHEN c.ymCuoi IS NULL THEN NULL ELSE CONCAT(c.ymCuoi % 12 + 1, '/', c.ymCuoi / 12) END ChiDen,
           c.SoThang, c.TongChi, CAST(CASE WHEN p.NhanSuId IS NULL THEN 0 ELSE 1 END AS BIT) CoPhanCong,
           CAST(CASE WHEN (g.GanId IS NOT NULL AND (g.DenNgay IS NULL OR g.DenNgay >= @HomNay))
                       OR (g.GanId IS NULL AND (p.NhanSuId IS NOT NULL OR c.ymCuoi >= @ymNay - 3)) THEN 1 ELSE 0 END AS BIT) DangODuAn,
           (SELECT COUNT(DISTINCT x.DuAnId) FROM dbo.HR_NHANSU_DUAN x WHERE x.NhanSuId = t.Id AND x.DuAnId <> @iDuAnId AND x.IsDeleted = 0
              AND (x.DenNgay IS NULL OR x.DenNgay >= @HomNay)) SoDuAnKhac,
           CONCAT_WS(N' · ',
               CASE WHEN ISNULL(lam.CoLam, 0) = 0 AND g.GanId IS NOT NULL AND (g.DenNgay IS NULL OR g.DenNgay >= @HomNay) THEN N'Đã nghỉ công ty nhưng còn ở dự án' END,
               CASE WHEN g.GanId IS NULL AND c.NhanSuId IS NOT NULL THEN N'Có chi trả nhưng chưa ghi vào dự án' END,
               CASE WHEN ISNULL(lam.CoLam, 0) = 1 AND g.GanId IS NOT NULL AND g.DenNgay IS NULL AND g.TuNgay < DATEADD(MONTH, -3, @HomNay) AND ISNULL(c.ymCuoi, 0) < @ymNay - 3 AND dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) = 'THOIVU' THEN N'Thời vụ 3 tháng chưa chi trả' END,
               CASE WHEN NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NULL THEN N'Thiếu CCCD' END) CanhBao
    INTO #kq
    FROM #ai a JOIN dbo.THONGTINNHANSU t ON t.Id = a.Id AND ISNULL(t.IsDeleted, 0) = 0
    LEFT JOIN #g g ON g.NhanSuId = t.Id LEFT JOIN #c c ON c.NhanSuId = t.Id LEFT JOIN #p p ON p.NhanSuId = t.Id
    OUTER APPLY dbo.fn_HR_NhanSu_LamTrongKy(t.Id, @HomNay, @HomNay) lam;

    SELECT COUNT(*) Tong, SUM(CAST(DangODuAn AS INT)) DangO, SUM(1 - CAST(DangODuAn AS INT)) DaRa,
           SUM(CASE WHEN DangODuAn = 1 AND Khoi = 'THOIVU' THEN 1 ELSE 0 END) DangOThoiVu,
           SUM(CASE WHEN DangODuAn = 1 AND Khoi IN ('CHINHTHUC', 'CTV') THEN 1 ELSE 0 END) DangOTraLuong,
           SUM(CASE WHEN CanhBao <> N'' THEN 1 ELSE 0 END) CoCanhBao, SUM(ISNULL(TongChi, 0)) TongDaChi
    FROM #kq;
    SELECT * FROM #kq
    WHERE @iTrangThai = 'TATCA' OR (@iTrangThai = 'DANGLAM' AND DangODuAn = 1) OR (@iTrangThai = 'DARA' AND DangODuAn = 0) OR (@iTrangThai = 'CANHBAO' AND CanhBao <> N'')
    ORDER BY HoTen;
END
GO

/* Dán danh sách từ Excel: mỗi dòng «CCCD<tab>Họ tên» (hoặc chỉ họ tên) → khớp hồ sơ */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_DuAn_TimDanSach
    @iDanSach NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @d TABLE (Dong INT IDENTITY, Raw NVARCHAR(1000), CCCD NVARCHAR(50), HoTen NVARCHAR(255));
    INSERT @d (Raw) SELECT LTRIM(RTRIM(REPLACE(value, CHAR(13), ''))) FROM STRING_SPLIT(@iDanSach, CHAR(10)) WHERE LTRIM(RTRIM(REPLACE(value, CHAR(13), ''))) <> '';
    IF (SELECT COUNT(*) FROM @d) > 3000 THROW 52232, N'Mỗi lần tối đa 3.000 dòng.', 1;
    UPDATE @d SET CCCD = CASE WHEN CHARINDEX(CHAR(9), Raw) > 0 THEN LTRIM(RTRIM(LEFT(Raw, CHARINDEX(CHAR(9), Raw) - 1))) WHEN Raw NOT LIKE '%[^0-9 ]%' THEN REPLACE(Raw, ' ', '') END,
                  HoTen = CASE WHEN CHARINDEX(CHAR(9), Raw) > 0 THEN LTRIM(RTRIM(SUBSTRING(Raw, CHARINDEX(CHAR(9), Raw) + 1, 500))) WHEN Raw LIKE '%[^0-9 ]%' THEN Raw END;
    UPDATE @d SET HoTen = LTRIM(RTRIM(LEFT(HoTen, CHARINDEX(CHAR(9), HoTen) - 1))) WHERE CHARINDEX(CHAR(9), HoTen) > 0;   -- bỏ cột thừa
    UPDATE @d SET CCCD = NULLIF(REPLACE(CCCD, ' ', ''), '');
    SELECT d.Dong, d.CCCD, d.HoTen, CAST(m.Id AS VARCHAR(36)) Id, m.HoTenHoSo, m.MaNhanSu, m.Khoi, m.KhopTheo,
           CASE WHEN m.Id IS NULL THEN N'Chưa có hồ sơ — tạo mới ở «Hồ sơ nhân sự»' WHEN m.SoKhop > 1 THEN N'Trùng ' + CAST(m.SoKhop AS NVARCHAR(10)) + N' hồ sơ cùng tên — chọn tay'
                WHEN m.KhopTheo = 'TEN' AND d.CCCD IS NOT NULL THEN N'CCCD khác hồ sơ (' + ISNULL(m.CCCDHoSo, N'trống') + N')' END GhiChu
    FROM @d d
    OUTER APPLY (
        SELECT TOP 1 x.Id, x.HoTen HoTenHoSo, x.MaNhanSu, x.CCCD CCCDHoSo, dbo.fn_HR_NSN_KhoiCuaLoai(x.LoaiNhanVienId) Khoi, x.KhopTheo, x.SoKhop
        FROM (
            SELECT t.Id, t.HoTen, t.MaNhanSu, t.CCCD, t.LoaiNhanVienId, 'CCCD' KhopTheo, 1 SoKhop, 0 UuTien
            FROM dbo.THONGTINNHANSU t WHERE d.CCCD IS NOT NULL AND ISNULL(t.IsDeleted, 0) = 0 AND REPLACE(t.CCCD, ' ', '') = d.CCCD
            UNION ALL
            SELECT t.Id, t.HoTen, t.MaNhanSu, t.CCCD, t.LoaiNhanVienId, 'TEN', COUNT(*) OVER (), 1
            FROM dbo.THONGTINNHANSU t WHERE d.HoTen IS NOT NULL AND ISNULL(t.IsDeleted, 0) = 0
              AND LTRIM(RTRIM(t.HoTen)) COLLATE Vietnamese_CI_AI = d.HoTen COLLATE Vietnamese_CI_AI
        ) x ORDER BY x.UuTien
    ) m
    ORDER BY d.Dong;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_DuAn_NhanVao
    @iUserName VARCHAR(256), @iDuAnId UNIQUEIDENTIFIER, @iIds NVARCHAR(MAX), @iTuNgay DATE,
    @iHinhThuc VARCHAR(10) = NULL, @iDonGia DECIMAL(18,0) = NULL, @iVaiTro NVARCHAR(200) = NULL, @iGhiChu NVARCHAR(500) = NULL,
    @iMoDot BIT = 0, @iChiXem BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND ISNULL(IsDeleted, 0) = 0) THROW 52233, N'Dự án không tồn tại hoặc đã xoá.', 1;
    IF @iTuNgay IS NULL THROW 52234, N'Chọn ngày vào dự án.', 1;
    IF @iHinhThuc IS NOT NULL AND @iHinhThuc NOT IN ('KHOAN', 'NGAY', 'THANG', 'TRONGOI') THROW 52235, N'Hình thức trả không hợp lệ.', 1;
    DECLARE @ds TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @ds SELECT DISTINCT TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) FROM STRING_SPLIT(@iIds, ',') WHERE TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) IS NOT NULL;
    DELETE d FROM @ds d WHERE NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU t WHERE t.Id = d.Id AND ISNULL(t.IsDeleted, 0) = 0);
    IF NOT EXISTS (SELECT 1 FROM @ds) THROW 52236, N'Chưa chọn nhân sự.', 1;
    IF (SELECT COUNT(*) FROM @ds) > 3000 THROW 52237, N'Mỗi lần tối đa 3.000 người.', 1;
    SELECT d.Id, CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DUAN g WHERE g.NhanSuId = d.Id AND g.DuAnId = @iDuAnId AND g.IsDeleted = 0 AND (g.DenNgay IS NULL OR g.DenNgay >= @iTuNgay)) THEN 1 ELSE 0 END AS BIT) DaO,
           CAST(ISNULL((SELECT CoLam FROM dbo.fn_HR_NhanSu_LamTrongKy(d.Id, @iTuNgay, @iTuNgay)), 0) AS BIT) DangLam,
           (SELECT MAX(ISNULL(z.DenNgay, '9999-12-31')) FROM dbo.HR_NHANSU_DOTLAMVIEC z WHERE z.NhanSuId = d.Id AND z.IsDeleted = 0) CuoiDot
    INTO #x FROM @ds d;
    IF @iChiXem = 1
    BEGIN
        SELECT COUNT(*) SoChon, SUM(CASE WHEN DaO = 0 THEN 1 ELSE 0 END) SoNhan, SUM(CAST(DaO AS INT)) SoDaO,
               SUM(CASE WHEN DaO = 0 AND DangLam = 0 THEN 1 ELSE 0 END) SoChuaCoDot,
               SUM(CASE WHEN DaO = 0 AND DangLam = 0 AND (CuoiDot IS NULL OR CuoiDot < @iTuNgay) THEN 1 ELSE 0 END) SoMoDotDuoc,
               (SELECT COUNT(*) FROM #x x WHERE x.DaO = 0 AND EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DUAN g WHERE g.NhanSuId = x.Id AND g.DuAnId <> @iDuAnId AND g.IsDeleted = 0 AND (g.DenNgay IS NULL OR g.DenNgay >= @iTuNgay))) SoDangODuAnKhac
        FROM #x;
        RETURN;
    END
    DECLARE @lo UNIQUEIDENTIFIER = NEWID(), @ns UNIQUEIDENTIFIER, @j NVARCHAR(MAX), @dot UNIQUEIDENTIFIER, @nMo INT = 0, @nLoiDot INT = 0;
    DECLARE @rac TABLE (Json NVARCHAR(MAX));
    INSERT dbo.HR_NHANSU_DUAN (NhanSuId, DuAnId, TuNgay, GhiChu, NguoiTao, HinhThucTra, DonGia, VaiTro, LoGan)
    SELECT Id, @iDuAnId, @iTuNgay, @iGhiChu, @iUserName, @iHinhThuc, @iDonGia, @iVaiTro, @lo FROM #x WHERE DaO = 0;
    DECLARE @nGan INT = @@ROWCOUNT;
    IF @iMoDot = 1   -- người chưa có đợt đang làm tại ngày vào → mở đợt thời vụ (SP có sẵn); lỗi người nào báo người đó
    BEGIN
        DECLARE cr CURSOR LOCAL FAST_FORWARD FOR SELECT Id FROM #x WHERE DaO = 0 AND DangLam = 0 AND (CuoiDot IS NULL OR CuoiDot < @iTuNgay);
        OPEN cr; FETCH NEXT FROM cr INTO @ns;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            BEGIN TRY
                SET @j = (SELECT NhanSuId = @ns, HanhDong = 'VAOLAI', Ngay = CONVERT(VARCHAR(10), @iTuNgay, 23),
                                 LyDo = N'Vào dự án ' + (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                INSERT @rac EXEC dbo.sp_HR_NhanSu_DotLamViec @ThamSo = @j, @Nguoi = @iUserName;
                SET @dot = (SELECT TOP 1 Id FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE NhanSuId = @ns AND IsDeleted = 0 AND TuNgay = @iTuNgay AND DenNgay IS NULL ORDER BY NgayTao DESC);
                UPDATE dbo.HR_NHANSU_DUAN SET DotMoId = @dot WHERE LoGan = @lo AND NhanSuId = @ns;
                SET @nMo += 1;
            END TRY
            BEGIN CATCH IF XACT_STATE() <> 0 ROLLBACK; SET @nLoiDot += 1; END CATCH
            FETCH NEXT FROM cr INTO @ns;
        END
        CLOSE cr; DEALLOCATE cr;
    END
    SELECT CAST(@lo AS VARCHAR(36)) Lo, @nGan SoNhan, (SELECT COUNT(*) FROM #x WHERE DaO = 1) SoDaO, @nMo SoMoDot, @nLoiDot SoLoiDot;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_DuAn_ChoRa
    @iUserName VARCHAR(256), @iDuAnId UNIQUEIDENTIFIER, @iIds NVARCHAR(MAX), @iDenNgay DATE, @iGhiChu NVARCHAR(500) = NULL,
    @iGhiNghi BIT = 0, @iChiXem BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    IF @iDenNgay IS NULL THROW 52238, N'Chọn ngày rời dự án (ngày làm cuối).', 1;
    DECLARE @ds TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @ds SELECT DISTINCT TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) FROM STRING_SPLIT(@iIds, ',') WHERE TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) IS NOT NULL;
    SELECT g.Id GanId, g.NhanSuId, g.TuNgay,
           CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DUAN x WHERE x.NhanSuId = g.NhanSuId AND x.DuAnId <> @iDuAnId AND x.IsDeleted = 0 AND (x.DenNgay IS NULL OR x.DenNgay > @iDenNgay)) THEN 1 ELSE 0 END AS BIT) ConDuAnKhac,
           (SELECT TOP 1 z.Id FROM dbo.HR_NHANSU_DOTLAMVIEC z WHERE z.NhanSuId = g.NhanSuId AND z.IsDeleted = 0 AND z.DenNgay IS NULL AND z.TuNgay <= @iDenNgay ORDER BY z.TuNgay DESC) DotMo
    INTO #x FROM dbo.HR_NHANSU_DUAN g JOIN @ds d ON d.Id = g.NhanSuId
    WHERE g.DuAnId = @iDuAnId AND g.IsDeleted = 0 AND (g.DenNgay IS NULL OR g.DenNgay > @iDenNgay) AND g.TuNgay <= @iDenNgay;
    IF @iChiXem = 1
    BEGIN
        SELECT (SELECT COUNT(*) FROM @ds) SoChon, COUNT(*) SoRa, (SELECT COUNT(*) FROM @ds) - COUNT(*) SoKhongODuAn,
               SUM(CAST(ConDuAnKhac AS INT)) SoConDuAnKhac,
               SUM(CASE WHEN ConDuAnKhac = 0 AND DotMo IS NOT NULL THEN 1 ELSE 0 END) SoGhiNghiDuoc
        FROM #x;
        RETURN;
    END
    IF NOT EXISTS (SELECT 1 FROM #x) THROW 52239, N'Không ai đang ở dự án tại ngày đó.', 1;
    DECLARE @lo UNIQUEIDENTIFIER = NEWID(), @ns UNIQUEIDENTIFIER, @dot UNIQUEIDENTIFIER, @j NVARCHAR(MAX), @nNghi INT = 0, @nLoi INT = 0;
    DECLARE @rac TABLE (Json NVARCHAR(MAX));
    UPDATE g SET DenNgay = @iDenNgay, LoRa = @lo, GhiChu = CASE WHEN @iGhiChu IS NULL THEN g.GhiChu ELSE CONCAT_WS(N' · ', g.GhiChu, @iGhiChu) END
    FROM dbo.HR_NHANSU_DUAN g JOIN #x x ON x.GanId = g.Id;
    DECLARE @nRa INT = @@ROWCOUNT;
    IF @iGhiNghi = 1   -- không còn dự án nào khác → khép đợt làm việc (SP có sẵn)
    BEGIN
        DECLARE cr CURSOR LOCAL FAST_FORWARD FOR SELECT NhanSuId, DotMo FROM #x WHERE ConDuAnKhac = 0 AND DotMo IS NOT NULL;
        OPEN cr; FETCH NEXT FROM cr INTO @ns, @dot;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            BEGIN TRY
                SET @j = (SELECT NhanSuId = @ns, HanhDong = 'NGHI', Ngay = CONVERT(VARCHAR(10), @iDenNgay, 23),
                                 LyDo = N'Hết việc dự án ' + (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                INSERT @rac EXEC dbo.sp_HR_NhanSu_DotLamViec @ThamSo = @j, @Nguoi = @iUserName;
                UPDATE dbo.HR_NHANSU_DUAN SET DotNghiId = @dot WHERE LoRa = @lo AND NhanSuId = @ns;
                SET @nNghi += 1;
            END TRY
            BEGIN CATCH IF XACT_STATE() <> 0 ROLLBACK; SET @nLoi += 1; END CATCH
            FETCH NEXT FROM cr INTO @ns, @dot;
        END
        CLOSE cr; DEALLOCATE cr;
    END
    SELECT CAST(@lo AS VARCHAR(36)) Lo, @nRa SoRa, @nNghi SoGhiNghi, @nLoi SoLoiGhiNghi;
END
GO

/* Các lần nhận vào / cho ra gần đây */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_DuAn_Lo
    @iDuAnId UNIQUEIDENTIFIER = NULL, @iSo INT = 40
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP (@iSo) * FROM (
        SELECT 'VAO' Loai, CAST(LoGan AS VARCHAR(36)) Lo, MIN(d.MaDuAn) MaDuAn, MIN(g.TuNgay) Ngay, MIN(g.NgayTao) ThoiDiem, MIN(g.NguoiTao) Nguoi,
               COUNT(*) SoNguoi, SUM(CASE WHEN g.IsDeleted = 1 THEN 1 ELSE 0 END) SoDaHoanTac, SUM(CASE WHEN g.DotMoId IS NOT NULL THEN 1 ELSE 0 END) SoDot
        FROM dbo.HR_NHANSU_DUAN g JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = g.DuAnId
        WHERE g.LoGan IS NOT NULL AND (@iDuAnId IS NULL OR g.DuAnId = @iDuAnId) GROUP BY g.LoGan
        UNION ALL
        SELECT 'RA', CAST(LoRa AS VARCHAR(36)), MIN(d.MaDuAn), MIN(g.DenNgay), MAX(g.NgayXoa), NULL,
               COUNT(*), SUM(CASE WHEN g.DenNgay IS NULL THEN 1 ELSE 0 END), SUM(CASE WHEN g.DotNghiId IS NOT NULL THEN 1 ELSE 0 END)
        FROM dbo.HR_NHANSU_DUAN g JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = g.DuAnId
        WHERE g.LoRa IS NOT NULL AND (@iDuAnId IS NULL OR g.DuAnId = @iDuAnId) GROUP BY g.LoRa
    ) u ORDER BY ISNULL(ThoiDiem, Ngay) DESC;
END
GO

/* Hoàn tác 1 lần: VAO → xoá gắn + xoá đợt đã mở (nếu vẫn là đợt cuối, đang mở); RA → mở lại gắn + mở lại đợt đã khép (nếu chưa có đợt sau) */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_DuAn_HoanTac
    @iUserName VARCHAR(256), @iLo UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @rac TABLE (Json NVARCHAR(MAX));
    DECLARE @ns UNIQUEIDENTIFIER, @dot UNIQUEIDENTIFIER, @gan UNIQUEIDENTIFIER, @j NVARCHAR(MAX), @tu DATE, @lam INT = 0, @bo INT = 0;
    IF EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DUAN WHERE LoGan = @iLo AND IsDeleted = 0)
    BEGIN
        DECLARE c1 CURSOR LOCAL FAST_FORWARD FOR SELECT Id, NhanSuId, DotMoId FROM dbo.HR_NHANSU_DUAN WHERE LoGan = @iLo AND IsDeleted = 0;
        OPEN c1; FETCH NEXT FROM c1 INTO @gan, @ns, @dot;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            BEGIN TRY
                BEGIN TRAN;
                    IF @dot IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE Id = @dot AND IsDeleted = 0 AND DenNgay IS NULL)
                       AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DOTLAMVIEC z WHERE z.NhanSuId = @ns AND z.IsDeleted = 0 AND z.Id <> @dot AND z.TuNgay > (SELECT TuNgay FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE Id = @dot))
                    BEGIN
                        SET @j = (SELECT NhanSuId = @ns, HanhDong = 'XOA', DotId = CAST(@dot AS VARCHAR(36)) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                        INSERT @rac EXEC dbo.sp_HR_NhanSu_DotLamViec @ThamSo = @j, @Nguoi = @iUserName;
                    END
                    UPDATE dbo.HR_NHANSU_DUAN SET IsDeleted = 1, NguoiXoa = @iUserName, NgayXoa = GETDATE() WHERE Id = @gan;
                COMMIT; SET @lam += 1;
            END TRY
            BEGIN CATCH IF XACT_STATE() <> 0 ROLLBACK; SET @bo += 1; END CATCH
            FETCH NEXT FROM c1 INTO @gan, @ns, @dot;
        END
        CLOSE c1; DEALLOCATE c1;
    END
    ELSE IF EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DUAN WHERE LoRa = @iLo AND IsDeleted = 0 AND DenNgay IS NOT NULL)
    BEGIN
        DECLARE c2 CURSOR LOCAL FAST_FORWARD FOR SELECT Id, NhanSuId, DotNghiId FROM dbo.HR_NHANSU_DUAN WHERE LoRa = @iLo AND IsDeleted = 0 AND DenNgay IS NOT NULL;
        OPEN c2; FETCH NEXT FROM c2 INTO @gan, @ns, @dot;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            BEGIN TRY
                BEGIN TRAN;
                    IF @dot IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DOTLAMVIEC z WHERE z.NhanSuId = @ns AND z.IsDeleted = 0 AND z.Id <> @dot
                                                         AND z.TuNgay > (SELECT TuNgay FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE Id = @dot))
                    BEGIN
                        SET @tu = (SELECT TuNgay FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE Id = @dot);
                        SET @j = (SELECT NhanSuId = @ns, HanhDong = 'SUA', DotId = CAST(@dot AS VARCHAR(36)), TuNgay = CONVERT(VARCHAR(10), @tu, 23) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                        INSERT @rac EXEC dbo.sp_HR_NhanSu_DotLamViec @ThamSo = @j, @Nguoi = @iUserName;
                    END
                    UPDATE dbo.HR_NHANSU_DUAN SET DenNgay = NULL, LoRa = NULL, DotNghiId = NULL WHERE Id = @gan;
                COMMIT; SET @lam += 1;
            END TRY
            BEGIN CATCH IF XACT_STATE() <> 0 ROLLBACK; SET @bo += 1; END CATCH
            FETCH NEXT FROM c2 INTO @gan, @ns, @dot;
        END
        CLOSE c2; DEALLOCATE c2;
    END
    ELSE THROW 52240, N'Không có gì để hoàn tác.', 1;
    SELECT @lam SoHoanTac, @bo SoLoi;
END
GO
