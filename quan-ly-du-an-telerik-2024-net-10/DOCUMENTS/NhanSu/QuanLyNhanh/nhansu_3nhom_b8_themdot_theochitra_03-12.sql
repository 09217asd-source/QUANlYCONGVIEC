/* =====================================================================================================================
   03/12/2026 — QUẢN LÝ 3 NHÓM · BƯỚC 8: THÊM ĐỢT LÀM VIỆC CHO THÁNG CÓ CHI TRẢ THỜI VỤ MÀ KHÔNG NẰM TRONG ĐỢT NÀO
   (cảnh báo CHI_KHONG_DOT; người dùng xem trước + chọn + xác nhận; hoàn tác được)
   Các tháng liền nhau gộp thành 1 đợt: từ ngày 01 tháng đầu → cuối tháng cuối, loại thời vụ (9), đơn vị = đơn vị dự án chi trả
   (không có → đơn vị hồ sơ). Tháng không chồng đợt nào nên đợt mới không chồng. Chèn đợt (nguồn 'chitra') rồi gọi
   sp_HR_NhanSu_DotLamViec 'SUA' có sẵn (kiểm chồng đợt + đồng bộ hồ sơ + lưu vết). Hoàn tác = 'XOA'. Vết: HR_NHANSU_THEMDOT.
   NÊN CHẠY SAU «Rà ngày vào đợt» (tháng trước đợt đầu sẽ được lùi ngày thay vì thêm đợt). CREATE OR ALTER — y hệt DEV + PROD.
   ===================================================================================================================== */
