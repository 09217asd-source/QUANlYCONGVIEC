/* 01/12/2026 — KHOÁ KỲ LƯƠNG ĐÃ CHI TRẢ (giữ số liệu thực tế, vẫn giữ cảnh báo).
   • Tháng ĐÃ CHI TRẢ (TrangThai = 1): mọi thao tác GHI số của tháng bị chặn phía máy chủ — sửa ô Sổ lương, phục hồi ô, khắc phục ghi bảng lương
     (và phục hồi lần khắc phục), lưu chế độ / khoản trong kỳ, lan đổi thang sang bảng lương (dòng tháng đó coi như đã chốt). Cảnh báo / đánh dấu vẫn hiện.
   • Tháng CHƯA chi trả: nút «Xác nhận chi trả» (XACNHAN).
   • Đã chi trả: CHỈ ceo thấy / dùng được «Mở khoá sửa» (MOSUA, bắt buộc lý do; TrangThai = 2) và «Khoá lại» (KHOALAI).
   Mỗi thao tác ghi lịch sử (người, giờ, lý do). Cầu nối sl-chitra. Khởi tạo: T1–T10/2026 đã chi trả (người dùng: các file lương đã gửi là đã chi;
   T6 không có file nhưng nằm giữa các tháng đã chi). PROD + DEV. Chạy lại được.
   [02/12] XACNHAN / KHOALAI → dòng bảng lương tháng đó TrangThaiDuyet = 3 (đã chi); MOSUA → trả trạng thái trước (luong_t10_khoiphuc_dachi_02-12.sql). */
IF OBJECT_ID('dbo.HR_LUONG_KY_CHITRA') IS NULL
CREATE TABLE dbo.HR_LUONG_KY_CHITRA (
    Nam INT NOT NULL, Thang INT NOT NULL, TrangThai TINYINT NOT NULL,   -- 1 = đã chi trả (khoá) · 2 = đang mở sửa (ceo)
    NguoiXacNhan NVARCHAR(100) NULL, NgayXacNhan DATETIME NULL, GhiChu NVARCHAR(500) NULL,
    NguoiMoSua NVARCHAR(100) NULL, NgayMoSua DATETIME NULL, LyDoMoSua NVARCHAR(500) NULL,
    CONSTRAINT PK_HR_LUONG_KY_CHITRA PRIMARY KEY (Nam, Thang));
GO
IF OBJECT_ID('dbo.HR_LUONG_KY_CHITRA_LS') IS NULL
CREATE TABLE dbo.HR_LUONG_KY_CHITRA_LS (
    Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HR_LUONG_KY_CHITRA_LS PRIMARY KEY,
    Nam INT NOT NULL, Thang INT NOT NULL, HanhDong VARCHAR(10) NOT NULL, GhiChu NVARCHAR(500) NULL, Nguoi NVARCHAR(100) NULL, Ngay DATETIME NOT NULL DEFAULT GETDATE());
