USE [QUANLYDUAN_2024_DEV]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Author:      nhidh
-- Create date: 06-11-2026
-- Description: Lấy danh sách phụ cấp khác phân trang (LoaiPhuCapId trỏ HR_DM_PHUCAP)
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_NHANSU_PHUCAP_KHAC_GetListPaging]
    @iTextSearch        NVARCHAR(4000) = NULL,
    @iLoaiPhuCapId      UNIQUEIDENTIFIER = NULL,
    @iIsDinhKy          BIGINT = NULL,
    @iTuNgay            DATETIME = NULL,
    @iDenNgay           DATETIME = NULL,
    @iIsActived         BIT = NULL,
    @iPageIndex         INT = 0,
    @iRowsPerPage       INT = 20,
    @oTotalRow          BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        T.Id,
        T.LoaiPhuCapId,
        ISNULL(PC.TenPhuCap, N'Phụ cấp khác') AS TenLoaiPhuCap,
        ISNULL(T.NoiDung, N'') AS NoiDung,
        ISNULL(T.IsDinhKy, 0) AS IsDinhKy,
        T.NgayThucHien,
        T.TuNgay,
        T.DenNgay,
        ISNULL(T.ThanhTien, 0) AS ThanhTien,
        ISNULL((
            SELECT COUNT(1)
            FROM dbo.NHANSU_PHUCAP_KHAC_CHITIET CT
            WHERE CT.PhuCapKhacId = T.Id AND ISNULL(CT.IsDeleted, 0) = 0
        ), 0) AS SoLuongNhanSu,
        ISNULL(T.GhiChu, N'') AS GhiChu,
        T.NgayTao,
        T.NguoiTao,
        T.NgaySua,
        T.NguoiSua,
        ISNULL(T.IsActived, 0) AS IsActived
    INTO #TEMP
    FROM dbo.NHANSU_PHUCAP_KHAC T
    LEFT JOIN dbo.HR_DM_PHUCAP PC
        ON PC.Id = T.LoaiPhuCapId
       AND ISNULL(PC.IsDeleted, 0) = 0
    WHERE ISNULL(T.IsDeleted, 0) = 0
        AND (@iIsActived IS NULL OR T.IsActived = @iIsActived)
        AND (@iLoaiPhuCapId IS NULL OR T.LoaiPhuCapId = @iLoaiPhuCapId)
        AND (@iIsDinhKy IS NULL OR T.IsDinhKy = @iIsDinhKy)
        AND (
            @iTuNgay IS NULL
            OR (T.IsDinhKy = 1 AND (T.DenNgay IS NULL OR T.DenNgay >= @iTuNgay))
            OR (T.IsDinhKy = 0 AND T.NgayThucHien >= @iTuNgay)
        )
        AND (
            @iDenNgay IS NULL
            OR (T.IsDinhKy = 1 AND T.TuNgay <= @iDenNgay)
            OR (T.IsDinhKy = 0 AND T.NgayThucHien <= @iDenNgay)
        )
        AND (
            ISNULL(@iTextSearch, '') = ''
            OR T.NoiDung LIKE N'%' + @iTextSearch + '%'
            OR T.GhiChu LIKE N'%' + @iTextSearch + '%'
            OR PC.TenPhuCap LIKE N'%' + @iTextSearch + '%'
        );

    SET @oTotalRow = (SELECT COUNT(1) FROM #TEMP);

    SELECT *
    FROM #TEMP
    ORDER BY NgayTao DESC
    OFFSET (@iPageIndex * @iRowsPerPage) ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;
END
GO
