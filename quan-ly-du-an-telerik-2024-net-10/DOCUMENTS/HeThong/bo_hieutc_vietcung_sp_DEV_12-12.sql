/* P0-3 (12/12/2026) — BẢN MỚI: bỏ so tên hieutc, hỏi quyền chức năng SYS_MENU — sinh bằng bo_hieutc_vietcung_sinh.py DEV từ định nghĩa sống QUANLYDUAN_2024_DEV.
   Kèm bo_hieutc_vietcung_12-12.sql (chạy trước). */
SET NOCOUNT ON;
GO
-- Người tạo: Lê Việt Thắng
-- Ngày tạo: 02/10/2025
-- Nội dung: Lấy thông tin phiếu tạm ứng

-- Người sửa: nhidh
-- Ngày sửa: 23-09-2026
-- Nội dung: Điều chỉnh sắp xếp các phiếu theo ngày tạo mới nhất và người đề nghị

-- Người sửa: nhidh
-- Ngày sửa: 24-09-2026
-- Nội dung: Thêm filter IsHoanUng để lấy ra những dữ liệu chưa tạo phiếu hoàn ứng
CREATE OR ALTER PROCEDURE [dbo].[sp_DM_QUANLYTAMUNG_GetListPaging]
    @iTuNgay DATETIME NULL,
    @iDenNgay DATETIME NULL,
    @iTextSearch NVARCHAR(4000),
	@iUsername NVARCHAR(200) = NULL,
	@iIsDuyet BIT = 0,
    @iPageIndex INT,
    @iRowsPerPage INT,
    @oTotalRow BIGINT OUTPUT,
	@iTrangThaiDuyet bit,
    @iNguoiYeuCauId UNIQUEIDENTIFIER =0x0,
	@iDuAnId UNIQUEIDENTIFIER = NULL,
	@iTrangThaiChi INT = NULL,
	@iIsHoanUng BIT = NULL,
	@oTongTienTamUng VARCHAR(256) OUTPUT
