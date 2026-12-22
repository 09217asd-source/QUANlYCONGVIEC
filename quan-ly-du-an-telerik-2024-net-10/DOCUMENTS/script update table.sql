/*06/10/2025*/
DROP PROCEDURE IF EXISTS [dbo].[sp_DM_QUANLYCHUNGTU_GetListPaging]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE PROC [dbo].[sp_DM_QUANLYCHUNGTU_GetListPaging]
	@iTextSearch NVARCHAR(4000) = NULL, -- Tìm kiếm từ khóa
    @iPageIndex INT = null,                -- Số trang (bắt đầu từ 0)
    @iRowsPerPage INT = null,             -- Số bản ghi mỗi trang
    @iTuNgay DATETIME = NULL,           -- Ngày bắt đầu lọc (nếu có)
	@iLoaiChungTuId int =null,
    @iDenNgay DATETIME = NULL,          -- Ngày kết thúc lọc (nếu có)
    @oTotalRow BIGINT OUTPUT            -- Tổng số dòng trả về
AS
	BEGIN
		SET NOCOUNT ON;

		-- Đảm bảo số trang hợp lệ
		IF @iPageIndex < 0
			SET @iPageIndex = 0;

		-- Tạo bảng tạm lưu trữ kết quả sau khi lọc
		SELECT
			qlct.Id as Id
		  ,[SoChungTu]
		  ,[NgayChungTu]
		  ,[TenNguoiMuaBan]
		  ,[SoTienTruocThue]
		  ,[SoTienThue]
		  ,[TongSoTienSauThue]
		  ,[ThongTinNguoiGiaoDich]
		  ,[SoTien]
		  ,[TenTaiSan]
		  ,[LyDo]
		  ,[DonViTinh]
		  ,[DonGia]
		  ,[SoLuong]
		  ,[TongSoTien]
		  ,[NgayTao]
		  ,[NguoiTao]
		  ,[NgaySua]
		  ,[NguoiSua]
		  ,[NgayXoa]
		  ,[NguoiXoa]
		  ,[isActived]
		  ,[isDeleted]
		  ,[NoiDung]
		  , lct.LoaiChungTu as LoaiChungTu

		INTO #TEMP
		FROM DM_QUANLYCHUNGTU qlct 
		left join DM_QUANLYCHUNGTU_LOAICHUNGTU lct on lct.Id=qlct.LoaiChungTuId

		WHERE ISNULL(qlct.IsDeleted, 0) = 0
			AND (ISNULL(@iTextSearch, '') = '' 
			OR qlct.TenTaiSan LIKE N'%' + @iTextSearch + '%'
			OR qlct.SoChungTu LIKE N'%' +@iTextSearch + '%'
			OR qlct.TenTaiSan LIKE N'%' +@iTextSearch + '%'
			OR qlct.NoiDung	LIKE N'%' +@iTextSearch + '%'
			
			
			)
			AND (@iTuNgay IS NULL OR qlct.NgayChungTu >= @iTuNgay)
			AND (@iDenNgay IS NULL OR qlct.NgayChungTu <= @iDenNgay)
			 AND (@iLoaiChungTuId IS NULL OR qlct.LoaiChungTuId = @iLoaiChungTuId)
		   

		-- Lấy tổng số hàng
		SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);

		-- Phân trang và trả về kết quả
		SELECT *
		FROM #TEMP
		ORDER BY NgayTao DESC
		OFFSET @iPageIndex * @iRowsPerPage ROWS
		FETCH NEXT @iRowsPerPage ROWS ONLY;

		-- Xóa bảng tạm
		DROP TABLE #TEMP;
	END
GO

/*07/10/2025*/
IF OBJECT_ID(N'dbo.DM_PHANLOAITHUCHI', N'U') IS NULL 
	CREATE TABLE DM_PHANLOAITHUCHI
	(
		Id UNIQUEIDENTIFIER DEFAULT newsequentialid() NOT NULL PRIMARY KEY,
		TenGoi nvarchar(500) NOT NULL,
		NgayTao datetime NOT NULL,
		NguoiTao nvarchar(256) NOT NULL,
		NgaySua datetime,
		NguoiSua nvarchar(256),
		NgayXoa datetime,
		NguoiXoa nvarchar(256),
		IsActived bit NOT NULL,
		IsDeleted bit NOT NULL
	)
GO

/*07/10/2025*/
IF OBJECT_ID(N'dbo.DM_TAIKHOANCHUYEN', N'U') IS NULL 
	CREATE TABLE DM_TAIKHOANCHUYEN
	(
		Id UNIQUEIDENTIFIER DEFAULT newsequentialid() NOT NULL PRIMARY KEY,
		NganHangId UNIQUEIDENTIFIER NOT NULL,
		SoTaiKhoan nvarchar(256) NOT NULL,
		ChuTaiKhoan nvarchar(256) NOT NULL,
		TenChiNhanh nvarchar(500) NOT NULL,
		NgayTao datetime NOT NULL,
		NguoiTao nvarchar(256) NOT NULL,
		NgaySua datetime,
		NguoiSua nvarchar(256),
		NgayXoa datetime,
		NguoiXoa nvarchar(256),
		IsActived bit NOT NULL,
		IsDeleted bit NOT NULL
	)
GO

/*07/10/2025*/
IF COL_LENGTH('TAICHINH_QUANLYCHI', 'SoPhieu') IS NULL
BEGIN
    ALTER TABLE TAICHINH_QUANLYCHI
    ADD SoPhieu NVARCHAR(256) NULL
END
GO

/*07/10/2025*/
IF COL_LENGTH('TAICHINH_QUANLYCHI', 'NguoiNhanTienId') IS NULL
BEGIN
    ALTER TABLE TAICHINH_QUANLYCHI
    ADD NguoiNhanTienId UNIQUEIDENTIFIER NULL
END
GO

/*07/10/2025*/
IF COL_LENGTH('TAICHINH_QUANLYCHI', 'ChungTuId') IS NULL
BEGIN
    ALTER TABLE TAICHINH_QUANLYCHI
    ADD ChungTuId UNIQUEIDENTIFIER NULL
END
GO

/*07/10/2025*/
IF COL_LENGTH('TAICHINH_QUANLYCHI', 'NgayChungTu') IS NULL
BEGIN
    ALTER TABLE TAICHINH_QUANLYCHI
    ADD NgayChungTu DATETIME NULL
END
GO

/*07/10/2025*/
IF COL_LENGTH('TAICHINH_QUANLYCHI', 'PhanLoaiThuChiId') IS NULL
BEGIN
    ALTER TABLE TAICHINH_QUANLYCHI
    ADD PhanLoaiThuChiId UNIQUEIDENTIFIER NULL
END
GO

/*07/10/2025*/
IF COL_LENGTH('TAICHINH_QUANLYCHI', 'TaiKhoanChuyenId') IS NULL
BEGIN
    ALTER TABLE TAICHINH_QUANLYCHI
    ADD TaiKhoanChuyenId UNIQUEIDENTIFIER NULL
END
GO

/*07/10/2025*/
IF COL_LENGTH('TAICHINH_QUANLYCHI', 'NguoiDuyetId') IS NULL
BEGIN
    ALTER TABLE TAICHINH_QUANLYCHI
    ADD NguoiDuyetId UNIQUEIDENTIFIER NULL
END
GO

/*07/10/2025*/
IF COL_LENGTH('TAICHINH_QUANLYCHI', 'NoiDungChi') IS NULL
BEGIN
    ALTER TABLE TAICHINH_QUANLYCHI
    ADD NoiDungChi NVARCHAR(MAX) NULL
END
GO

/*07/10/2025*/
IF COL_LENGTH('TAICHINH_QUANLYCHI', 'MoTaChiTiet') IS NULL
BEGIN
    ALTER TABLE TAICHINH_QUANLYCHI
    ADD MoTaChiTiet NVARCHAR(MAX) NULL
