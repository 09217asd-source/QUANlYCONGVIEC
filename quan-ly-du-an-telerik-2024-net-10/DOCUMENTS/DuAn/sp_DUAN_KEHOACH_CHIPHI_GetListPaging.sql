SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Author:		nhidh
-- Create date: 28-10-2026
-- Description:	Lấy danh sách kế hoạch chi phí dự án phân trang (mỗi dự án lấy phiên bản mới nhất)
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_KEHOACH_CHIPHI_GetListPaging]
	@iTextSearch		NVARCHAR(4000) = NULL,
	@iTrangThaiId		INT = NULL,
	@iPageIndex			INT = 0,
	@iRowsPerPage		INT = 20,
	@oTotalRow			BIGINT OUTPUT
AS
BEGIN
	SET NOCOUNT ON;

	-- Lấy phiên bản lớn nhất cho mỗi dự án
	;WITH RankedPlans AS
	(
		SELECT
			KH.*,
			ROW_NUMBER() OVER (PARTITION BY KH.DuAnId ORDER BY KH.PhienBan DESC) AS rn
		FROM dbo.DUAN_KEHOACH_CHIPHI KH
		WHERE ISNULL(KH.IsDeleted, 0) = 0
	)
	SELECT
		KH.Id,
		KH.DuAnId,
		DA.MaDuAn,
		DA.TenDuAn,
		ISNULL(CDT.TenToChuc, DA.ChuDauTu) AS ChuDauTu,
		KH.NgayKeHoach,
		KH.TongChiPhiKeHoach,
		KH.SoNhomViec,
		KH.TrangThai,
		CASE KH.TrangThai
			WHEN 0 THEN N'Chưa gửi'
			WHEN 1 THEN N'Chờ duyệt'
			WHEN 2 THEN N'Đã duyệt'
			WHEN 3 THEN N'Từ chối'
			ELSE N'Không xác định'
		END AS TrangThaiText,
		KH.NguoiDuyet,
		KH.NgayDuyet,
		KH.LyDoKhongDuyet,
		KH.PhienBan,
		KH.NgayTao,
		KH.NguoiTao,
		KH.NgaySua,
		KH.NguoiSua,
		KH.IsActived,
		KH.IsDeleted
	INTO #TEMP
	FROM RankedPlans KH
	LEFT JOIN dbo.DUAN_QUANLYDUAN DA
		ON DA.Id = KH.DuAnId AND ISNULL(DA.IsDeleted, 0) = 0
	LEFT JOIN dbo.DM_CHUDAUTU CDT
		ON CDT.Id = DA.ChuDauTuId AND ISNULL(CDT.IsDeleted, 0) = 0
	WHERE KH.rn = 1
		AND (@iTrangThaiId IS NULL OR KH.TrangThai = @iTrangThaiId)
		AND (
			ISNULL(@iTextSearch, '') = ''
			OR DA.MaDuAn LIKE N'%' + @iTextSearch + '%'
			OR DA.TenDuAn LIKE N'%' + @iTextSearch + '%'
			OR KH.NguoiTao LIKE N'%' + @iTextSearch + '%'
			OR KH.NguoiDuyet LIKE N'%' + @iTextSearch + '%'
		);

	SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);

	SELECT *
	FROM #TEMP
	ORDER BY NgaySua DESC, NgayTao DESC
	OFFSET @iPageIndex * @iRowsPerPage ROWS
	FETCH NEXT @iRowsPerPage ROWS ONLY;

	DROP TABLE #TEMP;
END
GO
