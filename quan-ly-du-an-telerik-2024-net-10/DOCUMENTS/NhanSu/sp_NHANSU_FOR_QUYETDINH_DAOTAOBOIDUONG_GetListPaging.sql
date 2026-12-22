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
-- Create date: 26-10-2026
-- Description:	Lấy danh sách nhân sự cho popup quyết định đào tạo bồi dưỡng
-- =============================================
alter PROCEDURE sp_NHANSU_FOR_QUYETDINH_DAOTAOBOIDUONG_GetListPaging
	-- Add the parameters for the stored procedure here
	@iQuyetDinhDaoTaoBoiDuongId UNIQUEIDENTIFIER = NULL,
	@iDonViId UNIQUEIDENTIFIER = NULL,
	@iChucDanhId UNIQUEIDENTIFIER = NULL,
	@iPhongBanId UNIQUEIDENTIFIER = NULL,
	@iThoiVu BIT = NULL,
	@iDangVien BIT = NULL,
	@iTextSearch NVARCHAR(4000) = NULL,
	@iPageIndex INT = 0,
	@iRowsPerPage INT = 20,
	@oTotalRow	BIGINT OUTPUT
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
	DECLARE @TableTemp TABLE (Id UNIQUEIDENTIFIER)

	INSERT INTO @TableTemp
	SELECT DL.Id
	FROM dbo.THONGTINNHANSU DL
	LEFT JOIN dbo.DM_DONVI DV ON DV.Id = DL.DonViId AND DV.IsDeleted = 0
	LEFT JOIN dbo.DM_PHONGBAN PB ON PB.Id = DL.PhongBanId AND PB.IsDeleted = 0
	WHERE DL.IsDeleted = 0
	AND (@iDonViId IS NULL OR @iDonViId = DL.DonViId)
	AND (@iChucDanhId IS NULL OR @iChucDanhId = DL.ChucDanhId)
	AND (@iPhongBanId IS NULL OR @iPhongBanId = DL.PhongBanId)
	AND (@iDangVien IS NULL OR @iDangVien = DL.IsDangVien)
	AND
	(
		ISNULL(@iTextSearch, '') = '' OR
		DL.MaNhanSu LIKE N'%' + @iTextSearch + '%' OR
		DL.HoTen LIKE N'%' + @iTextSearch + '%' OR
		DL.CCCD LIKE N'%' + @iTextSearch + '%'
	);

	;WITH DataForNhanSuDaChon AS (
		SELECT QD_NS.NhanSuId,
			   QD.NgayQuyetDinh,
			   1 AS NhanSuId_Sort
		FROM dbo.QUYETDINHDAOTAOBOIDUONG_NHANSU QD_NS
		LEFT JOIN dbo.NV_QUYETDINHDAOTAOBOIDUONG QD ON QD.Id = QD_NS.QuyetDinhId AND QD.IsDeleted = 0
		WHERE QD_NS.IsDeleted = 0
			  AND QD_NS.QuyetDinhId = @iQuyetDinhDaoTaoBoiDuongId
	)
	SELECT DL.Id,
		  DL.MaNhanSu,
		  DL.HoTen,
		  DL.CCCD,
		  DL.NgaySinh,
		  DL.SoDienThoai,
		  DL.NoiSinh,
		  CD.TenGoi AS ChucDanhStr,
		  CASE
				WHEN DL.GioiTinhId = 0 THEN N'Nữ'
				WHEN DL.GioiTinhId = 1 THEN N'Nam'
				WHEN DL.GioiTinhId = 2 THEN N'Khác'
		   ELSE ''
		   END AS GioiTinhStr,
		   DV.TenGoi AS DonViStr,
		   PB.TenGoi AS PhongBanStr,
		   NS_Chon.NhanSuId,
		   CASE WHEN DL.LoaiHopDongId = 1 THEN N'Thử việc'
				WHEN DL.LoaiHopDongId = 2 THEN N'Xác định thời hạn'
				WHEN DL.LoaiHopDongId = 3 THEN N'Không xác định thời hạn'
				ELSE '' END AS LoaiHopDongStr
	FROM dbo.THONGTINNHANSU DL
	INNER JOIN @TableTemp D ON D.Id = DL.Id
	LEFT JOIN dbo.DM_DONVI DV ON DV.Id = DL.DonViId AND DV.IsDeleted = 0
	LEFT JOIN dbo.DM_PHONGBAN PB ON PB.Id = DL.PhongBanId AND PB.IsDeleted = 0
	LEFT JOIN dbo.DM_CHUCDANH CD ON CD.Id = DL.ChucDanhId AND CD.IsDeleted = 0
	LEFT JOIN DataForNhanSuDaChon NS_Chon ON NS_Chon.NhanSuId = DL.Id
	WHERE DL.IsDeleted = 0
	ORDER BY
    CASE
        WHEN NS_Chon.NhanSuId IS NOT NULL THEN 0
        ELSE 1
    END,
    DL.HoTen
	OFFSET @iPageIndex * @iRowsPerPage ROWS
	FETCH NEXT @iRowsPerPage ROWS ONLY;

    SET @oTotalRow = (SELECT COUNT(*) FROM @TableTemp);
END
GO