END
GO

/*07/10/2025*/
IF COL_LENGTH('TAICHINH_QUANLYCHI', 'SoTienBangChu') IS NULL
BEGIN
    ALTER TABLE TAICHINH_QUANLYCHI
    ADD SoTienBangChu NVARCHAR(MAX) NULL
END
GO

/*07/10/2025*/
IF COL_LENGTH('TAICHINH_QUANLYCHI', 'IsHoaDonVAT') IS NULL
BEGIN
    ALTER TABLE TAICHINH_QUANLYCHI
    ADD IsHoaDonVAT BIT DEFAULT(0)
END
GO

/*07/10/2025*/
IF COL_LENGTH('TAICHINH_QUANLYCHI', 'IsDuyet') IS NULL
BEGIN
    ALTER TABLE TAICHINH_QUANLYCHI
    ADD IsDuyet BIT DEFAULT(0)
END
GO

/*07/10/2025*/
IF COL_LENGTH('TAICHINH_QUANLYCHI', 'NguoiXacNhanId') IS NULL
BEGIN
    ALTER TABLE TAICHINH_QUANLYCHI
    ADD NguoiXacNhanId UNIQUEIDENTIFIER NULL
END
GO

/*07/10/2025*/
IF COL_LENGTH('TAICHINH_QUANLYTHU', 'PhuongThucThanhToan') IS NULL
BEGIN
    ALTER TABLE TAICHINH_QUANLYTHU
    ADD PhuongThucThanhToan INT NULL
END
GO

/*07/10/2025*/
IF COL_LENGTH('TAICHINH_QUANLYTHU', 'SoPhieu') IS NULL
BEGIN
    ALTER TABLE TAICHINH_QUANLYTHU
    ADD SoPhieu NVARCHAR(256) NULL
END
GO

/*07/10/2025*/
IF COL_LENGTH('TAICHINH_QUANLYTHU', 'NguoiNopTienId') IS NULL
BEGIN
    ALTER TABLE TAICHINH_QUANLYTHU
    ADD NguoiNopTienId UNIQUEIDENTIFIER NULL
END
GO

/*07/10/2025*/
IF COL_LENGTH('TAICHINH_QUANLYTHU', 'ChungTuId') IS NULL
BEGIN
    ALTER TABLE TAICHINH_QUANLYTHU
    ADD ChungTuId UNIQUEIDENTIFIER NULL
END
GO

/*07/10/2025*/
IF COL_LENGTH('TAICHINH_QUANLYTHU', 'NgayChungTu') IS NULL
BEGIN
    ALTER TABLE TAICHINH_QUANLYTHU
    ADD NgayChungTu DATETIME NULL
END
GO

/*07/10/2025*/
IF COL_LENGTH('TAICHINH_QUANLYTHU', 'PhanLoaiThuChiId') IS NULL
BEGIN
    ALTER TABLE TAICHINH_QUANLYTHU
    ADD PhanLoaiThuChiId UNIQUEIDENTIFIER NULL
END
GO

/*07/10/2025*/
IF COL_LENGTH('TAICHINH_QUANLYTHU', 'TaiKhoanChuyenId') IS NULL
BEGIN
    ALTER TABLE TAICHINH_QUANLYTHU
    ADD TaiKhoanChuyenId UNIQUEIDENTIFIER NULL
END
GO

/*07/10/2025*/
IF COL_LENGTH('TAICHINH_QUANLYTHU', 'NguoiDuyetId') IS NULL
BEGIN
    ALTER TABLE TAICHINH_QUANLYTHU
    ADD NguoiDuyetId UNIQUEIDENTIFIER NULL
END
GO

/*07/10/2025*/
IF COL_LENGTH('TAICHINH_QUANLYTHU', 'NoiDungThu') IS NULL
BEGIN
    ALTER TABLE TAICHINH_QUANLYTHU
    ADD NoiDungThu NVARCHAR(MAX) NULL
END
GO

/*07/10/2025*/
IF COL_LENGTH('TAICHINH_QUANLYTHU', 'MoTaChiTiet') IS NULL
BEGIN
    ALTER TABLE TAICHINH_QUANLYTHU
    ADD MoTaChiTiet NVARCHAR(MAX) NULL
END
GO

/*07/10/2025*/
IF COL_LENGTH('TAICHINH_QUANLYTHU', 'SoTienBangChu') IS NULL
BEGIN
    ALTER TABLE TAICHINH_QUANLYTHU
    ADD SoTienBangChu NVARCHAR(MAX) NULL
END
GO

/*07/10/2025*/
IF COL_LENGTH('TAICHINH_QUANLYTHU', 'IsHoaDonVAT') IS NULL
BEGIN
    ALTER TABLE TAICHINH_QUANLYTHU
    ADD IsHoaDonVAT BIT DEFAULT(0)
END
GO

/*07/10/2025*/
IF COL_LENGTH('TAICHINH_QUANLYTHU', 'IsDuyet') IS NULL
BEGIN
    ALTER TABLE TAICHINH_QUANLYTHU
    ADD IsDuyet BIT DEFAULT(0)
END
GO

/*07/10/2025*/
IF COL_LENGTH('TAICHINH_QUANLYTHU', 'NguoiXacNhanId') IS NULL
BEGIN
    ALTER TABLE TAICHINH_QUANLYTHU
    ADD NguoiXacNhanId UNIQUEIDENTIFIER NULL
END
GO

/*08/10/2025*/
DROP PROCEDURE IF EXISTS [dbo].[sp_DM_PHANLOAITHUCHI_GetListPaging]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE PROC [dbo].[sp_DM_PHANLOAITHUCHI_GetListPaging]
	@iTextSearch NVARCHAR(4000),
	@iPageIndex INT,
	@iRowsPerPage INT,
	@oTotalRow	BIGINT OUTPUT
AS
	BEGIN
		SET NOCOUNT ON;
		SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
		SELECT DL.*
			INTO #TEMP
			FROM DM_PHANLOAITHUCHI AS DL
			WHERE ISNULL(DL.IsDeleted, 0) = 0
			AND 
			(
				ISNULL(@iTextSearch, '') = '' 
				OR DL.TenGoi LIKE N'%' + @iTextSearch + '%'
			)
			
			SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP)

			SELECT *
			FROM #TEMP 
			ORDER BY NgaySua DESC, NgayTao DESC
			OFFSET @iPageIndex * @iRowsPerPage  ROWS 
			FETCH NEXT @iRowsPerPage ROWS ONLY
	END
GO

/*08/10/2025*/
DROP PROCEDURE IF EXISTS [dbo].[sp_DM_TAIKHOANCHUYEN_GetListPaging]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE PROC [dbo].[sp_DM_TAIKHOANCHUYEN_GetListPaging]
	@iTextSearch NVARCHAR(4000),
	@iPageIndex INT,
	@iRowsPerPage INT,
	@oTotalRow	BIGINT OUTPUT
AS
	BEGIN
		SET NOCOUNT ON;
		SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
		SELECT DL.*, NH.Ma AS NganHang_Ma, NH.TenGoi AS NganHang_TenGoi, NH.TenVietTat AS NganHang_TenVietTat
			INTO #TEMP
			FROM DM_TAIKHOANCHUYEN AS DL
			LEFT JOIN DM_NGANHANG AS NH ON NH.Id = DL.NganHangId
			WHERE ISNULL(DL.IsDeleted, 0) = 0
			AND 
			(
				ISNULL(@iTextSearch, '') = '' 
				OR DL.SoTaiKhoan LIKE N'%' + @iTextSearch + '%'
				OR DL.ChuTaiKhoan LIKE N'%' + @iTextSearch + '%'
				OR DL.TenChiNhanh LIKE N'%' + @iTextSearch + '%'
				OR NH.Ma LIKE N'%' + @iTextSearch + '%'
				OR NH.TenGoi LIKE N'%' + @iTextSearch + '%'
				OR NH.TenVietTat LIKE N'%' + @iTextSearch + '%'
			)
			
			SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP)

			SELECT *
			FROM #TEMP 
			ORDER BY NgaySua DESC, NgayTao DESC
			OFFSET @iPageIndex * @iRowsPerPage  ROWS 
			FETCH NEXT @iRowsPerPage ROWS ONLY
	END
