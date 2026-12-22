/* 02/12/2026 — SỬA SHEET «LƯƠNG CTV» / «THỜI VỤ» GHI XUYÊN VÀO LƯƠNG KHOÁN THẬT (HR_LUONGKHOAN_THANG), lưu lịch sử, phục hồi.
   Sửa ô mức khoán (D) / tăng thêm (E) / tạm ứng (G) trên sheet → (lớp điều chỉnh Sổ lương như cũ) + ghi dòng lương khoán theo SỐ SỐNG của sheet:
     MucTienCongKhoan = D · ThanhTien = F − E · NgayNghiTangThem = E · TongThucLanh = H.
   sp_HR_SOLUONG_GhiLuongKhoan {HanhDong: GHI | PHUCHOI | DS}
     GHI {KhoanId, Muc, ThanhTien, TangThem, ThucLanh, LyDo} → bản chụp dòng trước khi ghi (SnapJson) + giá trị mới; không đổi → bỏ qua.
     PHUCHOI {KhoanId, VeGoc: 1} → trả bản chụp ĐẦU TIÊN (bản gốc) · {LogId} → trả bản chụp của lần đó.
     DS {Nam, Thang} → các dòng khoán đã ghi từ sheet trong kỳ (đánh dấu trên sheet) + lịch sử.
   [02/12] Đổi MỨC KHOÁN → đồng bộ luôn dữ liệu liên quan: Quá trình thâm niên (tham số mức khoán từ đầu tháng; dòng cùng tháng → sửa) và
   hồ sơ ThongTinNhanSu.MucLuong (khi là tháng khoán mới nhất của người) — giá trị gốc lưu HR_SOLUONG_GHILK_LQ, phục hồi trả cả các dữ liệu này.
   Tháng ĐÃ CHI TRẢ: chặn (51101) — số thực chi giữ nguyên, chỉ ceo mở khoá mới sửa. Dòng khoán đã khoá dữ liệu (IsKhoaDuLieu): chặn.
   Cầu nối sl-ghilk (ghi) / sl-ghilk-ds (đọc, qua _Doc). PROD + DEV. */
IF OBJECT_ID('dbo.HR_SOLUONG_GHILK_LS') IS NULL
CREATE TABLE dbo.HR_SOLUONG_GHILK_LS (
    Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HR_SOLUONG_GHILK_LS PRIMARY KEY,
    KhoanId UNIQUEIDENTIFIER NOT NULL, NhanSuId UNIQUEIDENTIFIER NOT NULL, Nam INT NOT NULL, Thang INT NOT NULL,
    ThaoTac VARCHAR(10) NOT NULL,              -- GHI · PHUCHOI
    SnapJson NVARCHAR(MAX) NOT NULL, MoiJson NVARCHAR(MAX) NOT NULL, LyDo NVARCHAR(500) NULL,
    Nguoi NVARCHAR(100) NULL, Ngay DATETIME NOT NULL DEFAULT GETDATE(), DaPhucHoi BIT NOT NULL DEFAULT 0);
