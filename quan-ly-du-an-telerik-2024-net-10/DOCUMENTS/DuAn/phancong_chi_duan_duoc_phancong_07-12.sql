-- =============================================================================
-- Phân công dự án (/PhanCongDuAn): CHỈ hiện dự án mình ĐƯỢC PHÂN CÔNG (07-12-2026, chủ dự án)
--   «không liên quan đến quyền quản lý dự án» → bỏ điều kiện người tạo / người chủ trì.
--   Được phân công = (1) có trong DUAN_QUANLYDUAN_PHANCONGNHANSU (NhanSuId = TAIKHOAN.Id)
--                    (2) hoặc được phân công quản lý chấm công ĐÚNG dự án đó, còn hiệu lực
--                        (CL_CHAMNHANH_QUANLY.NhanSuId = TAIKHOAN.NhanSuId; dòng DuAnId NULL «mọi dự án» không tính).
-- Phục hồi: _saoluu_sp_DUAN_PHANCONGDUAN_GetListPaging_truoc_07-12.sql
-- Đã chạy: DEV 07-12-2026 · PROD 07-12-2026 ✓ (chủ dự án «Chạy lên PROD»; PROD trước = bản sao lưu, md5 PROD = DEV 4EC1EC87900FF90550AC40E9339C72E1; thử đọc PROD: không truyền người 200 dự án, ceo 45, tramttb 108)
-- =============================================================================
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_PHANCONGDUAN_GetListPaging]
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
	SET NOCOUNT ON;

    DECLARE @NsId UNIQUEIDENTIFIER, @Nay DATE = CAST(GETDATE() AS DATE);
    IF @iUserId IS NOT NULL
        SELECT TOP 1 @NsId = NhanSuId FROM dbo.TAIKHOAN WHERE Id = @iUserId AND ISNULL(IsDeleted, 0) = 0;

    SELECT T.*
    INTO #TEMP
    FROM dbo.fn_DUAN_QUANLYDUAN_GetListPaging(
        @TrangThaiId, @iGiaiDoanId, @iChuDauTuId, @iNguoiChuTriId,
        @iTinhThanhId, @iTuNgay, @iDenNgay, @iTextSearch
    ) T
    WHERE (
        @iUserId IS NULL
        -- 1. Được phân công nhân sự vào dự án
        OR EXISTS (
            SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU PCNS
            WHERE PCNS.DuAnId = T.Id AND PCNS.NhanSuId = @iUserId AND ISNULL(PCNS.IsDeleted, 0) = 0
        )
        -- 2. Được phân công quản lý chấm công đúng dự án này, còn hiệu lực
        OR (@NsId IS NOT NULL AND EXISTS (
            SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY Q
            WHERE Q.DuAnId = T.Id AND Q.NhanSuId = @NsId AND Q.TrangThai = 1
              AND (Q.HieuLucTu IS NULL OR Q.HieuLucTu <= @Nay)
              AND (Q.HetHan IS NULL OR Q.HetHan >= @Nay)
        ))
    )
	AND (@iLoaiDuAnId IS NULL OR T.LoaiDuAnId = @iLoaiDuAnId)
	AND (@iTuNgay IS NULL OR T.ThoiGianBatDau >= @iTuNgay)
	AND (@iDenNgay IS NULL OR T.ThoiGianBatDau <= @iDenNgay)

    SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);

    SELECT *
    FROM #TEMP
    ORDER BY NgaySua DESC, NgayTao DESC
    OFFSET @iPageIndex * @iRowsPerPage ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;

    DROP TABLE #TEMP;
END
GO
