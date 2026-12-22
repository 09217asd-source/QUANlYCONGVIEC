/* =====================================================================================================================
   03/12/2026 — QUẢN LÝ 3 NHÓM · BƯỚC 5: LÙI NGÀY BẮT ĐẦU ĐỢT LÀM VIỆC ĐẦU TIÊN (người dùng xem trước + chọn + xác nhận; hoàn tác được)
   Bối cảnh PROD: đợt nhập hồ sơ 02/12 tạo đợt làm việc bắt đầu 02/12/2026 cho 236 thời vụ, trong khi hồ sơ đã có Ngày vào công ty
   (01–10/2026) và nhiều người có chi trả từ các tháng trước → thâm niên, «còn làm trong kỳ», biến động bị lệch.
   Đề xuất ngày mới = MIN(Ngày vào trên hồ sơ, ngày 01 của tháng sớm nhất có tiền: chi trả thời vụ / lương khoán / bảng lương / chuyển khoản),
   chỉ khi sớm hơn ngày bắt đầu đợt ĐẦU TIÊN hiện tại.
   Ghi: hồ sơ NgayVaoCty (chỉ khi ngày mới sớm hơn, nhật ký HR_NHANSU_SUANHANH_LS) → sp_HR_NhanSu_DotLamViec 'SUA' (SP có sẵn, giữ nguyên ngày nghỉ / lý do)
   — sửa hồ sơ TRƯỚC vì sp_HR_NhanSu_LuuVet tự kéo đợt khởi tạo về Ngày vào công ty. Vết ở HR_NHANSU_SUADOT (hoàn tác).
   CREATE OR ALTER — y hệt DEV + PROD. Script không ghi dữ liệu.
   ===================================================================================================================== */
