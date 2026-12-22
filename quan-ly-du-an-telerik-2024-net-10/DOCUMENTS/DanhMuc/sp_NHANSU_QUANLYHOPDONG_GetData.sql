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
-- Description:	Lấy danh sách hợp đồng
-- Update:		25-11-2026 - nhidh - Đổi loại hợp đồng sang DM_LOAIHOPDONGLAODONG
-- =============================================
CREATE OR ALTER PROCEDURE sp_NHANSU_QUANLYHOPDONG_GetData
	-- Add the parameters for the stored procedure here
	@iNhanSuId UNIQUEIDENTIFIER
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
	SELECT
		HD.Id,
		HD.NhanSuId,
		HD.SoHopDong,
		HD.LoaiHopDongId,
		HD.NgayHopDong,
		HD.HD_TuNgay,
		HD.HD_DenNgay,
		HD.LuongHopDong,
		LHD.TenGoi AS LoaiHopDong
	FROM NHANSU_QUANLYHOPDONG HD
	LEFT JOIN DM_LOAIHOPDONGLAODONG LHD
		ON LHD.Id = HD.LoaiHopDongId AND ISNULL(LHD.IsDeleted, 0) = 0 AND ISNULL(LHD.IsActived, 1) = 1
	WHERE HD.NhanSuId = @iNhanSuId
	  AND ISNULL(HD.IsDeleted, 0) = 0
	ORDER BY HD.HD_TuNgay DESC, HD.NgayTao DESC;
END
GO
