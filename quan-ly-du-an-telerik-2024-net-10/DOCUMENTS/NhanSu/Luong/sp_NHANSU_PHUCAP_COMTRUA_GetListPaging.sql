USE [QUANLYDUAN_2024_DEV]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Author:      nhidh
-- Create date: 05-11-2026
-- Description: Lấy danh sách cấu hình phụ cấp cơm trưa phân trang
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_NHANSU_PHUCAP_COMTRUA_GetListPaging]
    @iTextSearch        NVARCHAR(4000) = NULL,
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
        T.NgayApDung,
        ISNULL(T.MoTa, N'') AS MoTa,
        T.NgayTao,
        T.NguoiTao,
        T.NgaySua,
        T.NguoiSua,
        ISNULL(T.IsActived, 0) AS IsActived
    INTO #TEMP
    FROM dbo.NHANSU_PHUCAP_COMTRUA T
    WHERE ISNULL(T.IsDeleted, 0) = 0
        AND (@iIsActived IS NULL OR T.IsActived = @iIsActived)
        AND (@iTuNgay IS NULL OR T.NgayApDung >= @iTuNgay)
        AND (@iDenNgay IS NULL OR T.NgayApDung <= @iDenNgay)
        AND (
            ISNULL(@iTextSearch, '') = ''
            OR T.MoTa LIKE N'%' + @iTextSearch + '%'
        );

    SET @oTotalRow = (SELECT COUNT(1) FROM #TEMP);

    SELECT *
    FROM #TEMP
    ORDER BY NgayApDung DESC, NgayTao DESC
    OFFSET (@iPageIndex * @iRowsPerPage) ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;
END
GO
