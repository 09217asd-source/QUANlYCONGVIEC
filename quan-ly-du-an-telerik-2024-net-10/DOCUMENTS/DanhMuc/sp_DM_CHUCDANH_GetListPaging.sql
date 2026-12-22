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
-- Create date: 22-10-2026
-- Description:	Lấy danh sách chức danh
-- =============================================
ALTER PROCEDURE sp_DM_CHUCDANH_GetListPaging
	-- Add the parameters for the stored procedure here
	@iTextSearch		NVARCHAR(4000) = NULL,
	@iNhomChucDanhId	UNIQUEIDENTIFIER = NULL,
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
		NCD.TenGoi AS NhomChucDanh
	INTO #TEMP
	FROM DM_CHUCDANH T
	LEFT JOIN DM_NHOMCHUCDANH NCD ON NCD.Id = T.NhomChucDanhId AND ISNULL(NCD.IsDeleted, 0) = 0
	WHERE ISNULL(T.IsDeleted, 0) = 0
	AND (
		@iNhomChucDanhId IS NULL
		OR T.NhomChucDanhId = @iNhomChucDanhId
	)
	AND (
		ISNULL(@iTextSearch, '') = '' OR
		T.TenGoi LIKE N'%' + @iTextSearch + '%' OR
		T.Ma LIKE N'%' + @iTextSearch + '%' OR
		NCD.TenGoi LIKE N'%' + @iTextSearch + '%'
	)

	SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);

	SELECT *
	FROM #TEMP
	ORDER BY NgaySua DESC, NgayTao DESC
	OFFSET @iPageIndex * @iRowsPerPage ROWS
	FETCH NEXT @iRowsPerPage ROWS ONLY;
END
GO
