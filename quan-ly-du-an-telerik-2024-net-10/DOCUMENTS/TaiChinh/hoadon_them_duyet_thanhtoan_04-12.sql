-- =====================================================================
-- Hoá đơn GTGT (Kế toán › HĐĐT) — bổ sung theo hình Drive «HĐ GTGT mua vào / bán ra» (04/12/2026, lượt 21)
--   Mô tả khoản chi · Thanh toán từ tài khoản (DM tài khoản chuyển) · Người duyệt
-- Bảng phụ KT_HOADON_THEM (1–1 với KT_HOADON) — KHÔNG thêm cột vào bảng EF KT_HOADON
--   → BE cũ / BE mới đều chạy được dù bảng này chưa có (HoaDonService bắt lỗi, bỏ qua).
-- SP sp_KT_HoaDonThem: DOC (@iJson {"Ids":[...]} hoặc {} = tất cả) | LUU (@iJson {HoaDonId, MoTaKhoanChi, TaiKhoanChuyenId, TenTaiKhoanChuyen, NguoiDuyetId, TenNguoiDuyet})
-- Idempotent. Trạng thái chạy: DEV + PROD 04/12/2026 (PROD theo lệnh chủ dự án «Chạy lên PROD»)
-- =====================================================================
IF OBJECT_ID('dbo.KT_HOADON_THEM','U') IS NULL
BEGIN
    CREATE TABLE dbo.KT_HOADON_THEM(
        HoaDonId          UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_KT_HOADON_THEM PRIMARY KEY,
        MoTaKhoanChi      NVARCHAR(1000) NULL,
        TaiKhoanChuyenId  UNIQUEIDENTIFIER NULL,
        TenTaiKhoanChuyen NVARCHAR(300) NULL,
        NguoiDuyetId      UNIQUEIDENTIFIER NULL,
        TenNguoiDuyet     NVARCHAR(200) NULL,
        NguoiSua          NVARCHAR(100) NULL,
        NgaySua           DATETIME NOT NULL CONSTRAINT DF_KT_HOADON_THEM_NgaySua DEFAULT (GETDATE()),
        CONSTRAINT FK_KT_HOADON_THEM_HOADON FOREIGN KEY (HoaDonId) REFERENCES dbo.KT_HOADON(Id)
    );
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_KT_HoaDonThem
    @iUserName NVARCHAR(100), @iThaoTac VARCHAR(10), @iJson NVARCHAR(MAX)
AS
BEGIN
    -- Hoá đơn GTGT: mô tả khoản chi / TK thanh toán / người duyệt (bảng phụ KT_HOADON_THEM) — 04/12/2026
    SET NOCOUNT ON;
    DECLARE @tt VARCHAR(10) = UPPER(ISNULL(@iThaoTac,'DOC'));
    IF ISJSON(ISNULL(@iJson,'{}')) = 0 THROW 51201, N'Dữ liệu gửi lên không hợp lệ.', 1;
    IF @tt = 'DOC'
    BEGIN
        SELECT CAST(t.HoaDonId AS VARCHAR(36)) AS HoaDonId, t.MoTaKhoanChi,
               CAST(t.TaiKhoanChuyenId AS VARCHAR(36)) AS TaiKhoanChuyenId, t.TenTaiKhoanChuyen,
               CAST(t.NguoiDuyetId AS VARCHAR(36)) AS NguoiDuyetId, t.TenNguoiDuyet
        FROM dbo.KT_HOADON_THEM t
        WHERE NOT EXISTS (SELECT 1 FROM OPENJSON(@iJson,'$.Ids'))
           OR t.HoaDonId IN (SELECT TRY_CAST([value] AS UNIQUEIDENTIFIER) FROM OPENJSON(@iJson,'$.Ids'));
        RETURN;
    END
    IF @tt <> 'LUU' THROW 51202, N'Thao tác không hợp lệ.', 1;
    DECLARE @id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson,'$.HoaDonId') AS UNIQUEIDENTIFIER);
    IF @id IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.KT_HOADON WHERE Id = @id AND IsDeleted = 0)
        THROW 51203, N'Không tìm thấy hoá đơn.', 1;
    DECLARE @mota NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson,'$.MoTaKhoanChi'))),''),
            @tk UNIQUEIDENTIFIER = TRY_CAST(NULLIF(JSON_VALUE(@iJson,'$.TaiKhoanChuyenId'),'') AS UNIQUEIDENTIFIER),
            @tkTen NVARCHAR(300) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson,'$.TenTaiKhoanChuyen'))),''),
            @nd UNIQUEIDENTIFIER = TRY_CAST(NULLIF(JSON_VALUE(@iJson,'$.NguoiDuyetId'),'') AS UNIQUEIDENTIFIER),
            @ndTen NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson,'$.TenNguoiDuyet'))),'');
    IF @tk IS NULL SET @tkTen = NULL;
    IF @nd IS NULL SET @ndTen = NULL;
    -- tên người duyệt lấy theo tài khoản (không tin chuỗi gửi lên nếu tìm được)
    IF @nd IS NOT NULL
        SELECT @ndTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(tk.HoLot,'') + ' ' + ISNULL(tk.Ten,''))),''), @ndTen) FROM dbo.TAIKHOAN tk WHERE tk.Id = @nd;
    IF EXISTS (SELECT 1 FROM dbo.KT_HOADON_THEM WHERE HoaDonId = @id)
        UPDATE dbo.KT_HOADON_THEM SET MoTaKhoanChi=@mota, TaiKhoanChuyenId=@tk, TenTaiKhoanChuyen=@tkTen,
               NguoiDuyetId=@nd, TenNguoiDuyet=@ndTen, NguoiSua=@iUserName, NgaySua=GETDATE()
        WHERE HoaDonId = @id;
    ELSE IF @mota IS NOT NULL OR @tk IS NOT NULL OR @nd IS NOT NULL
        INSERT dbo.KT_HOADON_THEM(HoaDonId, MoTaKhoanChi, TaiKhoanChuyenId, TenTaiKhoanChuyen, NguoiDuyetId, TenNguoiDuyet, NguoiSua)
        VALUES (@id, @mota, @tk, @tkTen, @nd, @ndTen, @iUserName);
    SELECT CAST(@id AS VARCHAR(36)) AS HoaDonId;
END
GO
