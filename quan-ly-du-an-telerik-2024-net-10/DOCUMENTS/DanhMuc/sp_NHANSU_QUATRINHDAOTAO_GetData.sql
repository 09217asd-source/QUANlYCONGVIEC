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
-- Description:	Lấy danh sách quá trình đào tạo nhân sự
-- =============================================
CREATE PROCEDURE sp_NHANSU_QUATRINHDAOTAO_GetData
	-- Add the parameters for the stored procedure here
	@iNhanSuId	UNIQUEIDENTIFIER
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
	SELECT
		QT.Id,
		QT.NhanSuId,
		QT.TruongDaoTao,
		QT.ChuyenNganhDaoTao,
		QT.TuNgay,
		QT.DenNgay,
		QT.HinhThucId,
		HT.TenGoi AS HinhThuc,
		QT.VanBangChungChi,
		QT.NgayCapBangTotNghiep
	FROM NHANSU_QUATRINHDAOTAO QT
	LEFT JOIN DM_HINHTHUCDAOTAO HT
		ON HT.Id = QT.HinhThucId AND ISNULL(HT.IsDeleted, 0) = 0 AND ISNULL(HT.IsActived, 1) = 1
	WHERE QT.NhanSuId = @iNhanSuId
	  AND ISNULL(QT.IsDeleted, 0) = 0
	ORDER BY QT.TuNgay DESC, QT.NgayTao DESC;
END
GO
