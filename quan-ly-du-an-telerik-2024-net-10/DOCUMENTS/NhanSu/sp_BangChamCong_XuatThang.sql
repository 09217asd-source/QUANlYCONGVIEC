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
-- Create date: 23-11-2026
-- Description:	Lấy danh sách chấm công
-- =============================================
CREATE PROCEDURE sp_BangChamCong_XuatThang
	-- Add the parameters for the stored procedure here
	@Thang INT,
    @Nam INT,
    @DonViId UNIQUEIDENTIFIER = '06F58867-F9A1-4F3D-84A9-7C78352ED824',
    @TrangThaiDuyetId INT = 2 -- 2: Đã duyệt (truyền NULL nếu muốn lấy mọi trạng thái)
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
	DECLARE @DauThang DATE = DATEFROMPARTS(@Nam, @Thang, 1);
    DECLARE @CuoiThang DATE = EOMONTH(@DauThang);
    ;WITH DayNums AS (
        SELECT 0 AS n
        UNION ALL
        SELECT n + 1 FROM DayNums WHERE n < 100
    ),
    DonNghiHopLe AS (
        SELECT
            tk.NhanSuId,
            CAST(np.TuNgay AS DATE) AS TuNgay,
            CAST(np.DenNgay AS DATE) AS DenNgay,
            lp.TenGoi AS LoaiPhep,
            np.GioHuongLuong,
            np.GioKhongHuongLuong
        FROM dbo.NS_NGHIPHEP np
        INNER JOIN dbo.DM_LOAIPHEP lp
            ON lp.Id = np.LoaiPhepId
           AND lp.IsDeleted = 0
           AND lp.IsActived = 1
        INNER JOIN dbo.V_TAIKHOAN_NHANSU tk
            ON tk.TaiKhoanId = np.UserId
        WHERE np.IsDeleted = 0
          AND np.IsActived = 1
          AND (@TrangThaiDuyetId IS NULL OR np.TrangThaiDuyetId = @TrangThaiDuyetId)
          AND CAST(np.TuNgay AS DATE) <= @CuoiThang
          AND CAST(np.DenNgay AS DATE) >= @DauThang
    ),
    TachTungNgay AS (
        SELECT
            d.NhanSuId,
            DATEADD(DAY, n.n, d.TuNgay) AS NgayNghi,
            d.LoaiPhep,
            d.GioHuongLuong,
            d.GioKhongHuongLuong,
            ROW_NUMBER() OVER (
                PARTITION BY d.NhanSuId, d.TuNgay, d.DenNgay
                ORDER BY DATEADD(DAY, n.n, d.TuNgay)
            ) AS SttNgayTrongDon
        FROM DonNghiHopLe d
        INNER JOIN DayNums n
            ON DATEADD(DAY, n.n, d.TuNgay) <= d.DenNgay
        -- Bỏ qua Thứ 7 & Chủ Nhật
        WHERE ((DATEPART(WEEKDAY, DATEADD(DAY, n.n, d.TuNgay)) + @@DATEFIRST - 2) % 7) NOT IN (5, 6)
    ),
    NghiTrongThang AS (
        SELECT
            NhanSuId,
            DAY(NgayNghi) AS NgayTrongThang,
            CASE
                WHEN LoaiPhep IN (N'Cưới', N'Ma chay') THEN N'CĐ'
                WHEN GioHuongLuong >= SttNgayTrongDon * 8 THEN N'PN'
                WHEN GioHuongLuong > (SttNgayTrongDon - 1) * 8 THEN N'PN/2'
                WHEN GioKhongHuongLuong > 0 AND (GioHuongLuong + GioKhongHuongLuong) >= SttNgayTrongDon * 8 THEN N'KL'
                WHEN GioKhongHuongLuong > 0 THEN N'KL/2'
                ELSE N'KL'
            END AS KyHieu
        FROM TachTungNgay
        WHERE NgayNghi BETWEEN @DauThang AND @CuoiThang
    ),
    NghiGopNgay AS (
        SELECT
            NhanSuId,
            NgayTrongThang,
            STRING_AGG(KyHieu, N', ') AS KyHieu
        FROM NghiTrongThang
        GROUP BY NhanSuId, NgayTrongThang
    ),
    NhanSu AS (
        SELECT
            ns.Id AS NhanSuId,
            pb.TenGoi AS PhongBan,
            ns.HoTen,
            cv.TenChucVu,
            ROW_NUMBER() OVER (
                ORDER BY
                    CASE WHEN ns.PhongBanId = 'D7C3DB54-F4E5-4319-BD17-B40BC806F3EE' THEN 1 ELSE 0 END,
                    pb.TenGoi,
                    CASE
                        WHEN ns.Id IN (
                            'E5BD931D-4457-4C29-8A2C-843FA1C64B48', -- Từ Công Hiếu
                            'A1E14D4E-14D8-427F-B7B9-F7E0F4D2D6FE'  -- Trịnh Cao Sơn
                        ) THEN 0
                        ELSE 1
                    END,
                    ns.HoTen
            ) AS STT
        FROM dbo.thongtinnhansu ns
        LEFT JOIN dbo.dm_chucvu cv
            ON cv.Id = ns.ChucVuId AND cv.IsDeleted = 0 AND cv.IsActived = 1
        LEFT JOIN dbo.DM_PHONGBAN pb
            ON pb.Id = ns.PhongBanId AND pb.IsDeleted = 0 AND pb.IsActived = 1
        WHERE ns.IsDeleted = 0
          AND ns.IsActived = 1
          AND ns.DonViId = @DonViId
    )
    SELECT
        ns.STT,
        ns.PhongBan,
        ns.HoTen AS [Họ và tên],
        ns.TenChucVu AS [Chức vụ],
        MAX(CASE WHEN ng.NgayTrongThang = 1  THEN ng.KyHieu END) AS [1],
        MAX(CASE WHEN ng.NgayTrongThang = 2  THEN ng.KyHieu END) AS [2],
        MAX(CASE WHEN ng.NgayTrongThang = 3  THEN ng.KyHieu END) AS [3],
        MAX(CASE WHEN ng.NgayTrongThang = 4  THEN ng.KyHieu END) AS [4],
        MAX(CASE WHEN ng.NgayTrongThang = 5  THEN ng.KyHieu END) AS [5],
        MAX(CASE WHEN ng.NgayTrongThang = 6  THEN ng.KyHieu END) AS [6],
        MAX(CASE WHEN ng.NgayTrongThang = 7  THEN ng.KyHieu END) AS [7],
        MAX(CASE WHEN ng.NgayTrongThang = 8  THEN ng.KyHieu END) AS [8],
        MAX(CASE WHEN ng.NgayTrongThang = 9  THEN ng.KyHieu END) AS [9],
        MAX(CASE WHEN ng.NgayTrongThang = 10 THEN ng.KyHieu END) AS [10],
        MAX(CASE WHEN ng.NgayTrongThang = 11 THEN ng.KyHieu END) AS [11],
        MAX(CASE WHEN ng.NgayTrongThang = 12 THEN ng.KyHieu END) AS [12],
        MAX(CASE WHEN ng.NgayTrongThang = 13 THEN ng.KyHieu END) AS [13],
        MAX(CASE WHEN ng.NgayTrongThang = 14 THEN ng.KyHieu END) AS [14],
        MAX(CASE WHEN ng.NgayTrongThang = 15 THEN ng.KyHieu END) AS [15],
        MAX(CASE WHEN ng.NgayTrongThang = 16 THEN ng.KyHieu END) AS [16],
        MAX(CASE WHEN ng.NgayTrongThang = 17 THEN ng.KyHieu END) AS [17],
        MAX(CASE WHEN ng.NgayTrongThang = 18 THEN ng.KyHieu END) AS [18],
        MAX(CASE WHEN ng.NgayTrongThang = 19 THEN ng.KyHieu END) AS [19],
        MAX(CASE WHEN ng.NgayTrongThang = 20 THEN ng.KyHieu END) AS [20],
        MAX(CASE WHEN ng.NgayTrongThang = 21 THEN ng.KyHieu END) AS [21],
        MAX(CASE WHEN ng.NgayTrongThang = 22 THEN ng.KyHieu END) AS [22],
        MAX(CASE WHEN ng.NgayTrongThang = 23 THEN ng.KyHieu END) AS [23],
        MAX(CASE WHEN ng.NgayTrongThang = 24 THEN ng.KyHieu END) AS [24],
        MAX(CASE WHEN ng.NgayTrongThang = 25 THEN ng.KyHieu END) AS [25],
        MAX(CASE WHEN ng.NgayTrongThang = 26 THEN ng.KyHieu END) AS [26],
        MAX(CASE WHEN ng.NgayTrongThang = 27 THEN ng.KyHieu END) AS [27],
        MAX(CASE WHEN ng.NgayTrongThang = 28 THEN ng.KyHieu END) AS [28],
        MAX(CASE WHEN ng.NgayTrongThang = 29 THEN ng.KyHieu END) AS [29],
        MAX(CASE WHEN ng.NgayTrongThang = 30 THEN ng.KyHieu END) AS [30],
        MAX(CASE WHEN ng.NgayTrongThang = 31 THEN ng.KyHieu END) AS [31]
    FROM NhanSu ns
    LEFT JOIN NghiGopNgay ng
        ON ng.NhanSuId = ns.NhanSuId
    GROUP BY ns.STT, ns.PhongBan, ns.HoTen, ns.TenChucVu
    ORDER BY ns.STT
    OPTION (MAXRECURSION 120);
END
GO
