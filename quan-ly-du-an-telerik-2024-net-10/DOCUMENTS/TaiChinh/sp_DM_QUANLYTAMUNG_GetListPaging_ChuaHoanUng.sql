USE [QUANLYDUAN_2024_DEV]
GO
/****** Object:  StoredProcedure [dbo].[sp_DM_QUANLYTAMUNG_GetListPaging_ChuaHoanUng]    Script Date: 24/09/2026 8:21:07 am ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Author:		nhidh
-- Create date: 23-06-2026
-- Description: Lấy danh sách phiếu tạm ứng nhưng chưa thực hiện việc hoàn ứng
-- =============================================
ALTER PROCEDURE [dbo].[sp_DM_QUANLYTAMUNG_GetListPaging_ChuaHoanUng]
	-- Add the parameters for the stored procedure here
	@iPhieuHienTaiId UNIQUEIDENTIFIER = NULL,
    @iTextSearch NVARCHAR(4000),
    @iPageIndex INT,
    @iRowsPerPage INT,
    @oTotalRow BIGINT OUTPUT,
    @iNguoiYeuCauId UNIQUEIDENTIFIER = NULL,
	@oTongTienTamUng VARCHAR(256) OUTPUT
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;
	DECLARE @iNguoiYeuCau VARCHAR(256);
	SELECT @iNguoiYeuCau = UserName FROM TAIKHOAN WHERE Id = @iNguoiYeuCauId

    SELECT
		QLTU.Id,
		QLTU.SoTienTamUng,
		QLTU.NgayTao,
		QLTU.LyDo,
		phongban.TenGoi AS PhongBan,
		DA.TenDuAn AS DuAn,
		CASE
			WHEN QLTU.TrangThaiChiId = 1 THEN N'Đã chi'
			ELSE N'Chưa chi'
		END AS TrangThai
	INTO #TEMP
    FROM DM_QUANLYTAMUNG QLTU
	LEFT JOIN TAIKHOAN taikhoan ON 
		taikhoan.UserName = QLTU.NguoiYeuCau AND taikhoan.IsActived = 1 AND taikhoan.IsDeleted = 0
	LEFT JOIN DM_PHONGBAN phongban ON 
		phongban.Id = taikhoan.PhongBanId
	LEFT JOIN dbo.DUAN_QUANLYDUAN DA ON
		DA.Id = QLTU.DuAnId
		AND DA.IsDeleted = 0
    WHERE 
		QLTU.IsDeleted = 0 
		AND QLTU.NguoiYeuCau = @iNguoiYeuCau
		AND 
		(
			@iPhieuHienTaiId IS NULL 
			OR QLTU.Id <> @iPhieuHienTaiId
		)
		AND NOT EXISTS
		(
			SELECT 1 FROM DM_QUANLYTHANHTOANTAMUNG TTTU
			WHERE TTTU.TamUngId = QLTU.Id AND TTTU.isDeleted = 0
		)
       
    SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);
	SET @oTongTienTamUng = ISNULL(
							FORMAT(
								(SELECT SUM(ISNULL(SoTienTamUng, 0)) FROM #TEMP)
								, 'N0', 'vi-VN')
							, 0)

    SELECT *
    FROM #TEMP
    ORDER BY NgayTao DESC
    OFFSET @iPageIndex * @iRowsPerPage ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;
    DROP TABLE #TEMP;
END
