/* Rà soát IsDeleted 16/12/2026 — nhóm A1, sinh từ định nghĩa đang sống trên PROD. Chỉ chạy trên PROD. Phục hồi: A1_PROD_phuchoi.sql — ĐÃ CHẠY PROD 16/12/2026 */
GO
SET NOEXEC OFF
GO
DECLARE @sai nvarchar(max) = (SELECT STRING_AGG(CAST(x.Ten AS nvarchar(max)), N', ') FROM (VALUES
(N'fn_DUAN_QUANLYDUAN_GetListPaging','F33B6750D121629E4059D88C5E5D9FA638B72303E77C325AE521D7DDD1FA1205'),
(N'sp_DUAN_QUANLYDUAN_GetListPagingLapKeHoach','CED64C295A3B90188D45E1A2ADA3E682C5E68442814DE82692ABD38172B698E8'),
(N'sp_ThongKe_SoGioCongTheoDuAn','8A0F077F1ECF708E98202B1059279E73110A33A9BC89F96E096A04A3C2234F86'),
(N'sp_BangChamCongTheoGio_ChiTiet','B682860E35F535BB8C7FC61453E50B086B20595F72971F032426D8D327542B17'),
(N'sp_HR_NHANSU_Luong','F8CC7702113E2E50726EC437D91F183690206AAA11E0594AF85E6CF5B4D21C87'),
(N'sp_HR_LuongKhoan_Save','57A06B8F1A7965EF0203A64B835CC83E6575C9EC2ADCFA1BB97AB648FE0D7FE0')) x(Ten, Bam) LEFT JOIN sys.sql_modules m ON m.object_id = OBJECT_ID(N'dbo.' + x.Ten)
  WHERE m.object_id IS NULL OR CONVERT(varchar(64), HASHBYTES('SHA2_256', m.definition), 2) <> x.Bam);
IF DB_NAME() <> N'QUANLYDUAN_2024' SET @sai = N'SAI CSDL ' + DB_NAME();
IF @sai IS NOT NULL BEGIN RAISERROR(N'DỪNG, không vá gì — sinh lại bản vá bằng va.py. Đã đổi: %s', 10, 1, @sai) WITH NOWAIT; SET NOEXEC ON; END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

-- =============================================
-- Author:		nhidh
-- Create date: 08-12-2025
-- Description:	Chuyển xử lý lấy danh sách dự án từ store sang function

-- Author:		nhidh
-- Update date: 13-11-2026
-- Description:	Điều chỉnh filter dự án bằng trạng thái
-- Update date: 19-11-2026
-- Description:	Lọc theo TRẠNG THÁI HIỆU LỰC (TrangThaiDuAnId, chưa gán thì suy ra) để khớp thống kê;
--              bổ sung cột TrangThaiHieuLuc; áp dụng @iTuNgay/@iDenNgay giống sp thống kê.
-- =============================================
CREATE OR ALTER FUNCTION [dbo].[fn_DUAN_QUANLYDUAN_GetListPaging]
(	
	@TrangThaiId INT,
    @iGiaiDoanId UNIQUEIDENTIFIER,
	@iChuDauTuId UNIQUEIDENTIFIER = NULL,
	@iNguoiChuTriId UNIQUEIDENTIFIER = NULL,
	@iTinhThanhId UNIQUEIDENTIFIER = NULL,
    @iTuNgay DATETIME,
    @iDenNgay DATETIME,
    @iTextSearch NVARCHAR(4000)
)
RETURNS TABLE 
AS
RETURN 
(
	SELECT 
        DA.Id,
		DA.MaDuAn,
		DA.TenDuAn,
		DA.ThoiGianBatDau,
		DA.ThoiGianKetThuc,
		DA.ChiPhiHoSo,
		DA.ChiPhiTrienKhai,
		DA.ChiPhiCode,
		DA.IsActived,
		DA.LoaiDuAn,
		DA.NgayTao,
		DA.NgaySua,
		DA.GiaTriHD,
		DA.DonViKyHD,
		DA.TinhThanhId,
		DA.GiaiDoanId,
		DA.LoaiHopDongId,
		DA.ChuDauTuId,

		(CASE 
			WHEN DP.Ten LIKE N'Tỉnh %' 
				THEN STUFF(DP.Ten, 1, LEN(N'Tỉnh '), '')
			WHEN DP.Ten LIKE N'Thành phố %'
				THEN STUFF(DP.Ten, 1, LEN(N'Thành phố '), '')
			ELSE DP.Ten
		END) AS [TinhThanh],

		LHD.TenGoi as LoaiHD,
        GD.TenGoi AS [GiaiDoan],
        CAST(DA.QuyThoiGianThucHien AS VARCHAR) + N' giờ' AS QuyThoiGian,

        -- ✅ BỔ SUNG 2 CỘT TRẢ VỀ
        tk.UserName AS UserName,
        tk.AnhDaiDien   AS Avatar,

        -- (anh đang dùng NguoiChuTri để hiển thị tên user, giữ lại nếu cần)
        tk.UserName AS NguoiChuTri,

        CAST(ISNULL(TongCV.TongSo, 0) as float) AS TongCV,
        CAST(ISNULL(GioHoanThanh.TongGio, 0) as float) AS TongGioCongHoanThanh,
        CAST(ISNULL(TongGio.TongTG, 0) as float) AS TongGioCong,

		CAST(ISNULL(0, 0) as float) AS VATHoaDon,

        CASE 
            WHEN ISNULL(TongGio.TongTG, 0) = 0 THEN 0
            ELSE ROUND(ISNULL(GioHoanThanh.TongGio, 0) * 100.0 / TongGio.TongTG, 2)
        END AS TyLeHoanThanh,

		CASE
			WHEN CAST(GETDATE() AS DATE) > CAST(DA.ThoiGianKetThuc AS DATE) 
				THEN N'Hết thời gian'
			WHEN CAST(GETDATE() AS DATE) = CAST(DA.ThoiGianKetThuc AS DATE) 
				THEN N'Hạn chót hôm nay'
			WHEN CAST(GETDATE() AS DATE) < CAST(DA.ThoiGianKetThuc AS DATE) 
				THEN N'Còn ' + CAST(DATEDIFF(DAY, GETDATE(), DA.ThoiGianKetThuc) AS nvarchar(256)) + N' ngày'
			ELSE N'Chưa xác định'
		END AS ThoiGianConLai,

		CDT.MaToChuc AS ChuDauTu,

        CAST(ISNULL(TongChi.TongChiDuAn, 0) AS FLOAT) AS SoTienThuChi,
		DA.LoaiDuAnId,
		DA.TrangThaiDuAnId,
		TT.TrangThaiHieuLuc                       -- trạng thái hiệu lực (1..7), dùng cho tab & thống kê

    FROM dbo.DUAN_QUANLYDUAN DA
    LEFT JOIN dbo.DM_GIAIDOANDUAN GD ON DA.GiaiDoanId = GD.Id
	LEFT JOIN dbo.DM_LOAIHOPDONG LHD ON LHD.Id = DA.LoaiHopDongId
	LEFT JOIN dbo.SYS_TINHTHANH DP ON DP.Id = DA.TinhThanhId

    -- ✅ JOIN TAIKHOAN đã có, chỉ cần đảm bảo có cột Avatar
    LEFT JOIN dbo.TAIKHOAN tk 
           ON tk.Id = DA.NguoiChuTriId 
          AND tk.IsActived = 1 
          AND tk.IsDeleted = 0

	LEFT JOIN dbo.DM_CHUDAUTU CDT ON DA.ChuDauTuId = CDT.Id AND CDT.IsDeleted = 0

    -- Trạng thái hiệu lực: mã danh mục nếu đã gán, chưa gán thì suy từ IsActived / giai đoạn / hạn
    -- (1 Đang lập hồ sơ · 2 Đang thực hiện · 3 Bảo hành · 4 Duy trì · 5 Quá hạn · 6 Kết thúc · 7 Chưa xác định)
    CROSS APPLY (
        SELECT TrangThaiHieuLuc = CASE
                WHEN DA.TrangThaiDuAnId BETWEEN 1 AND 7 THEN DA.TrangThaiDuAnId              -- đã gán trạng thái
                WHEN DA.IsActived = 0 THEN 6                                                   -- Kết thúc
                WHEN GD.TenGoi LIKE N'%bảo hành%' THEN 3                                       -- Bảo hành
                WHEN GD.TenGoi LIKE N'%duy trì%' OR LHD.TenGoi LIKE N'%duy trì%' THEN 4        -- Duy trì
                WHEN GD.TenGoi LIKE N'lập hồ sơ%'       OR GD.TenGoi LIKE N'đang lập hồ sơ%'
                  OR GD.TenGoi LIKE N'chuẩn bị hồ sơ%'  OR GD.TenGoi LIKE N'xây dựng hồ sơ%'
                  OR GD.TenGoi LIKE N'hoàn thiện hồ sơ%' THEN 1                                -- Đang lập hồ sơ
                WHEN CAST(DA.ThoiGianKetThuc AS DATE) < CAST(GETDATE() AS DATE) THEN 5        -- Quá hạn
                ELSE 2                                                                         -- Đang thực hiện
            END
    ) AS TT

    OUTER APPLY (
        SELECT COUNT(*) AS TongSo
        FROM dbo.DUAN_QUANLYCONGVIEC C
        WHERE C.IsDeleted = 0 AND C.DuAnId = DA.Id
    ) AS TongCV

    OUTER APPLY (
        SELECT SUM(ISNULL(C.SoGioThucTe, 0)) AS TongGio
        FROM dbo.DUAN_QUANLYCONGVIEC C
        WHERE C.IsDeleted = 0 AND C.DuAnId = DA.Id AND C.TrangThaiId = 6
    ) AS GioHoanThanh

    OUTER APPLY (
        SELECT SUM(ISNULL(C.TongThoiGianThucHien, 0)) AS TongTG
        FROM dbo.DUAN_QUANLYCONGVIEC C
        WHERE C.IsDeleted = 0 AND C.DuAnId = DA.Id
    ) AS TongGio

    OUTER APPLY (
        SELECT
            TongChiDuAn =
                ISNULL(TamUng.TongTamUng, 0)
              + ISNULL(TTUTong.TongThanhToanTamUng, 0)
              + ISNULL(DNTT.TongDeNghiThanhToan, 0)
        FROM (SELECT 1 AS X) Z
        OUTER APPLY (
            SELECT
                TongTamUng = SUM(
                    CAST(ISNULL(cttu.SoLuong, 0) AS DECIMAL(18,2))
                  * CAST(ISNULL(cttu.DonGia, 0)  AS DECIMAL(18,2))
                )
            FROM dbo.DM_QUANLYTAMUNG tu
            LEFT JOIN dbo.DM_QUANLYTAMUNG_CHITIET cttu
                   ON cttu.QuanLyTamUngId = tu.Id
            WHERE tu.isDeleted = 0
              AND tu.isActived = 1
              AND tu.DuAnId = DA.Id
        ) TamUng
        OUTER APPLY (
            SELECT
                TongThanhToanTamUng = SUM(
                    CAST(ISNULL(ttu.SoTienThanhToanTamUng, 0) AS DECIMAL(18,2))
                  - CAST(ISNULL(ttu.SoTienTamUngKyTruoc, 0)  AS DECIMAL(18,2))
                )
            FROM dbo.DM_QUANLYTHANHTOANTAMUNG ttu
            WHERE ttu.isDeleted = 0
              AND ttu.isActived = 1
              AND ttu.DuAnId = DA.Id
        ) TTUTong
        OUTER APPLY (
            SELECT
                TongDeNghiThanhToan = SUM(
                    CAST(ISNULL(ctdn.SoLuong, 0) AS DECIMAL(18,2))
                  * CAST(ISNULL(ctdn.DonGia, 0)  AS DECIMAL(18,2))
                )
            FROM dbo.DM_QUANLYDENGHITHANHTOAN dn
            LEFT JOIN dbo.DM_QUANLYDENGHITHANHTOAN_CHITIET ctdn
                   ON ctdn.QuanLyDeNghiThanhToanId = dn.Id AND ISNULL(ctdn.IsDeleted, 0) = 0
            WHERE dn.isDeleted = 0
              AND dn.isActived = 1
              AND dn.DuAnId = DA.Id
        ) DNTT
    ) AS TongChi

    WHERE 
		DA.IsDeleted = 0
		AND (ISNULL(@iGiaiDoanId, 0x0) = 0x0 OR DA.GiaiDoanId = @iGiaiDoanId)
		--AND (
  --          @TrangThaiId IS NULL OR @TrangThaiId = 0 
  --          OR (@TrangThaiId = 2 AND DA.IsActived = 1 AND DA.ThoiGianKetThuc < GETDATE())
  --          OR (@TrangThaiId = 6 AND DA.IsActived = 0)
  --          OR (@TrangThaiId = 1 AND DA.IsActived = 1 AND DA.ThoiGianKetThuc >= GETDATE())
  --      )
		AND (
			@TrangThaiId IS NULL OR @TrangThaiId = 0
			OR TT.TrangThaiHieuLuc = @TrangThaiId
		)
		-- Đồng bộ với sp_DUAN_ThongKeTrangThaiDuAn (trước đây function bỏ qua 2 tham số ngày)
		AND (@iTuNgay IS NULL OR DA.ThoiGianBatDau >= @iTuNgay)
		AND (@iDenNgay IS NULL OR DA.ThoiGianBatDau <= @iDenNgay)
		AND (
            ISNULL(@iTextSearch, '') = '' OR 
            DA.MaDuAn LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI OR
            DA.TenDuAn LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI OR
            GD.TenGoi LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI OR
            DA.ChuDauTu LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI
        )
		AND (@iNguoiChuTriId IS NULL OR DA.NguoiChuTriId = @iNguoiChuTriId)
		AND (@iChuDauTuId IS NULL OR DA.ChuDauTuId = @iChuDauTuId)
		AND (@iTinhThanhId IS NULL OR CDT.TinhThanhId = @iTinhThanhId)
);
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

