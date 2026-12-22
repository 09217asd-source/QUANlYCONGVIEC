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
-- Description:	Lấy danh sách danh hiệu phong tặng của nhân sự
-- =============================================
ALTER PROCEDURE sp_NHANSU_DANHHIEU_PHONGTANG_GetData
	-- Add the parameters for the stored procedure here
	@iNhanSuId	UNIQUEIDENTIFIER
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
	SELECT
		DHP.Id,
		DHP.NhanSuId,
		DHP.LoaiDanhHieuId,
		DHP.TenDanhHieu,
		DHP.NamPhongTang,
		DHP.CoQuanQuyetDinh,
		DHP.MoTa,
		DHP.GhiChu
	FROM dbo.NHANSU_DANHHIEU_PHONGTANG DHP
	WHERE DHP.NhanSuId = @iNhanSuId
	  AND ISNULL(DHP.IsDeleted, 0) = 0
	ORDER BY DHP.NamPhongTang DESC, DHP.NgaySua DESC;
END
GO