GO

/*09/10/2025*/
IF OBJECT_ID(N'dbo.TAICHINH_QUANLYCHI_CHITIET', N'U') IS NULL 
	CREATE TABLE TAICHINH_QUANLYCHI_CHITIET
	(
		Id UNIQUEIDENTIFIER DEFAULT newsequentialid() NOT NULL PRIMARY KEY,
		PhieuChiId UNIQUEIDENTIFIER NOT NULL,
		ClientPhuongThucThanhToan INT NOT NULL,
		TaiKhoanNganHang VARCHAR(25) NULL,
		NganHangId UNIQUEIDENTIFIER NULL,
		SoTien DECIMAL(18, 0) NOT NULL,
		GhiChu NVARCHAR(MAX) NULL
	)
GO

/*09/10/2025*/
IF OBJECT_ID(N'dbo.TAICHINH_QUANLYCHI_LICHSU', N'U') IS NULL 
	CREATE TABLE TAICHINH_QUANLYCHI_LICHSU
	(
		Id UNIQUEIDENTIFIER DEFAULT newsequentialid() NOT NULL PRIMARY KEY,
		NgayTao datetime NOT NULL,
		IsTrangThai bit NULL,
		NguoiNhanId UNIQUEIDENTIFIER NULL,
		QuanLyChiId UNIQUEIDENTIFIER NULL,
		Action NVARCHAR(50) NOT NULL,
		NguoiThaoTacId UNIQUEIDENTIFIER NULL,
		LyDoTraVe NVARCHAR(500)
	)
GO

/*09/10/2025*/
IF OBJECT_ID(N'dbo.TAICHINH_QUANLYTHU_LICHSU', N'U') IS NULL 
	CREATE TABLE TAICHINH_QUANLYTHU_LICHSU
	(
		Id UNIQUEIDENTIFIER DEFAULT newsequentialid() NOT NULL PRIMARY KEY,
		NgayTao datetime NOT NULL,
		IsTrangThai bit NULL,
		NguoiNhanId UNIQUEIDENTIFIER NULL,
		QuanLyThuId UNIQUEIDENTIFIER NULL,
		Action NVARCHAR(50) NOT NULL,
		NguoiThaoTacId UNIQUEIDENTIFIER NULL,
		LyDoTraVe NVARCHAR(500)
	)
GO

/*09/10/2025*/
IF OBJECT_ID(N'dbo.TAICHINH_QUANLYCHI_DINHKEM', N'U') IS NULL 
	CREATE TABLE TAICHINH_QUANLYCHI_DINHKEM
	(
		Id UNIQUEIDENTIFIER DEFAULT newsequentialid() NOT NULL PRIMARY KEY,
		Loai int NULL,
		QuanLyChiId UNIQUEIDENTIFIER NOT NULL,
		TenTapTin NVARCHAR(500) NOT NULL,
		MoRong NVARCHAR(250),
		KichThuoc FLOAT NULL,
		URL NVARCHAR(MAX)
	)
GO

/*09/10/2025*/
IF OBJECT_ID(N'dbo.TAICHINH_QUANLYTHU_DINHKEM', N'U') IS NULL 
	CREATE TABLE TAICHINH_QUANLYTHU_DINHKEM
	(
		Id UNIQUEIDENTIFIER DEFAULT newsequentialid() NOT NULL PRIMARY KEY,
		Loai int NULL,
		QuanLyThuId UNIQUEIDENTIFIER NOT NULL,
		TenTapTin NVARCHAR(500) NOT NULL,
		MoRong NVARCHAR(250),
		KichThuoc FLOAT NULL,
		URL NVARCHAR(MAX)
	)
GO

/*09/10/2025*/
DROP PROCEDURE IF EXISTS [dbo].[sp_TAICHINH_QUANLYCHI_CHITIET_GetListPaging]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE PROC [dbo].[sp_TAICHINH_QUANLYCHI_CHITIET_GetListPaging]
	@iPhieuChiId UNIQUEIDENTIFIER,
	@iTextSearch NVARCHAR(4000),
	@iPageIndex INT,
	@iRowsPerPage INT,
	@oTotalRow	BIGINT OUTPUT
AS
	BEGIN
		SET NOCOUNT ON;
		SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
		SELECT TQC.*, NH.TenGoi AS [NganHang]
		INTO #TEMP
		FROM dbo.TAICHINH_QUANLYCHI_CHITIET TQC
		LEFT JOIN dbo.DM_NGANHANG NH ON NH.Id = TQC.NganHangId
		WHERE TQC.PhieuChiId = @iPhieuChiId
		
		SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP)

		SELECT *
		FROM #TEMP 
		ORDER BY (SELECT NULL)
		OFFSET @iPageIndex * @iRowsPerPage  ROWS 
		FETCH NEXT @iRowsPerPage ROWS ONLY 
	END
GO

/*09/10/2025*/
DROP PROCEDURE IF EXISTS [dbo].[sp_TAICHINH_QUANLYCHI_GetListPaging]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE PROC [dbo].[sp_TAICHINH_QUANLYCHI_GetListPaging]
	@iDuAnId UNIQUEIDENTIFIER,
	@iPhuongThucThanhToan INT,
	@iTextSearch NVARCHAR(4000),
	@iPageIndex INT,
	@iRowsPerPage INT,
	@oTotalRow	BIGINT OUTPUT
AS
	BEGIN
		SET NOCOUNT ON;
		SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
		SELECT QLC.*,
			CASE WHEN ISNULL(QLC.LyDoId, 0x0) = 0x0 THEN ''
				 ELSE LD.TenGoi
			END AS [LyDo1],
			DA.TenDuAn AS DuAn,
			CASE WHEN QLC.PhuongThucThanhToan = 1 THEN N'Chuyển khoản'
				ELSE N'Tiền mặt'
			END AS PhuongThucThanhToanText
		INTO #TEMP
		FROM TAICHINH_QUANLYCHI QLC
		join DUAN_QUANLYDUAN DA ON DA.Id = QLC.DuAnId
		left join DM_LYDO LD ON LD.Id = QLC.LyDoId 
		WHERE ISNULL(QLC.IsDeleted, 0) = 0
		AND (ISNULL(@iTextSearch, '') = '' 
			OR QLC.NguoiTao LIKE N'%' + @iTextSearch + '%' 
			OR QLC.SoPhieu LIKE N'%' + @iTextSearch + '%'
		)
		AND( ISNULL(@iDuAnId, 0x0)= 0x0 OR QLC.DuAnId = @iDuAnId )
		AND( @iPhuongThucThanhToan IS NULL OR QLC.PhuongThucThanhToan = @iPhuongThucThanhToan )
		
		SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP)

		SELECT *
		FROM #TEMP 
		ORDER BY NgaySua DESC, NgayTao DESC
		OFFSET @iPageIndex * @iRowsPerPage  ROWS 
		FETCH NEXT @iRowsPerPage ROWS ONLY 
	END
GO