IF OBJECT_ID('dbo.HR_NHANSU_SUADOT') IS NULL
CREATE TABLE dbo.HR_NHANSU_SUADOT (
    Id BIGINT IDENTITY(1,1) PRIMARY KEY,
    LoSua UNIQUEIDENTIFIER NOT NULL, NhanSuId UNIQUEIDENTIFIER NOT NULL, DotId UNIQUEIDENTIFIER NOT NULL,
    TuNgayCu DATE NOT NULL, TuNgayMoi DATE NOT NULL, LoHoSo UNIQUEIDENTIFIER NULL, LyDo NVARCHAR(500) NULL,
    NguoiTao VARCHAR(256) NULL, NgayTao DATETIME NOT NULL DEFAULT GETDATE(),
    DaHoanTac BIT NOT NULL DEFAULT 0, NguoiHoanTac VARCHAR(256) NULL, NgayHoanTac DATETIME NULL
);
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_LuiNgayVao
    @iUserName VARCHAR(256), @iIds NVARCHAR(MAX) = NULL, @iChiXem BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    -- tháng sớm nhất có tiền mỗi người
    SELECT NhanSuId, MIN(ym) ym INTO #tien FROM (
        SELECT NhanSuId, Nam * 12 + Thang - 1 ym FROM dbo.HR_THOIVU_CHITRA WHERE ISNULL(IsDeleted, 0) = 0 AND NhanSuId IS NOT NULL AND ISNULL(ThucNhan, 0) <> 0
        UNION ALL SELECT NhanSuId, Nam * 12 + Thang - 1 FROM dbo.HR_LUONGKHOAN_THANG WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(TongThucLanh, 0) <> 0
        UNION ALL SELECT NhanSuId, Nam * 12 + Thang - 1 FROM dbo.HR_BANGLUONG_THANG WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(ThucLinh, 0) <> 0
        UNION ALL SELECT NhanSuId, Nam * 12 + Thang - 1 FROM dbo.HR_TRALUONG_THANG WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(SoTien, 0) <> 0
    ) u GROUP BY NhanSuId;
    -- đợt đầu tiên + đề xuất
    SELECT t.Id NhanSuId, t.HoTen, t.MaNhanSu, dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) Khoi, d.Id DotId, d.TuNgay TuNgayCu, d.DenNgay, d.LyDoNghi,
           CAST(t.NgayVaoCty AS DATE) NgayVaoHoSo, CASE WHEN m.ym IS NULL THEN NULL ELSE DATEFROMPARTS(m.ym / 12, m.ym % 12 + 1, 1) END ThangTienDau,
           CAST(NULL AS DATE) TuNgayMoi
    INTO #x
    FROM dbo.THONGTINNHANSU t
    CROSS APPLY (SELECT TOP 1 Id, TuNgay, DenNgay, LyDoNghi FROM dbo.HR_NHANSU_DOTLAMVIEC z WHERE z.NhanSuId = t.Id AND z.IsDeleted = 0 ORDER BY z.TuNgay) d
    LEFT JOIN #tien m ON m.NhanSuId = t.Id
    WHERE ISNULL(t.IsDeleted, 0) = 0
      AND (@iIds IS NULL OR t.Id IN (SELECT TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) FROM STRING_SPLIT(@iIds, ',')));
    UPDATE #x SET TuNgayMoi = CASE WHEN NgayVaoHoSo IS NULL THEN ThangTienDau WHEN ThangTienDau IS NULL THEN NgayVaoHoSo
                                   WHEN ThangTienDau < NgayVaoHoSo THEN ThangTienDau ELSE NgayVaoHoSo END;
    DELETE #x WHERE TuNgayMoi IS NULL OR TuNgayMoi >= TuNgayCu OR (DenNgay IS NOT NULL AND TuNgayMoi > DenNgay);

    IF @iChiXem = 1
    BEGIN
        SELECT COUNT(*) SoNguoi, SUM(CASE WHEN TuNgayMoi < ISNULL(NgayVaoHoSo, '9999-12-31') THEN 1 ELSE 0 END) SoSuaNgayVaoHoSo,
               SUM(CASE WHEN Khoi = 'THOIVU' THEN 1 ELSE 0 END) SoThoiVu FROM #x;
        SELECT CAST(NhanSuId AS VARCHAR(36)) Id, HoTen, MaNhanSu, Khoi, CONVERT(VARCHAR(10), TuNgayCu, 23) TuNgayCu, CONVERT(VARCHAR(10), NgayVaoHoSo, 23) NgayVaoHoSo,
               CONVERT(VARCHAR(10), ThangTienDau, 23) ThangTienDau, CONVERT(VARCHAR(10), TuNgayMoi, 23) TuNgayMoi,
               CASE WHEN TuNgayMoi < ISNULL(NgayVaoHoSo, '9999-12-31') THEN N'Theo tháng có tiền đầu tiên (sửa cả ngày vào trên hồ sơ)' ELSE N'Theo ngày vào trên hồ sơ' END CanCu
        FROM #x ORDER BY HoTen;
        RETURN;
    END
    IF @iIds IS NULL THROW 52251, N'Chọn người cần lùi ngày (không áp dụng cho toàn bộ khi chưa chọn).', 1;

    DECLARE @lo UNIQUEIDENTIFIER = NEWID(), @ns UNIQUEIDENTIFIER, @dot UNIQUEIDENTIFIER, @cu DATE, @moi DATE, @den DATE, @lyDo NVARCHAR(500), @hoSo DATE,
            @loHs UNIQUEIDENTIFIER, @j NVARCHAR(MAX), @msg NVARCHAR(2000);
    DECLARE @rac TABLE (Json NVARCHAR(MAX));
    DECLARE @kq TABLE (NhanSuId UNIQUEIDENTIFIER, ThanhCong BIT, Loi NVARCHAR(2000));
    DECLARE cr CURSOR LOCAL FAST_FORWARD FOR SELECT NhanSuId, DotId, TuNgayCu, TuNgayMoi, DenNgay, LyDoNghi, NgayVaoHoSo FROM #x ORDER BY HoTen;
    OPEN cr; FETCH NEXT FROM cr INTO @ns, @dot, @cu, @moi, @den, @lyDo, @hoSo;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        BEGIN TRY
            BEGIN TRAN;
                SET @loHs = NULL;
                IF @hoSo IS NULL OR @moi < @hoSo
                BEGIN
                    SET @loHs = NEWID();
                    INSERT dbo.HR_NHANSU_SUANHANH_LS (LoId, NhanSuId, Cot, GiaTriCu, GiaTriMoi, GhiChu, NguoiSua)
                    VALUES (@loHs, @ns, 'NgayVaoCty', CONVERT(VARCHAR(10), @hoSo, 23), CONVERT(VARCHAR(10), @moi, 23), N'Lùi ngày vào theo tháng có tiền đầu tiên', @iUserName);
                    UPDATE dbo.THONGTINNHANSU SET NgayVaoCty = @moi, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @ns;
                END
                SET @j = (SELECT NhanSuId = @ns, HanhDong = 'SUA', DotId = CAST(@dot AS VARCHAR(36)), TuNgay = CONVERT(VARCHAR(10), @moi, 23),
                                 DenNgay = CONVERT(VARCHAR(10), @den, 23), LyDo = @lyDo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                INSERT @rac EXEC dbo.sp_HR_NhanSu_DotLamViec @ThamSo = @j, @Nguoi = @iUserName;
                IF (SELECT TuNgay FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE Id = @dot) <> @moi THROW 52252, N'Đợt làm việc không nhận ngày mới (bị đồng bộ lại).', 1;
                INSERT dbo.HR_NHANSU_SUADOT (LoSua, NhanSuId, DotId, TuNgayCu, TuNgayMoi, LoHoSo, LyDo, NguoiTao)
                VALUES (@lo, @ns, @dot, @cu, @moi, @loHs, N'Lùi ngày vào theo hồ sơ / tháng có tiền đầu tiên', @iUserName);
            COMMIT;
            INSERT @kq VALUES (@ns, 1, NULL);
        END TRY
        BEGIN CATCH
            IF XACT_STATE() <> 0 ROLLBACK;
            SET @msg = ERROR_MESSAGE(); INSERT @kq VALUES (@ns, 0, @msg);
        END CATCH
        FETCH NEXT FROM cr INTO @ns, @dot, @cu, @moi, @den, @lyDo, @hoSo;
    END
    CLOSE cr; DEALLOCATE cr;
    SELECT CAST(@lo AS VARCHAR(36)) LoSua, (SELECT COUNT(*) FROM @kq) SoChon, (SELECT COUNT(*) FROM @kq WHERE ThanhCong = 1) SoThanhCong, (SELECT COUNT(*) FROM @kq WHERE ThanhCong = 0) SoLoi;
    SELECT CAST(k.NhanSuId AS VARCHAR(36)) Id, t.HoTen, k.Loi FROM @kq k JOIN dbo.THONGTINNHANSU t ON t.Id = k.NhanSuId WHERE k.ThanhCong = 0;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_LuiNgayVao_Ds
    @iSo INT = 30
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP (@iSo) CAST(LoSua AS VARCHAR(36)) LoSua, MIN(NgayTao) NgayTao, MIN(NguoiTao) NguoiTao, COUNT(*) SoNguoi, SUM(CAST(DaHoanTac AS INT)) SoDaHoanTac
    FROM dbo.HR_NHANSU_SUADOT GROUP BY LoSua ORDER BY MIN(NgayTao) DESC;
END
GO

/* Hoàn tác: phục hồi ngày vào hồ sơ (lô) rồi đưa ngày bắt đầu đợt về như cũ — chỉ khi đợt chưa bị đổi tiếp */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_LuiNgayVao_HoanTac
    @iUserName VARCHAR(256), @iLoSua UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_SUADOT WHERE LoSua = @iLoSua AND DaHoanTac = 0) THROW 52253, N'Không có gì để hoàn tác.', 1;
    DECLARE @rac TABLE (Json NVARCHAR(MAX));
    DECLARE @ph TABLE (SoPhucHoi INT, SoBoQua INT);
    DECLARE @id BIGINT, @ns UNIQUEIDENTIFIER, @dot UNIQUEIDENTIFIER, @cu DATE, @moi DATE, @loHs UNIQUEIDENTIFIER, @j NVARCHAR(MAX), @lam INT = 0, @bo INT = 0;
    DECLARE cr CURSOR LOCAL FAST_FORWARD FOR SELECT Id, NhanSuId, DotId, TuNgayCu, TuNgayMoi, LoHoSo FROM dbo.HR_NHANSU_SUADOT WHERE LoSua = @iLoSua AND DaHoanTac = 0 ORDER BY Id DESC;
    OPEN cr; FETCH NEXT FROM cr INTO @id, @ns, @dot, @cu, @moi, @loHs;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        BEGIN TRY
            IF NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE Id = @dot AND IsDeleted = 0 AND TuNgay = @moi) THROW 52254, N'Đợt đã đổi tiếp sau đó.', 1;
            BEGIN TRAN;
                IF @loHs IS NOT NULL INSERT @ph EXEC dbo.sp_HR_NSN_PhucHoi @iUserName, NULL, @loHs;
                SET @j = (SELECT NhanSuId = @ns, HanhDong = 'SUA', DotId = CAST(@dot AS VARCHAR(36)), TuNgay = CONVERT(VARCHAR(10), @cu, 23),
                                 DenNgay = (SELECT CONVERT(VARCHAR(10), DenNgay, 23) FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE Id = @dot),
                                 LyDo = (SELECT LyDoNghi FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE Id = @dot) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                INSERT @rac EXEC dbo.sp_HR_NhanSu_DotLamViec @ThamSo = @j, @Nguoi = @iUserName;
                UPDATE dbo.HR_NHANSU_SUADOT SET DaHoanTac = 1, NguoiHoanTac = @iUserName, NgayHoanTac = GETDATE() WHERE Id = @id;
            COMMIT; SET @lam += 1;
        END TRY
        BEGIN CATCH IF XACT_STATE() <> 0 ROLLBACK; SET @bo += 1; END CATCH
        FETCH NEXT FROM cr INTO @id, @ns, @dot, @cu, @moi, @loHs;
    END
    CLOSE cr; DEALLOCATE cr;
    SELECT @lam SoHoanTac, @bo SoLoi;
END
GO
