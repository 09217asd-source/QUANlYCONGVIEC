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
-- Create date: 06-10-2026
-- Description:	Lấy danh sách dự án được phân công
-- =============================================
alter PROCEDURE sp_DUAN_PHANCONGDUAN_GetListPaging
	-- Add the parameters for the stored procedure here
	@TrangThaiId INT = 0,
    @iGiaiDoanId UNIQUEIDENTIFIER = NULL,
    @iChuDauTuId UNIQUEIDENTIFIER = NULL,
    @iNguoiChuTriId UNIQUEIDENTIFIER = NULL,
    @iTinhThanhId UNIQUEIDENTIFIER = NULL,
    @iTuNgay DATETIME = NULL,
    @iDenNgay DATETIME = NULL,
    @iTextSearch NVARCHAR(4000) = NULL,
    @iPageIndex INT = 0,
    @iRowsPerPage INT = 20,
    @iUserId UNIQUEIDENTIFIER = NULL,
	@iLoaiDuAnId UNIQUEIDENTIFIER = NULL,
    @oTotalRow BIGINT OUTPUT
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
	DECLARE @UserName NVARCHAR(256);

    IF @iUserId IS NOT NULL
    BEGIN
        SELECT TOP 1 @UserName = UserName
        FROM dbo.TAIKHOAN
        WHERE Id = @iUserId AND IsDeleted = 0;
    END

    -- Tạm lưu dữ liệu lọc từ function fn_DUAN_QUANLYDUAN_GetListPaging
    SELECT T.*
    INTO #TEMP
    FROM dbo.fn_DUAN_QUANLYDUAN_GetListPaging(
        @TrangThaiId,
        @iGiaiDoanId,
        @iChuDauTuId,
        @iNguoiChuTriId,
        @iTinhThanhId,
        @iTuNgay,
        @iDenNgay,
        @iTextSearch
    ) T
    WHERE (
        @iUserId IS NULL
        -- 1. Dự án được phân công nhân sự
        OR EXISTS (
            SELECT 1
            FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU PCNS
            WHERE PCNS.DuAnId = T.Id
              AND PCNS.NhanSuId = @iUserId
              AND ISNULL(PCNS.IsDeleted, 0) = 0
        )
        -- 2. Dự án do mình tạo hoặc mình là người chủ trì
        OR EXISTS (
            SELECT 1
            FROM dbo.DUAN_QUANLYDUAN DA
            WHERE DA.Id = T.Id
              AND (
                  (@UserName IS NOT NULL AND DA.NguoiTao = @UserName)
                  OR DA.NguoiChuTriId = @iUserId
              )
        )
    )
	AND
	(
		@iLoaiDuAnId IS NULL
		OR T.LoaiDuAnId = @iLoaiDuAnId
	);

    -- Tổng số dòng
    SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);

    -- Trả về kết quả có phân trang
    SELECT *
    FROM #TEMP
    ORDER BY NgaySua DESC, NgayTao DESC
    OFFSET @iPageIndex * @iRowsPerPage ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;

    DROP TABLE #TEMP;
END
GO
