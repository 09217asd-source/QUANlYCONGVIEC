/* Rà soát IsDeleted 16/12/2026 — nhóm D: lỗi «Có lỗi», thống kê giờ theo dự án, dự án theo bước, cảnh báo lãnh đạo. Sinh từ định nghĩa đang sống trên DEV, chỉ chạy trên DEV. Phục hồi: D_DEV_phuchoi.sql */
GO
SET NOEXEC OFF
GO
DECLARE @sai nvarchar(max) = (SELECT STRING_AGG(CAST(x.Ten AS nvarchar(max)), N', ') FROM (VALUES
(N'sp_QCV_MoveStatusLoi','C78A810E9C6370EAA13AAA66E59FE35E67B9A7371027291B2707B438686A1DA2'),
(N'sp_QCV_Loi_GuiLaiTest','C3B429CCF087EC0CF2B911A04F58BCB41A09202E6ED93AE7260D777ABEAF761A'),
(N'sp_QCV_Loi_TraLoiTest','73021D54D2FC13EDDD33D94305E69EABF9D0FD7E054059D1780B3505BBE49671'),
(N'sp_QCV_Loi_CapNhatFix','144DE1F7A94925794A73202795E406C8A794D99CB3E615DDA60FE0E4D1E46DB2'),
(N'sp_DUAN_REMINDER_TOPBAR','0E50BDE98E4A8226356E674940B23AE19EF63BA20A2DD8DC30CE1824D7F7830C'),
(N'sp_DUAN_REMINDER_CHART_SUMMARY','E8B0CCE15E456C1D934385D4FF818BC7CA445C3852396C4852C6EE8F1FA45DEA'),
(N'sp_DUAN_REMINDER_DASHBOARD_ADVANCED','14B47E96413875DF54A4BBA9343017C1B6DA2B0B4C1471597BC70DDB76B0A4A8'),
(N'sp_DUAN_QUANLYCONGVIEC_LOI_GetListPaging_Duyet','D829A1AC10165605E3110B8AA225F85065E5F8E7880BDECF5409E91E29119ACB'),
(N'sp_DUAN_Timeline_Detail_Ngay_CongViec_Paging','8B76B3BD57F1EC774684D4497D19B7553DFF064A5E51034F5E3802B1A837D951'),
(N'sp_DUAN_QUANLYCONGVIEC_CHITIET_GetPaging_Duyet','256A106B4CE5B06945D22C7FE8908376D785796EBD3618E246C64D7908EBB3A0'),
(N'sp_DUAN_QUANLYCONGVIEC_CHITIET_GetPaging_Edit','1AB80047361409F22FBCE9871D29D728BC470FB7A8CEA1499E87EDE74977A223'),
(N'sp_DUAN_REMINDER_LEADER_WIDGETS','C2234FD1C67D31E0266559EF7702B31874CD830776070DB56618EA81B3DAB8D6'),
(N'sp_ThongKe_SoGioCongTheoDuAn','4BA6D89ECFB551790F76DD054753555C8C7B80282FD9AE7479B44C4E34B1F897'),
(N'sp_DUAN_DuAn_Theo_Buoc','EE75E639A64069F49A00941CF9C85D7FFF2CBF2E09CFB3C962B1D0F0BCA5C1F0')) x(Ten, Bam) LEFT JOIN sys.sql_modules m ON m.object_id = OBJECT_ID(N'dbo.' + x.Ten)
  WHERE m.object_id IS NULL OR CONVERT(varchar(64), HASHBYTES('SHA2_256', m.definition), 2) <> x.Bam);