GO
IF OBJECT_ID('dbo.HR_SOLUONG_GHILK_LQ') IS NULL
CREATE TABLE dbo.HR_SOLUONG_GHILK_LQ (   -- dữ liệu liên quan đổi theo (Quá trình thâm niên, hồ sơ) — giá trị gốc để phục hồi
    Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HR_SOLUONG_GHILK_LQ PRIMARY KEY,
    LogId BIGINT NOT NULL, Bang VARCHAR(40) NOT NULL, RefId UNIQUEIDENTIFIER NOT NULL, ThaoTac VARCHAR(10) NOT NULL, Truong VARCHAR(40) NOT NULL,
    GiaTriCu NVARCHAR(100) NULL, GiaTriMoi NVARCHAR(100) NULL, DaPhucHoi BIT NOT NULL DEFAULT 0);
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_SOLUONG_GhiLuongKhoan
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @HD VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')),
            @K UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.KhoanId') AS UNIQUEIDENTIFIER),
            @LogId BIGINT = TRY_CAST(JSON_VALUE(@ThamSo, '$.LogId') AS BIGINT),
            @VeGoc BIT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.VeGoc') AS BIT), 0),
            @LyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.LyDo'))), N''),
            @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT);

    IF @HD = 'DS'
    BEGIN
        SELECT (SELECT
            Dong = JSON_QUERY(ISNULL((SELECT l.KhoanId, l.NhanSuId, n.HoTen, SoLan = COUNT(*), Nguoi = MAX(l.Nguoi), Ngay = CONVERT(VARCHAR(16), MAX(l.Ngay), 120),
                                             DangSua = CAST(CASE WHEN SUM(CASE WHEN l.ThaoTac = 'GHI' AND l.DaPhucHoi = 0 THEN 1 ELSE 0 END) > 0 THEN 1 ELSE 0 END AS BIT)
                                      FROM dbo.HR_SOLUONG_GHILK_LS l JOIN dbo.THONGTINNHANSU n ON n.Id = l.NhanSuId
                                      WHERE l.Nam = @Nam AND l.Thang = @Thang GROUP BY l.KhoanId, l.NhanSuId, n.HoTen FOR JSON PATH), '[]')),
            LichSu = JSON_QUERY(ISNULL((SELECT TOP 100 l.Id, l.KhoanId, n.HoTen, l.ThaoTac, l.SnapJson, l.MoiJson, l.LyDo,
                   LienQuan = (SELECT STRING_AGG(CONCAT(CASE q.Bang WHEN 'THONGTINNHANSU' THEN N'Hồ sơ.MucLuong' ELSE N'Quá trình thâm niên' END, N': ', ISNULL(q.GiaTriCu, N'∅'), N' → ', q.GiaTriMoi, CASE WHEN q.DaPhucHoi = 1 THEN N' (đã trả)' ELSE N'' END), N' · ') FROM dbo.HR_SOLUONG_GHILK_LQ q WHERE q.LogId = l.Id), l.Nguoi, Ngay = CONVERT(VARCHAR(16), l.Ngay, 120), l.DaPhucHoi
                                        FROM dbo.HR_SOLUONG_GHILK_LS l JOIN dbo.THONGTINNHANSU n ON n.Id = l.NhanSuId
                                        WHERE l.Nam = @Nam AND l.Thang = @Thang AND (@K IS NULL OR l.KhoanId = @K) ORDER BY l.Id DESC FOR JSON PATH), '[]'))
          FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @HD = 'PHUCHOI' AND @LogId IS NOT NULL SELECT @K = KhoanId FROM dbo.HR_SOLUONG_GHILK_LS WHERE Id = @LogId;
    DECLARE @Ns UNIQUEIDENTIFIER, @KNam INT, @KThang INT, @Khoa BIT;
    SELECT @Ns = NhanSuId, @KNam = Nam, @KThang = Thang, @Khoa = ISNULL(IsKhoaDuLieu, 0) FROM dbo.HR_LUONGKHOAN_THANG WHERE Id = @K AND ISNULL(IsDeleted, 0) = 0;
    IF @Ns IS NULL THROW 51701, N'Không tìm thấy dòng lương khoán (tháng dự kiến chưa có dòng — lưu bảng lương tháng trước).', 1;
    IF dbo.fn_HR_LUONG_KhoaChiTra(@KNam, @KThang) = 1 THROW 51101, N'Tháng đã chi trả — số liệu thực tế đã khoá (chỉ ceo mở khoá sửa).', 1;
    IF @Khoa = 1 THROW 51702, N'Dòng lương khoán đã khoá dữ liệu.', 1;
    DECLARE @Snap NVARCHAR(MAX) = (SELECT MucTienCongKhoan, ThanhTien, NgayNghiTangThem, TongThucLanh FROM dbo.HR_LUONGKHOAN_THANG WHERE Id = @K FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    DECLARE @M DECIMAL(18,2), @TT DECIMAL(18,2), @TA DECIMAL(18,2), @TL DECIMAL(18,2);

    IF @HD = 'GHI'
        SELECT @M = TRY_CAST(JSON_VALUE(@ThamSo, '$.Muc') AS DECIMAL(18,2)), @TT = TRY_CAST(JSON_VALUE(@ThamSo, '$.ThanhTien') AS DECIMAL(18,2)),
               @TA = TRY_CAST(JSON_VALUE(@ThamSo, '$.TangThem') AS DECIMAL(18,2)), @TL = TRY_CAST(JSON_VALUE(@ThamSo, '$.ThucLanh') AS DECIMAL(18,2));
    ELSE IF @HD = 'PHUCHOI'
    BEGIN
        DECLARE @Ve NVARCHAR(MAX) = CASE WHEN @LogId IS NOT NULL THEN (SELECT SnapJson FROM dbo.HR_SOLUONG_GHILK_LS WHERE Id = @LogId AND DaPhucHoi = 0)
                                         WHEN @VeGoc = 1 THEN (SELECT TOP 1 SnapJson FROM dbo.HR_SOLUONG_GHILK_LS WHERE KhoanId = @K AND ThaoTac = 'GHI' ORDER BY Id) END;
        IF @Ve IS NULL THROW 51703, N'Không có bản chụp để phục hồi.', 1;
        SELECT @M = TRY_CAST(JSON_VALUE(@Ve, '$.MucTienCongKhoan') AS DECIMAL(18,2)), @TT = TRY_CAST(JSON_VALUE(@Ve, '$.ThanhTien') AS DECIMAL(18,2)),
               @TA = TRY_CAST(JSON_VALUE(@Ve, '$.NgayNghiTangThem') AS DECIMAL(18,2)), @TL = TRY_CAST(JSON_VALUE(@Ve, '$.TongThucLanh') AS DECIMAL(18,2));
    END
    ELSE THROW 51704, N'Thao tác không hợp lệ.', 1;

    DECLARE @Moi NVARCHAR(MAX) = (SELECT MucTienCongKhoan = @M, ThanhTien = @TT, NgayNghiTangThem = @TA, TongThucLanh = @TL FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    IF @HD = 'GHI' AND EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG WHERE Id = @K AND ISNULL(MucTienCongKhoan, 0) = ISNULL(@M, 0) AND ISNULL(ThanhTien, 0) = ISNULL(@TT, 0)
                                                                    AND ISNULL(NgayNghiTangThem, 0) = ISNULL(@TA, 0) AND ISNULL(TongThucLanh, 0) = ISNULL(@TL, 0))
    BEGIN SELECT (SELECT KhoanId = @K, KhongDoi = CAST(1 AS BIT) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN; END
    BEGIN TRAN;
    -- phục hồi: trả dữ liệu liên quan (Quá trình thâm niên, hồ sơ) của các lần bị phục hồi — mới nhất trước
    IF @HD = 'PHUCHOI'
    BEGIN
        DECLARE @LQ TABLE (Id BIGINT, Bang VARCHAR(40), RefId UNIQUEIDENTIFIER, ThaoTac VARCHAR(10), Truong VARCHAR(40), GiaTriCu NVARCHAR(100));
        INSERT @LQ SELECT q.Id, q.Bang, q.RefId, q.ThaoTac, q.Truong, q.GiaTriCu FROM dbo.HR_SOLUONG_GHILK_LQ q JOIN dbo.HR_SOLUONG_GHILK_LS l ON l.Id = q.LogId
        WHERE q.DaPhucHoi = 0 AND ((@LogId IS NOT NULL AND l.Id = @LogId) OR (@LogId IS NULL AND l.KhoanId = @K AND l.ThaoTac = 'GHI'));
        DECLARE @qi BIGINT, @qb VARCHAR(40), @qr UNIQUEIDENTIFIER, @qt VARCHAR(10), @qc NVARCHAR(100);
        DECLARE cQ CURSOR LOCAL FAST_FORWARD FOR SELECT Id, Bang, RefId, ThaoTac, GiaTriCu FROM @LQ ORDER BY Id DESC;
        OPEN cQ; FETCH NEXT FROM cQ INTO @qi, @qb, @qr, @qt, @qc;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            IF @qb = 'HR_LUONG_THAMSO_NHANSU' AND @qt = 'THEM' UPDATE dbo.HR_LUONG_THAMSO_NHANSU SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @qr;
            IF @qb = 'HR_LUONG_THAMSO_NHANSU' AND @qt = 'SUA' UPDATE dbo.HR_LUONG_THAMSO_NHANSU SET LuongCB = TRY_CAST(@qc AS DECIMAL(18,2)), NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @qr;
            IF @qb = 'THONGTINNHANSU' UPDATE dbo.THONGTINNHANSU SET MucLuong = TRY_CAST(@qc AS FLOAT) WHERE Id = @qr;
            UPDATE dbo.HR_SOLUONG_GHILK_LQ SET DaPhucHoi = 1 WHERE Id = @qi;
            FETCH NEXT FROM cQ INTO @qi, @qb, @qr, @qt, @qc;
        END
        CLOSE cQ; DEALLOCATE cQ;
    END
    INSERT dbo.HR_SOLUONG_GHILK_LS (KhoanId, NhanSuId, Nam, Thang, ThaoTac, SnapJson, MoiJson, LyDo, Nguoi) VALUES (@K, @Ns, @KNam, @KThang, @HD, @Snap, @Moi, @LyDo, @Nguoi);
    DECLARE @LogMoi BIGINT = SCOPE_IDENTITY();
    -- [02/12] GHI đổi MỨC KHOÁN → đồng bộ dữ liệu liên quan: Quá trình thâm niên (mức khoán từ đầu tháng) + hồ sơ ThongTinNhanSu.MucLuong (tháng khoán mới nhất của người)
    IF @HD = 'GHI' AND ISNULL(@M, 0) > 0 AND ABS(ISNULL(TRY_CAST(JSON_VALUE(@Snap, '$.MucTienCongKhoan') AS DECIMAL(18,2)), 0) - @M) >= 1
    BEGIN
        DECLARE @Dau DATE = DATEFROMPARTS(@KNam, @KThang, 1), @TsId UNIQUEIDENTIFIER, @TsCu DECIMAL(18,2), @TsTu DATE;
        SELECT TOP 1 @TsId = t.Id, @TsCu = t.LuongCB, @TsTu = t.TuNgay FROM dbo.HR_LUONG_THAMSO_NHANSU t
        WHERE t.NhanSuId = @Ns AND ISNULL(t.IsDeleted, 0) = 0 AND t.LuongCB IS NOT NULL AND t.TuNgay <= EOMONTH(@Dau) ORDER BY t.TuNgay DESC;
        IF @TsId IS NOT NULL AND @TsTu >= @Dau
        BEGIN
            INSERT dbo.HR_SOLUONG_GHILK_LQ (LogId, Bang, RefId, ThaoTac, Truong, GiaTriCu, GiaTriMoi) VALUES (@LogMoi, 'HR_LUONG_THAMSO_NHANSU', @TsId, 'SUA', 'LuongCB', CAST(@TsCu AS NVARCHAR(40)), CAST(@M AS NVARCHAR(40)));
            UPDATE dbo.HR_LUONG_THAMSO_NHANSU SET LuongCB = @M, NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @TsId;
        END
        ELSE IF ISNULL(@TsCu, -1) <> @M
        BEGIN
            DECLARE @TsMoi UNIQUEIDENTIFIER = NEWID();
            INSERT dbo.HR_LUONG_THAMSO_NHANSU (Id, NhanSuId, TuNgay, LuongCB, GhiChu, Nguon, NgayTao, NguoiTao, IsDeleted)
            VALUES (@TsMoi, @Ns, @Dau, @M, LEFT(N'Mức khoán sửa trên sheet Lương CTV tháng ' + CAST(@KThang AS NVARCHAR(2)) + N'/' + CAST(@KNam AS NVARCHAR(4)) + ISNULL(N': ' + @LyDo, N''), 500), N'sl-ghilk', GETDATE(), @Nguoi, 0);
            INSERT dbo.HR_SOLUONG_GHILK_LQ (LogId, Bang, RefId, ThaoTac, Truong, GiaTriCu, GiaTriMoi) VALUES (@LogMoi, 'HR_LUONG_THAMSO_NHANSU', @TsMoi, 'THEM', 'LuongCB', CAST(@TsCu AS NVARCHAR(40)), CAST(@M AS NVARCHAR(40)));
        END
        IF NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG z WHERE z.NhanSuId = @Ns AND ISNULL(z.IsDeleted, 0) = 0 AND z.Nam * 100 + z.Thang > @KNam * 100 + @KThang)
           AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = @Ns AND ISNULL(t.IsDeleted, 0) = 0 AND t.LuongCB IS NOT NULL AND t.TuNgay > EOMONTH(@Dau))
        BEGIN
            INSERT dbo.HR_SOLUONG_GHILK_LQ (LogId, Bang, RefId, ThaoTac, Truong, GiaTriCu, GiaTriMoi)
            SELECT @LogMoi, 'THONGTINNHANSU', n.Id, 'SUA', 'MucLuong', CAST(CAST(n.MucLuong AS DECIMAL(18,2)) AS NVARCHAR(40)), CAST(@M AS NVARCHAR(40)) FROM dbo.THONGTINNHANSU n WHERE n.Id = @Ns AND ISNULL(CAST(n.MucLuong AS DECIMAL(18,2)), -1) <> @M;
            UPDATE dbo.THONGTINNHANSU SET MucLuong = @M WHERE Id = @Ns;
        END
    END
    UPDATE dbo.HR_LUONGKHOAN_THANG SET MucTienCongKhoan = @M, ThanhTien = @TT, NgayNghiTangThem = @TA, TongThucLanh = @TL, IsDieuChinhTay = 1, NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @K;
    IF @HD = 'PHUCHOI' AND @LogId IS NOT NULL UPDATE dbo.HR_SOLUONG_GHILK_LS SET DaPhucHoi = 1 WHERE Id = @LogId;
    IF @HD = 'PHUCHOI' AND @VeGoc = 1
    BEGIN
        UPDATE dbo.HR_SOLUONG_GHILK_LS SET DaPhucHoi = 1 WHERE KhoanId = @K AND ThaoTac = 'GHI';
        UPDATE dbo.HR_LUONGKHOAN_THANG SET IsDieuChinhTay = 0 WHERE Id = @K;
    END
    COMMIT;
    SELECT (SELECT KhoanId = @K, Truoc = JSON_QUERY(@Snap), Sau = JSON_QUERY(@Moi) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_SOLUONG_GhiLuongKhoan_Doc
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')) <> 'DS' THROW 51720, N'Thao tác ghi phải qua quyền sửa.', 1;
    EXEC dbo.sp_HR_SOLUONG_GhiLuongKhoan @ThamSo, @Nguoi;
END
GO
