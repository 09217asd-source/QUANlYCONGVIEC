SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Author:		nhidh
-- Create date: 12-10-2026
-- Description:	Lấy danh sách tài khoản được quản lý (CEO, hieutc thấy tất cả; user thường thấy chính mình và cấp dưới quản lý)
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_TAIKHOAN_GetListQuanLy]
	@iDonViId		UNIQUEIDENTIFIER = NULL,
	@iPhongBanId	UNIQUEIDENTIFIER = NULL,
	@iUserId		UNIQUEIDENTIFIER = 0x0, --USER ĐƯỢC SỬ DỤNG ĐỂ TƯƠNG TÁC LẤY DỮ LIỆU
	@iTextSearch	NVARCHAR(4000) = '',
	@iPageIndex		INT = 0,
	@iRowsPerPage	INT = 20,
	@oTotalRow		BIGINT OUTPUT
AS
BEGIN
	SET NOCOUNT ON;

	-- Kiểm tra quyền CEO hoặc hieutc xem tất cả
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
		TK.Id,
		TK.MaNV,
		TK.UserName,
		TK.VaiTroId,
		TK.SoDienThoai,
		TK.Email,
		TK.HoLot,
		TK.Ten,
		TK.NgaySinh,
		TK.GioiTinh,
		TK.AnhDaiDien,
		TK.NgaySua,
		TK.NgayTao,

		VT.TenGoi AS VaiTro,
		TK.DonViId,
		ISNULL(DV.TenGoi + ' ' + DV.NguoiLienHe, DV.TenGoi) AS DonVi,
		TK.PhongBanId,
		PB.TenGoi AS PhongBan,
		TK.NguoiQuanLyId,
		ISNULL(NQL.HoLot + ' ' + NQL.Ten, NQL.Ten) AS NguoiQuanLy,

		TK.TinhId,
		TK.HuyenId,
		TK.XaId,

		TK.LoaiTaiKhoanId,
		LTK.TenGoi AS LoaiTaiKhoan,
		TK.ChucVuID,
		CV.TenChucVu AS TenChucVu,
		TK.IsActived


	INTO #TEMP
	FROM dbo.TAIKHOAN TK
		LEFT JOIN dbo.VAITRO VT
			ON TK.VaiTroId = VT.Id AND VT.IsDeleted = 0

		LEFT JOIN dbo.DM_DONVI DV
			ON TK.DonViId = DV.Id AND DV.IsDeleted = 0

		LEFT JOIN dbo.DM_PHONGBAN PB
			ON TK.PhongBanId = PB.Id AND PB.IsDeleted = 0

		LEFT JOIN dbo.TAIKHOAN NQL
			ON TK.NguoiQuanLyId = NQL.Id AND NQL.IsDeleted = 0

		LEFT JOIN dbo.DM_CHUCVU CV
			ON TK.ChucVuID = CV.Id AND CV.IsDeleted = 0

		LEFT JOIN dbo.DM_LOAITAIKHOAN LTK
			ON TK.LoaiTaiKhoanId = LTK.Id AND LTK.IsDeleted = 0

	WHERE TK.IsDeleted = 0
		AND TK.IsActived = 1
		AND
		(
			-- 1. CEO và HIEUTC xem tất cả
			@IsAll = 1

			-- 2. Chính tài khoản hiện tại
			OR TK.Id = @iUserId

			-- 3. Nhân sự do user quản lý trực tiếp
			OR TK.NguoiQuanLyId = @iUserId

			-- 4. Nhân sự do user quản lý qua phân quyền ủy quyền (TAIKHOAN_NGUOIQUANLY)
			OR EXISTS
			(
				SELECT 1
				FROM dbo.TAIKHOAN_NGUOIQUANLY QL
				WHERE QL.TaiKhoanId = TK.Id
				  AND QL.NguoiQuanLyId = @iUserId
				  AND ISNULL(QL.IsDeleted, 0) = 0
			)
		)
		AND
		(
			ISNULL(@iDonViId, 0x0) = 0x0
			OR TK.DonViId = @iDonViId
		)
		AND
		(
			ISNULL(@iPhongBanId, 0x0) = 0x0
			OR TK.PhongBanId = @iPhongBanId
		)
		AND
		(
			ISNULL(@iTextSearch, '') = ''
			OR TK.UserName LIKE N'%' + @iTextSearch + '%'
			OR TK.MaNV LIKE N'%' + @iTextSearch + '%'
			OR CONCAT_WS(' ', TK.HoLot, TK.Ten) LIKE N'%' + @iTextSearch + '%'
			OR TK.SoDienThoai LIKE N'%' + @iTextSearch + '%'
			OR TK.Email LIKE N'%' + @iTextSearch + '%'
		)

	-- Tổng số dòng
	SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);

	-- Phân trang & sắp xếp
	SELECT *
	FROM #TEMP
	ORDER BY Ten ASC, HoLot ASC
	OFFSET @iPageIndex * @iRowsPerPage ROWS
	FETCH NEXT @iRowsPerPage ROWS ONLY;

	DROP TABLE #TEMP;
END
GO