IF OBJECT_ID('dbo.HR_NHANSU_THEMDOT') IS NULL
CREATE TABLE dbo.HR_NHANSU_THEMDOT (
    Id BIGINT IDENTITY(1,1) PRIMARY KEY,
    LoThem UNIQUEIDENTIFIER NOT NULL, NhanSuId UNIQUEIDENTIFIER NOT NULL, DotId UNIQUEIDENTIFIER NOT NULL,
    TuNgay DATE NOT NULL, DenNgay DATE NOT NULL, NguoiTao VARCHAR(256) NULL, NgayTao DATETIME NOT NULL DEFAULT GETDATE(),
    DaHoanTac BIT NOT NULL DEFAULT 0, NguoiHoanTac VARCHAR(256) NULL, NgayHoanTac DATETIME NULL
);
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_ThemDotTheoChiTra
    @iUserName VARCHAR(256), @iIds NVARCHAR(MAX) = NULL, @iChiXem BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    -- tháng có chi trả thời vụ (kèm đơn vị dự án lớn nhất tháng đó)
    SELECT c.NhanSuId, c.Nam * 12 + c.Thang - 1 ym, MAX(CAST(d.DonViId AS VARCHAR(36))) DonViDuAn, SUM(c.ThucNhan) Tien
    INTO #m FROM dbo.HR_THOIVU_CHITRA c JOIN dbo.THONGTINNHANSU t ON t.Id = c.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0
    LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NhanSuId IS NOT NULL AND ISNULL(c.ThucNhan, 0) <> 0
      AND (@iIds IS NULL OR c.NhanSuId IN (SELECT TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) FROM STRING_SPLIT(@iIds, ',')))
    GROUP BY c.NhanSuId, c.Nam * 12 + c.Thang - 1;
    -- bỏ tháng đã có đợt phủ (dù một phần)
    DELETE m FROM #m m WHERE EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DOTLAMVIEC z WHERE z.NhanSuId = m.NhanSuId AND z.IsDeleted = 0
        AND z.TuNgay <= EOMONTH(DATEFROMPARTS(m.ym / 12, m.ym % 12 + 1, 1)) AND ISNULL(z.DenNgay, '9999-12-31') >= DATEFROMPARTS(m.ym / 12, m.ym % 12 + 1, 1));
    -- gộp tháng liền nhau
    SELECT NhanSuId, MIN(ym) ymDau, MAX(ym) ymCuoi, COUNT(*) SoThang, SUM(Tien) Tien, MAX(DonViDuAn) DonViDuAn
    INTO #d FROM (SELECT *, ym - ROW_NUMBER() OVER (PARTITION BY NhanSuId ORDER BY ym) nhom FROM #m) x GROUP BY NhanSuId, nhom;

    IF @iChiXem = 1
    BEGIN
        SELECT COUNT(*) SoDot, COUNT(DISTINCT NhanSuId) SoNguoi, SUM(SoThang) SoThang FROM #d;
        SELECT CAST(d.NhanSuId AS VARCHAR(36)) Id, t.HoTen, t.MaNhanSu, CONVERT(VARCHAR(10), DATEFROMPARTS(d.ymDau / 12, d.ymDau % 12 + 1, 1), 23) TuNgay,
               CONVERT(VARCHAR(10), EOMONTH(DATEFROMPARTS(d.ymCuoi / 12, d.ymCuoi % 12 + 1, 1)), 23) DenNgay, d.SoThang, d.Tien,
               (SELECT STRING_AGG(CONVERT(VARCHAR(10), z.TuNgay, 103) + N'→' + ISNULL(CONVERT(VARCHAR(10), z.DenNgay, 103), N'nay'), N'; ') WITHIN GROUP (ORDER BY z.TuNgay)
                  FROM dbo.HR_NHANSU_DOTLAMVIEC z WHERE z.NhanSuId = d.NhanSuId AND z.IsDeleted = 0) DotHienCo
        FROM #d d JOIN dbo.THONGTINNHANSU t ON t.Id = d.NhanSuId ORDER BY t.HoTen, d.ymDau;
        RETURN;
    END
    IF @iIds IS NULL THROW 52281, N'Chọn người cần thêm đợt.', 1;

    DECLARE @lo UNIQUEIDENTIFIER = NEWID(), @ns UNIQUEIDENTIFIER, @tu DATE, @den DATE, @dv UNIQUEIDENTIFIER, @dot UNIQUEIDENTIFIER, @j NVARCHAR(MAX), @msg NVARCHAR(2000);
    DECLARE @rac TABLE (Json NVARCHAR(MAX));
    DECLARE @kq TABLE (NhanSuId UNIQUEIDENTIFIER, ThanhCong BIT, Loi NVARCHAR(2000));
    DECLARE cr CURSOR LOCAL FAST_FORWARD FOR
        SELECT d.NhanSuId, DATEFROMPARTS(d.ymDau / 12, d.ymDau % 12 + 1, 1), EOMONTH(DATEFROMPARTS(d.ymCuoi / 12, d.ymCuoi % 12 + 1, 1)), COALESCE(TRY_CAST(d.DonViDuAn AS UNIQUEIDENTIFIER), t.DonViId)
        FROM #d d JOIN dbo.THONGTINNHANSU t ON t.Id = d.NhanSuId ORDER BY d.NhanSuId, d.ymDau;
    OPEN cr; FETCH NEXT FROM cr INTO @ns, @tu, @den, @dv;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        BEGIN TRY
            BEGIN TRAN;
                SET @dot = NEWID();
                INSERT dbo.HR_NHANSU_DOTLAMVIEC (Id, NhanSuId, TuNgay, DenNgay, LoaiNhanVienId, DonViId, GhiChu, Nguon, NguoiTao, IsDeleted)
                VALUES (@dot, @ns, @tu, @den, 9, @dv, N'Theo chứng từ chi trả thời vụ', 'chitra', @iUserName, 0);
                SET @j = (SELECT NhanSuId = @ns, HanhDong = 'SUA', DotId = CAST(@dot AS VARCHAR(36)), TuNgay = CONVERT(VARCHAR(10), @tu, 23), DenNgay = CONVERT(VARCHAR(10), @den, 23),
                                 LyDo = N'Hết tháng chi trả' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                INSERT @rac EXEC dbo.sp_HR_NhanSu_DotLamViec @ThamSo = @j, @Nguoi = @iUserName;   -- kiểm chồng đợt + đồng bộ + lưu vết
                INSERT dbo.HR_NHANSU_THEMDOT (LoThem, NhanSuId, DotId, TuNgay, DenNgay, NguoiTao) VALUES (@lo, @ns, @dot, @tu, @den, @iUserName);
            COMMIT;
            INSERT @kq VALUES (@ns, 1, NULL);
        END TRY
        BEGIN CATCH
            IF XACT_STATE() <> 0 ROLLBACK;
            SET @msg = ERROR_MESSAGE(); INSERT @kq VALUES (@ns, 0, @msg);
        END CATCH
        FETCH NEXT FROM cr INTO @ns, @tu, @den, @dv;
    END
    CLOSE cr; DEALLOCATE cr;
    SELECT CAST(@lo AS VARCHAR(36)) LoThem, (SELECT COUNT(*) FROM @kq) SoDot, (SELECT COUNT(*) FROM @kq WHERE ThanhCong = 1) SoThanhCong, (SELECT COUNT(*) FROM @kq WHERE ThanhCong = 0) SoLoi;
    SELECT CAST(k.NhanSuId AS VARCHAR(36)) Id, t.HoTen, k.Loi FROM @kq k JOIN dbo.THONGTINNHANSU t ON t.Id = k.NhanSuId WHERE k.ThanhCong = 0;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_ThemDot_Ds
    @iSo INT = 30
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP (@iSo) CAST(LoThem AS VARCHAR(36)) LoThem, MIN(NgayTao) NgayTao, MIN(NguoiTao) NguoiTao, COUNT(*) SoDot, COUNT(DISTINCT NhanSuId) SoNguoi, SUM(CAST(DaHoanTac AS INT)) SoDaHoanTac
    FROM dbo.HR_NHANSU_THEMDOT GROUP BY LoThem ORDER BY MIN(NgayTao) DESC;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_ThemDot_HoanTac
    @iUserName VARCHAR(256), @iLoThem UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_THEMDOT WHERE LoThem = @iLoThem AND DaHoanTac = 0) THROW 52282, N'Không có gì để hoàn tác.', 1;
    DECLARE @rac TABLE (Json NVARCHAR(MAX));
    DECLARE @id BIGINT, @ns UNIQUEIDENTIFIER, @dot UNIQUEIDENTIFIER, @j NVARCHAR(MAX), @lam INT = 0, @bo INT = 0;
    DECLARE cr CURSOR LOCAL FAST_FORWARD FOR SELECT Id, NhanSuId, DotId FROM dbo.HR_NHANSU_THEMDOT WHERE LoThem = @iLoThem AND DaHoanTac = 0 ORDER BY Id DESC;
    OPEN cr; FETCH NEXT FROM cr INTO @id, @ns, @dot;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        BEGIN TRY
            BEGIN TRAN;
                IF EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE Id = @dot AND IsDeleted = 0)
                BEGIN
                    SET @j = (SELECT NhanSuId = @ns, HanhDong = 'XOA', DotId = CAST(@dot AS VARCHAR(36)) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                    INSERT @rac EXEC dbo.sp_HR_NhanSu_DotLamViec @ThamSo = @j, @Nguoi = @iUserName;
                END
                UPDATE dbo.HR_NHANSU_THEMDOT SET DaHoanTac = 1, NguoiHoanTac = @iUserName, NgayHoanTac = GETDATE() WHERE Id = @id;
            COMMIT; SET @lam += 1;
        END TRY
        BEGIN CATCH IF XACT_STATE() <> 0 ROLLBACK; SET @bo += 1; END CATCH
        FETCH NEXT FROM cr INTO @id, @ns, @dot;
    END
    CLOSE cr; DEALLOCATE cr;
    SELECT @lam SoHoanTac, @bo SoLoi;
END
GO
