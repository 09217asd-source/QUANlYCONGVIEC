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
-- Create date: 20-10-2026
-- Description: Lấy danh sách các phiếu tài chính liên kết với dự án
-- =============================================
ALTER PROCEDURE sp_DUAN_CHIPHIDUAN_GetListPaging
	@iDuAnId				UNIQUEIDENTIFIER,
	@iLoaiPhieu				INT = NULL,
	@iTextSearch			NVARCHAR(4000) = NULL,
	@iPageIndex				INT = 0,
	@iRowsPerPage			INT = 10,
	@oTotalRow				BIGINT OUTPUT,
	@oAllRow				BIGINT OUTPUT,
	@oTongTienThanhToan		VARCHAR(256) OUTPUT
AS
BEGIN
	SET NOCOUNT ON;

	;WITH DATA AS
	(
		-- 1. Tạm ứng
		SELECT
			TU.Id,
			1 AS LoaiPhieuId,
			N'Tạm ứng' AS LoaiPhieu,
			TU.SoTienTamUng AS ThanhTien,
			TU.NgayTao,
			TU.LyDo,
			ISNULL(TK.HoLot,'') + ' ' + ISNULL(TK.Ten,'') AS NguoiDeNghi,
			PB.TenGoi AS PhongBan
		FROM dbo.DM_QUANLYTAMUNG TU
		LEFT JOIN TAIKHOAN TK
			ON TK.UserName = TU.NguoiYeuCau
			AND TK.IsActived = 1
			AND TK.IsDeleted = 0
		LEFT JOIN DM_PHONGBAN PB
			ON PB.Id = TK.PhongBanId
		WHERE TU.IsDeleted = 0
			AND TU.DuAnId = @iDuAnId
			AND TU.TrangThaiChiId = 1

		UNION ALL

		-- 2. Hoàn ứng
		SELECT
			TTTU.Id,
			2 AS LoaiPhieuId,
			N'Hoàn ứng' AS LoaiPhieu,
			(ISNULL(TTTU.SoTienThanhToanTamUngDeNghi, 0) - ISNULL(TTTU.SoTienThanhToanTamUngThua, 0)) AS ThanhTien,
			TTTU.NgayTao,
			TTTU.LyDo,
			ISNULL(TK.HoLot,'') + ' ' + ISNULL(TK.Ten,'') AS NguoiDeNghi,
			PB.TenGoi AS PhongBan
		FROM dbo.DM_QUANLYTHANHTOANTAMUNG TTTU
		LEFT JOIN TAIKHOAN TK
			ON TK.UserName = TTTU.NguoiDeNghi
			AND TK.IsDeleted = 0
			AND TK.IsActived = 1
		LEFT JOIN DM_PHONGBAN PB
			ON PB.Id = TK.PhongBanId
		WHERE TTTU.IsDeleted = 0
			AND TTTU.DuAnId = @iDuAnId
			AND TTTU.TrangThaiThuHoiId = 1

		UNION ALL

		-- 3. Đề nghị thanh toán
		SELECT
			DNTT.Id,
			3 AS LoaiPhieuId,
			N'Đề nghị thanh toán' AS LoaiPhieu,
			DNTT.SoTienThanhToan AS ThanhTien,
			DNTT.NgayTao,
			DNTT.LyDo,
			ISNULL(TK.HoLot,'') + ' ' + ISNULL(TK.Ten,'') AS NguoiDeNghi,
			PB.TenGoi AS PhongBan
		FROM dbo.DM_QUANLYDENGHITHANHTOAN DNTT
		LEFT JOIN TAIKHOAN TK
			ON TK.UserName = DNTT.NguoiDeNghi
			AND TK.IsActived = 1
			AND TK.IsDeleted = 0
		LEFT JOIN DM_PHONGBAN PB
			ON PB.Id = TK.PhongBanId
		WHERE DNTT.IsDeleted = 0
			AND DNTT.DuAnId = @iDuAnId
			AND DNTT.TrangThaiChiId = 1
	)
	SELECT *
	INTO #ALL_DATA
	FROM DATA;

	-- Tính tổng tiền và tổng số phiếu trước khi lọc theo LoaiPhieu và TextSearch
	SET @oTongTienThanhToan = ISNULL(
		FORMAT((SELECT SUM(ISNULL(ThanhTien, 0)) FROM #ALL_DATA), 'N0', 'vi-VN'),
		'0'
	);
	SET @oAllRow = (SELECT COUNT(*) FROM #ALL_DATA)

	-- Lọc theo LoaiPhieu và TextSearch
	SELECT *
	INTO #TEMP
	FROM #ALL_DATA
	WHERE (@iLoaiPhieu IS NULL OR LoaiPhieuId = @iLoaiPhieu)
		AND (
			@iTextSearch IS NULL OR @iTextSearch = ''
			OR LoaiPhieu LIKE N'%' + @iTextSearch + '%'
			OR LyDo LIKE N'%' + @iTextSearch + '%'
			OR NguoiDeNghi LIKE N'%' + @iTextSearch + '%'
		);

	SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);

	SELECT
		Id,
		LoaiPhieu,
		ThanhTien,
		NgayTao,
		LyDo,
		NguoiDeNghi,
		PhongBan
	FROM #TEMP
	ORDER BY NgayTao DESC
	OFFSET @iPageIndex * @iRowsPerPage ROWS
	FETCH NEXT @iRowsPerPage ROWS ONLY;

	DROP TABLE #TEMP;
	DROP TABLE #ALL_DATA;
END
GO
