-- =============================================
-- STORE LẤY DANH SÁCH PHÂN TRANG HÌNH THỨC KHEN THƯỞNG
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_DM_HINHTHUCKHENTHUONG_GetListPaging]
	@iTextSearch NVARCHAR(4000),
	@iPageIndex INT,
	@iRowsPerPage INT,
	@oTotalRow BIGINT OUTPUT
AS
BEGIN
	SET NOCOUNT ON;

	DECLARE @TableTemp TABLE (Id UNIQUEIDENTIFIER);

	INSERT INTO @TableTemp
	SELECT KT.Id
	FROM dbo.DM_HINHTHUCKHENTHUONG KT
	WHERE KT.IsDeleted = 0
	AND
	(
		ISNULL(@iTextSearch, '') = '' OR
		KT.Ma LIKE N'%' + @iTextSearch + '%' OR
		KT.TenGoi LIKE N'%' + @iTextSearch + '%' OR
		KT.MoTa LIKE N'%' + @iTextSearch + '%'
	);

	SELECT KT.*
	FROM dbo.DM_HINHTHUCKHENTHUONG KT
	INNER JOIN @TableTemp D ON D.Id = KT.Id
	ORDER BY KT.NgaySua DESC, KT.NgayTao DESC
	OFFSET @iPageIndex * @iRowsPerPage ROWS
	FETCH NEXT @iRowsPerPage ROWS ONLY;

	SET @oTotalRow = (SELECT COUNT(*) FROM @TableTemp);
END
GO

-- =============================================
-- STORE LẤY DANH SÁCH PHÂN TRANG DANH HIỆU KHEN THƯỞNG
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_DM_DANHHIEUKHENTHUONG_GetListPaging]
	@iTextSearch NVARCHAR(4000),
	@iPageIndex INT,
	@iRowsPerPage INT,
	@oTotalRow BIGINT OUTPUT
AS
BEGIN
	SET NOCOUNT ON;

	DECLARE @TableTemp TABLE (Id UNIQUEIDENTIFIER);

	INSERT INTO @TableTemp
	SELECT KT.Id
	FROM dbo.DM_DANHHIEUKHENTHUONG KT
	WHERE KT.IsDeleted = 0
	AND
	(
		ISNULL(@iTextSearch, '') = '' OR
		KT.Ma LIKE N'%' + @iTextSearch + '%' OR
		KT.TenGoi LIKE N'%' + @iTextSearch + '%' OR
		KT.MoTa LIKE N'%' + @iTextSearch + '%'
	);

	SELECT KT.*
	FROM dbo.DM_DANHHIEUKHENTHUONG KT
	INNER JOIN @TableTemp D ON D.Id = KT.Id
	ORDER BY KT.NgaySua DESC, KT.NgayTao DESC
	OFFSET @iPageIndex * @iRowsPerPage ROWS
	FETCH NEXT @iRowsPerPage ROWS ONLY;

	SET @oTotalRow = (SELECT COUNT(*) FROM @TableTemp);
END
GO
