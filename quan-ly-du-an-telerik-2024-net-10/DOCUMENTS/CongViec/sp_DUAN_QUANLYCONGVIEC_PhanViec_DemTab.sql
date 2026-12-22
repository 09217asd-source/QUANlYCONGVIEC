/* ĐÃ CHẠY PROD + DEV 01/12/2026 — sp_DUAN_QUANLYCONGVIEC_PhanViec_DemTab
   01/12/2026: thêm cột ChuaXacDinh (việc chưa có người thực hiện); các tab khác không tính việc chưa có người thực hiện (trừ Việc đến).
   01/12/2026 (lần 2): lọc ngày theo GIAO NHAU [bắt đầu thực tế/dự kiến, kết thúc thực tế/hoàn thành/dự kiến] với kỳ chọn, hoặc có chi tiết hoàn thành trong kỳ.
   01/12/2026 (lần 3): số tab theo định nghĩa nghiệp vụ (Việc đến / Chờ xác nhận / Theo dõi / Tra cứu…), khớp _Paging_V3.
   CREATE OR ALTER, chạy lại nhiều lần được. Bản trước lưu ở _saoluu_*_truoc_01-12.sql. */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_QUANLYCONGVIEC_PhanViec_DemTab
(
    @iPhongBanId UNIQUEIDENTIFIER = NULL,
    @iDuAnId UNIQUEIDENTIFIER = NULL,
    @iGiaiDoanId UNIQUEIDENTIFIER = NULL,
    @iUserNameId UNIQUEIDENTIFIER = NULL,
    @iCongViecTrongGiaiDoanId UNIQUEIDENTIFIER = NULL,
    @iTrangThaiId INT = NULL,
    @iTuNgay DATETIME = NULL,
    @iDenNgay DATETIME = NULL,
    @iNguoiThucHienId UNIQUEIDENTIFIER = NULL,
    @iNguoiKiemTraId UNIQUEIDENTIFIER = NULL,
    @iAssignTo UNIQUEIDENTIFIER = NULL,
    @iTextSearch NVARCHAR(4000) = NULL,
    @iChuDauTu NVARCHAR(4000) = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @FilterTuNgay DATE = CONVERT(DATE, @iTuNgay);
    DECLARE @FilterDenNgayExclusive DATETIME2 = DATEADD(DAY, 1, CONVERT(DATETIME2, CONVERT(DATE, @iDenNgay)));
    SET @iTextSearch = NULLIF(LTRIM(RTRIM(@iTextSearch)), N'');
    SET @iChuDauTu = NULLIF(LTRIM(RTRIM(@iChuDauTu)), N'');
    SET @iTrangThaiId = ISNULL(@iTrangThaiId, 0);
    DECLARE @Username VARCHAR(256) = '', @IsCEO BIT = 0;

    SELECT TOP (1) @Username = ISNULL(TK.UserName, ''),
           @IsCEO = CASE WHEN LOWER(LTRIM(RTRIM(ISNULL(TK.UserName, '')))) = 'ceo' THEN 1 ELSE 0 END
    FROM dbo.TAIKHOAN TK WHERE TK.Id = @iUserNameId AND ISNULL(TK.IsDeleted, 0) = 0;

    IF ISNULL(@Username, '') = ''
    BEGIN
        SELECT CAST(0 AS INT) AS TatCa, CAST(0 AS INT) AS ChoDuyet, CAST(0 AS INT) AS HoanThanh, CAST(0 AS INT) AS CaNhan, CAST(0 AS INT) AS TheoDoi, CAST(0 AS INT) AS ViecDen, CAST(0 AS INT) AS ChuaXacDinh;
        RETURN;
    END;

    CREATE TABLE #MANAGED_USER (TaiKhoanId UNIQUEIDENTIFIER NOT NULL PRIMARY KEY);
    INSERT INTO #MANAGED_USER(TaiKhoanId)
    SELECT DISTINCT TKNQL.TaiKhoanId FROM dbo.TAIKHOAN_NGUOIQUANLY TKNQL
    WHERE TKNQL.NguoiQuanLyId = @iUserNameId AND ISNULL(TKNQL.IsDeleted, 0) = 0 AND TKNQL.TaiKhoanId IS NOT NULL;

    -- Tập nền: bộ lọc chung + quyền xem; giữ các cột mà từng tab ghi đè
    SELECT CV.TrangThaiId, CV.NguoiThucHienId, CV.NguoiKiemTraId, CV.AssignTo, ISNULL(CV.IsXacNhan, 0) AS IsXacNhan, LD.IsLanhDao,
           -- 01/12/2026: nhân viên của tôi (CEO = mọi người) / tôi liên quan (thực hiện, kiểm tra, AssignTo) — cùng quy tắc _Paging_V3
           CAST(CASE WHEN CV.NguoiThucHienId IS NULL THEN 0 WHEN @IsCEO = 1 THEN 1 WHEN NTH.NguoiQuanLyId = @iUserNameId THEN 1
                     WHEN EXISTS (SELECT 1 FROM #MANAGED_USER MU WHERE MU.TaiKhoanId = CV.NguoiThucHienId) THEN 1 ELSE 0 END AS BIT) AS IsNV,
           CAST(CASE WHEN CV.NguoiThucHienId = @iUserNameId OR CV.NguoiKiemTraId = @iUserNameId OR CV.AssignTo = @iUserNameId THEN 1 ELSE 0 END AS BIT) AS LQ
    INTO #BASE
    FROM dbo.DUAN_QUANLYCONGVIEC CV
    LEFT JOIN dbo.DUAN_QUANLYDUAN DA ON DA.Id = CV.DuAnId
    LEFT JOIN dbo.TAIKHOAN NTH ON NTH.Id = CV.NguoiThucHienId AND ISNULL(NTH.IsDeleted, 0) = 0
    OUTER APPLY (SELECT MIN(CT.NgayHoanThanh) AS NgayHoanThanhMin, MAX(CT.NgayHoanThanh) AS NgayHoanThanhMax
                 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT WHERE CT.CongViecId = CV.Id AND ISNULL(CT.IsDeleted, 0) = 0) CTDATE
    CROSS APPLY (SELECT COALESCE(CV.ThucTeTuNgay, CV.DuKienTuNgay, CV.NgayTao) AS Bat) KY0
    CROSS APPLY (SELECT KY0.Bat, COALESCE(CV.ThucTeDenNgay, CV.NgayHoanThanh, CTDATE.NgayHoanThanhMax, CV.DuKienDenNgay, KY0.Bat) AS Ket) KY
    CROSS APPLY (SELECT CAST(CASE
                    WHEN @IsCEO = 1 THEN 1
                    WHEN CV.NguoiThucHienId = @iUserNameId THEN 1
                    WHEN CV.NguoiKiemTraId = @iUserNameId THEN 1
                    WHEN CV.AssignTo = @iUserNameId THEN 1
                    WHEN DA.NguoiChuTriId = @iUserNameId THEN 1
                    WHEN NTH.NguoiQuanLyId = @iUserNameId THEN 1
                    WHEN EXISTS (SELECT 1 FROM #MANAGED_USER MU WHERE MU.TaiKhoanId = CV.NguoiThucHienId) THEN 1
                    WHEN EXISTS (SELECT 1 FROM #MANAGED_USER MU WHERE MU.TaiKhoanId = CV.NguoiKiemTraId) THEN 1
                    WHEN EXISTS (SELECT 1 FROM #MANAGED_USER MU WHERE MU.TaiKhoanId = CV.AssignTo) THEN 1
                    WHEN EXISTS (SELECT 1 FROM #MANAGED_USER MU WHERE MU.TaiKhoanId = DA.NguoiChuTriId) THEN 1
                    ELSE 0 END AS BIT) AS IsLanhDao) LD
    WHERE ISNULL(CV.IsDeleted, 0) = 0
      AND (@iDuAnId IS NULL OR CV.DuAnId = @iDuAnId)
      AND (@iGiaiDoanId IS NULL OR CV.GiaiDoanId = @iGiaiDoanId)
      AND (@iCongViecTrongGiaiDoanId IS NULL OR CV.CongViecGiaiDoanId = @iCongViecTrongGiaiDoanId)
      AND (@iPhongBanId IS NULL OR NTH.PhongBanId = @iPhongBanId)
      -- 01/12/2026: lọc ngày theo GIAO NHAU khoảng thời gian của việc [bắt đầu, kết thúc] với kỳ chọn, hoặc có chi tiết hoàn thành trong kỳ.
      -- (Trước: việc phải nằm trọn trong kỳ và lấy Ngày tạo làm ngày kết thúc → việc đang làm xuyên kỳ bị loại, việc tương lai lại lọt vào.)
      AND (@FilterTuNgay IS NULL OR @FilterDenNgayExclusive IS NULL OR (KY.Bat < @FilterDenNgayExclusive AND KY.Ket >= @FilterTuNgay)
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CTK WHERE CTK.CongViecId = CV.Id AND ISNULL(CTK.IsDeleted, 0) = 0 AND CTK.NgayHoanThanh >= @FilterTuNgay AND CTK.NgayHoanThanh < @FilterDenNgayExclusive))
      AND (@FilterTuNgay IS NULL OR @FilterDenNgayExclusive IS NOT NULL OR KY.Ket >= @FilterTuNgay)
      AND (@FilterDenNgayExclusive IS NULL OR @FilterTuNgay IS NOT NULL OR KY.Bat < @FilterDenNgayExclusive)
      AND (@iTextSearch IS NULL OR CV.TenCongViec LIKE N'%' + @iTextSearch + N'%' OR DA.TenDuAn LIKE N'%' + @iTextSearch + N'%'
           OR NTH.HoLot LIKE N'%' + @iTextSearch + N'%' OR NTH.Ten LIKE N'%' + @iTextSearch + N'%')
      AND (@iChuDauTu IS NULL OR DA.ChuDauTu COLLATE Latin1_General_CI_AI LIKE N'%' + @iChuDauTu + N'%' COLLATE Latin1_General_CI_AI)
      AND (LD.IsLanhDao = 1
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CTQ WHERE CTQ.CongViecId = CV.Id AND ISNULL(CTQ.IsDeleted, 0) = 0 AND CTQ.NguoiTao = @Username)
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_LOI LQ WHERE LQ.CongViecId = CV.Id AND ISNULL(LQ.IsDeleted, 0) = 0 AND LQ.NguoiTao = @Username));

    -- 01/12/2026: số trên tab theo định nghĩa nghiệp vụ (khớp _Paging_V3 @iTab). F = lọc trạng thái chung; P = lọc người + có người thực hiện.
    SELECT
        CAST(ISNULL(SUM(CASE WHEN P.NguoiNen = 1 AND P.F = 1 AND (B.IsNV = 1 OR B.LQ = 1) THEN 1 ELSE 0 END), 0) AS INT) AS TatCa,
        CAST(ISNULL(SUM(CASE WHEN P.NguoiNen = 1 AND P.F = 1 AND B.IsXacNhan = 0 AND ISNULL(B.TrangThaiId, 0) <> 6
                             AND (B.IsNV = 1 OR B.NguoiKiemTraId = @iUserNameId OR B.AssignTo = @iUserNameId) THEN 1 ELSE 0 END), 0) AS INT) AS ChoDuyet,
        CAST(ISNULL(SUM(CASE WHEN P.NguoiNen = 1 AND P.F = 1 AND B.TrangThaiId = 6 AND (B.IsNV = 1 OR B.LQ = 1) THEN 1 ELSE 0 END), 0) AS INT) AS HoanThanh,
        CAST(ISNULL(SUM(CASE WHEN P.NguoiNen = 1 AND P.F = 1 AND B.NguoiThucHienId = @iUserNameId THEN 1 ELSE 0 END), 0) AS INT) AS CaNhan,
        CAST(ISNULL(SUM(CASE WHEN P.NguoiNen = 1 AND P.F = 1 AND ISNULL(B.TrangThaiId, 0) <> 6 AND (B.IsNV = 1 OR B.LQ = 1) THEN 1 ELSE 0 END), 0) AS INT) AS TheoDoi,
        CAST(ISNULL(SUM(CASE WHEN P.NguoiLoc = 1 AND P.F = 1 AND B.AssignTo = @iUserNameId AND ISNULL(B.TrangThaiId, 0) <> 6 THEN 1 ELSE 0 END), 0) AS INT) AS ViecDen,
        CAST(ISNULL(SUM(CASE WHEN B.NguoiThucHienId IS NULL AND P.NguoiLoc = 1 AND P.F = 1 THEN 1 ELSE 0 END), 0) AS INT) AS ChuaXacDinh
    FROM #BASE B
    CROSS APPLY (SELECT
                    CASE WHEN B.NguoiThucHienId IS NOT NULL AND (@iNguoiThucHienId IS NULL OR B.NguoiThucHienId = @iNguoiThucHienId)
                              AND (@iNguoiKiemTraId IS NULL OR B.NguoiKiemTraId = @iNguoiKiemTraId)
                              AND (@iAssignTo IS NULL OR B.AssignTo = @iAssignTo) THEN 1 ELSE 0 END AS NguoiNen,
                    CASE WHEN (@iNguoiThucHienId IS NULL OR B.NguoiThucHienId = @iNguoiThucHienId)
                              AND (@iNguoiKiemTraId IS NULL OR B.NguoiKiemTraId = @iNguoiKiemTraId)
                              AND (@iAssignTo IS NULL OR B.AssignTo = @iAssignTo) THEN 1 ELSE 0 END AS NguoiLoc,
                    CASE WHEN @iTrangThaiId = 0 OR B.TrangThaiId = @iTrangThaiId THEN 1 ELSE 0 END AS F) P;

    DROP TABLE #BASE;
    DROP TABLE #MANAGED_USER;
END

GO