/*09/10/2025*/
DROP PROCEDURE IF EXISTS [dbo].[sp_TAICHINH_QUANLYTHU_GetListPaging]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE PROC [dbo].[sp_TAICHINH_QUANLYTHU_GetListPaging]
	@iDuAnId UNIQUEIDENTIFIER,
	@iPhuongThucThanhToan INT,
	@iTextSearch NVARCHAR(4000),
	@iPageIndex INT,
	@iRowsPerPage INT,
	@oTotalRow	BIGINT OUTPUT
AS
	BEGIN
		SET NOCOUNT ON;
		SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
		SELECT TQ.*,CASE WHEN ISNULL(TQ.LyDoId, 0x0) = 0x0 THEN ''
			ELSE LD.TenGoi
			END AS [LyDo1],
			 DQ.TenDuAn AS [DuAn],
			CASE WHEN TQ.PhuongThucThanhToan = 1 THEN N'Chuyển khoản'
				ELSE N'Tiền mặt'
			END AS PhuongThucThanhToanText
		INTO #TEMP
		FROM dbo.TAICHINH_QUANLYTHU TQ
		LEFT JOIN dbo.DUAN_QUANLYDUAN DQ ON DQ.Id = TQ.DuAnId
		LEFT JOIN dbo.DM_LYDO LD ON LD.Id = TQ.LyDoId
		WHERE ISNULL(TQ.IsDeleted, 0) = 0
		AND
		(
			ISNULL(@iTextSearch, '') = ''
			OR TQ.SoPhieu LIKE N'%' + @iTextSearch + '%'
		)
		AND( ISNULL(@iDuAnId, 0x0)= 0x0 OR TQ.DuAnId = @iDuAnId )
		AND( @iPhuongThucThanhToan IS NULL OR TQ.PhuongThucThanhToan = @iPhuongThucThanhToan )

		SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP)

		SELECT *
		FROM #TEMP 
		ORDER BY NgaySua DESC, NgayTao DESC
		OFFSET @iPageIndex * @iRowsPerPage  ROWS 
		FETCH NEXT @iRowsPerPage ROWS ONLY 
	END
GO

/*14/10/2025*/
IF OBJECT_ID(N'dbo.DM_KEHOACHMAU', N'U') IS NULL 
	CREATE TABLE DM_KEHOACHMAU
	(
		Id UNIQUEIDENTIFIER DEFAULT newsequentialid() NOT NULL PRIMARY KEY,
		Ma NVARCHAR(256) NOT NULL,
		TenGoi NVARCHAR(500) NOT NULL,
		Sort int NOT NULL,
		NgayTao datetime NOT NULL,
		NguoiTao nvarchar(256) NOT NULL,
		NgaySua datetime,
		NguoiSua nvarchar(256),
		NgayXoa datetime,
		NguoiXoa nvarchar(256),
		IsActived bit NOT NULL,
		IsDeleted bit NOT NULL
	)
GO

/*14/10/2025*/
IF OBJECT_ID(N'dbo.DM_KEHOACHMAU_CHITIET', N'U') IS NULL 
	CREATE TABLE DM_KEHOACHMAU_CHITIET
	(
		Id UNIQUEIDENTIFIER DEFAULT newsequentialid() NOT NULL PRIMARY KEY,
		KeHoachMauId UNIQUEIDENTIFIER NOT NULL,
		GiaiDoanId UNIQUEIDENTIFIER NOT NULL,
		Sort int NOT NULL,
		NgayTao datetime NOT NULL,
		NguoiTao nvarchar(256) NOT NULL,
		NgaySua datetime,
		NguoiSua nvarchar(256),
		NgayXoa datetime,
		NguoiXoa nvarchar(256),
		IsActived bit NOT NULL,
		IsDeleted bit NOT NULL
	)
GO

/*14/10/2025*/
IF COL_LENGTH('DUAN_QUANLYDUAN', 'KeHoachMauId') IS NULL
BEGIN
    ALTER TABLE DUAN_QUANLYDUAN
    ADD KeHoachMauId UNIQUEIDENTIFIER NULL
END
GO

/*14/10/2025*/
DROP PROCEDURE IF EXISTS [dbo].[sp_DM_KEHOACHMAU_GetListPaging]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE PROC [dbo].[sp_DM_KEHOACHMAU_GetListPaging]
	@iTextSearch NVARCHAR(4000),
	@iPageIndex INT,
	@iRowsPerPage INT,
	@oTotalRow	BIGINT OUTPUT
AS
	BEGIN
		SET NOCOUNT ON;
		SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
		SELECT DL.*
		INTO #TEMP
		FROM DM_KEHOACHMAU DL
		WHERE DL.IsDeleted = 0
		AND (ISNULL(@iTextSearch, '') = '' OR 
			(ISNULL(@iTextSearch, '') <> '' AND
			(DL.Ma LIKE N'%' + @iTextSearch + '%'
			OR DL.TenGoi LIKE N'%' + @iTextSearch + '%'))
		)
		SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP)

		SELECT *
		FROM #TEMP 
		ORDER BY Sort
		OFFSET @iPageIndex * @iRowsPerPage  ROWS 
		FETCH NEXT @iRowsPerPage ROWS ONLY 
	END
GO

/*14/10/2025*/
DROP PROCEDURE IF EXISTS [dbo].[sp_DM_KEHOACHMAU_CHITIET_GetListPaging]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE PROC [dbo].[sp_DM_KEHOACHMAU_CHITIET_GetListPaging]
	@iTextSearch NVARCHAR(4000),
	@iKeHoachMauId UNIQUEIDENTIFIER,
	@iPageIndex INT,
	@iRowsPerPage INT,
	@oTotalRow	BIGINT OUTPUT
AS
	BEGIN
		SET NOCOUNT ON;
		SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
		SELECT DL.*, KHM.Sort AS KHM_Sort, KHM.TenGoi AS KeHoachMauText, GD.TenGoi AS GiaiDoanText
		INTO #TEMP
		FROM DM_KEHOACHMAU_CHITIET DL
		LEFT JOIN DM_KEHOACHMAU KHM ON KHM.Id = DL.KeHoachMauId
		LEFT JOIN DM_GIAIDOANDUAN GD ON GD.Id = DL.GiaiDoanId
		WHERE DL.IsDeleted = 0
		AND (@iKeHoachMauId = 0x0 OR DL.KeHoachMauId = @iKeHoachMauId)
		AND (ISNULL(@iTextSearch, '') = '' OR 
			(ISNULL(@iTextSearch, '') <> '' AND
			(KHM.Ma LIKE N'%' + @iTextSearch + '%'
			OR KHM.TenGoi LIKE N'%' + @iTextSearch + '%'
			OR GD.Ma LIKE N'%' + @iTextSearch + '%'
			OR GD.TenGoi LIKE N'%' + @iTextSearch + '%'))
		)
		SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP)

		SELECT *
		FROM #TEMP 
		ORDER BY KHM_Sort, KeHoachMauText, Sort
		OFFSET @iPageIndex * @iRowsPerPage  ROWS 
		FETCH NEXT @iRowsPerPage ROWS ONLY 
	END
GO

/*16/10/2025*/
IF COL_LENGTH('DM_CONGVIECTRONGGIAIDOAN', 'Sort') IS NULL
BEGIN
    ALTER TABLE DM_CONGVIECTRONGGIAIDOAN
    ADD Sort INT NOT NULL DEFAULT(0)
END
GO

