-- =============================================
-- Author:		nhidh
-- Update date: 02-11-2026
-- Description:	Điều chỉnh thứ tự sắp xếp

-- Author:		nhidh
-- Update date: 17-11-2026
-- Description:	Thêm điều kiện lọc theo đơn vị và phòng ban
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_THONGTINNHANSU_GetListPaging]
	@iDonViId				UNIQUEIDENTIFIER = NULL,
    @iPhongBanId			UNIQUEIDENTIFIER = NULL,
	@iQuocTichId			INT = NULL,
	@iDanTocId				UNIQUEIDENTIFIER = 0x0,
	@iTonGiaoId				UNIQUEIDENTIFIER = 0x0,
	@iTrinhDoHocVanId		INT = NULL,
	@iLoaiNhanVienId		INT = NULL,
	@iLoaiNhanVienIds		NVARCHAR(100) = NULL, -- CSV nhieu loai: loc theo nhom doi tuong tra luong
	@iTrangThaiLamViec		INT = 1,
	@iTrangThaiTraLuong		INT = NULL, -- 1: trả lương, 2: không trả lương, NULL: tất cả
	@iTuNgayKyHD			DATETIME = NULL,
	@iDenNgayKyHD			DATETIME = NULL,
	@iTextSearch			NVARCHAR(4000),
	@iPageIndex				INT,
	@iRowsPerPage			INT,
	@oTotalRow				BIGINT OUTPUT
AS
BEGIN
	SET NOCOUNT ON;

	IF @iPageIndex < 1 SET @iPageIndex = 1;

	SELECT	DL.*
			,CV.TenChucVu AS VTVL

			,ISNULL(TDCM.TenGoi, N'') AS TrinhDoChuyenMon

			,CASE 
				WHEN DL.LoaiNhanVienId = 1 THEN N'Chính thức'
				WHEN DL.LoaiNhanVienId = 2 THEN N'Thử việc'
				WHEN DL.LoaiNhanVienId = 3 THEN N'Cộng tác viên'
				WHEN DL.LoaiNhanVienId = 4 THEN N'Tập sự'
				WHEN DL.LoaiNhanVienId = 5 THEN N'Thực tập tại Công ty'
				WHEN DL.LoaiNhanVienId = 6 THEN N'Không trả lương'
				WHEN DL.LoaiNhanVienId = 7 THEN N'Trả lương theo ngày'
				WHEN DL.LoaiNhanVienId = 8 THEN N'Trả lương khoán theo tháng'
				ELSE N''
			END AS TenLoaiNhanVien

			,CASE 
				WHEN DL.LoaiHopDongId = 1 THEN N'Thử việc'
				WHEN DL.LoaiHopDongId = 2 THEN N'Xác định thời hạn'
				WHEN DL.LoaiHopDongId = 3 THEN N'Không xác định thời hạn'
				ELSE N''
			END AS LoaiHopDong

			,CASE 
				WHEN DL.GioiTinhId = 0 THEN N'Nam'
				WHEN DL.GioiTinhId = 1 THEN N'Nữ'
				WHEN DL.GioiTinhId = 2 THEN N'Khác'
				ELSE N''
			END AS GioiTinh

			,CASE
				WHEN ISNULL(DL.IsActived, 0) = 1 THEN N'Đang làm'
				ELSE N'Nghỉ việc'
			END AS TenTrangThaiLamViec

			,CASE
				WHEN ISNULL(DL.MucLuong, 0) > 0 THEN N'Trả lương'
				ELSE N'Không trả lương'
			END AS TenTrangThaiTraLuong

	INTO #TEMP
	FROM THONGTINNHANSU DL
	LEFT JOIN DM_CHUCVU CV ON DL.ChucVuId = CV.Id
	LEFT JOIN SYS_NHANSU_TRINHDOCHUYENMON TDCM ON DL.TrinhDoChuyenMonId = TDCM.Id
	WHERE ISNULL(DL.IsDeleted, 0) = 0
		AND (ISNULL(@iDonViId, 0x0) = 0x0 OR DL.DonViId = @iDonViId)
        AND (ISNULL(@iPhongBanId, 0x0) = 0x0 OR DL.PhongBanId = @iPhongBanId)
		AND (@iQuocTichId IS NULL OR DL.QuocTichId = @iQuocTichId)
		AND (@iLoaiNhanVienId IS NULL OR DL.LoaiNhanVienId = @iLoaiNhanVienId)
		AND (@iLoaiNhanVienIds IS NULL OR @iLoaiNhanVienIds = N'' OR DL.LoaiNhanVienId IN (SELECT TRY_CONVERT(INT, value) FROM STRING_SPLIT(@iLoaiNhanVienIds, N',')))
		AND (ISNULL(@iDanTocId, 0x0) = 0x0 OR DL.DanTocId = @iDanTocId)
		AND (ISNULL(@iTonGiaoId, 0x0) = 0x0 OR DL.TonGiaoId = @iTonGiaoId)
		AND (ISNULL(@iTrinhDoHocVanId, 0x0) = 0x0 OR DL.TrinhDoHocVanId = @iTrinhDoHocVanId)
		AND (
			@iTuNgayKyHD IS NULL
			OR CONVERT(DATE, ISNULL(DL.NgayKyHopDong, DL.NgayTao)) >= CONVERT(DATE, @iTuNgayKyHD)
		)
		AND (
			@iDenNgayKyHD IS NULL
			OR CONVERT(DATE, ISNULL(DL.NgayKyHopDong, DL.NgayTao)) <= CONVERT(DATE, @iDenNgayKyHD)
		)
		AND (
			(@iTrangThaiLamViec = 1 AND ISNULL(DL.IsActived, 0) = 1)
			OR (@iTrangThaiLamViec = 2 AND ISNULL(DL.IsActived, 0) = 0)
			OR (@iTrangThaiLamViec IS NULL)
		)
		AND (
			(@iTrangThaiTraLuong = 1 AND ISNULL(DL.MucLuong, 0) > 0)
			OR (@iTrangThaiTraLuong = 2 AND ISNULL(DL.MucLuong, 0) <= 0)
			OR (@iTrangThaiTraLuong IS NULL)
		)
		AND (
			ISNULL(@iTextSearch, '') = ''
			OR DL.HoTen LIKE N'%' + @iTextSearch + '%'
			OR DL.CCCD LIKE N'%' + @iTextSearch + '%'
			OR DL.MaNhanSu LIKE N'%' + @iTextSearch + '%'
		);

	SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);

	SELECT *
	FROM #TEMP
	ORDER BY NgaySua DESC, NgayTao DESC
	OFFSET (@iPageIndex - 1) * @iRowsPerPage ROWS
	FETCH NEXT @iRowsPerPage ROWS ONLY;

	DROP TABLE #TEMP;
END