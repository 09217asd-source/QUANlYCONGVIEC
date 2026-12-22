-- ================================================
-- Template generated from Template Explorer using:
-- Create Procedure (New Menu).SQL
--
-- Use the Specify Values for Template Parameters 
-- command (Ctrl-Shift-M) to fill in the parameter 
-- values below.
--
-- This block of comments will not be included in
-- the definition of the procedure.
-- ================================================
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Author:		nhidh
-- Create date: 24-10-2026
-- Description:	Lấy danh sách danh mục hình thức đào tạo
-- =============================================
ALTER PROCEDURE sp_DM_HINHTHUCDAOTAO_GetListPaging
	-- Add the parameters for the stored procedure here
	@iTextSearch	NVARCHAR(4000) = NULL,
	@iPageIndex		INT = 0,
	@iRowsPerPage	INT = 20,
	@oTotalRow		BIGINT OUTPUT
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
	SELECT *
	INTO #TEMP
	FROM DM_HINHTHUCDAOTAO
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
