SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Author:		nhidh
-- Create date: 12-10-2026
-- Description:	Lấy danh sách nhân sự chấm công và thống kê số ngày chấm công tại máy / hiện trường
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_CHAMCONG_GetListNhanSu]
	@iTuNgay		DATE = NULL,
	@iDenNgay		DATE = NULL,
	@iDonViId		UNIQUEIDENTIFIER = NULL,
	@iPhongBanId	UNIQUEIDENTIFIER = NULL,
	@iTextSearch	NVARCHAR(4000) = '',
	@iPageIndex		INT = 0,
	@iRowsPerPage	INT = 20,
	@oTotalRow		BIGINT OUTPUT
AS
BEGIN
	SET NOCOUNT ON;

	-- 1. Thống kê số ngày chấm công theo nhân viên trong khoảng thời gian
	;WITH ThongKeChamCong AS (
		SELECT
			CC.NhanVienId,
			-- Số ngày chấm công tại máy (IsChamCongTaiHienTruong = 0 hoặc NULL)
			COUNT(DISTINCT CASE
				WHEN ISNULL(CC.IsChamCongTaiHienTruong, 0) = 0
				THEN CAST(CC.NgayThang AS DATE)
			END) AS SoNgayChamCongTaiMay,

			-- Số ngày chấm công tại hiện trường (IsChamCongTaiHienTruong = 1)
			COUNT(DISTINCT CASE
				WHEN CC.IsChamCongTaiHienTruong = 1
				THEN CAST(CC.NgayThang AS DATE)
			END) AS SoNgayChamCongTaiHienTruong,

			-- Tổng số ngày có chấm công
			COUNT(DISTINCT CAST(CC.NgayThang AS DATE)) AS TongSoNgayChamCong
		FROM dbo.CHAMCONG CC
		WHERE CC.IsDeleted = 0
			AND (@iTuNgay IS NULL OR CAST(CC.NgayThang AS DATE) >= @iTuNgay)
			AND (@iDenNgay IS NULL OR CAST(CC.NgayThang AS DATE) <= @iDenNgay)
		GROUP BY CC.NhanVienId
	)
	-- 2. Lọc danh sách tài khoản và kết hợp dữ liệu thống kê
	SELECT
		TK.Id,
		TK.MaNV,
		TK.UserName,
		TK.HoLot,
		TK.Ten,
		CONCAT_WS(' ', TK.HoLot, TK.Ten) AS HoTen,
		TK.DonViId,
		DV.TenGoi AS TenDonVi,
		TK.PhongBanId,
		PB.TenGoi AS TenPhongBan,
		TK.ChucVuID AS ChucVuId,
		CV.TenChucVu,
		ISNULL(TKCC.SoNgayChamCongTaiMay, 0) AS SoNgayChamCongTaiMay,
		ISNULL(TKCC.SoNgayChamCongTaiHienTruong, 0) AS SoNgayChamCongTaiHienTruong,
		ISNULL(TKCC.TongSoNgayChamCong, 0) AS TongSoNgayChamCong
	INTO #TEMP
	FROM dbo.TAIKHOAN TK
	LEFT JOIN dbo.DM_DONVI DV ON TK.DonViId = DV.Id AND DV.IsDeleted = 0
	LEFT JOIN dbo.DM_PHONGBAN PB ON TK.PhongBanId = PB.Id AND PB.IsDeleted = 0
	LEFT JOIN dbo.DM_CHUCVU CV ON TK.ChucVuID = CV.Id AND CV.IsDeleted = 0
	LEFT JOIN ThongKeChamCong TKCC ON TK.Id = TKCC.NhanVienId
	WHERE TK.IsDeleted = 0
		AND TK.IsActived = 1
		AND (@iDonViId IS NULL OR TK.DonViId = @iDonViId)
		AND (@iPhongBanId IS NULL OR TK.PhongBanId = @iPhongBanId)
		AND (
			ISNULL(@iTextSearch, '') = ''
			OR TK.MaNV LIKE N'%' + @iTextSearch + '%'
			OR TK.UserName LIKE N'%' + @iTextSearch + '%'
			OR CONCAT_WS(' ', TK.HoLot, TK.Ten) LIKE N'%' + @iTextSearch + '%'
		);

	-- 3. Tổng số dòng
	SET @oTotalRow = (SELECT COUNT(1) FROM #TEMP);

	-- 4. Phân trang
	SELECT *
	FROM #TEMP
	ORDER BY TenDonVi, TenPhongBan, Ten, HoLot
	OFFSET @iPageIndex * @iRowsPerPage ROWS
	FETCH NEXT @iRowsPerPage ROWS ONLY;

	DROP TABLE #TEMP;
END
GO