AS
BEGIN
	DECLARE @UserNameId UNIQUEIDENTIFIER
	DECLARE @IsKeToan BIT
	SELECT 
		@UserNameId = Id,
		@IsKeToan = IsTaiKhoanKeToan
	FROM dbo.TAIKHOAN 
	WHERE UserName = @iUsername
    SET NOCOUNT ON;
	-- 12/12/2026 P0-3: «Xem phiếu của mọi người» = chức năng SYS_MENU taichinh_xemmoiphongcontroller (admin phân công ở /VaiTro), trước so tên tài khoản viết cứng (hieutc)
	DECLARE @XemMoiPhieu bit = CASE WHEN dbo.fn_HT_QuyenHieuLuc_Ma(@iUsername, 'taichinh_xemmoiphongcontroller') & 1 = 1 THEN 1 ELSE 0 END;


    ;WITH ThanhPhan AS (
		SELECT tpct.LienKetId AS QuanLyTamUngId,
				STRING_AGG(tk.Ten, ', ') AS ThanhPhanDiCongTac
		FROM DM_QUANLYTAMUNG_THANHPHANCONGTAC tpct
		INNER JOIN TAIKHOAN tk ON tk.Id = tpct.NguoiCongTacId AND tk.IsActived = 1 AND tk.IsDeleted = 0
		GROUP BY tpct.LienKetId
	), Data AS (
		SELECT
            QLTU.Id,
            QLTU.SoTienTamUng,
            QLTU.SoTienTamUng_Chu,
            QLTU.NgayTao,
            QLTU.NgaySua,
            QLTU.NguoiSua,
            QLTU.NgayXoa,
            QLTU.NguoiXoa,
            QLTU.LyDo,
            QLTU.SoTamUng,
            ISNULL(taikhoan.HoLot,'') +' ' +ISNULL(taikhoan.Ten,'')  AS NguoiYeuCau,
            phongban.TenGoi AS PhongBan,
            CASE WHEN QLTU.TongGiamDocId IS NOT NULL THEN CAST(1 AS BIT) ELSE CAST(0 AS BIT) END AS checkTongGiamDocDuyet,
            CASE WHEN QLTU.KeToanId IS NOT NULL     THEN CAST(1 AS BIT) ELSE CAST(0 AS BIT) END AS checkKeToanDuyet,
            CASE WHEN QLTU.TruongPhongId IS NOT NULL THEN CAST(1 AS BIT) ELSE CAST(0 AS BIT) END AS checkTruongPhongDuyet, 
            tp.ThanhPhanDiCongTac,
			(
				SELECT 
					ISNULL(TK.HoLot,'') + ' ' 
					+ ISNULL(TK.Ten,'')
				FROM dbo.TAIKHOAN TK
				WHERE TK.Id = QLTU.NguoiXacNhanId AND TK.IsActived = 1 AND TK.IsDeleted = 0
			) AS NguoiDangXuLy,
			DA.TenDuAn AS DuAn,
			CASE
				WHEN QLTU.TrangThaiChiId = 0 THEN N'Chưa chi'
				WHEN QLTU.TrangThaiChiId = 1 THEN N'Đã chi'
			END AS TrangThaiChi,
			QLTU.TrangThaiChiId,
			CASE
				WHEN QLTU.TruongPhongId IS NULL THEN N'Chờ trưởng phòng duyệt'
				WHEN QLTU.TongGiamDocId IS NULL THEN N'Chờ tổng giám đốc duyệt'
				WHEN QLTU.KeToanId IS NULL THEN N'Chờ kế toán duyệt'
				ELSE N'Đã xử lý'
			END AS TrangThaiDuyet,
			CASE
				WHEN QLTU.IsDuyet = 1 THEN N'class="btn btn-outline-success btn-sm btn-flat" style="color: green; border-color: green; background-color: transparent;"'
				ELSE N'class="btn btn-outline-danger btn-sm btn-flat" style="color: red; border-color: red; background-color: transparent;"'
			END AS TrangThaiDuyetColor,
			QLTU.IsDuyet,
			CONCAT(TK_TP.HoLot, ' ', TK_TP.Ten) AS TruongPhong_HoTen,
			CONCAT(TK_CEO.HoLot, ' ', TK_CEO.Ten) AS TongGiamDoc_HoTen,
			CONCAT(TK_KT.HoLot, ' ', TK_KT.Ten) AS KeToan_HoTen
        FROM DM_QUANLYTAMUNG QLTU
        LEFT JOIN TAIKHOAN taikhoan ON 
			taikhoan.UserName = QLTU.NguoiYeuCau AND taikhoan.IsActived = 1 AND taikhoan.IsDeleted = 0
        
		LEFT JOIN DM_PHONGBAN phongban ON 
			phongban.Id = taikhoan.PhongBanId
        
		LEFT JOIN ThanhPhan tp ON 
			tp.QuanLyTamUngId = QLTU.Id

		JOIN dbo.DUAN_QUANLYDUAN DA ON
			DA.Id = QLTU.DuAnId
			AND DA.IsDeleted = 0
		-- Lấy tên trưởng phòng duyệt
		LEFT JOIN dbo.TAIKHOAN TK_TP
			ON QLTU.TruongPhongId = TK_TP.Id
			AND TK_TP.IsDeleted = 0
			AND TK_TP.IsActived = 1
		-- Lấy tên tổng giám đốc duyệt
		LEFT JOIN dbo.TAIKHOAN TK_CEO
			ON QLTU.TongGiamDocId = TK_CEO.Id
			AND TK_CEO.IsDeleted = 0
			AND TK_CEO.IsActived = 1
		-- Lấy tên kế toán duyệt
		LEFT JOIN dbo.TAIKHOAN TK_KT
			ON QLTU.KeToanId = TK_KT.Id
			AND TK_KT.IsDeleted = 0
			AND TK_KT.IsActived = 1
        WHERE QLTU.IsDeleted = 0
        AND (
            @iTuNgay IS NULL OR DATEDIFF(DAY,QLTU.NgayTao,@iTuNgay) <= 0 
        )
        AND (
            @iDenNgay IS NULL OR DATEDIFF(DAY,@iDenNgay,QLTU.NgayTao) <= 0
        )
        AND (
            @iNguoiYeuCauId = 0x0 OR 
			QLTU.Id IN
            (
                SELECT T.Id
                FROM DM_QUANLYTAMUNG T
                INNER JOIN TAIKHOAN tk on T.NguoiYeuCau = Tk.UserName AND tk.IsActived = 1 AND TK.IsDeleted = 0
                AND T.isDeleted = 0
                WHERE tk.Id = @iNguoiYeuCauId
            )
        )
		AND (
			@iTrangThaiDuyet is null or @iTrangThaiDuyet = QLTU.IsDuyet
		)
		AND (
             @UserNameId IN (
                SELECT TOP 1 L.NguoiNhanId
                FROM DM_QUANLYTAMUNG_LICHSU L
                WHERE 
					L.NguoiNhanId = @UserNameId 
					AND L.QuanLyTamUngId = QLTU.Id
                ORDER BY L.NgayTao DESC
            )
			OR QLTU.NguoiXacNhanId = @UserNameId
            OR QLTU.NguoiYeuCau = @iUsername 
            OR QLTU.KeToanId = @UserNameId 
            OR QLTU.TongGiamDocId = @UserNameId
            OR QLTU.TruongPhongId = @UserNameId
			-- Kế toán thấy hết các phiếu
			OR @IsKeToan = 1
			-- Anh Hiếu thấy hết phiếu
			OR @XemMoiPhieu = 1   -- 12/12/2026 P0-3: trước so tên tài khoản viết cứng (hieutc)
          )
		  AND (
			@iDuAnId IS NULL
			OR QLTU.DuAnId = @iDuAnId
		  )
		  AND (
			@iTrangThaiChi IS NULL
			OR QLTU.TrangThaiChiId = @iTrangThaiChi
		  )
		  AND (
			@iIsHoanUng IS NULL
			OR (@iIsHoanUng = 1 AND EXISTS (
				SELECT 1
				FROM dbo.DM_QUANLYTHANHTOANTAMUNG TTTU
				WHERE TTTU.TamUngId = QLTU.Id AND TTTU.isDeleted = 0
			))
			OR (@iIsHoanUng = 0 AND NOT EXISTS (
				SELECT 1
				FROM dbo.DM_QUANLYTHANHTOANTAMUNG TTTU
				WHERE TTTU.TamUngId = QLTU.Id AND TTTU.isDeleted = 0
			))
		))
		SELECT * 
		INTO #TEMP
		FROM Data DL
		WHERE @iTextSearch IS NULL OR @iTextSearch = '' OR
            DL.LyDo LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI OR
            DL.NguoiYeuCau LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI OR
            DL.PhongBan LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI OR
			DL.NguoiDangXuLy LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI OR
			DL.ThanhPhanDiCongTac LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI OR
			DL.DuAn LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI
       
    SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);
	SET @oTongTienTamUng = ISNULL(
							FORMAT(
								(SELECT SUM(ISNULL(SoTienTamUng, 0)) FROM #TEMP)
								, 'N0', 'vi-VN')
							, 0)

    SELECT *
    FROM #TEMP
    ORDER BY NgayTao DESC, NguoiYeuCau
    OFFSET @iPageIndex * @iRowsPerPage ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;
    DROP TABLE #TEMP;
END;
GO

-- Người sửa: nhidh
-- Ngày tạo: 23-09-2026
-- Nội dung: Điều chỉnh sắp xếp các phiếu theo ngày tạo mới nhất và người đề nghị
CREATE OR ALTER PROCEDURE [dbo].[sp_DM_QUANLYDENGHITHANHTOAN_GetListPaging]
    @iTuNgay DATETIME,
    @iDenNgay DATETIME,
    @iTextSearch NVARCHAR(4000),
	@iUsername NVARCHAR(200) = NULL,
	@iIsDuyet BIT = 0,
    @iPageIndex INT,
    @iRowsPerPage INT,
    @oTotalRow BIGINT OUTPUT,
	@iTrangThaiDuyet bit,
    @iNguoiYeuCauId UNIQUEIDENTIFIER =0x0,
	@iDuAnId UNIQUEIDENTIFIER = NULL,
	@iTrangThaiChi INT = NULL,
	@oTongTienThanhToan VARCHAR(256) OUTPUT
AS
BEGIN
	DECLARE @UserNameId UNIQUEIDENTIFIER
	DECLARE @IsKeToan BIT
	SELECT 
		@UserNameId = Id,
		@IsKeToan = IsTaiKhoanKeToan
	FROM dbo.TAIKHOAN 
	WHERE UserName = @iUsername
	AND IsDeleted = 0 AND IsActived = 1

    SET NOCOUNT ON;
	-- 12/12/2026 P0-3: «Xem phiếu của mọi người» = chức năng SYS_MENU taichinh_xemmoiphongcontroller (admin phân công ở /VaiTro), trước so tên tài khoản viết cứng (hieutc)
	DECLARE @XemMoiPhieu bit = CASE WHEN dbo.fn_HT_QuyenHieuLuc_Ma(@iUsername, 'taichinh_xemmoiphongcontroller') & 1 = 1 THEN 1 ELSE 0 END;

        
	;WITH DATA AS (
		SELECT
            QLDNTTTU.Id,
            QLDNTTTU.NgayTao,
            QLDNTTTU.NgaySua,
            QLDNTTTU.NguoiSua,
            QLDNTTTU.NgayXoa,
            QLDNTTTU.NguoiDeNghi,
            QLDNTTTU.SoTienThanhToan,
            QLDNTTTU.NguoiXoa,
            QLDNTTTU.LyDo,
			
            ISNULL(taikhoan.HoLot,'') +' ' +ISNULL(taikhoan.Ten,'') AS NguoiYeuCau,
            phongban.TenGoi AS PhongBan,
            CASE WHEN QLDNTTTU.TongGiamDocId IS NOT NULL THEN CAST(1 AS BIT) ELSE CAST(0 AS BIT) END AS checkTongGiamDocDuyet,
            CASE WHEN QLDNTTTU.KeToanId IS NOT NULL     THEN CAST(1 AS BIT) ELSE CAST(0 AS BIT) END AS checkKeToanDuyet,
            CASE WHEN QLDNTTTU.TruongPhongId IS NOT NULL THEN CAST(1 AS BIT) ELSE CAST(0 AS BIT) END AS checkTruongPhongDuyet,
			(
				SELECT 
					ISNULL(TK.HoLot,'') + ' ' 
					+ ISNULL(TK.Ten,'')
				FROM dbo.TAIKHOAN TK
				WHERE TK.Id = QLDNTTTU.NguoiXacNhanId AND TK.IsActived = 1 AND TK.IsDeleted = 0
			) AS NguoiDangXuLy,
			DA.TenDuAn AS DuAn,
			CASE
				WHEN QLDNTTTU.TrangThaiChiId = 0 THEN N'Chưa chi'
				WHEN QLDNTTTU.TrangThaiChiId = 1 THEN N'Đã chi'
			END AS TrangThaiChi,
			QLDNTTTU.TrangThaiChiId,
			CASE
				WHEN QLDNTTTU.TruongPhongId IS NULL THEN N'Chờ trưởng phòng duyệt'
				WHEN QLDNTTTU.TongGiamDocId IS NULL THEN N'Chờ tổng giám đốc duyệt'
				WHEN QLDNTTTU.KeToanId IS NULL THEN N'Chờ kế toán duyệt'
				ELSE N'Đã xử lý'
			END AS TrangThaiDuyet,
			CASE
				WHEN QLDNTTTU.IsDuyet = 1 THEN N'class="btn btn-outline-success btn-sm btn-flat" style="color: green; border-color: green; background-color: transparent;"'
				ELSE N'class="btn btn-outline-danger btn-sm btn-flat" style="color: red; border-color: red; background-color: transparent;"'
			END AS TrangThaiDuyetColor,
			QLDNTTTU.IsDuyet,
			CONCAT(TK_TP.HoLot, ' ', TK_TP.Ten) AS TruongPhong_HoTen,
			CONCAT(TK_CEO.HoLot, ' ', TK_CEO.Ten) AS TongGiamDoc_HoTen,
			CONCAT(TK_KT.HoLot, ' ', TK_KT.Ten) AS KeToan_HoTen
        FROM DM_QUANLYDENGHITHANHTOAN QLDNTTTU
        LEFT JOIN TAIKHOAN taikhoan ON taikhoan.UserName = QLDNTTTU.NguoiDeNghi AND taikhoan.IsActived = 1 AND taikhoan.IsDeleted = 0
        LEFT JOIN DM_PHONGBAN phongban ON phongban.Id = taikhoan.PhongBanId
		JOIN dbo.DUAN_QUANLYDUAN DA ON
			DA.Id = QLDNTTTU.DuAnId 
			AND DA.IsDeleted = 0
		-- Lấy tên trưởng phòng duyệt
		LEFT JOIN dbo.TAIKHOAN TK_TP
			ON QLDNTTTU.TruongPhongId = TK_TP.Id
			AND TK_TP.IsDeleted = 0
			AND TK_TP.IsActived = 1
		-- Lấy tên tổng giám đốc duyệt
		LEFT JOIN dbo.TAIKHOAN TK_CEO
			ON QLDNTTTU.TongGiamDocId = TK_CEO.Id
			AND TK_CEO.IsDeleted = 0
			AND TK_CEO.IsActived = 1
		-- Lấy tên kế toán duyệt
		LEFT JOIN dbo.TAIKHOAN TK_KT
			ON QLDNTTTU.KeToanId = TK_KT.Id
			AND TK_KT.IsDeleted = 0
			AND TK_KT.IsActived = 1
        WHERE QLDNTTTU.IsDeleted = 0
        AND (
            @iTuNgay IS NULL OR DATEDIFF(DAY,QLDNTTTU.NgayTao,@iTuNgay) <= 0 
        )
        AND (
            @iDenNgay IS NULL OR DATEDIFF(DAY,@iDenNgay,QLDNTTTU.NgayTao) <= 0
        )
		AND (
		@iTrangThaiDuyet is null or @iTrangThaiDuyet = QLDNTTTU.IsDuyet
		)
		AND (
            @UserNameId IN (
                SELECT TOP 1 L.NguoiNhanId
                FROM DM_QUANLYDENGHITHANHTOAN_LICHSU L
                WHERE 
					L.NguoiNhanId = @UserNameId 
					AND L.QuanLyDeNghiThanhToanId = QLDNTTTU.Id
                ORDER BY L.NgayTao DESC
            )
			OR QLDNTTTU.NguoiXacNhanId = @UserNameId
            OR QLDNTTTU.NguoiDeNghi = @iUsername 
            OR QLDNTTTU.KeToanId = @UserNameId 
            OR QLDNTTTU.TongGiamDocId = @UserNameId
            OR QLDNTTTU.TruongPhongId = @UserNameId
			-- Kế toán thấy hết các phiếu
			OR @IsKeToan = 1
			-- Anh Hiếu thấy hết phiếu
			OR @XemMoiPhieu = 1   -- 12/12/2026 P0-3: trước so tên tài khoản viết cứng (hieutc)
          )
        AND
        (
            @iNguoiYeuCauId = 0x0 
			OR QLDNTTTU.Id IN
            (
                SELECT T.Id
                FROM DM_QUANLYDENGHITHANHTOAN T
                INNER JOIN TAIKHOAN tk on 
					T.NguoiDeNghi = Tk.UserName
					AND T.isDeleted = 0
					AND T.isActived = 1
                WHERE tk.Id = @iNguoiYeuCauId
				AND T.Id = QLDNTTTU.Id
            )
        )
		AND (
			@iDuAnId IS NULL
			OR QLDNTTTU.DuAnId = @iDuAnId
		)
		AND (
			@iTrangThaiChi IS NULL
			OR QLDNTTTU.TrangThaiChiId = @iTrangThaiChi
		)
	)
	SELECT *
    INTO #TEMP
	FROM DATA DL
	WHERE @iTextSearch IS NULL OR @iTextSearch = '' OR
        DL.LyDo LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI OR
        DL.NguoiYeuCau LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI OR
		DL.NguoiDangXuLy LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI OR
        DL.PhongBan LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI OR
        DL.DuAn LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI

    SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);
	SET @oTongTienThanhToan = ISNULL(
							FORMAT(
								(SELECT SUM(ISNULL(SoTienThanhToan, 0)) FROM #TEMP)
								, 'N0', 'vi-VN')
							, 0)

    SELECT *
    FROM #TEMP
    --ORDER BY TrangThaiChi, NgayTao DESC
	ORDER BY NgayTao DESC, NguoiYeuCau
    OFFSET @iPageIndex * @iRowsPerPage ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;
    DROP TABLE #TEMP;
END;
GO

-- Người sửa: nhidh
-- Ngày tạo: 23-09-2026
-- Nội dung: Điều chỉnh sắp xếp các phiếu theo ngày tạo mới nhất và người đề nghị
CREATE OR ALTER PROCEDURE [dbo].[sp_DM_QUANLYTHANHTOANTAMUNG_GetListPaging]
    @iTuNgay DATETIME,
    @iDenNgay DATETIME,
    @iTextSearch NVARCHAR(4000),
	@iUsername NVARCHAR(200) = NULL,
	@iIsDuyet BIT = 0,
    @iPageIndex INT,
    @iRowsPerPage INT,
    @oTotalRow BIGINT OUTPUT,
	@iTrangThaiDuyet bit,
    @iNguoiYeuCauId UNIQUEIDENTIFIER =0x0,
	@iDuAnId	UNIQUEIDENTIFIER = NULL,
	@iTrangThaiThuHoi INT = NULL,
	@oTongTienThanhToan VARCHAR(256) OUTPUT
AS
BEGIN
	DECLARE @UserNameId UNIQUEIDENTIFIER
	DECLARE @IsKeToan BIT
	SELECT 
		@UserNameId = Id,
		@IsKeToan = IsTaiKhoanKeToan
	FROM dbo.TAIKHOAN 
	WHERE UserName = @iUsername

    SET NOCOUNT ON;
	-- 12/12/2026 P0-3: «Xem phiếu của mọi người» = chức năng SYS_MENU taichinh_xemmoiphongcontroller (admin phân công ở /VaiTro), trước so tên tài khoản viết cứng (hieutc)
	DECLARE @XemMoiPhieu bit = CASE WHEN dbo.fn_HT_QuyenHieuLuc_Ma(@iUsername, 'taichinh_xemmoiphongcontroller') & 1 = 1 THEN 1 ELSE 0 END;

          ;WITH ThanhPhan AS (
            SELECT tpct.LienKetId AS QUANLYTHANHTOANTAMUNGId,
                   STRING_AGG(tk.Ten, ', ') AS ThanhPhanDiCongTac
            FROM DM_QUANLYTHANHTOANTAMUNG_THANHPHANCONGTAC tpct
            INNER JOIN TAIKHOAN tk ON tk.Id = tpct.NguoiCongTacId
            GROUP BY tpct.LienKetId
        ), Data AS (
		SELECT
			QLTTTU.Id,
            QLTTTU.SoTienThanhToanTamUng,
            QLTTTU.SoTienThanhToanTamUng_Chu,
            FORMAT(QLTTTU.NgayTao,'dd/MM/yyyy') AS NgayTaoTest,
            QLTTTU.NgayTao,
            QLTTTU.LyDo,
            QLTTTU.SoTienThanhToanTamUngDeNghi,
			ISNULL(taikhoan.HoLot,'') +' ' +ISNULL(taikhoan.Ten,'') AS NguoiDeNghi,
            phongban.TenGoi AS PhongBan,
            CASE WHEN QLTTTU.TongGiamDocId IS NOT NULL THEN CAST(1 AS BIT) ELSE CAST(0 AS BIT) END AS checkTongGiamDocDuyet,
            CASE WHEN QLTTTU.KeToanId IS NOT NULL     THEN CAST(1 AS BIT) ELSE CAST(0 AS BIT) END AS checkKeToanDuyet,
            CASE WHEN QLTTTU.TruongPhongId IS NOT NULL THEN CAST(1 AS BIT) ELSE CAST(0 AS BIT) END AS checkTruongPhongDuyet, 
            tp.ThanhPhanDiCongTac,
			(
				SELECT 
					ISNULL(TK.HoLot,'') + ' ' 
					+ ISNULL(TK.Ten,'')
				FROM dbo.TAIKHOAN TK
				WHERE TK.Id = QLTTTU.NguoiXacNhanId
			) AS NguoiDangXuLy,
			DA.TenDuAn AS DuAn,
			CASE
				WHEN QLTTTU.TrangThaiThuHoiId = 0 THEN N'Chưa thu hồi'
				WHEN QLTTTU.TrangThaiThuHoiId = 1 THEN N'Đã thu hồi'
			END AS TrangThaiThuHoi,
			QLTTTU.TrangThaiThuHoiId,
			CASE
				WHEN QLTTTU.TruongPhongId IS NULL THEN N'Chờ trưởng phòng duyệt'
				WHEN QLTTTU.TongGiamDocId IS NULL THEN N'Chờ tổng giám đốc duyệt'
				WHEN QLTTTU.KeToanId IS NULL THEN N'Chờ kế toán duyệt'
				ELSE N'Đã xử lý'
			END AS TrangThaiDuyet,
			CASE
				WHEN QLTTTU.IsDuyet = 1 THEN N'class="btn btn-outline-success btn-sm btn-flat" style="color: green; border-color: green; background-color: transparent;"'
				ELSE N'class="btn btn-outline-danger btn-sm btn-flat" style="color: red; border-color: red; background-color: transparent;"'
			END AS TrangThaiDuyetColor,
			QLTTTU.IsDuyet,
			CONCAT(TK_TP.HoLot, ' ', TK_TP.Ten) AS TruongPhong_HoTen,
			CONCAT(TK_CEO.HoLot, ' ', TK_CEO.Ten) AS TongGiamDoc_HoTen,
			CONCAT(TK_KT.HoLot, ' ', TK_KT.Ten) AS KeToan_HoTen
        FROM DM_QUANLYTHANHTOANTAMUNG QLTTTU
        LEFT JOIN TAIKHOAN taikhoan ON taikhoan.UserName = QLTTTU.NguoiDeNghi AND taikhoan.IsDeleted = 0 AND taikhoan.IsActived = 1
        LEFT JOIN DM_PHONGBAN phongban ON phongban.Id = taikhoan.PhongBanId
        LEFT JOIN ThanhPhan tp ON tp.QUANLYTHANHTOANTAMUNGId = QLTTTU.Id
		JOIN dbo.DUAN_QUANLYDUAN DA ON
			DA.Id = QLTTTU. DuAnId
			AND DA.IsDeleted = 0
		-- Lấy tên trưởng phòng duyệt
		LEFT JOIN dbo.TAIKHOAN TK_TP
			ON QLTTTU.TruongPhongId = TK_TP.Id
			AND TK_TP.IsDeleted = 0
			AND TK_TP.IsActived = 1
		-- Lấy tên tổng giám đốc duyệt
		LEFT JOIN dbo.TAIKHOAN TK_CEO
			ON QLTTTU.TongGiamDocId = TK_CEO.Id
			AND TK_CEO.IsDeleted = 0
			AND TK_CEO.IsActived = 1
		-- Lấy tên kế toán duyệt
		LEFT JOIN dbo.TAIKHOAN TK_KT
			ON QLTTTU.KeToanId = TK_KT.Id
			AND TK_KT.IsDeleted = 0
			AND TK_KT.IsActived = 1
        WHERE QLTTTU.IsDeleted = 0
        AND (
            @iTuNgay IS NULL OR DATEDIFF(DAY,QLTTTU.NgayTao,@iTuNgay) <= 0 
        )
        AND (
            @iDenNgay IS NULL OR DATEDIFF(DAY,@iDenNgay,QLTTTU.NgayTao) <= 0
        )
		AND (
		@iTrangThaiDuyet is null or @iTrangThaiDuyet = QLTTTU.IsDuyet
		)
        AND
            (
               @iNguoiYeuCauId = 0x0 OR QLTTTU.Id IN
               (
                    SELECT T.Id
                    FROM DM_QUANLYTHANHTOANTAMUNG T
                    INNER JOIN TAIKHOAN tk on T.NguoiDeNghi = Tk.UserName
                    AND T.isDeleted = 0
                    WHERE tk.Id = @iNguoiYeuCauId
               )
            )
		AND (
            @UserNameId IN (
                SELECT TOP 1 L.NguoiNhanId
                FROM DM_QUANLYTHANHTOANTAMUNG_LICHSU L
                WHERE L.NguoiNhanId = @UserNameId 
					AND L.QuanLyThanhToanTamUngId = QLTTTU.Id
                ORDER BY L.NgayTao DESC
            )
            OR QLTTTU.NguoiXacNhanId = @UserNameId
            OR QLTTTU.NguoiDeNghi = @iUsername 
            OR QLTTTU.KeToanId = @UserNameId 
            OR QLTTTU.TongGiamDocId = @UserNameId
            OR QLTTTU.TruongPhongId = @UserNameId
			-- Kế toán thấy hết các phiếu
			OR @IsKeToan = 1
			-- Anh Hiếu thấy hết phiếu
			OR @XemMoiPhieu = 1   -- 12/12/2026 P0-3: trước so tên tài khoản viết cứng (hieutc)
          )
		 AND (
			@iDuAnId IS NULL
			OR QLTTTU.DuAnId = @iDuAnId
		 )
		 AND (
			@iTrangThaiThuHoi IS NULL
			OR QLTTTU.TrangThaiThuHoiId = @iTrangThaiThuHoi
		  )
		)
		SELECT * 
		INTO #TEMP
		FROM Data DL
		WHERE 
			@iTextSearch IS NULL 
			OR @iTextSearch = '' 
			OR DL.LyDo LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI
			OR DL.NguoiDeNghi LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI
			OR DL.PhongBan LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI
			OR DL.ThanhPhanDiCongTac LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI
			OR DL.DuAn LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI
        
    SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);
	SET @oTongTienThanhToan = ISNULL(
							FORMAT(
								(SELECT SUM(ISNULL(SoTienThanhToanTamUng, 0)) FROM #TEMP)
								, 'N0', 'vi-VN')
							, 0)

    SELECT *
    FROM #TEMP
    ORDER BY NgayTao DESC, NguoiDeNghi
    OFFSET @iPageIndex * @iRowsPerPage ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;
    DROP TABLE #TEMP;
END;
GO

-- =============================================
-- Author:		LÊ VIỆT THẮNG
-- Create date: 05-09-2025
-- Description: LẤY DANH SÁCH NHÂN SỰ CHẤM CÔNG

-- Author:		nhidh
-- Update date: 12-10-2026
-- Description: Điều chỉnh điều kiện chỉ xem được dữ liệu của chính mình và nhân sự mình quản lý
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_QUANLYCHAMCONG_GetListPaging]
	@iDonViId		UNIQUEIDENTIFIER = NULL,
	@iPhongBanId	UNIQUEIDENTIFIER = NULL,
	@iUserId		UNIQUEIDENTIFIER = 0x0, --USER ĐƯỢC SỬ DỤNG ĐỂ TƯƠNG TÁC LẤY DỮ LIỆU
	@iCaLamViecId	UNIQUEIDENTIFIER = NULL, --ID THAM CHIẾU TRONG BẢNG DM_CALAMVIEC
	@iTuNgay		DATETIME = NULL,
	@iDenNgay		DATETIME = NULL,
	@iTextSearch	NVARCHAR(4000) = '',
	@iPageIndex		INT,
	@iRowsPerPage	INT,
	@oTotalRow		BIGINT OUTPUT
