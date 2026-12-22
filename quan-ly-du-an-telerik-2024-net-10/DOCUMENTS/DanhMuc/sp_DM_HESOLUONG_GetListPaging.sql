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
-- Create date: 23-10-2026
-- Description:	Lấy danh sách hệ số lương
-- =============================================
ALTER PROCEDURE sp_DM_HESOLUONG_GetListPaging
	-- Add the parameters for the stored procedure here
	@iTextSearch		NVARCHAR(4000) = NULL,
	@iChucDanhId		UNIQUEIDENTIFIER = NULL,
	@iPageIndex			INT = 0,
	@iRowsPerPage		INT = 20,
	@oTotalRow			BIGINT OUTPUT
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
	SELECT
		T.*,
		CD.TenGoi AS ChucDanh
	INTO #TEMP
	FROM DM_HESOLUONG T
	LEFT JOIN DM_CHUCDANH CD ON CD.Id = T.ChucDanhId AND ISNULL(CD.IsDeleted, 0) = 0
	WHERE ISNULL(T.IsDeleted, 0) = 0
	AND (
		@iChucDanhId IS NULL
		OR T.ChucDanhId = @iChucDanhId
	)
	AND (
		ISNULL(@iTextSearch, '') = '' OR
		T.MaNgach LIKE N'%' + @iTextSearch + '%' OR
		CD.TenGoi LIKE N'%' + @iTextSearch + '%'
	)

	SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);

	SELECT *
	FROM #TEMP
	ORDER BY NgaySua DESC, NgayTao DESC
	OFFSET @iPageIndex * @iRowsPerPage ROWS
	FETCH NEXT @iRowsPerPage ROWS ONLY;
END
GO
