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
-- Create date: 12-10-2026
-- Description:	Lấy danh sách đơn vị mà nhân sự mình quản lý
-- =============================================
ALTER PROCEDURE sp_DM_DONVI_GetAllForCombobox_QuanLy
	-- Add the parameters for the stored procedure here
	@iUserId	UNIQUEIDENTIFIER
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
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

    -- Insert statements for procedure here
	SELECT DISTINCT
		LOWER(CAST(DV.Id AS NVARCHAR(50))) AS [Value],
		DV.TenGoi AS [Text]
    FROM dbo.DM_DONVI DV
    WHERE
		ISNULL(DV.IsDeleted, 0) = 0
		AND ISNULL(DV.IsActived, 1) = 1
		AND
		(
			-- 1. CEO và HIEUTC xem tất cả
			@IsAll = 1

			-- Các trường hợp theo nhân sự
			OR EXISTS (
				SELECT 1
				FROM dbo.TAIKHOAN TK
				WHERE TK.DonViId = DV.Id
					AND ISNULL(TK.IsDeleted, 0) = 0
					AND ISNULL(TK.IsActived, 1) = 1
					AND (
						-- 2. Đơn vị của chính user
						TK.Id = @iUserId

						-- 3. Đơn vị của nhân sự được quản lý trực tiếp
						OR TK.NguoiQuanLyId = @iUserId

						-- 4. Đơn vị của nhân sự được phân quyền quản lý
						OR EXISTS (
							SELECT 1
							FROM dbo.TAIKHOAN_NGUOIQUANLY QL
							WHERE
								QL.TaiKhoanId = TK.Id
								AND QL.NguoiQuanLyId = @iUserId
								AND ISNULL(QL.IsDeleted, 0) = 0
						)
					)
			)
        )
        ORDER BY DV.TenGoi;
END
GO
