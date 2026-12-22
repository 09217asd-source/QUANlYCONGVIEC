USE [QUANLYDUAN_2024_DEV]
GO
/****** Object:  StoredProcedure [dbo].[sp_DM_QUANLYTAMUNG_GetListPaging]    Script Date: 24/09/2026 8:20:26 am ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- Người tạo: Lê Việt Thắng
-- Ngày tạo: 02/10/2025
-- Nội dung: Lấy thông tin phiếu tạm ứng

-- Người sửa: nhidh
-- Ngày tạo: 23-09-2026
-- Nội dung: Điều chỉnh sắp xếp các phiếu theo ngày tạo mới nhất và người đề nghị
ALTER PROCEDURE [dbo].[sp_DM_QUANLYTAMUNG_GetListPaging]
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
			OR @iUsername LIKE 'hieutc'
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
            DL.LyDo LIKE N'%' + @iTextSearch + '%' OR
            DL.NguoiYeuCau LIKE N'%' + @iTextSearch + '%' OR
            DL.PhongBan LIKE N'%' + @iTextSearch + '%' OR
			DL.NguoiDangXuLy LIKE N'%' + @iTextSearch + '%' OR
			DL.ThanhPhanDiCongTac LIKE N'%' + @iTextSearch + '%' OR
			DL.DuAn LIKE N'%' + @iTextSearch + '%'
       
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

