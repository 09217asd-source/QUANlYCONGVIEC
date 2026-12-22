/* 03/12/2026 — Dashboard portfolio / chi tiết dự án / danh sách lãnh đạo: TỔNG CHI theo dự án đọc từ nguồn dùng chung fn_DUAN_ChiPhiThucTe
   (như Lãi/lỗ + Điều hành). Bản cũ: scratchpad _saoluu_<tên>_0312.sql. */
CREATE OR ALTER PROCEDURE [dbo].[sp_DASHBOARD_GRID_PORTFOLIO_DUAN]
(
    @TuNgay DATETIME = NULL,
    @DenNgay DATETIME = NULL,
    @DuAnId UNIQUEIDENTIFIER = NULL,
    @GiaiDoanDuAnId UNIQUEIDENTIFIER = NULL
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @TuNgayData DATETIME = ISNULL(@TuNgay,'20000101');
    DECLARE @DenNgayData DATETIME = ISNULL(@DenNgay,'20991231');

    -- 03/12/2026: CHI = nguồn chi phí dùng chung fn_DUAN_ChiPhiThucTe (chi thực tế bằng tiền, chưa gồm lương phân bổ nội bộ) — trước đây chỉ cộng tạm ứng;
    -- THU = phiếu thu (TAICHINH_QUANLYTHU) như chi tiết dự án / danh sách lãnh đạo — trước đây lấy nhầm thanh toán tạm ứng.
    DECLARE @tuCP DATE = CASE WHEN @TuNgay IS NULL THEN '2020-01-01' ELSE CAST(@TuNgay AS DATE) END,
            @denCP DATE = CASE WHEN @DenNgay IS NULL OR @DenNgay > GETDATE() THEN CAST(GETDATE() AS DATE) ELSE CAST(@DenNgay AS DATE) END;
    SELECT DuAnId, SUM(SoTien) TongChi INTO #chiNguon FROM dbo.fn_DUAN_ChiPhiThucTe(@tuCP, @denCP) WHERE TinhVao = 1 GROUP BY DuAnId OPTION (MAXRECURSION 1000);

    ;WITH THU_DUAN AS
    (
        SELECT T.DuAnId, SUM(ISNULL(T.TongThu,0)) TongThu
        FROM dbo.TAICHINH_QUANLYTHU T
        WHERE ISNULL(T.IsDeleted,0)=0
        GROUP BY T.DuAnId
    ),
    CHI_DUAN AS
    (
        SELECT DuAnId, TongChi FROM #chiNguon
    )

    SELECT
        DA.Id,
        DA.MaDuAn,
        DA.TenDuAn,
        DA.ChuDauTu,
        GD.TenGoi TenGiaiDoan,

        DA.ThoiGianBatDau,
        DA.ThoiGianKetThuc,

        CAST(ISNULL(DA.TienDo,0) AS DECIMAL(18,2)) TienDo,
        CAST(ISNULL(DA.GiaTriHD,0) AS DECIMAL(18,2)) GiaTriHD,
        CAST(ISNULL(DA.TongDuToan,0) AS DECIMAL(18,2)) TongDuToan,

        CAST(ISNULL(DA.ChiPhiHoSo,0) AS DECIMAL(18,2)) ChiPhiHoSoDuKien,
        CAST(ISNULL(DA.ChiPhiTrienKhai,0) AS DECIMAL(18,2)) ChiPhiTrienKhaiDuKien,
        CAST(ISNULL(DA.ChiPhiCode,0) AS DECIMAL(18,2)) ChiPhiCodeDuKien,

        CAST(ISNULL(TD.TongThu,0) AS DECIMAL(18,2)) TongThuThucTe,
        CAST(ISNULL(CD.TongChi,0) AS DECIMAL(18,2)) TongChiThucTe,

        CAST(ISNULL(TD.TongThu,0) - ISNULL(CD.TongChi,0) AS DECIMAL(18,2)) LoiNhuanTamTinh,

        CAST(
            CASE
                WHEN ISNULL(DA.TongDuToan,0)=0 THEN 0
                ELSE (ISNULL(CD.TongChi,0)*100.0/DA.TongDuToan)
            END
        AS DECIMAL(18,2)) TyLeChiTrenDuToan,

        CASE
            WHEN ISNULL(CD.TongChi,0) > ISNULL(DA.TongDuToan,0)
                THEN N'Vượt dự toán'

            WHEN DA.ThoiGianKetThuc < GETDATE()
                 AND ISNULL(DA.TienDo,0) < 100
                THEN N'Quá hạn'

            WHEN ISNULL(CD.TongChi,0) >= ISNULL(DA.TongDuToan,0)*0.8
                THEN N'Gần vượt dự toán'

            ELSE N'Bình thường'
        END MucDoCanhBao

    FROM DUAN_QUANLYDUAN DA
    LEFT JOIN DM_GIAIDOANDUAN GD
        ON GD.Id=DA.GiaiDoanDuAnId
    LEFT JOIN THU_DUAN TD
        ON TD.DuAnId=DA.Id
    LEFT JOIN CHI_DUAN CD
        ON CD.DuAnId=DA.Id

    WHERE ISNULL(DA.IsDeleted,0)=0
      AND (@DuAnId IS NULL OR DA.Id=@DuAnId)
      AND (@GiaiDoanDuAnId IS NULL OR DA.GiaiDoanDuAnId=@GiaiDoanDuAnId)

    ORDER BY CD.TongChi DESC, DA.NgayTao DESC

END
GO
CREATE OR ALTER PROCEDURE [dbo].[sp_DASHBOARD_DUAN_CHITIET]
(
    @DuAnId UNIQUEIDENTIFIER
)
AS
BEGIN
    SET NOCOUNT ON;

    -- 03/12/2026: CHI = nguồn chi phí dùng chung fn_DUAN_ChiPhiThucTe (trước đây chỉ phiếu chi)
    DECLARE @homNay DATE = CAST(GETDATE() AS DATE);
    SELECT DuAnId, SUM(SoTien) TongChi INTO #chiNguon FROM dbo.fn_DUAN_ChiPhiThucTe('2020-01-01', @homNay) WHERE TinhVao = 1 AND DuAnId = @DuAnId GROUP BY DuAnId OPTION (MAXRECURSION 1000);

    ;WITH THU_DUAN AS
    (
        SELECT DuAnId, SUM(ISNULL(TongThu, 0)) AS TongThu
        FROM dbo.TAICHINH_QUANLYTHU
        WHERE ISNULL(IsDeleted, 0) = 0
          AND DuAnId = @DuAnId
        GROUP BY DuAnId
    ),
    CHI_DUAN AS
    (
        SELECT DuAnId, TongChi FROM #chiNguon
    )
    SELECT
        DA.Id,
        DA.MaDuAn,
        DA.TenDuAn,
        DA.ChuDauTu,
        DA.GiaiDoanDuAnId,
        GD.TenGoi AS TenGiaiDoan,
        DA.ThoiGianBatDau,
        DA.ThoiGianKetThuc,
        DA.NgayBatDau,
        DA.NgayBanGiao,
        ISNULL(DA.TienDo, 0) AS TienDo,
        ISNULL(DA.GiaTriHD, 0) AS GiaTriHD,
        ISNULL(DA.TongDuToan, 0) AS TongDuToan,
        ISNULL(DA.ChiPhiHoSo, 0) AS ChiPhiHoSo,
        ISNULL(DA.ChiPhiTrienKhai, 0) AS ChiPhiTrienKhai,
        ISNULL(DA.ChiPhiCode, 0) AS ChiPhiCode,
        ISNULL(TD.TongThu, 0) AS TongThu,
        ISNULL(CD.TongChi, 0) AS TongChi,
        ISNULL(TD.TongThu, 0) - ISNULL(CD.TongChi, 0) AS ChenhLech
    FROM dbo.DUAN_QUANLYDUAN DA
    LEFT JOIN dbo.DM_GIAIDOANDUAN GD ON GD.Id = DA.GiaiDoanDuAnId
    LEFT JOIN THU_DUAN TD ON TD.DuAnId = DA.Id
    LEFT JOIN CHI_DUAN CD ON CD.DuAnId = DA.Id
    WHERE DA.Id = @DuAnId
      AND ISNULL(DA.IsDeleted, 0) = 0;
END
GO
CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_EXEC_ProjectList]
(
    @TuNgay DATETIME = NULL,
    @DenNgay DATETIME = NULL,
    @Top INT = 20
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Now DATETIME = GETDATE();

    IF @TuNgay IS NULL SET @TuNgay = DATEADD(MONTH, -6, DATEFROMPARTS(YEAR(@Now), MONTH(@Now), 1));
    IF @DenNgay IS NULL SET @DenNgay = @Now;

    DECLARE @homNayCP DATE = CAST(GETDATE() AS DATE);
    SELECT DuAnId, SUM(SoTien) TongChi INTO #chiNguon FROM dbo.fn_DUAN_ChiPhiThucTe('2020-01-01', @homNayCP) WHERE TinhVao = 1 GROUP BY DuAnId OPTION (MAXRECURSION 1000);

    ;WITH TK AS
    (
        SELECT
            T.Id,
            COALESCE(
                NULLIF(LTRIM(RTRIM(CAST(T.HoLot AS NVARCHAR(500)))), ''),
                NULLIF(LTRIM(RTRIM(CAST(T.Ten AS NVARCHAR(500)))), ''),
                NULLIF(LTRIM(RTRIM(CAST(T.UserName AS NVARCHAR(500)))), ''),
                CONVERT(NVARCHAR(36), T.Id)
            ) AS TenHienThi
        FROM dbo.TaiKhoan T
        WHERE ISNULL(T.IsDeleted, 0) = 0
          AND ISNULL(T.IsActived, 1) = 1
    ),
    DUAN_SRC AS
    (
        SELECT
            D.Id,
            D.MaDuAn,
            D.TenDuAn,
            D.ChuDauTu,
            D.NguoiChuTriId,
            ISNULL(D.TongDuToan, 0) AS TongDuToan,
            TKCT.TenHienThi AS TenNguoiChuTri
        FROM dbo.DUAN_QUANLYDUAN D
        LEFT JOIN TK TKCT ON D.NguoiChuTriId = TKCT.Id
        WHERE ISNULL(D.IsDeleted, 0) = 0
          AND ISNULL(D.IsActived, 1) = 1
    ),
    CV_SRC AS
    (
        SELECT
            C.Id,
            C.DuAnId,
            C.TrangThaiId,
            C.DuKienDenNgay,
            C.NgayHoanThanh,
            C.ThucTeDenNgay,
            ISNULL(C.GioCongDuKien, 0) AS GioCongDuKien,
            ISNULL(C.SoGioThucTe, 0) AS SoGioThucTe
        FROM dbo.DUAN_QUANLYCONGVIEC C
        WHERE ISNULL(C.IsDeleted, 0) = 0
          AND ISNULL(C.IsActived, 1) = 1
    ),
    LOI_SRC AS
    (
        SELECT L.CongViecId, COUNT(1) AS SoLoi
        FROM dbo.DUAN_QUANLYCONGVIEC_LOI L
        WHERE ISNULL(L.IsDeleted, 0) = 0
        GROUP BY L.CongViecId
    ),
    THU_SRC AS
    (
        SELECT DuAnId, SUM(ISNULL(TongThu, 0)) AS TongThu
        FROM dbo.TAICHINH_QUANLYTHU
        WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1
        GROUP BY DuAnId
    ),
    CHI_SRC AS
    (
        SELECT DuAnId, TongChi FROM #chiNguon   -- 03/12/2026: nguồn chi phí dùng chung (trước đây chỉ phiếu chi)
    ),
    TASK_ENRICH AS
    (
        SELECT
            CV.*,
            ISNULL(L.SoLoi, 0) AS SoLoi,
            CASE WHEN CV.TrangThaiId = 6 THEN 1 ELSE 0 END AS IsDone,
            CASE WHEN CV.TrangThaiId <> 6 AND CV.DuKienDenNgay IS NOT NULL AND CV.DuKienDenNgay < @Now THEN 1 ELSE 0 END AS IsOverdue,
            CASE
                WHEN CV.TrangThaiId = 6
                     AND CV.NgayHoanThanh IS NOT NULL
                     AND CV.DuKienDenNgay IS NOT NULL
                     AND CV.NgayHoanThanh <= CV.DuKienDenNgay THEN 1
                WHEN CV.TrangThaiId = 6
                     AND CV.NgayHoanThanh IS NULL
                     AND CV.ThucTeDenNgay IS NOT NULL
                     AND CV.DuKienDenNgay IS NOT NULL
                     AND CV.ThucTeDenNgay <= CV.DuKienDenNgay THEN 1
                ELSE 0
            END AS IsOnTime,
            CASE WHEN CV.TrangThaiId = 3 THEN 1 ELSE 0 END AS IsWaitingReview,
            CASE WHEN ISNULL(L.SoLoi, 0) > 0 THEN 1 ELSE 0 END AS HasBug
        FROM CV_SRC CV
        LEFT JOIN LOI_SRC L ON CV.Id = L.CongViecId
    ),
    PROJECT_AGG AS
    (
        SELECT
            D.Id AS DuAnId,
            D.MaDuAn,
            D.TenDuAn,
            D.ChuDauTu,
            D.TenNguoiChuTri,
            COUNT(T.Id) AS TongSoCongViec,
            SUM(T.IsDone) AS SoCongViecHoanThanh,
            SUM(CASE WHEN T.TrangThaiId IN (1,2,3,4,5) THEN 1 ELSE 0 END) AS SoDangThucHien,
            SUM(T.IsOverdue) AS SoQuaHan,
            SUM(T.IsWaitingReview) AS SoChoDuyet,
            SUM(T.HasBug) AS SoCongViecCoLoi,
            SUM(T.SoLoi) AS TongSoLoi,
            SUM(T.GioCongDuKien) AS TongGioCongDuKien,
            SUM(T.SoGioThucTe) AS TongSoGioThucTe,
            ISNULL(THU.TongThu, 0) AS TongThu,
            ISNULL(CHI.TongChi, 0) AS TongChi,
            D.TongDuToan,
            SUM(CASE WHEN T.IsDone = 1 AND T.IsOnTime = 1 THEN 1 ELSE 0 END) AS SoDoneOnTime
        FROM DUAN_SRC D
        LEFT JOIN TASK_ENRICH T ON D.Id = T.DuAnId
        LEFT JOIN THU_SRC THU ON D.Id = THU.DuAnId
        LEFT JOIN CHI_SRC CHI ON D.Id = CHI.DuAnId
        GROUP BY D.Id, D.MaDuAn, D.TenDuAn, D.ChuDauTu, D.TenNguoiChuTri, THU.TongThu, CHI.TongChi, D.TongDuToan
    )
    SELECT TOP (@Top)
        DuAnId,
        MaDuAn,
        TenDuAn,
        ChuDauTu,
        TenNguoiChuTri,
        TongSoCongViec,
        SoCongViecHoanThanh,
        SoDangThucHien,
        SoQuaHan,
        SoChoDuyet,
        SoCongViecCoLoi,
        TongSoLoi,
        TongGioCongDuKien,
        TongSoGioThucTe,
        TongThu,
        TongChi,
        TongThu - TongChi AS LoiNhuanTamTinh,
        CAST(CASE WHEN TongSoCongViec > 0 THEN 100.0 * SoCongViecHoanThanh / TongSoCongViec ELSE 0 END AS DECIMAL(18,2)) AS TyLeHoanThanh,
        CAST(CASE WHEN SoCongViecHoanThanh > 0 THEN 100.0 * SoDoneOnTime / SoCongViecHoanThanh ELSE 0 END AS DECIMAL(18,2)) AS TyLeDungHan,
        CAST(CASE WHEN TongSoCongViec > 0 THEN 100.0 * SoCongViecCoLoi / TongSoCongViec ELSE 0 END AS DECIMAL(18,2)) AS TyLeLoi,
        CAST(
            (
                (CASE WHEN TongSoCongViec > 0 THEN 100.0 * SoCongViecHoanThanh / TongSoCongViec ELSE 0 END) * 0.35 +
                (CASE WHEN SoCongViecHoanThanh > 0 THEN 100.0 * SoDoneOnTime / SoCongViecHoanThanh ELSE 0 END) * 0.20 +
                (CASE WHEN TongGioCongDuKien > 0
                      THEN CASE
                               WHEN 100.0 * TongSoGioThucTe / TongGioCongDuKien <= 100 THEN 100
                               WHEN 100.0 * TongSoGioThucTe / TongGioCongDuKien <= 120 THEN 85
                               WHEN 100.0 * TongSoGioThucTe / TongGioCongDuKien <= 150 THEN 65
                               ELSE 40
                           END
                      ELSE 70 END) * 0.15 +
                (CASE WHEN TongSoCongViec > 0 THEN 100.0 - (100.0 * SoCongViecCoLoi / TongSoCongViec) ELSE 100 END) * 0.15 +
                (CASE WHEN ISNULL(TongDuToan, 0) > 0
                      THEN CASE
                               WHEN TongChi <= TongDuToan THEN 100
                               WHEN TongChi <= TongDuToan * 1.1 THEN 80
                               WHEN TongChi <= TongDuToan * 1.2 THEN 60
                               ELSE 40
                           END
                      ELSE 70 END) * 0.15
            ) AS DECIMAL(18,2)
        ) AS HealthScore,
        CASE
            WHEN (
                (CASE WHEN TongSoCongViec > 0 THEN 100.0 * SoCongViecHoanThanh / TongSoCongViec ELSE 0 END) * 0.35 +
                (CASE WHEN SoCongViecHoanThanh > 0 THEN 100.0 * SoDoneOnTime / SoCongViecHoanThanh ELSE 0 END) * 0.20 +
                (CASE WHEN TongGioCongDuKien > 0
                      THEN CASE
                               WHEN 100.0 * TongSoGioThucTe / TongGioCongDuKien <= 100 THEN 100
                               WHEN 100.0 * TongSoGioThucTe / TongGioCongDuKien <= 120 THEN 85
                               WHEN 100.0 * TongSoGioThucTe / TongGioCongDuKien <= 150 THEN 65
                               ELSE 40
                           END
                      ELSE 70 END) * 0.15 +
                (CASE WHEN TongSoCongViec > 0 THEN 100.0 - (100.0 * SoCongViecCoLoi / TongSoCongViec) ELSE 100 END) * 0.15 +
                (CASE WHEN ISNULL(TongDuToan, 0) > 0
                      THEN CASE
                               WHEN TongChi <= TongDuToan THEN 100
                               WHEN TongChi <= TongDuToan * 1.1 THEN 80
                               WHEN TongChi <= TongDuToan * 1.2 THEN 60
                               ELSE 40
                           END
                      ELSE 70 END) * 0.15
            ) >= 85 THEN N'Tốt'
            WHEN (
                (CASE WHEN TongSoCongViec > 0 THEN 100.0 * SoCongViecHoanThanh / TongSoCongViec ELSE 0 END) * 0.35 +
                (CASE WHEN SoCongViecHoanThanh > 0 THEN 100.0 * SoDoneOnTime / SoCongViecHoanThanh ELSE 0 END) * 0.20 +
                (CASE WHEN TongGioCongDuKien > 0
                      THEN CASE
                               WHEN 100.0 * TongSoGioThucTe / TongGioCongDuKien <= 100 THEN 100
                               WHEN 100.0 * TongSoGioThucTe / TongGioCongDuKien <= 120 THEN 85
                               WHEN 100.0 * TongSoGioThucTe / TongGioCongDuKien <= 150 THEN 65
                               ELSE 40
                           END
                      ELSE 70 END) * 0.15 +
                (CASE WHEN TongSoCongViec > 0 THEN 100.0 - (100.0 * SoCongViecCoLoi / TongSoCongViec) ELSE 100 END) * 0.15 +
                (CASE WHEN ISNULL(TongDuToan, 0) > 0
                      THEN CASE
                               WHEN TongChi <= TongDuToan THEN 100
                               WHEN TongChi <= TongDuToan * 1.1 THEN 80
                               WHEN TongChi <= TongDuToan * 1.2 THEN 60
                               ELSE 40
                           END
                      ELSE 70 END) * 0.15
            ) >= 65 THEN N'Khá'
            WHEN (
                (CASE WHEN TongSoCongViec > 0 THEN 100.0 * SoCongViecHoanThanh / TongSoCongViec ELSE 0 END) * 0.35 +
                (CASE WHEN SoCongViecHoanThanh > 0 THEN 100.0 * SoDoneOnTime / SoCongViecHoanThanh ELSE 0 END) * 0.20 +
                (CASE WHEN TongGioCongDuKien > 0
                      THEN CASE
                               WHEN 100.0 * TongSoGioThucTe / TongGioCongDuKien <= 100 THEN 100
                               WHEN 100.0 * TongSoGioThucTe / TongGioCongDuKien <= 120 THEN 85
                               WHEN 100.0 * TongSoGioThucTe / TongGioCongDuKien <= 150 THEN 65
                               ELSE 40
                           END
                      ELSE 70 END) * 0.15 +
                (CASE WHEN TongSoCongViec > 0 THEN 100.0 - (100.0 * SoCongViecCoLoi / TongSoCongViec) ELSE 100 END) * 0.15 +
                (CASE WHEN ISNULL(TongDuToan, 0) > 0
                      THEN CASE
                               WHEN TongChi <= TongDuToan THEN 100
                               WHEN TongChi <= TongDuToan * 1.1 THEN 80
                               WHEN TongChi <= TongDuToan * 1.2 THEN 60
                               ELSE 40
                           END
                      ELSE 70 END) * 0.15
            ) >= 50 THEN N'Cần chú ý'
            ELSE N'Nguy cơ'
        END AS XepLoai
    FROM PROJECT_AGG
    ORDER BY HealthScore ASC, SoQuaHan DESC, TongSoLoi DESC;
END
GO