AS
BEGIN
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
				OR dbo.fn_HT_QuyenHieuLuc_Ma(TK.UserName, 'quanly_xemtatcacontroller') & 1 = 1   -- 12/12/2026 P0-3: «Quản lý · Xem toàn bộ nhân viên / đơn vị» (admin phân công), trước viết cứng 'hieutc'
			)
	)
	BEGIN
		SET @IsAll = 1;
	END;

	SELECT
			DL.Id,
            caLamViec.TenCa AS CaLamViec,
			DL.NgayThang,
			nhanVien_TK.MaNV AS MaNV,
			CONCAT_WS(' ',nhanVien_TK.HoLot, nhanVien_TK.Ten) AS HoTen,
			nhanVien_TK.NgaySinh,
			DL.GhiChu,
			DL.GioVao,
			DL.GioRa
	INTO #TEMP
	FROM dbo.CHAMCONG DL
	LEFT JOIN dbo.DM_CALAMVIEC caLamViec ON DL.CaLamViecId = caLamViec.Id AND caLamViec.IsDeleted = 0
	LEFT JOIN dbo.TAIKHOAN nhanVien_TK ON DL.NhanVienId = nhanVien_TK.Id AND nhanVien_TK.IsDeleted = 0
	WHERE DL.IsDeleted = 0
	AND
	(
		-- 1. CEO và HIEUTC xem tất cả
		@IsAll = 1

		-- 2. Dữ liệu của chính user đang đăng nhập
		OR DL.NhanVienId = @iUserId

		-- 3. Dữ liệu của nhân sự do user quản lý trực tiếp
		OR nhanVien_TK.NguoiQuanLyId = @iUserId

		-- 4. Dữ liệu của nhân sự do user quản lý qua phân quyền (TAIKHOAN_NGUOIQUANLY)
		OR EXISTS
		(
			SELECT 1
			FROM dbo.TAIKHOAN_NGUOIQUANLY QL
			WHERE QL.TaiKhoanId = DL.NhanVienId
			  AND QL.NguoiQuanLyId = @iUserId
			  AND ISNULL(QL.IsDeleted, 0) = 0
		)
	)
	AND
	(
		ISNULL(@iCaLamViecId, 0x0) = 0x0
		OR DL.CaLamViecId = @iCaLamViecId
	)
	AND
	(
		@iTuNgay IS NULL
		OR DATEDIFF(DAY, @iTuNgay, DL.NgayThang) >= 0
	)
	AND
	(
		@iDenNgay IS NULL
		OR DATEDIFF(DAY, DL.NgayThang, @iDenNgay) >= 0
	)
	AND
    (
		ISNULL(@iTextSearch, '') = ''
		OR nhanVien_TK.MaNV LIKE (N'%'+@iTextSearch+'%') COLLATE Latin1_General_CI_AI
		OR CONCAT_WS(' ',nhanVien_TK.HoLot, nhanVien_TK.Ten) LIKE (N'%'+@iTextSearch+'%') COLLATE Latin1_General_CI_AI
	)
	AND
	(
		ISNULL(@iDonViId, 0x0) = 0x0
		OR nhanVien_TK.DonViId = @iDonViId
	)
	AND
	(
		ISNULL(@iPhongBanId, 0x0) = 0x0
		OR nhanVien_TK.PhongBanId = @iPhongBanId
	)

	SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP)

	SELECT DL.*
	FROM #TEMP DL
	ORDER BY DL.NgayThang DESC, DL.CaLamViec
	OFFSET @iPageIndex * @iRowsPerPage ROWS
	FETCH NEXT @iRowsPerPage ROWS ONLY

	DROP TABLE #TEMP;

