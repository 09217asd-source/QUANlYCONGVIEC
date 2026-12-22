/* 02/12/2026 — QUẢN LÝ TỶ LỆ TRÍCH NỘP BẢO HIỂM THEO THỜI GIAN (sheet «Tỷ lệ trích nộp BH» của Sổ lương).
   Nguồn: HR_CAUHINH_BAOHIEM (có sẵn — TuNgay / DenNgay, BHXH · BHYT · BHTN phần người lao động / đơn vị, KPCĐ đơn vị, BH khấu trừ).
   sp_HR_LUONG_TyLeBH {HanhDong}:
   • DS {Nam}  → các giai đoạn + RÀ SOÁT số thực tế từng tháng của năm: số dòng có BH, dòng tách đúng tỷ lệ giai đoạn (BHXH/BHYT/BHTN NLĐ),
                 tổng NLĐ đúng (lương đóng × tổng tỷ lệ), dòng lệch (họ tên, thực tế ↔ theo tỷ lệ).
   • TAINGAY {Ngay} → tỷ lệ hiệu lực tại ngày (sheet Trích nộp bảo hiểm / Lương chính thức dùng để tính).
   • LUU {Id (trống = giai đoạn mới), TuNgay, DenNgay, BhxhNld, BhxhDv, BhytNld, BhytDv, BhtnNld, BhtnDv, KpcdDv, GhiChu, LyDo}
         giai đoạn mới: khép giai đoạn trước (DenNgay = TuNgay − 1); sửa: từng trường cũ → mới. Đơn vị % (8 = 8%).
   • XOA {Id, LyDo} → ẩn giai đoạn (mở lại DenNgay giai đoạn trước) · PHUCHOI {LanId} · LS.
   Tháng ĐÃ CHI TRẢ trong phạm vi giai đoạn đổi: bảng lương đã chi giữ nguyên (Sổ lương tô đỏ ô khác tỷ lệ) — trả CanhBao.
   Lịch sử HR_CAUHINH_BAOHIEM_LS. Cầu nối tlbh-ds (đọc: DS, TAINGAY, LS) / tlbh (ghi). PROD + DEV. */
