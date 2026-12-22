-- 02/12/2026: Kanban — chặn vòng lặp quan hệ quản lý khi tìm cấp dưới (lỗi MAXRECURSION). Chạy DEV + PROD (giống hệt).
-- Bản trước: sp_QCVPRO_KanbanBoard_dot4_02-12.sql
CREATE OR ALTER PROCEDURE [dbo].[sp_QCVPRO_KanbanBoard]
(
      @DuAnId UNIQUEIDENTIFIER = NULL
    , @Keyword NVARCHAR(500) = NULL
    , @NguoiThucHienId UNIQUEIDENTIFIER = NULL
    , @NguoiKiemTraId UNIQUEIDENTIFIER = NULL
    , @AssignTo UNIQUEIDENTIFIER = NULL
    , @CongViecId UNIQUEIDENTIFIER = NULL
    , @TrangThaiId INT = NULL
    , @LoaiHienThi NVARCHAR(50) = NULL      -- ALL / MAIN / DETAIL
    , @ChiViecCuaToi BIT = 0
    , @AnHoanThanh BIT = 0
    , @TakePerColumn INT = 200
    , @CurrentUserName NVARCHAR(256) = NULL
    , @Nam INT = NULL
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @FromDate DATE = NULL;
    DECLARE @ToDate DATE = NULL;

    IF @Nam IS NOT NULL
    BEGIN
        SET @FromDate = DATEFROMPARTS(@Nam, 1, 1);
        SET @ToDate   = DATEFROMPARTS(@Nam + 1, 1, 1);
    END;

    DECLARE @CurrentUserId UNIQUEIDENTIFIER = NULL;
    DECLARE @IsCEO BIT = 0;
    DECLARE @IsTruongPhong BIT = 0;

    SELECT TOP 1
          @CurrentUserId = TK.Id
        , @IsCEO = CASE WHEN LOWER(ISNULL(TK.UserName, N'')) = N'ceo' THEN 1 ELSE 0 END
    FROM TAIKHOAN TK
    WHERE TK.UserName = @CurrentUserName;

    IF EXISTS (SELECT 1 FROM TAIKHOAN T WHERE T.NguoiQuanLyId = @CurrentUserId)
       OR EXISTS (SELECT 1 FROM TAIKHOAN_NGUOIQUANLY NQ WHERE NQ.NguoiQuanLyId = @CurrentUserId)
    BEGIN
        SET @IsTruongPhong = 1;
    END;

    ;WITH MANAGED_SEED AS
    (
        SELECT T.Id
        FROM TAIKHOAN T
        WHERE T.NguoiQuanLyId = @CurrentUserId

        UNION

        SELECT NQ.TaiKhoanId
        FROM TAIKHOAN_NGUOIQUANLY NQ
        WHERE NQ.NguoiQuanLyId = @CurrentUserId
    ),
    /* 02/12/2026: CHẶN VÒNG LẶP quản lý (A quản lý B, B quản lý A…) — trước đây đệ quy vô hạn → lỗi «maximum recursion 100»
       làm hỏng bảng Kanban của tài khoản đó. Mỗi nhánh nhớ đường đi; gặp lại người đã đi qua thì dừng; tối đa 50 cấp. */
    MANAGED_USERS AS
    (
        SELECT Id, CAST('/' + CAST(Id AS VARCHAR(36)) + '/' AS VARCHAR(MAX)) AS DuongDi, 0 AS Cap
        FROM MANAGED_SEED

        UNION ALL

        SELECT T.Id, MU.DuongDi + CAST(T.Id AS VARCHAR(36)) + '/', MU.Cap + 1
        FROM TAIKHOAN T
        INNER JOIN MANAGED_USERS MU ON T.NguoiQuanLyId = MU.Id
        WHERE MU.Cap < 50
          AND CHARINDEX('/' + CAST(T.Id AS VARCHAR(36)) + '/', MU.DuongDi) = 0
    ),
    MANAGED_DISTINCT AS
    (
        SELECT DISTINCT Id
        FROM MANAGED_USERS
    ),

    LAST_LOI_RAW AS
    (
        SELECT
              L.Id
            , L.ChiTietCongViecId
            , L.CongViecId
            , L.TenGoi
            , L.MoTa
            , ISNULL(L.TrangThaiXuLyId, 1) AS TrangThaiXuLyId
            , L.TrangThaiId
            , L.NgayTao
            , L.NguoiTao
            , L.NgaySua
            , L.NguoiSua
            , L.NgayTest
            , L.SoGioTest
            , L.NgayFix
            , L.SoGioFix
            , L.NgayHoanTat
            , L.NgayDuyet
            , L.IsDeleted
            , L.YeuCauTest
            , L.YeuCauFix
            , L.NguoiKiemTraId
            , L.NguoiXuLyLoiId
            , L.NguoiDuyetId
            , L.LoaiKetQuaId
            , L.IsCoLoi
            , L.IsOT
            , L.LyDoOT
            , L.LanXuLy
            , L.ParentLoiId
            , L.HanXuLy
            , L.KetQuaDanhGia
            , L.GhiChuNoiBo
            , ROW_NUMBER() OVER
              (
                  PARTITION BY ISNULL(L.ChiTietCongViecId, L.CongViecId)
                  ORDER BY 
                        ISNULL(L.NgayDuyet, ISNULL(L.NgayHoanTat, ISNULL(L.NgayFix, ISNULL(L.NgayTest, ISNULL(L.NgaySua, L.NgayTao))))) DESC
                      , L.NgayTao DESC
                      , L.Id DESC
              ) AS RN
        FROM DUAN_QUANLYCONGVIEC_LOI L
        WHERE ISNULL(L.IsDeleted, 0) = 0
    ),
    LAST_LOI AS
    (
        SELECT *
        FROM LAST_LOI_RAW
        WHERE RN = 1
    ),

    CT_FLAG AS
    (
        SELECT
              CT.Id
            , CT.CongViecId
            , CAST(
                CASE
                    WHEN EXISTS
                    (
                        SELECT 1
                        FROM DUAN_QUANLYCONGVIEC_LOI L
                        WHERE L.ChiTietCongViecId = CT.Id
                          AND ISNULL(L.IsDeleted, 0) = 0
                    )
                    THEN 1 ELSE 0
                END
              AS INT) AS HasLoi
            , CAST(
                CASE
                    WHEN EXISTS
                    (
                        SELECT 1
                        FROM DUAN_QUANLYCONGVIEC_LOI L
                        WHERE L.ChiTietCongViecId = CT.Id
                          AND ISNULL(L.IsDeleted, 0) = 0
                          AND ISNULL(L.TrangThaiXuLyId, 1) <> 6
                    )
                    THEN 1 ELSE 0
                END
              AS INT) AS HasLoiChuaFix
        FROM DUAN_QUANLYCONGVIEC_CHITIET CT
        WHERE ISNULL(CT.IsDeleted, 0) = 0
    ),
    CT_AGG AS
    (
        SELECT
              F.CongViecId
            , CAST(COUNT(1) AS INT) AS SoChiTiet
            , CAST(SUM(F.HasLoi) AS INT) AS SoLoi
            , CAST(SUM(F.HasLoiChuaFix) AS INT) AS SoLoiChuaFix
        FROM CT_FLAG F
        GROUP BY F.CongViecId
    ),

    BASE_MAIN AS
    (
        SELECT
              C.Id
            , C.Id AS RootId
            , CAST(NULL AS UNIQUEIDENTIFIER) AS ParentCardId
            , CAST(0 AS INT) AS CardLevel
            , CAST(10 AS INT) AS GroupSort

            , CAST(NULL AS UNIQUEIDENTIFIER) AS ChiTietId
            , CAST(NULL AS UNIQUEIDENTIFIER) AS LoiId
            , CAST(NULL AS UNIQUEIDENTIFIER) AS Loi_Id
            , CAST(C.Id AS UNIQUEIDENTIFIER) AS CongViecId
            , CAST(N'MAIN' AS NVARCHAR(20)) AS ItemType

            , CAST(NULL AS NVARCHAR(500)) AS CongViecCha
            , CAST(NULL AS NVARCHAR(500)) AS TenCongViecCon

            , C.TenCongViec
            , C.DuAnId
            , DA.TenDuAn
            , C.GiaiDoanId
            , GD.TenGoi AS GiaiDoan

            , C.NguoiThucHienId
            , TKTH.UserName AS NguoiThucHien
            , C.NguoiKiemTraId
            , TKKT.UserName AS NguoiKiemTra
            , C.AssignTo
            , TKAT.UserName AS AssignName
            , TKAT.UserName AS AssignToName

            , CAST(C.TrangThaiId AS INT) AS TrangThaiId
            , TT.TenGoi AS TrangThai

            , C.DuKienTuNgay
            , C.DuKienDenNgay
            , TRY_CONVERT(DECIMAL(18,2), ISNULL(C.GioCongDuKien, 0)) AS GioCongDuKien

            , C.ThucTeTuNgay
            , C.ThucTeDenNgay
            , TRY_CONVERT(FLOAT, ISNULL(C.SoGioThucTe, 0)) AS SoGioThucTe
            , TRY_CONVERT(FLOAT, ISNULL(C.ThoiGianTest, 0)) AS ThoiGianTest
            , TRY_CONVERT(FLOAT, ISNULL(C.TongThoiGianThucHien, 0)) AS TongThoiGianThucHien

            , CAST(ISNULL(C.TienDo, 0) AS INT) AS TienDo
            , C.KetQuaCongViec
            , C.HuongDanSuDungNhanh
            , C.GhiChu
            , C.NgayTao
            , ISNULL(C.NgaySua, C.NgayTao) AS NgaySua
            , C.NgayHoanThanh

            , CAST(ISNULL(C.IsXacNhan, 0) AS BIT) AS IsXacNhan
            , CAST(ISNULL(AG.SoChiTiet, 0) AS INT) AS SoChiTiet
            , CAST(ISNULL(AG.SoLoi, 0) AS INT) AS SoLoi
            , CAST(ISNULL(AG.SoLoiChuaFix, 0) AS INT) AS SoLoiChuaFix

            , CAST(0 AS INT) AS Priority
            , CAST(0 AS BIT) AS BlockedFlag
            , TRY_CONVERT(FLOAT, 0) AS Weight

            , CAST(NULL AS NVARCHAR(256)) AS NguoiXuLyLoi
            , CAST(NULL AS UNIQUEIDENTIFIER) AS NguoiXuLyLoiId

            , CAST(NULL AS NVARCHAR(MAX)) AS NoiDungTest
            , CAST(NULL AS NVARCHAR(MAX)) AS NoiDungLoi
            , CAST(NULL AS NVARCHAR(256)) AS NguoiFix
            , CAST(NULL AS NVARCHAR(256)) AS NguoiTest
            , CAST(N'' AS NVARCHAR(MAX)) AS YeuCauTest
            , CAST(N'' AS NVARCHAR(MAX)) AS YeuCauFix

            , CAST(0 AS DECIMAL(18,2)) AS SoGioTest
            , CAST(0 AS DECIMAL(18,2)) AS SoGioFix
            , CAST(0 AS INT) AS ReturnCount

            , CASE
                WHEN C.TrangThaiId = 1 THEN 1
                WHEN C.TrangThaiId = 2 THEN 2
                WHEN C.TrangThaiId = 3 THEN 3
                WHEN C.TrangThaiId IN (4,5) THEN 4
                WHEN C.TrangThaiId IN (7,8) THEN 5
                WHEN C.TrangThaiId = 6 THEN 6
                ELSE 3
              END AS KanbanTrangThaiId

            , CASE
                WHEN C.TrangThaiId = 1 THEN N'Mới'
                WHEN C.TrangThaiId = 2 THEN N'Đã giao'
                WHEN C.TrangThaiId = 3 THEN N'Đang làm'
                WHEN C.TrangThaiId IN (4,5) THEN N'Kiểm tra / Test'
                WHEN C.TrangThaiId IN (7,8) THEN N'Lỗi / Sửa'
                WHEN C.TrangThaiId = 6 THEN N'Hoàn thành'
                ELSE N'Đang làm'
              END AS TrangThaiText

            , CASE
                WHEN C.TrangThaiId = 6 THEN N'Hoàn thành'
                WHEN C.DuKienDenNgay IS NOT NULL AND CONVERT(DATE, C.DuKienDenNgay) < CONVERT(DATE, GETDATE()) THEN N'Quá hạn'
                ELSE N'Bình thường'
              END AS TinhChatTienDo

            , CAST(
                CASE
                    WHEN C.DuKienDenNgay IS NOT NULL
                         AND CONVERT(DATE, C.DuKienDenNgay) < CONVERT(DATE, GETDATE())
                         AND C.TrangThaiId <> 6
                    THEN 1 ELSE 0
                END
              AS BIT) AS IsQuaHan

            , CAST(CASE WHEN @CurrentUserId IS NOT NULL AND C.NguoiThucHienId = @CurrentUserId THEN 1 ELSE 0 END AS BIT) AS IsMyTask
            , CAST(CASE WHEN @CurrentUserId IS NOT NULL AND C.NguoiKiemTraId = @CurrentUserId THEN 1 ELSE 0 END AS BIT) AS IsMyTest
            , CAST(CASE WHEN @CurrentUserId IS NOT NULL AND C.AssignTo = @CurrentUserId THEN 1 ELSE 0 END AS BIT) AS IsMyAssign
            , CAST(CASE WHEN @CurrentUserId IS NOT NULL AND EXISTS (SELECT 1 FROM MANAGED_DISTINCT M WHERE M.Id = C.NguoiThucHienId) THEN 1 ELSE 0 END AS BIT) AS IsManagedTask

            , ISNULL(C.NgayHoanThanh, ISNULL(C.ThucTeDenNgay, ISNULL(C.ThucTeTuNgay, ISNULL(C.DuKienDenNgay, C.DuKienTuNgay)))) AS SortDate
            , C.ThucTeTuNgay AS NgayBatDauHienThi
            , C.DuKienDenNgay AS NgayKetThucHienThi
            , C.NgayHoanThanh AS NgayHoanThanhHienThi
        FROM DUAN_QUANLYCONGVIEC C
        LEFT JOIN DUAN_QUANLYDUAN DA ON C.DuAnId = DA.Id
        LEFT JOIN DM_GIAIDOANDUAN GD ON C.GiaiDoanId = GD.Id
        LEFT JOIN TAIKHOAN TKTH ON C.NguoiThucHienId = TKTH.Id
        LEFT JOIN TAIKHOAN TKKT ON C.NguoiKiemTraId = TKKT.Id
        LEFT JOIN TAIKHOAN TKAT ON C.AssignTo = TKAT.Id
        LEFT JOIN SYS_TRANGTHAICONGVIEC TT ON C.TrangThaiId = TT.Id
        LEFT JOIN CT_AGG AG ON C.Id = AG.CongViecId
        WHERE ISNULL(C.IsDeleted, 0) = 0
          AND (@DuAnId IS NULL OR C.DuAnId = @DuAnId)
          AND (@CongViecId IS NULL OR C.Id = @CongViecId)
          AND (@NguoiThucHienId IS NULL OR C.NguoiThucHienId = @NguoiThucHienId)
          AND (@NguoiKiemTraId IS NULL OR C.NguoiKiemTraId = @NguoiKiemTraId)
          AND (@AssignTo IS NULL OR C.AssignTo = @AssignTo)
          AND
          (
                @Keyword IS NULL OR LTRIM(RTRIM(@Keyword)) = N''
                OR C.TenCongViec LIKE N'%' + @Keyword + N'%'
                OR DA.TenDuAn LIKE N'%' + @Keyword + N'%'
                OR GD.TenGoi LIKE N'%' + @Keyword + N'%'
                OR TKTH.Ten LIKE N'%' + @Keyword + N'%'
                OR TKTH.HoLot LIKE N'%' + @Keyword + N'%'
                OR TKTH.UserName LIKE N'%' + @Keyword + N'%'
                OR TKKT.Ten LIKE N'%' + @Keyword + N'%'
                OR TKKT.HoLot LIKE N'%' + @Keyword + N'%'
                OR TKKT.UserName LIKE N'%' + @Keyword + N'%'
          )
          AND
          (
                @Nam IS NULL
                OR
                (
                    (C.DuKienTuNgay   IS NOT NULL AND C.DuKienTuNgay   >= @FromDate AND C.DuKienTuNgay   < @ToDate)
                    OR (C.DuKienDenNgay IS NOT NULL AND C.DuKienDenNgay >= @FromDate AND C.DuKienDenNgay < @ToDate)
                    OR (C.ThucTeTuNgay IS NOT NULL AND C.ThucTeTuNgay >= @FromDate AND C.ThucTeTuNgay < @ToDate)
                    OR (C.ThucTeDenNgay IS NOT NULL AND C.ThucTeDenNgay >= @FromDate AND C.ThucTeDenNgay < @ToDate)
                    OR (C.NgayHoanThanh IS NOT NULL AND C.NgayHoanThanh >= @FromDate AND C.NgayHoanThanh < @ToDate)
                    OR (C.NgayTao IS NOT NULL AND C.NgayTao >= @FromDate AND C.NgayTao < @ToDate)
                )
          )
    ),

    BASE_DETAIL AS
    (
        SELECT
              CT.Id AS Id
            , C.Id AS RootId
            , C.Id AS ParentCardId
            , CAST(1 AS INT) AS CardLevel
            , CAST(20 AS INT) AS GroupSort

            , CT.Id AS ChiTietId
            , CAST(NULL AS UNIQUEIDENTIFIER) AS LoiId
            , CAST(NULL AS UNIQUEIDENTIFIER) AS Loi_Id
            , CAST(C.Id AS UNIQUEIDENTIFIER) AS CongViecId
            , CAST(N'DETAIL' AS NVARCHAR(20)) AS ItemType

            , C.TenCongViec AS CongViecCha
            , CT.TenCongViecCon
            , C.TenCongViec

            , C.DuAnId
            , DA.TenDuAn
            , C.GiaiDoanId
            , GD.TenGoi AS GiaiDoan

            , C.NguoiThucHienId
            , TKTH.UserName AS NguoiThucHien
            , C.NguoiKiemTraId
            , TKKT.UserName AS NguoiKiemTra
            , C.AssignTo
            , TKAT.UserName AS AssignName
            , TKAT.UserName AS AssignToName

            , CAST(CT.TrangThaiId AS INT) AS TrangThaiId
            , TT.TenGoi AS TrangThai

            , C.DuKienTuNgay
            , C.DuKienDenNgay
            , TRY_CONVERT(DECIMAL(18,2), ISNULL(CT.SoGioCong, 0)) AS GioCongDuKien

            , C.ThucTeTuNgay
            , C.ThucTeDenNgay
            , CAST(0 AS FLOAT) AS SoGioThucTe
            , CAST(0 AS FLOAT) AS ThoiGianTest
            , CAST(0 AS FLOAT) AS TongThoiGianThucHien

            , CAST(CASE WHEN CT.TrangThaiId = 6 THEN 100 ELSE ISNULL(CT.Weight, 0) END AS INT) AS TienDo
            , CAST(NULL AS NVARCHAR(MAX)) AS KetQuaCongViec
            , CAST(NULL AS NVARCHAR(MAX)) AS HuongDanSuDungNhanh
            , CAST(NULL AS NVARCHAR(MAX)) AS GhiChu
            , CT.NgayTao
            , ISNULL(CT.NgaySua, CT.NgayTao) AS NgaySua
            , CT.NgayHoanThanh

            , CAST(0 AS BIT) AS IsXacNhan
            , CAST(0 AS INT) AS SoChiTiet
            , CAST(0 AS INT) AS SoLoi
            , CAST(0 AS INT) AS SoLoiChuaFix

            , CAST(ISNULL(CT.Priority, 0) AS INT) AS Priority
            , CAST(ISNULL(CT.BlockedFlag, 0) AS BIT) AS BlockedFlag
            , TRY_CONVERT(FLOAT, ISNULL(CT.Weight, 0)) AS Weight

            , CAST(NULL AS NVARCHAR(256)) AS NguoiXuLyLoi
            , CAST(NULL AS UNIQUEIDENTIFIER) AS NguoiXuLyLoiId

            , CAST(NULL AS NVARCHAR(MAX)) AS NoiDungTest
            , CAST(NULL AS NVARCHAR(MAX)) AS NoiDungLoi
            , CAST(NULL AS NVARCHAR(256)) AS NguoiFix
            , CAST(NULL AS NVARCHAR(256)) AS NguoiTest
            , CAST(N'' AS NVARCHAR(MAX)) AS YeuCauTest
            , CAST(N'' AS NVARCHAR(MAX)) AS YeuCauFix

            , CAST(0 AS DECIMAL(18,2)) AS SoGioTest
            , CAST(0 AS DECIMAL(18,2)) AS SoGioFix
            , CAST(ISNULL(CT.ReturnCount, 0) AS INT) AS ReturnCount

            , CASE
                WHEN CT.TrangThaiId = 1 THEN 1
                WHEN CT.TrangThaiId = 2 THEN 2
                WHEN CT.TrangThaiId = 3 THEN 3
                WHEN CT.TrangThaiId IN (4,5) THEN 4
                WHEN CT.TrangThaiId IN (7,8) THEN 5
                WHEN CT.TrangThaiId = 6 THEN 6
                ELSE 3
              END AS KanbanTrangThaiId

            , CASE
                WHEN CT.TrangThaiId = 1 THEN N'Mới'
                WHEN CT.TrangThaiId = 2 THEN N'Đã giao'
                WHEN CT.TrangThaiId = 3 THEN N'Đang làm'
                WHEN CT.TrangThaiId IN (4,5) THEN N'Kiểm tra / Test'
                WHEN CT.TrangThaiId IN (7,8) THEN N'Lỗi / Sửa'
                WHEN CT.TrangThaiId = 6 THEN N'Hoàn thành'
                ELSE N'Đang làm'
              END AS TrangThaiText

            , CASE
                WHEN CT.TrangThaiId = 6 THEN N'Hoàn thành'
                WHEN ISNULL(CT.BlockedFlag, 0) = 1 THEN N'Bị chặn'
                WHEN C.DuKienDenNgay IS NOT NULL AND CONVERT(DATE, C.DuKienDenNgay) < CONVERT(DATE, GETDATE()) THEN N'Quá hạn'
                ELSE N'Bình thường'
              END AS TinhChatTienDo

            , CAST(
                CASE
                    WHEN C.DuKienDenNgay IS NOT NULL
                         AND CONVERT(DATE, C.DuKienDenNgay) < CONVERT(DATE, GETDATE())
                         AND CT.TrangThaiId <> 6
                    THEN 1 ELSE 0
                END
              AS BIT) AS IsQuaHan

            , CAST(
                CASE
                    WHEN @CurrentUserId IS NOT NULL AND C.NguoiThucHienId = @CurrentUserId THEN 1
                    WHEN CT.NguoiTao = @CurrentUserName THEN 1
                    WHEN CT.NguoiSua = @CurrentUserName THEN 1
                    ELSE 0
                END
              AS BIT) AS IsMyTask

            , CAST(CASE WHEN @CurrentUserId IS NOT NULL AND C.NguoiKiemTraId = @CurrentUserId THEN 1 ELSE 0 END AS BIT) AS IsMyTest
            , CAST(CASE WHEN @CurrentUserId IS NOT NULL AND C.AssignTo = @CurrentUserId THEN 1 ELSE 0 END AS BIT) AS IsMyAssign
            , CAST(CASE WHEN @CurrentUserId IS NOT NULL AND EXISTS (SELECT 1 FROM MANAGED_DISTINCT M WHERE M.Id = C.NguoiThucHienId) THEN 1 ELSE 0 END AS BIT) AS IsManagedTask

            , ISNULL(CT.NgayHoanThanh, ISNULL(C.ThucTeDenNgay, ISNULL(C.ThucTeTuNgay, ISNULL(C.DuKienDenNgay, C.DuKienTuNgay)))) AS SortDate
            , C.ThucTeTuNgay AS NgayBatDauHienThi
            , C.DuKienDenNgay AS NgayKetThucHienThi
            , CT.NgayHoanThanh AS NgayHoanThanhHienThi
        FROM DUAN_QUANLYCONGVIEC_CHITIET CT
        INNER JOIN DUAN_QUANLYCONGVIEC C ON CT.CongViecId = C.Id
        LEFT JOIN LAST_LOI LL ON LL.ChiTietCongViecId = CT.Id
        LEFT JOIN DUAN_QUANLYDUAN DA ON C.DuAnId = DA.Id
        LEFT JOIN DM_GIAIDOANDUAN GD ON C.GiaiDoanId = GD.Id
        LEFT JOIN TAIKHOAN TKTH ON C.NguoiThucHienId = TKTH.Id
        LEFT JOIN TAIKHOAN TKKT ON C.NguoiKiemTraId = TKKT.Id
        LEFT JOIN TAIKHOAN TKAT ON C.AssignTo = TKAT.Id
        LEFT JOIN SYS_TRANGTHAICONGVIEC TT ON CT.TrangThaiId = TT.Id
        WHERE ISNULL(CT.IsDeleted, 0) = 0
          AND ISNULL(C.IsDeleted, 0) = 0
          AND LL.Id IS NULL
          AND (@DuAnId IS NULL OR C.DuAnId = @DuAnId)
          AND (@CongViecId IS NULL OR C.Id = @CongViecId)
          AND (@NguoiThucHienId IS NULL OR C.NguoiThucHienId = @NguoiThucHienId)
          AND (@NguoiKiemTraId IS NULL OR C.NguoiKiemTraId = @NguoiKiemTraId)
          AND (@AssignTo IS NULL OR C.AssignTo = @AssignTo)
          AND
          (
                @Keyword IS NULL OR LTRIM(RTRIM(@Keyword)) = N''
                OR C.TenCongViec LIKE N'%' + @Keyword + N'%'
                OR CT.TenCongViecCon LIKE N'%' + @Keyword + N'%'
                OR DA.TenDuAn LIKE N'%' + @Keyword + N'%'
                OR GD.TenGoi LIKE N'%' + @Keyword + N'%'
          )
          AND
          (
                @Nam IS NULL
                OR
                (
                    (C.DuKienTuNgay   IS NOT NULL AND C.DuKienTuNgay   >= @FromDate AND C.DuKienTuNgay   < @ToDate)
                    OR (C.DuKienDenNgay IS NOT NULL AND C.DuKienDenNgay >= @FromDate AND C.DuKienDenNgay < @ToDate)
                    OR (C.ThucTeTuNgay IS NOT NULL AND C.ThucTeTuNgay >= @FromDate AND C.ThucTeTuNgay < @ToDate)
                    OR (C.ThucTeDenNgay IS NOT NULL AND C.ThucTeDenNgay >= @FromDate AND C.ThucTeDenNgay < @ToDate)
                    OR (C.NgayHoanThanh IS NOT NULL AND C.NgayHoanThanh >= @FromDate AND C.NgayHoanThanh < @ToDate)
                    OR (CT.NgayHoanThanh IS NOT NULL AND CT.NgayHoanThanh >= @FromDate AND CT.NgayHoanThanh < @ToDate)
                    OR (CT.NgayTao IS NOT NULL AND CT.NgayTao >= @FromDate AND CT.NgayTao < @ToDate)
                )
          )
    ),

    BASE_LAST_TEST AS
    (
        SELECT
              LL.Id AS Id
            , C.Id AS RootId
            , CT.Id AS ParentCardId
            , CAST(2 AS INT) AS CardLevel
            , CAST(30 AS INT) AS GroupSort

            , CT.Id AS ChiTietId
            , LL.Id AS LoiId
            , LL.Id AS Loi_Id
            , CAST(C.Id AS UNIQUEIDENTIFIER) AS CongViecId
            , CAST(N'LAST_TEST' AS NVARCHAR(20)) AS ItemType

            , C.TenCongViec AS CongViecCha
            , CT.TenCongViecCon
            , C.TenCongViec

            , C.DuAnId
            , DA.TenDuAn
            , C.GiaiDoanId
            , GD.TenGoi AS GiaiDoan

            , C.NguoiThucHienId
            , TKTH.UserName AS NguoiThucHien
            , ISNULL(LL.NguoiKiemTraId, C.NguoiKiemTraId) AS NguoiKiemTraId
            , ISNULL(TKKTLOI.UserName, TKKT.UserName) AS NguoiKiemTra
            , C.AssignTo
            , TKAT.UserName AS AssignName
            , TKAT.UserName AS AssignToName

            , CAST(ISNULL(LL.TrangThaiXuLyId, 4) AS INT) AS TrangThaiId
            , TT.TenGoi AS TrangThai

            , C.DuKienTuNgay
            , C.DuKienDenNgay
            , TRY_CONVERT(DECIMAL(18,2), ISNULL(CT.SoGioCong, 0)) AS GioCongDuKien

            , C.ThucTeTuNgay
            , C.ThucTeDenNgay
            , CAST(0 AS FLOAT) AS SoGioThucTe
            , TRY_CONVERT(FLOAT, ISNULL(LL.SoGioTest, 0)) AS ThoiGianTest
            , CAST(0 AS FLOAT) AS TongThoiGianThucHien

            , CAST(CASE WHEN ISNULL(LL.TrangThaiXuLyId, 4) = 6 THEN 100 ELSE ISNULL(CT.Weight, 0) END AS INT) AS TienDo
            , CAST(NULL AS NVARCHAR(MAX)) AS KetQuaCongViec
            , CAST(NULL AS NVARCHAR(MAX)) AS HuongDanSuDungNhanh
            , CAST(NULL AS NVARCHAR(MAX)) AS GhiChu
            , LL.NgayTao
            , ISNULL(LL.NgaySua, LL.NgayTao) AS NgaySua
            , CT.NgayHoanThanh

            , CAST(0 AS BIT) AS IsXacNhan
            , CAST(0 AS INT) AS SoChiTiet
            , CAST(1 AS INT) AS SoLoi
            , CAST(CASE WHEN ISNULL(LL.TrangThaiXuLyId, 4) <> 6 THEN 1 ELSE 0 END AS INT) AS SoLoiChuaFix

            , CAST(ISNULL(CT.Priority, 0) AS INT) AS Priority
            , CAST(ISNULL(CT.BlockedFlag, 0) AS BIT) AS BlockedFlag
            , TRY_CONVERT(FLOAT, ISNULL(CT.Weight, 0)) AS Weight

            , LL.NguoiTao AS NguoiXuLyLoi
            , LL.NguoiXuLyLoiId

            , ISNULL(LL.YeuCauTest, LL.TenGoi) AS NoiDungTest
            , LL.MoTa AS NoiDungLoi
            , CAST(NULL AS NVARCHAR(256)) AS NguoiFix
            , LL.NguoiTao AS NguoiTest
            , ISNULL(LL.YeuCauTest, N'') AS YeuCauTest
            , ISNULL(LL.YeuCauFix, N'') AS YeuCauFix

            , TRY_CONVERT(DECIMAL(18,2), ISNULL(LL.SoGioTest, 0)) AS SoGioTest
            , CAST(0 AS DECIMAL(18,2)) AS SoGioFix
            , CAST(ISNULL(CT.ReturnCount, 0) AS INT) AS ReturnCount

            , CASE
                WHEN ISNULL(LL.TrangThaiXuLyId, 4) = 6 THEN 6
                WHEN ISNULL(LL.TrangThaiXuLyId, 4) = 5 THEN 5
                ELSE 4
              END AS KanbanTrangThaiId

            , CASE
                WHEN ISNULL(LL.TrangThaiXuLyId, 4) = 6 THEN N'Hoàn thành'
                WHEN ISNULL(LL.TrangThaiXuLyId, 4) = 5 THEN N'Chờ duyệt sửa'
                ELSE N'Kiểm tra / Test'
              END AS TrangThaiText

            , CASE
                WHEN ISNULL(LL.TrangThaiXuLyId, 4) = 6 THEN N'Hoàn thành'
                WHEN ISNULL(LL.TrangThaiXuLyId, 4) = 5 THEN N'Chờ duyệt'
                ELSE N'Chờ test'
              END AS TinhChatTienDo

            , CAST(
                CASE
                    WHEN C.DuKienDenNgay IS NOT NULL
                         AND CONVERT(DATE, C.DuKienDenNgay) < CONVERT(DATE, GETDATE())
                         AND ISNULL(LL.TrangThaiXuLyId, 4) <> 6
                    THEN 1 ELSE 0
                END
              AS BIT) AS IsQuaHan

            , CAST(
                CASE
                    WHEN @CurrentUserId IS NOT NULL AND C.NguoiThucHienId = @CurrentUserId THEN 1
                    WHEN CT.NguoiTao = @CurrentUserName THEN 1
                    WHEN CT.NguoiSua = @CurrentUserName THEN 1
                    ELSE 0
                END
              AS BIT) AS IsMyTask

            , CAST(CASE WHEN @CurrentUserId IS NOT NULL AND ISNULL(LL.NguoiKiemTraId, C.NguoiKiemTraId) = @CurrentUserId THEN 1 ELSE 0 END AS BIT) AS IsMyTest
            , CAST(CASE WHEN @CurrentUserId IS NOT NULL AND C.AssignTo = @CurrentUserId THEN 1 ELSE 0 END AS BIT) AS IsMyAssign
            , CAST(CASE WHEN @CurrentUserId IS NOT NULL AND EXISTS (SELECT 1 FROM MANAGED_DISTINCT M WHERE M.Id = C.NguoiThucHienId) THEN 1 ELSE 0 END AS BIT) AS IsManagedTask

            , ISNULL(LL.NgayTest, ISNULL(LL.NgaySua, ISNULL(LL.NgayTao, ISNULL(CT.NgayHoanThanh, ISNULL(C.DuKienDenNgay, C.DuKienTuNgay))))) AS SortDate
            , C.ThucTeTuNgay AS NgayBatDauHienThi
            , C.DuKienDenNgay AS NgayKetThucHienThi
            , CT.NgayHoanThanh AS NgayHoanThanhHienThi
        FROM LAST_LOI LL
        INNER JOIN DUAN_QUANLYCONGVIEC_CHITIET CT ON LL.ChiTietCongViecId = CT.Id
        INNER JOIN DUAN_QUANLYCONGVIEC C ON CT.CongViecId = C.Id
        LEFT JOIN DUAN_QUANLYDUAN DA ON C.DuAnId = DA.Id
        LEFT JOIN DM_GIAIDOANDUAN GD ON C.GiaiDoanId = GD.Id
        LEFT JOIN TAIKHOAN TKTH ON C.NguoiThucHienId = TKTH.Id
        LEFT JOIN TAIKHOAN TKKT ON C.NguoiKiemTraId = TKKT.Id
        LEFT JOIN TAIKHOAN TKKTLOI ON LL.NguoiKiemTraId = TKKTLOI.Id
        LEFT JOIN TAIKHOAN TKAT ON C.AssignTo = TKAT.Id
        LEFT JOIN SYS_TRANGTHAICONGVIEC TT ON LL.TrangThaiXuLyId = TT.Id
        WHERE ISNULL(LL.IsDeleted, 0) = 0
          AND LL.ChiTietCongViecId IS NOT NULL
          AND (
                ISNULL(LL.NguoiXuLyLoiId, '00000000-0000-0000-0000-000000000000') = '00000000-0000-0000-0000-000000000000'
                OR (LL.NgayFix IS NULL AND ISNULL(LL.SoGioFix, 0) = 0)
              )
          AND ISNULL(C.IsDeleted, 0) = 0
          AND ISNULL(CT.IsDeleted, 0) = 0
          AND (@DuAnId IS NULL OR C.DuAnId = @DuAnId)
          AND (@CongViecId IS NULL OR C.Id = @CongViecId)
          AND (@NguoiThucHienId IS NULL OR C.NguoiThucHienId = @NguoiThucHienId)
          AND (@NguoiKiemTraId IS NULL OR ISNULL(LL.NguoiKiemTraId, C.NguoiKiemTraId) = @NguoiKiemTraId)
          AND (@AssignTo IS NULL OR C.AssignTo = @AssignTo)
          AND
          (
                @Keyword IS NULL OR LTRIM(RTRIM(@Keyword)) = N''
                OR C.TenCongViec LIKE N'%' + @Keyword + N'%'
                OR CT.TenCongViecCon LIKE N'%' + @Keyword + N'%'
                OR LL.TenGoi LIKE N'%' + @Keyword + N'%'
                OR LL.MoTa LIKE N'%' + @Keyword + N'%'
                OR LL.YeuCauTest LIKE N'%' + @Keyword + N'%'
          )
    ),

    BASE_LAST_FIX AS
    (
        SELECT
              LL.Id AS Id
            , C.Id AS RootId
            , CT.Id AS ParentCardId
            , CAST(2 AS INT) AS CardLevel
            , CAST(40 AS INT) AS GroupSort

            , CT.Id AS ChiTietId
            , LL.Id AS LoiId
            , LL.Id AS Loi_Id
            , CAST(C.Id AS UNIQUEIDENTIFIER) AS CongViecId
            , CAST(N'LAST_FIX' AS NVARCHAR(20)) AS ItemType

            , C.TenCongViec AS CongViecCha
            , CT.TenCongViecCon
            , C.TenCongViec

            , C.DuAnId
            , DA.TenDuAn
            , C.GiaiDoanId
            , GD.TenGoi AS GiaiDoan

            , C.NguoiThucHienId
            , TKTH.UserName AS NguoiThucHien
            , ISNULL(LL.NguoiKiemTraId, C.NguoiKiemTraId) AS NguoiKiemTraId
            , ISNULL(TKKTLOI.UserName, TKKT.UserName) AS NguoiKiemTra
            , C.AssignTo
            , TKAT.UserName AS AssignName
            , TKAT.UserName AS AssignToName

            , CAST(ISNULL(LL.TrangThaiXuLyId, 5) AS INT) AS TrangThaiId
            , TT.TenGoi AS TrangThai

            , C.DuKienTuNgay
            , C.DuKienDenNgay
            , TRY_CONVERT(DECIMAL(18,2), ISNULL(CT.SoGioCong, 0)) AS GioCongDuKien

            , C.ThucTeTuNgay
            , C.ThucTeDenNgay
            , CAST(0 AS FLOAT) AS SoGioThucTe
            , TRY_CONVERT(FLOAT, ISNULL(LL.SoGioTest, 0)) AS ThoiGianTest
            , CAST(0 AS FLOAT) AS TongThoiGianThucHien

            , CAST(CASE WHEN ISNULL(LL.TrangThaiXuLyId, 5) = 6 THEN 100 ELSE ISNULL(CT.Weight, 0) END AS INT) AS TienDo
            , CAST(NULL AS NVARCHAR(MAX)) AS KetQuaCongViec
            , CAST(NULL AS NVARCHAR(MAX)) AS HuongDanSuDungNhanh
            , CAST(NULL AS NVARCHAR(MAX)) AS GhiChu
            , LL.NgayTao
            , ISNULL(LL.NgaySua, LL.NgayTao) AS NgaySua
            , COALESCE(LL.NgayHoanTat, CT.NgayHoanThanh) AS NgayHoanThanh

            , CAST(0 AS BIT) AS IsXacNhan
            , CAST(0 AS INT) AS SoChiTiet
            , CAST(1 AS INT) AS SoLoi
            , CAST(CASE WHEN ISNULL(LL.TrangThaiXuLyId, 5) <> 6 THEN 1 ELSE 0 END AS INT) AS SoLoiChuaFix

            , CAST(ISNULL(CT.Priority, 0) AS INT) AS Priority
            , CAST(ISNULL(CT.BlockedFlag, 0) AS BIT) AS BlockedFlag
            , TRY_CONVERT(FLOAT, ISNULL(CT.Weight, 0)) AS Weight

            , ISNULL(TKXL.UserName, LL.NguoiSua) AS NguoiXuLyLoi
            , LL.NguoiXuLyLoiId

            , ISNULL(LL.YeuCauTest, LL.TenGoi) AS NoiDungTest
            , ISNULL(LL.YeuCauFix, LL.MoTa) AS NoiDungLoi
            , ISNULL(TKXL.UserName, LL.NguoiSua) AS NguoiFix
            , LL.NguoiTao AS NguoiTest
            , ISNULL(LL.YeuCauTest, N'') AS YeuCauTest
            , ISNULL(LL.YeuCauFix, N'') AS YeuCauFix

            , TRY_CONVERT(DECIMAL(18,2), ISNULL(LL.SoGioTest, 0)) AS SoGioTest
            , TRY_CONVERT(DECIMAL(18,2), ISNULL(LL.SoGioFix, 0)) AS SoGioFix
            , CAST(ISNULL(CT.ReturnCount, 0) AS INT) AS ReturnCount

            , CASE
                WHEN ISNULL(LL.TrangThaiXuLyId, 5) = 6 THEN 6
                ELSE 5
              END AS KanbanTrangThaiId

            , CASE
                WHEN ISNULL(LL.TrangThaiXuLyId, 5) = 6 THEN N'Hoàn thành'
                ELSE N'Lỗi / Sửa'
              END AS TrangThaiText

            , CASE
                WHEN ISNULL(LL.TrangThaiXuLyId, 5) = 6 THEN N'Hoàn thành'
                WHEN ISNULL(LL.TrangThaiXuLyId, 5) = 5 THEN N'Chờ duyệt sửa'
                ELSE N'Đang sửa'
              END AS TinhChatTienDo

            , CAST(
                CASE
                    WHEN C.DuKienDenNgay IS NOT NULL
                         AND CONVERT(DATE, C.DuKienDenNgay) < CONVERT(DATE, GETDATE())
                         AND ISNULL(LL.TrangThaiXuLyId, 5) <> 6
                    THEN 1 ELSE 0
                END
              AS BIT) AS IsQuaHan

            , CAST(
                CASE
                    WHEN @CurrentUserId IS NOT NULL AND C.NguoiThucHienId = @CurrentUserId THEN 1
                    WHEN CT.NguoiTao = @CurrentUserName THEN 1
                    WHEN CT.NguoiSua = @CurrentUserName THEN 1
                    ELSE 0
                END
              AS BIT) AS IsMyTask

            , CAST(CASE WHEN @CurrentUserId IS NOT NULL AND ISNULL(LL.NguoiKiemTraId, C.NguoiKiemTraId) = @CurrentUserId THEN 1 ELSE 0 END AS BIT) AS IsMyTest
            , CAST(CASE WHEN @CurrentUserId IS NOT NULL AND C.AssignTo = @CurrentUserId THEN 1 ELSE 0 END AS BIT) AS IsMyAssign
            , CAST(CASE WHEN @CurrentUserId IS NOT NULL AND EXISTS (SELECT 1 FROM MANAGED_DISTINCT M WHERE M.Id = C.NguoiThucHienId) THEN 1 ELSE 0 END AS BIT) AS IsManagedTask

            , ISNULL(LL.NgayFix, ISNULL(LL.NgaySua, ISNULL(LL.NgayTao, ISNULL(LL.NgayHoanTat, ISNULL(CT.NgayHoanThanh, ISNULL(C.DuKienDenNgay, C.DuKienTuNgay)))))) AS SortDate
            , C.ThucTeTuNgay AS NgayBatDauHienThi
            , C.DuKienDenNgay AS NgayKetThucHienThi
            , COALESCE(LL.NgayHoanTat, CT.NgayHoanThanh) AS NgayHoanThanhHienThi
        FROM LAST_LOI LL
        INNER JOIN DUAN_QUANLYCONGVIEC_CHITIET CT ON LL.ChiTietCongViecId = CT.Id
        INNER JOIN DUAN_QUANLYCONGVIEC C ON CT.CongViecId = C.Id
        LEFT JOIN DUAN_QUANLYDUAN DA ON C.DuAnId = DA.Id
        LEFT JOIN DM_GIAIDOANDUAN GD ON C.GiaiDoanId = GD.Id
        LEFT JOIN TAIKHOAN TKTH ON C.NguoiThucHienId = TKTH.Id
        LEFT JOIN TAIKHOAN TKKT ON C.NguoiKiemTraId = TKKT.Id
        LEFT JOIN TAIKHOAN TKKTLOI ON LL.NguoiKiemTraId = TKKTLOI.Id
        LEFT JOIN TAIKHOAN TKXL ON LL.NguoiXuLyLoiId = TKXL.Id
        LEFT JOIN TAIKHOAN TKAT ON C.AssignTo = TKAT.Id
        LEFT JOIN SYS_TRANGTHAICONGVIEC TT ON LL.TrangThaiXuLyId = TT.Id
        WHERE ISNULL(LL.IsDeleted, 0) = 0
          AND LL.ChiTietCongViecId IS NOT NULL
          AND (
                ISNULL(LL.NguoiXuLyLoiId, '00000000-0000-0000-0000-000000000000') <> '00000000-0000-0000-0000-000000000000'
                OR LL.NgayFix IS NOT NULL
                OR ISNULL(LL.SoGioFix, 0) > 0
                OR ISNULL(LL.YeuCauFix, N'') <> N''
              )
          AND ISNULL(C.IsDeleted, 0) = 0
          AND ISNULL(CT.IsDeleted, 0) = 0
          AND (@DuAnId IS NULL OR C.DuAnId = @DuAnId)
          AND (@CongViecId IS NULL OR C.Id = @CongViecId)
          AND (@NguoiThucHienId IS NULL OR C.NguoiThucHienId = @NguoiThucHienId)
          AND (@NguoiKiemTraId IS NULL OR ISNULL(LL.NguoiKiemTraId, C.NguoiKiemTraId) = @NguoiKiemTraId)
          AND (@AssignTo IS NULL OR C.AssignTo = @AssignTo)
          AND
          (
                @Keyword IS NULL OR LTRIM(RTRIM(@Keyword)) = N''
                OR C.TenCongViec LIKE N'%' + @Keyword + N'%'
                OR CT.TenCongViecCon LIKE N'%' + @Keyword + N'%'
                OR LL.TenGoi LIKE N'%' + @Keyword + N'%'
                OR LL.MoTa LIKE N'%' + @Keyword + N'%'
                OR LL.YeuCauFix LIKE N'%' + @Keyword + N'%'
          )
    ),

    ALL_SRC AS
    (
        SELECT * FROM BASE_MAIN
        WHERE ISNULL(@LoaiHienThi, N'ALL') IN (N'ALL', N'MAIN')

        UNION ALL
        SELECT * FROM BASE_DETAIL
        WHERE ISNULL(@LoaiHienThi, N'ALL') IN (N'ALL', N'DETAIL')

        UNION ALL
        SELECT * FROM BASE_LAST_TEST
        WHERE ISNULL(@LoaiHienThi, N'ALL') IN (N'ALL', N'DETAIL')

        UNION ALL
        SELECT * FROM BASE_LAST_FIX
        WHERE ISNULL(@LoaiHienThi, N'ALL') IN (N'ALL', N'DETAIL')
    ),

    FILTERED AS
    (
        SELECT *
        FROM ALL_SRC A
        WHERE (@TrangThaiId IS NULL OR A.TrangThaiId = @TrangThaiId)
          AND (@AnHoanThanh = 0 OR A.KanbanTrangThaiId <> 6)
          AND
          (
              @ChiViecCuaToi = 0
              OR (A.IsMyTask = 1 OR A.IsMyTest = 1 OR A.IsMyAssign = 1 OR A.IsManagedTask = 1)
          )
    ),

    ROLE_DATA AS
    (
        SELECT
              A.*

            , CAST(CASE 
                    WHEN @CurrentUserId IS NOT NULL 
                         AND EXISTS (SELECT 1 FROM MANAGED_DISTINCT M WHERE M.Id = A.NguoiKiemTraId)
                    THEN 1 ELSE 0 
                  END AS BIT) AS IsManagedTester

            , CAST(CASE 
                    WHEN @CurrentUserId IS NOT NULL 
                         AND EXISTS (SELECT 1 FROM MANAGED_DISTINCT M WHERE M.Id = A.AssignTo)
                    THEN 1 ELSE 0 
                  END AS BIT) AS IsManagedAssign

            , CAST(CASE 
                    WHEN @CurrentUserId IS NOT NULL 
                         AND EXISTS (SELECT 1 FROM MANAGED_DISTINCT M WHERE M.Id = A.NguoiXuLyLoiId)
                    THEN 1 ELSE 0 
                  END AS BIT) AS IsManagedFixer

            , CAST(CASE 
                    WHEN @IsCEO = 1
                         OR @IsTruongPhong = 1
                         OR A.IsManagedTask = 1
                         OR (@CurrentUserId IS NOT NULL AND EXISTS (SELECT 1 FROM MANAGED_DISTINCT M WHERE M.Id = A.NguoiKiemTraId))
                         OR (@CurrentUserId IS NOT NULL AND EXISTS (SELECT 1 FROM MANAGED_DISTINCT M WHERE M.Id = A.AssignTo))
                         OR (@CurrentUserId IS NOT NULL AND EXISTS (SELECT 1 FROM MANAGED_DISTINCT M WHERE M.Id = A.NguoiXuLyLoiId))
                    THEN 1 ELSE 0
                  END AS BIT) AS IsLeaderScope

            , CAST(CASE
                    WHEN @CurrentUserId IS NOT NULL AND A.NguoiThucHienId = @CurrentUserId THEN 1
                    WHEN @CurrentUserId IS NOT NULL AND A.AssignTo = @CurrentUserId THEN 1
                    WHEN A.ItemType IN (N'DETAIL', N'LAST_TEST', N'LAST_FIX')
                         AND EXISTS
                         (
                            SELECT 1
                            FROM DUAN_QUANLYCONGVIEC_CHITIET XCT
                            WHERE XCT.Id = A.ChiTietId
                              AND (XCT.NguoiTao = @CurrentUserName OR XCT.NguoiSua = @CurrentUserName)
                         )
                    THEN 1
                    ELSE 0
                  END AS BIT) AS CanWork

            , CAST(CASE
                    WHEN @CurrentUserId IS NOT NULL AND A.NguoiKiemTraId = @CurrentUserId THEN 1
                    ELSE 0
                  END AS BIT) AS CanTest

            , CAST(@IsCEO AS BIT) AS isCeo
            , CAST(@IsTruongPhong AS BIT) AS isTruongPhong
        FROM FILTERED A
    ),

    UI_DATA AS
    (
        SELECT
              A.*
            , CASE
                WHEN A.ItemType = N'MAIN' THEN N'🧩'
                WHEN A.ItemType = N'DETAIL' THEN N'📄'
                WHEN A.ItemType = N'LAST_TEST' THEN N'🧪'
                WHEN A.ItemType = N'LAST_FIX' THEN N'🔧'
                ELSE N'•'
              END AS CardIcon

            , CASE
                WHEN A.ItemType = N'MAIN' THEN N'card-main'
                WHEN A.ItemType = N'DETAIL' THEN N'card-detail'
                WHEN A.ItemType = N'LAST_TEST' THEN N'card-test'
                WHEN A.ItemType = N'LAST_FIX' THEN N'card-fix'
                ELSE N'card-normal'
              END AS CardCssClass

            , CASE
                WHEN A.ItemType = N'MAIN' THEN N'Công việc chính'
                WHEN A.ItemType = N'DETAIL' THEN N'Công việc chi tiết'
                WHEN A.ItemType = N'LAST_TEST' THEN N'Phiếu test gần nhất'
                WHEN A.ItemType = N'LAST_FIX' THEN N'Phiếu fix gần nhất'
                ELSE N''
              END AS CardTypeText

            , CASE
                WHEN A.ItemType = N'MAIN' THEN A.TenCongViec
                WHEN A.ItemType = N'DETAIL' THEN CONCAT(A.TenCongViec, N' → ', A.TenCongViecCon)
                WHEN A.ItemType IN (N'LAST_TEST', N'LAST_FIX') THEN CONCAT(A.TenCongViec, N' → ', A.TenCongViecCon)
                ELSE A.TenCongViec
              END AS RelationText

            , CAST(CASE
                    WHEN A.ItemType = N'MAIN'      AND A.KanbanTrangThaiId = 5 THEN 1
                    WHEN A.ItemType = N'DETAIL'    AND A.KanbanTrangThaiId = 5 THEN 1
                    WHEN A.ItemType = N'LAST_TEST' AND A.KanbanTrangThaiId = 4 THEN 1
                    WHEN A.ItemType = N'LAST_FIX'  AND A.KanbanTrangThaiId = 5 THEN 1
                    ELSE 0 END AS BIT) AS NeedApprove

            , CASE
                WHEN A.ItemType = N'LAST_TEST' AND A.KanbanTrangThaiId = 4 THEN N'CẦN TEST / DUYỆT'
                WHEN A.ItemType = N'LAST_FIX'  AND A.KanbanTrangThaiId = 5 THEN N'CẦN XEM FIX'
                WHEN A.ItemType = N'MAIN'      AND A.KanbanTrangThaiId = 5 THEN N'CẦN DUYỆT'
                WHEN A.ItemType = N'DETAIL'    AND A.KanbanTrangThaiId = 5 THEN N'CẦN DUYỆT'
                ELSE N''
              END AS NeedApproveText

            , CASE
                WHEN A.KanbanTrangThaiId = 1 THEN N'Mới'
                WHEN A.KanbanTrangThaiId = 2 THEN N'Đã giao'
                WHEN A.KanbanTrangThaiId = 3 THEN N'Đang làm'
                WHEN A.KanbanTrangThaiId = 4 THEN N'Kiểm tra / Test'
                WHEN A.KanbanTrangThaiId = 5 THEN N'Lỗi / Sửa'
                WHEN A.KanbanTrangThaiId = 6 THEN N'Hoàn thành'
                ELSE N'Khác'
              END AS KanbanColumnTitle
        FROM ROLE_DATA A
    ),

    PERMISSION_DATA AS
    (
        SELECT
              U.*

            , CAST(CASE WHEN @IsCEO = 1 THEN 1 ELSE 0 END AS BIT) AS IsCeoRole
            , CAST(CASE WHEN U.IsLeaderScope = 1 THEN 1 ELSE 0 END AS BIT) AS IsManagerRole
            , CAST(CASE WHEN U.CanWork = 1 THEN 1 ELSE 0 END AS BIT) AS IsWorkerRole
            , CAST(CASE WHEN U.CanTest = 1 THEN 1 ELSE 0 END AS BIT) AS IsTesterRole

            , CAST(CASE
                    WHEN @IsCEO = 1 OR U.IsLeaderScope = 1
                    THEN 1 ELSE 0
                  END AS BIT) AS CanAssign

            , CAST(CASE
                    WHEN U.KanbanTrangThaiId = 2
                         AND (@IsCEO = 1 OR U.IsLeaderScope = 1 OR U.CanWork = 1)
                    THEN 1 ELSE 0
                  END AS BIT) AS CanStartWork

            , CAST(CASE
                    WHEN U.ItemType = N'MAIN'
                         AND U.KanbanTrangThaiId IN (1,2,3,4,5,6)
                         AND (@IsCEO = 1 OR U.IsLeaderScope = 1 OR U.CanWork = 1)
                    THEN 1 ELSE 0
                  END AS BIT) AS CanEditMain

            , CAST(CASE
                    WHEN U.ItemType = N'DETAIL'
                         AND U.KanbanTrangThaiId IN (1,2,3,5,6)
                         AND (@IsCEO = 1 OR U.IsLeaderScope = 1 OR U.CanWork = 1)
                    THEN 1 ELSE 0
                  END AS BIT) AS CanEditDetail

            , CAST(CASE
                    WHEN U.ItemType = N'MAIN'
                         AND U.KanbanTrangThaiId IN (1,2)
                         AND (@IsCEO = 1 OR U.IsLeaderScope = 1)
                    THEN 1 ELSE 0
                  END AS BIT) AS CanDeleteMain

            , CAST(CASE
                    WHEN U.ItemType = N'DETAIL'
                         AND U.KanbanTrangThaiId IN (1,2,3)
                         AND (@IsCEO = 1 OR U.IsLeaderScope = 1 OR U.CanWork = 1)
                    THEN 1 ELSE 0
                  END AS BIT) AS CanDeleteDetail

            , CAST(CASE
                    WHEN U.ItemType = N'MAIN'
                         AND U.KanbanTrangThaiId IN (2,3)
                         AND (@IsCEO = 1 OR U.IsLeaderScope = 1 OR U.CanWork = 1)
                    THEN 1 ELSE 0
                  END AS BIT) AS CanAddDetail

            , CAST(CASE
                    WHEN U.ItemType = N'DETAIL'
                         AND U.KanbanTrangThaiId = 3
                         AND (@IsCEO = 1 OR U.IsLeaderScope = 1 OR U.CanWork = 1)
                    THEN 1 ELSE 0
                  END AS BIT) AS CanChooseTester

            , CAST(CASE
                    WHEN U.ItemType = N'DETAIL'
                         AND U.KanbanTrangThaiId = 3
                         AND (@IsCEO = 1 OR U.IsLeaderScope = 1 OR U.CanWork = 1)
                    THEN 1 ELSE 0
                  END AS BIT) AS CanSendTest

            , CAST(CASE
                    WHEN U.ItemType = N'LAST_TEST'
                         AND U.KanbanTrangThaiId = 4
                         AND (@IsCEO = 1 OR U.IsLeaderScope = 1 OR U.CanTest = 1)
                    THEN 1 ELSE 0
                  END AS BIT) AS CanReportTest

            , CAST(CASE
                    WHEN U.ItemType = N'LAST_TEST'
                         AND U.KanbanTrangThaiId = 4
                         AND (@IsCEO = 1 OR U.IsLeaderScope = 1 OR U.CanTest = 1)
                    THEN 1 ELSE 0
                  END AS BIT) AS CanPassTest

            , CAST(CASE
                    WHEN U.ItemType = N'LAST_TEST'
                         AND U.KanbanTrangThaiId = 4
                         AND (@IsCEO = 1 OR U.IsLeaderScope = 1 OR U.CanTest = 1)
                    THEN 1 ELSE 0
                  END AS BIT) AS CanFailTest

            , CAST(CASE
                    WHEN U.ItemType = N'LAST_FIX'
                         AND U.KanbanTrangThaiId = 5
                         AND
                         (
                             @IsCEO = 1
                             OR U.IsLeaderScope = 1
                             OR (@CurrentUserId IS NOT NULL AND U.NguoiThucHienId = @CurrentUserId)
                             OR (
                                    ISNULL(U.NguoiXuLyLoiId, '00000000-0000-0000-0000-000000000000') <> '00000000-0000-0000-0000-000000000000'
                                    AND U.NguoiXuLyLoiId = @CurrentUserId
                                )
                             OR (
                                    ISNULL(LTRIM(RTRIM(U.NguoiFix)), N'') <> N''
                                    AND LOWER(LTRIM(RTRIM(U.NguoiFix))) = LOWER(LTRIM(RTRIM(@CurrentUserName)))
                                )
                         )
                    THEN 1 ELSE 0
                  END AS BIT) AS CanUpdateFix

            , CAST(CASE
                    WHEN U.ItemType = N'LAST_FIX'
                         AND U.KanbanTrangThaiId = 5
                         AND
                         (
                             ISNULL(U.SoGioFix, 0) > 0
                             OR ISNULL(LTRIM(RTRIM(U.YeuCauFix)), N'') <> N''
                             OR ISNULL(LTRIM(RTRIM(U.NoiDungLoi)), N'') <> N''
                             OR ISNULL(LTRIM(RTRIM(U.NguoiFix)), N'') <> N''
                         )
                         AND
                         (
                             @IsCEO = 1
                             OR U.IsLeaderScope = 1
                             OR (@CurrentUserId IS NOT NULL AND U.NguoiThucHienId = @CurrentUserId)
                             OR (
                                    ISNULL(U.NguoiXuLyLoiId, '00000000-0000-0000-0000-000000000000') <> '00000000-0000-0000-0000-000000000000'
                                    AND U.NguoiXuLyLoiId = @CurrentUserId
                                )
                             OR (
                                    ISNULL(LTRIM(RTRIM(U.NguoiFix)), N'') <> N''
                                    AND LOWER(LTRIM(RTRIM(U.NguoiFix))) = LOWER(LTRIM(RTRIM(@CurrentUserName)))
                                )
                         )
                    THEN 1 ELSE 0
                  END AS BIT) AS CanRetest

            , CAST(CASE
                    WHEN U.ItemType = N'MAIN'
                         AND U.KanbanTrangThaiId IN (2,3,4,5)
                         AND (@IsCEO = 1 OR U.IsLeaderScope = 1)
                    THEN 1 ELSE 0
                  END AS BIT) AS CanCloseMain

            , CAST(CASE
                    WHEN U.KanbanTrangThaiId = 6
                         AND (@IsCEO = 1 OR U.IsLeaderScope = 1)
                    THEN 1 ELSE 0
                  END AS BIT) AS CanReopen

            , CAST(CASE
                    WHEN U.KanbanTrangThaiId = 1 AND U.ItemType = N'MAIN'
                         AND (@IsCEO = 1 OR U.IsLeaderScope = 1) THEN 1
                    WHEN U.KanbanTrangThaiId = 2 AND U.ItemType = N'MAIN'
                         AND (@IsCEO = 1 OR U.IsLeaderScope = 1 OR U.CanWork = 1) THEN 1
                    WHEN U.KanbanTrangThaiId = 3 AND U.ItemType = N'MAIN'
                         AND (@IsCEO = 1 OR U.IsLeaderScope = 1 OR U.CanWork = 1) THEN 1
                    WHEN U.KanbanTrangThaiId = 3 AND U.ItemType = N'DETAIL'
                         AND (@IsCEO = 1 OR U.IsLeaderScope = 1 OR U.CanWork = 1) THEN 1
                    WHEN U.KanbanTrangThaiId = 4 AND U.ItemType = N'LAST_TEST'
                         AND (@IsCEO = 1 OR U.IsLeaderScope = 1 OR U.CanTest = 1) THEN 1
                    WHEN U.KanbanTrangThaiId = 5 AND U.ItemType = N'LAST_FIX'
                         AND (@IsCEO = 1 OR U.IsLeaderScope = 1 OR U.CanWork = 1) THEN 1
                    WHEN U.KanbanTrangThaiId = 6
                         AND (@IsCEO = 1 OR U.IsLeaderScope = 1) THEN 1
                    ELSE 0
                  END AS BIT) AS CanDrag

            , CAST(
                CASE
                    WHEN U.KanbanTrangThaiId = 1 AND U.ItemType = N'MAIN'
                         AND (@IsCEO = 1 OR U.IsLeaderScope = 1)
                    THEN N'2'

                    WHEN U.KanbanTrangThaiId = 2 AND U.ItemType = N'MAIN'
                         AND (@IsCEO = 1 OR U.IsLeaderScope = 1 OR U.CanWork = 1)
                    THEN N'3,6'

                    WHEN U.KanbanTrangThaiId = 3 AND U.ItemType = N'MAIN'
                         AND (@IsCEO = 1 OR U.IsLeaderScope = 1 OR U.CanWork = 1)
                    THEN N'4,6'

                    WHEN U.KanbanTrangThaiId = 3 AND U.ItemType = N'DETAIL'
                         AND (@IsCEO = 1 OR U.IsLeaderScope = 1 OR U.CanWork = 1)
                    THEN N'4'

                    WHEN U.KanbanTrangThaiId = 4 AND U.ItemType = N'LAST_TEST'
                         AND (@IsCEO = 1 OR U.IsLeaderScope = 1 OR U.CanTest = 1)
                    THEN N'5,6'

                    WHEN U.KanbanTrangThaiId = 5 AND U.ItemType = N'LAST_FIX'
                         AND (@IsCEO = 1 OR U.IsLeaderScope = 1 OR U.CanWork = 1)
                    THEN N'4'

                    WHEN U.KanbanTrangThaiId = 6
                         AND (@IsCEO = 1 OR U.IsLeaderScope = 1)
                    THEN N'3'

                    ELSE N''
                END
              AS NVARCHAR(50)) AS AllowedNextKanban

            , CAST(
                CASE
                    WHEN @IsCEO = 1 THEN N'CEO'
                    WHEN U.IsLeaderScope = 1 AND U.CanTest = 1 THEN N'MANAGER_TESTER'
                    WHEN U.IsLeaderScope = 1 THEN N'MANAGER'
                    WHEN U.CanTest = 1 THEN N'TESTER'
                    WHEN U.CanWork = 1 THEN N'USER'
                    ELSE N'VIEWER'
                END
              AS NVARCHAR(50)) AS RoleCode
        FROM UI_DATA U
    ),

    /* 02/12/2026 (đợt 4): XẾP HẠNG + CẮT N thẻ/cột TRƯỚC khi dựng HTML nút thao tác (ACTION_DATA rất nặng) —
       trước đây dựng ActionHtml cho MỌI việc (~2.200 dòng) rồi mới cắt còn 50/cột. Kết quả giữ nguyên. */
    RANK_PRE AS
    (
        SELECT
              P.*
            , ROW_NUMBER() OVER
              (
                    PARTITION BY P.KanbanTrangThaiId
                    ORDER BY
                        CASE WHEN P.NeedApprove = 1 THEN 0 ELSE 1 END,
                        CASE WHEN P.IsQuaHan = 1 THEN 0 ELSE 1 END,
                        CASE WHEN P.DuKienDenNgay IS NULL THEN 1 ELSE 0 END,
                        P.DuKienDenNgay,
                        P.RootId,
                        P.GroupSort,
                        ISNULL(P.SortDate, P.NgayTao) DESC,
                        P.Priority DESC,
                        P.TenCongViec,
                        P.TenCongViecCon
              ) AS RN
            , COUNT(1) OVER (PARTITION BY P.KanbanTrangThaiId) AS TongCot
        FROM PERMISSION_DATA P
        WHERE P.KanbanTrangThaiId IS NOT NULL
    ),

    ACTION_DATA AS
    (
        SELECT
              F.Id
            , F.RootId
            , F.ParentCardId
            , F.CardLevel
            , F.GroupSort
            , F.ItemType
            , F.CardIcon
            , F.CardCssClass
            , F.CardTypeText
            , F.RelationText
            , F.NeedApprove
            , F.NeedApproveText

            , F.ChiTietId
            , F.LoiId
            , F.Loi_Id
            , F.CongViecId
            , F.CongViecCha
            , F.TenCongViecCon
            , F.TenCongViec
            , F.DuAnId
            , F.TenDuAn
            , F.GiaiDoanId
            , F.GiaiDoan
            , F.NguoiThucHienId
            , F.NguoiThucHien
            , F.NguoiKiemTraId
            , F.NguoiKiemTra
            , F.AssignTo
            , F.AssignName
            , F.AssignToName
            , F.TrangThaiText
            , F.TrangThaiId
            , F.TrangThai
            , F.DuKienTuNgay
            , F.DuKienDenNgay
            , F.GioCongDuKien
            , F.ThucTeTuNgay
            , F.ThucTeDenNgay
            , F.SoGioThucTe
            , F.ThoiGianTest
            , F.TongThoiGianThucHien
            , F.TienDo
            , F.KetQuaCongViec
            , F.HuongDanSuDungNhanh
            , F.GhiChu
            , F.NgayTao
            , F.NgaySua
            , F.NgayHoanThanh
            , F.IsXacNhan
            , F.SoChiTiet
            , F.SoLoi
            , F.SoLoiChuaFix
            , F.Priority
            , F.BlockedFlag
            , F.Weight
            , F.NguoiXuLyLoi
            , F.NguoiXuLyLoiId
            , F.TinhChatTienDo
            , F.KanbanTrangThaiId
            , F.NoiDungTest
            , F.NoiDungLoi
            , F.NguoiFix
            , F.NguoiTest

            , CONVERT(NVARCHAR(MAX),
                CONCAT(
                    N'<div class="qcv-card-actions">',

                    CASE
                        WHEN F.ItemType = N'MAIN'
                        THEN CONCAT(
                            N'<button type="button" class="btn btn-outline-secondary btn-sm me-1 mb-1" ',
                            N'onclick="QCVPRO.openTree(''',
                            CONVERT(NVARCHAR(36), F.RootId),
                            N''')"><i class="fa fa-sitemap me-1"></i>Cây việc</button>'
                        )
                        ELSE N''
                    END,

                    CASE
                        WHEN F.KanbanTrangThaiId = 1 AND F.ItemType = N'MAIN' AND F.CanAssign = 1
                        THEN CONCAT(
                            N'<button type="button" class="btn btn-outline-success btn-sm me-1 mb-1" ',
                            N'onclick="QCVPRO.openPopupGiaoViec(''',
                            CONVERT(NVARCHAR(36), F.RootId),
                            N''')"><i class="fa fa-share me-1"></i>Giao việc</button>',

                            N'<button type="button" class="btn btn-outline-warning btn-sm me-1 mb-1" ',
                            N'onclick="QCVPRO.SuaViecChinh(''',
                            CONVERT(NVARCHAR(36), F.RootId),
                            N''')"><i class="fa fa-edit me-1"></i>Sửa</button>',

                            N'<button type="button" class="btn btn-outline-danger btn-sm me-1 mb-1" ',
                            N'onclick="QCVPRO.XoaViecChinh(''',
                            CONVERT(NVARCHAR(36), F.RootId),
                            N''')"><i class="fa fa-trash me-1"></i>Xóa</button>'
                        )
                        ELSE N''
                    END,

                    CASE
                        WHEN F.KanbanTrangThaiId = 2 AND F.ItemType = N'MAIN' AND F.CanStartWork = 1
                        THEN CONCAT(
                            N'<button type="button" class="btn btn-outline-primary btn-sm me-1 mb-1" ',
                            N'onclick="QCVPRO.openPopupBatDauCongViec(''',
                            CONVERT(NVARCHAR(36), F.RootId),
                            N''')"><i class="fa fa-play me-1"></i>Bắt đầu làm</button>'
                        )
                        ELSE N''
                    END,

                    CASE
                        WHEN F.KanbanTrangThaiId = 2 AND F.ItemType = N'MAIN' AND F.CanAddDetail = 1
                        THEN CONCAT(
                            N'<button type="button" class="btn btn-outline-primary btn-sm me-1 mb-1" ',
                            N'onclick="QCVPRO.openPopupChiTiet(''',
                            CONVERT(NVARCHAR(36), F.RootId),
                            N''')"><i class="fa fa-plus me-1"></i>Thêm chi tiết</button>'
                        )
                        ELSE N''
                    END,

                    CASE
                        WHEN F.KanbanTrangThaiId = 2 AND F.ItemType = N'MAIN' AND F.CanEditMain = 1
                        THEN CONCAT(
                            N'<button type="button" class="btn btn-outline-warning btn-sm me-1 mb-1" ',
                            N'onclick="QCVPRO.SuaViecChinh(''',
                            CONVERT(NVARCHAR(36), F.RootId),
                            N''')"><i class="fa fa-edit me-1"></i>Sửa</button>'
                        )
                        ELSE N''
                    END,

                    CASE
                        WHEN F.KanbanTrangThaiId = 2 AND F.ItemType = N'MAIN' AND F.CanCloseMain = 1
                        THEN CONCAT(
                            N'<button type="button" class="btn btn-outline-success btn-sm me-1 mb-1" ',
                            N'onclick="QCVPRO.KetThucCongViec(''',
                            CONVERT(NVARCHAR(36), F.RootId),
                            N''')"><i class="fa fa-check-circle me-1"></i>Kết thúc</button>'
                        )
                        ELSE N''
                    END,

                    CASE
                        WHEN F.KanbanTrangThaiId = 2 AND F.ItemType = N'MAIN' AND F.CanDeleteMain = 1
                        THEN CONCAT(
                            N'<button type="button" class="btn btn-outline-danger btn-sm me-1 mb-1" ',
                            N'onclick="QCVPRO.XoaViecChinh(''',
                            CONVERT(NVARCHAR(36), F.RootId),
                            N''')"><i class="fa fa-trash me-1"></i>Xóa</button>'
                        )
                        ELSE N''
                    END,

                    CASE
                        WHEN F.KanbanTrangThaiId = 3 AND F.ItemType = N'MAIN' AND F.CanAddDetail = 1
                        THEN CONCAT(
                            N'<button type="button" class="btn btn-outline-primary btn-sm me-1 mb-1" ',
                            N'onclick="QCVPRO.openPopupChiTiet(''',
                            CONVERT(NVARCHAR(36), F.RootId),
                            N''')"><i class="fa fa-plus me-1"></i>Thêm chi tiết</button>'
                        )
                        ELSE N''
                    END,

                    CASE
                        WHEN F.KanbanTrangThaiId = 3 AND F.ItemType = N'MAIN' AND F.CanEditMain = 1
                        THEN CONCAT(
                            N'<button type="button" class="btn btn-outline-warning btn-sm me-1 mb-1" ',
                            N'onclick="QCVPRO.SuaViecChinh(''',
                            CONVERT(NVARCHAR(36), F.RootId),
                            N''')"><i class="fa fa-edit me-1"></i>Sửa</button>'
                        )
                        ELSE N''
                    END,

                    CASE
                        WHEN F.KanbanTrangThaiId = 3 AND F.ItemType = N'MAIN' AND F.CanCloseMain = 1
                        THEN CONCAT(
                            N'<button type="button" class="btn btn-outline-success btn-sm me-1 mb-1" ',
                            N'onclick="QCVPRO.HoanThanhViecChinh(''',
                            CONVERT(NVARCHAR(36), F.RootId),
                            N''')"><i class="fa fa-flag-checkered me-1"></i>Hoàn thành</button>'
                        )
                        ELSE N''
                    END,

                    CASE
                        WHEN F.KanbanTrangThaiId IN (4,5) AND F.ItemType = N'MAIN' AND F.CanEditMain = 1
                        THEN CONCAT(
                            N'<button type="button" class="btn btn-outline-warning btn-sm me-1 mb-1" ',
                            N'onclick="QCVPRO.SuaViecChinh(''',
                            CONVERT(NVARCHAR(36), F.RootId),
                            N''')"><i class="fa fa-edit me-1"></i>Sửa</button>'
                        )
                        ELSE N''
                    END,

                    CASE
                        WHEN F.KanbanTrangThaiId IN (4,5) AND F.ItemType = N'MAIN' AND F.CanCloseMain = 1
                        THEN CONCAT(
                            N'<button type="button" class="btn btn-outline-success btn-sm me-1 mb-1" ',
                            N'onclick="QCVPRO.KetThucCongViec(''',
                            CONVERT(NVARCHAR(36), F.RootId),
                            N''')"><i class="fa fa-check-circle me-1"></i>Kết thúc</button>'
                        )
                        ELSE N''
                    END,

                    CASE
                        WHEN F.ItemType = N'DETAIL' AND F.KanbanTrangThaiId IN (1,2,3,6) AND F.CanEditDetail = 1
                        THEN CONCAT(
                            N'<button type="button" class="btn btn-outline-warning btn-sm me-1 mb-1" ',
                            N'onclick="QCVPRO.SuaViecChiTiet(''',
                            CONVERT(NVARCHAR(36), F.ChiTietId),
                            N''')"><i class="fa fa-edit me-1"></i>',
                            CASE WHEN F.KanbanTrangThaiId = 6 THEN N'Xem / sửa chi tiết' ELSE N'Sửa chi tiết' END,
                            N'</button>'
                        )
                        ELSE N''
                    END,

                    CASE
                        WHEN F.ItemType = N'DETAIL' AND F.KanbanTrangThaiId = 3 AND F.CanSendTest = 1
                        THEN CONCAT(
                            N'<button type="button" class="btn btn-outline-primary btn-sm me-1 mb-1" ',
                            N'onclick="QCVPRO.openPopupGuiTest(''',
                            CONVERT(NVARCHAR(36), F.RootId),
                            N''',''',
                            CONVERT(NVARCHAR(36), F.ChiTietId),
                            N''')"><i class="fa fa-vial me-1"></i>Gửi test</button>',

                            N'<button type="button" class="btn btn-outline-info btn-sm me-1 mb-1" ',
                            N'onclick="QCVPRO.openPopupBaoCaoTestLoi(''',
                            CONVERT(NVARCHAR(36), F.RootId),
                            N''',''',
                            CONVERT(NVARCHAR(36), F.ChiTietId),
                            N''')"><i class="fa fa-bug me-1"></i>Thêm KQ test</button>'
                        )
                        ELSE N''
                    END,

                    CASE
                        WHEN F.ItemType = N'DETAIL' AND F.KanbanTrangThaiId IN (1,2,3) AND F.CanDeleteDetail = 1
                        THEN CONCAT(
                            N'<button type="button" class="btn btn-outline-danger btn-sm me-1 mb-1" ',
                            N'onclick="QCVPRO.XoaViecChiTiet(''',
                            CONVERT(NVARCHAR(36), F.ChiTietId),
                            N''')"><i class="fa fa-trash me-1"></i>Xóa chi tiết</button>'
                        )
                        ELSE N''
                    END,

                    CASE
                        WHEN F.ItemType = N'DETAIL' AND F.KanbanTrangThaiId = 5 AND F.CanEditDetail = 1
                        THEN CONCAT(
                            N'<button type="button" class="btn btn-outline-warning btn-sm me-1 mb-1" ',
                            N'onclick="QCVPRO.SuaViecChiTiet(''',
                            CONVERT(NVARCHAR(36), F.ChiTietId),
                            N''')"><i class="fa fa-edit me-1"></i>Sửa chi tiết</button>'
                        )
                        ELSE N''
                    END,

                    CASE
                        WHEN F.ItemType = N'DETAIL' AND F.KanbanTrangThaiId = 5 AND (@IsCEO = 1 OR F.IsLeaderScope = 1)
                        THEN CONCAT(
                            N'<button type="button" class="btn btn-outline-success btn-sm me-1 mb-1" ',
                            N'onclick="QCVPRO.DuyetViecChiTiet(''',
                            CONVERT(NVARCHAR(36), F.ChiTietId),
                            N''')"><i class="fa fa-check-circle me-1"></i>Duyệt</button>'
                        )
                        ELSE N''
                    END,

                    CASE
                        WHEN F.KanbanTrangThaiId = 4 AND F.ItemType = N'LAST_TEST' AND F.CanReportTest = 1
                        THEN CONCAT(
                            N'<button type="button" class="btn btn-outline-primary btn-sm me-1 mb-1" ',
                            N'onclick="QCVPRO.BaoCaoKetQuaTest(''',
                            CONVERT(NVARCHAR(36), ISNULL(F.LoiId, F.Id)),
                            N''')"><i class="fa fa-clipboard-check me-1"></i>Báo cáo KQ test</button>'
                        )
                        ELSE N''
                    END,

                    CASE
                        WHEN F.KanbanTrangThaiId = 4 AND F.ItemType = N'LAST_TEST' AND F.CanPassTest = 1
                        THEN CONCAT(
                            N'<button type="button" class="btn btn-outline-success btn-sm me-1 mb-1" ',
                            N'onclick="QCVPRO.openPopupPassTest(''',
                            CONVERT(NVARCHAR(36), ISNULL(F.LoiId, F.Id)),
                            N''')"><i class="fa fa-check-circle me-1"></i>Pass test</button>'
                        )
                        ELSE N''
                    END,

                    CASE
                        WHEN F.KanbanTrangThaiId = 4 AND F.ItemType = N'LAST_TEST' AND F.CanFailTest = 1
                        THEN CONCAT(
                            N'<button type="button" class="btn btn-outline-danger btn-sm me-1 mb-1" ',
                            N'onclick="QCVPRO.TraLoiTest(''',
                            CONVERT(NVARCHAR(36), ISNULL(F.LoiId, F.Id)),
                            N''')"><i class="fa fa-rotate-left me-1"></i>Trả lỗi</button>'
                        )
                        ELSE N''
                    END,

                    CASE
                        WHEN F.KanbanTrangThaiId = 4 AND F.ItemType = N'LAST_TEST' AND F.CanReportTest = 1
                        THEN CONCAT(
                            N'<button type="button" class="btn btn-outline-primary btn-sm me-1 mb-1" ',
                            N'onclick="QCVPRO.openPopupChuyenNguoiTest(''',
                            CONVERT(NVARCHAR(36), F.RootId),
                            N''',''',
                            CONVERT(NVARCHAR(36), F.ChiTietId),
                            N''')"><i class="fa fa-users-gear me-1"></i>Đổi người test</button>'
                        )
                        ELSE N''
                    END,

                    CASE
                        WHEN F.KanbanTrangThaiId = 5 AND F.ItemType = N'LAST_FIX' AND F.CanUpdateFix = 1
                        THEN CONCAT(
                            N'<button type="button" class="btn btn-outline-primary btn-sm me-1 mb-1" ',
                            N'onclick="QCVPRO.capNhatFix(''',
                            CONVERT(NVARCHAR(36), ISNULL(F.LoiId, F.Id)),
                            N''')"><i class="fa fa-wrench me-1"></i>Cập nhật fix</button>'
                        )
                        ELSE N''
                    END,

                    CASE
                        WHEN F.KanbanTrangThaiId = 5 AND F.ItemType = N'LAST_FIX' AND F.CanRetest = 1
                        THEN CONCAT(
                            N'<button type="button" class="btn btn-outline-info btn-sm me-1 mb-1" ',
                            N'onclick="QCVPRO.GuiLaiTest(''',
                            CONVERT(NVARCHAR(36), ISNULL(F.LoiId, F.Id)),
                            N''')"><i class="fa fa-vial-circle-check me-1"></i>Gửi lại test</button>'
                        )
                        ELSE N''
                    END,

                    CASE
                        WHEN F.KanbanTrangThaiId = 5 AND F.ItemType = N'LAST_FIX'
                             AND (@IsCEO = 1 OR F.IsLeaderScope = 1 OR F.CanTest = 1)
                        THEN CONCAT(
                            N'<button type="button" class="btn btn-outline-secondary btn-sm me-1 mb-1" ',
                            N'onclick="QCVPRO.openPopupChuyenNguoiTest(''',
                            CONVERT(NVARCHAR(36), F.RootId),
                            N''',''',
                            CONVERT(NVARCHAR(36), F.ChiTietId),
                            N''')"><i class="fa fa-users-gear me-1"></i>Đổi người test</button>'
                        )
                        ELSE N''
                    END,

                    CASE
                        WHEN F.KanbanTrangThaiId = 6 AND F.ItemType = N'MAIN' AND F.CanEditMain = 1
                        THEN CONCAT(
                            N'<button type="button" class="btn btn-outline-warning btn-sm me-1 mb-1" ',
                            N'onclick="QCVPRO.SuaViecChinh(''',
                            CONVERT(NVARCHAR(36), F.RootId),
                            N''')"><i class="fa fa-eye me-1"></i>Xem / sửa</button>'
                        )
                        ELSE N''
                    END,

                    CASE
                        WHEN F.KanbanTrangThaiId = 6 AND F.CanReopen = 1
                        THEN CONCAT(
                            N'<button type="button" class="btn btn-outline-danger btn-sm me-1 mb-1" ',
                            N'onclick="QCVPRO.MoLaiCongViec(''',
                            CONVERT(NVARCHAR(36), ISNULL(F.LoiId, F.Id)),
                            N''',''',
                            F.ItemType,
                            N''')"><i class="fa fa-rotate me-1"></i>Mở lại</button>'
                        )
                        ELSE N''
                    END,

                    N'</div>'
                )
            ) AS ActionHtml

            , F.SortDate
            , F.NgayBatDauHienThi
            , F.NgayKetThucHienThi
            , F.NgayHoanThanhHienThi
            , F.isTruongPhong
            , F.isCeo
            , F.YeuCauTest
            , F.YeuCauFix
            , F.SoGioTest
            , F.SoGioFix
            , F.ReturnCount
            , F.IsQuaHan
            , F.IsMyTask
            , F.IsMyTest
            , F.IsMyAssign
            , F.IsManagedTask
            , F.IsManagedTester
            , F.IsManagedAssign
            , F.IsManagedFixer
            , F.IsLeaderScope
            , F.CanWork
            , F.CanTest
            , F.CanDrag
            , F.AllowedNextKanban
            , F.KanbanColumnTitle

            , F.CanAssign
            , F.CanStartWork
            , F.CanEditMain
            , F.CanEditDetail
            , F.CanDeleteMain
            , F.CanDeleteDetail
            , F.CanAddDetail
            , F.CanChooseTester
            , F.CanSendTest
            , F.CanReportTest
            , F.CanPassTest
            , F.CanFailTest
            , F.CanUpdateFix
            , F.CanRetest
            , F.CanCloseMain
            , F.CanReopen
            , F.RoleCode

            , CAST(CASE WHEN F.ItemType = N'MAIN' THEN 1 ELSE 0 END AS BIT) AS IsMainItem
            , CAST(CASE WHEN F.ItemType = N'DETAIL' THEN 1 ELSE 0 END AS BIT) AS IsDetailItem
            , CAST(CASE WHEN F.ItemType = N'LAST_TEST' THEN 1 ELSE 0 END AS BIT) AS IsLastTestItem
            , CAST(CASE WHEN F.ItemType = N'LAST_FIX' THEN 1 ELSE 0 END AS BIT) AS IsLastFixItem
            , CAST(CASE WHEN F.ItemType IN (N'LAST_TEST', N'LAST_FIX') THEN 1 ELSE 0 END AS BIT) AS IsLoiItem
            , F.RN
            , F.TongCot
        FROM RANK_PRE F
        WHERE F.RN <= ISNULL(@TakePerColumn, 200)
    ),

    RANKED AS
    (
        SELECT A.*
        FROM ACTION_DATA A
        WHERE A.KanbanTrangThaiId IS NOT NULL
    )

    SELECT
          R.Id
        , R.TongCot
        , R.RootId
        , R.ParentCardId
        , R.CardLevel
        , R.GroupSort
        , R.ItemType
        , R.CardIcon
        , R.CardCssClass
        , R.CardTypeText
        , R.RelationText
        , R.NeedApprove
        , R.NeedApproveText

        , R.ChiTietId
        , R.LoiId
        , R.Loi_Id
        , R.CongViecId
        , R.CongViecCha
        , R.TenCongViecCon
        , R.TenCongViec
        , R.DuAnId
        , R.TenDuAn
        , R.GiaiDoanId
        , R.GiaiDoan
        , R.NguoiThucHienId
        , R.NguoiThucHien
        , R.NguoiKiemTraId
        , R.NguoiKiemTra
        , R.AssignTo
        , R.AssignName
        , R.AssignToName
        , R.TrangThaiText
        , R.TrangThaiId
        , R.TrangThai
        , R.DuKienTuNgay
        , R.DuKienDenNgay
        , R.GioCongDuKien
        , R.ThucTeTuNgay
        , R.ThucTeDenNgay
        , R.SoGioThucTe
        , R.ThoiGianTest
        , R.TongThoiGianThucHien
        , R.TienDo
        , R.KetQuaCongViec
        , R.HuongDanSuDungNhanh
        , R.GhiChu
        , R.NgayTao
        , R.NgaySua
        , R.NgayHoanThanh
        , R.IsXacNhan
        , R.SoChiTiet
        , R.SoLoi
        , R.SoLoiChuaFix
        , R.Priority
        , R.BlockedFlag
        , R.Weight
        , R.NguoiXuLyLoi
        , R.NguoiXuLyLoiId
        , R.TinhChatTienDo
        , R.KanbanTrangThaiId
        , R.NoiDungTest
        , R.NoiDungLoi
        , R.NguoiFix
        , R.NguoiTest
        , R.ActionHtml
        , R.SortDate
        , R.NgayBatDauHienThi
        , R.NgayKetThucHienThi
        , R.NgayHoanThanhHienThi
        , R.isTruongPhong
        , R.isCeo
        , R.YeuCauTest
        , R.YeuCauFix
        , R.SoGioTest
        , R.SoGioFix
        , R.ReturnCount
        , R.IsQuaHan
        , R.IsMyTask
        , R.IsMyTest
        , R.IsMyAssign
        , R.IsManagedTask
        , R.IsManagedTester
        , R.IsManagedAssign
        , R.IsManagedFixer
        , R.IsLeaderScope
        , R.CanWork
        , R.CanTest
        , R.CanDrag
        , R.AllowedNextKanban
        , R.KanbanColumnTitle

        , R.CanAssign
        , R.CanStartWork
        , R.CanEditMain
        , R.CanEditDetail
        , R.CanDeleteMain
        , R.CanDeleteDetail
        , R.CanAddDetail
        , R.CanChooseTester
        , R.CanSendTest
        , R.CanReportTest
        , R.CanPassTest
        , R.CanFailTest
        , R.CanUpdateFix
        , R.CanRetest
        , R.CanCloseMain
        , R.CanReopen
        , R.RoleCode

        , CAST(CASE WHEN R.ItemType = N'MAIN' THEN 1 ELSE 0 END AS BIT) AS IsMainItem
        , CAST(CASE WHEN R.ItemType = N'DETAIL' THEN 1 ELSE 0 END AS BIT) AS IsDetailItem
        , CAST(CASE WHEN R.ItemType = N'LAST_TEST' THEN 1 ELSE 0 END AS BIT) AS IsLastTestItem
        , CAST(CASE WHEN R.ItemType = N'LAST_FIX' THEN 1 ELSE 0 END AS BIT) AS IsLastFixItem
        , CAST(CASE WHEN R.ItemType IN (N'LAST_TEST', N'LAST_FIX') THEN 1 ELSE 0 END AS BIT) AS IsLoiItem
    FROM RANKED R
    WHERE R.RN <= ISNULL(@TakePerColumn, 200)
    ORDER BY
          R.KanbanTrangThaiId
        , R.RootId
        , R.GroupSort
        , R.SortDate DESC
        , R.TenCongViec
        , R.TenCongViecCon
    OPTION (MAXRECURSION 100);
END
