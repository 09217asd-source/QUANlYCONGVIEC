/* =====================================================================================================================
   03/12/2026 — QUẢN LÝ 3 NHÓM NHÂN SỰ · BƯỚC 1: CHUYỂN NHÓM CÓ KIỂM SOÁT
   (thời vụ → chính thức / CTV «nhận vào trả lương», hoặc ngược lại «chuyển về thời vụ»; đổi giữa các loại khác cũng được)
   Dùng lại nguyên các SP có sẵn — KHÔNG sửa:
     sp_HR_NhanSu_DotLamViec NGHI (khép đợt đang làm tới ngày trước ngày chuyển) + VAOLAI (mở đợt mới với loại / đơn vị mới,
     ghi HR_NHANSU_DIENBIEN_LOAI theo ngày, đồng bộ hồ sơ, lưu vết HR_NHANSU_LICHSU) → lương / thâm niên / «còn làm trong kỳ» tự đúng theo ngày.
   Thêm: hồ sơ LoaiNhanVienId (+ phòng ban nếu chọn) ghi HR_NHANSU_SUANHANH_LS cùng 1 lô; bảng HR_NHANSU_CHUYENNHOM giữ vết từng người
   (đợt cũ / đợt mới / diễn biến loại) → «Hoàn tác» đưa về đúng như trước. Lịch sử chi trả thời vụ, bảng lương cũ giữ nguyên.
   Mỗi người 1 giao dịch: người lỗi (vd đợt hiện tại bắt đầu sau ngày chuyển) được báo, người khác vẫn chuyển.
   @iChiXem = 1: chỉ xem trước. CREATE OR ALTER — y hệt DEV + PROD. Script không ghi dữ liệu.
   ===================================================================================================================== */
