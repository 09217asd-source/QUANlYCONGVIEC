/* 01/12/2026 — ĐƠN VỊ CHI TRẢ KHÁC ĐƠN VỊ NHÂN SỰ (trả hộ, tháng có tháng không).
   Nhân sự thuộc công ty A (theo đợt làm việc) nhưng tháng nào đó được công ty B tính / trả lương → ghi 1 dòng:
     HR_LUONG_DONVI_CHITRA (NhanSuId, TuThang, DenThang [yyyymm, trống = đến nay], DonViId = đơn vị chi trả, GhiChu).
   Sổ lương: lọc đơn vị B → người này hiện trong các tháng đó, có nhãn «đơn vị khác · <công ty A>»; chân sheet ghi số người trả hộ.
   Xem tất cả đơn vị → không đổi (tính chung). Cầu nối: ns-donvi (trả kèm TraHo) · ns-chitra (đọc) · ns-chitra-luu (thêm / sửa / xoá). PROD + DEV. */
IF OBJECT_ID('dbo.HR_LUONG_DONVI_CHITRA') IS NULL
CREATE TABLE dbo.HR_LUONG_DONVI_CHITRA (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_LUONG_DONVI_CHITRA PRIMARY KEY DEFAULT NEWID(),
    NhanSuId UNIQUEIDENTIFIER NOT NULL,
    TuThang INT NOT NULL,            -- yyyymm
    DenThang INT NULL,               -- yyyymm, NULL = đến nay
    DonViId UNIQUEIDENTIFIER NOT NULL,   -- đơn vị chi trả
    GhiChu NVARCHAR(500) NULL,
    IsDeleted BIT NOT NULL DEFAULT 0, NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NguoiTao NVARCHAR(100) NULL, NgaySua DATETIME NULL, NguoiSua NVARCHAR(100) NULL);
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_LuongDonViChiTra
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @Ns UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.NhanSuId') AS UNIQUEIDENTIFIER),
            @HD VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')),
            @Id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.Id') AS UNIQUEIDENTIFIER),
            @Tu INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.TuThang') AS INT), @Den INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.DenThang') AS INT),
            @Dv UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.DonViId') AS UNIQUEIDENTIFIER), @GhiChu NVARCHAR(500) = JSON_VALUE(@ThamSo, '$.GhiChu');
    IF @Ns IS NULL THROW 50501, N'Thiếu nhân sự.', 1;
    IF @HD IN ('LUU', 'XOA')
    BEGIN
        IF @HD = 'LUU'
        BEGIN
            IF @Tu IS NULL OR @Tu % 100 NOT BETWEEN 1 AND 12 OR @Dv IS NULL THROW 50502, N'Chọn đơn vị chi trả và từ tháng.', 1;
            IF @Den IS NOT NULL AND (@Den < @Tu OR @Den % 100 NOT BETWEEN 1 AND 12) THROW 50503, N'«Đến tháng» phải sau «từ tháng».', 1;
            IF @Id IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_DONVI_CHITRA WHERE Id = @Id)
                INSERT dbo.HR_LUONG_DONVI_CHITRA (NhanSuId, TuThang, DenThang, DonViId, GhiChu, NguoiTao) VALUES (@Ns, @Tu, @Den, @Dv, @GhiChu, @Nguoi);
            ELSE UPDATE dbo.HR_LUONG_DONVI_CHITRA SET TuThang = @Tu, DenThang = @Den, DonViId = @Dv, GhiChu = @GhiChu, NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @Id AND NhanSuId = @Ns;
        END
        ELSE UPDATE dbo.HR_LUONG_DONVI_CHITRA SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @Id AND NhanSuId = @Ns;
    END
    SELECT (SELECT NhanSuId = @Ns,
        Dong = JSON_QUERY(ISNULL((SELECT c.Id, c.TuThang, c.DenThang, c.DonViId, TenDonVi = LTRIM(RTRIM(v.TenGoi)), c.GhiChu, c.NguoiTao, NgayTao = CONVERT(VARCHAR(16), c.NgayTao, 120)
                                  FROM dbo.HR_LUONG_DONVI_CHITRA c LEFT JOIN dbo.DM_DONVI v ON v.Id = c.DonViId
                                  WHERE c.NhanSuId = @Ns AND c.IsDeleted = 0 ORDER BY c.TuThang FOR JSON PATH, INCLUDE_NULL_VALUES), '[]'))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
