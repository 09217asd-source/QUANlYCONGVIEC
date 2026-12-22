-- =============================================
-- 1. STORE LẤY DANH SÁCH QUẢN LÝ KHEN THƯỞNG, KỶ LUẬT (INDEX)
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_NHANSU_QUANLYKHENTHUONG_GetListPaging]
    @iLoaiQuyetDinhId   INT = NULL,            -- 0: Khen thưởng, 1: Kỷ luật
    @iTuNgay            DATETIME = NULL,
    @iDenNgay           DATETIME = NULL,
    @iTextSearch        NVARCHAR(4000) = NULL,
    @iPageIndex         INT = 0,
    @iRowsPerPage       INT = 50,
    @oTotalRow          BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @TableTemp TABLE (Id UNIQUEIDENTIFIER);

    INSERT INTO @TableTemp
    SELECT DISTINCT KT.Id
    FROM dbo.NHANSU_QUANLYKHENTHUONGKYLUAT KT
    OUTER APPLY STRING_SPLIT(KT.NhanSuId, ';') AS s
    LEFT JOIN dbo.THONGTINNHANSU NS ON NS.Id = TRY_CONVERT(UNIQUEIDENTIFIER, s.value) AND NS.IsDeleted = 0
    WHERE KT.IsDeleted = 0
        AND (@iLoaiQuyetDinhId IS NULL OR KT.LoaiQuyetDinhId = @iLoaiQuyetDinhId)
        AND (@iTuNgay IS NULL OR DATEDIFF(DAY, @iTuNgay, KT.NgayQuyetDinh) >= 0)
        AND (@iDenNgay IS NULL OR DATEDIFF(DAY, KT.NgayQuyetDinh, @iDenNgay) >= 0)
        AND (
            ISNULL(@iTextSearch, '') = '' OR
            KT.SoQuyetDinh LIKE N'%' + @iTextSearch + '%' OR
            KT.NguoiKy LIKE N'%' + @iTextSearch + '%' OR
            NS.HoTen LIKE N'%' + @iTextSearch + '%' OR
            NS.MaNhanSu LIKE N'%' + @iTextSearch + '%' OR
            KT.LyDoKhenThuong LIKE N'%' + @iTextSearch + '%' OR
            KT.HanhViViPham LIKE N'%' + @iTextSearch + '%'
        );

    ;WITH NSList AS (
        SELECT
            KT.Id AS KTId,
            STRING_AGG(ISNULL(NS.MaNhanSu, '') + ' - ' + ISNULL(NS.HoTen, ''), CHAR(13)+CHAR(10)) AS DanhSachNhanSu
        FROM dbo.NHANSU_QUANLYKHENTHUONGKYLUAT KT
        OUTER APPLY STRING_SPLIT(KT.NhanSuId, ';') AS s
        LEFT JOIN dbo.THONGTINNHANSU NS
            ON NS.Id = TRY_CONVERT(UNIQUEIDENTIFIER, s.value)
            AND NS.IsDeleted = 0
        WHERE TRY_CONVERT(UNIQUEIDENTIFIER, s.value) IS NOT NULL
        GROUP BY KT.Id
    )
    SELECT
        KT.Id,
        KT.NhanSuId,
        ISNULL(NSList.DanhSachNhanSu, '') AS DanhSachNhanSu,
        KT.LoaiQuyetDinhId,
        CASE WHEN KT.LoaiQuyetDinhId = 0 THEN N'Khen thưởng' ELSE N'Kỷ luật' END AS TenLoaiQuyetDinh,
        KT.SoQuyetDinh,
        KT.NgayQuyetDinh,
        KT.NguoiKy,
        KT.ChucVuNguoiKyId,
        ISNULL(CV.TenGoi, '') AS TenChucVuNguoiKy,
        KT.CanCuPhapLy,

        -- Khen thưởng
        KT.LyDoKhenThuong,
        KT.ThanhTichDatDuoc,
        KT.HinhThucId,
        ISNULL(HT.TenGoi, '') AS TenHinhThuc,
        KT.DanhHieuId,
        ISNULL(DH.TenGoi, '') AS TenDanhHieu,
        KT.NgayKhenThuong,
        KT.NguonKinhPhi,

        -- Kỷ luật
        KT.HanhViViPham,
        KT.MucDoViPhamId,
        CASE
            WHEN KT.MucDoViPhamId = 0 THEN N'Thấp'
            WHEN KT.MucDoViPhamId = 1 THEN N'Trung bình'
            WHEN KT.MucDoViPhamId = 2 THEN N'Cao'
            ELSE N''
        END AS TenMucDoViPham,
        KT.HinhThucKyLuat,
        KT.THKyLuat_TuNgay,
        KT.THKyLuat_DenNgay,
        KT.BienPhapKhacPhuc,

        -- Nội dung tóm tắt hiển thị grid
        CASE
            WHEN KT.LoaiQuyetDinhId = 0 THEN ISNULL(KT.LyDoKhenThuong, '')
            ELSE ISNULL(KT.HanhViViPham, '')
        END AS NoiDung,

        KT.NguonGoc,
        KT.NgayTao,
        KT.NguoiTao,
        KT.NgaySua,
        KT.NguoiSua,
        KT.IsActived,
        KT.IsDeleted
    FROM dbo.NHANSU_QUANLYKHENTHUONGKYLUAT KT
    INNER JOIN @TableTemp T ON T.Id = KT.Id
    LEFT JOIN NSList ON NSList.KTId = KT.Id
    LEFT JOIN dbo.DM_HINHTHUCKHENTHUONG HT ON HT.Id = KT.HinhThucId AND HT.IsDeleted = 0
    LEFT JOIN dbo.DM_DANHHIEUKHENTHUONG DH ON DH.Id = KT.DanhHieuId AND DH.IsDeleted = 0
    LEFT JOIN dbo.DM_CHUCVU CV ON CV.Id = KT.ChucVuNguoiKyId AND CV.IsDeleted = 0
    ORDER BY KT.NgaySua DESC, KT.NgayTao DESC
    OFFSET @iPageIndex * @iRowsPerPage ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;

    SET @oTotalRow = (SELECT COUNT(*) FROM @TableTemp);