IF DB_NAME() <> N'QUANLYDUAN_2024_DEV' SET @sai = N'SAI CSDL ' + DB_NAME();
IF @sai IS NOT NULL BEGIN RAISERROR(N'DỪNG, không vá gì — sinh lại bản vá bằng va.py. Đã đổi: %s', 10, 1, @sai) WITH NOWAIT; SET NOEXEC ON; END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_QCV_MoveStatusLoi]
(
    @LoiId UNIQUEIDENTIFIER,
    @CongViecId UNIQUEIDENTIFIER = NULL,
    @ChiTietCongViecId UNIQUEIDENTIFIER = NULL,
    @TrangThaiId INT,
    @AssignTo UNIQUEIDENTIFIER = NULL,
    @Mode NVARCHAR(50) = NULL,
    @ItemType NVARCHAR(50) = NULL,
    @NguoiSua NVARCHAR(256)
)
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        DECLARE @ModeLower NVARCHAR(50) = LOWER(LTRIM(RTRIM(ISNULL(@Mode, N''))));
        DECLARE @ItemTypeUpper NVARCHAR(50) = UPPER(LTRIM(RTRIM(ISNULL(@ItemType, N''))));
        DECLARE @Now DATETIME = GETDATE();

        IF @LoiId IS NULL
        BEGIN
            SELECT 0 AS Success, N'Không tìm thấy bản ghi lỗi/test.' AS Message;
            RETURN;
        END

        IF NOT EXISTS (
            SELECT 1
            FROM DUAN_QUANLYCONGVIEC_LOI
            WHERE Id = @LoiId
        )
        BEGIN
            SELECT 0 AS Success, N'Bản ghi lỗi/test không tồn tại.' AS Message;
            RETURN;
        END

        IF @TrangThaiId IS NULL OR @TrangThaiId NOT IN (3,4,5,6)
        BEGIN
            SELECT 0 AS Success, N'Trạng thái chuyển không hợp lệ.' AS Message;
            RETURN;
        END

        SELECT
            @CongViecId = ISNULL(@CongViecId, L.CongViecId),
            @ChiTietCongViecId = ISNULL(@ChiTietCongViecId, L.ChiTietCongViecId)
        FROM DUAN_QUANLYCONGVIEC_LOI L
        WHERE L.Id = @LoiId;

        UPDATE L
        SET
            L.TrangThaiId = CASE WHEN @TrangThaiId = 6 THEN 1 ELSE 0 END,   /* 16/12/2026: cột BIT, chỉ đóng khi Đạt; trước đây 3/4/5 cũng thành «đã đóng» */
            L.TrangThaiXuLyId = CASE WHEN @TrangThaiId IN (4, 5, 6) THEN @TrangThaiId ELSE L.TrangThaiXuLyId END,
            L.NguoiSua = @NguoiSua,
            L.NgaySua = @Now,
            L.IsCoLoi = CASE
                            WHEN @TrangThaiId = 5 THEN 1
                            WHEN @TrangThaiId = 6 THEN 0
                            ELSE L.IsCoLoi
                        END,
            L.NgayTest = CASE
                             WHEN @TrangThaiId = 4 AND L.NgayTest IS NULL THEN @Now
                             ELSE L.NgayTest
                         END,
            L.NgayFix = CASE
                            WHEN @TrangThaiId = 5 AND L.NgayFix IS NULL THEN @Now
                            ELSE L.NgayFix
                        END
        FROM DUAN_QUANLYCONGVIEC_LOI L
        WHERE L.Id = @LoiId;

        IF @ChiTietCongViecId IS NOT NULL
        BEGIN
            UPDATE CT
            SET
                CT.TrangThaiId = CASE
                                    WHEN @TrangThaiId = 4 THEN 4
                                    WHEN @TrangThaiId = 5 THEN 5
                                    WHEN @TrangThaiId = 6 THEN 6
                                    WHEN @TrangThaiId = 3 THEN 3
                                    ELSE CT.TrangThaiId
                                 END,
                CT.NguoiSua = @NguoiSua,
                CT.NgaySua = @Now
            FROM DUAN_QUANLYCONGVIEC_CHITIET CT
            WHERE CT.Id = @ChiTietCongViecId;
        END

        IF @CongViecId IS NOT NULL
        BEGIN
            UPDATE C
            SET
                C.TrangThaiId = CASE
                                    WHEN @TrangThaiId = 4 THEN 4
                                    WHEN @TrangThaiId = 5 THEN 5
                                    WHEN @TrangThaiId = 3 THEN 3
                                    WHEN @TrangThaiId = 6
                                         AND NOT EXISTS (
                                             SELECT 1
                                             FROM DUAN_QUANLYCONGVIEC_LOI L2
                                             WHERE L2.CongViecId = C.Id AND ISNULL(L2.IsDeleted, 0) = 0
                                               AND ISNULL(L2.TrangThaiId, 0) <> 6
                                         )
                                    THEN 6
                                    ELSE C.TrangThaiId
                                END,
                C.NgaySua = @Now,
                C.NguoiSua = @NguoiSua,
                C.NgayHoanThanh = CASE
                                      WHEN @TrangThaiId = 6
                                           AND NOT EXISTS (
                                               SELECT 1
                                               FROM DUAN_QUANLYCONGVIEC_LOI L3
                                               WHERE L3.CongViecId = C.Id AND ISNULL(L3.IsDeleted, 0) = 0
                                                 AND ISNULL(L3.TrangThaiId, 0) <> 6
                                           )
                                      THEN ISNULL(C.NgayHoanThanh, @Now)
                                      ELSE C.NgayHoanThanh
                                  END
            FROM DUAN_QUANLYCONGVIEC C
            WHERE C.Id = @CongViecId;
        END

        SELECT
            1 AS Success,
            N'Cập nhật trạng thái lỗi/test thành công.' AS Message,
            @LoiId AS LoiId,
            @CongViecId AS CongViecId,
            @ChiTietCongViecId AS ChiTietCongViecId,
            @TrangThaiId AS TrangThaiId,
            @AssignTo AS AssignTo,
            @ModeLower AS Mode,
            @ItemTypeUpper AS ItemType;
    END TRY
    BEGIN CATCH
        SELECT
            0 AS Success,
            N'Lỗi: ' + ERROR_MESSAGE() AS Message;
    END CATCH
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[sp_QCV_Loi_GuiLaiTest]
(
    @Id UNIQUEIDENTIFIER,
    @NguoiGui NVARCHAR(256)
)
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        IF @Id IS NULL
        BEGIN
            SELECT CAST(0 AS BIT) AS Success, N'Không tìm thấy bản ghi lỗi.' AS Message;
            RETURN;
        END

        IF NOT EXISTS (
            SELECT 1
            FROM DUAN_QUANLYCONGVIEC_LOI
            WHERE Id = @Id
        )
        BEGIN
            SELECT CAST(0 AS BIT) AS Success, N'Bản ghi lỗi không tồn tại.' AS Message;
            RETURN;
        END

        DECLARE @Check TABLE
        (
            CoQuyenFix BIT,
            CoQuyenGuiLaiTest BIT,
            IsCEO BIT,
            IsManager BIT,
            IsDelegateManager BIT,
            IsNguoiSua BIT,
            IsNguoiThucHien BIT,
            CoDuLieuFix BIT,
            Message NVARCHAR(500)
        );

        INSERT INTO @Check
        EXEC [dbo].[sp_QCV_KiemTraQuyenXuLyFixVaTest]
             @iUserName = @NguoiGui,
             @iLoiId = @Id;

        IF NOT EXISTS (
            SELECT 1
            FROM @Check
            WHERE CoQuyenGuiLaiTest = 1
        )
        BEGIN
            SELECT
                CAST(0 AS BIT) AS Success,
                ISNULL((SELECT TOP 1 Message FROM @Check), N'Bạn không có quyền gửi lại test.') AS Message;
            RETURN;
        END

        UPDATE DUAN_QUANLYCONGVIEC_LOI
        SET
            TrangThaiId = 0,   /* 16/12/2026: cột BIT — ghi 4 thành «đã đóng»; trạng thái thật ở TrangThaiXuLyId */
            TrangThaiXuLyId = 4,
            NgayTest = GETDATE(),
            NguoiSua = @NguoiGui,
            NgaySua = GETDATE()
        WHERE Id = @Id;

        SELECT CAST(1 AS BIT) AS Success, N'Gửi lại test thành công!' AS Message;
    END TRY
    BEGIN CATCH
        SELECT CAST(0 AS BIT) AS Success, N'Lỗi: ' + ERROR_MESSAGE() AS Message;
    END CATCH
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_QCV_Loi_TraLoiTest]
(
    @Id UNIQUEIDENTIFIER,
    @NguoiTra NVARCHAR(256)
)
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        IF @Id IS NULL
        BEGIN
            SELECT CAST(0 AS BIT) AS Success, N'Không tìm thấy bản ghi lỗi/test.' AS Message;
            RETURN;
        END

        IF NOT EXISTS (
            SELECT 1
            FROM DUAN_QUANLYCONGVIEC_LOI
            WHERE Id = @Id
              AND ISNULL(IsDeleted, 0) = 0
        )
        BEGIN
            SELECT CAST(0 AS BIT) AS Success, N'Bản ghi lỗi/test không tồn tại.' AS Message;
            RETURN;
        END

        DECLARE @CurrentTrangThaiXuLyId INT;
        DECLARE @CurrentTrangThaiId INT;
        DECLARE @NguoiKiemTraId UNIQUEIDENTIFIER;
        DECLARE @NguoiXuLyLoiId UNIQUEIDENTIFIER;
        DECLARE @CurrentUserId UNIQUEIDENTIFIER;

        SELECT TOP 1
            @CurrentTrangThaiXuLyId = ISNULL(TrangThaiXuLyId, 1),
            @CurrentTrangThaiId = ISNULL(TrangThaiId, 1),
            @NguoiKiemTraId = NguoiKiemTraId,
            @NguoiXuLyLoiId = NguoiXuLyLoiId
        FROM DUAN_QUANLYCONGVIEC_LOI
        WHERE Id = @Id;

        SELECT TOP 1
            @CurrentUserId = Id
        FROM TAIKHOAN
        WHERE LOWER(UserName) = LOWER(LTRIM(RTRIM(ISNULL(@NguoiTra, N''))));

        DECLARE @IsCEO BIT = CASE WHEN LOWER(LTRIM(RTRIM(ISNULL(@NguoiTra, N'')))) = N'ceo' THEN 1 ELSE 0 END;
        DECLARE @IsTester BIT = CASE WHEN @NguoiKiemTraId IS NOT NULL AND @NguoiKiemTraId = @CurrentUserId THEN 1 ELSE 0 END;
        DECLARE @IsNguoiXuLyLoi BIT = CASE WHEN @NguoiXuLyLoiId IS NOT NULL AND @NguoiXuLyLoiId = @CurrentUserId THEN 1 ELSE 0 END;
        DECLARE @IsManager BIT = 0;
        DECLARE @IsDelegateManager BIT = 0;

        ;WITH CV AS
        (
            SELECT TOP 1 C.NguoiThucHienId
            FROM DUAN_QUANLYCONGVIEC_LOI L
            INNER JOIN DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.Id = L.ChiTietCongViecId
            INNER JOIN DUAN_QUANLYCONGVIEC C ON C.Id = CT.CongViecId
            WHERE L.Id = @Id
        )
        SELECT
            @IsManager =
                CASE WHEN EXISTS
                (
                    SELECT 1
                    FROM CV
                    INNER JOIN TAIKHOAN TKTH ON TKTH.Id = CV.NguoiThucHienId
                    WHERE TKTH.NguoiQuanLyId = @CurrentUserId
                ) THEN 1 ELSE 0 END,
            @IsDelegateManager =
                CASE WHEN EXISTS
                (
                    SELECT 1
                    FROM CV
                    INNER JOIN TAIKHOAN_NGUOIQUANLY UQ ON UQ.TaiKhoanId = CV.NguoiThucHienId
                    WHERE UQ.NguoiQuanLyId = @CurrentUserId
                ) THEN 1 ELSE 0 END;

        IF NOT (
            @IsCEO = 1
            OR @IsTester = 1
            OR @IsManager = 1
            OR @IsDelegateManager = 1
        )
        BEGIN
            SELECT CAST(0 AS BIT) AS Success, N'Bạn không có quyền trả lỗi.' AS Message;
            RETURN;
        END

        UPDATE DUAN_QUANLYCONGVIEC_LOI
        SET
            TrangThaiId = 0,   /* 16/12/2026: cột BIT — ghi 5 thành «đã đóng»; trạng thái thật ở TrangThaiXuLyId */
            TrangThaiXuLyId = 5,
            IsCoLoi = 1,
            NguoiSua = @NguoiTra,
            NgaySua = GETDATE(),
            NgayFix = NULL
        WHERE Id = @Id;

        SELECT CAST(1 AS BIT) AS Success, N'Trả lỗi thành công!' AS Message;
    END TRY
    BEGIN CATCH
        SELECT CAST(0 AS BIT) AS Success, N'Lỗi: ' + ERROR_MESSAGE() AS Message;
    END CATCH
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[sp_QCV_Loi_CapNhatFix]
(
    @Id UNIQUEIDENTIFIER,
    @NoiDungFix NVARCHAR(MAX),
    @SoGioFix FLOAT,
    @NguoiSua NVARCHAR(256),
    @NgayFix DATETIME
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Check TABLE
    (
        CoQuyenFix BIT,
        CoQuyenGuiLaiTest BIT,
        IsCEO BIT,
        IsManager BIT,
        IsDelegateManager BIT,
        IsNguoiSua BIT,
        IsNguoiThucHien BIT,
        CoDuLieuFix BIT,
        Message NVARCHAR(500)
    );

    INSERT INTO @Check
    EXEC sp_QCV_KiemTraQuyenXuLyFixVaTest 
         @iUserName = @NguoiSua, 
         @iLoiId = @Id;

    IF NOT EXISTS (SELECT 1 FROM @Check WHERE CoQuyenFix = 1)
    BEGIN
        SELECT 
            CAST(0 AS BIT) AS Status,
            ISNULL((SELECT TOP 1 Message FROM @Check), N'Bạn không có quyền cập nhật fix.') AS Message;
        RETURN;
    END

    UPDATE DUAN_QUANLYCONGVIEC_LOI
    SET 
        MoTa = ISNULL(@NoiDungFix, MoTa),
        SoGioFix = ISNULL(@SoGioFix, SoGioFix),
        NguoiSua = @NguoiSua,
        NgayFix = ISNULL(@NgayFix, GETDATE()),
        TrangThaiId = 0   /* 16/12/2026: cột BIT — ghi 8 thành «đã đóng»; trạng thái thật ở TrangThaiXuLyId */
    WHERE Id = @Id;

    SELECT 
        CAST(1 AS BIT) AS Status,
        N'Cập nhật fix thành công!' AS Message;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_REMINDER_TOPBAR]
