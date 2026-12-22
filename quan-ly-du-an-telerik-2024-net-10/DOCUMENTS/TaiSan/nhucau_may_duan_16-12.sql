/* 16/12/2026 — Nhu cầu máy từ kế hoạch dự án ĐÃ DUYỆT → Quản lý tài sản (đặc tả «Kế hoạch thực hiện dự án» mục 8.6).
   · Nhu cầu không chép sang bảng thứ hai: đọc thẳng phiên bản kế hoạch đã duyệt mới nhất (DUAN_KHTH_PHIENBAN), theo ID dự án + ID dòng kế hoạch.
   · Bảng mới TS_NHUCAU_DENGHI chỉ giữ đề nghị cấp phát / điều chuyển / thuê do người quản lý tài sản lập; duyệt kế hoạch KHÔNG tự cấp phát / thuê.
   · Cấp phát, điều chuyển máy cụ thể vẫn ở «Phân bổ dự án» / quét QR sẵn có.
   Lệnh: ds (quyền Xem màn) · denghi · xong · huy (fn_TS_LaQuanLyTS = quyền Cập nhật màn Thông tin tài sản).
   Trạng thái: DEV + PROD ✓ 16/12 (md5 0ce9bf33). Idempotent.
   Phục hồi: DROP PROCEDURE dbo.sp_TS_NHUCAU; DROP TABLE dbo.TS_NHUCAU_DENGHI; */
IF OBJECT_ID('dbo.TS_NHUCAU_DENGHI') IS NULL
CREATE TABLE dbo.TS_NHUCAU_DENGHI (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_TS_NHUCAU_DENGHI PRIMARY KEY DEFAULT NEWID(),
    DuAnId UNIQUEIDENTIFIER NOT NULL, DongId UNIQUEIDENTIFIER NOT NULL,
    Loai VARCHAR(10) NOT NULL CONSTRAINT CK_TS_NHUCAU_Loai CHECK (Loai IN ('CAPPHAT', 'DIEUCHUYEN', 'THUE')),
    SoLuong DECIMAL(18, 2) NOT NULL, TrangThai VARCHAR(8) NOT NULL CONSTRAINT DF_TS_NHUCAU_TT DEFAULT 'DENGHI' CONSTRAINT CK_TS_NHUCAU_TT CHECK (TrangThai IN ('DENGHI', 'XONG', 'HUY')),
    TuNgay DATE NULL, DenNgay DATE NULL, BenChoThue NVARCHAR(300) NULL, DonGia DECIMAL(18, 2) NULL, GhiChu NVARCHAR(500) NULL,
    NguoiTao NVARCHAR(100) NULL, NgayTao DATETIME NOT NULL CONSTRAINT DF_TS_NHUCAU_Ngay DEFAULT GETDATE(), NguoiSua NVARCHAR(100) NULL, NgaySua DATETIME NULL);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TS_NHUCAU_Dong' AND object_id = OBJECT_ID('dbo.TS_NHUCAU_DENGHI')) CREATE INDEX IX_TS_NHUCAU_Dong ON dbo.TS_NHUCAU_DENGHI (DongId, TrangThai);
