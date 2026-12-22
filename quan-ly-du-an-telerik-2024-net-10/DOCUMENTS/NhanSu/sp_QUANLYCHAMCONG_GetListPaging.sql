USE [QUANLYDUAN_2024_DEV]
GO
/****** Object:  StoredProcedure [dbo].[sp_QUANLYCHAMCONG_GetListPaging]    Script Date: 12/10/2026 9:04:45 am ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Author:		LÊ VIỆT THẮNG
-- Create date: 05-09-2025
-- Description: LẤY DANH SÁCH NHÂN SỰ CHẤM CÔNG

-- Author:		nhidh
-- Update date: 12-10-2026
-- Description: Điều chỉnh điều kiện chỉ xem được dữ liệu của chính mình và nhân sự mình quản lý
-- =============================================
ALTER PROC [dbo].[sp_QUANLYCHAMCONG_GetListPaging]
	@iDonViId		UNIQUEIDENTIFIER = NULL,
	@iPhongBanId	UNIQUEIDENTIFIER = NULL,
	@iUserId		UNIQUEIDENTIFIER = 0x0, --USER ĐƯỢC SỬ DỤNG ĐỂ TƯƠNG TÁC LẤY DỮ LIỆU
	@iCaLamViecId	UNIQUEIDENTIFIER = NULL, --ID THAM CHIẾU TRONG BẢNG DM_CALAMVIEC
	@iTuNgay		DATETIME = NULL,
	@iDenNgay		DATETIME = NULL,
	@iTextSearch	NVARCHAR(4000) = '',
	@iPageIndex		INT,
	@iRowsPerPage	INT,
	@oTotalRow		BIGINT OUTPUT
AS
BEGIN
	SET NOCOUNT ON;

	DECLARE @IsAll BIT = 0;
	IF EXISTS (
		SELECT 1
		FROM dbo.TAIKHOAN TK
		WHERE TK.Id = @iUserId
			AND TK.IsDeleted = 0
			AND TK.IsActived = 1
			AND (
				LOWER(LTRIM(RTRIM(TK.UserName))) = 'ceo'
				OR LOWER(LTRIM(RTRIM(TK.UserName))) = 'hieutc'
			)
	)
	BEGIN
		SET @IsAll = 1;
	END;

	SELECT
			DL.Id,
            caLamViec.TenCa AS CaLamViec,
			DL.NgayThang,
			nhanVien_TK.MaNV AS MaNV,
			CONCAT_WS(' ',nhanVien_TK.HoLot, nhanVien_TK.Ten) AS HoTen,
			nhanVien_TK.NgaySinh,
			DL.GhiChu,
			DL.GioVao,
			DL.GioRa
	INTO #TEMP
	FROM dbo.CHAMCONG DL
	LEFT JOIN dbo.DM_CALAMVIEC caLamViec ON DL.CaLamViecId = caLamViec.Id AND caLamViec.IsDeleted = 0
	LEFT JOIN dbo.TAIKHOAN nhanVien_TK ON DL.NhanVienId = nhanVien_TK.Id AND nhanVien_TK.IsDeleted = 0
	WHERE DL.IsDeleted = 0
	AND
	(
		-- 1. CEO và HIEUTC xem tất cả
		@IsAll = 1

		-- 2. Dữ liệu của chính user đang đăng nhập
		OR DL.NhanVienId = @iUserId

		-- 3. Dữ liệu của nhân sự do user quản lý trực tiếp
		OR nhanVien_TK.NguoiQuanLyId = @iUserId

		-- 4. Dữ liệu của nhân sự do user quản lý qua phân quyền (TAIKHOAN_NGUOIQUANLY)
		OR EXISTS
		(
			SELECT 1
			FROM dbo.TAIKHOAN_NGUOIQUANLY QL
			WHERE QL.TaiKhoanId = DL.NhanVienId
			  AND QL.NguoiQuanLyId = @iUserId
			  AND ISNULL(QL.IsDeleted, 0) = 0
		)
	)
	AND
	(
		ISNULL(@iCaLamViecId, 0x0) = 0x0
		OR DL.CaLamViecId = @iCaLamViecId
	)
	AND
	(
		@iTuNgay IS NULL
		OR DATEDIFF(DAY, @iTuNgay, DL.NgayThang) >= 0
	)
	AND
	(
		@iDenNgay IS NULL
		OR DATEDIFF(DAY, DL.NgayThang, @iDenNgay) >= 0
	)
	AND
    (
		ISNULL(@iTextSearch, '') = ''
		OR nhanVien_TK.MaNV LIKE N'%'+@iTextSearch+'%'
		OR CONCAT_WS(' ',nhanVien_TK.HoLot, nhanVien_TK.Ten) LIKE N'%'+@iTextSearch+'%'
	)
	AND
	(
		ISNULL(@iDonViId, 0x0) = 0x0
		OR nhanVien_TK.DonViId = @iDonViId
	)
	AND
	(
		ISNULL(@iPhongBanId, 0x0) = 0x0
		OR nhanVien_TK.PhongBanId = @iPhongBanId
	)

	SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP)

	SELECT DL.*
	FROM #TEMP DL
	ORDER BY DL.NgayThang DESC, DL.CaLamViec
	OFFSET @iPageIndex * @iRowsPerPage ROWS
	FETCH NEXT @iRowsPerPage ROWS ONLY

	DROP TABLE #TEMP;

END
