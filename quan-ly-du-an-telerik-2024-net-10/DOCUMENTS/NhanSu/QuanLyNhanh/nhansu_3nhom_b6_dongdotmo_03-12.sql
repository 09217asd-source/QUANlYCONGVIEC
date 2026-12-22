/* =====================================================================================================================
   03/12/2026 — QUẢN LÝ 3 NHÓM · BƯỚC 6: ĐÓNG ĐỢT LÀM VIỆC MỞ SAI (người dùng xem trước + chọn + xác nhận; hoàn tác được)
   Bối cảnh PROD: lần nhập hồ sơ 02/12 mở thêm đợt «hoso» từ 02/12/2026 cho 236 thời vụ đã có đợt thật (theo tháng chi trả) và đã nghỉ
   → hệ thống coi họ đang làm (người dùng xác nhận: KHÔNG đang làm).
   Đối tượng: đợt ĐANG MỞ, nguồn @iNguon (mặc định 'hoso'), người thời vụ, có đợt trước đã khép; từ ngày đợt mở đến nay KHÔNG có tiền
   (chi trả thời vụ / lương khoán / bảng lương / chuyển khoản) và KHÔNG đang gắn dự án.
   Đóng = xoá tạm đợt mở qua sp_HR_NhanSu_DotLamViec 'XOA' (SP có sẵn: đồng bộ hồ sơ còn làm / ngày nghỉ theo đợt cuối, lưu vết).
   Hoàn tác = mở lại đợt (IsDeleted = 0) rồi 'SUA' cùng ngày để đồng bộ. Vết: HR_NHANSU_DONGDOT. CREATE OR ALTER — y hệt DEV + PROD.
   ===================================================================================================================== */