(
    @iUserId UNIQUEIDENTIFIER,
    @iIsLanhDao BIT = 0
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Today DATE = CONVERT(DATE, GETDATE());

    ;WITH CV AS
    (
        SELECT TOP 12
            C.Id AS CongViecId,
            C.TenCongViec,
            DA.TenDuAn,
            C.ThucTeDenNgay AS DenNgay,
            CASE
                WHEN C.TrangThaiId <> 6 AND C.ThucTeDenNgay IS NOT NULL AND CONVERT(DATE, C.ThucTeDenNgay) < @Today THEN N'QuaHan'
                WHEN C.TrangThaiId <> 6 AND C.ThucTeDenNgay IS NOT NULL AND CONVERT(DATE, C.ThucTeDenNgay) = @Today THEN N'HomNay'
                WHEN C.TrangThaiId = 5 THEN N'ChoDuyet'
                WHEN EXISTS (
                    SELECT 1
                    FROM DUAN_QUANLYCONGVIEC_LOI L
                    WHERE L.CongViecId = C.Id AND ISNULL(L.IsDeleted, 0) = 0 AND /* 16/12/2026: còn lỗi mở, cùng quy tắc fn_QCV_TinhTrangDuyet */ (ISNULL(L.TrangThaiXuLyId, 0) = 5 OR (ISNULL(L.TrangThaiXuLyId, 0) NOT IN (4, 6) AND ISNULL(L.IsCoLoi, 0) = 1 AND ISNULL(L.TrangThaiId, 0) <> 1 AND (L.NgayFix IS NULL OR (L.NgayTest IS NOT NULL AND L.NgayTest >= L.NgayFix)))) AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_LOI lc WHERE lc.ParentLoiId = L.Id AND ISNULL(lc.IsDeleted, 0) = 0)
                ) THEN N'CoLoi'
                ELSE N'Khac'
            END AS LoaiNhac,
            CASE
                WHEN C.TrangThaiId <> 6 AND C.ThucTeDenNgay IS NOT NULL AND CONVERT(DATE, C.ThucTeDenNgay) < @Today THEN N'danger'
                WHEN C.TrangThaiId <> 6 AND C.ThucTeDenNgay IS NOT NULL AND CONVERT(DATE, C.ThucTeDenNgay) = @Today THEN N'warning'
                WHEN C.TrangThaiId = 5 THEN N'info'
                ELSE N'info'
            END AS MucDo
        FROM DUAN_QUANLYCONGVIEC C
        LEFT JOIN DUAN_QUANLYDUAN DA ON DA.Id = C.DuAnId
		LEFT JOIN TAIKHOAN TK ON TK.Id = C.NguoiThucHienId
        WHERE ISNULL(C.IsDeleted, 0) = 0
          AND
          (
                @iIsLanhDao = 1
                OR C.NguoiThucHienId = @iUserId
                OR C.NguoiKiemTraId = @iUserId
                OR C.AssignTo = @iUserId
                OR TK.NguoiQuanLyId = @iUserId
          )
        ORDER BY
            CASE
                WHEN C.TrangThaiId <> 6 AND C.ThucTeDenNgay IS NOT NULL AND CONVERT(DATE, C.ThucTeDenNgay) < @Today THEN 1
                WHEN C.TrangThaiId <> 6 AND C.ThucTeDenNgay IS NOT NULL AND CONVERT(DATE, C.ThucTeDenNgay) = @Today THEN 2
                WHEN C.TrangThaiId = 5 THEN 3
                ELSE 9
            END,
            ISNULL(C.ThucTeDenNgay, '2099-12-31')
    )
    SELECT *
    FROM CV
    WHERE LoaiNhac <> N'Khac';
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_REMINDER_CHART_SUMMARY]
(
    @iUserId UNIQUEIDENTIFIER,
    @iIsLanhDao BIT = 0
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Today DATE = CONVERT(DATE, GETDATE());

    ;WITH CV AS
    (
        SELECT
            C.Id,
            C.NguoiThucHienId,
            C.NguoiKiemTraId,
            C.AssignTo,
            TK.NguoiQuanLyId,
            C.TrangThaiId,
            C.ThucTeDenNgay,
            CASE WHEN EXISTS (
                SELECT 1
                FROM DUAN_QUANLYCONGVIEC_LOI L
                WHERE L.CongViecId = C.Id AND ISNULL(L.IsDeleted, 0) = 0 AND /* 16/12/2026: còn lỗi mở, cùng quy tắc fn_QCV_TinhTrangDuyet */ (ISNULL(L.TrangThaiXuLyId, 0) = 5 OR (ISNULL(L.TrangThaiXuLyId, 0) NOT IN (4, 6) AND ISNULL(L.IsCoLoi, 0) = 1 AND ISNULL(L.TrangThaiId, 0) <> 1 AND (L.NgayFix IS NULL OR (L.NgayTest IS NOT NULL AND L.NgayTest >= L.NgayFix)))) AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_LOI lc WHERE lc.ParentLoiId = L.Id AND ISNULL(lc.IsDeleted, 0) = 0)
            ) THEN 1 ELSE 0 END AS CoLoi
        FROM DUAN_QUANLYCONGVIEC C
		LEFT JOIN TAIKHOAN TK ON TK.Id = C.NguoiThucHienId
        WHERE ISNULL(C.IsDeleted, 0) = 0
          AND
          (
                @iIsLanhDao = 1
                OR C.NguoiThucHienId = @iUserId
                OR C.NguoiKiemTraId = @iUserId
                OR C.AssignTo = @iUserId
                OR TK.NguoiQuanLyId = @iUserId
          )
    )
    SELECT N'Quá hạn' AS Nhom, COUNT(1) AS SoLuong
    FROM CV
    WHERE TrangThaiId <> 6 AND ThucTeDenNgay IS NOT NULL AND CONVERT(DATE, ThucTeDenNgay) < @Today

    UNION ALL
    SELECT N'Hôm nay', COUNT(1)
    FROM CV
    WHERE TrangThaiId <> 6 AND ThucTeDenNgay IS NOT NULL AND CONVERT(DATE, ThucTeDenNgay) = @Today

    UNION ALL
    SELECT N'3 ngày tới', COUNT(1)
    FROM CV
    WHERE TrangThaiId <> 6 AND ThucTeDenNgay IS NOT NULL
      AND CONVERT(DATE, ThucTeDenNgay) BETWEEN @Today AND DATEADD(DAY, 3, @Today)

    UNION ALL
    SELECT N'Chờ duyệt', COUNT(1)
    FROM CV
    WHERE TrangThaiId = 5

    UNION ALL
    SELECT N'Có lỗi', COUNT(1)
    FROM CV
    WHERE CoLoi = 1;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_REMINDER_DASHBOARD_ADVANCED]