/* =========================================================
 Author:        hieuhh (rewrite theo yêu cầu)
 Create date:   21-02-2026
 Description:   Danh sách dự án phân trang (lọc theo năm + phân quyền)
 Params ONLY:   @iNam, @iNguoiChuTriId, @iUserName, @iPageIndex, @iTextSearch, @iRowsPerPage, @oTotalRow
========================================================= */
CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_QUANLYDUAN_GetListPagingLapKeHoach]
(
      @iNam           INT = NULL
    , @iNguoiChuTriId UNIQUEIDENTIFIER = NULL
    , @iUserName      NVARCHAR(256)
    , @iPageIndex     INT = 0
    , @iTextSearch    NVARCHAR(4000) = NULL
    , @iRowsPerPage   INT = 10
    , @oTotalRow      BIGINT OUTPUT
)
AS
BEGIN
    SET NOCOUNT ON;

    /* =========================
       Normalize input
       ========================= */
    IF (@iPageIndex IS NULL OR @iPageIndex < 0) SET @iPageIndex = 0;
    IF (@iRowsPerPage IS NULL OR @iRowsPerPage <= 0) SET @iRowsPerPage = 10;
    IF (@iRowsPerPage > 2000) SET @iRowsPerPage = 2000;

    SET @iTextSearch = NULLIF(LTRIM(RTRIM(ISNULL(@iTextSearch, N''))), N'');
    SET @iUserName   = NULLIF(LTRIM(RTRIM(ISNULL(@iUserName,   N''))), N'');

    IF (@iNam IS NULL OR @iNam = 0) SET @iNam = NULL;

    DECLARE @iUserNameId UNIQUEIDENTIFIER = NULL;

    IF (@iUserName IS NOT NULL)
    BEGIN
        SELECT TOP 1 @iUserNameId = TK.Id
        FROM dbo.TAIKHOAN TK
        WHERE TK.IsActived = 1
          AND TK.IsDeleted = 0
          AND TK.UserName = @iUserName;
    END

    IF (@iUserNameId IS NULL)
    BEGIN
        SET @oTotalRow = 0;
        SELECT TOP (0)
              CAST(NULL AS UNIQUEIDENTIFIER) AS Id
            , CAST(NULL AS NVARCHAR(50))     AS MaDuAn
            , CAST(NULL AS NVARCHAR(4000))   AS TenDuAn
            , CAST(NULL AS DATETIME)         AS ThoiGianBatDau
            , CAST(NULL AS DATETIME)         AS ThoiGianKetThuc
            , CAST(NULL AS DECIMAL(18,2))    AS ChiPhiHoSo
            , CAST(NULL AS DECIMAL(18,2))    AS ChiPhiTrienKhai
            , CAST(NULL AS DECIMAL(18,2))    AS ChiPhiCode
            , CAST(NULL AS BIT)              AS IsActived
            , CAST(NULL AS INT)              AS LoaiDuAn
            , CAST(NULL AS DATETIME)         AS NgayTao
            , CAST(NULL AS DATETIME)         AS NgaySua
            , CAST(NULL AS DECIMAL(18,2))    AS GiaTriHD
            , CAST(NULL AS NVARCHAR(4000))   AS DonViKyHD
            , CAST(NULL AS NVARCHAR(4000))   AS TinhThanh
            , CAST(NULL AS NVARCHAR(4000))   AS LoaiHD
            , CAST(NULL AS NVARCHAR(4000))   AS GiaiDoan
            , CAST(NULL AS NVARCHAR(50))     AS QuyThoiGian
            , CAST(NULL AS NVARCHAR(4000))   AS UserName
            , CAST(NULL AS NVARCHAR(4000))   AS Avatar
            , CAST(NULL AS NVARCHAR(4000))   AS NguoiChuTri
            , CAST(NULL AS FLOAT)            AS TongCV
            , CAST(NULL AS FLOAT)            AS TongGioCongHoanThanh
            , CAST(NULL AS FLOAT)            AS TongGioCong
            , CAST(NULL AS FLOAT)            AS VATHoaDon
            , CAST(NULL AS FLOAT)            AS TyLeHoanThanh
            , CAST(NULL AS NVARCHAR(4000))   AS ThoiGianConLai
            , CAST(NULL AS NVARCHAR(4000))   AS ChuDauTu
            , CAST(NULL AS FLOAT)            AS SoTienThuChi
            , CAST(NULL AS INT)              AS IsKeHoach;
        RETURN;
    END

    ;WITH DuAnDuocPhanCong AS
    (
        SELECT DA.Id
        FROM dbo.DUAN_QUANLYDUAN DA
        WHERE
            (
                (LOWER(@iUserName) = N'ceo')
                OR EXISTS (
                    SELECT 1
                    FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU PC
                    WHERE PC.IsDeleted = 0
                      AND PC.DuAnId = DA.Id
                      AND PC.NhanSuId = @iUserNameId
                )
                OR DA.NguoiTao = @iUserName
            )
            AND DA.IsDeleted = 0
    )
    SELECT
        DA.Id,
        DA.MaDuAn,
        DA.TenDuAn,
        DA.ThoiGianBatDau,
        DA.ThoiGianKetThuc,
        DA.ChiPhiHoSo,
        DA.ChiPhiTrienKhai,
        DA.ChiPhiCode,
        DA.IsActived,
        DA.LoaiDuAn,
        DA.NgayTao,
        DA.NgaySua,
        DA.GiaTriHD,
        DA.DonViKyHD,

        (CASE
            WHEN DP.Ten LIKE N'Tỉnh %' THEN STUFF(DP.Ten, 1, LEN(N'Tỉnh '), '')
            WHEN DP.Ten LIKE N'Thành phố %' THEN STUFF(DP.Ten, 1, LEN(N'Thành phố '), '')
            ELSE DP.Ten
         END) AS [TinhThanh],

        LHD.TenGoi AS LoaiHD,
        GD.TenGoi  AS [GiaiDoan],
        CAST(DA.QuyThoiGianThucHien AS VARCHAR) + N' giờ' AS QuyThoiGian,

        tkLead.AnhDaiDien AS Avatar,

        CASE
            WHEN @iNguoiChuTriId IS NOT NULL THEN tkParam.UserName
            ELSE tkLead.UserName
        END AS UserName,

        tkLead.UserName AS NguoiChuTri,

        CAST(ISNULL(TongCV.TongSo, 0) AS FLOAT) AS TongCV,
        CAST(ISNULL(GioHoanThanh.TongGio, 0) AS FLOAT) AS TongGioCongHoanThanh,
        CAST(ISNULL(TongGio.TongTG, 0) AS FLOAT) AS TongGioCong,

        -- ✅ NEW: IsKeHoach = COUNT(ISNULL(CV.IsKeHoach,0)) theo DuAnId
        CAST(ISNULL(KeHoachCount.IsKeHoach, 0) AS INT) AS IsKeHoach,

        CAST(0 AS FLOAT) AS VATHoaDon,

        CASE
            WHEN ISNULL(TongGio.TongTG, 0) = 0 THEN 0
            ELSE ROUND(ISNULL(GioHoanThanh.TongGio, 0) * 100.0 / TongGio.TongTG, 2)
        END AS TyLeHoanThanh,

        CASE
            WHEN DA.ThoiGianKetThuc IS NULL THEN N'Chưa xác định'
            WHEN CAST(GETDATE() AS DATE) > CAST(DA.ThoiGianKetThuc AS DATE) THEN N'Hết thời gian'
            WHEN CAST(GETDATE() AS DATE) = CAST(DA.ThoiGianKetThuc AS DATE) THEN N'Hạn chót hôm nay'
            WHEN CAST(GETDATE() AS DATE) < CAST(DA.ThoiGianKetThuc AS DATE)
                THEN N'Còn ' + CAST(DATEDIFF(DAY, GETDATE(), DA.ThoiGianKetThuc) AS NVARCHAR(256)) + N' ngày'
            ELSE N'Chưa xác định'
        END AS ThoiGianConLai,

        CDT.MaToChuc AS ChuDauTu,

        CAST(ISNULL(TongChi.TongChiDuAn, 0) AS FLOAT) AS SoTienThuChi
    INTO #Filtered
    FROM dbo.DUAN_QUANLYDUAN DA
    INNER JOIN DuAnDuocPhanCong P ON P.Id = DA.Id

    LEFT JOIN dbo.DM_GIAIDOANDUAN GD ON DA.GiaiDoanId = GD.Id
    LEFT JOIN dbo.DM_LOAIHOPDONG LHD ON LHD.Id = DA.LoaiHopDongId
    LEFT JOIN dbo.SYS_TINHTHANH DP   ON DP.Id = DA.TinhThanhId
    LEFT JOIN dbo.DM_CHUDAUTU CDT    ON DA.ChuDauTuId = CDT.Id AND CDT.IsDeleted = 0

    LEFT JOIN dbo.TAIKHOAN tkLead
           ON tkLead.Id = DA.NguoiChuTriId
          AND tkLead.IsActived = 1
          AND tkLead.IsDeleted = 0

    LEFT JOIN dbo.TAIKHOAN tkParam
           ON tkParam.Id = @iNguoiChuTriId
          AND tkParam.IsActived = 1
          AND tkParam.IsDeleted = 0

    OUTER APPLY (
        SELECT COUNT(*) AS TongSo
        FROM dbo.DUAN_QUANLYCONGVIEC C
        WHERE C.IsDeleted = 0 AND C.DuAnId = DA.Id
    ) AS TongCV

    OUTER APPLY (
        SELECT SUM(ISNULL(C.SoGioThucTe, 0)) AS TongGio
        FROM dbo.DUAN_QUANLYCONGVIEC C
        WHERE C.IsDeleted = 0
          AND C.DuAnId = DA.Id
          AND C.TrangThaiId = 6
    ) AS GioHoanThanh

    OUTER APPLY (
        SELECT SUM(ISNULL(C.TongThoiGianThucHien, 0)) AS TongTG
        FROM dbo.DUAN_QUANLYCONGVIEC C
        WHERE C.IsDeleted = 0 AND C.DuAnId = DA.Id
    ) AS TongGio

    -- ✅ NEW: COUNT(ISNULL(IsKeHoach,0)) theo DuAnId
    OUTER APPLY (
        SELECT COUNT(ISNULL(C.IsKeHoach, 0)) AS IsKeHoach
        FROM dbo.DUAN_QUANLYCONGVIEC C
        WHERE C.IsDeleted = 0
          AND C.DuAnId = DA.Id
    ) AS KeHoachCount

    OUTER APPLY (
        SELECT
            TongChiDuAn =
                ISNULL(TamUng.TongTamUng, 0)
              + ISNULL(TTUTong.TongThanhToanTamUng, 0)
              + ISNULL(DNTT.TongDeNghiThanhToan, 0)
        FROM (SELECT 1 AS X) Z
        OUTER APPLY (
            SELECT
                TongTamUng = SUM(
                    CAST(ISNULL(cttu.SoLuong, 0) AS DECIMAL(18,2))
                  * CAST(ISNULL(cttu.DonGia, 0)  AS DECIMAL(18,2))
                )
            FROM dbo.DM_QUANLYTAMUNG tu
            LEFT JOIN dbo.DM_QUANLYTAMUNG_CHITIET cttu
                   ON cttu.QuanLyTamUngId = tu.Id
            WHERE tu.isDeleted = 0
              AND tu.isActived = 1
              AND tu.DuAnId = DA.Id
        ) TamUng
        OUTER APPLY (
            SELECT
                TongThanhToanTamUng = SUM(
                    CAST(ISNULL(ttu.SoTienThanhToanTamUng, 0) AS DECIMAL(18,2))
                  - CAST(ISNULL(ttu.SoTienTamUngKyTruoc, 0)  AS DECIMAL(18,2))
                )
            FROM dbo.DM_QUANLYTHANHTOANTAMUNG ttu
            WHERE ttu.isDeleted = 0
              AND ttu.isActived = 1
              AND ttu.DuAnId = DA.Id
        ) TTUTong
        OUTER APPLY (
            SELECT
                TongDeNghiThanhToan = SUM(
                    CAST(ISNULL(ctdn.SoLuong, 0) AS DECIMAL(18,2))
                  * CAST(ISNULL(ctdn.DonGia, 0)  AS DECIMAL(18,2))
                )
            FROM dbo.DM_QUANLYDENGHITHANHTOAN dn
            LEFT JOIN dbo.DM_QUANLYDENGHITHANHTOAN_CHITIET ctdn
                   ON ctdn.QuanLyDeNghiThanhToanId = dn.Id AND ISNULL(ctdn.IsDeleted, 0) = 0
            WHERE dn.isDeleted = 0
              AND dn.isActived = 1
              AND dn.DuAnId = DA.Id
        ) DNTT
    ) AS TongChi

    WHERE
        DA.IsDeleted = 0
      AND (
            (@iNam IS NULL OR @iNam = 0)
         OR (@iNam = 1 AND (DA.ThoiGianBatDau IS NULL OR DA.ThoiGianKetThuc IS NULL))
         OR (@iNam NOT IN (0,1) AND @iNam IS NOT NULL
             AND YEAR(DA.ThoiGianBatDau) <= @iNam
             AND YEAR(DA.ThoiGianKetThuc) >= @iNam
            )
      )
      AND ( @iNguoiChuTriId IS NULL OR DA.NguoiChuTriId = @iNguoiChuTriId )
      AND (
            @iTextSearch IS NULL
            OR DA.MaDuAn    LIKE (N'%' + @iTextSearch + N'%') COLLATE Latin1_General_CI_AI
            OR DA.TenDuAn   LIKE (N'%' + @iTextSearch + N'%') COLLATE Latin1_General_CI_AI
            OR GD.TenGoi    LIKE (N'%' + @iTextSearch + N'%') COLLATE Latin1_General_CI_AI
            OR CDT.MaToChuc LIKE (N'%' + @iTextSearch + N'%') COLLATE Latin1_General_CI_AI
      );

    SELECT @oTotalRow = COUNT(1) FROM #Filtered;

    SELECT *
    FROM #Filtered
    ORDER BY NgayTao DESC, MaDuAn ASC
    OFFSET (@iPageIndex * @iRowsPerPage) ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;

    DROP TABLE #Filtered;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROC [dbo].[sp_ThongKe_SoGioCongTheoDuAn]	
	@iDuAnId UNIQUEIDENTIFIER = NULL
