-- ================================================
-- Author:		nhidh
-- Create date: 28-10-2026
-- Description:	Lấy danh sách thông tin đi nước ngoài của nhân sự
-- ================================================
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE sp_NHANSU_NUOCNGOAI_DADI_GetData
	@iNhanSuId UNIQUEIDENTIFIER
AS
BEGIN
	SET NOCOUNT ON;

	SELECT
		NN.Id,
		NN.NhanSuId,
		NN.SoQuyetDinh,
		NN.NgayQuyetDinh,
		NN.QuocGiaId,
		NN.NgayDi,
		NN.NgayVe,
		NN.TongSoNgay,
		NN.MucDichId,
		NN.NhomChucDanhId,
		NN.IsViecRieng,
		NN.MoTa,
		NN.GhiChu
	FROM dbo.NHANSU_NUOCNGOAI_DADI NN
	WHERE NN.NhanSuId = @iNhanSuId
	  AND ISNULL(NN.IsDeleted, 0) = 0
	ORDER BY NN.NgayDi DESC, NN.NgayTao ASC;
END
GO
