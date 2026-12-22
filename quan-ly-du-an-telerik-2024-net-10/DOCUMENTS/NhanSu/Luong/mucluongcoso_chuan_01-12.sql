/* 01/12/2026 — MỨC LƯƠNG CƠ SỞ (Lmin) THEO SHEET «các mức lương MIN» (file Thang lương 01.01.2026): số công ty nhân với hệ số.
   = Mức lương tối thiểu vùng I:
     01/01/2020 – 30/06/2022  4.420.000  NĐ 90/2019/NĐ-CP
     01/07/2022 – 30/06/2024  4.680.000  NĐ 38/2022/NĐ-CP
     01/07/2024 – 31/12/2025  4.960.000  NĐ 74/2024/NĐ-CP
     01/01/2026 – (nay)       5.310.000  NĐ 293/2025/NĐ-CP
   Trước đây HR_DM_MUCLUONG_COSO chứa lương cơ sở nhà nước (1,15–1,8 triệu) và dòng sai «5.310.000 từ 01/07/2024 – NĐ 73/2024».
   → ẩn (IsDeleted = 1, giữ lại) các dòng cũ, thêm 4 dòng đúng. Sao lưu _bk_mucluongcoso_20261201. Chạy lại được.
   sp_HR_MucLuongCoSo_Luu: thêm / sửa trực tiếp trên sheet «Mức lương cơ sở» của Sổ lương (cầu nối /Payroll/TncnApi/mlcs-luu),
   tự khép «đến ngày» của mức liền trước. Giống nhau PROD + DEV. */
IF OBJECT_ID('dbo._bk_mucluongcoso_20261201') IS NULL SELECT * INTO dbo._bk_mucluongcoso_20261201 FROM dbo.HR_DM_MUCLUONG_COSO;
GO
IF NOT EXISTS (SELECT 1 FROM dbo.HR_DM_MUCLUONG_COSO WHERE ISNULL(IsDeleted, 0) = 0 AND CanCuPhapLy = N'Nghị định 293/2025/NĐ-CP')
BEGIN
    UPDATE dbo.HR_DM_MUCLUONG_COSO SET IsDeleted = 1, GhiChu = LEFT(ISNULL(GhiChu, N'') + N' [01/12/2026: thay bằng mức lương tối thiểu vùng I theo sheet «các mức lương MIN»]', 1000)
    WHERE ISNULL(IsDeleted, 0) = 0;
    INSERT dbo.HR_DM_MUCLUONG_COSO (Id, TuNgay, DenNgay, MucLuongCoSo, CanCuPhapLy, GhiChu, IsActived, IsDeleted, NgayTao, NguoiTao)
    VALUES (NEWID(), '2020-01-01', '2022-06-30', 4420000, N'Nghị định 90/2019/NĐ-CP', N'Lương tối thiểu vùng I', 1, 0, GETDATE(), N'mlcs-2026'),
           (NEWID(), '2022-07-01', '2024-06-30', 4680000, N'Nghị định 38/2022/NĐ-CP', N'Lương tối thiểu vùng I', 1, 0, GETDATE(), N'mlcs-2026'),
           (NEWID(), '2024-07-01', '2025-12-31', 4960000, N'Nghị định 74/2024/NĐ-CP', N'Lương tối thiểu vùng I', 1, 0, GETDATE(), N'mlcs-2026'),
           (NEWID(), '2026-01-01', NULL,         5310000, N'Nghị định 293/2025/NĐ-CP', N'Lương tối thiểu vùng I', 1, 0, GETDATE(), N'mlcs-2026');
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_MucLuongCoSo_Luu
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @Id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.Id') AS UNIQUEIDENTIFIER),
            @Tu DATE = TRY_CAST(JSON_VALUE(@ThamSo, '$.TuNgay') AS DATE), @Den DATE = TRY_CAST(JSON_VALUE(@ThamSo, '$.DenNgay') AS DATE),
            @Muc DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.MucLuongCoSo') AS DECIMAL(18,2)),
            @CanCu NVARCHAR(255) = JSON_VALUE(@ThamSo, '$.CanCuPhapLy'), @GhiChu NVARCHAR(1000) = JSON_VALUE(@ThamSo, '$.GhiChu'),
            @Xoa BIT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.Xoa') AS BIT), 0);
    BEGIN TRAN;
    IF @Xoa = 1 AND @Id IS NOT NULL
        UPDATE dbo.HR_DM_MUCLUONG_COSO SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @Id;
    ELSE
    BEGIN
        IF @Tu IS NULL OR ISNULL(@Muc, 0) <= 0 THROW 50001, N'Nhập «từ ngày» và mức lương cơ sở lớn hơn 0.', 1;
        IF @Den IS NOT NULL AND @Den < @Tu THROW 50002, N'«Đến ngày» phải sau «từ ngày».', 1;
        IF @Id IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.HR_DM_MUCLUONG_COSO WHERE Id = @Id)
        BEGIN
            SET @Id = NEWID();
            INSERT dbo.HR_DM_MUCLUONG_COSO (Id, TuNgay, DenNgay, MucLuongCoSo, CanCuPhapLy, GhiChu, IsActived, IsDeleted, NgayTao, NguoiTao)
            VALUES (@Id, @Tu, @Den, @Muc, @CanCu, @GhiChu, 1, 0, GETDATE(), @Nguoi);
        END
        ELSE
            UPDATE dbo.HR_DM_MUCLUONG_COSO SET TuNgay = @Tu, DenNgay = @Den, MucLuongCoSo = @Muc, CanCuPhapLy = @CanCu, GhiChu = @GhiChu, NgaySua = GETDATE(), NguoiSua = @Nguoi
            WHERE Id = @Id;
        -- khép mức liền trước: đến ngày = từ ngày của mức này − 1
        UPDATE p SET p.DenNgay = DATEADD(DAY, -1, @Tu), p.NgaySua = GETDATE(), p.NguoiSua = @Nguoi
        FROM dbo.HR_DM_MUCLUONG_COSO p
        WHERE p.Id = (SELECT TOP 1 x.Id FROM dbo.HR_DM_MUCLUONG_COSO x WHERE ISNULL(x.IsDeleted, 0) = 0 AND x.Id <> @Id AND x.TuNgay < @Tu ORDER BY x.TuNgay DESC)
          AND (p.DenNgay IS NULL OR p.DenNgay >= @Tu);
    END
    IF EXISTS (SELECT 1 FROM dbo.HR_DM_MUCLUONG_COSO a JOIN dbo.HR_DM_MUCLUONG_COSO b ON a.Id < b.Id
               WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(b.IsDeleted, 0) = 0
                 AND a.TuNgay <= ISNULL(b.DenNgay, '9999-12-31') AND b.TuNgay <= ISNULL(a.DenNgay, '9999-12-31'))
        THROW 50003, N'Các mức lương cơ sở bị chồng thời gian — kiểm tra lại từ ngày / đến ngày.', 1;
    COMMIT;
    SELECT (SELECT (SELECT Id, TuNgay = CONVERT(VARCHAR(10), TuNgay, 23), DenNgay = CONVERT(VARCHAR(10), DenNgay, 23), MucLuongCoSo, CanCuPhapLy, GhiChu
                    FROM dbo.HR_DM_MUCLUONG_COSO WHERE ISNULL(IsDeleted, 0) = 0 ORDER BY TuNgay FOR JSON PATH, INCLUDE_NULL_VALUES) AS Dong
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
