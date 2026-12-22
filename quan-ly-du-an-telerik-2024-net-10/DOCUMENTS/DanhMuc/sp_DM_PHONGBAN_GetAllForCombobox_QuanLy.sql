SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Author:		nhidh
-- Create date: 12-10-2026
-- Description:	Lấy danh sách phòng ban của user và nhân sự thuộc quyền quản lý
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_DM_PHONGBAN_GetAllForCombobox_QuanLy]
	@iDonViId	UNIQUEIDENTIFIER = NULL,
	@iUserId	UNIQUEIDENTIFIER = NULL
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

	SELECT DISTINCT
		LOWER(CAST(PB.Id AS NVARCHAR(50))) AS [Value],
		PB.TenGoi AS [Text]
	FROM dbo.DM_PHONGBAN PB
	WHERE ISNULL(PB.IsDeleted, 0) = 0
	  AND ISNULL(PB.IsActived, 1) = 1
	  AND (
			ISNULL(@iDonViId, 0x0) = 0x0
			OR PB.DonViId = @iDonViId
	  )
	  AND (
			-- 1. CEO và HIEUTC xem tất cả
			@IsAll = 1

			-- Các trường hợp theo nhân sự
			OR EXISTS (
				SELECT 1
				FROM dbo.TAIKHOAN TK
				WHERE TK.PhongBanId = PB.Id
				  AND ISNULL(TK.IsDeleted, 0) = 0
				  AND ISNULL(TK.IsActived, 1) = 1
				  AND (
						-- 2. Phòng ban của chính user
						TK.Id = @iUserId

						-- 3. Phòng ban của nhân sự được quản lý trực tiếp
						OR TK.NguoiQuanLyId = @iUserId

						-- 4. Phòng ban của nhân sự được phân quyền quản lý
						OR EXISTS (
							SELECT 1
							FROM dbo.TAIKHOAN_NGUOIQUANLY QL
							WHERE QL.TaiKhoanId = TK.Id
							  AND QL.NguoiQuanLyId = @iUserId
							  AND ISNULL(QL.IsDeleted, 0) = 0
						)
				  )
			)
	  )
	ORDER BY PB.TenGoi;
END
GO
