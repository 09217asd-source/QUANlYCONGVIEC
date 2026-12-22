-- ================================================
-- Author:		nhidh
-- Create date: 28-10-2026
-- Description:	Lấy danh sách quá trình lịch sử của nhân sự
-- ================================================
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE sp_NHANSU_QUATRINH_LICHSU_GetData
	@iNhanSuId UNIQUEIDENTIFIER
AS
BEGIN
	SET NOCOUNT ON;

	SELECT
		LS.Id,
		LS.NhanSuId,
		LS.TuNgay,
		LS.DenNgay,
		LS.NoiDungSuKien,
		LS.DiaDiemCoQuanLienQuan,
		LS.ToChucLienQuan,
		LS.MoTa,
		LS.GhiChu
	FROM dbo.NHANSU_QUATRINH_LICHSU LS
	WHERE LS.NhanSuId = @iNhanSuId
	  AND ISNULL(LS.IsDeleted, 0) = 0
	ORDER BY LS.TuNgay DESC, LS.NgayTao ASC;
END
GO