/*16/10/2025*/
DROP FUNCTION IF EXISTS [dbo].[func_DM_GIAIDOANDUAN_GetAll]
GO
CREATE FUNCTION [dbo].[func_DM_GIAIDOANDUAN_GetAll]
(
	@iTextSearch NVARCHAR(4000),
	@iDuAnId UNIQUEIDENTIFIER,
	@iKeHoachMauId UNIQUEIDENTIFIER
)
RETURNS @DM_GIAIDOANDUAN TABLE
( 
	Id UNIQUEIDENTIFIER PRIMARY KEY NOT NULL,
    Ma NVARCHAR(50) NULL,
    TenGoi NVARCHAR(500) NOT NULL,
	Sort INT NOT NULL,
    NgayTao DATETIME NULL,
    NguoiTao VARCHAR(256) NULL,
    NgaySua DATETIME NULL,
    NguoiSua VARCHAR(256) NULL,
    NgayXoa DATETIME NULL,
    NguoiXoa VARCHAR(256) NULL,
    IsActived BIT NULL,
    IsDeleted BIT NULL,
    IsThuyetTrinh BIT NULL
)
AS
	BEGIN
		IF @iDuAnId IS NOT NULL AND @iDuAnId <> 0x0
	BEGIN
		DECLARE @KeHoachMauId UNIQUEIDENTIFIER;
		SET @KeHoachMauId = (SELECT TOP 1 KeHoachMauId FROM DUAN_QUANLYDUAN WHERE Id = @iDuAnId);
		IF @KeHoachMauId IS NULL
			SET @iDuAnId = NULL;
	END
	IF @iKeHoachMauId IS NULL OR @iKeHoachMauId = 0x0
	BEGIN
		IF @iDuAnId IS NULL OR @iDuAnId = 0x0
		BEGIN
			INSERT INTO @DM_GIAIDOANDUAN
			(
				Id,
				Ma,
				TenGoi,
				Sort,
				NgayTao,
				NguoiTao,
				NgaySua,
				NguoiSua,
				NgayXoa, 
				NguoiXoa, 
				IsActived,
				IsDeleted,
				IsThuyetTrinh
			)
			SELECT 
				GD.Id,
				GD.Ma, 
				GD.TenGoi, 
				GD.Sort, 
				GD.NgayTao, 
				GD.NguoiTao, 
				GD.NgaySua, 
				GD.NguoiSua, 
				GD.NgayXoa, 
				GD.NguoiXoa, 
				GD.IsActived, 
				GD.IsDeleted, 
				GD.IsThuyetTrinh
			FROM DM_GIAIDOANDUAN GD
			WHERE GD.IsDeleted = 0 AND GD.IsActived = 1
				AND (ISNULL(@iTextSearch, '') = '' OR 
					(ISNULL(@iTextSearch, '') <> '' AND
					(GD.Ma LIKE N'%' + @iTextSearch + '%'
					OR GD.TenGoi LIKE N'%' + @iTextSearch + '%')))
			ORDER BY GD.Sort
		END
		ELSE
		BEGIN
			INSERT INTO @DM_GIAIDOANDUAN
			(
				Id,
				Ma,
				TenGoi,
				Sort,
				NgayTao,
				NguoiTao,
				NgaySua,
				NguoiSua,
				NgayXoa, 
				NguoiXoa, 
				IsActived,
				IsDeleted,
				IsThuyetTrinh
			)
			SELECT 
				GD.Id,
				GD.Ma, 
				GD.TenGoi, 
				GD.Sort, 
				GD.NgayTao, 
				GD.NguoiTao, 
				GD.NgaySua, 
				GD.NguoiSua, 
				GD.NgayXoa, 
				GD.NguoiXoa, 
				GD.IsActived, 
				GD.IsDeleted, 
				GD.IsThuyetTrinh
			FROM DUAN_QUANLYDUAN DL
			LEFT JOIN DM_KEHOACHMAU KHM ON KHM.Id = DL.KeHoachMauId
			LEFT JOIN DM_KEHOACHMAU_CHITIET KHMCT ON KHMCT.KeHoachMauId = KHM.Id
			LEFT JOIN DM_GIAIDOANDUAN GD ON GD.Id = KHMCT.GiaiDoanId
			WHERE DL.IsDeleted = 0 AND DL.IsActived = 1
				AND (@iDuAnId = 0x0 OR DL.Id = @iDuAnId)
				AND (ISNULL(@iTextSearch, '') = '' OR 
					(ISNULL(@iTextSearch, '') <> '' AND
					(GD.Ma LIKE N'%' + @iTextSearch + '%'
					OR GD.TenGoi LIKE N'%' + @iTextSearch + '%')))
			ORDER BY GD.Sort
		END
	END
	ELSE
	BEGIN
		INSERT INTO @DM_GIAIDOANDUAN
		(
			Id,
			Ma,
			TenGoi,
			Sort,
			NgayTao,
			NguoiTao,
			NgaySua,
			NguoiSua,
			NgayXoa, 
			NguoiXoa, 
			IsActived,
			IsDeleted,
			IsThuyetTrinh
		)
		SELECT 
			GD.Id,
			GD.Ma, 
			GD.TenGoi, 
			GD.Sort, 
			GD.NgayTao, 
			GD.NguoiTao, 
			GD.NgaySua, 
			GD.NguoiSua, 
			GD.NgayXoa, 
			GD.NguoiXoa, 
			GD.IsActived, 
			GD.IsDeleted, 
			GD.IsThuyetTrinh
		FROM DM_KEHOACHMAU KHM
		LEFT JOIN DM_KEHOACHMAU_CHITIET KHMCT ON KHMCT.KeHoachMauId = KHM.Id
		LEFT JOIN DM_GIAIDOANDUAN GD ON GD.Id = KHMCT.GiaiDoanId
		WHERE KHM.IsDeleted = 0 AND KHM.IsActived = 1
			AND (@iKeHoachMauId = 0x0 OR KHM.Id = @iKeHoachMauId)
			AND (ISNULL(@iTextSearch, '') = '' OR 
				(ISNULL(@iTextSearch, '') <> '' AND
				(GD.Ma LIKE N'%' + @iTextSearch + '%'
				OR GD.TenGoi LIKE N'%' + @iTextSearch + '%')))
		ORDER BY GD.Sort
	END
		RETURN;
	END
GO

/*16/10/2025*/
DROP PROCEDURE IF EXISTS [dbo].[sp_DM_GIAIDOANDUAN_GetAllForCombobox]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE PROC [dbo].[sp_DM_GIAIDOANDUAN_GetAllForCombobox]
	@iTextSearch NVARCHAR(4000),
	@iDuAnId UNIQUEIDENTIFIER,
	@iKeHoachMauId UNIQUEIDENTIFIER
AS
	BEGIN
		SET NOCOUNT ON;
		SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
		SELECT * 
		FROM func_DM_GIAIDOANDUAN_GetAll(@iTextSearch, @iDuAnId, @iKeHoachMauId)
	END
GO

/*16/10/2025*/
DROP PROCEDURE IF EXISTS [dbo].[sp_DUAN_CAYDUAN_GetListDuAn]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE PROC [dbo].[sp_DUAN_CAYDUAN_GetListDuAn]
	@iDuAnId UNIQUEIDENTIFIER = NULL
