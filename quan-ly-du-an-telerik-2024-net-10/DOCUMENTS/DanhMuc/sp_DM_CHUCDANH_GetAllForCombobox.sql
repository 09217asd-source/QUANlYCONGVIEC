SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Author:		nhidh
-- Create date: 26-10-2026
-- Description:	Lấy danh sách chức danh cho combobox có group theo nhóm chức danh (Parent)
-- =============================================
CREATE OR ALTER PROCEDURE sp_DM_CHUCDANH_GetAllForCombobox
	@iNhomChucDanhId UNIQUEIDENTIFIER = NULL
AS
BEGIN
	SET NOCOUNT ON;

	SELECT
		CD.Id,
		LOWER(CAST(CD.Id AS NVARCHAR(50))) AS [Value],
		CD.TenGoi,
		CD.TenGoi AS [Text],
		CD.NhomChucDanhId,
		ISNULL(NCD.TenGoi, N'Chưa phân nhóm') AS [Parent]
	FROM dbo.DM_CHUCDANH CD
	LEFT JOIN dbo.DM_NHOMCHUCDANH NCD ON NCD.Id = CD.NhomChucDanhId AND ISNULL(NCD.IsDeleted, 0) = 0
	WHERE ISNULL(CD.IsDeleted, 0) = 0
	  AND ISNULL(CD.IsActived, 1) = 1
	  AND (@iNhomChucDanhId IS NULL OR CD.NhomChucDanhId = @iNhomChucDanhId)
	ORDER BY
		CASE WHEN CD.NhomChucDanhId IS NULL OR NCD.Id IS NULL THEN 1 ELSE 0 END ASC,
		ISNULL(NCD.TenGoi, N'Chưa phân nhóm') ASC,
		CD.TenGoi ASC;
END
GO
