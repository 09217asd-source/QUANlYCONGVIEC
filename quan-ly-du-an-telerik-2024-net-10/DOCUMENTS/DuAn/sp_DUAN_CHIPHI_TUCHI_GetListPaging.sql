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
-- Description:	Lấy danh sách các khoản tự chi của 1 dự án
-- =============================================
ALTER PROCEDURE sp_DUAN_CHIPHI_TUCHI_GetListPaging
	-- Add the parameters for the stored procedure here
	@iDuAnId			UNIQUEIDENTIFIER,
	@iTextSearch		NVARCHAR(4000) = NULL,
	@iPageIndex			INT = 0,
	@iRowsPerPage		INT = 10,
	@oTotalRow			BIGINT OUTPUT,
	@oTongTien			VARCHAR(256) OUTPUT
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
	;WITH DATA AS
	(
		SELECT
			TC.Id,
			TC.DuAnId,
			TC.NgayChi,
			TC.NguoiChiId,
			ISNULL(TK.HoLot, '') + ' ' + ISNULL(TK.Ten, '') AS TenNguoiChi,
			PB.TenGoi AS PhongBan,
			TC.SoTien,
			TC.NoiDungChi,
			TC.HinhThucThanhToan,
			CASE TC.HinhThucThanhToan
				WHEN 1 THEN N'Tiền mặt'
				WHEN 2 THEN N'Chuyển khoản'
				ELSE N''
			END AS HinhThucThanhToanText,
			TC.GhiChu,
			TC.NgayTao
		FROM dbo.DUAN_CHIPHI_TUCHI TC
		LEFT JOIN dbo.TAIKHOAN TK
			ON TK.Id = TC.NguoiChiId AND TK.IsDeleted = 0
		LEFT JOIN dbo.DM_PHONGBAN PB
			ON PB.Id = TK.PhongBanId
		WHERE TC.IsDeleted = 0
			AND TC.DuAnId = @iDuAnId
	)
	SELECT *
	INTO #ALL_DATA
	FROM DATA;

	SET @oTongTien = ISNULL(
		FORMAT((SELECT SUM(ISNULL(SoTien, 0)) FROM #ALL_DATA), 'N0', 'vi-VN'),
		'0'
	);

	SELECT *
	INTO #TEMP
	FROM #ALL_DATA
	WHERE (@iTextSearch IS NULL OR @iTextSearch = ''
		OR TenNguoiChi LIKE N'%' + @iTextSearch + '%'
		OR NoiDungChi LIKE N'%' + @iTextSearch + '%'
		OR PhongBan LIKE N'%' + @iTextSearch + '%'
		OR GhiChu LIKE N'%' + @iTextSearch + '%');

	SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);

	SELECT
		Id,
		DuAnId,
		NgayChi,
		NguoiChiId,
		TenNguoiChi,
		PhongBan,
		SoTien,
		NoiDungChi,
		HinhThucThanhToan,
		HinhThucThanhToanText,
		GhiChu,
		NgayTao
	FROM #TEMP
	ORDER BY NgayChi DESC, NgayTao DESC
	OFFSET @iPageIndex * @iRowsPerPage ROWS
	FETCH NEXT @iRowsPerPage ROWS ONLY;

	DROP TABLE #TEMP;
	DROP TABLE #ALL_DATA;
END
GO