AS
BEGIN
	SELECT 
		DA.TenDuAn,
		DA.IsActived, 
		ISNULL(SUM(CT.SoGioCong), 0) AS TongSoGioCong,
		ISNULL(SUM(CV.GioCongDuKien), 0) AS GioCongDuKien,
		ISNULL(SUM(CVL.SoGioTest), 0) AS TongSoGioTest,
		ISNULL(SUM(CVL.SoGioFix), 0) AS TongSoGioFix,
		ISNULL(SUM(CT.SoGioCong), 0) 
			+ ISNULL(SUM(CVL.SoGioTest), 0) 
			+ ISNULL(SUM(CVL.SoGioFix), 0) AS TongSoGioCuaDuAn,
		CASE 
			WHEN DA.IsActived = 1 THEN N'Đang thực hiện'
			ELSE N'Dừng thực hiện'
		END AS TrangThai
	FROM DUAN_QUANLYDUAN DA
	LEFT JOIN DUAN_QUANLYCONGVIEC CV ON CV.DuAnId = DA.Id AND CV.IsDeleted = 0
	LEFT JOIN DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.CongViecId = CV.Id AND ISNULL(CT.IsDeleted, 0) = 0
	LEFT JOIN DUAN_QUANLYCONGVIEC_LOI CVL ON CVL.ChiTietCongViecId = CT.Id AND ISNULL(CVL.IsDeleted, 0) = 0
	WHERE DA.IsDeleted = 0
		AND (@iDuAnId IS NULL OR DA.Id = @iDuAnId)
	GROUP BY DA.TenDuAn, DA.IsActived
	ORDER BY DA.TenDuAn, DA.IsActived DESC

END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
--Người tạo: Lê Việt Thắng
--Nội dung: Thống kê chấm công theo giờ
--Ngày tạo: 27/09/2025
CREATE OR ALTER PROC [dbo].[sp_BangChamCongTheoGio_ChiTiet]
    @iTuNgay DATE = NULL,
    @iDenNgay DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- Nếu không truyền tham số thì lấy theo tháng hiện tại
    IF @iTuNgay IS NULL 
        SET @iTuNgay = DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1);
    IF @iDenNgay IS NULL 
        SET @iDenNgay = EOMONTH(@iTuNgay);

    -------------------------------------------------------------------
    -- 1. Tạo danh sách ngày
    -------------------------------------------------------------------
    ;WITH Dates AS
    (
        SELECT @iTuNgay AS NgayThang, 1 AS ThuTu
        UNION ALL
        SELECT DATEADD(DAY, 1, NgayThang), ThuTu + 1
        FROM Dates
        WHERE NgayThang < @iDenNgay
    )
    SELECT NgayThang, ThuTu 
    INTO #Dates 
    FROM Dates 
    OPTION (MAXRECURSION 0);

    -------------------------------------------------------------------
    -- 2. Lấy dữ liệu gốc
    -------------------------------------------------------------------
    ;WITH DULIEUNGAY AS
    (
        SELECT
            ns.Id AS NhanSuId,
            ns.MaNhanSu,
            ns.HoTen,
            CAST(cc.NgayThang AS DATE) AS NgayThang,
            MIN(cc.GioVao) AS GioVao,
            MAX(cc.GioRa) AS GioRa
        FROM THONGTINNHANSU ns
        LEFT JOIN TAIKHOAN tk ON tk.MaNV = ns.MaNhanSu AND tk.IsActived = 1 AND tk.IsDeleted = 0
        LEFT JOIN CHAMCONG cc
               ON cc.NhanVienId = tk.Id AND ISNULL(cc.IsDeleted, 0) = 0
              AND CAST(cc.NgayThang AS DATE) BETWEEN @iTuNgay AND @iDenNgay
        WHERE ns.IsDeleted = 0
        GROUP BY ns.Id, ns.MaNhanSu, ns.HoTen, CAST(cc.NgayThang AS DATE)
    )
    SELECT * 
    INTO #DataRaw
    FROM DULIEUNGAY;

    -------------------------------------------------------------------
    -- 3. Danh sách cột pivot
    -------------------------------------------------------------------
    DECLARE @cols NVARCHAR(MAX);
    SELECT @cols = STRING_AGG(QUOTENAME('Ngay_' + CAST(ThuTu AS NVARCHAR(3))), ',')
    FROM #Dates;

    -------------------------------------------------------------------
    -- 4. Header ngày (dd/MM/yyyy)
    -------------------------------------------------------------------
    DECLARE @headerNgay NVARCHAR(MAX);

    SELECT @headerNgay = STRING_AGG('''' + FORMAT(NgayThang, 'dd/MM/yyyy') + ''' AS ' 
                                    + QUOTENAME('Ngay_' + CAST(ThuTu AS VARCHAR(3))), ', ')
    FROM #Dates;

-------------------------------------------------------------------
-- 5. Query động (có thêm STT)
-------------------------------------------------------------------
DECLARE @query NVARCHAR(MAX);

SET @query = N'
    SELECT * FROM (
        -- Dòng header ngày
        SELECT 0 AS RowType, N''STT'' AS STT, N''Mã nhân sự'' AS MaNhanSu, N''Họ và tên'' AS HoTen, ' + @headerNgay + N'
        UNION ALL
        -- Dữ liệu
        SELECT 1, 
               CAST(ROW_NUMBER() OVER (ORDER BY p.HoTen) AS NVARCHAR(10)) AS STT,
               MaNhanSu, HoTen, ' + @cols + N'
        FROM
        (
            SELECT ns.MaNhanSu, ns.HoTen,
                   ''Ngay_'' + CAST(d.ThuTu AS NVARCHAR(3)) AS NgayThu,
                   ISNULL(CONVERT(NVARCHAR(5), dl.GioVao, 108), ''00:00'') 
                   + '' - '' + 
                   ISNULL(CONVERT(NVARCHAR(5), dl.GioRa, 108), ''00:00'') 
                   + CASE 
                       WHEN dl.GioVao IS NOT NULL 
                            AND CAST(dl.GioVao AS TIME) > ''08:00'' 
                       THEN '''' 
                       ELSE '''' 
                     END AS Gio
            FROM THONGTINNHANSU ns
            CROSS JOIN #Dates d
            LEFT JOIN #DataRaw dl
                   ON ns.Id = dl.NhanSuId 
                  AND d.NgayThang = dl.NgayThang
            WHERE ns.IsDeleted = 0
        ) x
        PIVOT
        (
            MAX(Gio) FOR NgayThu IN (' + @cols + ')
        ) p
    ) t
    ORDER BY RowType, HoTen;';

    -------------------------------------------------------------------
    -- 6. Thực thi
    -------------------------------------------------------------------
    EXEC sp_executesql @query;

    DROP TABLE #Dates;
    DROP TABLE #DataRaw;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

