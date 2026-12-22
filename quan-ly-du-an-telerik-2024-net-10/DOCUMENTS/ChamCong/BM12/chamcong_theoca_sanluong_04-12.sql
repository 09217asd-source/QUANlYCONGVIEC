/* =====================================================================================================================
   04/12/2026 — CHẤM CÔNG THEO CA KHI CÓ SẢN LƯỢNG (nhân sự chỉnh lý / thời vụ số hoá)
   Quy ước (người dùng 04/12): «có sản lượng là có chấm công theo ca». File BM12 không có giờ vào/ra; hệ thống chưa có dữ liệu máy
   chấm công cho chỉnh lý (CHINHLY_DULIEUCHAMCONG trống) → màn «Dữ liệu chấm công chỉnh lý» hiển thị thêm dòng THEO CA cho mỗi
   người·ngày có kết quả ở «Chấm công nhân sự chỉnh lý» (khối lượng / giờ công > 0) mà chưa có giờ vào/ra.
   Giờ vào/ra = «Ca hành chính» (DM_CALAMVIEC, ký hiệu HC; không có thì 08:00–17:15). KHÔNG ghi vào bảng gốc — dòng ảo, Nguon cho biết.
   Có dữ liệu máy / import thật cho người·ngày đó thì dùng dữ liệu thật (Nguon = 'Máy chấm công / nhập file').
   CREATE OR ALTER — chạy y hệt DEV + PROD. Bản cũ: _saoluu_sp_CHAMCONGCHINHLY_GetListPaging_PROD_truoc_04-12.sql (DEV giống hệt).
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE [dbo].[sp_CHAMCONGCHINHLY_GetListPaging]
    @iTuNgay      DATETIME = NULL,
    @iDenNgay     DATETIME = NULL,
    @iTextSearch  NVARCHAR(4000),
    @iPageIndex   INT,
    @iRowsPerPage INT,
    @oTotalRow    BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @CaVao TIME = '08:00', @CaRa TIME = '17:15';
    SELECT TOP 1 @CaVao = ISNULL(ThoiGianBatDau, @CaVao), @CaRa = ISNULL(ThoiGianKetThuc, @CaRa)
    FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1
    ORDER BY CASE WHEN KyHieu = 'HC' THEN 0 ELSE 1 END, NgayTao;

    -- 1) dữ liệu giờ vào/ra thật (máy chấm công / nhập file) — như trước
    SELECT DL.Id, DL.NhanSuId, DL.MaNhanSu, DL.Ngay, DL.GioVao, DL.GioRa, DL.NgayTao, DL.NguoiTao, DL.NgaySua, DL.NguoiSua,
           DL.NgayXoa, DL.NguoiXoa, DL.IsDeleted, DL.CCCD, ns.HoTen, CAST(N'Máy chấm công / nhập file' AS NVARCHAR(400)) AS Nguon
    INTO #TEMP
    FROM CHINHLY_DULIEUCHAMCONG DL
    LEFT JOIN dbo.THONGTINNHANSU AS ns ON ns.Id = DL.NhanSuId AND ns.IsDeleted = 0
    WHERE ISNULL(DL.IsDeleted, 0) = 0
      AND (ISNULL(@iTextSearch, '') = '' OR DL.MaNhanSu LIKE N'%' + @iTextSearch + '%' OR ns.HoTen LIKE N'%' + @iTextSearch + '%' OR DL.CCCD LIKE N'%' + @iTextSearch + '%')
      AND (@iTuNgay IS NULL OR CAST(DL.Ngay AS DATE) >= CAST(@iTuNgay AS DATE))
      AND (@iDenNgay IS NULL OR CAST(DL.Ngay AS DATE) <= CAST(@iDenNgay AS DATE));

    -- 2) có sản lượng / giờ công ở «Chấm công nhân sự chỉnh lý» mà chưa có giờ vào/ra → chấm công theo ca
    INSERT #TEMP
    SELECT CAST(MIN(CAST(c.Id AS CHAR(36))) AS UNIQUEIDENTIFIER), c.NhanSuId, ISNULL(MAX(ns.MaNhanSu), N''), CAST(CAST(c.NgayChamCong AS DATE) AS DATETIME),
           CAST(CAST(c.NgayChamCong AS DATE) AS DATETIME) + CAST(@CaVao AS DATETIME), CAST(CAST(c.NgayChamCong AS DATE) AS DATETIME) + CAST(@CaRa AS DATETIME),
           ISNULL(MIN(c.NgayTao), GETDATE()), N'theo-ca', ISNULL(MAX(c.NgaySua), ISNULL(MIN(c.NgayTao), GETDATE())), ISNULL(MAX(c.NguoiSua), N'theo-ca'), NULL, NULL, CAST(0 AS BIT), MAX(ns.CCCD), MAX(ns.HoTen),
           LEFT(N'Theo ca (có sản lượng: ' + STRING_AGG(CAST(d.MaDuAn AS NVARCHAR(MAX)), N', ') WITHIN GROUP (ORDER BY d.MaDuAn) + N')', 400)
    FROM dbo.CHAMCONGNHANSUCHINHLY c
    JOIN dbo.THONGTINNHANSU ns ON ns.Id = c.NhanSuId AND ns.IsDeleted = 0
    LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId
    WHERE c.IsDeleted = 0
      AND EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v WHERE v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                  AND ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0) + ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) > 0)
      AND NOT EXISTS (SELECT 1 FROM #TEMP t WHERE (t.NhanSuId = c.NhanSuId OR (NULLIF(t.CCCD, N'') IS NOT NULL AND t.CCCD = ns.CCCD)) AND CAST(t.Ngay AS DATE) = CAST(c.NgayChamCong AS DATE))   -- dữ liệu máy có thể chỉ có CCCD
      AND (ISNULL(@iTextSearch, '') = '' OR ns.MaNhanSu LIKE N'%' + @iTextSearch + '%' OR ns.HoTen LIKE N'%' + @iTextSearch + '%' OR ns.CCCD LIKE N'%' + @iTextSearch + '%')
      AND (@iTuNgay IS NULL OR CAST(c.NgayChamCong AS DATE) >= CAST(@iTuNgay AS DATE))
      AND (@iDenNgay IS NULL OR CAST(c.NgayChamCong AS DATE) <= CAST(@iDenNgay AS DATE))
    GROUP BY c.NhanSuId, CAST(c.NgayChamCong AS DATE);

    SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);

    SELECT *
    FROM #TEMP
    ORDER BY Ngay DESC, MaNhanSu, HoTen
    OFFSET @iPageIndex * @iRowsPerPage ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;
END
GO
