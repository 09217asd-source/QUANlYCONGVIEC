SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Author:		nhidh
-- Create date: 24-10-2026
-- Description:	Lấy danh sách phòng ban cho combobox có group theo đơn vị (Parent)
-- =============================================
CREATE OR ALTER PROCEDURE sp_DM_PHONGBAN_GetAllForCombobox
	@iDonViId UNIQUEIDENTIFIER = NULL
AS
BEGIN
	SET NOCOUNT ON;

	SELECT
		PB.Id,
		LOWER(CAST(PB.Id AS NVARCHAR(50))) AS [Value],
		PB.TenGoi,
		PB.TenGoi AS [Text],
		PB.DonViId,
		ISNULL(DV.TenGoi, N'Chưa phân đơn vị') AS [Parent]
	FROM dbo.DM_PHONGBAN PB
	LEFT JOIN dbo.DM_DONVI DV ON DV.Id = PB.DonViId AND ISNULL(DV.IsDeleted, 0) = 0
	WHERE ISNULL(PB.IsDeleted, 0) = 0
	  AND ISNULL(PB.IsActived, 1) = 1
	  AND (@iDonViId IS NULL OR PB.DonViId = @iDonViId)
	ORDER BY
		CASE WHEN PB.DonViId IS NULL OR DV.Id IS NULL THEN 1 ELSE 0 END ASC,
		ISNULL(DV.TenGoi, N'Chưa phân đơn vị') ASC,
		PB.TenGoi ASC;
END
GO
