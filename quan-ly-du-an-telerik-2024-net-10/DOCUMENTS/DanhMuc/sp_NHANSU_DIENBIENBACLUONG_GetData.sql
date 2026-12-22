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
-- Description:	Lấy danh sách diễn biến bậc lương của nhân sự
-- =============================================
CREATE PROCEDURE sp_NHANSU_DIENBIENBACLUONG_GetData
	-- Add the parameters for the stored procedure here
	@iNhanSuId UNIQUEIDENTIFIER
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
	SELECT
		DBL.Id,
		DBL.NhanSuId,
		DBL.ChucDanhId,
		DBL.HeSoLuongId,
		DBL.NgayApDung,
		CD.TenGoi AS ChucDanh,
		CONCAT(HSL.MaNgach, N' - Bậc ', HSL.BacLuong, N' (HS: ', HSL.HeSoLuong, N')') AS HeSoLuong
	FROM NHANSU_DIENBIENBACLUONG DBL
	LEFT JOIN DM_CHUCDANH CD
		ON CD.Id = DBL.ChucDanhId AND CD.IsDeleted = 0 AND CD.IsActived = 1
	LEFT JOIN DM_HESOLUONG HSL
		ON HSL.Id = DBL.HeSoLuongId AND HSL.IsDeleted = 0 AND HSL.IsActived = 1
	WHERE DBL.NhanSuId = @iNhanSuId
	  AND ISNULL(DBL.IsDeleted, 0) = 0
	ORDER BY DBL.NgayApDung DESC, DBL.NgayTao DESC;
END
GO
