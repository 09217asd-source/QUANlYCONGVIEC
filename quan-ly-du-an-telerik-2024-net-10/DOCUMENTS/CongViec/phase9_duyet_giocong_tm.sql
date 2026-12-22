/* =============================================================================
   Phase 9 (30/11/2026) — Duyệt giờ công theo tuần + Lập đợt thanh toán T&M
   Chuỗi: Bấm giờ / dòng chi tiết công việc (DUAN_QUANLYCONGVIEC_CHITIET.SoGioCong)
          → DUYỆT (DuyetGio = 1)  → Lập đợt T&M của hợp đồng LoaiTinhPhi = 1
          → DUAN_QUANLYDUAN_DOTTHANHTOAN (SoTien = giờ đã duyệt × DonGiaGio)
          → dòng giờ ghi DotThanhToanId (không tính phí 2 lần; xóa đợt thì giờ tự "chưa lập").
   Chỉ THÊM cột NULL (không đổi dữ liệu cũ, không đổi SP cũ). Idempotent. Chạy DEV trước rồi PROD.
   ============================================================================= */

/* ---------- 1. Cột duyệt trên dòng giờ công ---------- */
IF COL_LENGTH('dbo.DUAN_QUANLYCONGVIEC_CHITIET', 'DuyetGio') IS NULL
    ALTER TABLE dbo.DUAN_QUANLYCONGVIEC_CHITIET ADD DuyetGio TINYINT NULL;            -- NULL/0 chờ duyệt · 1 đã duyệt · 2 trả lại
IF COL_LENGTH('dbo.DUAN_QUANLYCONGVIEC_CHITIET', 'NguoiDuyetGio') IS NULL
    ALTER TABLE dbo.DUAN_QUANLYCONGVIEC_CHITIET ADD NguoiDuyetGio VARCHAR(256) NULL;
IF COL_LENGTH('dbo.DUAN_QUANLYCONGVIEC_CHITIET', 'NgayDuyetGio') IS NULL
    ALTER TABLE dbo.DUAN_QUANLYCONGVIEC_CHITIET ADD NgayDuyetGio DATETIME NULL;
IF COL_LENGTH('dbo.DUAN_QUANLYCONGVIEC_CHITIET', 'LyDoTraGio') IS NULL
    ALTER TABLE dbo.DUAN_QUANLYCONGVIEC_CHITIET ADD LyDoTraGio NVARCHAR(500) NULL;
IF COL_LENGTH('dbo.DUAN_QUANLYCONGVIEC_CHITIET', 'DotThanhToanId') IS NULL
    ALTER TABLE dbo.DUAN_QUANLYCONGVIEC_CHITIET ADD DotThanhToanId UNIQUEIDENTIFIER NULL; -- đợt T&M đã tính phí dòng giờ này
GO
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_DUAN_QLCV_CHITIET_DuyetGio')
    ALTER TABLE dbo.DUAN_QUANLYCONGVIEC_CHITIET WITH CHECK ADD CONSTRAINT CK_DUAN_QLCV_CHITIET_DuyetGio CHECK (DuyetGio IS NULL OR DuyetGio IN (0, 1, 2));
GO

/* ---------- 2. Danh sách giờ công theo kỳ (màn Duyệt giờ công) ----------
   Quyền duyệt (DuocDuyet = 1): ceo · chủ trì dự án · người kiểm tra công việc · người quản lý (trực tiếp hoặc TAIKHOAN_NGUOIQUANLY) của người ghi giờ.
   Không tự duyệt giờ của mình (trừ ceo). @iCuaToi = 1 → chỉ giờ của tôi (xem trạng thái duyệt).
   @iTrangThai: NULL tất cả · 0 chờ duyệt · 1 đã duyệt · 2 trả lại. */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_GIOCONG_GetList
