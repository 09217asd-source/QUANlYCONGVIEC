-- ================================================
-- Author:		nhidh
-- Create date: 28-10-2026
-- Description:	Lấy danh sách lịch sử xử lý theo pháp luật của nhân sự
-- ================================================
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE sp_NHANSU_LICHSU_PHAPLUAT_GetData
	@iNhanSuId UNIQUEIDENTIFIER
AS
BEGIN
	SET NOCOUNT ON;

	SELECT
		PL.Id,
		PL.NhanSuId,
		PL.ThoiGian,
		PL.CoQuanXuLy,
		PL.HinhThucXuLy,
		PL.NoiThiHanhAn,
		PL.MoTa,
		PL.GhiChu
	FROM dbo.NHANSU_LICHSU_PHAPLUAT PL
	WHERE PL.NhanSuId = @iNhanSuId
	  AND ISNULL(PL.IsDeleted, 0) = 0
	ORDER BY PL.ThoiGian DESC, PL.NgayTao ASC;
END
GO