(
    @iUserId UNIQUEIDENTIFIER,
    @iIsLanhDao BIT = 0
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Now DATETIME = GETDATE();
    DECLARE @Today DATE = CONVERT(DATE, @Now);

    ;WITH CV AS
    (
        SELECT
            C.Id AS CongViecId,
            C.TenCongViec,
            C.DuAnId,
            DA.TenDuAn,
            C.GiaiDoanId,
            GD.TenGoi as TenGiaiDoan,
            C.NguoiThucHienId,
            NTH.UserName AS NguoiThucHien,
            C.NguoiKiemTraId,
            NKT.UserName AS NguoiKiemTra,
            C.AssignTo,
            NTH.NguoiQuanLyId,
            C.TrangThaiId,
            TT.TenTrangThai AS TrangThai,
            C.ThucTeTuNgay AS TuNgay,
            C.ThucTeDenNgay AS DenNgay,
            ISNULL(L.SoLoi, 0) AS SoLoi,
            CASE WHEN G.Id IS NULL THEN CAST(0 AS BIT) ELSE CAST(1 AS BIT) END AS DaGhim
        FROM DUAN_QUANLYCONGVIEC C
        LEFT JOIN DUAN_QUANLYDUAN DA ON DA.Id = C.DuAnId
        LEFT JOIN DM_GIAIDOANDUAN GD ON GD.Id = C.GiaiDoanId
        LEFT JOIN TAIKHOAN NTH ON NTH.Id = C.NguoiThucHienId
        LEFT JOIN TAIKHOAN NKT ON NKT.Id = C.NguoiKiemTraId
        LEFT JOIN DM_TRANGTHAI TT ON TT.Id = C.TrangThaiId
        OUTER APPLY
        (
            SELECT COUNT(1) AS SoLoi
            FROM DUAN_QUANLYCONGVIEC_LOI X
            WHERE X.CongViecId = C.Id
              AND ISNULL(X.IsDeleted, 0) = 0 AND /* 16/12/2026: còn lỗi mở, cùng quy tắc fn_QCV_TinhTrangDuyet */ (ISNULL(X.TrangThaiXuLyId, 0) = 5 OR (ISNULL(X.TrangThaiXuLyId, 0) NOT IN (4, 6) AND ISNULL(X.IsCoLoi, 0) = 1 AND ISNULL(X.TrangThaiId, 0) <> 1 AND (X.NgayFix IS NULL OR (X.NgayTest IS NOT NULL AND X.NgayTest >= X.NgayFix)))) AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_LOI lc WHERE lc.ParentLoiId = X.Id AND ISNULL(lc.IsDeleted, 0) = 0)
        ) L
        LEFT JOIN DUAN_NHACVIEC_GHIM G
            ON G.CongViecId = C.Id
           AND G.UserId = @iUserId
        WHERE ISNULL(C.IsDeleted, 0) = 0
          AND
          (
                @iIsLanhDao = 1
                OR C.NguoiThucHienId = @iUserId
                OR C.NguoiKiemTraId = @iUserId
                OR C.AssignTo = @iUserId
                OR NTH.NguoiQuanLyId = @iUserId
          )
    ),
    R AS
    (
        SELECT
            *,
            CASE
                WHEN TrangThaiId <> 6 AND DenNgay IS NOT NULL AND CONVERT(DATE, DenNgay) < @Today THEN N'QuaHan'
                WHEN TrangThaiId <> 6 AND DenNgay IS NOT NULL AND CONVERT(DATE, DenNgay) = @Today THEN N'HomNay'
                WHEN TrangThaiId <> 6 AND DenNgay IS NOT NULL AND CONVERT(DATE, DenNgay) BETWEEN @Today AND DATEADD(DAY, 3, @Today) THEN N'BaNgayToi'
                WHEN TrangThaiId = 5 THEN N'ChoDuyet'
                WHEN SoLoi > 0 THEN N'CoLoi'
                ELSE N'Khac'
            END AS LoaiNhac,
            CASE
                WHEN TrangThaiId <> 6 AND DenNgay IS NOT NULL AND CONVERT(DATE, DenNgay) < @Today THEN N'danger'
                WHEN TrangThaiId <> 6 AND DenNgay IS NOT NULL AND CONVERT(DATE, DenNgay) = @Today THEN N'warning'
                WHEN TrangThaiId = 5 THEN N'info'
                WHEN SoLoi > 0 THEN N'danger'
                ELSE N'info'
            END AS MucDo,
            CASE
                WHEN DenNgay IS NULL THEN 0
                WHEN CONVERT(DATE, DenNgay) < @Today THEN DATEDIFF(DAY, DenNgay, @Now)
                ELSE 0
            END AS SoNgayTre
        FROM CV
    )
    SELECT
        CongViecId,
        TenCongViec,
        TenDuAn,
        TenGiaiDoan,
        NguoiThucHien,
        NguoiKiemTra,
        TrangThai,
        TuNgay,
        DenNgay,
        SoNgayTre,
        SoLoi,
        LoaiNhac,
        MucDo,
        DaGhim,
        N'/QuanLyCongViec/Index?congViecId=' + CONVERT(NVARCHAR(36), CongViecId) AS UrlChiTiet
    FROM R
    WHERE LoaiNhac <> N'Khac'
      AND NOT EXISTS
      (
          SELECT 1
          FROM DUAN_NHACVIEC_HOAN H
          WHERE H.CongViecId = R.CongViecId
            AND H.UserId = @iUserId
            AND H.DaXuLy = 0
            AND H.NhacLaiLuc > @Now
            AND (H.LoaiNhac IS NULL OR H.LoaiNhac = R.LoaiNhac)
      )
    ORDER BY
        DaGhim DESC,
        CASE LoaiNhac
            WHEN N'QuaHan' THEN 1
            WHEN N'HomNay' THEN 2
            WHEN N'ChoDuyet' THEN 3
            WHEN N'CoLoi' THEN 4
            WHEN N'BaNgayToi' THEN 5
            ELSE 9
        END,
        ISNULL(DenNgay, '2099-12-31'),
        TenCongViec;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_QUANLYCONGVIEC_LOI_GetListPaging_Duyet]