AS
	BEGIN
		SET NOCOUNT ON;
		SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
		SELECT DA.Id, DA.TenDuAn,
			COUNT(CV.Id) AS CountChild,
			(
				SELECT LV2.Id, LV2.TenGoi,
					COUNT(CV.Id) AS CountChild,
					(
						SELECT LV3.Id, LV3.TenGoi,
							--CAST(FLOOR(RAND() * 10) + 1 AS INT) 
							COUNT(CV.Id) AS CountChild
						FROM dbo.DM_CONGVIECTRONGGIAIDOAN LV3
						LEFT JOIN dbo.DUAN_QUANLYCONGVIEC CV ON 
							CV.CongViecGiaiDoanId = LV3.Id 
							AND CV.DuAnId = DA.Id
							AND CV.IsDeleted = 0
						WHERE LV3.IsDeleted = 0
						AND LV3.GiaiDoanId = LV2.Id
						GROUP BY LV3.Id, LV3.TenGoi, LV3.Sort
						ORDER BY LV3.Sort
						FOR JSON PATH
					) AS Level3
				FROM func_DM_GIAIDOANDUAN_GetAll('', DA.Id, null) LV2
				LEFT JOIN dbo.DUAN_QUANLYCONGVIEC CV ON 
					CV.GiaiDoanId = LV2.Id 
					AND CV.DuAnId = DA.Id
					AND CV.IsDeleted = 0
				WHERE LV2.IsDeleted = 0
				GROUP BY LV2.Id, LV2.TenGoi, LV2.Sort
				ORDER BY LV2.Sort
				FOR JSON PATH
			) AS Level2JSON
		FROM dbo.DUAN_QUANLYDUAN DA
		JOIN dbo.DM_GIAIDOANDUAN GD ON DA.GiaiDoanId = GD.Id AND GD.IsDeleted = 0
		LEFT JOIN dbo.DUAN_QUANLYCONGVIEC CV ON 
			CV.DuAnId = DA.Id
			AND CV.IsDeleted = 0
		WHERE DA.IsDeleted = 0
		AND 
		(
			@iDuAnId IS NULL
			OR DA.Id = @iDuAnId
		)
		GROUP BY DA.Id, DA.TenDuAn, GD.Sort
		ORDER BY GD.Sort
	END
GO

/*17/10/2025*/
DROP PROCEDURE IF EXISTS [dbo].[sp_NS_NGHIPHEP_GetListPaging]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE PROC [dbo].[sp_NS_NGHIPHEP_GetListPaging]
	@iTuNgay DATETIME = NULL,
	@iDenNgay DATETIME = NULL,
	@iLoaiPhepId UNIQUEIDENTIFIER = NULL,
	@iTrangThaiDuyetId INT = NULL,
	@iUserId UNIQUEIDENTIFIER = NULL,
	@iXuLyCongViec BIT = 0,
	@iTextSearch NVARCHAR(4000) = NULL,
	@iPageIndex INT,
	@iRowsPerPage INT,
	@oTotalRow	BIGINT OUTPUT
AS
	BEGIN
		SET NOCOUNT ON;
		SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
		SELECT 
			DL.*,
			CONCAT(TK.HoLot, ' ', TK.Ten) AS NguoiLamDon,
			CASE
				WHEN DL.TrangThaiDuyetId = 0 THEN N'Chưa gửi'
				WHEN DL.TrangThaiDuyetId = 1 THEN N'Chờ duyệt'
				WHEN DL.TrangThaiDuyetId = 2 THEN N'Đã duyệt'
				WHEN DL.TrangThaiDuyetId = 3 THEN N'Không duyệt'
			END AS TrangThaiDuyet,
			LP.TenGoi AS LoaiPhep
		INTO #TEMP
		FROM dbo.NS_NGHIPHEP DL
		JOIN dbo.TAIKHOAN TK ON
			TK.Id = DL.UserId AND TK.IsDeleted = 0
		LEFT JOIN dbo.DM_LOAIPHEP LP ON
			LP.Id = DL.LoaiPhepId AND LP.IsDeleted = 0
		WHERE DL.IsDeleted = 0
		-- Điều kiện hiển thị Đơn xin nghỉ phép
		-- Người quản lý: Thấy được các đơn của chính nó với Trạng thái là 0, 2, 3
		-- Đơn của nhân sự với Trạng Thái = 1
		-- Nhân sự: Thấy được các đơn có trạng thái là 0, 1, 2, 3
		AND
		(
			(@iTrangThaiDuyetId IS NULL
				AND (DL.UserId = @iUserId OR TK.NguoiQuanLyId = @iUserId)
			)
			OR (DL.TrangThaiDuyetId = @iTrangThaiDuyetId
				AND 
				(
					DL.UserId = @iUserId
					OR 
					(
						(DL.TrangThaiDuyetId = 1 OR DL.TrangThaiDuyetId = 2 OR DL.TrangThaiDuyetId = 3)
						AND TK.NguoiQuanLyId = @iUserId
					)
				)
			)
		)
		AND
		(
			@iTuNgay IS NULL 
			OR CONVERT(DATE, DL.TuNgay) >= CONVERT(DATE, @iTuNgay)
		)
		AND
		(
			@iDenNgay IS NULL
			OR CONVERT(DATE, DL.DenNgay) <= CONVERT(DATE, @iDenNgay)
		)
		AND
		(
			@iLoaiPhepId IS NULL
			OR DL.LoaiPhepId = @iLoaiPhepId
		)
		AND
		(
			@iTextSearch IS NULL
			OR CONCAT(TK.HoLot, ' ', TK.Ten) LIKE N'%' + @iTextSearch + '%'
			OR DL.LyDo LIKE N'%' + @iTextSearch + '%'
			OR LP.TenGoi LIKE N'%' + @iTextSearch + '%'
		)
		AND
		(
			-- Ở trang xử lý công việc
			-- thì chỉ hiển thị các nghỉ phép đang chờ xử lý
			@iXuLyCongViec = 0
			OR
			(
				@iXuLyCongViec = 1
				AND DL.TrangThaiDuyetId = 1
			)
		)

		SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP)

		SELECT *
		FROM #TEMP 
		ORDER BY NgaySua DESC, NgayTao DESC
		OFFSET @iPageIndex * @iRowsPerPage  ROWS 
		FETCH NEXT @iRowsPerPage ROWS ONLY
	END
GO

/*17/10/2025*/
DROP PROCEDURE IF EXISTS [dbo].[sp_NS_LAMVIECTAINHAN_GetListPaging]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE PROC [dbo].[sp_NS_LAMVIECTAINHAN_GetListPaging]
	@iTuNgay DATETIME = NULL,
	@iDenNgay DATETIME = NULL,
	@iTrangThaiDuyetId INT = NULL,
	@iUserId UNIQUEIDENTIFIER = NULL,
	@iXuLyCongViec BIT = 0,
	@iTextSearch NVARCHAR(4000) = NULL,
	@iPageIndex INT,
	@iRowsPerPage INT,
	@oTotalRow	BIGINT OUTPUT
AS
	BEGIN
		SET NOCOUNT ON;
		SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
		SELECT 
			DL.*,
			CONCAT(TK.HoLot, ' ', TK.Ten) AS NguoiLamDon,
			CASE
				WHEN DL.TrangThaiDuyetId = 0 THEN N'Chưa gửi'
				WHEN DL.TrangThaiDuyetId = 1 THEN N'Chờ duyệt'
				WHEN DL.TrangThaiDuyetId = 2 THEN N'Đã duyệt'
				WHEN DL.TrangThaiDuyetId = 3 THEN N'Không duyệt'
			END AS TrangThaiDuyet
		INTO #TEMP
		FROM dbo.NS_LAMVIECTAINHA DL
		JOIN dbo.TAIKHOAN TK ON
			TK.Id = DL.UserId AND TK.IsDeleted = 0
		WHERE DL.IsDeleted = 0
		-- Điều kiện hiển thị Đơn xin làm việc tại nhà
		-- Người quản lý: Thấy được các đơn của chính nó với Trạng thái là 0, 2, 3
		-- Đơn của nhân sự với Trạng Thái = 1
		-- Nhân sự: Thấy được các đơn có trạng thái là 0, 2, 3
		AND
		(
			(@iTrangThaiDuyetId IS NULL
				AND (DL.UserId = @iUserId OR TK.NguoiQuanLyId = @iUserId)
			)
			OR (DL.TrangThaiDuyetId = @iTrangThaiDuyetId
				AND 
				(
					DL.UserId = @iUserId
					OR 
					(
						(DL.TrangThaiDuyetId = 1 OR DL.TrangThaiDuyetId = 2 OR DL.TrangThaiDuyetId = 3)
						AND TK.NguoiQuanLyId = @iUserId
					)
				)
			)
		)
		AND
		(
			@iTuNgay IS NULL 
			OR CONVERT(DATE, DL.ThoiGian) >= CONVERT(DATE, @iTuNgay)
		)
		AND
		(
			@iDenNgay IS NULL
			OR CONVERT(DATE, DL.ThoiGian) <= CONVERT(DATE, @iDenNgay)
		)
		AND
		(
			@iTextSearch IS NULL
			OR CONCAT(TK.HoLot, ' ', TK.Ten) LIKE N'%' + @iTextSearch + '%'
			OR DL.LyDo LIKE N'%' + @iTextSearch + '%'
		)
		AND
		(
			-- Ở trang xử lý công việc
			-- thì chỉ hiển thị các nghỉ phép đang chờ xử lý
			@iXuLyCongViec = 0
			OR
			(
				@iXuLyCongViec = 1
				AND DL.TrangThaiDuyetId = 1
			)
		)

		SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP)

		SELECT *
		FROM #TEMP 
		ORDER BY NgaySua DESC, NgayTao DESC
		OFFSET @iPageIndex * @iRowsPerPage  ROWS 
		FETCH NEXT @iRowsPerPage ROWS ONLY
	END