-- sp_HR_NHANSU_Luong (sheet Nhân sự sổ lương): GIỮ NGUYÊN như cũ theo người dùng (05/12) — sổ lương không đổi
CREATE OR ALTER PROCEDURE dbo.sp_HR_NHANSU_Luong
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @HD VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')),
            @Ns UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.NhanSuId') AS UNIQUEIDENTIFIER),
            @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @Tu DATE = TRY_CAST(JSON_VALUE(@ThamSo, '$.TuNgay') AS DATE), @NgayNghi DATE = TRY_CAST(JSON_VALUE(@ThamSo, '$.NgayNghi') AS DATE),
            @Loai INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.LoaiNhanVienId') AS INT), @ChamCong BIT = TRY_CAST(JSON_VALUE(@ThamSo, '$.IsChamCong') AS BIT),
            @LyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.LyDo'))), N''),
            @Lan UNIQUEIDENTIFIER = NEWID(), @KhongTinhLai BIT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.KhongTinhLai') AS BIT), 0),   -- [02/12] 1 = chỉ đổi loại (diễn biến / đợt / hồ sơ), KHÔNG tự sinh / ẩn dòng bảng lương · lương khoán
            @Hom DATE = CAST(GETDATE() AS DATE), @CanhBao NVARCHAR(MAX) = NULL;
    DECLARE @TenLoai TABLE (Id INT PRIMARY KEY, Ten NVARCHAR(40));
    INSERT @TenLoai VALUES (1, N'Chính thức'), (2, N'Thử việc'), (3, N'Cộng tác viên'), (4, N'Tập sự'), (5, N'Thực tập'), (6, N'Không trả lương'), (7, N'Khác'), (8, N'Khoán tháng'), (9, N'Thời vụ');

    IF @HD = 'DS'
    BEGIN
        IF @Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12 THROW 51801, N'Chọn kỳ.', 1;
        DECLARE @Dau DATE = DATEFROMPARTS(@Nam, @Thang, 1), @Cuoi DATE = EOMONTH(DATEFROMPARTS(@Nam, @Thang, 1));
        SELECT (SELECT Nam = @Nam, Thang = @Thang, DaChiTra = dbo.fn_HR_LUONG_KhoaChiTra(@Nam, @Thang),
            Loai = JSON_QUERY((SELECT Id, Ten, Nhom = dbo.fn_HR_NhomLuong(Id) FROM @TenLoai FOR JSON PATH)),
            Dong = JSON_QUERY(ISNULL((
                SELECT NhanSuId = n.Id, n.HoTen, n.MaNhanSu, TenDonVi = dv.TenGoi, PhongBan = pb.TenGoi, ChucVu = cv.TenChucVu, n.ChucVuId,
                       LoaiTaiKy = lt.LoaiNhanVienId, TenLoai = tl.Ten, NhomLuong = dbo.fn_HR_NhomLuong(lt.LoaiNhanVienId),
                       -- [02/12] NHÓM TẠI KỲ theo DỮ LIỆU CHI TRẢ (không chỉ theo loại hồ sơ): CTV = loại 3/8 có lương khoán tháng (hoặc 3 tháng gần đây và còn làm) — đúng danh sách sheet CTV các tháng;
                       -- chi qua HR_THOIVU_CHITRA trong tháng = «Thời vụ có trả tiền»; loại 3/8/9 không chi = «Thời vụ không trả tiền» (nhiều hồ sơ ghi CTV nhưng chỉ nhận tiền thời vụ)
                       NhomKy = CASE WHEN lt.LoaiNhanVienId IN (1, 2, 4) THEN N'Lương chính thức'
                                     WHEN lt.LoaiNhanVienId IN (3, 8) AND (khk.CoKy = 1 OR (ISNULL(lk.CoLam, 0) = 1 AND khk.Gan = 1)) THEN N'Lương CTV'
                                     WHEN tvk.So > 0 OR (lt.LoaiNhanVienId = 9 AND khk.CoKy = 1) THEN N'Thời vụ có trả tiền'
                                     WHEN lt.LoaiNhanVienId IN (3, 8, 9) THEN N'Thời vụ không trả tiền'
                                     ELSE N'Ngoài bảng lương' END,
                       SoDongThoiVu = tvk.So, TienThoiVu = tvk.Tien, KhoanGanDay = CAST(ISNULL(khk.Gan, 0) AS BIT),
                       IsChamCong = CAST(ISNULL(lt.IsChamCong, 1) AS BIT),
                       LoaiTu = CONVERT(VARCHAR(10), lt.TuNgay, 23), LoaiHoSo = n.LoaiNhanVienId, ChamCongHoSo = n.IsChamCong,
                       NgayVao = CONVERT(VARCHAR(10), n.NgayVaoCty, 23), CoLam = CAST(ISNULL(lk.CoLam, 0) AS BIT),
                       DotTu = CONVERT(VARCHAR(10), dt.TuNgay, 23), DotDen = CONVERT(VARCHAR(10), dt.DenNgay, 23), LyDoNghi = dt.LyDoNghi,
                       -- [02/12] ngày kết thúc HĐ ở TƯƠNG LAI không phải ngày nghỉ (vd Đặng Minh Khuyên HĐ đến 31/03/2028 vẫn đang làm):
                       -- ngày nghỉ = đợt làm việc đã khép; hồ sơ chỉ tính khi ngày kết thúc HĐ đã qua. HetHD hiện riêng «HĐ đến».
                       NgayNghi = CONVERT(VARCHAR(10), COALESCE(dt.DenNgay, CASE WHEN n.NgayKetThucHopDong <= @Hom THEN n.NgayKetThucHopDong END), 23),
                       DaNghi = CAST(CASE WHEN COALESCE(dt.DenNgay, CASE WHEN n.NgayKetThucHopDong <= @Hom THEN n.NgayKetThucHopDong END) < @Hom THEN 1 ELSE 0 END AS BIT),
                       HetHD = CONVERT(VARCHAR(10), n.NgayKetThucHopDong, 23),
                       n.IsActived,
                       LuongCB = (SELECT TOP 1 t.LuongCB FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = n.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.LuongCB IS NOT NULL AND t.TuNgay <= @Cuoi ORDER BY t.TuNgay DESC),
                       CoBangLuong = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = n.Id AND b.Nam = @Nam AND b.Thang = @Thang AND ISNULL(b.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS BIT),
                       CoKhoan = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.NhanSuId = n.Id AND k.Nam = @Nam AND k.Thang = @Thang AND ISNULL(k.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS BIT),
                       SoLanSua = (SELECT COUNT(DISTINCT l.LanId) FROM dbo.HR_NHANSU_LUONG_LS l WHERE l.NhanSuId = n.Id AND l.DaPhucHoi = 0),
                       -- [02/12] ĐỐI CHIẾU hồ sơ ThongTinNhanSu (hiện tại) ↔ dữ liệu tính lương: lệch → cảnh báo + thao tác đồng bộ gợi ý
                       DoiChieu = JSON_QUERY(ISNULL((SELECT dc.Ma, dc.ThongBao, dc.HanhDong, dc.Loai, dc.Ngay FROM (
                           SELECT Ma = 'LOAI', ThongBao = N'Hồ sơ: ' + ISNULL(th.Ten, N'—') + N' (' + dbo.fn_HR_NhomLuong(n.LoaiNhanVienId) + N') ≠ diễn biến hiện hành: ' + ISNULL(tn.Ten, N'—') + N' (' + dbo.fn_HR_NhomLuong(lh.LoaiNhanVienId) + N')',
                                  HanhDong = 'NHOM', Loai = n.LoaiNhanVienId, Ngay = CONVERT(VARCHAR(10), DATEFROMPARTS(YEAR(@Hom), MONTH(@Hom), 1), 23)
                           WHERE n.LoaiNhanVienId IS NOT NULL AND ISNULL(lh.LoaiNhanVienId, -1) <> n.LoaiNhanVienId
                           UNION ALL SELECT 'CHAMCONG', N'Hồ sơ chấm công: ' + CASE WHEN n.IsChamCong = 1 THEN N'có' ELSE N'không' END + N' ≠ diễn biến: ' + CASE WHEN lh.IsChamCong = 1 THEN N'có' ELSE N'không' END,
                                  'NHOM', ISNULL(lh.LoaiNhanVienId, n.LoaiNhanVienId), CONVERT(VARCHAR(10), DATEFROMPARTS(YEAR(@Hom), MONTH(@Hom), 1), 23)
                           WHERE n.IsChamCong IS NOT NULL AND lh.IsChamCong IS NOT NULL AND n.IsChamCong <> lh.IsChamCong
                           UNION ALL SELECT 'NGHI', N'Hồ sơ có ngày kết thúc ' + CONVERT(VARCHAR(10), n.NgayKetThucHopDong, 103) + N' nhưng đợt làm việc ' + CASE WHEN dm.DenNgay IS NULL THEN N'còn mở' ELSE N'kết thúc ' + CONVERT(VARCHAR(10), dm.DenNgay, 103) END,
                                  'NGHI', NULL, CONVERT(VARCHAR(10), n.NgayKetThucHopDong, 23)
                           WHERE n.NgayKetThucHopDong IS NOT NULL AND n.NgayKetThucHopDong <= @Hom AND dm.TuNgay IS NOT NULL AND dm.TuNgay <= n.NgayKetThucHopDong AND ISNULL(dm.DenNgay, '9999-12-31') <> n.NgayKetThucHopDong
                           UNION ALL SELECT 'HOATDONG', N'Hồ sơ ngừng hoạt động (không ghi ngày kết thúc) nhưng đợt làm việc còn mở', 'NGHI', NULL, CONVERT(VARCHAR(10), @Hom, 23)
                           WHERE ISNULL(n.IsActived, 1) = 0 AND n.NgayKetThucHopDong IS NULL AND dm.TuNgay IS NOT NULL AND dm.DenNgay IS NULL
                           UNION ALL SELECT 'LAMLAI', N'Hồ sơ đang hoạt động (không ngày kết thúc) nhưng đợt làm việc đã khép ' + CONVERT(VARCHAR(10), dm.DenNgay, 103), 'LAMLAI', NULL, CONVERT(VARCHAR(10), DATEADD(DAY, 1, dm.DenNgay), 23)
                           WHERE ISNULL(n.IsActived, 1) = 1 AND n.NgayKetThucHopDong IS NULL AND dm.DenNgay IS NOT NULL AND dm.DenNgay < @Hom
                           UNION ALL SELECT 'MUCLUONG', N'Hồ sơ mức lương ' + FORMAT(n.MucLuong, 'N0', 'vi-VN') + N' ≠ Quá trình thâm niên hiện hành ' + FORMAT(qh.LuongCB, 'N0', 'vi-VN'), 'HOSOQT', NULL, NULL
                           WHERE n.MucLuong >= 500000 AND qh.LuongCB > 0 AND ABS(n.MucLuong - qh.LuongCB) >= 1 AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_LINHHOAT lh2 WHERE lh2.NhanSuId = n.Id)
                           UNION ALL SELECT 'CHUCVU', N'Hồ sơ chức vụ «' + ISNULL(cv.TenChucVu, N'—') + N'» ≠ Quá trình thâm niên «' + ISNULL(cq.TenChucVu, N'—') + N'»', 'HOSOQT', NULL, NULL
                           WHERE n.ChucVuId IS NOT NULL AND qc.ChucVuId IS NOT NULL AND n.ChucVuId <> qc.ChucVuId
                           UNION ALL SELECT 'BANGLUONG', N'Tháng ' + CAST(@Thang AS NVARCHAR(2)) + N' còn dòng ' + CASE WHEN dbo.fn_HR_NhomLuong(lt.LoaiNhanVienId) = N'Lương chính thức' THEN N'lương khoán' ELSE N'bảng lương' END
                                  + N' nhưng nhóm tại tháng là «' + dbo.fn_HR_NhomLuong(lt.LoaiNhanVienId) + N'» — tính lại theo nhóm', 'NHOM', lt.LoaiNhanVienId, CONVERT(VARCHAR(10), @Dau, 23)
                           WHERE dbo.fn_HR_LUONG_KhoaChiTra(@Nam, @Thang) = 0 AND (
                                 (dbo.fn_HR_NhomLuong(lt.LoaiNhanVienId) = N'Lương chính thức' AND EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.NhanSuId = n.Id AND k.Nam = @Nam AND k.Thang = @Thang AND ISNULL(k.IsDeleted, 0) = 0))
                              OR (dbo.fn_HR_NhomLuong(lt.LoaiNhanVienId) <> N'Lương chính thức' AND EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = n.Id AND b.Nam = @Nam AND b.Thang = @Thang AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.TrangThaiDuyet, 0) < 2
                                      AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.NhanSuId = n.Id AND k.Nam = @Nam AND k.Thang = @Thang AND ISNULL(k.IsDeleted, 0) = 0))))
                       ) dc FOR JSON PATH), '[]')),
                       n.ThuTu
                FROM dbo.THONGTINNHANSU n
                LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = n.ChucVuId
                LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = n.PhongBanId
                LEFT JOIN dbo.DM_DONVI dv ON dv.Id = n.DonViId
                OUTER APPLY (SELECT TOP 1 x.LoaiNhanVienId, x.IsChamCong, x.TuNgay FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(n.Id, @Cuoi) x) lt
                LEFT JOIN @TenLoai tl ON tl.Id = lt.LoaiNhanVienId
                OUTER APPLY (SELECT TOP 1 x.CoLam FROM dbo.fn_HR_NhanSu_LamTrongKy(n.Id, @Dau, @Cuoi) x) lk
                OUTER APPLY (SELECT So = COUNT(*), Tien = SUM(t.ThanhTien) FROM dbo.HR_THOIVU_CHITRA t WHERE t.NhanSuId = n.Id AND t.Nam = @Nam AND t.Thang = @Thang AND t.IsDeleted = 0) tvk
                OUTER APPLY (SELECT CoKy = MAX(CASE WHEN k.Nam = @Nam AND k.Thang = @Thang THEN 1 ELSE 0 END), Gan = MAX(1) FROM dbo.HR_LUONGKHOAN_THANG k
                             WHERE k.NhanSuId = n.Id AND ISNULL(k.IsDeleted, 0) = 0 AND k.Nam * 12 + k.Thang BETWEEN @Nam * 12 + @Thang - 3 AND @Nam * 12 + @Thang) khk
                OUTER APPLY (SELECT TOP 1 d.TuNgay, d.DenNgay, d.LyDoNghi FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = n.Id AND d.IsDeleted = 0 AND d.TuNgay <= @Cuoi ORDER BY d.TuNgay DESC) dt
                -- hiện hành (hôm nay) để đối chiếu với hồ sơ
                OUTER APPLY (SELECT TOP 1 x.LoaiNhanVienId, x.IsChamCong FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(n.Id, @Hom) x) lh
                LEFT JOIN @TenLoai th ON th.Id = n.LoaiNhanVienId
                LEFT JOIN @TenLoai tn ON tn.Id = lh.LoaiNhanVienId
                OUTER APPLY (SELECT TOP 1 d.TuNgay, d.DenNgay FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = n.Id AND d.IsDeleted = 0 ORDER BY d.TuNgay DESC) dm
                OUTER APPLY (SELECT TOP 1 t.LuongCB FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = n.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.LuongCB IS NOT NULL AND t.TuNgay <= @Hom ORDER BY t.TuNgay DESC) qh
                OUTER APPLY (SELECT TOP 1 q.ChucVuId FROM dbo.HR_QUATRINH_BACLUONG q WHERE q.NhanSuId = n.Id AND ISNULL(q.IsDeleted, 0) = 0 AND q.TuNgay <= @Hom ORDER BY q.TuNgay DESC, q.NgayTao DESC) qc
                LEFT JOIN dbo.DM_CHUCVU cq ON cq.Id = qc.ChucVuId
                WHERE ISNULL(n.IsDeleted, 0) = 0
                ORDER BY CASE WHEN lt.LoaiNhanVienId IN (1, 2, 4) THEN 1 WHEN lt.LoaiNhanVienId IN (3, 8) AND (khk.CoKy = 1 OR (ISNULL(lk.CoLam, 0) = 1 AND khk.Gan = 1)) THEN 2 WHEN tvk.So > 0 OR (lt.LoaiNhanVienId = 9 AND khk.CoKy = 1) THEN 3 WHEN lt.LoaiNhanVienId IN (3, 8, 9) THEN 4 ELSE 5 END,
                         CASE WHEN ISNULL(lk.CoLam, 0) = 1 THEN 0 ELSE 1 END, ISNULL(n.ThuTu, 1000000), n.HoTen
                FOR JSON PATH), '[]'))
          FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @HD = 'LS'
    BEGIN
        SELECT (SELECT Lan = JSON_QUERY(ISNULL((
            SELECT TOP 100 l.LanId, HanhDong = MAX(l.HanhDong), NhanSuId = MAX(CAST(l.NhanSuId AS CHAR(36))), HoTen = MAX(n.HoTen), Nguoi = MAX(l.Nguoi), Ngay = CONVERT(VARCHAR(16), MAX(l.Ngay), 120),
                   LyDo = MAX(l.LyDo), DaPhucHoi = CAST(MAX(CAST(l.DaPhucHoi AS INT)) AS BIT),
                   ChiTiet = STRING_AGG(CAST(CONCAT(l.Bang, N'.', l.Truong, N' ', ISNULL(l.GiaTriCu, N'∅'), N' → ', ISNULL(l.GiaTriMoi, N'∅')) AS NVARCHAR(MAX)), N' · ')
            FROM dbo.HR_NHANSU_LUONG_LS l LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = l.NhanSuId
            WHERE @Ns IS NULL OR l.NhanSuId = @Ns GROUP BY l.LanId ORDER BY MAX(l.Ngay) DESC FOR JSON PATH), '[]')) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @HD = 'PHUCHOI'
    BEGIN
        DECLARE @PH UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.LanId') AS UNIQUEIDENTIFIER);
        IF NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_LUONG_LS WHERE LanId = @PH AND DaPhucHoi = 0) THROW 51802, N'Không có lần này (hoặc đã phục hồi).', 1;
        IF EXISTS (SELECT 1 FROM dbo.HR_NHANSU_LUONG_LS x WHERE x.DaPhucHoi = 0 AND x.LanId <> @PH
                     AND x.NhanSuId = (SELECT TOP 1 NhanSuId FROM dbo.HR_NHANSU_LUONG_LS WHERE LanId = @PH)
                     AND x.Ngay > (SELECT MAX(Ngay) FROM dbo.HR_NHANSU_LUONG_LS WHERE LanId = @PH))
            THROW 51814, N'Còn lần cập nhật mới hơn của nhân sự này — phục hồi lần mới nhất trước.', 1;
        DECLARE @L TABLE (Bang VARCHAR(40), RefKey NVARCHAR(50), ThaoTac VARCHAR(10), Truong VARCHAR(40), Cu NVARCHAR(200));
        INSERT @L SELECT Bang, RefKey, ThaoTac, Truong, GiaTriCu FROM dbo.HR_NHANSU_LUONG_LS WHERE LanId = @PH;
        BEGIN TRAN;
        UPDATE d SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @Nguoi FROM dbo.HR_NHANSU_DIENBIEN_LOAI d JOIN @L l ON l.Bang = 'DIENBIEN' AND l.ThaoTac = 'THEM' AND l.RefKey = CAST(d.Id AS NVARCHAR(50));
        UPDATE d SET LoaiNhanVienId = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'DIENBIEN' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)) AND l.Truong = 'LoaiNhanVienId')
                                           THEN (SELECT TRY_CAST(l.Cu AS INT) FROM @L l WHERE l.Bang = 'DIENBIEN' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)) AND l.Truong = 'LoaiNhanVienId') ELSE d.LoaiNhanVienId END,
                     IsChamCong = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'DIENBIEN' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)) AND l.Truong = 'IsChamCong')
                                       THEN (SELECT TRY_CAST(l.Cu AS BIT) FROM @L l WHERE l.Bang = 'DIENBIEN' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)) AND l.Truong = 'IsChamCong') ELSE d.IsChamCong END,
                     NgaySua = GETDATE(), NguoiSua = @Nguoi
        FROM dbo.HR_NHANSU_DIENBIEN_LOAI d WHERE EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'DIENBIEN' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)));
        UPDATE d SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @Nguoi FROM dbo.HR_NHANSU_DOTLAMVIEC d JOIN @L l ON l.Bang = 'DOT' AND l.ThaoTac = 'THEM' AND l.RefKey = CAST(d.Id AS NVARCHAR(50));
        UPDATE d SET DenNgay = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'DOT' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)) AND l.Truong = 'DenNgay')
                                    THEN (SELECT TRY_CAST(l.Cu AS DATE) FROM @L l WHERE l.Bang = 'DOT' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)) AND l.Truong = 'DenNgay') ELSE d.DenNgay END,
                     LyDoNghi = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'DOT' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)) AND l.Truong = 'LyDoNghi')
                                     THEN (SELECT l.Cu FROM @L l WHERE l.Bang = 'DOT' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)) AND l.Truong = 'LyDoNghi') ELSE d.LyDoNghi END,
                     LoaiNhanVienId = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'DOT' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)) AND l.Truong = 'LoaiNhanVienId')
                                           THEN (SELECT TRY_CAST(l.Cu AS INT) FROM @L l WHERE l.Bang = 'DOT' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)) AND l.Truong = 'LoaiNhanVienId') ELSE d.LoaiNhanVienId END,
                     NgaySua = GETDATE(), NguoiSua = @Nguoi
        FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'DOT' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)));
        UPDATE b SET IsDeleted = CASE WHEN l.ThaoTac = 'THEM' THEN 1 ELSE TRY_CAST(l.Cu AS BIT) END, NgaySua = GETDATE(), NguoiSua = LEFT(ISNULL(@Nguoi, N'ns-luong'), 100)
        FROM dbo.HR_BANGLUONG_THANG b JOIN @L l ON l.Bang = 'BL' AND l.RefKey = CAST(b.Id AS NVARCHAR(50)) WHERE dbo.fn_HR_LUONG_KhoaChiTra(b.Nam, b.Thang) = 0;
        UPDATE b SET LuongHopDong = j.LuongHopDong, LuongTinhLuong = j.LuongTinhLuong, LuongTheoNgayCong = j.LuongTheoNgayCong, SoNgayCongThucTe = j.SoNgayCongThucTe, SoNgayCongChuan = j.SoNgayCongChuan,
                     PhuCapAnTrua = j.PhuCapAnTrua, PhuCapKhac = j.PhuCapKhac, BhxhNlD = j.BhxhNlD, BhytNlD = j.BhytNlD, BhtnNlD = j.BhtnNlD, TongBaoHiemNlD = j.TongBaoHiemNlD,
                     TongThuNhap = j.TongThuNhap, ThuNhapChiuThue = j.ThuNhapChiuThue, ThucLinh = j.ThucLinh, TamUng = j.TamUng, KhauTruKhac = j.KhauTruKhac
        FROM dbo.HR_BANGLUONG_THANG b JOIN dbo.HR_NHANSU_LUONG_LS l ON l.LanId = @PH AND l.Bang = 'BL' AND l.RefKey = CAST(b.Id AS NVARCHAR(50)) AND l.SnapJson IS NOT NULL
        CROSS APPLY OPENJSON(l.SnapJson) WITH (LuongHopDong DECIMAL(18,2), LuongTinhLuong DECIMAL(18,2), LuongTheoNgayCong DECIMAL(18,2), SoNgayCongThucTe DECIMAL(18,2), SoNgayCongChuan DECIMAL(18,2),
             PhuCapAnTrua DECIMAL(18,2), PhuCapKhac DECIMAL(18,2), BhxhNlD DECIMAL(18,2), BhytNlD DECIMAL(18,2), BhtnNlD DECIMAL(18,2), TongBaoHiemNlD DECIMAL(18,2), TongThuNhap DECIMAL(18,2),
             ThuNhapChiuThue DECIMAL(18,2), ThucLinh DECIMAL(18,2), TamUng DECIMAL(18,2), KhauTruKhac DECIMAL(18,2)) j
        WHERE dbo.fn_HR_LUONG_KhoaChiTra(b.Nam, b.Thang) = 0;
        UPDATE k SET IsDeleted = CASE WHEN l.ThaoTac = 'THEM' THEN 1 ELSE TRY_CAST(l.Cu AS BIT) END, NgaySua = GETDATE(), NguoiSua = @Nguoi
        FROM dbo.HR_LUONGKHOAN_THANG k JOIN @L l ON l.Bang = 'LK' AND l.RefKey = CAST(k.Id AS NVARCHAR(50)) WHERE dbo.fn_HR_LUONG_KhoaChiTra(k.Nam, k.Thang) = 0;
        UPDATE n SET LoaiNhanVienId = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'LoaiNhanVienId') THEN (SELECT TRY_CAST(l.Cu AS INT) FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'LoaiNhanVienId') ELSE n.LoaiNhanVienId END,
                     IsChamCong = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'IsChamCong') THEN (SELECT TRY_CAST(l.Cu AS BIT) FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'IsChamCong') ELSE n.IsChamCong END,
                     NgayKetThucHopDong = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'NgayKetThucHopDong') THEN (SELECT TRY_CAST(l.Cu AS DATE) FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'NgayKetThucHopDong') ELSE n.NgayKetThucHopDong END,
                     IsActived = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'IsActived') THEN (SELECT TRY_CAST(l.Cu AS BIT) FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'IsActived') ELSE n.IsActived END,
                     MucLuong = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'MucLuong') THEN (SELECT TRY_CAST(l.Cu AS FLOAT) FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'MucLuong') ELSE n.MucLuong END,
                     ChucVuId = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'ChucVuId') THEN (SELECT TRY_CAST(l.Cu AS UNIQUEIDENTIFIER) FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'ChucVuId') ELSE n.ChucVuId END,
                     IsDeleted = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'THEM') THEN 1 ELSE n.IsDeleted END
        FROM dbo.THONGTINNHANSU n WHERE n.Id = (SELECT TOP 1 NhanSuId FROM dbo.HR_NHANSU_LUONG_LS WHERE LanId = @PH);
        UPDATE dbo.HR_NHANSU_LUONG_LS SET DaPhucHoi = 1, NguoiPhucHoi = @Nguoi, NgayPhucHoi = GETDATE() WHERE LanId = @PH;
        COMMIT;
        SELECT (SELECT PhucHoi = @PH FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    -- [02/12] HOSOQT: hồ sơ (mức lương, chức vụ) theo Quá trình thâm niên hiện hành — đồng nhất dữ liệu nhân sự
    IF @HD = 'HOSOQT'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @Ns AND ISNULL(IsDeleted, 0) = 0) THROW 51807, N'Không tìm thấy nhân sự.', 1;
        DECLARE @QtMuc DECIMAL(18,2) = (SELECT TOP 1 t.LuongCB FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = @Ns AND ISNULL(t.IsDeleted, 0) = 0 AND t.LuongCB > 0 AND t.TuNgay <= @Hom ORDER BY t.TuNgay DESC),
                @QtCv UNIQUEIDENTIFIER = (SELECT TOP 1 q.ChucVuId FROM dbo.HR_QUATRINH_BACLUONG q WHERE q.NhanSuId = @Ns AND ISNULL(q.IsDeleted, 0) = 0 AND q.TuNgay <= @Hom ORDER BY q.TuNgay DESC, q.NgayTao DESC);
        DECLARE @LQ TABLE (Truong VARCHAR(40), Cu NVARCHAR(200), Moi NVARCHAR(200));
        INSERT @LQ SELECT x.T, x.Cu, x.Moi FROM dbo.THONGTINNHANSU n
        CROSS APPLY (VALUES ('MucLuong', CAST(CAST(n.MucLuong AS DECIMAL(18,2)) AS NVARCHAR(40)), CAST(@QtMuc AS NVARCHAR(40))), ('ChucVuId', CAST(n.ChucVuId AS NVARCHAR(40)), CAST(@QtCv AS NVARCHAR(40)))) x (T, Cu, Moi)
        WHERE n.Id = @Ns AND x.Moi IS NOT NULL AND ISNULL(x.Cu, N'') <> x.Moi AND NOT (x.T = 'MucLuong' AND EXISTS (SELECT 1 FROM dbo.HR_LUONG_LINHHOAT lh WHERE lh.NhanSuId = @Ns));
        IF NOT EXISTS (SELECT 1 FROM @LQ) THROW 51813, N'Không có thay đổi.', 1;
        BEGIN TRAN;
        INSERT dbo.HR_NHANSU_LUONG_LS (LanId, HanhDong, NhanSuId, Bang, RefKey, ThaoTac, Truong, GiaTriCu, GiaTriMoi, LyDo, Nguoi)
        SELECT @Lan, 'HOSOQT', @Ns, 'TTNS', CAST(@Ns AS NVARCHAR(50)), 'SUA', Truong, Cu, Moi, ISNULL(@LyDo, N'Đồng bộ hồ sơ theo Quá trình thâm niên'), @Nguoi FROM @LQ;
        UPDATE dbo.THONGTINNHANSU SET MucLuong = CASE WHEN EXISTS (SELECT 1 FROM @LQ WHERE Truong = 'MucLuong') THEN @QtMuc ELSE MucLuong END,
                                      ChucVuId = CASE WHEN EXISTS (SELECT 1 FROM @LQ WHERE Truong = 'ChucVuId') THEN @QtCv ELSE ChucVuId END WHERE Id = @Ns;
        COMMIT;
        SELECT (SELECT LanId = @Lan, NhanSuId = @Ns, SoThayDoi = (SELECT COUNT(*) FROM @LQ) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @HD NOT IN ('NHOM', 'NGHI', 'LAMLAI', 'THEM') THROW 51803, N'Thao tác không hợp lệ.', 1;
    IF @HD = 'THEM'
    BEGIN
        DECLARE @Ten NVARCHAR(300) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.HoTen'))), N''), @Ma NVARCHAR(100) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.MaNhanSu'))), N''),
                @Cv UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.ChucVuId') AS UNIQUEIDENTIFIER), @DvId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.DonViId') AS UNIQUEIDENTIFIER);
        IF @Ten IS NULL OR @Tu IS NULL OR @Loai IS NULL THROW 51804, N'Nhập họ tên, ngày vào và nhóm lương.', 1;
        IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND LTRIM(RTRIM(HoTen)) COLLATE Latin1_General_CI_AI = @Ten COLLATE Latin1_General_CI_AI) THROW 51805, N'Đã có nhân sự trùng họ tên.', 1;
        IF @Ma IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND MaNhanSu = @Ma) THROW 51806, N'Mã nhân sự đã dùng.', 1;
        SET @Ns = NEWID();
    END
    ELSE IF NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @Ns AND ISNULL(IsDeleted, 0) = 0) THROW 51807, N'Không tìm thấy nhân sự.', 1;
    IF @HD IN ('NHOM', 'LAMLAI') AND @Tu IS NULL THROW 51808, N'Nhập «từ ngày».', 1;
    IF @HD = 'NHOM' AND @Loai IS NULL THROW 51809, N'Chọn nhóm lương / loại.', 1;
    IF @HD = 'NGHI' AND @NgayNghi IS NULL THROW 51810, N'Nhập ngày nghỉ.', 1;
    -- tháng đã chi bị ảnh hưởng → cảnh báo (bảng lương đã chi giữ nguyên)
    DECLARE @Moc DATE = COALESCE(@Tu, @NgayNghi);
    SELECT @CanhBao = N'Ảnh hưởng tháng ĐÃ CHI TRẢ ' + STRING_AGG(CAST(k.Thang AS NVARCHAR(2)) + N'/' + CAST(k.Nam AS NVARCHAR(4)), N', ') + N' — bảng lương đã chi giữ nguyên số thực tế (chỉ đánh dấu).'
    FROM dbo.HR_LUONG_KY_CHITRA k WHERE k.TrangThai = 1 AND EOMONTH(DATEFROMPARTS(k.Nam, k.Thang, 1)) >= @Moc;

    DECLARE @LS TABLE (Bang VARCHAR(40), RefKey NVARCHAR(50), ThaoTac VARCHAR(10), Truong VARCHAR(40), Cu NVARCHAR(200), Moi NVARCHAR(200));
    DECLARE @SN TABLE (RefKey NVARCHAR(50) PRIMARY KEY, Snap NVARCHAR(MAX));
    DECLARE @DbId INT, @DbLoaiCu INT, @DbCcCu BIT, @DotId UNIQUEIDENTIFIER, @DotTu DATE, @DotDen DATE, @DotLyDo NVARCHAR(500), @DotLoai INT;
    BEGIN TRAN;
    IF @HD = 'THEM'
    BEGIN
        INSERT dbo.THONGTINNHANSU (Id, HoTen, MaNhanSu, ChucVuId, DonViId, NgayVaoCty, LoaiNhanVienId, IsChamCong, NgayTao, NguoiTao, IsActived, IsDeleted)
        VALUES (@Ns, @Ten, CASE WHEN ((@Ma LIKE 'NS01[_]_%' OR @Ma LIKE 'NS02[_]CTV[_]_%' OR @Ma LIKE 'NS04[_]_%') AND @Ma COLLATE Latin1_General_BIN2 NOT LIKE '%[^A-Za-z0-9_]%') THEN @Ma ELSE dbo.fn_HR_MaNhanSu_Moi(@Ten, @Loai, @Cv) END /* 11/12/2026 quy cách */, @Cv, @DvId, @Tu, @Loai, ISNULL(@ChamCong, 1), GETDATE(), ISNULL(@Nguoi, N'ns-luong'), 1, 0);
        INSERT @LS VALUES ('TTNS', CAST(@Ns AS NVARCHAR(50)), 'THEM', 'HoTen', NULL, @Ten);
        DECLARE @DotMoi UNIQUEIDENTIFIER = NEWID();
        INSERT dbo.HR_NHANSU_DOTLAMVIEC (Id, NhanSuId, TuNgay, LoaiNhanVienId, GhiChu, Nguon, IsDeleted, NgayTao, NguoiTao, DonViId)
        VALUES (@DotMoi, @Ns, @Tu, @Loai, @LyDo, N'ns-luong', 0, GETDATE(), @Nguoi, @DvId);
        INSERT @LS VALUES ('DOT', CAST(@DotMoi AS NVARCHAR(50)), 'THEM', 'TuNgay', NULL, CONVERT(VARCHAR(10), @Tu, 23));
        SET @HD = 'NHOM';   -- tiếp: diễn biến loại
    END
    IF @HD = 'NHOM' OR (@HD = 'LAMLAI' AND @Loai IS NOT NULL)
    BEGIN
        SELECT @DbId = Id, @DbLoaiCu = LoaiNhanVienId, @DbCcCu = IsChamCong FROM dbo.HR_NHANSU_DIENBIEN_LOAI WHERE NhanSuId = @Ns AND IsDeleted = 0 AND TuNgay = @Tu;
        IF @DbId IS NOT NULL
        BEGIN
            INSERT @LS SELECT 'DIENBIEN', CAST(@DbId AS NVARCHAR(50)), 'SUA', x.T, x.Cu, x.Moi FROM (VALUES ('LoaiNhanVienId', CAST(@DbLoaiCu AS NVARCHAR(10)), CAST(@Loai AS NVARCHAR(10))),
                                                                                                    ('IsChamCong', CAST(@DbCcCu AS NVARCHAR(10)), CAST(COALESCE(@ChamCong, @DbCcCu, 1) AS NVARCHAR(10)))) x (T, Cu, Moi) WHERE ISNULL(x.Cu, N'') <> ISNULL(x.Moi, N'');
            UPDATE dbo.HR_NHANSU_DIENBIEN_LOAI SET LoaiNhanVienId = @Loai, IsChamCong = COALESCE(@ChamCong, IsChamCong, 1), GhiChu = COALESCE(@LyDo, GhiChu), NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @DbId;
        END
        ELSE
        BEGIN
            INSERT dbo.HR_NHANSU_DIENBIEN_LOAI (NhanSuId, TuNgay, LoaiNhanVienId, IsChamCong, GhiChu, Nguon, NgayTao, NguoiTao, IsDeleted)
            VALUES (@Ns, @Tu, @Loai, COALESCE(@ChamCong, (SELECT TOP 1 x.IsChamCong FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(@Ns, @Tu) x), 1), @LyDo, N'ns-luong', GETDATE(), @Nguoi, 0);
            INSERT @LS VALUES ('DIENBIEN', CAST(SCOPE_IDENTITY() AS NVARCHAR(50)), 'THEM', 'LoaiNhanVienId', NULL, CAST(@Loai AS NVARCHAR(10)));
        END
        -- đợt làm việc đang mở chứa «từ ngày»: loại theo
        SELECT TOP 1 @DotId = Id, @DotLoai = LoaiNhanVienId FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE NhanSuId = @Ns AND IsDeleted = 0 AND TuNgay <= @Tu AND (DenNgay IS NULL OR DenNgay >= @Tu) ORDER BY TuNgay DESC;
        IF @DotId IS NOT NULL AND ISNULL(@DotLoai, -1) <> @Loai
        BEGIN
            INSERT @LS VALUES ('DOT', CAST(@DotId AS NVARCHAR(50)), 'SUA', 'LoaiNhanVienId', CAST(@DotLoai AS NVARCHAR(10)), CAST(@Loai AS NVARCHAR(10)));
            UPDATE dbo.HR_NHANSU_DOTLAMVIEC SET LoaiNhanVienId = @Loai, NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @DotId;
        END
        -- hồ sơ: hiện hành (không có diễn biến muộn hơn, từ ngày đã tới)
        IF @Tu <= @Hom AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DIENBIEN_LOAI WHERE NhanSuId = @Ns AND IsDeleted = 0 AND TuNgay > @Tu)
        BEGIN
            INSERT @LS SELECT 'TTNS', CAST(@Ns AS NVARCHAR(50)), 'SUA', x.T, x.Cu, x.Moi FROM dbo.THONGTINNHANSU n
            CROSS APPLY (VALUES ('LoaiNhanVienId', CAST(n.LoaiNhanVienId AS NVARCHAR(10)), CAST(@Loai AS NVARCHAR(10))),
                                ('IsChamCong', CAST(n.IsChamCong AS NVARCHAR(10)), CAST(COALESCE(@ChamCong, n.IsChamCong) AS NVARCHAR(10)))) x (T, Cu, Moi)
            WHERE n.Id = @Ns AND ISNULL(x.Cu, N'') <> ISNULL(x.Moi, N'') AND NOT EXISTS (SELECT 1 FROM @LS z WHERE z.Bang = 'TTNS' AND z.ThaoTac = 'THEM');
            UPDATE dbo.THONGTINNHANSU SET LoaiNhanVienId = @Loai, IsChamCong = COALESCE(@ChamCong, IsChamCong) WHERE Id = @Ns;
        END
        -- [02/12] TỰ CẬP NHẬT BẢNG TÍNH LƯƠNG các tháng từ tháng áp dụng (tháng CHƯA chi trả, đã có số liệu lương) theo nhóm mới:
        --   CTV / thời vụ → ẩn dòng bảng lương (chưa duyệt), tạo dòng lương khoán (mức Quá trình thâm niên / khoán gần nhất / lương CB) · chính thức → ẩn dòng khoán,
        --   khôi phục / tính dòng bảng lương (sp_HR_TinhLuongNhanSu) · ngoài bảng lương → ẩn cả hai. Tháng đã chi: giữ nguyên (cảnh báo). Lưu vết từng dòng → phục hồi.
        DECLARE @mKy DATE = DATEFROMPARTS(YEAR(@Tu), MONTH(@Tu), 1),
                @mCuoi DATE = (SELECT MAX(d) FROM (VALUES ((SELECT MAX(DATEFROMPARTS(Nam, Thang, 1)) FROM dbo.HR_BANGLUONG_THANG WHERE ISNULL(IsDeleted, 0) = 0)),
                                                         ((SELECT MAX(DATEFROMPARTS(Nam, Thang, 1)) FROM dbo.HR_LUONGKHOAN_THANG WHERE ISNULL(IsDeleted, 0) = 0))) v (d));
        DECLARE @NhomMoi NVARCHAR(40) = dbo.fn_HR_NhomLuong(@Loai), @yy INT, @mm INT, @BlId UNIQUEIDENTIFIER, @KhId UNIQUEIDENTIFIER, @MucK DECIMAL(18,2), @DaDoiThang NVARCHAR(400) = N'';
        -- [05/12 phase28] chỉ tự cập nhật bảng tính lương tới tháng hiện tại (tháng chưa tới không lưu lương)
        WHILE @KhongTinhLai = 0 AND @mKy <= ISNULL(@mCuoi, '1900-01-01') AND dbo.fn_HR_LUONG_ThangTuongLai(YEAR(@mKy), MONTH(@mKy)) = 0
        BEGIN
            SELECT @yy = YEAR(@mKy), @mm = MONTH(@mKy);
            IF dbo.fn_HR_LUONG_KhoaChiTra(@yy, @mm) = 0 AND (SELECT TOP 1 x.LoaiNhanVienId FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(@Ns, EOMONTH(@mKy)) x) = @Loai
            BEGIN
                -- bảng lương tháng
                IF @NhomMoi <> N'Lương chính thức'
                BEGIN
                    INSERT @LS SELECT 'BL', CAST(b.Id AS NVARCHAR(50)), 'SUA', 'IsDeleted', N'0', N'1' FROM dbo.HR_BANGLUONG_THANG b
                    WHERE b.NhanSuId = @Ns AND b.Nam = @yy AND b.Thang = @mm AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.TrangThaiDuyet, 0) < 2;
                    UPDATE dbo.HR_BANGLUONG_THANG SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = LEFT(ISNULL(@Nguoi, N'ns-luong'), 100)
                    WHERE NhanSuId = @Ns AND Nam = @yy AND Thang = @mm AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(TrangThaiDuyet, 0) < 2;
                END
                ELSE IF NOT EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG WHERE NhanSuId = @Ns AND Nam = @yy AND Thang = @mm AND ISNULL(IsDeleted, 0) = 0)
                BEGIN
                    SET @BlId = (SELECT TOP 1 Id FROM dbo.HR_BANGLUONG_THANG WHERE NhanSuId = @Ns AND Nam = @yy AND Thang = @mm AND IsDeleted = 1 ORDER BY NgaySua DESC);
                    IF @BlId IS NOT NULL
                    BEGIN
                        INSERT @SN SELECT CAST(b.Id AS NVARCHAR(50)), (SELECT b.LuongHopDong, b.LuongTinhLuong, b.LuongTheoNgayCong, b.SoNgayCongThucTe, b.SoNgayCongChuan, b.PhuCapAnTrua, b.PhuCapKhac, b.BhxhNlD, b.BhytNlD, b.BhtnNlD,
                                                                              b.TongBaoHiemNlD, b.TongThuNhap, b.ThuNhapChiuThue, b.ThucLinh, b.TamUng, b.KhauTruKhac FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
                        FROM dbo.HR_BANGLUONG_THANG b WHERE b.Id = @BlId AND NOT EXISTS (SELECT 1 FROM @SN z WHERE z.RefKey = CAST(@BlId AS NVARCHAR(50)));
                        INSERT @LS VALUES ('BL', CAST(@BlId AS NVARCHAR(50)), 'SUA', 'IsDeleted', N'1', N'0');
                        UPDATE dbo.HR_BANGLUONG_THANG SET IsDeleted = 0, NgaySua = GETDATE(), NguoiSua = LEFT(ISNULL(@Nguoi, N'ns-luong'), 100) WHERE Id = @BlId;
                    END
                    IF (SELECT LoaiNhanVienId FROM dbo.THONGTINNHANSU WHERE Id = @Ns) IN (1, 2, 4) EXEC dbo.sp_HR_TinhLuongNhanSu @Ns, @yy, @mm, @Nguoi, 0;
                    ELSE SET @CanhBao = ISNULL(@CanhBao + N' ', N'') + N'Tháng ' + CAST(@mm AS NVARCHAR(2)) + N'/' + CAST(@yy AS NVARCHAR(4)) + N': hồ sơ chưa là chính thức (ngày áp dụng chưa tới) — bảng lương dự kiến tự theo, lưu bảng lương tháng khi tới kỳ.';
                    IF @BlId IS NULL
                        INSERT @LS SELECT 'BL', CAST(b.Id AS NVARCHAR(50)), 'THEM', 'BangLuong', NULL, CONCAT(@mm, N'/', @yy) FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = @Ns AND b.Nam = @yy AND b.Thang = @mm AND ISNULL(b.IsDeleted, 0) = 0;
                END
                -- lương khoán tháng
                IF @NhomMoi IN (N'Lương CTV', N'Thời vụ')
                BEGIN
                    IF NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG WHERE NhanSuId = @Ns AND Nam = @yy AND Thang = @mm AND ISNULL(IsDeleted, 0) = 0)
                    BEGIN
                        SET @MucK = COALESCE((SELECT TOP 1 t.LuongCB FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = @Ns AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.LuongCB, 0) > 0 AND t.TuNgay <= EOMONTH(@mKy) ORDER BY t.TuNgay DESC),
                                             (SELECT TOP 1 k.MucTienCongKhoan FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.NhanSuId = @Ns AND ISNULL(k.IsDeleted, 0) = 0 AND ISNULL(k.MucTienCongKhoan, 0) > 0 ORDER BY k.Nam DESC, k.Thang DESC),
                                             (SELECT TOP 1 b.LuongTinhLuong FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = @Ns AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.LuongTinhLuong, 0) > 0 ORDER BY b.Nam DESC, b.Thang DESC), 0);
                        SET @KhId = NEWID();
                        INSERT dbo.HR_LUONGKHOAN_THANG (Id, NhanSuId, Nam, Thang, MucTienCongKhoan, ThanhTien, NgayNghiTangThem, TongThucLanh, GhiChu, IsDeleted, IsActived, NgayTao, NguoiTao, LoaiNhanVienId, IsDaTinhLuong, IsKhoaDuLieu, IsDieuChinhTay, IsXacNhanTinhLuong)
                        VALUES (@KhId, @Ns, @yy, @mm, @MucK, @MucK, 0, @MucK, LEFT(N'Tự phát sinh khi đổi nhóm lương từ ' + CONVERT(VARCHAR(10), @Tu, 103) + ISNULL(N': ' + @LyDo, N''), 500), 0, 1, GETDATE(), @Nguoi, @Loai, 0, 0, 0, 0);
                        INSERT @LS VALUES ('LK', CAST(@KhId AS NVARCHAR(50)), 'THEM', 'MucTienCongKhoan', NULL, CAST(@MucK AS NVARCHAR(40)));
                    END
                END
                ELSE
                BEGIN
                    INSERT @LS SELECT 'LK', CAST(k.Id AS NVARCHAR(50)), 'SUA', 'IsDeleted', N'0', N'1' FROM dbo.HR_LUONGKHOAN_THANG k
                    WHERE k.NhanSuId = @Ns AND k.Nam = @yy AND k.Thang = @mm AND ISNULL(k.IsDeleted, 0) = 0 AND ISNULL(k.IsKhoaDuLieu, 0) = 0;
                    UPDATE dbo.HR_LUONGKHOAN_THANG SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @Nguoi
                    WHERE NhanSuId = @Ns AND Nam = @yy AND Thang = @mm AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsKhoaDuLieu, 0) = 0;
                END
                SET @DaDoiThang += CONCAT(CASE WHEN @DaDoiThang = N'' THEN N'' ELSE N', ' END, @mm, N'/', @yy);
            END
            SET @mKy = DATEADD(MONTH, 1, @mKy);
        END
        IF @DaDoiThang <> N'' SET @CanhBao = ISNULL(@CanhBao + N' ', N'') + N'Đã tự cập nhật bảng tính lương tháng ' + @DaDoiThang + N' theo nhóm «' + @NhomMoi + N'» (phục hồi được).';
    END
    IF @HD = 'NGHI'
    BEGIN
        SELECT TOP 1 @DotId = Id, @DotTu = TuNgay, @DotDen = DenNgay, @DotLyDo = LyDoNghi FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE NhanSuId = @Ns AND IsDeleted = 0 AND TuNgay <= @NgayNghi ORDER BY TuNgay DESC;
        IF @DotId IS NULL
        BEGIN
            SET @DotId = NEWID();
            INSERT dbo.HR_NHANSU_DOTLAMVIEC (Id, NhanSuId, TuNgay, DenNgay, LoaiNhanVienId, LyDoNghi, Nguon, IsDeleted, NgayTao, NguoiTao, DonViId)
            SELECT @DotId, n.Id, ISNULL(n.NgayVaoCty, DATEFROMPARTS(YEAR(@NgayNghi), 1, 1)), @NgayNghi, n.LoaiNhanVienId, @LyDo, N'ns-luong', 0, GETDATE(), @Nguoi, n.DonViId FROM dbo.THONGTINNHANSU n WHERE n.Id = @Ns;
            INSERT @LS VALUES ('DOT', CAST(@DotId AS NVARCHAR(50)), 'THEM', 'DenNgay', NULL, CONVERT(VARCHAR(10), @NgayNghi, 23));
        END
        ELSE
        BEGIN
            IF @DotDen IS NOT NULL AND @DotDen < @NgayNghi AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE NhanSuId = @Ns AND IsDeleted = 0 AND TuNgay > @DotDen AND TuNgay <= @NgayNghi)
                THROW 51811, N'Nhân sự đã nghỉ trước ngày này — dùng «Làm lại» nếu có đợt làm việc mới.', 1;
            INSERT @LS SELECT 'DOT', CAST(@DotId AS NVARCHAR(50)), 'SUA', x.T, x.Cu, x.Moi
            FROM (VALUES ('DenNgay', CONVERT(VARCHAR(10), @DotDen, 23), CONVERT(VARCHAR(10), @NgayNghi, 23)), ('LyDoNghi', @DotLyDo, COALESCE(@LyDo, @DotLyDo))) x (T, Cu, Moi) WHERE ISNULL(x.Cu, N'') <> ISNULL(x.Moi, N'');
            UPDATE dbo.HR_NHANSU_DOTLAMVIEC SET DenNgay = @NgayNghi, LyDoNghi = COALESCE(@LyDo, LyDoNghi), NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @DotId;
        END
        INSERT @LS SELECT 'TTNS', CAST(@Ns AS NVARCHAR(50)), 'SUA', x.T, x.Cu, x.Moi FROM dbo.THONGTINNHANSU n
        CROSS APPLY (VALUES ('NgayKetThucHopDong', CONVERT(VARCHAR(10), n.NgayKetThucHopDong, 23), CONVERT(VARCHAR(10), @NgayNghi, 23)),
                            ('IsActived', CAST(n.IsActived AS NVARCHAR(5)), CASE WHEN @NgayNghi < @Hom THEN N'0' ELSE CAST(n.IsActived AS NVARCHAR(5)) END)) x (T, Cu, Moi)
        WHERE n.Id = @Ns AND ISNULL(x.Cu, N'') <> ISNULL(x.Moi, N'');
        UPDATE dbo.THONGTINNHANSU SET NgayKetThucHopDong = @NgayNghi, IsActived = CASE WHEN @NgayNghi < @Hom THEN 0 ELSE IsActived END WHERE Id = @Ns;
    END
    IF @HD = 'LAMLAI'
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE NhanSuId = @Ns AND IsDeleted = 0 AND (DenNgay IS NULL OR DenNgay >= @Tu))
            THROW 51812, N'Còn đợt làm việc chưa khép tới ngày này — khép (Nghỉ việc) trước khi mở đợt mới.', 1;
        SET @DotId = NEWID();
        INSERT dbo.HR_NHANSU_DOTLAMVIEC (Id, NhanSuId, TuNgay, LoaiNhanVienId, GhiChu, Nguon, IsDeleted, NgayTao, NguoiTao, DonViId)
        SELECT @DotId, n.Id, @Tu, COALESCE(@Loai, n.LoaiNhanVienId), @LyDo, N'ns-luong', 0, GETDATE(), @Nguoi, n.DonViId FROM dbo.THONGTINNHANSU n WHERE n.Id = @Ns;
        INSERT @LS VALUES ('DOT', CAST(@DotId AS NVARCHAR(50)), 'THEM', 'TuNgay', NULL, CONVERT(VARCHAR(10), @Tu, 23));
        INSERT @LS SELECT 'TTNS', CAST(@Ns AS NVARCHAR(50)), 'SUA', x.T, x.Cu, x.Moi FROM dbo.THONGTINNHANSU n
        CROSS APPLY (VALUES ('NgayKetThucHopDong', CONVERT(VARCHAR(10), n.NgayKetThucHopDong, 23), CAST(NULL AS NVARCHAR(10))),
                            ('IsActived', CAST(n.IsActived AS NVARCHAR(5)), N'1')) x (T, Cu, Moi)
        WHERE n.Id = @Ns AND ISNULL(x.Cu, N'') <> ISNULL(x.Moi, N'');
        UPDATE dbo.THONGTINNHANSU SET NgayKetThucHopDong = NULL, IsActived = 1 WHERE Id = @Ns;
    END
    DECLARE @HDGhi VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), ''));
    INSERT dbo.HR_NHANSU_LUONG_LS (LanId, HanhDong, NhanSuId, Bang, RefKey, ThaoTac, Truong, GiaTriCu, GiaTriMoi, LyDo, Nguoi, SnapJson)
    SELECT @Lan, @HDGhi, @Ns, l.Bang, l.RefKey, l.ThaoTac, l.Truong, l.Cu, l.Moi, @LyDo, @Nguoi, CASE WHEN l.Bang = 'BL' THEN z.Snap END FROM @LS l LEFT JOIN @SN z ON z.RefKey = l.RefKey;
    IF NOT EXISTS (SELECT 1 FROM @LS) BEGIN ROLLBACK; THROW 51813, N'Không có thay đổi.', 1; END
    COMMIT;
    SELECT (SELECT LanId = @Lan, NhanSuId = @Ns, SoThayDoi = (SELECT COUNT(*) FROM @LS), CanhBao = @CanhBao FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

-- sp_HR_LuongKhoan_Save
CREATE OR ALTER PROCEDURE dbo.sp_HR_LuongKhoan_Save
(
    @Id UNIQUEIDENTIFIER = NULL,
    @NhanSuId UNIQUEIDENTIFIER,
    @Nam INT,
    @Thang INT,
    @LoaiNhanVienId INT,

    @MucTienCongKhoan DECIMAL(18, 2) = 0,
    @SoNgayCong DECIMAL(18, 2) = 0,
    @NgayNghiTangThem DECIMAL(18, 2) = 0,
    @GhiChu NVARCHAR(1000) = NULL,

    @NguoiThucHien NVARCHAR(100) = NULL
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @NhanSuId IS NULL
    BEGIN
        SELECT CAST(1 AS BIT) AS Error, N'Không xác định được nhân sự.' AS Message;
        RETURN;
    END

    IF ISNULL(@Nam, 0) <= 0 OR ISNULL(@Thang, 0) NOT BETWEEN 1 AND 12
    BEGIN
        SELECT CAST(1 AS BIT) AS Error, N'Tháng/năm không hợp lệ.' AS Message;
        RETURN;
    END

    IF @LoaiNhanVienId NOT IN (1, 2, 3, 7, 8, 9)
    BEGIN
        SELECT CAST(1 AS BIT) AS Error, N'Loại nhân viên này không được phép cập nhật lương khoán.' AS Message;
        RETURN;
    END

    SET @MucTienCongKhoan = ISNULL(@MucTienCongKhoan, 0);
    SET @SoNgayCong = ISNULL(@SoNgayCong, 0);
    SET @NgayNghiTangThem = ISNULL(@NgayNghiTangThem, 0);

    DECLARE @CurrentId UNIQUEIDENTIFIER;

    SELECT TOP 1 @CurrentId = Id
    FROM dbo.HR_LUONGKHOAN_THANG
    WHERE NhanSuId = @NhanSuId
      AND Nam = @Nam
      AND Thang = @Thang
      AND ISNULL(IsDeleted, 0) = 0;

    IF @CurrentId IS NULL
    BEGIN
        SET @CurrentId = ISNULL(@Id, NEWID());

        INSERT INTO dbo.HR_LUONGKHOAN_THANG
        (
            Id,
            NhanSuId,
            Nam,
            Thang,
            LoaiNhanVienId,
            MucTienCongKhoan,
            SoNgayCong,
            NgayNghiTangThem,
            GhiChu,
            NgayTao,
            NguoiTao
        )
        VALUES
        (
            @CurrentId,
            @NhanSuId,
            @Nam,
            @Thang,
            @LoaiNhanVienId,

            CASE 
                WHEN @LoaiNhanVienId IN (3, 7, 8, 9) THEN @MucTienCongKhoan 
                ELSE 0 
            END,

            CASE 
                WHEN @LoaiNhanVienId = 7 THEN @SoNgayCong 
                ELSE 0 
            END,

            @NgayNghiTangThem,
            @GhiChu,
            GETDATE(),
            @NguoiThucHien
        );
    END
    ELSE
    BEGIN
        UPDATE dbo.HR_LUONGKHOAN_THANG
        SET
            LoaiNhanVienId = @LoaiNhanVienId,

            MucTienCongKhoan = CASE 
                WHEN @LoaiNhanVienId IN (3, 7, 8, 9) THEN @MucTienCongKhoan
                ELSE MucTienCongKhoan
            END,

            SoNgayCong = CASE 
                WHEN @LoaiNhanVienId = 7 THEN @SoNgayCong
                ELSE SoNgayCong
            END,

            NgayNghiTangThem = @NgayNghiTangThem,
            GhiChu = @GhiChu
        WHERE Id = @CurrentId;
    END

    SELECT 
        CAST(0 AS BIT) AS Error,
        N'Cập nhật lương khoán thành công.' AS Message,
        @CurrentId AS Id;
END
GO
SET NOEXEC OFF
GO