IF OBJECT_ID('dbo.HR_CAUHINH_BAOHIEM_LS') IS NULL
CREATE TABLE dbo.HR_CAUHINH_BAOHIEM_LS (
    Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HR_CAUHINH_BAOHIEM_LS PRIMARY KEY,
    LanId UNIQUEIDENTIFIER NOT NULL, RefId UNIQUEIDENTIFIER NOT NULL, ThaoTac VARCHAR(10) NOT NULL, Truong VARCHAR(40) NULL,
    GiaTriCu NVARCHAR(100) NULL, GiaTriMoi NVARCHAR(100) NULL, LyDo NVARCHAR(500) NULL, Nguoi NVARCHAR(100) NULL, Ngay DATETIME NOT NULL DEFAULT GETDATE(),
    DaPhucHoi BIT NOT NULL DEFAULT 0, NguoiPhucHoi NVARCHAR(100) NULL, NgayPhucHoi DATETIME NULL);
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_LUONG_TyLeBH
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @HD VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')), @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT),
            @Id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.Id') AS UNIQUEIDENTIFIER), @LyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.LyDo'))), N''),
            @Lan UNIQUEIDENTIFIER = NEWID(), @CanhBao NVARCHAR(MAX) = NULL;
    IF @HD = 'TAINGAY'
    BEGIN
        DECLARE @Ng DATE = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.Ngay') AS DATE), CAST(GETDATE() AS DATE));
        SELECT (SELECT TOP 1 Id, TuNgay = CONVERT(VARCHAR(10), TuNgay, 23), DenNgay = CONVERT(VARCHAR(10), DenNgay, 23), BhxhNld = TyLeBhxhNld, BhxhDv = TyLeBhxhDv, BhytNld = TyLeBhytNld, BhytDv = TyLeBhytDv,
                       BhtnNld = TyLeBhtnNld, BhtnDv = TyLeBhtnDv, KpcdDv = TyLeKpcdDv
                FROM dbo.HR_CAUHINH_BAOHIEM WHERE ISNULL(IsDeleted, 0) = 0 AND TuNgay <= @Ng AND (DenNgay IS NULL OR DenNgay >= @Ng) ORDER BY TuNgay DESC FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @HD = 'DS'
    BEGIN
        IF @Nam IS NULL SET @Nam = YEAR(GETDATE());
        -- rà soát từng tháng: tỷ lệ hiệu lực cuối tháng ↔ số thực tế đã lưu
        CREATE TABLE #R (Thang INT, NhanSuId UNIQUEIDENTIFIER, Luong DECIMAL(18,2), Bhxh DECIMAL(18,2), Bhyt DECIMAL(18,2), Bhtn DECIMAL(18,2), Tong DECIMAL(18,2),
                         rX DECIMAL(9,4), rY DECIMAL(9,4), rT DECIMAL(9,4), DungTach BIT, DungTong BIT, DaChi BIT);
        INSERT #R
        SELECT b.Thang, b.NhanSuId, b.LuongTinhLuong, b.BhxhNlD, b.BhytNlD, b.BhtnNlD, b.TongBaoHiemNlD, c.TyLeBhxhNld, c.TyLeBhytNld, c.TyLeBhtnNld,
               CASE WHEN ABS(ISNULL(b.BhxhNlD, 0) - ROUND(b.LuongTinhLuong * c.TyLeBhxhNld / 100, 0)) <= 1 AND ABS(ISNULL(b.BhytNlD, 0) - ROUND(b.LuongTinhLuong * c.TyLeBhytNld / 100, 0)) <= 1
                         AND ABS(ISNULL(b.BhtnNlD, 0) - ROUND(b.LuongTinhLuong * c.TyLeBhtnNld / 100, 0)) <= 1 THEN 1 ELSE 0 END,
               CASE WHEN ABS(ISNULL(b.TongBaoHiemNlD, 0) - ROUND(b.LuongTinhLuong * (c.TyLeBhxhNld + c.TyLeBhytNld + c.TyLeBhtnNld) / 100, 0)) <= 2 THEN 1 ELSE 0 END,
               dbo.fn_HR_LUONG_KhoaChiTra(b.Nam, b.Thang)
        FROM dbo.HR_BANGLUONG_THANG b
        OUTER APPLY (SELECT TOP 1 x.* FROM dbo.HR_CAUHINH_BAOHIEM x WHERE ISNULL(x.IsDeleted, 0) = 0 AND x.TuNgay <= EOMONTH(DATEFROMPARTS(b.Nam, b.Thang, 1))
                       AND (x.DenNgay IS NULL OR x.DenNgay >= EOMONTH(DATEFROMPARTS(b.Nam, b.Thang, 1))) ORDER BY x.TuNgay DESC) c
        WHERE b.Nam = @Nam AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.TongBaoHiemNlD, 0) > 0;
        SELECT (SELECT Nam = @Nam,
            GiaiDoan = JSON_QUERY(ISNULL((SELECT Id, TuNgay = CONVERT(VARCHAR(10), TuNgay, 23), DenNgay = CONVERT(VARCHAR(10), DenNgay, 23), BhxhNld = TyLeBhxhNld, BhxhDv = TyLeBhxhDv,
                                                 BhytNld = TyLeBhytNld, BhytDv = TyLeBhytDv, BhtnNld = TyLeBhtnNld, BhtnDv = TyLeBhtnDv, KpcdDv = TyLeKpcdDv, BhKhauTru = TyLeBhKhauTru, GhiChu,
                                                 Nguoi = ISNULL(NguoiSua, NguoiTao), Ngay = CONVERT(VARCHAR(16), ISNULL(NgaySua, NgayTao), 120),
                                                 SoLanSua = (SELECT COUNT(DISTINCT l.LanId) FROM dbo.HR_CAUHINH_BAOHIEM_LS l WHERE l.RefId = c.Id AND l.DaPhucHoi = 0)
                                          FROM dbo.HR_CAUHINH_BAOHIEM c WHERE ISNULL(c.IsDeleted, 0) = 0 ORDER BY TuNgay FOR JSON PATH), '[]')),
            RaSoat = JSON_QUERY(ISNULL((SELECT Thang, SoDong = COUNT(*), DungTach = SUM(CAST(DungTach AS INT)), DungTong = SUM(CAST(DungTong AS INT)), DaChi = MAX(CAST(DaChi AS INT)),
                                               ChuaCoTyLe = SUM(CASE WHEN rX IS NULL THEN 1 ELSE 0 END),
                                               Lech = (SELECT STRING_AGG(CONCAT(n.HoTen, N': ', FORMAT(r2.Tong, 'N0', 'vi-VN'), N' ≠ ', FORMAT(ROUND(r2.Luong * (r2.rX + r2.rY + r2.rT) / 100, 0), 'N0', 'vi-VN')), N'; ')
                                                       FROM #R r2 JOIN dbo.THONGTINNHANSU n ON n.Id = r2.NhanSuId WHERE r2.Thang = r.Thang AND (r2.DungTach = 0 OR r2.DungTong = 0))
                                        FROM #R r GROUP BY Thang ORDER BY Thang FOR JSON PATH), '[]'))
          FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @HD = 'LS'
    BEGIN
        SELECT (SELECT Lan = JSON_QUERY(ISNULL((SELECT TOP 100 l.LanId, ThaoTac = MAX(l.ThaoTac), Nguoi = MAX(l.Nguoi), Ngay = CONVERT(VARCHAR(16), MAX(l.Ngay), 120), LyDo = MAX(l.LyDo),
                   DaPhucHoi = CAST(MAX(CAST(l.DaPhucHoi AS INT)) AS BIT), ChiTiet = STRING_AGG(CAST(CONCAT(l.Truong, N' ', ISNULL(l.GiaTriCu, N'∅'), N' → ', ISNULL(l.GiaTriMoi, N'∅')) AS NVARCHAR(MAX)), N' · ')
            FROM dbo.HR_CAUHINH_BAOHIEM_LS l GROUP BY l.LanId ORDER BY MAX(l.Ngay) DESC FOR JSON PATH), '[]')) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @HD = 'PHUCHOI'
    BEGIN
        DECLARE @PH UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.LanId') AS UNIQUEIDENTIFIER);
        IF NOT EXISTS (SELECT 1 FROM dbo.HR_CAUHINH_BAOHIEM_LS WHERE LanId = @PH AND DaPhucHoi = 0) THROW 51901, N'Không có lần này (hoặc đã phục hồi).', 1;
        DECLARE @L TABLE (RefId UNIQUEIDENTIFIER, ThaoTac VARCHAR(10), Truong VARCHAR(40), Cu NVARCHAR(100));
        INSERT @L SELECT RefId, ThaoTac, Truong, GiaTriCu FROM dbo.HR_CAUHINH_BAOHIEM_LS WHERE LanId = @PH;
        BEGIN TRAN;
        UPDATE c SET IsDeleted = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.RefId = c.Id AND l.ThaoTac = 'THEM') THEN 1
                                      WHEN EXISTS (SELECT 1 FROM @L l WHERE l.RefId = c.Id AND l.ThaoTac = 'XOA') THEN 0 ELSE c.IsDeleted END,
                     TuNgay = ISNULL((SELECT TRY_CAST(l.Cu AS DATE) FROM @L l WHERE l.RefId = c.Id AND l.ThaoTac = 'SUA' AND l.Truong = 'TuNgay'), c.TuNgay),
                     DenNgay = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.RefId = c.Id AND l.ThaoTac = 'SUA' AND l.Truong = 'DenNgay') THEN (SELECT TRY_CAST(l.Cu AS DATE) FROM @L l WHERE l.RefId = c.Id AND l.ThaoTac = 'SUA' AND l.Truong = 'DenNgay') ELSE c.DenNgay END,
                     TyLeBhxhNld = ISNULL((SELECT TRY_CAST(l.Cu AS DECIMAL(9,4)) FROM @L l WHERE l.RefId = c.Id AND l.ThaoTac = 'SUA' AND l.Truong = 'BhxhNld'), c.TyLeBhxhNld),
                     TyLeBhxhDv = ISNULL((SELECT TRY_CAST(l.Cu AS DECIMAL(9,4)) FROM @L l WHERE l.RefId = c.Id AND l.ThaoTac = 'SUA' AND l.Truong = 'BhxhDv'), c.TyLeBhxhDv),
                     TyLeBhytNld = ISNULL((SELECT TRY_CAST(l.Cu AS DECIMAL(9,4)) FROM @L l WHERE l.RefId = c.Id AND l.ThaoTac = 'SUA' AND l.Truong = 'BhytNld'), c.TyLeBhytNld),
                     TyLeBhytDv = ISNULL((SELECT TRY_CAST(l.Cu AS DECIMAL(9,4)) FROM @L l WHERE l.RefId = c.Id AND l.ThaoTac = 'SUA' AND l.Truong = 'BhytDv'), c.TyLeBhytDv),
                     TyLeBhtnNld = ISNULL((SELECT TRY_CAST(l.Cu AS DECIMAL(9,4)) FROM @L l WHERE l.RefId = c.Id AND l.ThaoTac = 'SUA' AND l.Truong = 'BhtnNld'), c.TyLeBhtnNld),
                     TyLeBhtnDv = ISNULL((SELECT TRY_CAST(l.Cu AS DECIMAL(9,4)) FROM @L l WHERE l.RefId = c.Id AND l.ThaoTac = 'SUA' AND l.Truong = 'BhtnDv'), c.TyLeBhtnDv),
                     TyLeKpcdDv = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.RefId = c.Id AND l.ThaoTac = 'SUA' AND l.Truong = 'KpcdDv') THEN (SELECT TRY_CAST(l.Cu AS DECIMAL(9,4)) FROM @L l WHERE l.RefId = c.Id AND l.ThaoTac = 'SUA' AND l.Truong = 'KpcdDv') ELSE c.TyLeKpcdDv END,
                     TyLeBhKhauTru = ISNULL((SELECT TRY_CAST(l.Cu AS DECIMAL(9,4)) FROM @L l WHERE l.RefId = c.Id AND l.ThaoTac = 'SUA' AND l.Truong = 'BhKhauTru'), c.TyLeBhKhauTru),
                     GhiChu = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.RefId = c.Id AND l.ThaoTac = 'SUA' AND l.Truong = 'GhiChu') THEN (SELECT l.Cu FROM @L l WHERE l.RefId = c.Id AND l.ThaoTac = 'SUA' AND l.Truong = 'GhiChu') ELSE c.GhiChu END,
                     NgaySua = GETDATE(), NguoiSua = @Nguoi
        FROM dbo.HR_CAUHINH_BAOHIEM c WHERE EXISTS (SELECT 1 FROM @L l WHERE l.RefId = c.Id);
        UPDATE dbo.HR_CAUHINH_BAOHIEM_LS SET DaPhucHoi = 1, NguoiPhucHoi = @Nguoi, NgayPhucHoi = GETDATE() WHERE LanId = @PH;
        COMMIT;
        SELECT (SELECT PhucHoi = @PH FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @HD = 'XOA'
    BEGIN
        DECLARE @XTu DATE, @XDen DATE, @TrId UNIQUEIDENTIFIER, @TrDen DATE;
        SELECT @XTu = TuNgay, @XDen = DenNgay FROM dbo.HR_CAUHINH_BAOHIEM WHERE Id = @Id AND ISNULL(IsDeleted, 0) = 0;
        IF @XTu IS NULL THROW 51902, N'Không tìm thấy giai đoạn.', 1;
        IF (SELECT COUNT(*) FROM dbo.HR_CAUHINH_BAOHIEM WHERE ISNULL(IsDeleted, 0) = 0) <= 1 THROW 51903, N'Phải còn ít nhất một giai đoạn tỷ lệ.', 1;
        SELECT TOP 1 @TrId = Id, @TrDen = DenNgay FROM dbo.HR_CAUHINH_BAOHIEM WHERE ISNULL(IsDeleted, 0) = 0 AND TuNgay < @XTu ORDER BY TuNgay DESC;
        BEGIN TRAN;
        INSERT dbo.HR_CAUHINH_BAOHIEM_LS (LanId, RefId, ThaoTac, Truong, GiaTriCu, LyDo, Nguoi) VALUES (@Lan, @Id, 'XOA', 'IsDeleted', N'0', @LyDo, @Nguoi);
        UPDATE dbo.HR_CAUHINH_BAOHIEM SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @Id;
        IF @TrId IS NOT NULL
        BEGIN
            INSERT dbo.HR_CAUHINH_BAOHIEM_LS (LanId, RefId, ThaoTac, Truong, GiaTriCu, GiaTriMoi, LyDo, Nguoi) VALUES (@Lan, @TrId, 'SUA', 'DenNgay', CONVERT(VARCHAR(10), @TrDen, 23), CONVERT(VARCHAR(10), @XDen, 23), @LyDo, @Nguoi);
            UPDATE dbo.HR_CAUHINH_BAOHIEM SET DenNgay = @XDen, NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @TrId;
        END
        COMMIT;
        SELECT (SELECT LanId = @Lan FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @HD <> 'LUU' THROW 51904, N'Thao tác không hợp lệ.', 1;
    DECLARE @Tu DATE = TRY_CAST(JSON_VALUE(@ThamSo, '$.TuNgay') AS DATE), @Den DATE = TRY_CAST(JSON_VALUE(@ThamSo, '$.DenNgay') AS DATE),
            @xN DECIMAL(9,4) = TRY_CAST(JSON_VALUE(@ThamSo, '$.BhxhNld') AS DECIMAL(9,4)), @xD DECIMAL(9,4) = TRY_CAST(JSON_VALUE(@ThamSo, '$.BhxhDv') AS DECIMAL(9,4)),
            @yN DECIMAL(9,4) = TRY_CAST(JSON_VALUE(@ThamSo, '$.BhytNld') AS DECIMAL(9,4)), @yD DECIMAL(9,4) = TRY_CAST(JSON_VALUE(@ThamSo, '$.BhytDv') AS DECIMAL(9,4)),
            @tN DECIMAL(9,4) = TRY_CAST(JSON_VALUE(@ThamSo, '$.BhtnNld') AS DECIMAL(9,4)), @tD DECIMAL(9,4) = TRY_CAST(JSON_VALUE(@ThamSo, '$.BhtnDv') AS DECIMAL(9,4)),
            @kD DECIMAL(9,4) = TRY_CAST(JSON_VALUE(@ThamSo, '$.KpcdDv') AS DECIMAL(9,4)), @GC NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.GhiChu'))), N'');
    IF @Tu IS NULL THROW 51905, N'Nhập «từ ngày».', 1;
    IF @Den IS NOT NULL AND @Den < @Tu THROW 51906, N'«Đến ngày» trước «từ ngày».', 1;
    IF EXISTS (SELECT 1 FROM (VALUES (@xN), (@xD), (@yN), (@yD), (@tN), (@tD), (@kD)) v (x) WHERE x < 0 OR x > 50) THROW 51907, N'Tỷ lệ nhập theo % (0–50), ví dụ 8 = 8%.', 1;
    SELECT @CanhBao = N'Giai đoạn phủ tháng ĐÃ CHI TRẢ ' + STRING_AGG(CAST(k.Thang AS NVARCHAR(2)) + N'/' + CAST(k.Nam AS NVARCHAR(4)), N', ') + N' — bảo hiểm đã chi giữ nguyên, ô khác tỷ lệ mới sẽ tô đỏ.'
    FROM dbo.HR_LUONG_KY_CHITRA k WHERE k.TrangThai = 1 AND EOMONTH(DATEFROMPARTS(k.Nam, k.Thang, 1)) >= @Tu AND (@Den IS NULL OR DATEFROMPARTS(k.Nam, k.Thang, 1) <= @Den);
    DECLARE @LS TABLE (RefId UNIQUEIDENTIFIER, ThaoTac VARCHAR(10), Truong VARCHAR(40), Cu NVARCHAR(100), Moi NVARCHAR(100));
    BEGIN TRAN;
    IF @Id IS NULL
    BEGIN
        IF @xN IS NULL OR @yN IS NULL OR @tN IS NULL OR @xD IS NULL OR @yD IS NULL OR @tD IS NULL THROW 51908, N'Nhập đủ 6 tỷ lệ BHXH / BHYT / BHTN (người lao động, đơn vị).', 1;
        IF EXISTS (SELECT 1 FROM dbo.HR_CAUHINH_BAOHIEM WHERE ISNULL(IsDeleted, 0) = 0 AND TuNgay = @Tu) THROW 51909, N'Đã có giai đoạn cùng «từ ngày» — sửa giai đoạn đó.', 1;
        DECLARE @Pre UNIQUEIDENTIFIER, @PreDen DATE;
        SELECT TOP 1 @Pre = Id, @PreDen = DenNgay FROM dbo.HR_CAUHINH_BAOHIEM WHERE ISNULL(IsDeleted, 0) = 0 AND TuNgay < @Tu ORDER BY TuNgay DESC;
        IF @Pre IS NOT NULL AND (@PreDen IS NULL OR @PreDen >= @Tu)
        BEGIN
            INSERT @LS VALUES (@Pre, 'SUA', 'DenNgay', CONVERT(VARCHAR(10), @PreDen, 23), CONVERT(VARCHAR(10), DATEADD(DAY, -1, @Tu), 23));
            UPDATE dbo.HR_CAUHINH_BAOHIEM SET DenNgay = DATEADD(DAY, -1, @Tu), NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @Pre;
        END
        IF @Den IS NULL SELECT TOP 1 @Den = DATEADD(DAY, -1, TuNgay) FROM dbo.HR_CAUHINH_BAOHIEM WHERE ISNULL(IsDeleted, 0) = 0 AND TuNgay > @Tu ORDER BY TuNgay;
        SET @Id = NEWID();
        INSERT dbo.HR_CAUHINH_BAOHIEM (Id, TuNgay, DenNgay, TyLeBhxhNld, TyLeBhxhDv, TyLeBhytNld, TyLeBhytDv, TyLeBhtnNld, TyLeBhtnDv, TyLeKpcdDv, TyLeBhKhauTru, GhiChu, NgayTao, NguoiTao, IsActived, IsDeleted)
        VALUES (@Id, @Tu, @Den, @xN, @xD, @yN, @yD, @tN, @tD, @kD, @xN + @yN + @tN, @GC, GETDATE(), ISNULL(@Nguoi, N'tlbh'), 1, 0);
        INSERT @LS VALUES (@Id, 'THEM', 'GiaiDoan', NULL, CONCAT(CONVERT(VARCHAR(10), @Tu, 103), N': NLĐ ', @xN, N'/', @yN, N'/', @tN, N' · ĐV ', @xD, N'/', @yD, N'/', @tD));
    END
    ELSE
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.HR_CAUHINH_BAOHIEM WHERE Id = @Id AND ISNULL(IsDeleted, 0) = 0) THROW 51902, N'Không tìm thấy giai đoạn.', 1;
        INSERT @LS SELECT @Id, 'SUA', x.T, x.Cu, x.Moi FROM dbo.HR_CAUHINH_BAOHIEM c
        CROSS APPLY (VALUES ('TuNgay', CONVERT(VARCHAR(10), c.TuNgay, 23), CONVERT(VARCHAR(10), @Tu, 23)),
                            ('DenNgay', CONVERT(VARCHAR(10), c.DenNgay, 23), CONVERT(VARCHAR(10), @Den, 23)),
                            ('BhxhNld', CAST(c.TyLeBhxhNld AS NVARCHAR(20)), CAST(COALESCE(@xN, c.TyLeBhxhNld) AS NVARCHAR(20))), ('BhxhDv', CAST(c.TyLeBhxhDv AS NVARCHAR(20)), CAST(COALESCE(@xD, c.TyLeBhxhDv) AS NVARCHAR(20))),
                            ('BhytNld', CAST(c.TyLeBhytNld AS NVARCHAR(20)), CAST(COALESCE(@yN, c.TyLeBhytNld) AS NVARCHAR(20))), ('BhytDv', CAST(c.TyLeBhytDv AS NVARCHAR(20)), CAST(COALESCE(@yD, c.TyLeBhytDv) AS NVARCHAR(20))),
                            ('BhtnNld', CAST(c.TyLeBhtnNld AS NVARCHAR(20)), CAST(COALESCE(@tN, c.TyLeBhtnNld) AS NVARCHAR(20))), ('BhtnDv', CAST(c.TyLeBhtnDv AS NVARCHAR(20)), CAST(COALESCE(@tD, c.TyLeBhtnDv) AS NVARCHAR(20))),
                            ('KpcdDv', CAST(c.TyLeKpcdDv AS NVARCHAR(20)), CAST(@kD AS NVARCHAR(20))),
                            ('BhKhauTru', CAST(c.TyLeBhKhauTru AS NVARCHAR(20)), CAST(COALESCE(@xN, c.TyLeBhxhNld) + COALESCE(@yN, c.TyLeBhytNld) + COALESCE(@tN, c.TyLeBhtnNld) AS NVARCHAR(20))),
                            ('GhiChu', c.GhiChu, @GC)) x (T, Cu, Moi)
        WHERE c.Id = @Id AND ISNULL(x.Cu, N'') <> ISNULL(x.Moi, N'')
          AND NOT (x.T IN ('BhxhNld','BhxhDv','BhytNld','BhytDv','BhtnNld','BhtnDv','BhKhauTru') AND TRY_CAST(x.Cu AS DECIMAL(9,4)) = TRY_CAST(x.Moi AS DECIMAL(9,4)));
        UPDATE dbo.HR_CAUHINH_BAOHIEM SET TuNgay = @Tu, DenNgay = @Den, TyLeBhxhNld = COALESCE(@xN, TyLeBhxhNld), TyLeBhxhDv = COALESCE(@xD, TyLeBhxhDv), TyLeBhytNld = COALESCE(@yN, TyLeBhytNld),
               TyLeBhytDv = COALESCE(@yD, TyLeBhytDv), TyLeBhtnNld = COALESCE(@tN, TyLeBhtnNld), TyLeBhtnDv = COALESCE(@tD, TyLeBhtnDv), TyLeKpcdDv = @kD,
               TyLeBhKhauTru = COALESCE(@xN, TyLeBhxhNld) + COALESCE(@yN, TyLeBhytNld) + COALESCE(@tN, TyLeBhtnNld), GhiChu = @GC, NgaySua = GETDATE(), NguoiSua = @Nguoi
        WHERE Id = @Id;
    END
    IF NOT EXISTS (SELECT 1 FROM @LS) BEGIN ROLLBACK; THROW 51910, N'Không có thay đổi.', 1; END
    INSERT dbo.HR_CAUHINH_BAOHIEM_LS (LanId, RefId, ThaoTac, Truong, GiaTriCu, GiaTriMoi, LyDo, Nguoi) SELECT @Lan, RefId, ThaoTac, Truong, Cu, Moi, @LyDo, @Nguoi FROM @LS;
    COMMIT;
    SELECT (SELECT LanId = @Lan, Id = @Id, SoThayDoi = (SELECT COUNT(*) FROM @LS), CanhBao = @CanhBao FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_LUONG_TyLeBH_Doc
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')) NOT IN ('DS', 'TAINGAY', 'LS') THROW 51920, N'Thao tác ghi phải qua quyền sửa.', 1;
    EXEC dbo.sp_HR_LUONG_TyLeBH @ThamSo, @Nguoi;
END
GO
-- rà soát số thực tế 2026 (đọc)
EXEC dbo.sp_HR_LUONG_TyLeBH N'{"HanhDong":"DS","Nam":2026}';
GO
