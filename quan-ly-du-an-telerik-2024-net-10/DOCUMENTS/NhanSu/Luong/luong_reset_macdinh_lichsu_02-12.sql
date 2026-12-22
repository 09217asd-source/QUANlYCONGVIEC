/* 02/12/2026 — RESET MẶC ĐỊNH HỆ THỐNG: lưu lịch sử theo LẦN + phục hồi cả tháng
   HR_LUONG_RESET_LAN: mỗi lần bấm «Mặc định hệ thống» chụp toàn bộ bảng lương + lương khoán + ô sửa tay (NS 3341, CTV) của tháng TRƯỚC khi ghi;
   «Phục hồi lần này» trả cả tháng về đúng ảnh chụp (chụp thêm số trước phục hồi để đề phòng). Tháng đã chi / đã duyệt: chặn.
   Qua op sl-ghibl sẵn có (HanhDong RS_CHUP / RS_DS / RS_PHUCHOI) — không cần sửa C#. Chạy DEV + PROD. */
IF OBJECT_ID('dbo.HR_LUONG_RESET_LAN') IS NULL
CREATE TABLE dbo.HR_LUONG_RESET_LAN (
    Id INT IDENTITY(1,1) PRIMARY KEY, Nam INT NOT NULL, Thang INT NOT NULL, LyDo NVARCHAR(500) NULL, Nguoi NVARCHAR(100) NULL, Ngay DATETIME NOT NULL DEFAULT GETDATE(),
    SnapBL NVARCHAR(MAX) NULL, SnapLK NVARCHAR(MAX) NULL, SnapDC NVARCHAR(MAX) NULL, SoDongBL INT NULL, SoDongLK INT NULL, SoDC INT NULL,
    TongBL DECIMAL(18,2) NULL, TongLK DECIMAL(18,2) NULL,
    DaPhucHoi BIT NOT NULL DEFAULT 0, NguoiPhucHoi NVARCHAR(100) NULL, NgayPhucHoi DATETIME NULL, LyDoPhucHoi NVARCHAR(500) NULL, SnapTruocPhucHoi NVARCHAR(MAX) NULL);
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_SOLUONG_GhiBangLuong
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @HD VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')),
            @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @Ns UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.NhanSuId') AS UNIQUEIDENTIFIER), @LsId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.Id') AS UNIQUEIDENTIFIER),
            @LyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.LyDo'))), N''), @BlId UNIQUEIDENTIFIER;
    DECLARE @E DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.E') AS DECIMAL(18,2)), @F DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.F') AS DECIMAL(18,2)),
            @G DECIMAL(18,4) = TRY_CAST(JSON_VALUE(@ThamSo, '$.G') AS DECIMAL(18,4)), @H DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.H') AS DECIMAL(18,2)),
            @I DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.I') AS DECIMAL(18,2)), @J DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.J') AS DECIMAL(18,2)),
            @K DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.K') AS DECIMAL(18,2)), @N DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.N') AS DECIMAL(18,2)),
            @P DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.P') AS DECIMAL(18,2)), @Q DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.Q') AS DECIMAL(18,2));
    -- [02/12] RESET MẶC ĐỊNH — LẦN RESET: RS_CHUP (chụp cả tháng trước khi reset) / RS_DS (lịch sử) / RS_PHUCHOI (trả cả tháng về như trước lần reset)
    IF @HD IN ('RS_CHUP', 'RS_DS', 'RS_PHUCHOI')
    BEGIN
        DECLARE @RsId INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.LanId') AS INT);
        IF @HD = 'RS_CHUP'
        BEGIN
            IF @Nam IS NULL OR @Thang IS NULL THROW 50731, N'Thiếu kỳ.', 1;
            IF @LyDo IS NULL THROW 50732, N'Ghi lý do reset (để lưu vết).', 1;
            IF dbo.fn_HR_LUONG_KhoaChiTra(@Nam, @Thang) = 1 THROW 51101, N'Tháng đã chi trả — không reset.', 1;
            IF dbo.fn_HR_LUONG_DaDuyet(@Nam, @Thang) = 1 THROW 50733, N'Lương tháng đã duyệt — không reset (đề nghị mở khoá trước).', 1;
            INSERT dbo.HR_LUONG_RESET_LAN (Nam, Thang, LyDo, Nguoi, SnapBL, SnapLK, SnapDC, SoDongBL, SoDongLK, SoDC, TongBL, TongLK)
            SELECT @Nam, @Thang, @LyDo, @Nguoi,
                   (SELECT Id, LuongHopDong, LuongTinhLuong, SoNgayCongThucTe, BhxhNlD, BhytNlD, BhtnNlD, TongBaoHiemNlD, TongThuNhap, ThuNhapChiuThue, LuongTheoNgayCong, PhuCapAnTrua, PhuCapXangXe, ThuongKhac, OvertimeAmount, PhuCapKhac, TamUng, ThucLinh FROM dbo.HR_BANGLUONG_THANG WHERE Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0 FOR JSON PATH, INCLUDE_NULL_VALUES),
                   (SELECT Id, MucTienCongKhoan, ThanhTien, NgayNghiTangThem, TongThucLanh, IsDieuChinhTay, GhiChu FROM dbo.HR_LUONGKHOAN_THANG WHERE Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0 FOR JSON PATH, INCLUDE_NULL_VALUES),
                   (SELECT Id FROM dbo.HR_SOLUONG_DIEUCHINH WHERE Nam = @Nam AND Thang = @Thang AND IsDeleted = 0 AND Sheet IN ('ns3341', 'ctv') FOR JSON PATH),
                   (SELECT COUNT(*) FROM dbo.HR_BANGLUONG_THANG WHERE Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0),
                   (SELECT COUNT(*) FROM dbo.HR_LUONGKHOAN_THANG WHERE Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0),
                   (SELECT COUNT(*) FROM dbo.HR_SOLUONG_DIEUCHINH WHERE Nam = @Nam AND Thang = @Thang AND IsDeleted = 0 AND Sheet IN ('ns3341', 'ctv')),
                   (SELECT SUM(ThucLinh) FROM dbo.HR_BANGLUONG_THANG WHERE Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0),
                   (SELECT SUM(TongThucLanh) FROM dbo.HR_LUONGKHOAN_THANG WHERE Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0);
            SET @RsId = SCOPE_IDENTITY();
        END
        ELSE IF @HD = 'RS_PHUCHOI'
        BEGIN
            SELECT @Nam = Nam, @Thang = Thang FROM dbo.HR_LUONG_RESET_LAN WHERE Id = @RsId AND DaPhucHoi = 0;
            IF @Nam IS NULL THROW 50734, N'Không tìm thấy lần reset (hoặc đã phục hồi).', 1;
            IF EXISTS (SELECT 1 FROM dbo.HR_LUONG_RESET_LAN WHERE Nam = @Nam AND Thang = @Thang AND Id > @RsId AND DaPhucHoi = 0) THROW 50735, N'Có lần reset mới hơn của tháng này — phục hồi lần mới hơn trước.', 1;
            IF dbo.fn_HR_LUONG_KhoaChiTra(@Nam, @Thang) = 1 THROW 51101, N'Tháng đã chi trả — không phục hồi.', 1;
            IF dbo.fn_HR_LUONG_DaDuyet(@Nam, @Thang) = 1 THROW 50733, N'Lương tháng đã duyệt — không phục hồi (đề nghị mở khoá trước).', 1;
            BEGIN TRAN;
            -- chụp số TRƯỚC khi phục hồi (đề phòng phục hồi nhầm)
            UPDATE dbo.HR_LUONG_RESET_LAN SET SnapTruocPhucHoi = (SELECT
                    BL = JSON_QUERY((SELECT Id, LuongHopDong, LuongTinhLuong, SoNgayCongThucTe, BhxhNlD, BhytNlD, BhtnNlD, TongBaoHiemNlD, TongThuNhap, ThuNhapChiuThue, LuongTheoNgayCong, PhuCapAnTrua, PhuCapXangXe, ThuongKhac, OvertimeAmount, PhuCapKhac, TamUng, ThucLinh FROM dbo.HR_BANGLUONG_THANG WHERE Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0 FOR JSON PATH, INCLUDE_NULL_VALUES)),
                    LK = JSON_QUERY((SELECT Id, MucTienCongKhoan, ThanhTien, NgayNghiTangThem, TongThucLanh, IsDieuChinhTay, GhiChu FROM dbo.HR_LUONGKHOAN_THANG WHERE Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0 FOR JSON PATH, INCLUDE_NULL_VALUES))
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) WHERE Id = @RsId;
            UPDATE b SET b.LuongHopDong = s.LuongHopDong, b.LuongTinhLuong = s.LuongTinhLuong, b.SoNgayCongThucTe = s.SoNgayCongThucTe, b.BhxhNlD = s.BhxhNlD, b.BhytNlD = s.BhytNlD, b.BhtnNlD = s.BhtnNlD, b.TongBaoHiemNlD = s.TongBaoHiemNlD, b.TongThuNhap = s.TongThuNhap, b.ThuNhapChiuThue = s.ThuNhapChiuThue, b.LuongTheoNgayCong = s.LuongTheoNgayCong, b.PhuCapAnTrua = s.PhuCapAnTrua, b.PhuCapXangXe = s.PhuCapXangXe, b.ThuongKhac = s.ThuongKhac, b.OvertimeAmount = s.OvertimeAmount, b.PhuCapKhac = s.PhuCapKhac, b.TamUng = s.TamUng, b.ThucLinh = s.ThucLinh, b.NgaySua = GETDATE(), b.NguoiSua = @Nguoi
            FROM dbo.HR_BANGLUONG_THANG b
            JOIN dbo.HR_LUONG_RESET_LAN r ON r.Id = @RsId
            CROSS APPLY OPENJSON(r.SnapBL) WITH (Id UNIQUEIDENTIFIER,
                LuongHopDong DECIMAL(18,4),
                LuongTinhLuong DECIMAL(18,4),
                SoNgayCongThucTe DECIMAL(18,4),
                BhxhNlD DECIMAL(18,4),
                BhytNlD DECIMAL(18,4),
                BhtnNlD DECIMAL(18,4),
                TongBaoHiemNlD DECIMAL(18,4),
                TongThuNhap DECIMAL(18,4),
                ThuNhapChiuThue DECIMAL(18,4),
                LuongTheoNgayCong DECIMAL(18,4),
                PhuCapAnTrua DECIMAL(18,4),
                PhuCapXangXe DECIMAL(18,4),
                ThuongKhac DECIMAL(18,4),
                OvertimeAmount DECIMAL(18,4),
                PhuCapKhac DECIMAL(18,4),
                TamUng DECIMAL(18,4),
                ThucLinh DECIMAL(18,4)) s
            WHERE s.Id = b.Id;
            UPDATE l SET l.MucTienCongKhoan = s.MucTienCongKhoan, l.ThanhTien = s.ThanhTien, l.NgayNghiTangThem = s.NgayNghiTangThem, l.TongThucLanh = s.TongThucLanh,
                         l.IsDieuChinhTay = s.IsDieuChinhTay, l.GhiChu = s.GhiChu, l.NgaySua = GETDATE(), l.NguoiSua = @Nguoi
            FROM dbo.HR_LUONGKHOAN_THANG l
            JOIN dbo.HR_LUONG_RESET_LAN r ON r.Id = @RsId
            CROSS APPLY OPENJSON(r.SnapLK) WITH (Id UNIQUEIDENTIFIER, MucTienCongKhoan DECIMAL(18,2), ThanhTien DECIMAL(18,2), NgayNghiTangThem DECIMAL(18,2), TongThucLanh DECIMAL(18,2), IsDieuChinhTay BIT, GhiChu NVARCHAR(MAX)) s
            WHERE s.Id = l.Id;
            UPDATE d SET d.IsDeleted = 0, d.NguoiPhucHoi = NULL, d.NgayPhucHoi = NULL
            FROM dbo.HR_SOLUONG_DIEUCHINH d JOIN dbo.HR_LUONG_RESET_LAN r ON r.Id = @RsId
            CROSS APPLY OPENJSON(r.SnapDC) WITH (Id UNIQUEIDENTIFIER) s WHERE s.Id = d.Id;
            UPDATE dbo.HR_LUONG_RESET_LAN SET DaPhucHoi = 1, NguoiPhucHoi = @Nguoi, NgayPhucHoi = GETDATE(), LyDoPhucHoi = @LyDo WHERE Id = @RsId;
            COMMIT;
        END
        SELECT (SELECT LanId = @RsId, Nam = @Nam, Thang = @Thang,
            Lan = JSON_QUERY(ISNULL((SELECT Id, LyDo, Nguoi, Ngay = CONVERT(VARCHAR(16), Ngay, 120), SoDongBL, SoDongLK, SoDC, TongBL, TongLK, DaPhucHoi, NguoiPhucHoi,
                                            NgayPhucHoi = CONVERT(VARCHAR(16), NgayPhucHoi, 120), LyDoPhucHoi
                                     FROM dbo.HR_LUONG_RESET_LAN WHERE Nam = @Nam AND Thang = @Thang ORDER BY Id DESC FOR JSON PATH), '[]'))
          FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @HD = 'GHI'
    BEGIN
        IF @Nam IS NULL OR @Thang IS NULL OR @Ns IS NULL THROW 50701, N'Thiếu kỳ / nhân sự.', 1;
        IF @LyDo IS NULL THROW 50702, N'Ghi lý do khắc phục (để lưu vết).', 1;
        IF @E IS NULL OR @F IS NULL OR @G IS NULL OR @H IS NULL OR @I IS NULL OR @J IS NULL OR @K IS NULL OR @N IS NULL OR @P IS NULL OR @Q IS NULL THROW 50703, N'Thiếu số liệu E…Q.', 1;
        SELECT TOP (1) @BlId = Id FROM dbo.HR_BANGLUONG_THANG WHERE NhanSuId = @Ns AND Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao DESC;
        IF @BlId IS NULL THROW 50704, N'Không có dòng bảng lương tháng này.', 1;
        IF dbo.fn_HR_LUONG_KhoaChiTra(@Nam, @Thang) = 1 THROW 51101, N'Tháng đã chi trả — số liệu thực tế đã khoá. Chỉ ceo mới mở khoá sửa được.', 1;   -- [01/12] khoá kỳ đã chi
        IF EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG WHERE Id = @BlId AND ISNULL(TrangThaiDuyet, 0) >= 2) THROW 50705, N'Bảng lương đã duyệt / chốt — không ghi đè.', 1;
        -- kiểm lại chuỗi công thức phía máy chủ (sai lệch làm tròn ≤ 1 đ)
        IF EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG b WHERE b.Id = @BlId
                   AND ABS(@Q - (@H + @I + @J + @K + @N - @P - ISNULL(b.ThueTncn, 0) - ISNULL(b.KhauTruKhac, 0))) > 1)
            THROW 50706, N'Chuỗi công thức không khớp (Q ≠ H + I + J + K + N − P − thuế − khấu trừ khác) — kiểm tra lại ô đã sửa trước khi khắc phục.', 1;
        BEGIN TRAN;
        DECLARE @Goc NVARCHAR(MAX) = (SELECT b.* FROM dbo.HR_BANGLUONG_THANG b WHERE b.Id = @BlId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        DECLARE @Byt DECIMAL(18,2) = ROUND(@E * 0.015, 0), @Btn DECIMAL(18,2) = ROUND(@E * 0.01, 0);
        UPDATE b SET
            b.LuongHopDong = CASE WHEN b.LuongHopDong = b.LuongTinhLuong THEN @E ELSE b.LuongHopDong END,
            b.LuongTinhLuong = @E, b.SoNgayCongThucTe = @G,
            b.BhytNlD = @Byt, b.BhtnNlD = @Btn, b.BhxhNlD = @F - @Byt - @Btn, b.TongBaoHiemNlD = @F,
            b.TongThuNhap = ISNULL(b.TongThuNhap, 0) + ((@H + @F) - ISNULL(b.LuongTheoNgayCong, 0)) + (@I - ISNULL(b.PhuCapAnTrua, 0)) + (@J - ISNULL(b.PhuCapXangXe, 0))
                            + (@K - ISNULL(b.OvertimeAmount, 0) - ISNULL(b.ThuongKhac, 0)) + (@N - ISNULL(b.PhuCapKhac, 0)),
            b.LuongTheoNgayCong = @H + @F, b.PhuCapAnTrua = @I, b.PhuCapXangXe = @J, b.ThuongKhac = @K - ISNULL(b.OvertimeAmount, 0),
            b.PhuCapKhac = @N, b.TamUng = @P, b.ThucLinh = @Q, b.NgaySua = GETDATE(), b.NguoiSua = @Nguoi
        FROM dbo.HR_BANGLUONG_THANG b WHERE b.Id = @BlId;
        INSERT dbo.HR_SOLUONG_GHIBL_LS (BangLuongId, NhanSuId, Nam, Thang, GocJson, MoiJson, LyDo, NguoiSua)
        VALUES (@BlId, @Ns, @Nam, @Thang, @Goc, (SELECT b.* FROM dbo.HR_BANGLUONG_THANG b WHERE b.Id = @BlId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @Nguoi);
        COMMIT;
    END
    ELSE IF @HD = 'PHUCHOI'
    BEGIN
        SELECT @BlId = BangLuongId, @Ns = NhanSuId, @Nam = Nam, @Thang = Thang FROM dbo.HR_SOLUONG_GHIBL_LS WHERE Id = @LsId AND DaPhucHoi = 0;
        IF @BlId IS NULL THROW 50711, N'Không tìm thấy lần ghi (hoặc đã phục hồi).', 1;
        IF EXISTS (SELECT 1 FROM dbo.HR_SOLUONG_GHIBL_LS z JOIN dbo.HR_SOLUONG_GHIBL_LS l ON l.Id = @LsId WHERE z.BangLuongId = l.BangLuongId AND z.DaPhucHoi = 0 AND z.NgaySua > l.NgaySua)
            THROW 50712, N'Có lần ghi mới hơn của dòng này — phục hồi lần mới hơn trước.', 1;
        IF dbo.fn_HR_LUONG_KhoaChiTra(@Nam, @Thang) = 1 THROW 51101, N'Tháng đã chi trả — không phục hồi. Chỉ ceo mới mở khoá sửa được.', 1;   -- [01/12] khoá kỳ đã chi
        IF EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG WHERE Id = @BlId AND ISNULL(TrangThaiDuyet, 0) >= 2) THROW 50713, N'Bảng lương đã duyệt / chốt — không phục hồi.', 1;
        BEGIN TRAN;
        UPDATE b SET
            b.LuongHopDong = TRY_CAST(JSON_VALUE(l.GocJson, '$.LuongHopDong') AS DECIMAL(18,2)), b.LuongTinhLuong = TRY_CAST(JSON_VALUE(l.GocJson, '$.LuongTinhLuong') AS DECIMAL(18,2)),
            b.SoNgayCongThucTe = TRY_CAST(JSON_VALUE(l.GocJson, '$.SoNgayCongThucTe') AS DECIMAL(18,4)),
            b.BhxhNlD = TRY_CAST(JSON_VALUE(l.GocJson, '$.BhxhNlD') AS DECIMAL(18,2)), b.BhytNlD = TRY_CAST(JSON_VALUE(l.GocJson, '$.BhytNlD') AS DECIMAL(18,2)),
            b.BhtnNlD = TRY_CAST(JSON_VALUE(l.GocJson, '$.BhtnNlD') AS DECIMAL(18,2)), b.TongBaoHiemNlD = TRY_CAST(JSON_VALUE(l.GocJson, '$.TongBaoHiemNlD') AS DECIMAL(18,2)),
            b.TongThuNhap = TRY_CAST(JSON_VALUE(l.GocJson, '$.TongThuNhap') AS DECIMAL(18,2)), b.LuongTheoNgayCong = TRY_CAST(JSON_VALUE(l.GocJson, '$.LuongTheoNgayCong') AS DECIMAL(18,2)),
            b.PhuCapAnTrua = TRY_CAST(JSON_VALUE(l.GocJson, '$.PhuCapAnTrua') AS DECIMAL(18,2)), b.PhuCapXangXe = TRY_CAST(JSON_VALUE(l.GocJson, '$.PhuCapXangXe') AS DECIMAL(18,2)),
            b.ThuongKhac = TRY_CAST(JSON_VALUE(l.GocJson, '$.ThuongKhac') AS DECIMAL(18,2)), b.PhuCapKhac = TRY_CAST(JSON_VALUE(l.GocJson, '$.PhuCapKhac') AS DECIMAL(18,2)),
            b.TamUng = TRY_CAST(JSON_VALUE(l.GocJson, '$.TamUng') AS DECIMAL(18,2)), b.ThucLinh = TRY_CAST(JSON_VALUE(l.GocJson, '$.ThucLinh') AS DECIMAL(18,2)),
            b.NgaySua = GETDATE(), b.NguoiSua = @Nguoi
        FROM dbo.HR_BANGLUONG_THANG b JOIN dbo.HR_SOLUONG_GHIBL_LS l ON l.Id = @LsId WHERE b.Id = @BlId;
        UPDATE dbo.HR_SOLUONG_GHIBL_LS SET DaPhucHoi = 1, NguoiPhucHoi = @Nguoi, NgayPhucHoi = GETDATE() WHERE Id = @LsId;
        COMMIT;
    END
    SELECT (SELECT Nam = @Nam, Thang = @Thang,
        Dong = JSON_QUERY(ISNULL((SELECT l.Id, l.NhanSuId, n.HoTen, n.MaNhanSu, l.Nam, l.Thang, l.LyDo, l.NguoiSua, NgaySua = CONVERT(VARCHAR(16), l.NgaySua, 120),
                                         l.DaPhucHoi, l.NguoiPhucHoi, NgayPhucHoi = CONVERT(VARCHAR(16), l.NgayPhucHoi, 120),
                                         ThucLinhGoc = TRY_CAST(JSON_VALUE(l.GocJson, '$.ThucLinh') AS DECIMAL(18,2)), ThucLinhMoi = TRY_CAST(JSON_VALUE(l.MoiJson, '$.ThucLinh') AS DECIMAL(18,2)),
                                         LuongGoc = TRY_CAST(JSON_VALUE(l.GocJson, '$.LuongTinhLuong') AS DECIMAL(18,2)), LuongMoi = TRY_CAST(JSON_VALUE(l.MoiJson, '$.LuongTinhLuong') AS DECIMAL(18,2))
                                  FROM dbo.HR_SOLUONG_GHIBL_LS l JOIN dbo.THONGTINNHANSU n ON n.Id = l.NhanSuId
                                  WHERE l.Nam = @Nam AND l.Thang = @Thang AND (@Ns IS NULL OR l.NhanSuId = @Ns) ORDER BY l.NgaySua DESC FOR JSON PATH, INCLUDE_NULL_VALUES), '[]'))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