GO

/*17/10/2025*/
DROP PROCEDURE IF EXISTS [dbo].[sp_ThongKe_SoGioCongNhanVien]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Author:		vanglh
-- Create date: 27-02-2025
-- Editer:		vuhn
-- alter date : 06-10-2025
-- Description:	Thống kê số giờ công nhân viên
-- =============================================
CREATE PROC [dbo].[sp_ThongKe_SoGioCongNhanVien]
	@iTuNgay	DATETIME = NULL,
	@iDenNgay	DATETIME = NULL
AS
	BEGIN
		SET DATEFIRST 1;
		;WITH TONGGIOCONGCVCT AS (
			SELECT
				CT.CongViecId,
				SUM(CASE WHEN CT.IsOT = 0 THEN CT.SoGioCong ELSE 0 END) AS SoGioCong,
				SUM(CASE WHEN CT.IsOT = 1 AND DATEPART(dw, CT.NgayHoanThanh) NOT IN (6, 7) THEN CT.SoGioCong ELSE 0 END) AS SoGioCongOT,
				SUM(CASE WHEN CT.IsOT = 1 AND DATEPART(dw, CT.NgayHoanThanh) IN (6, 7) THEN CT.SoGioCong ELSE 0 END) AS SoGioCongOTWeekend
			FROM DUAN_QUANLYCONGVIEC_CHITIET CT
			JOIN DUAN_QUANLYCONGVIEC CV ON CT.CongViecId = CV.Id
			WHERE ISNULL(CV.IsDeleted, 0) = 0 
				AND ISNULL(CV.IsDeleted, 0) = 0
				AND (@iTuNgay IS NULL OR DATEDIFF(DAY, @iTuNgay, CT.NgayHoanThanh) >= 0)
				AND (@iDenNgay IS NULL OR DATEDIFF(DAY, CT.NgayHoanThanh, @iDenNgay) >= 0)
			GROUP BY CT.CongViecId,	CT.Id
		),
		TESTCONGVIEC AS (
			SELECT 
				CVL.CongViecId,
				SUM(CASE WHEN CVL.IsOT = 0 THEN CVL.SoGioTest ELSE 0 END) AS SoGioTest,
				SUM(CASE WHEN CVL.IsOT = 1 AND DATEPART(dw, CT.NgayHoanThanh) NOT IN (6, 7) THEN CVL.SoGioTest ELSE 0 END) AS SoGioTestOT,
				SUM(CASE WHEN CVL.IsOT = 1 AND DATEPART(dw, CT.NgayHoanThanh) IN (6, 7) THEN CVL.SoGioTest ELSE 0 END) AS SoGioCongOTWeekend,
				CVL.NguoiTao
			FROM DUAN_QUANLYCONGVIEC_LOI CVL
			JOIN DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.Id = CVL.ChiTietCongViecId AND ISNULL(CT.IsDeleted, 0) = 0
			JOIN DUAN_QUANLYCONGVIEC CV ON CV.Id = CVL.CongViecId AND CV.IsDeleted = 0
			WHERE ISNULL(CVL.IsDeleted, 0) = 0 
				AND ISNULL(CT.IsDeleted, 0) = 0
				AND ISNULL(CV.IsDeleted, 0) = 0
				AND CT.NguoiTao <> CVL.NguoiTao
				AND (@iTuNgay IS NULL OR DATEDIFF(DAY, @iTuNgay, CVL.NgayTest) >= 0)
				AND (@iDenNgay IS NULL OR DATEDIFF(DAY, CVL.NgayTest, @iDenNgay) >= 0)
				AND CVL.IsOT = 0
			GROUP BY CVL.CongViecId, CVL.NguoiTao
		),
		FIXBUGLOICONGVIEC AS (
			SELECT 
				CVL.CongViecId,
				cvl.ChiTietCongViecId,
				ISNULL(CVL.SoGioFix, 0) AS SoGioFix
			FROM DUAN_QUANLYCONGVIEC_LOI CVL
			JOIN DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.Id = CVL.ChiTietCongViecId
			JOIN DUAN_QUANLYCONGVIEC CV ON CV.Id = CVL.CongViecId
			WHERE ISNULL(CVL.IsDeleted, 0) = 0 
				AND ISNULL(CT.IsDeleted, 0) = 0
				AND ISNULL(CV.IsDeleted, 0) = 0
				AND (@iTuNgay IS NULL OR DATEDIFF(DAY, @iTuNgay, CVL.NgayFix) >= 0)
				AND (@iDenNgay IS NULL OR DATEDIFF(DAY, CVL.NgayFix, @iDenNgay) >= 0)
		)
		SELECT
			ROW_NUMBER() OVER (ORDER BY PB.TenGoi, TK.HoLot, TK.Ten) AS  STT,
			TK.UserName,
			ISNULL(CONCAT(TK.HoLot, ' ', TK.Ten), TK.Ten) AS HoTen,
			PB.TenGoi AS TenPhongBan,
			ISNULL(SUM(CT.SoGioCong), 0) + ISNULL(Test.SoGioTest, 0) + ISNULL(Fix.SoGioFix, 0) AS SoGioCong,
			SUM(ISNULL(CT.SoGioCongOT, 0) + ISNULL(Test.SoGioTestOT, 0)) AS SoGioOT,
			SUM(ISNULL(CT.SoGioCongOTWeekend, 0) + ISNULL(Test.SoGioCongOTWeekend, 0)) AS SoGioCongOTWeekend,
			(
				SELECT COUNT(TKCC.UserName)
				FROM CHAMCONG
				LEFT JOIN TAIKHOAN TKCC ON TKCC.Id = CHAMCONG.NhanVienId
				WHERE ISNULL(CHAMCONG.IsDeleted, 0) = 0 
					AND (@iTuNgay IS NULL OR DATEDIFF(DAY, @iTuNgay, CHAMCONG.NgayThang) >= 0)
					AND (@iDenNgay IS NULL OR DATEDIFF(DAY, CHAMCONG.NgayThang, @iDenNgay) >= 0)
					AND DATEPART(dw, CHAMCONG.NgayThang) NOT IN (6, 7)
					AND TKCC.UserName = TK.UserName
			) AS SoNgayChamCong,
			(
				SELECT SUM(GioHuongLuong)
				FROM NS_NGHIPHEP NP
				WHERE NP.IsDeleted = 0 AND NP.IsActived = 1
					AND TrangThaiDuyetId = 2
					AND (@iTuNgay IS NULL OR DATEDIFF(DAY, @iTuNgay, NP.TuNgay) >= 0)
					AND (@iDenNgay IS NULL OR DATEDIFF(DAY, NP.DenNgay, @iDenNgay) >= 0)
					AND NP.UserId = TK.Id
			) AS TongGioHuongLuong,
			(
				SELECT SUM(GioKhongHuongLuong)
				FROM NS_NGHIPHEP NP
				WHERE NP.IsDeleted = 0 AND NP.IsActived = 1
					AND TrangThaiDuyetId = 2
					AND (@iTuNgay IS NULL OR DATEDIFF(DAY, @iTuNgay, NP.TuNgay) >= 0)
					AND (@iDenNgay IS NULL OR DATEDIFF(DAY, NP.DenNgay, @iDenNgay) >= 0)
					AND NP.UserId = TK.Id
			) AS TongGioKhongHuongLuong
		FROM TAIKHOAN TK  
		LEFT JOIN DM_PHONGBAN PB ON PB.Id = TK.PhongBanId
		LEFT JOIN DUAN_QUANLYCONGVIEC CV ON TK.Id = CV.NguoiThucHienId
		-- Chi Tiết
		LEFT JOIN TONGGIOCONGCVCT CT ON 
			CT.CongViecId = CV.Id
		-- Test
		LEFT JOIN TESTCONGVIEC Test ON 
			Test.CongViecId = CV.Id
			AND TK.UserName = Test.NguoiTao
		-- Fix
		LEFT JOIN FIXBUGLOICONGVIEC Fix ON 
			Fix.CongViecId = CV.Id
		WHERE CV.IsDeleted <> 1 
			AND TK.IsActived = 1
			--hieutc
			AND ISNULL(CV.TrangThaiId, 0) = 6 --chỉ tính những công việc đã cập nhật hoàn thành
			--hieutc
			--AND PB.TenGoi = N'Phòng Kỹ Thuật'
			AND TK.IsActived = 1

		GROUP BY TK.Id, TK.HoLot, TK.Ten, PB.TenGoi, TK.UserName, Test.SoGioTest, Fix.SoGioFix
		ORDER BY PB.TenGoi, TK.HoLot, TK.Ten;


		--DECLARE @ThoiGianMacDinh FLOAT = 160;

		---- Lấy giờ test
		--DECLARE @itable_LayGioTest TABLE
		--(
		--	 SoGio FLOAT,
		--	 NguoiTao VARCHAR(50)
		--);

		--INSERT INTO @itable_LayGioTest (SoGio, NguoiTao)
		--SELECT 
		--	ISNULL(SUM(CVL.SoGioTest), 0) AS SoGioTest,
		--	CVL.NguoiTao
		--FROM DUAN_QUANLYCONGVIEC_LOI CVL 
		--LEFT JOIN DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.Id = CVL.ChiTietCongViecId
		--LEFT JOIN DUAN_QUANLYCONGVIEC CV ON CV.Id = CT.CongViecId
		--WHERE CV.IsDeleted <> 1 
		--	AND (@iTuNgay IS NULL OR DATEDIFF(DAY, @iTuNgay, CVL.NgayTest) >= 0)
		--    AND (@iDenNgay IS NULL OR DATEDIFF(DAY, CVL.NgayTest, @iDenNgay) >= 0)
		--GROUP BY CVL.NguoiTao;

		--SELECT * FROM @itable_LayGioTest

		--DECLARE @ThoiGianMacDinh FLOAT = 160;

		---- Lấy giờ test
		--DECLARE @itable_LayGioTest TABLE
		--(
		--	 SoGio FLOAT,
		--	 NguoiTao VARCHAR(50)
		--);

		--INSERT INTO @itable_LayGioTest (SoGio, NguoiTao)
		--SELECT 
		--	ISNULL(SUM(CVL.SoGioTest), 0) AS SoGioTest,
		--	CVL.NguoiTao
		--FROM DUAN_QUANLYCONGVIEC_LOI CVL 
		--LEFT JOIN DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.Id = CVL.ChiTietCongViecId
		--LEFT JOIN DUAN_QUANLYCONGVIEC CV ON CV.Id = CT.CongViecId
		--WHERE CV.IsDeleted <> 1 
		--	AND (@iTuNgay IS NULL OR DATEDIFF(DAY, @iTuNgay, CVL.NgayTest) >= 0)
		--    AND (@iDenNgay IS NULL OR DATEDIFF(DAY, CVL.NgayTest, @iDenNgay) >= 0)
		--GROUP BY CVL.NguoiTao;

		---- Lấy giờ fix
		--DECLARE @itable_LayGioFix TABLE
		--(
		--	 SoGioFix FLOAT,
		--	 UserName NVARCHAR(50)
		--);

		--INSERT INTO @itable_LayGioFix (SoGioFix, UserName)
		--SELECT  
		--	SUM(ISNULL(CVL.SoGioFix, 0)) AS SoGioFix,
		--	TK.UserName
		--FROM DUAN_QUANLYCONGVIEC_LOI CVL 
		--LEFT JOIN DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.Id = CVL.ChiTietCongViecId
		--LEFT JOIN DUAN_QUANLYCONGVIEC CV ON CV.Id = CT.CongViecId
		--LEFT JOIN TAIKHOAN TK ON TK.Id = CV.NguoiThucHienId
		--WHERE CV.IsDeleted <> 1
		--	AND (@iTuNgay IS NULL OR DATEDIFF(DAY, @iTuNgay, CVL.NgayFix) >= 0)
		--    AND (@iDenNgay IS NULL OR DATEDIFF(DAY, CVL.NgayFix, @iDenNgay) >= 0)
		--GROUP BY TK.UserName;

		---- Truy vấn danh sách nhân viên và tổng giờ công, test, fix
		--SELECT  
		--	ISNULL(CONCAT(TK.HoLot, ' ', TK.Ten), TK.Ten) AS HoTen,
		--	PB.TenGoi AS TenPhongBan,
		--	ISNULL(SUM(CT.SoGioCong), 0) AS SoGioCong,
		--	ISNULL(T.SoGio, 0) AS SoGioTest,
		--	ISNULL(F.SoGioFix, 0) AS SoGioFix,
		--	-- Tính giờ OT
		--	CASE 
		--        WHEN ISNULL(SUM(CT.SoGioCong), 0) + ISNULL(T.SoGio, 0) + ISNULL(F.SoGioFix, 0) > @ThoiGianMacDinh 
		--        THEN ISNULL(SUM(CT.SoGioCong), 0) + ISNULL(T.SoGio, 0) + ISNULL(F.SoGioFix, 0) - @ThoiGianMacDinh
		--        ELSE 0 
		--    END AS SoGioOT
		--FROM TAIKHOAN TK  -- BẮT ĐẦU TỪ TAIKHOAN ĐỂ LẤY TOÀN BỘ NHÂN VIÊN
		--LEFT JOIN DM_PHONGBAN PB ON PB.Id = TK.PhongBanId
		--LEFT JOIN DUAN_QUANLYCONGVIEC CV ON TK.Id = CV.NguoiThucHienId  -- JOIN CV ĐỂ LẤY DỰ ÁN NHƯNG KHÔNG MẤT NHÂN VIÊN
		--LEFT JOIN DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.CongViecId = CV.Id
		--LEFT JOIN @itable_LayGioTest T ON T.NguoiTao = TK.UserName
		--LEFT JOIN @itable_LayGioFix F ON F.UserName = TK.UserName
		--WHERE (@iTuNgay IS NULL OR DATEDIFF(DAY, @iTuNgay, CT.NgayHoanThanh) >= 0)
		--    AND (@iDenNgay IS NULL OR DATEDIFF(DAY, CT.NgayHoanThanh, @iDenNgay) >= 0)
		--GROUP BY TK.HoLot, TK.Ten, PB.TenGoi, TK.UserName, T.SoGio, F.SoGioFix;
	END
GO