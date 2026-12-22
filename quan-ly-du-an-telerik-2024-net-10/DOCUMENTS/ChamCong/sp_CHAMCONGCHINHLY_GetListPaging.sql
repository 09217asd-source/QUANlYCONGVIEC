-- =============================================
-- Author:		nhidh
-- Create date: 18-11-2026
-- Update:		01-12-2026 - Map nhân sự theo CCCD: tìm kiếm thêm theo CCCD
-- Description:	Lấy danh sách chấm công chỉnh lý
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_CHAMCONGCHINHLY_GetListPaging]
	@iTuNgay		DATETIME      = NULL,
    @iDenNgay		DATETIME      = NULL,
	@iTextSearch	NVARCHAR(4000),
    @iPageIndex		INT,
    @iRowsPerPage	INT,
    @oTotalRow		BIGINT OUTPUT
AS
BEGIN
	SET NOCOUNT ON;

	SELECT
        DL.*,
        ns.HoTen
    INTO #TEMP
    FROM CHINHLY_DULIEUCHAMCONG DL
    LEFT JOIN dbo.THONGTINNHANSU AS ns
        ON ns.Id = DL.NhanSuId
       AND ns.IsDeleted = 0
    WHERE ISNULL(DL.IsDeleted, 0) = 0
    AND (
        ISNULL(@iTextSearch, '') = ''
        OR DL.MaNhanSu LIKE N'%' + @iTextSearch + '%'
        OR NS.HoTen LIKE N'%' + @iTextSearch + '%'
        OR DL.CCCD LIKE N'%' + @iTextSearch + '%'
    )
    AND
    (
        @iTuNgay IS NULL
        OR CAST(DL.Ngay AS DATE) >= CAST(@iTuNgay AS DATE)
    )
    AND
    (
        @iDenNgay IS NULL
        OR CAST(DL.Ngay AS DATE) <= CAST(@iDenNgay AS DATE)
    )

    SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP)

    SELECT *
    FROM #TEMP
    ORDER BY Ngay DESC, MaNhanSu, HoTen
    OFFSET @iPageIndex * @iRowsPerPage ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY
END
GO