END
GO

-- =============================================
-- 2. STORE LẤY DANH SÁCH NHÂN SỰ CHO POPUP CHỌN NHÂN SỰ
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_NHANSU_FOR_KHENTHUONG_KYLUAT_GetListPaging]
    @iQuyetDinhKhenThuongId UNIQUEIDENTIFIER = NULL,
    @iDonViId               UNIQUEIDENTIFIER = NULL,
    @iChucDanhId            UNIQUEIDENTIFIER = NULL,
    @iPhongBanId            UNIQUEIDENTIFIER = NULL,
    @iTextSearch            NVARCHAR(4000) = NULL,
    @iPageIndex             INT = 0,
    @iRowsPerPage           INT = 20,
    @oTotalRow              BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @TableTemp TABLE (Id UNIQUEIDENTIFIER);

    INSERT INTO @TableTemp
    SELECT DL.Id
    FROM dbo.THONGTINNHANSU DL
    LEFT JOIN dbo.DM_DONVI DV ON DV.Id = DL.DonViId AND DV.IsDeleted = 0
    LEFT JOIN dbo.DM_PHONGBAN PB ON PB.Id = DL.PhongBanId AND PB.IsDeleted = 0
    WHERE DL.IsDeleted = 0
    AND (@iDonViId IS NULL OR @iDonViId = DL.DonViId)
    AND (@iChucDanhId IS NULL OR @iChucDanhId = DL.ChucDanhId)
    AND (@iPhongBanId IS NULL OR @iPhongBanId = DL.PhongBanId)
    AND
    (
        ISNULL(@iTextSearch, '') = '' OR
        DL.MaNhanSu LIKE N'%' + @iTextSearch + '%' OR
        DL.HoTen LIKE N'%' + @iTextSearch + '%' OR
        DL.CCCD LIKE N'%' + @iTextSearch + '%'
    );

    ;WITH DataForNhanSuDaChon AS (
        SELECT TRY_CONVERT(UNIQUEIDENTIFIER, s.value) AS NhanSuId
        FROM dbo.NHANSU_QUANLYKHENTHUONGKYLUAT KT
        OUTER APPLY STRING_SPLIT(KT.NhanSuId, ';') AS s
        WHERE KT.IsDeleted = 0
          AND KT.Id = @iQuyetDinhKhenThuongId
          AND TRY_CONVERT(UNIQUEIDENTIFIER, s.value) IS NOT NULL
    )
    SELECT DL.Id,
          DL.MaNhanSu,
          DL.HoTen,
          DL.CCCD,
          DL.NgaySinh,
          DL.SoDienThoai,
          DL.NoiSinh,
          CD.TenGoi AS ChucDanhStr,
          CASE
                WHEN DL.GioiTinhId = 0 THEN N'Nữ'
                WHEN DL.GioiTinhId = 1 THEN N'Nam'
                WHEN DL.GioiTinhId = 2 THEN N'Khác'
           ELSE ''
           END AS GioiTinhStr,
           DV.TenGoi AS DonViStr,
           PB.TenGoi AS PhongBanStr,
           NS_Chon.NhanSuId,
           CASE WHEN DL.LoaiHopDongId = 1 THEN N'Thử việc'
                WHEN DL.LoaiHopDongId = 2 THEN N'Xác định thời hạn'
                WHEN DL.LoaiHopDongId = 3 THEN N'Không xác định thời hạn'
                ELSE '' END AS LoaiHopDongStr
    FROM dbo.THONGTINNHANSU DL
    INNER JOIN @TableTemp D ON D.Id = DL.Id
    LEFT JOIN dbo.DM_DONVI DV ON DV.Id = DL.DonViId AND DV.IsDeleted = 0
    LEFT JOIN dbo.DM_PHONGBAN PB ON PB.Id = DL.PhongBanId AND PB.IsDeleted = 0
    LEFT JOIN dbo.DM_CHUCDANH CD ON CD.Id = DL.ChucDanhId AND CD.IsDeleted = 0
    LEFT JOIN DataForNhanSuDaChon NS_Chon ON NS_Chon.NhanSuId = DL.Id
    WHERE DL.IsDeleted = 0
    ORDER BY
    CASE
        WHEN NS_Chon.NhanSuId IS NOT NULL THEN 0
        ELSE 1
    END,
    DL.HoTen
    OFFSET @iPageIndex * @iRowsPerPage ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;

    SET @oTotalRow = (SELECT COUNT(*) FROM @TableTemp);