IF OBJECT_ID('dbo.HR_NHANSU_DONGDOT') IS NULL
CREATE TABLE dbo.HR_NHANSU_DONGDOT (
    Id BIGINT IDENTITY(1,1) PRIMARY KEY,
    LoDong UNIQUEIDENTIFIER NOT NULL, NhanSuId UNIQUEIDENTIFIER NOT NULL, DotId UNIQUEIDENTIFIER NOT NULL, TuNgay DATE NOT NULL,
    LyDo NVARCHAR(500) NULL, NguoiTao VARCHAR(256) NULL, NgayTao DATETIME NOT NULL DEFAULT GETDATE(),
    DaHoanTac BIT NOT NULL DEFAULT 0, NguoiHoanTac VARCHAR(256) NULL, NgayHoanTac DATETIME NULL
);
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_DongDotMo
    @iUserName VARCHAR(256), @iIds NVARCHAR(MAX) = NULL, @iNguon VARCHAR(20) = 'hoso', @iChiXem BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SELECT NhanSuId, MAX(ym) ymCuoi INTO #tien FROM (
        SELECT NhanSuId, Nam * 12 + Thang - 1 ym FROM dbo.HR_THOIVU_CHITRA WHERE ISNULL(IsDeleted, 0) = 0 AND NhanSuId IS NOT NULL AND ISNULL(ThucNhan, 0) <> 0
        UNION ALL SELECT NhanSuId, Nam * 12 + Thang - 1 FROM dbo.HR_LUONGKHOAN_THANG WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(TongThucLanh, 0) <> 0
        UNION ALL SELECT NhanSuId, Nam * 12 + Thang - 1 FROM dbo.HR_BANGLUONG_THANG WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(ThucLinh, 0) <> 0
        UNION ALL SELECT NhanSuId, Nam * 12 + Thang - 1 FROM dbo.HR_TRALUONG_THANG WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(SoTien, 0) <> 0
    ) u GROUP BY NhanSuId;
    SELECT t.Id NhanSuId, t.HoTen, t.MaNhanSu, d.Id DotId, d.TuNgay, tr.TuNgay TruocTu, tr.DenNgay TruocDen,
           CASE WHEN m.ymCuoi IS NULL THEN NULL ELSE DATEFROMPARTS(m.ymCuoi / 12, m.ymCuoi % 12 + 1, 1) END ThangTienCuoi
    INTO #x
    FROM dbo.HR_NHANSU_DOTLAMVIEC d JOIN dbo.THONGTINNHANSU t ON t.Id = d.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0
    CROSS APPLY (SELECT TOP 1 z.TuNgay, z.DenNgay FROM dbo.HR_NHANSU_DOTLAMVIEC z WHERE z.NhanSuId = d.NhanSuId AND z.IsDeleted = 0 AND z.Id <> d.Id AND z.DenNgay IS NOT NULL AND z.DenNgay < d.TuNgay ORDER BY z.TuNgay DESC) tr
    LEFT JOIN #tien m ON m.NhanSuId = t.Id
    WHERE d.IsDeleted = 0 AND d.DenNgay IS NULL AND d.Nguon = @iNguon
      AND dbo.fn_HR_NSN_KhoiCuaLoai(ISNULL(d.LoaiNhanVienId, t.LoaiNhanVienId)) = 'THOIVU'
      AND ISNULL(m.ymCuoi, 0) < YEAR(d.TuNgay) * 12 + MONTH(d.TuNgay) - 1                       -- không có tiền từ tháng đợt mở
      AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DUAN g WHERE g.NhanSuId = d.NhanSuId AND g.IsDeleted = 0 AND (g.DenNgay IS NULL OR g.DenNgay >= d.TuNgay))
      AND (@iIds IS NULL OR t.Id IN (SELECT TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) FROM STRING_SPLIT(@iIds, ',')));

    IF @iChiXem = 1
    BEGIN
        SELECT COUNT(*) SoNguoi FROM #x;
        SELECT CAST(NhanSuId AS VARCHAR(36)) Id, HoTen, MaNhanSu, CONVERT(VARCHAR(10), TuNgay, 23) DotMoTu,
               CONVERT(VARCHAR(10), TruocTu, 23) DotTruocTu, CONVERT(VARCHAR(10), TruocDen, 23) DotTruocDen, CONVERT(VARCHAR(10), ThangTienCuoi, 23) ThangTienCuoi
        FROM #x ORDER BY HoTen;
        RETURN;
    END
    IF @iIds IS NULL THROW 52261, N'Chọn người cần đóng đợt.', 1;

    DECLARE @lo UNIQUEIDENTIFIER = NEWID(), @ns UNIQUEIDENTIFIER, @dot UNIQUEIDENTIFIER, @tu DATE, @j NVARCHAR(MAX), @msg NVARCHAR(2000);
    DECLARE @rac TABLE (Json NVARCHAR(MAX));
    DECLARE @kq TABLE (NhanSuId UNIQUEIDENTIFIER, ThanhCong BIT, Loi NVARCHAR(2000));
    DECLARE cr CURSOR LOCAL FAST_FORWARD FOR SELECT NhanSuId, DotId, TuNgay FROM #x ORDER BY HoTen;
    OPEN cr; FETCH NEXT FROM cr INTO @ns, @dot, @tu;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        BEGIN TRY
            BEGIN TRAN;
                SET @j = (SELECT NhanSuId = @ns, HanhDong = 'XOA', DotId = CAST(@dot AS VARCHAR(36)) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                INSERT @rac EXEC dbo.sp_HR_NhanSu_DotLamViec @ThamSo = @j, @Nguoi = @iUserName;
                INSERT dbo.HR_NHANSU_DONGDOT (LoDong, NhanSuId, DotId, TuNgay, LyDo, NguoiTao)
                VALUES (@lo, @ns, @dot, @tu, N'Đợt mở do nhập hồ sơ, không còn làm (không có tiền, không gắn dự án)', @iUserName);
            COMMIT;
            INSERT @rac EXEC dbo.sp_HR_NhanSu_LuuVet @NhanSuId = @ns, @Nguoi = @iUserName, @Nguon = N'Đóng đợt mở sai';
            INSERT @kq VALUES (@ns, 1, NULL);
        END TRY
        BEGIN CATCH
            IF XACT_STATE() <> 0 ROLLBACK;
            SET @msg = ERROR_MESSAGE(); INSERT @kq VALUES (@ns, 0, @msg);
        END CATCH
        FETCH NEXT FROM cr INTO @ns, @dot, @tu;
    END
    CLOSE cr; DEALLOCATE cr;
    SELECT CAST(@lo AS VARCHAR(36)) LoDong, (SELECT COUNT(*) FROM @kq) SoChon, (SELECT COUNT(*) FROM @kq WHERE ThanhCong = 1) SoThanhCong, (SELECT COUNT(*) FROM @kq WHERE ThanhCong = 0) SoLoi;
    SELECT CAST(k.NhanSuId AS VARCHAR(36)) Id, t.HoTen, k.Loi FROM @kq k JOIN dbo.THONGTINNHANSU t ON t.Id = k.NhanSuId WHERE k.ThanhCong = 0;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_DongDotMo_Ds
    @iSo INT = 30
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP (@iSo) CAST(LoDong AS VARCHAR(36)) LoDong, MIN(NgayTao) NgayTao, MIN(NguoiTao) NguoiTao, COUNT(*) SoNguoi, SUM(CAST(DaHoanTac AS INT)) SoDaHoanTac
    FROM dbo.HR_NHANSU_DONGDOT GROUP BY LoDong ORDER BY MIN(NgayTao) DESC;
END
GO

/* Hoàn tác: mở lại đợt đã xoá tạm (chỉ khi chưa có đợt khác chồng thời gian) rồi đồng bộ hồ sơ qua 'SUA' */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_DongDotMo_HoanTac
    @iUserName VARCHAR(256), @iLoDong UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DONGDOT WHERE LoDong = @iLoDong AND DaHoanTac = 0) THROW 52262, N'Không có gì để hoàn tác.', 1;
    DECLARE @rac TABLE (Json NVARCHAR(MAX));
    DECLARE @id BIGINT, @ns UNIQUEIDENTIFIER, @dot UNIQUEIDENTIFIER, @tu DATE, @j NVARCHAR(MAX), @lam INT = 0, @bo INT = 0;
    DECLARE cr CURSOR LOCAL FAST_FORWARD FOR SELECT Id, NhanSuId, DotId, TuNgay FROM dbo.HR_NHANSU_DONGDOT WHERE LoDong = @iLoDong AND DaHoanTac = 0 ORDER BY Id DESC;
    OPEN cr; FETCH NEXT FROM cr INTO @id, @ns, @dot, @tu;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        BEGIN TRY
            IF EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE NhanSuId = @ns AND IsDeleted = 0 AND Id <> @dot AND ISNULL(DenNgay, '9999-12-31') >= @tu)
                THROW 52263, N'Đã có đợt làm việc khác từ ngày đó — không mở lại được.', 1;
            BEGIN TRAN;
                UPDATE dbo.HR_NHANSU_DOTLAMVIEC SET IsDeleted = 0, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @dot;
                SET @j = (SELECT NhanSuId = @ns, HanhDong = 'SUA', DotId = CAST(@dot AS VARCHAR(36)), TuNgay = CONVERT(VARCHAR(10), @tu, 23) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                INSERT @rac EXEC dbo.sp_HR_NhanSu_DotLamViec @ThamSo = @j, @Nguoi = @iUserName;
                UPDATE dbo.HR_NHANSU_DONGDOT SET DaHoanTac = 1, NguoiHoanTac = @iUserName, NgayHoanTac = GETDATE() WHERE Id = @id;
            COMMIT; SET @lam += 1;
        END TRY
        BEGIN CATCH IF XACT_STATE() <> 0 ROLLBACK; SET @bo += 1; END CATCH
        FETCH NEXT FROM cr INTO @id, @ns, @dot, @tu;
    END
    CLOSE cr; DEALLOCATE cr;
    SELECT @lam SoHoanTac, @bo SoLoi;
END
GO