(
    @iCongViecId     UNIQUEIDENTIFIER,
    @iUserNameId     UNIQUEIDENTIFIER,
    @iPageIndex      INT,
    @iRowsPerPage    INT,
    @oTotalRow       INT OUTPUT
)
AS
BEGIN
    SET NOCOUNT ON;

    IF (@iPageIndex IS NULL OR @iPageIndex < 1)
        SET @iPageIndex = 1;

    IF (@iRowsPerPage IS NULL OR @iRowsPerPage < 1)
        SET @iRowsPerPage = 20;

    DECLARE @Offset INT = (@iPageIndex - 1) * @iRowsPerPage;
    DECLARE @IsApprover BIT = 0;

    -------------------------------------------------------------------
    -- Xác định quyền duyệt
    -------------------------------------------------------------------
    IF EXISTS
    (
        SELECT 1
        FROM dbo.TAIKHOAN u
        WHERE u.Id = @iUserNameId
          AND LOWER(LTRIM(RTRIM(u.UserName))) = 'ceo'
    )
    BEGIN
        SET @IsApprover = 1;
    END
    ELSE IF EXISTS
    (
        SELECT 1
        FROM dbo.DUAN_QUANLYCONGVIEC cv
        INNER JOIN dbo.TAIKHOAN tkExec
            ON tkExec.Id = cv.NguoiThucHienId
        WHERE cv.Id = @iCongViecId
          AND cv.NguoiThucHienId IS NOT NULL
          AND
          (
                tkExec.NguoiQuanLyId = @iUserNameId
                OR
                (
                    (
                        cv.NguoiKiemTraId = @iUserNameId
                        OR (cv.NguoiKiemTraId IS NULL AND cv.AssignTo = @iUserNameId)
                    )
                    AND tkExec.Id = cv.NguoiThucHienId
                    AND tkExec.NguoiQuanLyId = cv.NguoiThucHienId
                )
          )
    )
    BEGIN
        SET @IsApprover = 1;
    END;

    -------------------------------------------------------------------
    -- Dọn temp
    -------------------------------------------------------------------
    IF OBJECT_ID('tempdb..#Q') IS NOT NULL
        DROP TABLE #Q;

    -------------------------------------------------------------------
    -- Lấy danh sách lỗi chưa duyệt / chưa fix + tên công việc chi tiết
    -------------------------------------------------------------------
    SELECT
        l.[Id],
        l.[CongViecId],
        l.[TenGoi],
        l.[MoTa],
        l.[NgayFix],
        l.[SoGioFix],
        l.[NgayTao],
        l.[NguoiTao],
        l.[NgaySua],
        l.[NguoiSua],
        l.[NgayXoa],
        l.[NguoiXoa],
        l.[IsDeleted],
        l.[IsThuyetTrinh],
        l.[TrangThaiId],
        l.[ChiTietCongViecId],
        l.[NgayTest],
        l.[SoGioTest],
        l.[MucDoId],
        l.[IsCoLoi],
        l.[IsOT],
        l.[LyDoOT],

        TenChiTietCongViec = ISNULL(ct.TenCongViecCon, N''),
        CoLoi = CAST(1 AS INT)
    INTO #Q
    FROM dbo.DUAN_QUANLYCONGVIEC_LOI l
    LEFT JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
        ON ct.Id = l.ChiTietCongViecId
       AND ISNULL(ct.IsDeleted, 0) = 0
    WHERE l.CongViecId = @iCongViecId
      AND ISNULL(l.IsDeleted, 0) = 0
      AND /* 16/12/2026: còn lỗi mở, cùng quy tắc fn_QCV_TinhTrangDuyet */ (ISNULL(l.TrangThaiXuLyId, 0) = 5 OR (ISNULL(l.TrangThaiXuLyId, 0) NOT IN (4, 6) AND ISNULL(l.IsCoLoi, 0) = 1 AND ISNULL(l.TrangThaiId, 0) <> 1 AND (l.NgayFix IS NULL OR (l.NgayTest IS NOT NULL AND l.NgayTest >= l.NgayFix)))) AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_LOI lc WHERE lc.ParentLoiId = l.Id AND ISNULL(lc.IsDeleted, 0) = 0)
      AND l.NgayFix IS NULL;

    -------------------------------------------------------------------
    -- Tổng số dòng
    -------------------------------------------------------------------
    SELECT @oTotalRow = COUNT(*)
    FROM #Q;

    -------------------------------------------------------------------
    -- Trả dữ liệu phân trang
    -------------------------------------------------------------------
    SELECT
        q.[Id],
        q.[CongViecId],
        q.[TenGoi],
        q.[MoTa],
        q.[NgayFix],
        q.[SoGioFix],
        q.[NgayTao],
        q.[NguoiTao],
        q.[NgaySua],
        q.[NguoiSua],
        q.[NgayXoa],
        q.[NguoiXoa],
        q.[IsDeleted],
        q.[IsThuyetTrinh],
        q.[TrangThaiId],
        q.[ChiTietCongViecId],
        q.[NgayTest],
        q.[SoGioTest],
        q.[MucDoId],
        q.[IsCoLoi],
        q.[IsOT],
        q.[LyDoOT],
        q.[TenChiTietCongViec],
        q.[CoLoi],

        ActionHtml =
        CASE
            WHEN @IsApprover = 1 THEN
                  N'<a class="btn sua k-button-icontext k-grid-edit" title="Sửa" href="\#">'
                + N'<span class="k-icon k-i-edit"></span>'
                + N'</a>'

                + N'<a class="btn luu k-button-icontext k-grid-update" title="Lưu" href="\#" style="display:none">'
                + N'<span class="k-icon k-i-save"></span>'
                + N'</a>'

                + N'<a class="btn tuchoi k-button-icontext k-grid-cancel" title="Hủy" href="\#" style="display:none">'
                + N'<span class="k-icon k-i-cancel"></span>'
                + N'</a>'

                + N'<a class="btn duyet" title="Xóa" onclick="XoaLoi('''
                + CONVERT(NVARCHAR(36), q.Id)
                + N''')"><i class="fas fa-trash-alt"></i></a>'

                + N'<a class="btn duyet" title="Duyệt FixLoi" onclick="PheDuyetFixLoi('''
                + CONVERT(NVARCHAR(36), q.Id)
                + N''')"><i class="fas fa-thumbs-up"></i></a>'

                + N'<a class="btn duyet badge-loi badge-loi-warning" title="FixLoi" onclick="PheDuyetFixLoi('''
                + CONVERT(NVARCHAR(36), q.Id)
                + N''')">'
                + N'<span class="badge-text"><i class="fas fa-exclamation-square"></i></span>'
                + N'<span class="badge-num">'
                + CONVERT(NVARCHAR(10), q.CoLoi)
                + N'</span></a>'
            ELSE
                N''
        END
    FROM #Q q
    ORDER BY q.NgayTest DESC, q.NgayTao DESC, q.Id DESC
    OFFSET @Offset ROWS FETCH NEXT @iRowsPerPage ROWS ONLY;

    -------------------------------------------------------------------
    -- Dọn temp
    -------------------------------------------------------------------
    DROP TABLE #Q;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_Timeline_Detail_Ngay_CongViec_Paging]
(
    @iUserName NVARCHAR(256) = NULL   -- truyền username, sẽ đổi ra TAIKHOAN.Id
)
AS
BEGIN
    SET NOCOUNT ON;

    /* =========================
       1) Date range: toàn bộ năm hiện tại
       ========================= */
    DECLARE @Year INT = YEAR(GETDATE());
    DECLARE @NgayStart DATETIME2(0) = DATETIMEFROMPARTS(@Year, 1, 1, 0, 0, 0, 0);
    DECLARE @NgayEnd   DATETIME2(0) = DATEADD(YEAR, 1, @NgayStart);  -- exclusive

    /* =========================
       2) Map username -> TaiKhoan.Id
       ========================= */
    DECLARE @UserId UNIQUEIDENTIFIER = NULL;
    DECLARE @IsCEO BIT = 0;

    SET @iUserName = NULLIF(LTRIM(RTRIM(@iUserName)), N'');
    IF (@iUserName IS NOT NULL AND LOWER(@iUserName) = N'ceo')
        SET @IsCEO = 1;

    IF (@IsCEO = 0)
    BEGIN
        SELECT TOP 1 @UserId = TK.Id
        FROM dbo.TAIKHOAN TK
        WHERE ISNULL(TK.IsDeleted, 0) = 0
          AND ISNULL(TK.IsActived, 1) = 1
          AND (TK.UserName = @iUserName);
    END

    ;WITH CVINFO AS
    (
        SELECT
            CV.Id AS CongViecId,
            DA.KeHoachMauId,
            CV.DuAnId,
            CV.TenCongViec AS NhomCongViec,
            DA.MaDuAn AS MaDuAn,
            TenKeHoachMau = COALESCE(KHM.TenGoi, N'Chưa chọn kế hoạch'),
            DuKienDenNgay  = CAST(CV.DuKienDenNgay AS date),

            -- dùng cho lọc user
            CV.NguoiThucHienId,
            CV.NguoiKiemTraId,
            CV.AssignTo,
            DA.NguoiChuTriId,

            -- dùng cho lọc trạng thái
            CV.TrangThaiId AS TrangThaiCV
        FROM dbo.DUAN_QUANLYCONGVIEC CV
        INNER JOIN dbo.DUAN_QUANLYDUAN DA ON DA.Id = CV.DuAnId
        LEFT JOIN dbo.DM_KEHOACHMAU KHM ON KHM.Id = DA.KeHoachMauId
        WHERE ISNULL(CV.IsDeleted,0) = 0
          AND ISNULL(DA.IsDeleted,0) = 0
          -- ✅ chỉ lấy CV chưa hoàn thành
          AND ISNULL(CV.TrangThaiId, 1) <> 6

          -- ✅ lọc theo user, hoặc ceo thì lấy tất cả
          AND (
                @IsCEO = 1
                OR (
                    @UserId IS NOT NULL AND (
                        CV.NguoiThucHienId = @UserId
                        OR CV.NguoiKiemTraId = @UserId
                        OR CV.AssignTo = @UserId
                        OR DA.NguoiChuTriId = @UserId
                    )
                )
          )
    ),
    FILE_CT AS
    (
        SELECT LienKetId, SoFile = COUNT(1)
        FROM dbo.DUAN_QUANLYCONGVIEC_TEPDINHKEM
        GROUP BY LienKetId
    ),
    FILE_LOI AS
    (
        SELECT LienKetId, SoFile = COUNT(1)
        FROM dbo.DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM
        GROUP BY LienKetId
    ),
    DATA AS
    (
        /* ===================== CT ===================== */
        SELECT
            Id              = CT.Id,
            NgayHoanThanh   = CAST(CT.NgayHoanThanh AS date),
            CongViecId      = CT.CongViecId,
            TenCongViec     = CT.TenCongViecCon,
            KeHoachMauId    = I.KeHoachMauId,
            TrangThaiId     = CAST(ISNULL(CT.TrangThaiId, 1) AS int),
            MaDuAn          = I.MaDuAn,
            NhomCongViec    = I.NhomCongViec,
            TenKeHoachMau   = I.TenKeHoachMau,
            DuKienDenNgay   = I.DuKienDenNgay,
            NguoiThucHienId = TK.Id,
            NguoiThucHien   = CT.NguoiTao,
            HoSoDinhKem     = ISNULL(FCT.SoFile, 0),
            SoGioCong       = CAST(ISNULL(CT.SoGioCong, 0) AS float),
            SourceType      = 'CT',
            BtnEdit   = N'<a class=''btn btn-sua'' onclick=''xemThongTinChiTiet('''
                      + CONVERT(varchar(36), CT.Id) + ''',''CT'')''><i class="fas fa-pen-alt"></i></a>',
            BtnDelete = N'<a class=''btn btn-xoa'' onclick=''suaThongTinChiTiet('''
                      + CONVERT(varchar(36), CT.Id) + ''',''CT'')''><i class="fas fa-trash"></i></a>',
            BtnAdd    = N'<a class=''btn btn-new'' onclick=''ThemThongTinChiTiet('''
                      + CONVERT(varchar(36), CT.Id) + ''',''CT'')''><i class="far fa-plus-circle"></i></a>'
        FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
        INNER JOIN CVINFO I ON I.CongViecId = CT.CongViecId
        LEFT JOIN dbo.TAIKHOAN TK ON TK.Id = TRY_CONVERT(uniqueidentifier, CT.NguoiTao)
        LEFT JOIN FILE_CT FCT ON FCT.LienKetId = CT.Id
        WHERE CT.NgayHoanThanh >= @NgayStart
          AND CT.NgayHoanThanh <  @NgayEnd
          AND ISNULL(CT.IsDeleted,0) = 0
          -- ✅ chỉ lấy CT chưa hoàn thành
          AND ISNULL(CT.TrangThaiId, 1) <> 6
          -- ✅ lọc theo user theo yêu cầu (CT.NguoiTao = TaiKhoan.Id), hoặc ceo
          AND (
                @IsCEO = 1
                OR (
                    @UserId IS NOT NULL
                    AND TRY_CONVERT(uniqueidentifier, CT.NguoiTao) = @UserId
                )
          )

        UNION ALL

        /* ===================== LOI ===================== */
        SELECT
            Id              = L.Id,
            NgayHoanThanh   = CAST(L.NgayTao AS date),
            CongViecId      = L.CongViecId,
            TenCongViec     = L.TenGoi + N' (Lỗi)',
            KeHoachMauId    = I.KeHoachMauId,
            TrangThaiId     = CAST(ISNULL(L.TrangThaiId, 5) AS int),
            MaDuAn          = I.MaDuAn,
            NhomCongViec    = I.NhomCongViec,
            TenKeHoachMau   = I.TenKeHoachMau,
            DuKienDenNgay   = I.DuKienDenNgay,
            NguoiThucHienId = TK.Id,
            NguoiThucHien   = L.NguoiTao,
            HoSoDinhKem     = ISNULL(FL.SoFile, 0),
            SoGioCong       = CAST(ISNULL(L.SoGioFix, 0) AS float),
            SourceType      = 'LOI',
            BtnEdit   = N'<a class=''btn btn-sua'' onclick=''xemThongTinChiTiet('''
                      + CONVERT(varchar(36), L.Id) + ''',''LOI'')''><i class="fas fa-pen-alt"></i></a>',
            BtnDelete = N'<a class=''btn btn-xoa'' onclick=''suaThongTinChiTiet('''
                      + CONVERT(varchar(36), L.Id) + ''',''LOI'')''><i class="fas fa-trash"></i></a>',
            BtnAdd    = N'<a class=''btn btn-new'' onclick=''ThemThongTinChiTiet('''
                      + CONVERT(varchar(36), L.Id) + ''',''LOI'')''><i class="far fa-plus-circle"></i></a>'
        FROM dbo.DUAN_QUANLYCONGVIEC_LOI L
        INNER JOIN CVINFO I ON I.CongViecId = L.CongViecId
        LEFT JOIN dbo.TAIKHOAN TK ON TK.Id = TRY_CONVERT(uniqueidentifier, L.NguoiTao)
        LEFT JOIN FILE_LOI FL ON FL.LienKetId = L.Id
        WHERE L.NgayTao >= @NgayStart
          AND L.NgayTao <  @NgayEnd
          AND ISNULL(L.IsDeleted,0) = 0
          -- ✅ chỉ lấy LOI chưa hoàn thành
          AND NOT (ISNULL(L.TrangThaiXuLyId, 0) = 6 OR (ISNULL(L.TrangThaiXuLyId, 0) NOT IN (4, 5) AND (ISNULL(L.TrangThaiId, 0) = 1 OR (L.NgayTest IS NOT NULL AND ISNULL(L.IsCoLoi, 0) = 0))))
          -- ✅ lọc theo user theo yêu cầu (LOI.NguoiTao = TaiKhoan.Id), hoặc ceo
          AND (
                @IsCEO = 1
                OR (
                    @UserId IS NOT NULL
                    AND TRY_CONVERT(uniqueidentifier, L.NguoiTao) = @UserId
                )
          )
    )
    SELECT *
    INTO #DATA
    FROM DATA;

    SELECT
        d.*,

        TrangThai =
            CASE
                WHEN d.TrangThaiId <> 6
                     AND d.DuKienDenNgay IS NOT NULL
                     AND d.NgayHoanThanh = d.DuKienDenNgay
                    THEN N'Sắp trễ'
                ELSE
                    CASE d.TrangThaiId
                        WHEN 1 THEN N'Chưa phân công'
                        WHEN 2 THEN N'Đã phân công'
                        WHEN 3 THEN N'Đang thực hiện'
                        WHEN 4 THEN N'Đang chờ duyệt'
                        WHEN 5 THEN N'Lỗi'
                        WHEN 6 THEN N'Hoàn thành'
                        ELSE N'Không xác định'
                    END
            END,

        TrangThaiColor =
            CASE
                WHEN d.DuKienDenNgay IS NOT NULL
                     AND d.NgayHoanThanh > d.DuKienDenNgay
                    THEN N'#7F1D1D'
                ELSE
                    CASE d.TrangThaiId
                        WHEN 1 THEN N'#EF4444'
                        WHEN 2 THEN N'#2563EB'
                        WHEN 3 THEN N'#F59E0B'
                        WHEN 4 THEN N'#8B5CF6'
                        WHEN 5 THEN N'#DC2626'
                        WHEN 6 THEN N'#16A34A'
                        ELSE N'#0F172A'
                    END
            END,

        TrangThaiTextColor =
            CASE
                WHEN d.TrangThaiId = 3 THEN N'#111827'
                ELSE N'#FFFFFF'
            END
    FROM #DATA d
    ORDER BY d.NgayHoanThanh DESC, d.SourceType ASC, d.NguoiThucHien ASC;

    DROP TABLE #DATA;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_QUANLYCONGVIEC_CHITIET_GetPaging_Duyet]
(
    @iCongViecId     UNIQUEIDENTIFIER,
    @iUserNameId     UNIQUEIDENTIFIER,
    @iPageIndex      INT,
    @iRowsPerPage    INT,
    @oTotalRow       INT OUTPUT
)
AS
BEGIN
    SET NOCOUNT ON;

    IF (@iPageIndex IS NULL OR @iPageIndex < 1)
        SET @iPageIndex = 1;

    IF (@iRowsPerPage IS NULL OR @iRowsPerPage < 1)
        SET @iRowsPerPage = 20;

    DECLARE @Offset INT = (@iPageIndex - 1) * @iRowsPerPage;
    DECLARE @IsApprover BIT = 0;

    -------------------------------------------------------------------
    -- Xác định quyền duyệt
    -------------------------------------------------------------------
    IF EXISTS
    (
        SELECT 1
        FROM dbo.TAIKHOAN u
        WHERE u.Id = @iUserNameId
          AND LOWER(LTRIM(RTRIM(u.UserName))) = 'ceo'
    )
    BEGIN
        SET @IsApprover = 1;
    END
    ELSE IF EXISTS
    (
        SELECT 1
        FROM dbo.DUAN_QUANLYCONGVIEC cv
        INNER JOIN dbo.TAIKHOAN tkExec
            ON tkExec.Id = cv.NguoiThucHienId
        WHERE cv.Id = @iCongViecId
          AND cv.NguoiThucHienId IS NOT NULL
          AND
          (
                tkExec.NguoiQuanLyId = @iUserNameId
                OR
                (
                    (
                        cv.NguoiKiemTraId = @iUserNameId
                        OR (cv.NguoiKiemTraId IS NULL AND cv.AssignTo = @iUserNameId)
                    )
                    AND tkExec.Id = cv.NguoiThucHienId
                    AND tkExec.NguoiQuanLyId = cv.NguoiThucHienId
                )
          )
    )
    BEGIN
        SET @IsApprover = 1;
    END;

    -------------------------------------------------------------------
    -- Dọn temp
    -------------------------------------------------------------------
    IF OBJECT_ID('tempdb..#Q') IS NOT NULL
        DROP TABLE #Q;

    -------------------------------------------------------------------
    -- Lấy danh sách công việc con + số lỗi chưa fix
    -------------------------------------------------------------------
    SELECT
        ct.[Id],
        ct.[TenCongViecCon],
        ct.[SoGioCong],
        ct.[NgayHoanThanh],
        ct.[CongViecId],
        ct.[TrangThaiId],
        ct.[NgayTao],
        ct.[NguoiTao],
        ct.[NgaySua],
        ct.[NguoiSua],
        ct.[NgayXoa],
        ct.[NguoiXoa],
        ct.[IsActived],
        ct.[IsDeleted],
        ct.[IsOT],
        ct.[LyDoOT],
        ct.[Weight],
        ct.[ReturnCount],
        ct.[Priority],
        ct.[BlockedFlag],

        CoLoi = ISNULL(loi.CoLoi,0)

    INTO #Q
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct

    OUTER APPLY
    (
        SELECT COUNT(l.Id) AS CoLoi
        FROM dbo.DUAN_QUANLYCONGVIEC_LOI l
        WHERE l.ChiTietCongViecId = ct.Id AND ISNULL(l.IsDeleted, 0) = 0
          AND l.CongViecId = ct.CongViecId
          AND l.NgayFix IS NULL
          AND (ISNULL(l.TrangThaiXuLyId, 0) = 5 OR (ISNULL(l.TrangThaiXuLyId, 0) NOT IN (4, 6) AND ISNULL(l.IsCoLoi, 0) = 1 AND ISNULL(l.TrangThaiId, 0) <> 1 AND (l.NgayFix IS NULL OR (l.NgayTest IS NOT NULL AND l.NgayTest >= l.NgayFix)))) AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_LOI lc WHERE lc.ParentLoiId = l.Id AND ISNULL(lc.IsDeleted, 0) = 0)
    ) loi

    WHERE ct.CongViecId = @iCongViecId
      AND ISNULL(ct.IsDeleted,0) = 0
      AND
      (
            ISNULL(loi.CoLoi,0) > 0
            OR ISNULL(ct.TrangThaiId,0) <> 6
      );

    -------------------------------------------------------------------
    -- Tổng số dòng
    -------------------------------------------------------------------
    SELECT @oTotalRow = COUNT(*)
    FROM #Q;

    -------------------------------------------------------------------
    -- Trả dữ liệu
    -------------------------------------------------------------------
    SELECT
        q.[Id],
        q.[TenCongViecCon],
        q.[SoGioCong],
        q.[NgayHoanThanh],
        q.[CongViecId],
        q.[TrangThaiId],
        q.[NgayTao],
        q.[NguoiTao],
        q.[NgaySua],
        q.[NguoiSua],
        q.[NgayXoa],
        q.[NguoiXoa],
        q.[IsActived],
        q.[IsDeleted],
        q.[IsOT],
        q.[LyDoOT],
        q.[Weight],
        q.[ReturnCount],
        q.[Priority],
        q.[BlockedFlag],
        q.[CoLoi],

        ActionHtml =
        CASE
            WHEN @IsApprover = 1 THEN

                  N'<a class="btn sua k-button-icontext k-grid-edit" title="Sửa" href="\#">'
                + N'<span class="k-icon k-i-edit"></span>'
                + N'</a>'

                + N'<a class="btn luu k-button-icontext k-grid-update" title="Lưu" href="\#" style="display:none">'
                + N'<span class="k-icon k-i-save"></span>'
                + N'</a>'

                + N'<a class="btn tuchoi k-button-icontext k-grid-cancel" title="Hủy" href="\#" style="display:none">'
                + N'<span class="k-icon k-i-cancel"></span>'
                + N'</a>'

                + N'<a class="btn duyet" title="Xóa" onclick="XoaCongViecCon('''
                + CONVERT(NVARCHAR(36), q.Id)
                + N''')"><i class="fas fa-trash-alt"></i></a>'

                + N'<a class="btn duyet" title="Duyệt" onclick="PheDuyetCongViecCon('''
                + CONVERT(NVARCHAR(36), q.Id)
                + N''')"><i class="fas fa-thumbs-up"></i></a>'

                + CASE
                    WHEN ISNULL(q.CoLoi,0) > 0 THEN

                          N'<a class="btn duyet badge-loi badge-loi-warning" title="FixLoi" onclick="DuyetFixLoi('''
                        + CONVERT(NVARCHAR(36), q.CongViecId)
                        + N''')">'
                        + N'<span class="badge-text"><i class="fas fa-exclamation-square"></i></span>'
                        + N'<span class="badge-num">'
                        + CONVERT(NVARCHAR(10), q.CoLoi)
                        + N'</span></a>'

                    ELSE N''
                  END
            ELSE
                N''
        END

    FROM #Q q
    ORDER BY q.NgayHoanThanh DESC, q.NgayTao DESC, q.Id DESC
    OFFSET @Offset ROWS FETCH NEXT @iRowsPerPage ROWS ONLY;

    -------------------------------------------------------------------
    -- Dọn temp
    -------------------------------------------------------------------
    DROP TABLE #Q;

END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_QUANLYCONGVIEC_CHITIET_GetPaging_Edit]
(
    @iCongViecId     UNIQUEIDENTIFIER,
    @iUserNameId     UNIQUEIDENTIFIER,
    @iPageIndex      INT,
    @iRowsPerPage    INT,
    @oTotalRow       INT OUTPUT
)
AS
BEGIN
    SET NOCOUNT ON;

    IF (@iPageIndex IS NULL OR @iPageIndex < 1)
        SET @iPageIndex = 1;

    IF (@iRowsPerPage IS NULL OR @iRowsPerPage < 1)
        SET @iRowsPerPage = 20;

    DECLARE @Offset INT = (@iPageIndex - 1) * @iRowsPerPage;
    DECLARE @IsApprover BIT = 0;

    -------------------------------------------------------------------
    -- Xác định quyền hiển thị nút thao tác
    -------------------------------------------------------------------
    IF EXISTS
    (
        SELECT 1
        FROM dbo.TAIKHOAN u
        WHERE u.Id = @iUserNameId
          AND LOWER(LTRIM(RTRIM(u.UserName))) = 'ceo'
    )
    BEGIN
        SET @IsApprover = 1;
    END
    ELSE IF EXISTS
    (
        SELECT 1
        FROM dbo.DUAN_QUANLYCONGVIEC cv
        INNER JOIN dbo.TAIKHOAN tkExec
            ON tkExec.Id = cv.NguoiThucHienId
        WHERE cv.Id = @iCongViecId
          AND cv.NguoiThucHienId IS NOT NULL
          AND
          (
                cv.NguoiThucHienId = @iUserNameId
                OR
                (
                    (
                        cv.NguoiKiemTraId = @iUserNameId
                        OR (cv.NguoiKiemTraId IS NULL AND cv.AssignTo = @iUserNameId)
                    )
                    AND tkExec.Id = cv.NguoiThucHienId
                    AND tkExec.NguoiQuanLyId = cv.NguoiThucHienId
                )
          )
    )
    BEGIN
        SET @IsApprover = 1;
    END;

    -------------------------------------------------------------------
    -- Temp table
    -------------------------------------------------------------------
    IF OBJECT_ID('tempdb..#Q') IS NOT NULL
        DROP TABLE #Q;

    -------------------------------------------------------------------
    -- Lấy danh sách chi tiết + CoLoi
    -- Logic:
    --   - Nếu CoLoi > 0 thì luôn lấy
    --   - Nếu CoLoi = 0 thì chỉ lấy khi ct.TrangThaiId <> 6
    -------------------------------------------------------------------
    SELECT
        ct.[Id],
        ct.[TenCongViecCon],
        ct.[SoGioCong],
        ct.[NgayHoanThanh],
        ct.[CongViecId],
        ct.[TrangThaiId],
        ct.[NgayTao],
        ct.[NguoiTao],
        ct.[NgaySua],
        ct.[NguoiSua],
        ct.[NgayXoa],
        ct.[NguoiXoa],
        ct.[IsActived],
        ct.[IsDeleted],
        ct.[IsOT],
        ct.[LyDoOT],
        ct.[Weight],
        ct.[ReturnCount],
        ct.[Priority],
        ct.[BlockedFlag],

        CoLoi = ISNULL(loi.CoLoi,0)

    INTO #Q
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct

    OUTER APPLY
    (
        SELECT COUNT(l.Id) AS CoLoi
        FROM dbo.DUAN_QUANLYCONGVIEC_LOI l
        WHERE l.ChiTietCongViecId = ct.Id
          AND l.CongViecId = ct.CongViecId
          AND ISNULL(l.IsDeleted,0) = 0
          AND l.NgayFix IS NULL
          AND (ISNULL(l.TrangThaiXuLyId, 0) = 5 OR (ISNULL(l.TrangThaiXuLyId, 0) NOT IN (4, 6) AND ISNULL(l.IsCoLoi, 0) = 1 AND ISNULL(l.TrangThaiId, 0) <> 1 AND (l.NgayFix IS NULL OR (l.NgayTest IS NOT NULL AND l.NgayTest >= l.NgayFix)))) AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_LOI lc WHERE lc.ParentLoiId = l.Id AND ISNULL(lc.IsDeleted, 0) = 0)
    ) loi

    WHERE ct.CongViecId = @iCongViecId
      AND ISNULL(ct.IsDeleted,0) = 0
      AND
      (
            ISNULL(loi.CoLoi,0) > 0
            OR ISNULL(ct.TrangThaiId,0) <> 6
      );

    -------------------------------------------------------------------
    -- Tổng số dòng
    -------------------------------------------------------------------
    SELECT @oTotalRow = COUNT(*)
    FROM #Q;

    -------------------------------------------------------------------
    -- Trả dữ liệu phân trang
    -------------------------------------------------------------------
    SELECT
        q.[Id],
        q.[TenCongViecCon],
        q.[SoGioCong],
        q.[NgayHoanThanh],
        q.[CongViecId],
        q.[TrangThaiId],
        q.[NgayTao],
        q.[NguoiTao],
        q.[NgaySua],
        q.[NguoiSua],
        q.[NgayXoa],
        q.[NguoiXoa],
        q.[IsActived],
        q.[IsDeleted],
        q.[IsOT],
        q.[LyDoOT],
        q.[Weight],
        q.[ReturnCount],
        q.[Priority],
        q.[BlockedFlag],
        q.[CoLoi],

        ActionHtml =
        CASE 
            WHEN @IsApprover = 1 THEN
                  N'<a class="btn duyet mr-auto" title="Xóa" onclick="XoaCongViecCon('''
                + CONVERT(NVARCHAR(36), q.Id)
                + N''')"><i class="fas fa-trash-alt"></i></a>'

                + N'<a class="btn sua k-button-icontext k-grid-edit" title="Sửa" href="\#">'
                + N'<span class="k-icon k-i-edit"></span>'
                + N'</a>'

                + N'<a class="btn luu k-button-icontext k-grid-update" title="Lưu" href="\#" style="display:none">'
                + N'<span class="k-icon k-i-save"></span>'
                + N'</a>'

                + N'<a class="btn tuchoi k-button-icontext k-grid-cancel" title="Hủy" href="\#" style="display:none">'
                + N'<span class="k-icon k-i-cancel"></span>'
                + N'</a>'

                + CASE
                    WHEN ISNULL(q.CoLoi,0) > 0 THEN
                          N'<a class="btn duyet badge-loi badge-loi-warning" title="FixLoi" onclick="DuyetFixLoi('''
                        + CONVERT(NVARCHAR(36), q.CongViecId)
                        + N''')">'
                        + N'<span class="badge-text"><i class="fas fa-exclamation-square"></i></span>'
                        + N'<span class="badge-num">'
                        + CONVERT(NVARCHAR(10), q.CoLoi)
                        + N'</span></a>'
                    ELSE
                        N''
                  END
            ELSE N''
        END

    FROM #Q q
    ORDER BY q.NgayHoanThanh DESC, q.NgayTao DESC, q.Id DESC
    OFFSET @Offset ROWS FETCH NEXT @iRowsPerPage ROWS ONLY;

    DROP TABLE #Q;

END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_REMINDER_LEADER_WIDGETS]
(
    @iUserId UNIQUEIDENTIFIER
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Today DATE = CONVERT(DATE, GETDATE());

    /* 16/12/2026: gộp 3 danh sách vào MỘT kết quả (BE chỉ đọc kết quả đầu, phân theo cột Loai); giai đoạn lấy ở DM_GIAIDOANDUAN
       (bảng DUAN_GIAIDOAN không tồn tại → trước đây cả thủ tục lỗi); bỏ lỗi đã xử lý và dự án đã xoá. */
    SELECT Ten, SoLuong, Loai FROM (
        SELECT TOP 5 TK.UserName AS Ten, COUNT(1) AS SoLuong, N'NhanSuQuaHan' AS Loai
        FROM DUAN_QUANLYCONGVIEC C
        INNER JOIN TAIKHOAN TK ON TK.Id = C.NguoiThucHienId
        WHERE ISNULL(C.IsDeleted, 0) = 0 AND C.TrangThaiId <> 6 AND C.ThucTeDenNgay IS NOT NULL AND CONVERT(DATE, C.ThucTeDenNgay) < @Today
        GROUP BY TK.UserName ORDER BY COUNT(1) DESC) A
    UNION ALL
    SELECT Ten, SoLuong, Loai FROM (
        SELECT TOP 5 DA.TenDuAn AS Ten, COUNT(1) AS SoLuong, N'DuAnCanhBao' AS Loai
        FROM DUAN_QUANLYCONGVIEC C
        INNER JOIN DUAN_QUANLYDUAN DA ON DA.Id = C.DuAnId AND ISNULL(DA.IsDeleted, 0) = 0
        WHERE ISNULL(C.IsDeleted, 0) = 0
          AND ((C.TrangThaiId <> 6 AND C.ThucTeDenNgay IS NOT NULL AND CONVERT(DATE, C.ThucTeDenNgay) <= DATEADD(DAY, 3, @Today))
               OR EXISTS (SELECT 1 FROM DUAN_QUANLYCONGVIEC_LOI L WHERE L.CongViecId = C.Id AND ISNULL(L.IsDeleted, 0) = 0
                          AND (ISNULL(L.TrangThaiXuLyId, 0) = 5 OR (ISNULL(L.TrangThaiXuLyId, 0) NOT IN (4, 6) AND ISNULL(L.IsCoLoi, 0) = 1 AND ISNULL(L.TrangThaiId, 0) <> 1 AND (L.NgayFix IS NULL OR (L.NgayTest IS NOT NULL AND L.NgayTest >= L.NgayFix)))) AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_LOI lc WHERE lc.ParentLoiId = L.Id AND ISNULL(lc.IsDeleted, 0) = 0)))
        GROUP BY DA.TenDuAn ORDER BY COUNT(1) DESC) B
    UNION ALL
    SELECT Ten, SoLuong, Loai FROM (
        SELECT TOP 5 GD.TenGoi AS Ten, COUNT(1) AS SoLuong, N'GiaiDoanNgHen' AS Loai
        FROM DUAN_QUANLYCONGVIEC C
        INNER JOIN DM_GIAIDOANDUAN GD ON GD.Id = C.GiaiDoanId
        WHERE ISNULL(C.IsDeleted, 0) = 0 AND C.TrangThaiId <> 6 AND C.ThucTeDenNgay IS NOT NULL AND CONVERT(DATE, C.ThucTeDenNgay) < @Today
        GROUP BY GD.TenGoi ORDER BY COUNT(1) DESC) G
    ORDER BY Loai, SoLuong DESC;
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
	/* 16/12/2026: cộng từng nguồn TRƯỚC rồi mới ghép — trước đây ghép việc × dòng giờ × lỗi nên giờ bị nhân lên (giờ công, giờ dự kiến) */
	WITH g AS (
		SELECT CV.DuAnId, SUM(CT.SoGioCong) Gio FROM DUAN_QUANLYCONGVIEC CV JOIN DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.CongViecId = CV.Id AND ISNULL(CT.IsDeleted, 0) = 0
		WHERE CV.IsDeleted = 0 GROUP BY CV.DuAnId),
	dk AS (SELECT DuAnId, SUM(GioCongDuKien) Gio FROM DUAN_QUANLYCONGVIEC WHERE IsDeleted = 0 GROUP BY DuAnId),
	l AS (
		SELECT CV.DuAnId, SUM(CVL.SoGioTest) Test, SUM(CVL.SoGioFix) Fix
		FROM DUAN_QUANLYCONGVIEC CV JOIN DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.CongViecId = CV.Id AND ISNULL(CT.IsDeleted, 0) = 0
		JOIN DUAN_QUANLYCONGVIEC_LOI CVL ON CVL.ChiTietCongViecId = CT.Id AND ISNULL(CVL.IsDeleted, 0) = 0
		WHERE CV.IsDeleted = 0 GROUP BY CV.DuAnId)
	SELECT
		DA.TenDuAn,
		DA.IsActived,
		ISNULL(SUM(g.Gio), 0) AS TongSoGioCong,
		ISNULL(SUM(dk.Gio), 0) AS GioCongDuKien,
		ISNULL(SUM(l.Test), 0) AS TongSoGioTest,
		ISNULL(SUM(l.Fix), 0) AS TongSoGioFix,
		ISNULL(SUM(g.Gio), 0) + ISNULL(SUM(l.Test), 0) + ISNULL(SUM(l.Fix), 0) AS TongSoGioCuaDuAn,
		CASE WHEN DA.IsActived = 1 THEN N'Đang thực hiện' ELSE N'Dừng thực hiện' END AS TrangThai
	FROM DUAN_QUANLYDUAN DA
	LEFT JOIN g ON g.DuAnId = DA.Id
	LEFT JOIN dk ON dk.DuAnId = DA.Id
	LEFT JOIN l ON l.DuAnId = DA.Id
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

-- =============================================
-- Author:     Hồ Hữu Hiéu
-- Create date: 08-06-2025
-- Modified:  
-- Description: Lấy danh sách du an theo buoc
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_DuAn_Theo_Buoc]
    @iGiaiDoanId UNIQUEIDENTIFIER,
	@iNguoiChuTriId UNIQUEIDENTIFIER,
	@iChuDauTu NVARCHAR(Max),
	@iTrangThai NVARCHAR(131),
	  
	@iTextSearch NVARCHAR(4000),
    @oTotalRow BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT 
        DA.Id,
        DA.TenDuAn,
        DA.MaDuAn,
        DA.ChuDauTu,
		DA.GiaiDoanId,

        -- Xử lý trạng thái theo ngày kết thúc
        CASE 
            WHEN DA.ThoiGianKetThuc IS NULL THEN N'<span class="chua-thoi-gian trang-thai">Chưa có thời gian</span>'
            WHEN DATEDIFF(DAY, DA.ThoiGianKetThuc, GETDATE()) > 0 THEN N'<span class="tre-han trang-thai">Trễ</span>'
            WHEN DATEDIFF(DAY, DA.ThoiGianKetThuc, GETDATE()) = 0 THEN N'<span class="den-han trang-thai">Đến hạn</span>'
            ELSE 
			CASE
				WHEN isnull(GD.Ma,'')='GD05' then N'<span class="trong-han-ht trang-thai">Trong hạn</span>'
				else N'<span class="trong-han-cht trang-thai">Trong hạn</span>' end
			
        END AS TenTrangThai,

        DA.ThoiGianKetThuc AS DuKienDenNgay,

        /* 16/12/2026: cộng từng nguồn trước rồi mới ghép — trước đây ghép việc × việc hoàn thành × người nên giờ, số tệp bị nhân lên và rất chậm */
        ISNULL(CVS.TongGio, 0) AS TongGioCong,
        ISNULL(CVS.GioHT, 0) AS TongGioCongHoanThanh,
        ISNULL(CASE WHEN CVS.TongGio > 0 THEN ROUND(1.0 * CVS.GioHT / CVS.TongGio, 4) ELSE 0 END, 0) AS TyLeHoanThanh,
        ISNULL(CVS.ViecHT, 0) AS CountViecHT,
        ISNULL(CVS.SoNguoi, 0) AS CountUsers,
        ISNULL(CVF.[Count], 0) AS CountFiles

    FROM dbo.DUAN_QUANLYDUAN DA
    LEFT JOIN (
        SELECT DuAnId, SUM(ISNULL(GioCongDuKien, TongThoiGianThucHien)) AS TongGio, SUM(ISNULL(TongThoiGianThucHien, 0)) AS GioHT,
               SUM(CASE WHEN TrangThaiId = 6 THEN 1 ELSE 0 END) AS ViecHT, COUNT(DISTINCT NguoiThucHienId) AS SoNguoi
        FROM dbo.DUAN_QUANLYCONGVIEC WHERE ISNULL(IsDeleted, 0) = 0 GROUP BY DuAnId
    ) AS CVS ON CVS.DuAnId = DA.Id
	LEFT JOIN (select * from dbo.DM_GIAIDOANDUAN GD  where GD.IsDeleted=0) GD ON GD.Id = DA.GiaiDoanId

    -- Tệp đính kèm
    LEFT JOIN (
        SELECT CV.DuAnId, COUNT(TDK.Id) AS [Count]
        FROM dbo.DUAN_QUANLYCONGVIEC CV
        INNER JOIN dbo.DUAN_QUANLYCONGVIEC_TEPDINHKEM TDK ON CV.Id = TDK.LienKetId
        WHERE CV.IsDeleted = 0 AND CV.ParentId IS NULL
        GROUP BY CV.DuAnId
    ) AS CVF ON CVF.DuAnId = DA.Id

    WHERE DA.IsDeleted = 0
      AND (@iGiaiDoanId IS NULL OR DA.GiaiDoanId = @iGiaiDoanId)
	   AND
          (
              ISNULL(@iNguoiChuTriId, 0x0) = 0x0
              OR DA.NguoiChuTriId = @iNguoiChuTriId
          )
		  AND
          (
              ISNULL(@iChuDauTu, '') = ''
              OR DA.ChuDauTu LIKE (N'%' + @iChuDauTu + '%') COLLATE Latin1_General_CI_AI
          )
		   AND
          (
              ISNULL(@iTrangThai, '') = ''
              OR (
			  ISNULL(@iTrangThai, '')='DANG-BAO-TRI' --moi bat dau
			  and 
			  (GD.Ma = 'GD04' or GD.Ma = 'HS'or GD.Ma = 'GD06'or GD.Ma = 'GD07')
			  )
			    OR (
			  ISNULL(@iTrangThai, '') ='DA-KET-THUC' --moi bat dau
			  and 
			  (GD.Ma = N'GD05')
			  )
			  OR (
			  ISNULL(@iTrangThai, '') ='DANG-THUC-HIEN' --moi bat dau
			  and 
			  (GD.Ma = N'GD01'  or GD.Ma = N'CB02' or GD.Ma = N'GD02' or GD.Ma = N'GD03'or GD.Ma = N'GD031' or GD.Ma = N'GD041' )
			  )
			   OR (
			  ISNULL(@iTrangThai, '') ='THEO-DOI' --moi bat dau
			  and 
			  (GD.Ma = N'GD01'  or GD.Ma = N'CB02' or GD.Ma = N'GD02' or GD.Ma = N'GD03'or GD.Ma = N'GD031' or GD.Ma = N'GD041' or GD.Ma = N'GD05')
			  )
          )
    ORDER BY GD.Ma ASC
	 SET @oTotalRow = 0;
END
GO
SET NOEXEC OFF
GO
