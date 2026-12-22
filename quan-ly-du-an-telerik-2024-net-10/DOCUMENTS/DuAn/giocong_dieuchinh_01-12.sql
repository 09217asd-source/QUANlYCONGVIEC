/* 01/12/2026 — SỬA SỐ GIỜ CÔNG TRÊN TRANG «THỐNG KÊ SỐ GIỜ CÔNG» ĐỂ KHỚP SỐ, CÓ LỊCH SỬ + SỐ GỐC HỆ THỐNG.
   HR_GIOCONG_DIEUCHINH: mỗi lần sửa = 1 dòng (không ghi đè, không xoá): tháng × tài khoản × cột,
     GiaTriGoc (số hệ thống tính lúc sửa), GiaTriMoi, LyDo, NguoiSua, NgaySua; IsHieuLuc = 1 cho dòng đang áp dụng.
     Phục hồi = dòng mới Loai 'PHUCHOI' (GiaTriMoi NULL), các dòng trước IsHieuLuc = 0 → vẫn xem được toàn bộ lịch sử.
   Cột sửa được: SoGioCong · SoGioOT · SoGioCongOTWeekend · SoNgayChamCong.
   Dùng: trang thống kê (cầu nối /Payroll/TncnApi/gc-dc-*) và phân bổ chi phí dự án (giờ người × dự án co giãn theo tổng giờ đã sửa).
   Giống nhau PROD + DEV. */
