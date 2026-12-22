/* 01/12/2026 — XẾP LẠI BẬC một dòng quá trình bậc lương (Quá trình thâm niên) cho khớp Thang bảng lương — lương thoả thuận (E) giữ nguyên.
   sp_HR_QuaTrinhThamNien_XepBac {HanhDong: GHI | PHUCHOI | DS, Id (dòng quá trình), BacMoi, LyDo}: đổi BacSo / BacLuong / BacLuongText (bậc/tổng),
   không đổi hệ số / mức đóng (căn cứ bảo hiểm & tham số đã duyệt). Lưu bản gốc + người + ngày + lý do (HR_QT_XEPBAC_LS), phục hồi được.
   Cầu nối qt-xepbac. PROD + DEV. */
IF OBJECT_ID('dbo.HR_QT_XEPBAC_LS') IS NULL
CREATE TABLE dbo.HR_QT_XEPBAC_LS (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_QT_XEPBAC_LS PRIMARY KEY DEFAULT NEWID(),
    QuaTrinhId UNIQUEIDENTIFIER NOT NULL, NhanSuId UNIQUEIDENTIFIER NOT NULL, BacCu INT NULL, BacMoi INT NOT NULL, GocJson NVARCHAR(MAX) NOT NULL,
    LyDo NVARCHAR(500) NOT NULL, NguoiSua NVARCHAR(100) NULL, NgaySua DATETIME NOT NULL DEFAULT GETDATE(),
    DaPhucHoi BIT NOT NULL DEFAULT 0, NguoiPhucHoi NVARCHAR(100) NULL, NgayPhucHoi DATETIME NULL);
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_QuaTrinhThamNien_XepBac
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @HD VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')), @Id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.Id') AS UNIQUEIDENTIFIER),
            @Bac INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.BacMoi') AS INT), @LyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.LyDo'))), N''), @Ns UNIQUEIDENTIFIER;
    IF @HD = 'GHI'
    BEGIN
        IF @LyDo IS NULL THROW 50901, N'Ghi lý do xếp lại bậc.', 1;
        DECLARE @Tong INT, @Cu INT;
        SELECT @Ns = NhanSuId, @Tong = ISNULL(NULLIF(TongBac, 0), 9), @Cu = BacSo FROM dbo.HR_QUATRINH_BACLUONG WHERE Id = @Id AND ISNULL(IsDeleted, 0) = 0;
        IF @Ns IS NULL THROW 50902, N'Không tìm thấy dòng quá trình.', 1;
        IF @Bac IS NULL OR @Bac < 1 OR @Bac > @Tong THROW 50903, N'Bậc mới không hợp lệ.', 1;
        BEGIN TRAN;
        INSERT dbo.HR_QT_XEPBAC_LS (QuaTrinhId, NhanSuId, BacCu, BacMoi, GocJson, LyDo, NguoiSua)
        SELECT q.Id, q.NhanSuId, q.BacSo, @Bac, (SELECT q.* FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @Nguoi FROM dbo.HR_QUATRINH_BACLUONG q WHERE q.Id = @Id;
        UPDATE dbo.HR_QUATRINH_BACLUONG SET BacSo = @Bac, BacLuong = @Bac, BacLuongText = CAST(@Bac AS VARCHAR(5)) + '/' + CAST(@Tong AS VARCHAR(5)),
               LyDo = LEFT(ISNULL(LyDo, N'') + N' · [xếp lại bậc ' + ISNULL(CAST(@Cu AS NVARCHAR(5)), N'?') + N' → ' + CAST(@Bac AS NVARCHAR(5)) + N': ' + @LyDo + N']', 500),
               NgaySua = GETDATE(), NguoiSua = @Nguoi
        WHERE Id = @Id;
        COMMIT;
    END
    ELSE IF @HD = 'PHUCHOI'
    BEGIN
        DECLARE @Q UNIQUEIDENTIFIER, @Goc NVARCHAR(MAX);
        SELECT @Q = QuaTrinhId, @Goc = GocJson, @Ns = NhanSuId FROM dbo.HR_QT_XEPBAC_LS WHERE Id = @Id AND DaPhucHoi = 0;
        IF @Q IS NULL THROW 50911, N'Không tìm thấy lần xếp bậc (hoặc đã phục hồi).', 1;
        IF EXISTS (SELECT 1 FROM dbo.HR_QT_XEPBAC_LS z JOIN dbo.HR_QT_XEPBAC_LS l ON l.Id = @Id WHERE z.QuaTrinhId = l.QuaTrinhId AND z.DaPhucHoi = 0 AND z.NgaySua > l.NgaySua)
            THROW 50912, N'Có lần xếp bậc mới hơn của dòng này — phục hồi lần mới hơn trước.', 1;
        BEGIN TRAN;
        UPDATE dbo.HR_QUATRINH_BACLUONG SET BacSo = TRY_CAST(JSON_VALUE(@Goc, '$.BacSo') AS INT), BacLuong = TRY_CAST(JSON_VALUE(@Goc, '$.BacLuong') AS INT),
               BacLuongText = JSON_VALUE(@Goc, '$.BacLuongText'), LyDo = JSON_VALUE(@Goc, '$.LyDo'), NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @Q;
        UPDATE dbo.HR_QT_XEPBAC_LS SET DaPhucHoi = 1, NguoiPhucHoi = @Nguoi, NgayPhucHoi = GETDATE() WHERE Id = @Id;
        COMMIT;
    END
    SELECT (SELECT Dong = JSON_QUERY(ISNULL((SELECT l.Id, l.QuaTrinhId, l.NhanSuId, n.HoTen, l.BacCu, l.BacMoi, l.LyDo, l.NguoiSua, NgaySua = CONVERT(VARCHAR(16), l.NgaySua, 120),
                                                   l.DaPhucHoi, l.NguoiPhucHoi, NgayPhucHoi = CONVERT(VARCHAR(16), l.NgayPhucHoi, 120)
                                            FROM dbo.HR_QT_XEPBAC_LS l JOIN dbo.THONGTINNHANSU n ON n.Id = l.NhanSuId
                                            WHERE @Ns IS NULL OR l.NhanSuId = @Ns ORDER BY l.NgaySua DESC FOR JSON PATH, INCLUDE_NULL_VALUES), '[]'))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