IF OBJECT_ID('dbo.HR_NHANSU_CHUYENNHOM') IS NULL
CREATE TABLE dbo.HR_NHANSU_CHUYENNHOM (
    Id BIGINT IDENTITY(1,1) PRIMARY KEY,
    LoChuyen UNIQUEIDENTIFIER NOT NULL,        -- 1 lần bấm
    LoHoSo UNIQUEIDENTIFIER NULL,              -- lô HR_NHANSU_SUANHANH_LS (LoaiNhanVienId / PhongBanId)
    NhanSuId UNIQUEIDENTIFIER NOT NULL,
    LoaiCu INT NULL, LoaiMoi INT NOT NULL, NgayChuyen DATE NOT NULL,
    DotCuId UNIQUEIDENTIFIER NULL, DotCuDenNgay DATE NULL,   -- đợt đã khép (DenNgay trước khi khép)
    DotMoiId UNIQUEIDENTIFIER NULL, DienBienId INT NULL,
    LyDo NVARCHAR(500) NULL, NguoiTao VARCHAR(256) NULL, NgayTao DATETIME NOT NULL DEFAULT GETDATE(),
    DaHoanTac BIT NOT NULL DEFAULT 0, NguoiHoanTac VARCHAR(256) NULL, NgayHoanTac DATETIME NULL
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_NHANSU_CHUYENNHOM_NS' AND object_id = OBJECT_ID('dbo.HR_NHANSU_CHUYENNHOM'))
    CREATE INDEX IX_HR_NHANSU_CHUYENNHOM_NS ON dbo.HR_NHANSU_CHUYENNHOM (NhanSuId, Id DESC);
GO

CREATE OR ALTER FUNCTION dbo.fn_HR_NSN_KhoiCuaLoai (@Loai INT)
RETURNS VARCHAR(10) AS
BEGIN
    RETURN CASE WHEN @Loai IN (1, 2, 4, 6) THEN 'CHINHTHUC' WHEN @Loai IN (3, 5, 7, 8) THEN 'CTV' WHEN @Loai = 9 THEN 'THOIVU' ELSE 'CHUAXAC' END;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_ChuyenNhom
    @iUserName VARCHAR(256), @iIds NVARCHAR(MAX), @iLoaiMoi INT, @iNgay DATE,
    @iDonViId UNIQUEIDENTIFIER = NULL, @iPhongBanId UNIQUEIDENTIFIER = NULL, @iLyDo NVARCHAR(500) = NULL, @iChiXem BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    IF @iLoaiMoi NOT BETWEEN 1 AND 9 THROW 52201, N'Chọn nhóm / loại nhân viên mới.', 1;
    IF @iNgay IS NULL THROW 52202, N'Chọn ngày bắt đầu nhóm mới.', 1;
    IF @iPhongBanId IS NOT NULL
    BEGIN
        DECLARE @dvPb UNIQUEIDENTIFIER = (SELECT DonViId FROM dbo.DM_PHONGBAN WHERE Id = @iPhongBanId AND IsDeleted = 0 AND IsActived = 1);
        IF @dvPb IS NULL THROW 52203, N'Phòng ban không tồn tại hoặc đã ngừng hoạt động.', 1;
        IF @iDonViId IS NOT NULL AND @iDonViId <> @dvPb THROW 52204, N'Phòng ban không thuộc đơn vị đã chọn.', 1;
        SET @iDonViId = @dvPb;
    END
    IF @iDonViId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DM_DONVI WHERE Id = @iDonViId AND ISNULL(IsDeleted, 0) = 0 AND IsActived = 1)
        THROW 52205, N'Đơn vị không tồn tại hoặc đang ngừng hoạt động.', 1;

    DECLARE @ds TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @ds SELECT DISTINCT TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) FROM STRING_SPLIT(@iIds, ',') WHERE TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) IS NOT NULL;
    DELETE d FROM @ds d WHERE NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU t WHERE t.Id = d.Id AND ISNULL(t.IsDeleted, 0) = 0);
    IF NOT EXISTS (SELECT 1 FROM @ds) THROW 52206, N'Chưa chọn nhân sự.', 1;
    IF (SELECT COUNT(*) FROM @ds) > 500 THROW 52207, N'Mỗi lần chuyển nhóm tối đa 500 người.', 1;

    -- tình trạng từng người
    SELECT t.Id, t.HoTen, t.MaNhanSu, t.LoaiNhanVienId LoaiCu,
           o.Id DotMoId, o.TuNgay DotMoTu,
           (SELECT COUNT(*) FROM dbo.HR_NHANSU_DOTLAMVIEC z WHERE z.NhanSuId = t.Id AND z.IsDeleted = 0) SoDot,
           (SELECT MAX(ISNULL(z.DenNgay, '9999-12-31')) FROM dbo.HR_NHANSU_DOTLAMVIEC z WHERE z.NhanSuId = t.Id AND z.IsDeleted = 0) CuoiCung,
           CAST(t.IsActived AS INT) DangHoatDong,
           CAST(NULL AS NVARCHAR(400)) Loi, CAST(NULL AS VARCHAR(10)) KieuChuyen
    INTO #x
    FROM dbo.THONGTINNHANSU t JOIN @ds d ON d.Id = t.Id
    OUTER APPLY (SELECT TOP 1 Id, TuNgay FROM dbo.HR_NHANSU_DOTLAMVIEC z WHERE z.NhanSuId = t.Id AND z.IsDeleted = 0 AND z.DenNgay IS NULL ORDER BY z.TuNgay DESC) o;

    UPDATE #x SET Loi = N'Đã thuộc loại này' WHERE LoaiCu = @iLoaiMoi AND DotMoId IS NOT NULL;
    UPDATE #x SET Loi = N'Đợt đang làm bắt đầu ' + CONVERT(NVARCHAR(10), DotMoTu, 103) + N' — ngày chuyển phải sau ngày đó'
    WHERE Loi IS NULL AND DotMoId IS NOT NULL AND DotMoTu >= @iNgay;
    UPDATE #x SET Loi = N'Đã nghỉ sau ngày chuyển (đợt cuối kết thúc ' + CONVERT(NVARCHAR(10), CuoiCung, 103) + N')'
    WHERE Loi IS NULL AND DotMoId IS NULL AND SoDot > 0 AND CuoiCung >= @iNgay;
    UPDATE #x SET Loi = N'Chưa có đợt làm việc, ngày vào sau ngày chuyển' WHERE Loi IS NULL AND SoDot = 0 AND DangHoatDong = 1
        AND EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU t WHERE t.Id = #x.Id AND CAST(COALESCE(t.NgayVaoCty, t.NgayKyHopDong, t.NgayTao) AS DATE) >= @iNgay);
    -- CHUYEN: đang làm → khép đợt + mở đợt mới; NHANLAI: đã nghỉ → mở đợt mới (nhận lại với nhóm mới)
    UPDATE #x SET KieuChuyen = CASE WHEN DotMoId IS NOT NULL OR (SoDot = 0 AND DangHoatDong = 1) THEN 'CHUYEN' ELSE 'NHANLAI' END WHERE Loi IS NULL;

    IF @iChiXem = 1
    BEGIN
        SELECT COUNT(*) SoChon, SUM(CASE WHEN KieuChuyen = 'CHUYEN' THEN 1 ELSE 0 END) SoChuyen, SUM(CASE WHEN KieuChuyen = 'NHANLAI' THEN 1 ELSE 0 END) SoNhanLai,
               SUM(CASE WHEN Loi IS NOT NULL THEN 1 ELSE 0 END) SoLoi,
               CASE WHEN @iNgay < DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1) THEN 1 ELSE 0 END LuiThangCu,
               (SELECT COUNT(*) FROM #x x JOIN dbo.HR_BANGLUONG_THANG b ON b.NhanSuId = x.Id AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThaiDuyet = 3
                 AND DATEFROMPARTS(b.Nam, b.Thang, 1) >= DATEFROMPARTS(YEAR(@iNgay), MONTH(@iNgay), 1) WHERE x.Loi IS NULL) SoBangLuongDaChot
        FROM #x;
        SELECT CAST(Id AS VARCHAR(36)) Id, HoTen, MaNhanSu, LoaiCu, dbo.fn_HR_NSN_KhoiCuaLoai(LoaiCu) KhoiCu, KieuChuyen, Loi FROM #x ORDER BY CASE WHEN Loi IS NULL THEN 1 ELSE 0 END, HoTen;
        RETURN;
    END

    DECLARE @lo UNIQUEIDENTIFIER = NEWID(), @ngayTruoc DATE = DATEADD(DAY, -1, @iNgay), @ns UNIQUEIDENTIFIER, @kieu VARCHAR(10), @loaiCu INT, @dotCu UNIQUEIDENTIFIER,
            @loHs UNIQUEIDENTIFIER, @j NVARCHAR(MAX), @dotMoi UNIQUEIDENTIFIER, @db INT, @denCu DATE, @msg NVARCHAR(2000);
    DECLARE @rac TABLE (Json NVARCHAR(MAX));
    DECLARE @kq TABLE (NhanSuId UNIQUEIDENTIFIER, ThanhCong BIT, Loi NVARCHAR(2000));
    INSERT @kq SELECT Id, 0, Loi FROM #x WHERE Loi IS NOT NULL;
    DECLARE cr CURSOR LOCAL FAST_FORWARD FOR SELECT Id, KieuChuyen, LoaiCu, DotMoId FROM #x WHERE Loi IS NULL ORDER BY HoTen;
    OPEN cr; FETCH NEXT FROM cr INTO @ns, @kieu, @loaiCu, @dotCu;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        BEGIN TRY
            BEGIN TRAN;
                SET @denCu = NULL;
                IF @kieu = 'CHUYEN'
                BEGIN
                    SET @j = (SELECT NhanSuId = @ns, HanhDong = 'NGHI', Ngay = CONVERT(VARCHAR(10), @ngayTruoc, 23),
                                     LyDo = N'Chuyển nhóm' + ISNULL(N': ' + @iLyDo, N'') FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                    INSERT @rac EXEC dbo.sp_HR_NhanSu_DotLamViec @ThamSo = @j, @Nguoi = @iUserName;
                    SET @dotCu = (SELECT TOP 1 Id FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE NhanSuId = @ns AND IsDeleted = 0 AND DenNgay = @ngayTruoc ORDER BY TuNgay DESC);
                END
                ELSE SET @dotCu = NULL;
                -- hồ sơ: loại nhân viên (+ phòng ban) — nhật ký cùng lô, phục hồi được
                SET @loHs = NEWID();
                INSERT dbo.HR_NHANSU_SUANHANH_LS (LoId, NhanSuId, Cot, GiaTriCu, GiaTriMoi, GhiChu, NguoiSua)
                SELECT @loHs, Id, 'LoaiNhanVienId', CAST(LoaiNhanVienId AS VARCHAR(10)), CAST(@iLoaiMoi AS VARCHAR(10)), N'Chuyển nhóm' + ISNULL(N': ' + @iLyDo, N''), @iUserName
                FROM dbo.THONGTINNHANSU WHERE Id = @ns AND ISNULL(LoaiNhanVienId, -1) <> @iLoaiMoi;
                IF @iPhongBanId IS NOT NULL
                    INSERT dbo.HR_NHANSU_SUANHANH_LS (LoId, NhanSuId, Cot, GiaTriCu, GiaTriMoi, GhiChu, NguoiSua)
                    SELECT @loHs, Id, 'PhongBanId', CAST(PhongBanId AS VARCHAR(36)), CAST(@iPhongBanId AS VARCHAR(36)), N'Chuyển nhóm', @iUserName
                    FROM dbo.THONGTINNHANSU WHERE Id = @ns AND (PhongBanId IS NULL OR PhongBanId <> @iPhongBanId);
                UPDATE dbo.THONGTINNHANSU SET LoaiNhanVienId = @iLoaiMoi, PhongBanId = COALESCE(@iPhongBanId, CASE WHEN @iDonViId IS NOT NULL AND
                        NOT EXISTS (SELECT 1 FROM dbo.DM_PHONGBAN p WHERE p.Id = THONGTINNHANSU.PhongBanId AND p.DonViId = @iDonViId) THEN NULL ELSE PhongBanId END),
                       NgaySua = GETDATE(), NguoiSua = @iUserName
                WHERE Id = @ns;
                -- đợt mới (đơn vị mới nếu chọn) + diễn biến loại theo ngày + đồng bộ + lưu vết (SP có sẵn)
                SET @j = (SELECT NhanSuId = @ns, HanhDong = 'VAOLAI', Ngay = CONVERT(VARCHAR(10), @iNgay, 23), LoaiNhanVienId = @iLoaiMoi,
                                 DonViId = CAST(@iDonViId AS VARCHAR(36)), LyDo = N'Chuyển nhóm' + ISNULL(N': ' + @iLyDo, N'') FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                INSERT @rac EXEC dbo.sp_HR_NhanSu_DotLamViec @ThamSo = @j, @Nguoi = @iUserName;
                SET @dotMoi = (SELECT TOP 1 Id FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE NhanSuId = @ns AND IsDeleted = 0 AND TuNgay = @iNgay AND DenNgay IS NULL ORDER BY NgayTao DESC);
                SET @db = (SELECT TOP 1 Id FROM dbo.HR_NHANSU_DIENBIEN_LOAI WHERE NhanSuId = @ns AND IsDeleted = 0 AND TuNgay = @iNgay AND LoaiNhanVienId = @iLoaiMoi ORDER BY Id DESC);
                INSERT dbo.HR_NHANSU_CHUYENNHOM (LoChuyen, LoHoSo, NhanSuId, LoaiCu, LoaiMoi, NgayChuyen, DotCuId, DotCuDenNgay, DotMoiId, DienBienId, LyDo, NguoiTao)
                VALUES (@lo, @loHs, @ns, @loaiCu, @iLoaiMoi, @iNgay, @dotCu, NULL, @dotMoi, @db, @iLyDo, @iUserName);
            COMMIT;
            INSERT @kq VALUES (@ns, 1, NULL);
        END TRY
        BEGIN CATCH
            IF XACT_STATE() <> 0 ROLLBACK;
            SET @msg = ERROR_MESSAGE();
            INSERT @kq VALUES (@ns, 0, @msg);
        END CATCH
        FETCH NEXT FROM cr INTO @ns, @kieu, @loaiCu, @dotCu;
    END
    CLOSE cr; DEALLOCATE cr;
    SELECT CAST(@lo AS VARCHAR(36)) LoChuyen, (SELECT COUNT(*) FROM @kq) SoChon, (SELECT COUNT(*) FROM @kq WHERE ThanhCong = 1) SoThanhCong, (SELECT COUNT(*) FROM @kq WHERE ThanhCong = 0) SoLoi;
    SELECT CAST(k.NhanSuId AS VARCHAR(36)) Id, t.HoTen, k.Loi FROM @kq k JOIN dbo.THONGTINNHANSU t ON t.Id = k.NhanSuId WHERE k.ThanhCong = 0 ORDER BY t.HoTen;
END
GO

/* Các lần chuyển nhóm (toàn hệ thống hoặc 1 người) */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_ChuyenNhom_Ds
    @iNhanSuId UNIQUEIDENTIFIER = NULL, @iSo INT = 50
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP (@iSo) CAST(c.LoChuyen AS VARCHAR(36)) LoChuyen, MIN(c.NgayTao) NgayTao, MIN(c.NguoiTao) NguoiTao, MIN(c.NgayChuyen) NgayChuyen,
           MIN(c.LoaiMoi) LoaiMoi, MIN(c.LyDo) LyDo, COUNT(*) SoNguoi, SUM(CAST(c.DaHoanTac AS INT)) SoDaHoanTac,
           STRING_AGG(CAST(t.HoTen AS NVARCHAR(MAX)), N', ') WITHIN GROUP (ORDER BY t.HoTen) DanhSach
    FROM dbo.HR_NHANSU_CHUYENNHOM c JOIN dbo.THONGTINNHANSU t ON t.Id = c.NhanSuId
    WHERE @iNhanSuId IS NULL OR c.NhanSuId = @iNhanSuId
    GROUP BY c.LoChuyen
    ORDER BY MIN(c.NgayTao) DESC;
END
GO

/* Hoàn tác 1 lần chuyển nhóm: xoá đợt mới, mở lại đợt cũ, bỏ diễn biến loại, phục hồi hồ sơ — chỉ khi sau đó chưa có thay đổi đợt nào khác */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_ChuyenNhom_HoanTac
    @iUserName VARCHAR(256), @iLoChuyen UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_CHUYENNHOM WHERE LoChuyen = @iLoChuyen AND DaHoanTac = 0) THROW 52211, N'Không có gì để hoàn tác (đã hoàn tác hoặc không tồn tại).', 1;
    DECLARE @rac TABLE (Json NVARCHAR(MAX)); DECLARE @ph TABLE (SoPhucHoi INT, SoBoQua INT); DECLARE @kq TABLE (NhanSuId UNIQUEIDENTIFIER, ThanhCong BIT, Loi NVARCHAR(2000));
    DECLARE @id BIGINT, @ns UNIQUEIDENTIFIER, @dotCu UNIQUEIDENTIFIER, @dotMoi UNIQUEIDENTIFIER, @db INT, @loHs UNIQUEIDENTIFIER, @j NVARCHAR(MAX), @tuCu DATE, @msg NVARCHAR(2000);
    DECLARE cr CURSOR LOCAL FAST_FORWARD FOR SELECT Id, NhanSuId, DotCuId, DotMoiId, DienBienId, LoHoSo FROM dbo.HR_NHANSU_CHUYENNHOM WHERE LoChuyen = @iLoChuyen AND DaHoanTac = 0 ORDER BY Id DESC;
    OPEN cr; FETCH NEXT FROM cr INTO @id, @ns, @dotCu, @dotMoi, @db, @loHs;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        BEGIN TRY
            IF @dotMoi IS NULL OR EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE NhanSuId = @ns AND IsDeleted = 0 AND Id <> @dotMoi
                                            AND TuNgay > (SELECT TuNgay FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE Id = @dotMoi))
               OR EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE Id = @dotMoi AND (IsDeleted = 1 OR DenNgay IS NOT NULL))
                THROW 52212, N'Sau lần chuyển đã có thay đổi đợt làm việc khác — hoàn tác tay ở «Quá trình làm việc».', 1;
            BEGIN TRAN;
                SET @j = (SELECT NhanSuId = @ns, HanhDong = 'XOA', DotId = CAST(@dotMoi AS VARCHAR(36)) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                INSERT @rac EXEC dbo.sp_HR_NhanSu_DotLamViec @ThamSo = @j, @Nguoi = @iUserName;
                IF @dotCu IS NOT NULL
                BEGIN
                    SET @tuCu = (SELECT TuNgay FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE Id = @dotCu);
                    SET @j = (SELECT NhanSuId = @ns, HanhDong = 'SUA', DotId = CAST(@dotCu AS VARCHAR(36)), TuNgay = CONVERT(VARCHAR(10), @tuCu, 23) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                    INSERT @rac EXEC dbo.sp_HR_NhanSu_DotLamViec @ThamSo = @j, @Nguoi = @iUserName;   -- DenNgay = NULL → mở lại
                END
                IF @db IS NOT NULL UPDATE dbo.HR_NHANSU_DIENBIEN_LOAI SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @db;
                IF @loHs IS NOT NULL INSERT @ph EXEC dbo.sp_HR_NSN_PhucHoi @iUserName, NULL, @loHs;
                UPDATE dbo.HR_NHANSU_CHUYENNHOM SET DaHoanTac = 1, NguoiHoanTac = @iUserName, NgayHoanTac = GETDATE() WHERE Id = @id;
            COMMIT;
            INSERT @rac EXEC dbo.sp_HR_NhanSu_LuuVet @NhanSuId = @ns, @Nguoi = @iUserName, @Nguon = N'Hoàn tác chuyển nhóm';
            INSERT @kq VALUES (@ns, 1, NULL);
        END TRY
        BEGIN CATCH
            IF XACT_STATE() <> 0 ROLLBACK;
            SET @msg = ERROR_MESSAGE(); INSERT @kq VALUES (@ns, 0, @msg);
        END CATCH
        FETCH NEXT FROM cr INTO @id, @ns, @dotCu, @dotMoi, @db, @loHs;
    END
    CLOSE cr; DEALLOCATE cr;
    SELECT (SELECT COUNT(*) FROM @kq WHERE ThanhCong = 1) SoHoanTac, (SELECT COUNT(*) FROM @kq WHERE ThanhCong = 0) SoLoi;
    SELECT CAST(k.NhanSuId AS VARCHAR(36)) Id, t.HoTen, k.Loi FROM @kq k JOIN dbo.THONGTINNHANSU t ON t.Id = k.NhanSuId WHERE k.ThanhCong = 0;
END
GO
