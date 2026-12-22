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
-- Create date: 27-10-2026
-- Description:	Lấy danh sách quá trình công tác của nhân sự
-- =============================================
ALTER PROCEDURE sp_NHANSU_QUATRINH_CONGTAC_GetData
	-- Add the parameters for the stored procedure here
	@iNhanSuId	UNIQUEIDENTIFIER
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
	SELECT
		QTCT.Id,
		QTCT.NhanSuId,
		QTCT.TuNgay,
		QTCT.DenNgay,
		QTCT.ChucDanh,
		QTCT.DonVi,
		QTCT.MoTa,
		QTCT.GhiChu
	FROM dbo.NHANSU_QUATRINH_CONGTAC QTCT
	WHERE QTCT.NhanSuId = @iNhanSuId
	  AND ISNULL(QTCT.IsDeleted, 0) = 0
	ORDER BY QTCT.TuNgay DESC, QTCT.NgayTao ASC;
END
GO