(
    @iUserNameId UNIQUEIDENTIFIER,
    @iTuNgay DATETIME,
    @iDenNgay DATETIME,
    @iDuAnId UNIQUEIDENTIFIER = NULL,
    @iTrangThai INT = NULL,
    @iCuaToi BIT = 0
)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Tu DATE = CONVERT(DATE, @iTuNgay), @DenEx DATETIME = DATEADD(DAY, 1, CONVERT(DATETIME, CONVERT(DATE, @iDenNgay)));
    DECLARE @Username VARCHAR(256), @IsCEO BIT = 0;
    SELECT TOP (1) @Username = TK.UserName, @IsCEO = CASE WHEN LOWER(LTRIM(RTRIM(TK.UserName))) = 'ceo' THEN 1 ELSE 0 END
    FROM dbo.TAIKHOAN TK WHERE TK.Id = @iUserNameId AND ISNULL(TK.IsDeleted, 0) = 0;
    IF @Username IS NULL RETURN;

    CREATE TABLE #QL (TaiKhoanId UNIQUEIDENTIFIER NOT NULL PRIMARY KEY);
    INSERT INTO #QL SELECT DISTINCT TaiKhoanId FROM dbo.TAIKHOAN_NGUOIQUANLY WHERE NguoiQuanLyId = @iUserNameId AND ISNULL(IsDeleted, 0) = 0 AND TaiKhoanId IS NOT NULL;

    SELECT CT.Id, CT.NgayHoanThanh AS Ngay, CT.NguoiTao AS UserName,
           LTRIM(RTRIM(ISNULL(NG.HoLot, '') + N' ' + ISNULL(NG.Ten, ''))) AS HoTen,
           CV.DuAnId, DA.MaDuAn, DA.TenDuAn, CV.Id AS CongViecId, CV.TenCongViec, CT.TenCongViecCon,
           CAST(ISNULL(CT.SoGioCong, 0) AS FLOAT) AS SoGioCong, CAST(ISNULL(CT.IsOT, 0) AS BIT) AS IsOT,
           CAST(ISNULL(CT.DuyetGio, 0) AS INT) AS DuyetGio, CT.NguoiDuyetGio, CT.NgayDuyetGio, CT.LyDoTraGio,
           CASE WHEN DOT.Id IS NULL THEN NULL ELSE CT.DotThanhToanId END AS DotThanhToanId, DOT.TenDot,
           CAST(Q.DuocDuyet AS BIT) AS DuocDuyet
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
    JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = CT.CongViecId AND ISNULL(CV.IsDeleted, 0) = 0
    LEFT JOIN dbo.DUAN_QUANLYDUAN DA ON DA.Id = CV.DuAnId
    LEFT JOIN dbo.TAIKHOAN NG ON NG.UserName = CT.NguoiTao AND ISNULL(NG.IsDeleted, 0) = 0
    LEFT JOIN dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN DOT ON DOT.Id = CT.DotThanhToanId AND DOT.IsDeleted = 0
    CROSS APPLY (SELECT CASE
                    WHEN @IsCEO = 1 THEN 1
                    WHEN CT.NguoiTao = @Username THEN 0
                    WHEN DA.NguoiChuTriId = @iUserNameId THEN 1
                    WHEN CV.NguoiKiemTraId = @iUserNameId THEN 1
                    WHEN NG.NguoiQuanLyId = @iUserNameId THEN 1
                    WHEN EXISTS (SELECT 1 FROM #QL WHERE #QL.TaiKhoanId = NG.Id) THEN 1
                    ELSE 0 END AS DuocDuyet) Q
    WHERE ISNULL(CT.IsDeleted, 0) = 0
      AND ISNULL(CT.SoGioCong, 0) > 0
      AND CT.NgayHoanThanh >= @Tu AND CT.NgayHoanThanh < @DenEx
      AND (@iDuAnId IS NULL OR CV.DuAnId = @iDuAnId)
      AND (@iTrangThai IS NULL OR ISNULL(CT.DuyetGio, 0) = @iTrangThai)
      AND ((@iCuaToi = 1 AND CT.NguoiTao = @Username) OR (ISNULL(@iCuaToi, 0) = 0 AND Q.DuocDuyet = 1))
    ORDER BY HoTen, CT.NgayHoanThanh, DA.TenDuAn;

    DROP TABLE #QL;
END
GO

/* ---------- 3. Duyệt / trả lại / bỏ duyệt nhiều dòng ----------
   @iIds: danh sách Id cách nhau dấu phẩy. @iDuyet: 1 duyệt · 2 trả lại (bắt buộc lý do) · 0 bỏ duyệt.
   Chỉ dòng người dùng có quyền duyệt và CHƯA nằm trong đợt T&M còn hiệu lực. Trả về số dòng đã cập nhật. */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_GIOCONG_Duyet
(
    @iUserNameId UNIQUEIDENTIFIER,
    @iIds NVARCHAR(MAX),
    @iDuyet TINYINT,
    @iLyDo NVARCHAR(500) = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    IF @iDuyet NOT IN (0, 1, 2) BEGIN SELECT CAST(0 AS INT) AS SoDong, N'Trạng thái duyệt không hợp lệ' AS ThongBao; RETURN; END;
    SET @iLyDo = NULLIF(LTRIM(RTRIM(@iLyDo)), N'');
    IF @iDuyet = 2 AND @iLyDo IS NULL BEGIN SELECT CAST(0 AS INT) AS SoDong, N'Trả lại cần ghi lý do' AS ThongBao; RETURN; END;

    DECLARE @Username VARCHAR(256), @IsCEO BIT = 0;
    SELECT TOP (1) @Username = TK.UserName, @IsCEO = CASE WHEN LOWER(LTRIM(RTRIM(TK.UserName))) = 'ceo' THEN 1 ELSE 0 END
    FROM dbo.TAIKHOAN TK WHERE TK.Id = @iUserNameId AND ISNULL(TK.IsDeleted, 0) = 0;
    IF @Username IS NULL BEGIN SELECT CAST(0 AS INT) AS SoDong, N'Không xác định được người duyệt' AS ThongBao; RETURN; END;

    CREATE TABLE #QL (TaiKhoanId UNIQUEIDENTIFIER NOT NULL PRIMARY KEY);
    INSERT INTO #QL SELECT DISTINCT TaiKhoanId FROM dbo.TAIKHOAN_NGUOIQUANLY WHERE NguoiQuanLyId = @iUserNameId AND ISNULL(IsDeleted, 0) = 0 AND TaiKhoanId IS NOT NULL;

    DECLARE @Ids TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT INTO @Ids SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, LTRIM(RTRIM(value))) FROM STRING_SPLIT(@iIds, ',')
    WHERE TRY_CONVERT(UNIQUEIDENTIFIER, LTRIM(RTRIM(value))) IS NOT NULL;

    UPDATE CT SET
        DuyetGio = @iDuyet,
        NguoiDuyetGio = CASE WHEN @iDuyet = 0 THEN NULL ELSE @Username END,
        NgayDuyetGio = CASE WHEN @iDuyet = 0 THEN NULL ELSE GETDATE() END,
        LyDoTraGio = CASE WHEN @iDuyet = 2 THEN @iLyDo ELSE NULL END
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
    JOIN @Ids I ON I.Id = CT.Id
    JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = CT.CongViecId
    LEFT JOIN dbo.DUAN_QUANLYDUAN DA ON DA.Id = CV.DuAnId
    LEFT JOIN dbo.TAIKHOAN NG ON NG.UserName = CT.NguoiTao AND ISNULL(NG.IsDeleted, 0) = 0
    WHERE ISNULL(CT.IsDeleted, 0) = 0
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN D WHERE D.Id = CT.DotThanhToanId AND D.IsDeleted = 0)
      AND (@IsCEO = 1 OR (CT.NguoiTao <> @Username AND (DA.NguoiChuTriId = @iUserNameId OR CV.NguoiKiemTraId = @iUserNameId
           OR NG.NguoiQuanLyId = @iUserNameId OR EXISTS (SELECT 1 FROM #QL WHERE #QL.TaiKhoanId = NG.Id))));

    DECLARE @n INT = @@ROWCOUNT, @tong INT = (SELECT COUNT(*) FROM @Ids);
    SELECT @n AS SoDong,
           CASE WHEN @n = @tong THEN N'' ELSE CONCAT(@tong - @n, N' dòng bỏ qua (không có quyền duyệt hoặc đã lập đợt thanh toán)') END AS ThongBao;
    DROP TABLE #QL;
END
GO

/* ---------- 4. Lập đợt thanh toán T&M từ giờ đã duyệt ----------
   Hợp đồng phải LoaiTinhPhi = 1 (T&M) và có DonGiaGio > 0. Gom giờ ĐÃ DUYỆT, CHƯA lập đợt của dự án trong kỳ.
   @iXemTruoc = 1: chỉ tính, không ghi. Trả 1 dòng: Ok, ThongBao, DotThanhToanId, SoGio, DonGiaGio, SoTien, SoDong. */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_HOPDONG_LapDotTM
(
    @iUserNameId UNIQUEIDENTIFIER,
    @iHopDongId UNIQUEIDENTIFIER,
    @iTuNgay DATETIME,
    @iDenNgay DATETIME,
    @iXemTruoc BIT = 0
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @Tu DATE = CONVERT(DATE, @iTuNgay), @Den DATE = CONVERT(DATE, @iDenNgay);
    DECLARE @DuAnId UNIQUEIDENTIFIER, @Loai TINYINT, @DonGia DECIMAL(18, 2), @MaTT VARCHAR(3), @TyGia FLOAT, @Username VARCHAR(256);
    SELECT @Username = UserName FROM dbo.TAIKHOAN WHERE Id = @iUserNameId AND ISNULL(IsDeleted, 0) = 0;
    SELECT @DuAnId = DuAnId, @Loai = LoaiTinhPhi, @DonGia = DonGiaGio, @MaTT = MaTienTe, @TyGia = TyGia
    FROM dbo.DUAN_QUANLYDUAN_HOPDONG WHERE Id = @iHopDongId AND IsDeleted = 0;

    DECLARE @Loi NVARCHAR(300) =
        CASE WHEN @Username IS NULL THEN N'Không xác định được người lập'
             WHEN @DuAnId IS NULL THEN N'Không tìm thấy hợp đồng'
             WHEN ISNULL(@Loai, 0) <> 1 THEN N'Hợp đồng không tính phí theo giờ (T&M)'
             WHEN ISNULL(@DonGia, 0) <= 0 THEN N'Hợp đồng chưa có đơn giá giờ'
             WHEN @Tu IS NULL OR @Den IS NULL OR @Den < @Tu THEN N'Kỳ lập đợt không hợp lệ' END;
    IF @Loi IS NOT NULL
    BEGIN
        SELECT CAST(0 AS BIT) AS Ok, @Loi AS ThongBao, CAST(NULL AS UNIQUEIDENTIFIER) AS DotThanhToanId, CAST(0 AS FLOAT) AS SoGio, CAST(ISNULL(@DonGia, 0) AS FLOAT) AS DonGiaGio, CAST(0 AS FLOAT) AS SoTien, 0 AS SoDong;
        RETURN;
    END;

    DECLARE @Dong TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, SoGio FLOAT);
    INSERT INTO @Dong
    SELECT CT.Id, CAST(CT.SoGioCong AS FLOAT)
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
    JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = CT.CongViecId AND ISNULL(CV.IsDeleted, 0) = 0
    WHERE CV.DuAnId = @DuAnId AND ISNULL(CT.IsDeleted, 0) = 0 AND CT.DuyetGio = 1 AND ISNULL(CT.SoGioCong, 0) > 0
      AND CT.NgayHoanThanh >= @Tu AND CT.NgayHoanThanh < DATEADD(DAY, 1, @Den)
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN D WHERE D.Id = CT.DotThanhToanId AND D.IsDeleted = 0);

    DECLARE @SoGio FLOAT = ISNULL((SELECT SUM(SoGio) FROM @Dong), 0), @SoDong INT = (SELECT COUNT(*) FROM @Dong);
    DECLARE @SoTien FLOAT = ROUND(@SoGio * CAST(@DonGia AS FLOAT), 0);
    IF @SoDong = 0 OR ISNULL(@iXemTruoc, 0) = 1
    BEGIN
        SELECT CAST(CASE WHEN @SoDong > 0 THEN 1 ELSE 0 END AS BIT) AS Ok,
               CASE WHEN @SoDong = 0 THEN N'Không có giờ công đã duyệt nào chưa lập đợt trong kỳ' ELSE N'' END AS ThongBao,
               CAST(NULL AS UNIQUEIDENTIFIER) AS DotThanhToanId, @SoGio AS SoGio, CAST(@DonGia AS FLOAT) AS DonGiaGio, @SoTien AS SoTien, @SoDong AS SoDong;
        RETURN;
    END;

    DECLARE @DotId UNIQUEIDENTIFIER = NEWID();
    DECLARE @SoDot INT = ISNULL((SELECT MAX(SoDot) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE HopDongId = @iHopDongId AND IsDeleted = 0), 0) + 1;
    BEGIN TRAN;
        INSERT INTO dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN
            (Id, HopDongId, DuAnId, SoDot, TenDot, MocDieuKien, TyLePhanTram, SoTien, NgayDuKien, DaThanhToan, GhiChu,
             NgayTao, NguoiTao, IsActived, IsDeleted, MaTienTe, TyGia)
        VALUES
            (@DotId, @iHopDongId, @DuAnId, @SoDot,
             CONCAT(N'T&M ', FORMAT(@Tu, 'dd/MM'), N'–', FORMAT(@Den, 'dd/MM/yyyy')),
             CONCAT(N'Giờ công đã duyệt: ', FORMAT(@SoGio, 'N2', 'vi-VN'), N' giờ × ', FORMAT(@DonGia, 'N0', 'vi-VN'), N'/giờ (', @SoDong, N' dòng)'),
             NULL, @SoTien, @Den, 0, N'Lập tự động từ màn Duyệt giờ công',
             GETDATE(), @Username, 1, 0, @MaTT, @TyGia);
        UPDATE CT SET DotThanhToanId = @DotId
        FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT JOIN @Dong D ON D.Id = CT.Id;
    COMMIT;

    SELECT CAST(1 AS BIT) AS Ok, N'' AS ThongBao, @DotId AS DotThanhToanId, @SoGio AS SoGio, CAST(@DonGia AS FLOAT) AS DonGiaGio, @SoTien AS SoTien, @SoDong AS SoDong;
END
GO