END
GO

-- =============================================
-- 3. STORE LẤY DANH SÁCH CHO TAB HỒ SƠ NHÂN SỰ
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_NHANSU_KHENTHUONGKYLUAT_TABVIEW]
    @iNhanSuId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        KT.Id,
        KT.NhanSuId,
        KT.LoaiQuyetDinhId,
        CASE WHEN KT.LoaiQuyetDinhId = 0 THEN N'Khen thưởng' ELSE N'Kỷ luật' END AS TenLoaiQuyetDinh,
        KT.SoQuyetDinh,
        KT.NgayQuyetDinh,
        KT.NguoiKy,
        KT.ChucVuNguoiKyId,
        ISNULL(CV.TenGoi, '') AS TenChucVuNguoiKy,
        KT.CanCuPhapLy,

        -- Khen thưởng
        KT.LyDoKhenThuong,
        KT.ThanhTichDatDuoc,
        KT.HinhThucId,
        ISNULL(HT.TenGoi, '') AS TenHinhThuc,
        KT.DanhHieuId,
        ISNULL(DH.TenGoi, '') AS TenDanhHieu,
        KT.NgayKhenThuong,
        KT.NguonKinhPhi,

        -- Kỷ luật
        KT.HanhViViPham,
        KT.MucDoViPhamId,
        CASE
            WHEN KT.MucDoViPhamId = 0 THEN N'Thấp'
            WHEN KT.MucDoViPhamId = 1 THEN N'Trung bình'
            WHEN KT.MucDoViPhamId = 2 THEN N'Cao'
            ELSE N''
        END AS TenMucDoViPham,
        KT.HinhThucKyLuat,
        KT.THKyLuat_TuNgay,
        KT.THKyLuat_DenNgay,
        KT.BienPhapKhacPhuc,

        KT.NguonGoc,
        KT.NgayTao,
        KT.NguoiTao,
        KT.NgaySua,
        KT.NguoiSua,
        KT.IsActived,
        KT.IsDeleted
    FROM dbo.NHANSU_QUANLYKHENTHUONGKYLUAT KT
    CROSS APPLY STRING_SPLIT(KT.NhanSuId, ';') AS s
    INNER JOIN dbo.THONGTINNHANSU NS
        ON NS.Id = TRY_CONVERT(UNIQUEIDENTIFIER, TRIM(s.value))
        AND NS.IsDeleted = 0
    LEFT JOIN dbo.DM_HINHTHUCKHENTHUONG HT ON HT.Id = KT.HinhThucId AND HT.IsDeleted = 0
    LEFT JOIN dbo.DM_DANHHIEUKHENTHUONG DH ON DH.Id = KT.DanhHieuId AND DH.IsDeleted = 0
    LEFT JOIN dbo.DM_CHUCVU CV ON CV.Id = KT.ChucVuNguoiKyId AND CV.IsDeleted = 0
    WHERE TRY_CONVERT(UNIQUEIDENTIFIER, TRIM(s.value)) IS NOT NULL
      AND NS.Id = @iNhanSuId
      AND KT.IsDeleted = 0
    ORDER BY KT.NgayQuyetDinh DESC;
END
GO
