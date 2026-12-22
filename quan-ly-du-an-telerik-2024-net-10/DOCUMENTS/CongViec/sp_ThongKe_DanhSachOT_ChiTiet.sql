-- ================================================
-- Template generated from Template Explorer using:
-- Create Procedure (New Menu).SQL
--
-- Use the Specify Values for Template Parameters 
-- command (Ctrl-Shift-M) to fill in the parameter 
-- values below.
--
-- This block of comments will not be included in
-- the definition of the procedure.
-- ================================================
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Author:		nhidh
-- Create date: 03-09-2026
-- Description:	Lấy danh sách công việc OT
-- =============================================
alter PROCEDURE sp_ThongKe_DanhSachOT_ChiTiet_Export
	-- Add the parameters for the stored procedure here
	@iDonViId               UNIQUEIDENTIFIER = NULL,
    @iPhongBanId    UNIQUEIDENTIFIER = NULL,
    @iNhanSuId              UNIQUEIDENTIFIER = NULL,
    @iDuAnId                UNIQUEIDENTIFIER = NULL,
    @iTuNgay                DATETIME = NULL,
    @iDenNgay               DATETIME = NULL,
    @iTextSearch    NVARCHAR(4000) = NULL,
    @iPageIndex             INT = 0,
    @iRowsPerPage   INT = 20,
    @oTotalRow              BIGINT OUTPUT
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
	SET DATEFIRST 1; -- Thứ 2 = 1, Thứ 7 = 6, Chủ nhật = 7

        ;WITH TempOT AS
        (
                -- 1) Công việc con OT
                SELECT
                        CT.Id,
                        CT.CongViecId,
                        CV.DuAnId,
                        CV.TenCongViec,
                        CT.TenCongViecCon,
                        CT.SoGioCong,
                        CT.NgayHoanThanh,
                        CT.LyDoOT,
                        CT.NguoiTao
                FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
                JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = CT.CongViecId
                WHERE CT.IsOT = 1
                        AND ISNULL(CV.IsDeleted, 0) = 0
                        AND ISNULL(CT.IsDeleted, 0) = 0

                UNION ALL

                -- 2) Công việc test / lỗi OT
                SELECT
                        L.Id,
                        L.CongViecId,
                        CV.DuAnId,
                        CV.TenCongViec,
                        N'[Test] - ' + L.TenGoi AS TenCongViecCon,
                        L.SoGioTest AS SoGioCong,
                        L.NgayTest AS NgayHoanThanh,
                        L.LyDoOT,
                        L.NguoiTao
                FROM dbo.DUAN_QUANLYCONGVIEC_LOI L
                JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = L.CongViecId
                WHERE L.IsOT = 1
                        AND ISNULL(CV.IsDeleted, 0) = 0
                        AND ISNULL(L.IsDeleted, 0) = 0
        )
        SELECT
                ROW_NUMBER() OVER (ORDER BY PB.TenGoi, TK.HoLot, TK.Ten, T.NgayHoanThanh ASC) AS STT,
                PB.TenGoi AS PhongBan,
                ISNULL(DA.TenDuAn, N'') AS DuAn,
                ISNULL(CONCAT(TK.HoLot, ' ', TK.Ten), TK.Ten) AS NguoiThucHien,
                T.TenCongViec AS CongViecChinh,
                T.TenCongViecCon AS NoiDungChiTiet,
                FORMAT(T.NgayHoanThanh, 'dd/MM/yyyy') AS NgayOT,
                CASE
                        WHEN DATEPART(dw, T.NgayHoanThanh) NOT IN (6, 7) THEN T.SoGioCong
                        ELSE NULL
                END AS OTNgayThuong,
                CASE
                        WHEN DATEPART(dw, T.NgayHoanThanh) IN (6, 7) THEN T.SoGioCong
                        ELSE NULL
                END AS OTCuoiTuan,
                T.LyDoOT
        INTO #TEMP
        FROM TempOT T
        LEFT JOIN dbo.DUAN_QUANLYDUAN DA ON DA.Id = T.DuAnId AND ISNULL(DA.IsDeleted, 0) = 0
        LEFT JOIN dbo.TAIKHOAN TK ON TK.UserName = T.NguoiTao AND ISNULL(TK.IsDeleted, 0) = 0
        LEFT JOIN dbo.DM_PHONGBAN PB ON PB.Id = TK.PhongBanId AND ISNULL(PB.IsDeleted, 0) = 0
        WHERE (@iDonViId IS NULL OR TK.DonViId = @iDonViId)
                AND (@iPhongBanId IS NULL OR TK.PhongBanId = @iPhongBanId)
                AND (@iNhanSuId IS NULL OR TK.Id = @iNhanSuId)
                AND (@iDuAnId IS NULL OR T.DuAnId = @iDuAnId)
                AND (@iTuNgay IS NULL OR DATEDIFF(DAY, @iTuNgay, T.NgayHoanThanh) >= 0)
                AND (@iDenNgay IS NULL OR DATEDIFF(DAY, T.NgayHoanThanh, @iDenNgay) >= 0)
                AND (
                        ISNULL(@iTextSearch, N'') = N''
                        OR T.TenCongViec LIKE N'%' + @iTextSearch + N'%'
                        OR T.TenCongViecCon LIKE N'%' + @iTextSearch + N'%'
                        OR DA.TenDuAn LIKE N'%' + @iTextSearch + N'%'
                        OR TK.HoLot LIKE N'%' + @iTextSearch + N'%'
                        OR TK.Ten LIKE N'%' + @iTextSearch + N'%'
                );

        SELECT @oTotalRow = COUNT(1) FROM #TEMP;

        IF @iRowsPerPage = -1
                SELECT
                        STT,
                        PhongBan,
                        DuAn,
                        NguoiThucHien,
                        CongViecChinh,
                        NoiDungChiTiet,
                        NgayOT,
                        OTNgayThuong,
                        OTCuoiTuan,
                        LyDoOT
                FROM #TEMP
                ORDER BY STT ASC;
        ELSE
                SELECT
                        STT,
                        PhongBan,
                        DuAn,
                        NguoiThucHien,
                        CongViecChinh,
                        NoiDungChiTiet,
                        NgayOT,
                        OTNgayThuong,
                        OTCuoiTuan,
                        LyDoOT
                FROM #TEMP
                ORDER BY STT ASC
                OFFSET (@iPageIndex * @iRowsPerPage) ROWS
                FETCH NEXT @iRowsPerPage ROWS ONLY;

        DROP TABLE IF EXISTS #TEMP;
END
GO