END
GO

-- =============================================
-- Author:		nhidh
-- Create date: 12-10-2026
-- Description:	Lấy danh sách đơn vị mà nhân sự mình quản lý
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_DM_DONVI_GetAllForCombobox_QuanLy]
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
				OR dbo.fn_HT_QuyenHieuLuc_Ma(TK.UserName, 'quanly_xemtatcacontroller') & 1 = 1   -- 12/12/2026 P0-3: «Quản lý · Xem toàn bộ nhân viên / đơn vị» (admin phân công), trước viết cứng 'hieutc'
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

-- =============================================
-- Author:		nhidh
-- Create date: 12-10-2026
-- Description:	Lấy danh sách phòng ban của user và nhân sự thuộc quyền quản lý
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_DM_PHONGBAN_GetAllForCombobox_QuanLy]
	@iDonViId	UNIQUEIDENTIFIER = NULL,
	@iUserId	UNIQUEIDENTIFIER = NULL
AS
BEGIN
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
				OR dbo.fn_HT_QuyenHieuLuc_Ma(TK.UserName, 'quanly_xemtatcacontroller') & 1 = 1   -- 12/12/2026 P0-3: «Quản lý · Xem toàn bộ nhân viên / đơn vị» (admin phân công), trước viết cứng 'hieutc'
			)
	)
	BEGIN
		SET @IsAll = 1;
	END;

	SELECT DISTINCT
		LOWER(CAST(PB.Id AS NVARCHAR(50))) AS [Value],
		PB.TenGoi AS [Text]
	FROM dbo.DM_PHONGBAN PB
	WHERE ISNULL(PB.IsDeleted, 0) = 0
	  AND ISNULL(PB.IsActived, 1) = 1
	  AND (
			ISNULL(@iDonViId, 0x0) = 0x0
			OR PB.DonViId = @iDonViId
	  )
	  AND (
			-- 1. CEO và HIEUTC xem tất cả
			@IsAll = 1

			-- Các trường hợp theo nhân sự
			OR EXISTS (
				SELECT 1
				FROM dbo.TAIKHOAN TK
				WHERE TK.PhongBanId = PB.Id
				  AND ISNULL(TK.IsDeleted, 0) = 0
				  AND ISNULL(TK.IsActived, 1) = 1
				  AND (
						-- 2. Phòng ban của chính user
						TK.Id = @iUserId

						-- 3. Phòng ban của nhân sự được quản lý trực tiếp
						OR TK.NguoiQuanLyId = @iUserId

						-- 4. Phòng ban của nhân sự được phân quyền quản lý
						OR EXISTS (
							SELECT 1
							FROM dbo.TAIKHOAN_NGUOIQUANLY QL
							WHERE QL.TaiKhoanId = TK.Id
							  AND QL.NguoiQuanLyId = @iUserId
							  AND ISNULL(QL.IsDeleted, 0) = 0
						)
				  )
			)
	  )
	ORDER BY PB.TenGoi;
