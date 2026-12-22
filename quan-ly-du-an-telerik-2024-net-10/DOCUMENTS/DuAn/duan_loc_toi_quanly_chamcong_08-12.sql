/* =====================================================================================================================
   LỌC «DỰ ÁN TÔI ĐANG QUẢN LÝ CHẤM CÔNG» cho danh sách Quản lý dự án / Theo dõi dự án (08/12/2026)
   Chủ dự án: «trong quanlyduan hoặc theodoiduan: tôi muốn lọc những dự án mà tôi đang quản lý chấm công».
   - Thêm param @iQLChamCongUser NVARCHAR(100) = NULL vào sp_DUAN_QUANLYDUAN_GetListPaging (ĐẶT CUỐI, mặc định NULL → caller cũ không đổi).
   - Khi có giá trị: chỉ giữ dự án mà người dùng có quyền chấm công (dbo.fn_CL_CHAMNHANH_Quyen(@u, DuAnId) & 1 = 1) — đúng vị ngữ dùng ở sp_CL_DUAN_CuaToi.
   - KHÔNG đụng TVF fn_DUAN_QUANLYDUAN_GetListPaging; chỉ DELETE khỏi #TEMP sau khi nạp.
   Idempotent (CREATE OR ALTER). Sao lưu định nghĩa cũ: scratchpad/sp_duan_getlist_DEV.sql (md5 2c9579755275fa11c869605ca466c516, DEV==PROD).
   Đã chạy: DEV 08/12/2026 ✓ · PROD 08/12/2026 ✓ (md5 DEV=PROD = 3C44BC27BDC78C7A3A3BDA2B5EB7C4B0). Backup định nghĩa cũ: _saoluu_sp_DUAN_QUANLYDUAN_GetListPaging_PROD_truoc_08-12.sql
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_QUANLYDUAN_GetListPaging]
    @TrangThaiId INT,
    @iGiaiDoanId UNIQUEIDENTIFIER,
    @iChuDauTuId UNIQUEIDENTIFIER = NULL,
    @iNguoiChuTriId UNIQUEIDENTIFIER = NULL,
    @iTinhThanhId UNIQUEIDENTIFIER = NULL,
    @iTuNgay DATETIME,
    @iDenNgay DATETIME,
    @iTextSearch NVARCHAR(4000),
    @iPageIndex INT,
    @iRowsPerPage INT,
    @oTotalRow BIGINT OUTPUT,
    @iQLChamCongUser NVARCHAR(100) = NULL   -- 08/12/2026: lọc «dự án tôi đang quản lý chấm công»; NULL/rỗng = không lọc
AS
BEGIN
    -- Tạm lưu dữ liệu lọc vào bảng tạm
    SELECT *
    INTO #TEMP
    FROM fn_DUAN_QUANLYDUAN_GetListPaging(@TrangThaiId, @iGiaiDoanId, @iChuDauTuId, @iNguoiChuTriId, @iTinhThanhId, @iTuNgay, @iDenNgay, @iTextSearch);

    -- 08/12/2026: chỉ giữ dự án mà người dùng đang quản lý chấm công (quyền chấm công bit 1)
    IF NULLIF(LTRIM(RTRIM(ISNULL(@iQLChamCongUser, N''))), N'') IS NOT NULL
        DELETE t FROM #TEMP t
        WHERE ISNULL(dbo.fn_CL_CHAMNHANH_Quyen(@iQLChamCongUser, t.Id), 0) & 1 <> 1;

    -- Tổng số dòng
    SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);

    -- Trả về kết quả có phân trang
    SELECT *
    FROM #TEMP
    ORDER BY NgaySua DESC, NgayTao DESC
    OFFSET @iPageIndex * @iRowsPerPage ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;
END
