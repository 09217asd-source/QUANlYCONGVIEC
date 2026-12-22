-- =============================================
-- Author:		nhidh
-- Create date: 26-10-2026
-- Description:	Lấy danh sách quản lý đào tạo bồi dưỡng có phân trang
-- =============================================
ALTER PROCEDURE [dbo].[sp_NV_QUYETDINHDAOTAOBOIDUONG_GetListPaging]
	@iIsDangVien INT = NULL,
    @iLoaiKhoaHocId INT = NULL,
    @iTuNgay DATETIME = NULL,
	@iDenNgay DATETIME = NULL,
	@iTextSearch NVARCHAR(4000) = NULL,
	@iPageIndex INT = 0,
	@iRowsPerPage INT = 20,
	@oTotalRow BIGINT OUTPUT
AS
BEGIN
	SET NOCOUNT ON;
    DECLARE @TableTemp TABLE (Id UNIQUEIDENTIFIER)

    ;WITH NSList AS (
        SELECT
            KT.QuyetDinhId AS QuyetDinhId,
            STRING_AGG(ISNULL(NS.MaNhanSu,'') + N' – ' + ISNULL(NS.HoTen,'') + N', ' + ISNULL(PB.TenGoi,''), CHAR(13)+CHAR(10)) AS DanhSachNhanSu
        FROM dbo.QUYETDINHDAOTAOBOIDUONG_NHANSU KT
        LEFT JOIN dbo.THONGTINNHANSU NS ON NS.Id = KT.NhanSuId AND NS.IsDeleted = 0
        LEFT JOIN dbo.DM_PHONGBAN PB ON PB.Id = NS.PhongBanId AND PB.IsDeleted = 0
        WHERE KT.IsDeleted = 0
        GROUP BY KT.QuyetDinhId
    )
    INSERT INTO @TableTemp
	SELECT KT.Id
	FROM dbo.NV_QUYETDINHDAOTAOBOIDUONG KT
    LEFT JOIN NSList ON NSList.QuyetDinhId = KT.Id
    LEFT JOIN dbo.QUYETDINHDAOTAOBOIDUONG_NHANSU QD_NS ON QD_NS.QuyetDinhId = KT.Id AND QD_NS.IsDeleted = 0
    WHERE KT.IsDeleted = 0
        AND (
            ISNULL(@iTextSearch, '') = '' OR
            KT.SoQuyetDinh LIKE N'%' + @iTextSearch + '%' OR
            KT.LopDaoTao LIKE N'%' + @iTextSearch + '%' OR
            NSList.DanhSachNhanSu LIKE N'%' + @iTextSearch + '%'
        )
        AND
        (
            @iLoaiKhoaHocId IS NULL OR (KT.LoaiKhoaHocId = @iLoaiKhoaHocId)
        )
        AND
	    (
		    @iTuNgay IS NULL OR KT.NgayQuyetDinh >= @iTuNgay
	    )
	    AND
	    (
		    @iDenNgay IS NULL OR KT.NgayQuyetDinh <= @iDenNgay
	    )
		AND (
			@iIsDangVien IS NULL
			OR EXISTS (
				SELECT 1
				FROM dbo.QUYETDINHDAOTAOBOIDUONG_NHANSU QD_NS2
				INNER JOIN dbo.THONGTINNHANSU NS2 ON NS2.Id = QD_NS2.NhanSuId AND NS2.IsDeleted = 0
				WHERE QD_NS2.QuyetDinhId = KT.Id
				  AND QD_NS2.IsDeleted = 0
				  AND NS2.IsDangVien = @iIsDangVien
			)
		)
    GROUP BY
        KT.Id,
        KT.LopDaoTao,
        NSList.DanhSachNhanSu,
        KT.SoQuyetDinh,
        KT.NgayQuyetDinh,
        KT.KinhPhi,
        KT.LoaiKhoaHocId,
        KT.SoNgay,
        KT.NoiDaoTao,
        KT.TuNgay,
        KT.DenNgay,
        KT.NgaySua,
        KT.NgayTao,
        KT.GhiChu;

	;WITH NSList AS (
        SELECT
            KT.QuyetDinhId AS QuyetDinhId,
            STRING_AGG(ISNULL(NS.MaNhanSu,'') + N' – ' + ISNULL(NS.HoTen,'') + N', ' + ISNULL(PB.TenGoi,''), CHAR(13)+CHAR(10)) AS DanhSachNhanSu
        FROM dbo.QUYETDINHDAOTAOBOIDUONG_NHANSU KT
        LEFT JOIN dbo.THONGTINNHANSU NS ON NS.Id = KT.NhanSuId AND NS.IsDeleted = 0
        LEFT JOIN dbo.DM_PHONGBAN PB ON PB.Id = NS.PhongBanId AND PB.IsDeleted = 0
        WHERE KT.IsDeleted = 0
        GROUP BY KT.QuyetDinhId
    )
    SELECT
        KT.Id,
        KT.LopDaoTao,
        NSList.DanhSachNhanSu,
        KT.SoQuyetDinh,
        KT.NgayQuyetDinh,
        KT.KinhPhi,
        KT.LoaiKhoaHocId,
        CASE WHEN KT.LoaiKhoaHocId = 1 THEN N'Theo ngày'
             WHEN KT.LoaiKhoaHocId = 2 THEN N'Theo khóa học'
             WHEN KT.LoaiKhoaHocId = 3 THEN N'Theo lớp'
             WHEN KT.LoaiKhoaHocId = 4 THEN N'Miễn phí'
        ELSE ''
        END AS LoaiKhoaHoc,
        KT.SoNgay,
        KT.NoiDaoTao,
        KT.TuNgay,
        KT.DenNgay,
        KT.NgaySua,
        KT.NgayTao,
        KT.GhiChu
    FROM dbo.NV_QUYETDINHDAOTAOBOIDUONG KT
    INNER JOIN @TableTemp D ON D.Id = KT.Id
    LEFT JOIN NSList ON NSList.QuyetDinhId = KT.Id
    LEFT JOIN dbo.QUYETDINHDAOTAOBOIDUONG_NHANSU QD_NS ON QD_NS.QuyetDinhId = KT.Id AND QD_NS.IsDeleted = 0
    WHERE KT.IsDeleted = 0
        AND
        (
            @iLoaiKhoaHocId IS NULL OR (KT.LoaiKhoaHocId = @iLoaiKhoaHocId)
        )
        AND
	    (
		    @iTuNgay IS NULL OR KT.NgayQuyetDinh >= @iTuNgay
	    )
	    AND
	    (
		    @iDenNgay IS NULL OR KT.NgayQuyetDinh <= @iDenNgay
	    )
    GROUP BY
        KT.Id,
        KT.LopDaoTao,
        NSList.DanhSachNhanSu,
        KT.SoQuyetDinh,
        KT.NgayQuyetDinh,
        KT.KinhPhi,
        KT.LoaiKhoaHocId,
        KT.SoNgay,
        KT.NoiDaoTao,
        KT.TuNgay,
        KT.DenNgay,
        KT.NgaySua,
        KT.NgayTao,
        KT.GhiChu
    ORDER BY KT.NgaySua DESC, KT.NgayTao DESC
	OFFSET @iPageIndex * @iRowsPerPage ROWS
	FETCH NEXT @iRowsPerPage ROWS ONLY;

	SET @oTotalRow = (SELECT COUNT(*) FROM @TableTemp)
END
GO