END
GO

-- =============================================
-- Author:		nhidh
-- Create date: 12-10-2026
-- Description:	Lấy danh sách tài khoản được quản lý (CEO, hieutc thấy tất cả; user thường thấy chính mình và cấp dưới quản lý)
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_TAIKHOAN_GetListQuanLy]
	@iDonViId		UNIQUEIDENTIFIER = NULL,
	@iPhongBanId	UNIQUEIDENTIFIER = NULL,
	@iUserId		UNIQUEIDENTIFIER = 0x0, --USER ĐƯỢC SỬ DỤNG ĐỂ TƯƠNG TÁC LẤY DỮ LIỆU
	@iTextSearch	NVARCHAR(4000) = '',
	@iPageIndex		INT = 0,
	@iRowsPerPage	INT = 20,
	@oTotalRow		BIGINT OUTPUT
AS
BEGIN
	SET NOCOUNT ON;

	-- Kiểm tra quyền CEO hoặc hieutc xem tất cả
	DECLARE @IsAll BIT = 0;
	IF EXISTS (
		SELECT 1
		FROM dbo.TAIKHOAN TK
		WHERE TK.Id = @iUserId
			AND TK.IsDeleted = 0
			AND TK.IsActived = 1
			AND (
				LOWER(LTRIM(RTRIM(TK.UserName))) = 'ceo'
				OR dbo.fn_HT_QuyenHieuLuc_Ma(TK.UserName, 'quanly_xemtatcacontroller') & 1 = 1   -- 12/12/2026 P0-3: «Quản lý · Xem toàn bộ nhân viên / đơn vị» (admin phân công), trước viết cứng 'hieutc'
			)
	)
	BEGIN
		SET @IsAll = 1;
	END;

	SELECT
		TK.Id,
		TK.MaNV,
		TK.UserName,
		TK.VaiTroId,
		TK.SoDienThoai,
		TK.Email,
		TK.HoLot,
		TK.Ten,
		TK.NgaySinh,
		TK.GioiTinh,
		TK.AnhDaiDien,
		TK.NgaySua,
		TK.NgayTao,

		VT.TenGoi AS VaiTro,
		TK.DonViId,
		ISNULL(DV.TenGoi + ' ' + DV.NguoiLienHe, DV.TenGoi) AS DonVi,
		TK.PhongBanId,
		PB.TenGoi AS PhongBan,
		TK.NguoiQuanLyId,
		ISNULL(NQL.HoLot + ' ' + NQL.Ten, NQL.Ten) AS NguoiQuanLy,

		TK.TinhId,
		TK.HuyenId,
		TK.XaId,

		TK.LoaiTaiKhoanId,
		LTK.TenGoi AS LoaiTaiKhoan,
		TK.ChucVuID,
		CV.TenChucVu AS TenChucVu,
		TK.IsActived


	INTO #TEMP
	FROM dbo.TAIKHOAN TK
		LEFT JOIN dbo.VAITRO VT
			ON TK.VaiTroId = VT.Id AND VT.IsDeleted = 0

		LEFT JOIN dbo.DM_DONVI DV
			ON TK.DonViId = DV.Id AND DV.IsDeleted = 0

		LEFT JOIN dbo.DM_PHONGBAN PB
			ON TK.PhongBanId = PB.Id AND PB.IsDeleted = 0

		LEFT JOIN dbo.TAIKHOAN NQL
			ON TK.NguoiQuanLyId = NQL.Id AND NQL.IsDeleted = 0

		LEFT JOIN dbo.DM_CHUCVU CV
			ON TK.ChucVuID = CV.Id AND CV.IsDeleted = 0

		LEFT JOIN dbo.DM_LOAITAIKHOAN LTK
			ON TK.LoaiTaiKhoanId = LTK.Id AND LTK.IsDeleted = 0

	WHERE TK.IsDeleted = 0
		AND TK.IsActived = 1
		AND
		(
			-- 1. CEO và HIEUTC xem tất cả
			@IsAll = 1

			-- 2. Chính tài khoản hiện tại
			OR TK.Id = @iUserId

			-- 3. Nhân sự do user quản lý trực tiếp
			OR TK.NguoiQuanLyId = @iUserId

			-- 4. Nhân sự do user quản lý qua phân quyền ủy quyền (TAIKHOAN_NGUOIQUANLY)
			OR EXISTS
			(
				SELECT 1
				FROM dbo.TAIKHOAN_NGUOIQUANLY QL
				WHERE QL.TaiKhoanId = TK.Id
				  AND QL.NguoiQuanLyId = @iUserId
				  AND ISNULL(QL.IsDeleted, 0) = 0
			)
		)
		AND
		(
			ISNULL(@iDonViId, 0x0) = 0x0
			OR TK.DonViId = @iDonViId
		)
		AND
		(
			ISNULL(@iPhongBanId, 0x0) = 0x0
			OR TK.PhongBanId = @iPhongBanId
		)
		AND
		(
			ISNULL(@iTextSearch, '') = ''
			OR TK.UserName LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI
			OR TK.MaNV LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI
			OR CONCAT_WS(' ', TK.HoLot, TK.Ten) LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI
			OR TK.SoDienThoai LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI
			OR TK.Email LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI
		)

	-- Tổng số dòng
	SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);

	-- Phân trang & sắp xếp
	SELECT *
	FROM #TEMP
	ORDER BY Ten ASC, HoLot ASC
	OFFSET @iPageIndex * @iRowsPerPage ROWS
	FETCH NEXT @iRowsPerPage ROWS ONLY;

	DROP TABLE #TEMP;
END
GO