GO
CREATE OR ALTER PROCEDURE dbo.sp_TS_NHUCAU
    @iLenh VARCHAR(30), @iJson NVARCHAR(MAX) = NULL, @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @j NVARCHAR(MAX) = CASE WHEN ISJSON(@iJson) = 1 THEN @iJson ELSE N'{}' END, @lenh VARCHAR(30) = LOWER(ISNULL(@iLenh, '')), @laQL BIT = dbo.fn_TS_LaQuanLyTS(@iNguoi), @nay DATE = CAST(GETDATE() AS date);
    SET @lenh = REPLACE(@lenh, 'nhucau-', '');
    -- dòng máy của phiên bản đã duyệt mới nhất từng dự án
    SELECT p.DuAnId, d.MaDuAn, d.TenDuAn, x.* INTO #nc
    FROM dbo.DUAN_QUANLYDUAN d
    CROSS APPLY (SELECT TOP 1 v.DuAnId, v.NoiDung FROM dbo.DUAN_KHTH_PHIENBAN v WHERE v.DuAnId = d.Id AND v.IsDelete = 0 AND v.Loai IN ('GOC', 'DIEUCHINH') ORDER BY v.NgayTao DESC) p
    CROSS APPLY OPENJSON(p.NoiDung, '$.NguonLuc') WITH (DongId UNIQUEIDENTIFIER '$.Id', Nhom CHAR(2), NoiDung NVARCHAR(500), DVT NVARCHAR(50), KhoiLuong FLOAT, ThoiGian FLOAT, DvThoiGian VARCHAR(10), DonGia FLOAT, TuNgay DATE, DenNgay DATE,
        Thue BIT, LoaiTaiSanId UNIQUEIDENTIFIER, BenChoThue NVARCHAR(300), ChungTuThue NVARCHAR(500)) x
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND x.Nhom = 'MM' AND EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.DuAnId = d.Id AND k.IsDeleted = 0 AND k.TrangThai = 2);
    IF @lenh IN ('denghi', 'xong', 'huy')
    BEGIN
        IF @laQL = 0 THROW 52401, N'Chỉ người quản lý tài sản được lập / cập nhật đề nghị.', 1;
        DECLARE @id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@j, '$.Id') AS UNIQUEIDENTIFIER), @dong UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@j, '$.DongId') AS UNIQUEIDENTIFIER), @loai VARCHAR(10) = UPPER(JSON_VALUE(@j, '$.Loai')),
                @sl DECIMAL(18, 2) = TRY_CAST(JSON_VALUE(@j, '$.SoLuong') AS DECIMAL(18, 2)), @gia DECIMAL(18, 2) = TRY_CAST(JSON_VALUE(@j, '$.DonGia') AS DECIMAL(18, 2)),
                @tu DATE = TRY_CAST(NULLIF(JSON_VALUE(@j, '$.TuNgay'), '') AS DATE), @den DATE = TRY_CAST(NULLIF(JSON_VALUE(@j, '$.DenNgay'), '') AS DATE),
                @ben NVARCHAR(300) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.BenChoThue'))), N''), @gc NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.GhiChu'))), N'');
        IF @den < @tu THROW 52402, N'Đến ngày phải sau từ ngày.', 1;
        IF @gia < 0 THROW 52403, N'Đơn giá không âm.', 1;
        IF @lenh = 'denghi'
        BEGIN
            IF @loai IS NULL OR @loai NOT IN ('CAPPHAT', 'DIEUCHUYEN', 'THUE') THROW 52404, N'Chọn loại đề nghị: cấp phát, điều chuyển hoặc thuê.', 1;
            IF ISNULL(@sl, 0) <= 0 THROW 52405, N'Số lượng đề nghị phải lớn hơn 0.', 1;
            BEGIN TRAN;
            DECLARE @kl FLOAT = (SELECT TOP 1 KhoiLuong FROM #nc WHERE DongId = @dong), @da FLOAT = ISNULL((SELECT SUM(SoLuong) FROM dbo.TS_NHUCAU_DENGHI WITH (UPDLOCK, HOLDLOCK) WHERE DongId = @dong AND TrangThai <> 'HUY'), 0);
            IF @kl IS NULL THROW 52406, N'Dòng kế hoạch này không còn trong kế hoạch đã duyệt.', 1;
            IF @da + @sl > @kl + 0.005 THROW 52407, N'Tổng số lượng đề nghị vượt số lượng trong kế hoạch đã duyệt.', 1;
            INSERT dbo.TS_NHUCAU_DENGHI (DuAnId, DongId, Loai, SoLuong, TuNgay, DenNgay, BenChoThue, GhiChu, NguoiTao)
            SELECT TOP 1 DuAnId, DongId, @loai, @sl, COALESCE(@tu, TuNgay), COALESCE(@den, DenNgay), CASE WHEN @loai = 'THUE' THEN COALESCE(@ben, BenChoThue) END, @gc, @iNguoi FROM #nc WHERE DongId = @dong;
            COMMIT;
        END
        ELSE
        BEGIN
            DECLARE @loaiCu VARCHAR(10) = (SELECT Loai FROM dbo.TS_NHUCAU_DENGHI WHERE Id = @id AND TrangThai = 'DENGHI' AND DuAnId IN (SELECT Id FROM dbo.DUAN_QUANLYDUAN));
            IF @loaiCu IS NULL THROW 52408, N'Đề nghị không còn ở trạng thái đang chờ.', 1;
            IF @lenh = 'xong' AND @loaiCu = 'THUE' AND (@gia IS NULL OR @den IS NULL) THROW 52409, N'Nhập đơn giá thuê thực tế và ngày hết hạn thuê.', 1;
            UPDATE dbo.TS_NHUCAU_DENGHI SET TrangThai = CASE @lenh WHEN 'xong' THEN 'XONG' ELSE 'HUY' END, DonGia = CASE WHEN @loaiCu = 'THUE' THEN @gia END, TuNgay = COALESCE(@tu, TuNgay), DenNgay = COALESCE(@den, DenNgay),
                   BenChoThue = COALESCE(@ben, BenChoThue), GhiChu = COALESCE(@gc, GhiChu), NguoiSua = @iNguoi, NgaySua = GETDATE()
            WHERE Id = @id AND TrangThai = 'DENGHI';
        END
    END
    ELSE IF @lenh <> 'ds' THROW 52400, N'Lệnh không hợp lệ.', 1;
    SELECT (SELECT @laQL LaQuanLy, JSON_QUERY(ISNULL((SELECT n.DongId, n.DuAnId, n.MaDuAn, n.TenDuAn, n.NoiDung, n.DVT, n.KhoiLuong, n.ThoiGian, n.DvThoiGian, CONVERT(varchar(10), n.TuNgay, 23) TuNgay, CONVERT(varchar(10), n.DenNgay, 23) DenNgay, ISNULL(n.Thue, 0) Thue,
            l.TenGoi Loai, n.BenChoThue, n.ChungTuThue, CASE WHEN @laQL = 1 THEN n.DonGia END DonGia, t.TaiDuAn, t.HongDuAn, t.SanSang, t.DuAnKhac,
            JSON_QUERY(ISNULL((SELECT g.Id, g.Loai, CAST(g.SoLuong AS float) SoLuong, g.TrangThai, CONVERT(varchar(10), g.TuNgay, 23) TuNgay, CONVERT(varchar(10), g.DenNgay, 23) DenNgay, g.BenChoThue, CASE WHEN @laQL = 1 THEN CAST(g.DonGia AS float) END DonGia,
                g.GhiChu, g.NguoiTao, CONVERT(varchar(10), g.NgayTao, 23) NgayTao, DATEDIFF(DAY, @nay, g.DenNgay) ConNgay FROM dbo.TS_NHUCAU_DENGHI g WHERE g.DongId = n.DongId AND g.TrangThai <> 'HUY' ORDER BY g.NgayTao FOR JSON PATH), N'[]')) DeNghi
        FROM #nc n LEFT JOIN dbo.DM_LOAITAISAN l ON l.Id = n.LoaiTaiSanId
        OUTER APPLY (SELECT SUM(CASE WHEN v.Cho = 1 THEN v.SL ELSE 0 END) TaiDuAn, SUM(CASE WHEN v.Cho = 1 AND v.Tot = 0 THEN v.SL ELSE 0 END) HongDuAn, SUM(CASE WHEN v.Cho = 0 AND v.Tot = 1 THEN v.SL ELSE 0 END) SanSang, SUM(CASE WHEN v.Cho = 2 THEN v.SL ELSE 0 END) DuAnKhac
                     FROM (SELECT CASE WHEN s.DuAnHienTaiId IS NULL THEN 0 WHEN s.DuAnHienTaiId = n.DuAnId THEN 1 ELSE 2 END Cho, CASE WHEN ISNULL(s.TrangThaiId, 1) = 1 THEN 1 ELSE 0 END Tot, ISNULL(NULLIF(s.SoLuong, 0), 1) SL
                           FROM dbo.THONGTINTAISAN s WHERE s.LoaiTaiSanId = n.LoaiTaiSanId AND ISNULL(s.IsDeleted, 0) = 0) v) t
        ORDER BY n.TuNgay, n.MaDuAn, n.NoiDung FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) Ds FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Kq;
END
GO
