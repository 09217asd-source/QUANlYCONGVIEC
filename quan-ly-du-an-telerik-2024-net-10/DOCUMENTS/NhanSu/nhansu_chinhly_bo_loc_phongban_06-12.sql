-- nhansu_chinhly_bo_loc_phongban_06-12.sql — tab «Nhân sự tổ chỉnh lý»: bỏ lọc cứng `ns.PhongBanId = @iPhongBanId`
--   → `(@iPhongBanId IS NULL OR ns.PhongBanId = @iPhongBanId)`: chưa chọn phòng ban = mọi nhân sự (kể cả thời vụ không phòng ban). SP chỉ có 1 chỗ lọc phòng ban.
-- md5 TRƯỚC: DEV = PROD = 31a2b7c5bb54d53f8bee9680b94f895a · md5 SAU (DEV 06/12): 30b8b33bbeab08e3bfac727e9c7e15eb
-- DEV: ĐÃ CHẠY 06/12. Kiểm: không phòng ban 0 → 38 dòng (gồm đủ 19/19 người không phòng ban); 4 phòng ban × (có/không dự án) — số dòng + nội dung md5 y hệt trước.
-- PROD: ĐÃ CHẠY 06/12 (nhansu_chinhly_bo_loc_phongban_PROD_06-12.sql, md5 DEV = PROD). Sao lưu: _saoluu_sp_THONGTINNHANSUCHINHLY_GetListPaging_truoc_06-12.sql
GO
/*
	vunx cập nhật thêm lọc @iTextSearch
	update date 23/11/2026
	06/12/2026: bỏ lọc cứng phòng ban — @iPhongBanId NULL thì lấy mọi nhân sự (kể cả thời vụ không phòng ban); có phòng ban thì y cũ.
*/
CREATE OR ALTER PROC [dbo].[sp_THONGTINNHANSUCHINHLY_GetListPaging]
    @iPhongBanId UNIQUEIDENTIFIER = NULL,
	@iDuAnId UNIQUEIDENTIFIER = NULL,
	@iTextSearch NVARCHAR(4000) = '',
    @iPageIndex INT = 1,
    @iRowsPerPage INT = 20,
    @oTotalRow BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    SET @iPageIndex = CASE
        WHEN ISNULL(@iPageIndex, 0) < 1 THEN 1
        ELSE @iPageIndex
    END;

    SET @iRowsPerPage = CASE
        WHEN ISNULL(@iRowsPerPage, 0) < 1 THEN 20
        ELSE @iRowsPerPage
    END;

    DECLARE @DataNhanSu TABLE (
        Id UNIQUEIDENTIFIER,
        MaNhanSu NVARCHAR(1000),
        HoTen NVARCHAR(MAX),
        CCCD NVARCHAR(100),
        NgaySinh DATETIME,
        GioiTinh NVARCHAR(1000),
		CongViecDuocPhan NVARCHAR(MAX)
    );

    INSERT INTO @DataNhanSu
    (
        Id, MaNhanSu, HoTen, CCCD, NgaySinh, GioiTinh, CongViecDuocPhan
    )
    SELECT
        ns.Id,
        ns.MaNhanSu,
        ns.HoTen,
        ns.CCCD,
        ns.NgaySinh,
        CASE
            WHEN ns.GioiTinhId = 0 THEN N'Nam'
            WHEN ns.GioiTinhId = 1 THEN N'Nữ'
            WHEN ns.GioiTinhId = 2 THEN N'Khác'
            ELSE N''
        END,
		ISNULL(cv.CongViecDuocPhan, N'') AS CongViecDuocPhan
    FROM THONGTINNHANSU ns
	OUTER APPLY
	(
		SELECT STRING_AGG(dc.TenGoi, N' | ') AS CongViecDuocPhan
		FROM NHANSUCHINHLY nscl
		INNER JOIN NHANSUCHINHLY_CONGVIEC nscv ON nscv.NhanSuChinhLyId = nscl.Id AND nscv.IsDeleted <> 1
		INNER JOIN DM_CONGVIEC dc
			ON dc.Id = nscv.CongViecId
		WHERE nscl.NhanSuId = ns.Id
		AND nscl.DuAnId = @iDuAnId
		AND nscl.IsDeleted <> 1
	) cv
    WHERE ns.IsDeleted <> 1
	AND (@iPhongBanId IS NULL OR ns.PhongBanId = @iPhongBanId)   -- 06/12/2026: chưa chọn phòng ban = tất cả (gồm thời vụ không phòng ban)
	AND (
		ISNULL(@iTextSearch, '') = ''
		OR ns.MaNhanSu LIKE N'%'+ @iTextSearch +'%'
		OR ns.HoTen LIKE N'%'+ @iTextSearch +'%'
	);

    SET @oTotalRow = (SELECT COUNT(*) FROM @DataNhanSu);

    SELECT *
    FROM @DataNhanSu
    ORDER BY MaNhanSu DESC
    OFFSET (@iPageIndex - 1) * @iRowsPerPage ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;
END
GO
