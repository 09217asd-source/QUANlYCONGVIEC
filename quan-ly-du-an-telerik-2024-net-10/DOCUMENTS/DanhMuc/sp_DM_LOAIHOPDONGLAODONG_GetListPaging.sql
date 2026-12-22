SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Author:		nhidh
-- Create date: 25-11-2026
-- Description:	Lấy danh sách phân trang danh mục loại hợp đồng lao động
-- =============================================
CREATE OR ALTER PROCEDURE sp_DM_LOAIHOPDONGLAODONG_GetListPaging
	@iTextSearch	NVARCHAR(4000) = NULL,
	@iPageIndex		INT = 0,
	@iRowsPerPage	INT = 20,
	@oTotalRow		BIGINT OUTPUT
AS
BEGIN
	SET NOCOUNT ON;

	SELECT *
	INTO #TEMP
	FROM DM_LOAIHOPDONGLAODONG
	WHERE ISNULL(IsDeleted, 0) = 0
	AND (
		ISNULL(@iTextSearch, '') = '' OR
		TenGoi LIKE N'%' + @iTextSearch + '%' OR
		Ma LIKE N'%' + @iTextSearch + '%' OR
		GhiChu LIKE N'%' + @iTextSearch + '%'
	)

	SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);

	SELECT *
	FROM #TEMP
	ORDER BY NgaySua DESC, NgayTao DESC
	OFFSET @iPageIndex * @iRowsPerPage ROWS
	FETCH NEXT @iRowsPerPage ROWS ONLY;
END
GO