GO
CREATE OR ALTER FUNCTION dbo.fn_HR_LUONG_KhoaChiTra (@Nam INT, @Thang INT) RETURNS BIT
AS
BEGIN
    RETURN CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_LUONG_KY_CHITRA WHERE Nam = @Nam AND Thang = @Thang AND TrangThai = 1) THEN 1 ELSE 0 END;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_LUONG_KyChiTra
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @HD VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')),
            @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @GC NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.GhiChu'))), N''),
            @LaCeo BIT = CASE WHEN LOWER(LTRIM(RTRIM(ISNULL(@Nguoi, N'')))) = N'ceo' THEN 1 ELSE 0 END, @TT TINYINT;
    IF @Nam IS NULL THROW 51001, N'Thiếu năm.', 1;
    IF @HD <> 'DS'
    BEGIN
        IF @Thang NOT BETWEEN 1 AND 12 THROW 51002, N'Thiếu tháng.', 1;
        SELECT @TT = TrangThai FROM dbo.HR_LUONG_KY_CHITRA WHERE Nam = @Nam AND Thang = @Thang;
        IF @HD = 'XACNHAN'
        BEGIN
            IF @TT = 1 THROW 51003, N'Tháng này đã xác nhận chi trả.', 1;
            IF @TT = 2 AND @LaCeo = 0 THROW 51004, N'Tháng đang mở sửa — chỉ ceo khoá lại.', 1;
            IF NOT EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG WHERE Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0) THROW 51005, N'Tháng chưa có bảng lương.', 1;
        END
        IF @HD IN ('MOSUA', 'KHOALAI') AND @LaCeo = 0 THROW 51006, N'Chỉ tài khoản ceo được mở khoá / khoá lại tháng đã chi trả.', 1;
        IF @HD = 'MOSUA' AND ISNULL(@TT, 0) <> 1 THROW 51007, N'Tháng chưa ở trạng thái đã chi trả.', 1;
        IF @HD = 'MOSUA' AND @GC IS NULL THROW 51008, N'Ghi lý do mở khoá sửa (lưu vết).', 1;
        IF @HD = 'KHOALAI' AND ISNULL(@TT, 0) <> 2 THROW 51009, N'Tháng không ở trạng thái mở sửa.', 1;
        IF @HD NOT IN ('XACNHAN', 'MOSUA', 'KHOALAI') THROW 51010, N'Thao tác không hợp lệ.', 1;
        BEGIN TRAN;
        IF @HD = 'XACNHAN' OR @HD = 'KHOALAI'
        BEGIN
            IF @TT IS NULL INSERT dbo.HR_LUONG_KY_CHITRA (Nam, Thang, TrangThai, NguoiXacNhan, NgayXacNhan, GhiChu) VALUES (@Nam, @Thang, 1, @Nguoi, GETDATE(), @GC);
            ELSE UPDATE dbo.HR_LUONG_KY_CHITRA SET TrangThai = 1, NguoiXacNhan = CASE WHEN @HD = 'XACNHAN' THEN @Nguoi ELSE NguoiXacNhan END,
                        NgayXacNhan = CASE WHEN @HD = 'XACNHAN' THEN GETDATE() ELSE NgayXacNhan END, GhiChu = COALESCE(@GC, GhiChu) WHERE Nam = @Nam AND Thang = @Thang;
        END
        ELSE UPDATE dbo.HR_LUONG_KY_CHITRA SET TrangThai = 2, NguoiMoSua = @Nguoi, NgayMoSua = GETDATE(), LyDoMoSua = @GC WHERE Nam = @Nam AND Thang = @Thang;
        INSERT dbo.HR_LUONG_KY_CHITRA_LS (Nam, Thang, HanhDong, GhiChu, Nguoi) VALUES (@Nam, @Thang, @HD, @GC, @Nguoi);
        -- [02/12] dòng bảng lương theo trạng thái kỳ: đã chi → TrangThaiDuyet 3 (job tự tính / tính lại bỏ qua); ceo mở sửa → trả trạng thái trước
        DECLARE @KhoaBL BIT = CASE WHEN @HD = 'MOSUA' THEN 0 ELSE 1 END;
        EXEC dbo.sp_HR_LUONG_KyChiTra_DongBoTrangThai @Nam, @Thang, @KhoaBL, @Nguoi;
        COMMIT;
    END
    SELECT (SELECT Nam = @Nam, LaCeo = @LaCeo,
        Ky = JSON_QUERY(ISNULL((SELECT k.Thang, k.TrangThai, k.NguoiXacNhan, NgayXacNhan = CONVERT(VARCHAR(16), k.NgayXacNhan, 120), k.GhiChu,
                                       k.NguoiMoSua, NgayMoSua = CONVERT(VARCHAR(16), k.NgayMoSua, 120), k.LyDoMoSua
                                FROM dbo.HR_LUONG_KY_CHITRA k WHERE k.Nam = @Nam ORDER BY k.Thang FOR JSON PATH), '[]')),
        LichSu = JSON_QUERY(ISNULL((SELECT TOP 50 l.Thang, l.HanhDong, l.GhiChu, l.Nguoi, Ngay = CONVERT(VARCHAR(16), l.Ngay, 120)
                                    FROM dbo.HR_LUONG_KY_CHITRA_LS l WHERE l.Nam = @Nam AND (@Thang IS NULL OR l.Thang = @Thang) ORDER BY l.Id DESC FOR JSON PATH), '[]'))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
-- Khởi tạo: T1–T10/2026 đã chi trả
INSERT dbo.HR_LUONG_KY_CHITRA (Nam, Thang, TrangThai, NguoiXacNhan, NgayXacNhan, GhiChu)
SELECT 2026, t.Thang, 1, N'ceo', GETDATE(),
       CASE WHEN t.Thang = 6 THEN N'Đã chi trả (không có file T6 — nằm giữa các tháng đã chi; khởi tạo 01/12/2026)' ELSE N'Đã chi trả theo file lương T' + CAST(t.Thang AS NVARCHAR(2)) + N'.2026 (khởi tạo 01/12/2026)' END
FROM (VALUES (1),(2),(3),(4),(5),(6),(7),(8),(9),(10)) t(Thang)
WHERE NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_KY_CHITRA k WHERE k.Nam = 2026 AND k.Thang = t.Thang);
INSERT dbo.HR_LUONG_KY_CHITRA_LS (Nam, Thang, HanhDong, GhiChu, Nguoi)
SELECT k.Nam, k.Thang, 'XACNHAN', k.GhiChu, k.NguoiXacNhan FROM dbo.HR_LUONG_KY_CHITRA k
WHERE k.Nam = 2026 AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_KY_CHITRA_LS l WHERE l.Nam = k.Nam AND l.Thang = k.Thang);
SELECT Nam, Thang, TrangThai FROM dbo.HR_LUONG_KY_CHITRA WHERE Nam = 2026 ORDER BY Thang;
GO