IF OBJECT_ID('dbo.HR_GIOCONG_DIEUCHINH', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HR_GIOCONG_DIEUCHINH
    (
        Id         BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HR_GIOCONG_DIEUCHINH PRIMARY KEY,
        Nam        INT NOT NULL,
        Thang      INT NOT NULL,
        TaiKhoanId UNIQUEIDENTIFIER NULL,
        UserName   NVARCHAR(256) NOT NULL,
        Cot        VARCHAR(40) NOT NULL,
        Loai       VARCHAR(10) NOT NULL DEFAULT 'SUA',      -- SUA | PHUCHOI
        GiaTriGoc  DECIMAL(18,2) NULL,
        GiaTriMoi  DECIMAL(18,2) NULL,
        LyDo       NVARCHAR(500) NULL,
        IsHieuLuc  BIT NOT NULL DEFAULT 1,
        NguoiSua   NVARCHAR(256) NULL,
        NgaySua    DATETIME NOT NULL DEFAULT GETDATE()
    );
    CREATE INDEX IX_HR_GIOCONG_DIEUCHINH ON dbo.HR_GIOCONG_DIEUCHINH (Nam, Thang, UserName, Cot, IsHieuLuc);
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_GioCong_DieuChinh_DS
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT);
    SELECT (SELECT (SELECT d.UserName, d.Cot, d.GiaTriGoc, d.GiaTriMoi, d.LyDo, d.NguoiSua, NgaySua = CONVERT(VARCHAR(16), d.NgaySua, 120),
                           SoLan = (SELECT COUNT(*) FROM dbo.HR_GIOCONG_DIEUCHINH x WHERE x.Nam = d.Nam AND x.Thang = d.Thang AND x.UserName = d.UserName AND x.Cot = d.Cot)
                    FROM dbo.HR_GIOCONG_DIEUCHINH d
                    WHERE d.Nam = @Nam AND d.Thang = @Thang AND d.IsHieuLuc = 1 AND d.Loai = 'SUA'
                    FOR JSON PATH, INCLUDE_NULL_VALUES) AS Dong
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_GioCong_DieuChinh_LichSu
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @U NVARCHAR(256) = JSON_VALUE(@ThamSo, '$.UserName');
    SELECT (SELECT (SELECT Cot, Loai, GiaTriGoc, GiaTriMoi, LyDo, IsHieuLuc, NguoiSua, NgaySua = CONVERT(VARCHAR(16), NgaySua, 120)
                    FROM dbo.HR_GIOCONG_DIEUCHINH WHERE Nam = @Nam AND Thang = @Thang AND UserName = @U ORDER BY Id DESC
                    FOR JSON PATH, INCLUDE_NULL_VALUES) AS Dong
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_GioCong_DieuChinh_Luu
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @U NVARCHAR(256) = JSON_VALUE(@ThamSo, '$.UserName'), @Cot VARCHAR(40) = JSON_VALUE(@ThamSo, '$.Cot'),
            @Goc DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.GiaTriGoc') AS DECIMAL(18,2)),
            @Moi DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.GiaTriMoi') AS DECIMAL(18,2)),
            @LyDo NVARCHAR(500) = NULLIF(JSON_VALUE(@ThamSo, '$.LyDo'), N'');
    IF @Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12 OR ISNULL(@U, N'') = N'' OR @Cot NOT IN ('SoGioCong', 'SoGioOT', 'SoGioCongOTWeekend', 'SoNgayChamCong')
        THROW 50001, N'Thiếu tháng, nhân sự hoặc cột giờ công cần sửa.', 1;
    DECLARE @TK UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @U);
    -- số gốc = số gốc của lần sửa đầu tiên còn hiệu lực (giữ nguyên số hệ thống)
    SELECT TOP 1 @Goc = ISNULL(GiaTriGoc, @Goc) FROM dbo.HR_GIOCONG_DIEUCHINH
    WHERE Nam = @Nam AND Thang = @Thang AND UserName = @U AND Cot = @Cot AND IsHieuLuc = 1 ORDER BY Id;
    UPDATE dbo.HR_GIOCONG_DIEUCHINH SET IsHieuLuc = 0 WHERE Nam = @Nam AND Thang = @Thang AND UserName = @U AND Cot = @Cot AND IsHieuLuc = 1;
    IF @Moi IS NULL OR @Moi = @Goc
        INSERT dbo.HR_GIOCONG_DIEUCHINH (Nam, Thang, TaiKhoanId, UserName, Cot, Loai, GiaTriGoc, GiaTriMoi, LyDo, IsHieuLuc, NguoiSua)
        VALUES (@Nam, @Thang, @TK, @U, @Cot, 'PHUCHOI', @Goc, NULL, ISNULL(@LyDo, N'Phục hồi số hệ thống'), 0, @Nguoi);
    ELSE
        INSERT dbo.HR_GIOCONG_DIEUCHINH (Nam, Thang, TaiKhoanId, UserName, Cot, Loai, GiaTriGoc, GiaTriMoi, LyDo, IsHieuLuc, NguoiSua)
        VALUES (@Nam, @Thang, @TK, @U, @Cot, 'SUA', @Goc, @Moi, @LyDo, 1, @Nguoi);
    EXEC dbo.sp_HR_GioCong_DieuChinh_DS @ThamSo, @Nguoi;
END
GO

/* ===== Mở rộng: sửa TỪNG DÒNG chi tiết làm thêm giờ (trang «Chi tiết giờ làm thêm», sp_ThongKe_DanhSachOT_ChiTiet) =====
   Cot = 'OT_CT', ChiTietId = DUAN_QUANLYCONGVIEC_CHITIET.Id, CuoiTuan = 1 nếu ngày hoàn thành là T7/CN.
   Số đã sửa chảy vào: tổng OT của người trên trang Thống kê giờ công (cộng chênh lệch) và fn_DUAN_GioCong_ThongKe (phân bổ chi phí). */
IF COL_LENGTH('dbo.HR_GIOCONG_DIEUCHINH', 'ChiTietId') IS NULL ALTER TABLE dbo.HR_GIOCONG_DIEUCHINH ADD ChiTietId UNIQUEIDENTIFIER NULL;
IF COL_LENGTH('dbo.HR_GIOCONG_DIEUCHINH', 'CuoiTuan') IS NULL ALTER TABLE dbo.HR_GIOCONG_DIEUCHINH ADD CuoiTuan BIT NULL;
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_GioCong_DieuChinh_DS
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT);
    SELECT (SELECT
        Dong = JSON_QUERY((SELECT d.UserName, d.Cot, d.GiaTriGoc, d.GiaTriMoi, d.LyDo, d.NguoiSua, NgaySua = CONVERT(VARCHAR(16), d.NgaySua, 120),
                           SoLan = (SELECT COUNT(*) FROM dbo.HR_GIOCONG_DIEUCHINH x WHERE x.Nam = d.Nam AND x.Thang = d.Thang AND x.UserName = d.UserName AND x.Cot = d.Cot AND x.ChiTietId IS NULL)
                    FROM dbo.HR_GIOCONG_DIEUCHINH d
                    WHERE d.Nam = @Nam AND d.Thang = @Thang AND d.IsHieuLuc = 1 AND d.Loai = 'SUA' AND d.ChiTietId IS NULL
                    FOR JSON PATH, INCLUDE_NULL_VALUES)),
        -- chênh lệch từ các dòng chi tiết OT đã sửa, cộng vào OT ngày thường / cuối tuần của người
        OT = JSON_QUERY((SELECT d.UserName, CuoiTuan = ISNULL(d.CuoiTuan, 0), Them = SUM(d.GiaTriMoi - ISNULL(d.GiaTriGoc, 0)), SoDong = COUNT(*)
                    FROM dbo.HR_GIOCONG_DIEUCHINH d
                    WHERE d.Nam = @Nam AND d.Thang = @Thang AND d.IsHieuLuc = 1 AND d.Loai = 'SUA' AND d.Cot = 'OT_CT'
                    GROUP BY d.UserName, ISNULL(d.CuoiTuan, 0) FOR JSON PATH))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_GioCong_DieuChinh_ChiTiet
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT (SELECT (SELECT d.ChiTietId, d.GiaTriGoc, d.GiaTriMoi, d.LyDo, d.NguoiSua, NgaySua = CONVERT(VARCHAR(16), d.NgaySua, 120)
                    FROM dbo.HR_GIOCONG_DIEUCHINH d
                    WHERE d.IsHieuLuc = 1 AND d.Loai = 'SUA' AND d.Cot = 'OT_CT'
                      AND d.ChiTietId IN (SELECT TRY_CAST(value AS UNIQUEIDENTIFIER) FROM OPENJSON(@ThamSo, '$.Ids'))
                    FOR JSON PATH, INCLUDE_NULL_VALUES) AS Dong
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_GioCong_DieuChinh_LichSu
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @U NVARCHAR(256) = JSON_VALUE(@ThamSo, '$.UserName'), @Ct UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.ChiTietId') AS UNIQUEIDENTIFIER);
    SELECT (SELECT (SELECT Cot, Loai, GiaTriGoc, GiaTriMoi, LyDo, IsHieuLuc, NguoiSua, NgaySua = CONVERT(VARCHAR(16), NgaySua, 120)
                    FROM dbo.HR_GIOCONG_DIEUCHINH
                    WHERE (@Ct IS NOT NULL AND ChiTietId = @Ct) OR (@Ct IS NULL AND Nam = @Nam AND Thang = @Thang AND UserName = @U)
                    ORDER BY Id DESC FOR JSON PATH, INCLUDE_NULL_VALUES) AS Dong
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_GioCong_DieuChinh_Luu
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @U NVARCHAR(256) = JSON_VALUE(@ThamSo, '$.UserName'), @Cot VARCHAR(40) = JSON_VALUE(@ThamSo, '$.Cot'),
            @Ct UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.ChiTietId') AS UNIQUEIDENTIFIER),
            @Goc DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.GiaTriGoc') AS DECIMAL(18,2)),
            @Moi DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.GiaTriMoi') AS DECIMAL(18,2)),
            @LyDo NVARCHAR(500) = NULLIF(JSON_VALUE(@ThamSo, '$.LyDo'), N''), @TK UNIQUEIDENTIFIER, @CN BIT = NULL;
    IF @Ct IS NOT NULL
    BEGIN   -- dòng chi tiết OT: tháng, người, ngày lấy từ chính chi tiết công việc
        SELECT TOP 1 @Nam = YEAR(CT.NgayHoanThanh), @Thang = MONTH(CT.NgayHoanThanh), @TK = CV.NguoiThucHienId, @Cot = 'OT_CT',
               @CN = CASE WHEN DATEDIFF(DAY, '19000101', CT.NgayHoanThanh) % 7 >= 5 THEN 1 ELSE 0 END
        FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = CT.CongViecId WHERE CT.Id = @Ct;
        SELECT @U = UserName FROM dbo.TAIKHOAN WHERE Id = @TK;
        IF @U IS NULL THROW 50002, N'Không tìm thấy dòng chi tiết công việc.', 1;
    END
    ELSE SET @TK = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @U);
    IF @Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12 OR ISNULL(@U, N'') = N'' OR @Cot NOT IN ('SoGioCong', 'SoGioOT', 'SoGioCongOTWeekend', 'SoNgayChamCong', 'OT_CT')
        THROW 50001, N'Thiếu tháng, nhân sự hoặc cột giờ công cần sửa.', 1;
    SELECT TOP 1 @Goc = ISNULL(GiaTriGoc, @Goc) FROM dbo.HR_GIOCONG_DIEUCHINH
    WHERE Nam = @Nam AND Thang = @Thang AND UserName = @U AND Cot = @Cot AND ISNULL(ChiTietId, '00000000-0000-0000-0000-000000000000') = ISNULL(@Ct, '00000000-0000-0000-0000-000000000000') AND IsHieuLuc = 1 ORDER BY Id;
    UPDATE dbo.HR_GIOCONG_DIEUCHINH SET IsHieuLuc = 0
    WHERE Nam = @Nam AND Thang = @Thang AND UserName = @U AND Cot = @Cot AND ISNULL(ChiTietId, '00000000-0000-0000-0000-000000000000') = ISNULL(@Ct, '00000000-0000-0000-0000-000000000000') AND IsHieuLuc = 1;
    IF @Moi IS NULL OR @Moi = @Goc
        INSERT dbo.HR_GIOCONG_DIEUCHINH (Nam, Thang, TaiKhoanId, UserName, Cot, ChiTietId, CuoiTuan, Loai, GiaTriGoc, GiaTriMoi, LyDo, IsHieuLuc, NguoiSua)
        VALUES (@Nam, @Thang, @TK, @U, @Cot, @Ct, @CN, 'PHUCHOI', @Goc, NULL, ISNULL(@LyDo, N'Phục hồi số hệ thống'), 0, @Nguoi);
    ELSE
        INSERT dbo.HR_GIOCONG_DIEUCHINH (Nam, Thang, TaiKhoanId, UserName, Cot, ChiTietId, CuoiTuan, Loai, GiaTriGoc, GiaTriMoi, LyDo, IsHieuLuc, NguoiSua)
        VALUES (@Nam, @Thang, @TK, @U, @Cot, @Ct, @CN, 'SUA', @Goc, @Moi, @LyDo, 1, @Nguoi);
    IF @Ct IS NOT NULL
        EXEC dbo.sp_HR_GioCong_DieuChinh_ChiTiet @ThamSo = N'{"Ids":[]}', @Nguoi = @Nguoi;   -- trả kết quả rỗng; trang OT đọc lại theo Ids
    ELSE
        EXEC dbo.sp_HR_GioCong_DieuChinh_DS @ThamSo, @Nguoi;
END
GO
