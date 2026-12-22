-- ================================================
-- Template generated from Template Explorer using:
-- Create Procedure (New Menu).SQL
-- ================================================
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Author:		nhidh
-- Create date: 23-10-2026
-- Description:	Lấy danh sách diễn biến chức danh của nhân sự
-- =============================================
CREATE OR ALTER PROCEDURE sp_NHANSU_DIENBIENCHUCDANH_GetData
	@iNhanSuId UNIQUEIDENTIFIER
AS
BEGIN
	SET NOCOUNT ON;

	SELECT
		DBCD.Id,
		DBCD.NhanSuId,
		DBCD.ChucDanhId,
		DBCD.HeSoDienBien,
		DBCD.NgayApDung,
		DBCD.NgayBatDau,
		DBCD.NgayKetThuc,
		ISNULL(DBCD.IsChucDanhChinh, 0) AS IsChucDanhChinh,
		CD.TenGoi AS ChucDanh
	FROM NHANSU_DIENBIENCHUCDANH DBCD
	LEFT JOIN DM_CHUCDANH CD
		ON CD.Id = DBCD.ChucDanhId AND CD.IsDeleted = 0 AND CD.IsActived = 1
	WHERE DBCD.NhanSuId = @iNhanSuId
	  AND ISNULL(DBCD.IsDeleted, 0) = 0
	ORDER BY DBCD.NgayBatDau DESC, DBCD.NgayTao DESC;
END
GO
