/* =====================================================================
   SỬA LỖI THẬT TRÊN NHẬT KÝ PROD (dbo.Log, Level=ERROR, 03–10/12/2026)
   - Lỗi 2: QuanLyCongViecController.GetBoardAsync «Invalid object name 'dbo.DUAN'» (Kanban Pro / TTCV)
            → sp_QCVPRO_KanbanBoard_Fast: dbo.DUAN → DUAN_QUANLYDUAN.TenDuAn; DoUuTien→MucUuTien;
              PhanTramHoanThanh→TienDo; CreatedDate/UpdatedDate→NgayTao/NgaySua; bỏ việc đã xoá.
   - Lỗi 4: QuanLyCongViecController.MoveStatus «Object of type 'System.Int32' cannot be converted to type 'System.Boolean'»
            → sp_QCV_MoveStatus trả Success/Status kiểu BIT (ModelXacNhan.Success là bool).
   Idempotent (CREATE OR ALTER). Chỉ đổi SP, không đổi dữ liệu.
   DEV ✓ + PROD ✓ 10/12/2026 (chủ dự án «Chạy PROD Kanban + MoveStatus»), md5 utf-16 OBJECT_DEFINITION DEV = PROD: Kanban 54bbb801073e5948922837e836fd00c8,
                            MoveStatus f18048243412a194b9cb5e6ee3c5daa5.
   Không cần deploy BE/FE. Phục hồi: chạy _saoluu_PROD_sp_QCVPRO_KanbanBoard_Fast_truoc_10-12.sql + _saoluu_PROD_sp_QCV_MoveStatus_truoc_10-12.sql (đổi CREATE → CREATE OR ALTER).
   ===================================================================== */
GO


CREATE OR ALTER PROCEDURE [dbo].[sp_QCVPRO_KanbanBoard_Fast]
(
    @DuAnId UNIQUEIDENTIFIER = NULL,
    @Keyword NVARCHAR(500) = NULL,
    @NguoiThucHienId UNIQUEIDENTIFIER = NULL,
    @NguoiKiemTraId UNIQUEIDENTIFIER = NULL,
    @AssignTo UNIQUEIDENTIFIER = NULL,
    @CongViecId UNIQUEIDENTIFIER = NULL,
    @TrangThaiId INT = NULL,
    @ChiQuaHan BIT = 0,
    @ChiViecCuaToi BIT = 0,
    @CurrentUserId UNIQUEIDENTIFIER = NULL,
    @AnHoanThanh BIT = 0,
    @OnlyParent BIT = 0,
    @TakePerColumn INT = 30,
    @IsTruongPhong BIT = 0
)
AS
/* 10/12/2026: sửa lỗi PROD «Invalid object name dbo.DUAN» (GetBoardAsync, Kanban Pro):
   dbo.DUAN -> dbo.DUAN_QUANLYDUAN (TenDuAn); DoUuTien -> MucUuTien; PhanTramHoanThanh -> TienDo;
   CreatedDate/UpdatedDate -> NgayTao/NgaySua; bỏ việc đã xoá (IsDeleted). */
BEGIN
    SET NOCOUNT ON;

    IF @TakePerColumn IS NULL OR @TakePerColumn <= 0
        SET @TakePerColumn = 30;

    ;WITH BASE AS
    (
        SELECT
            C.Id,
            C.TenCongViec,

            C.DuAnId,
            DA.TenDuAn AS TenDuAn,

            C.GiaiDoanId,
            GD.TenGoi AS TenGiaiDoan,

            C.CongViecGiaiDoanId,
            C.CongViecLienQuanId,
            CHA.TenCongViec AS TenCongViecCha,

            C.GhiChu,

            C.NguoiThucHienId,
            NTH.UserName AS TenNguoiThucHien,

            C.NguoiKiemTraId,
            NKT.UserName AS TenNguoiKiemTra,

            C.AssignTo,
            NGA.UserName AS TenNguoiGiao,

            C.TrangThaiId,
            CASE C.TrangThaiId
                WHEN 1 THEN N'Mới'
                WHEN 2 THEN N'Đã giao'
                WHEN 3 THEN N'Đang làm'
                WHEN 4 THEN N'Test / Kiểm tra'
                WHEN 5 THEN N'Chờ xác nhận'
                WHEN 6 THEN N'Hoàn thành'
                WHEN 7 THEN N'Lỗi / Trả lại'
                WHEN 8 THEN N'Sửa lỗi'
                ELSE N''
            END AS TrangThaiText,

            CASE C.TrangThaiId
                WHEN 1 THEN N'#9ca3af'
                WHEN 2 THEN N'#60a5fa'
                WHEN 3 THEN N'#2563eb'
                WHEN 4 THEN N'#f59e0b'
                WHEN 5 THEN N'#8b5cf6'
                WHEN 6 THEN N'#10b981'
                WHEN 7 THEN N'#ef4444'
                WHEN 8 THEN N'#fb7185'
                ELSE N'#9ca3af'
            END AS MauTrangThai,

            C.DuKienTuNgay,
            C.DuKienDenNgay,

            CASE
                WHEN C.DuKienDenNgay IS NULL THEN N'-'
                ELSE CONVERT(NVARCHAR(10), C.DuKienDenNgay, 103)
            END AS HanHienThi,

            ISNULL(C.GioCongDuKien, 0) AS GioCongDuKien,
            ISNULL(C.SoGioThucTe, 0) AS SoGioThucTe,

            CAST(ISNULL(C.MucUuTien, 0) AS INT) AS DoUuTien,
            CASE CAST(ISNULL(C.MucUuTien, 0) AS INT)
                WHEN 1 THEN N'Thấp'
                WHEN 2 THEN N'Trung bình'
                WHEN 3 THEN N'Cao'
                WHEN 4 THEN N'Khẩn'
                ELSE N'Bình thường'
            END AS UuTienText,

            CAST(ISNULL(C.TienDo, 0) AS DECIMAL(18,2)) AS PhanTramHoanThanh,
            CONCAT(CONVERT(NVARCHAR(10), CAST(ISNULL(C.TienDo, 0) AS DECIMAL(18,0))), N'%') AS TienDoText,

            CASE WHEN C.CongViecLienQuanId IS NULL THEN 0 ELSE 1 END AS IsSubTask,
            CASE WHEN C.TrangThaiId = 6 THEN 1 ELSE 0 END AS IsDone,

            CASE
                WHEN C.DuKienDenNgay IS NOT NULL
                     AND CONVERT(DATE, C.DuKienDenNgay) < CONVERT(DATE, GETDATE())
                     AND C.TrangThaiId <> 6
                THEN 1
                ELSE 0
            END AS IsQuaHan,

            CASE
                WHEN @CurrentUserId IS NOT NULL AND C.NguoiThucHienId = @CurrentUserId THEN 1
                ELSE 0
            END AS IsNguoiThucHienHienTai,

            CASE
                WHEN @CurrentUserId IS NOT NULL AND C.NguoiKiemTraId = @CurrentUserId THEN 1
                ELSE 0
            END AS IsNguoiKiemTraHienTai,

            CASE
                WHEN @IsTruongPhong = 1 THEN 1
                ELSE 0
            END AS IsTruongPhongHienTai,

            C.NgayTao AS CreatedDate,
            C.NgaySua AS UpdatedDate
        FROM dbo.DUAN_QUANLYCONGVIEC C
        LEFT JOIN dbo.DUAN_QUANLYDUAN DA
            ON C.DuAnId = DA.Id
        LEFT JOIN dbo.DM_GIAIDOANDUAN GD
            ON C.GiaiDoanId = GD.Id
        LEFT JOIN dbo.TAIKHOAN NTH
            ON C.NguoiThucHienId = NTH.Id
        LEFT JOIN dbo.TAIKHOAN NKT
            ON C.NguoiKiemTraId = NKT.Id
        LEFT JOIN dbo.TAIKHOAN NGA
            ON C.AssignTo = NGA.Id
        LEFT JOIN dbo.DUAN_QUANLYCONGVIEC CHA
            ON C.CongViecLienQuanId = CHA.Id
        WHERE 1 = 1
          AND ISNULL(C.IsDeleted, 0) = 0   -- 10/12: bỏ việc đã xoá
          AND (@DuAnId IS NULL OR C.DuAnId = @DuAnId)
          AND (@NguoiThucHienId IS NULL OR C.NguoiThucHienId = @NguoiThucHienId)
          AND (@NguoiKiemTraId IS NULL OR C.NguoiKiemTraId = @NguoiKiemTraId)
          AND (@AssignTo IS NULL OR C.AssignTo = @AssignTo)
          AND (@TrangThaiId IS NULL OR C.TrangThaiId = @TrangThaiId)

          AND (
                @Keyword IS NULL OR LTRIM(RTRIM(@Keyword)) = N''
                OR C.TenCongViec LIKE N'%' + @Keyword + N'%'
                OR ISNULL(C.GhiChu, N'') LIKE N'%' + @Keyword + N'%'
                OR ISNULL(NTH.UserName, N'') LIKE N'%' + @Keyword + N'%'
                OR ISNULL(NKT.UserName, N'') LIKE N'%' + @Keyword + N'%'
                OR ISNULL(DA.TenDuAn, N'') LIKE N'%' + @Keyword + N'%'
                OR ISNULL(CHA.TenCongViec, N'') LIKE N'%' + @Keyword + N'%'
              )

          AND (
                @CongViecId IS NULL
                OR C.Id = @CongViecId
                OR C.CongViecLienQuanId = @CongViecId
              )

          AND (
                @ChiViecCuaToi = 0
                OR (
                    @CurrentUserId IS NOT NULL
                    AND (
                        C.NguoiThucHienId = @CurrentUserId
                        OR C.NguoiKiemTraId = @CurrentUserId
                        OR C.AssignTo = @CurrentUserId
                    )
                )
              )

          AND (
                @ChiQuaHan = 0
                OR (
                    C.DuKienDenNgay IS NOT NULL
                    AND CONVERT(DATE, C.DuKienDenNgay) < CONVERT(DATE, GETDATE())
                    AND C.TrangThaiId <> 6
                )
              )

          AND (
                @AnHoanThanh = 0
                OR C.TrangThaiId <> 6
              )

          AND (
                @OnlyParent = 0
                OR C.CongViecLienQuanId IS NULL
              )
    ),
    COUNT_SUB AS
    (
        SELECT
            B.*,
            (
                SELECT COUNT(1)
                FROM dbo.DUAN_QUANLYCONGVIEC X
                WHERE X.CongViecLienQuanId = B.Id AND ISNULL(X.IsDeleted, 0) = 0
            ) AS SoCongViecCon,
            (
                SELECT COUNT(1)
                FROM dbo.DUAN_QUANLYCONGVIEC X
                WHERE X.CongViecLienQuanId = B.Id AND ISNULL(X.IsDeleted, 0) = 0
                  AND X.TrangThaiId = 6
            ) AS SoCongViecConHoanThanh
        FROM BASE B
    ),
    SORTED AS
    (
        SELECT
            *,
            ROW_NUMBER() OVER
            (
                PARTITION BY TrangThaiId
                ORDER BY
                    CASE WHEN IsQuaHan = 1 THEN 0 ELSE 1 END,
                    CASE WHEN IsSubTask = 0 THEN 0 ELSE 1 END,
                    CASE WHEN DuKienDenNgay IS NULL THEN 1 ELSE 0 END,
                    DuKienDenNgay ASC,
                    UpdatedDate DESC,
                    CreatedDate DESC
            ) AS RN
        FROM COUNT_SUB
    )
    SELECT
        Id,
        TenCongViec,

        DuAnId,
        TenDuAn,

        GiaiDoanId,
        TenGiaiDoan,

        CongViecGiaiDoanId,
        CongViecLienQuanId,
        TenCongViecCha,

        GhiChu,

        NguoiThucHienId,
        TenNguoiThucHien,

        NguoiKiemTraId,
        TenNguoiKiemTra,

        AssignTo,
        TenNguoiGiao,

        TrangThaiId,
        TrangThaiText,
        MauTrangThai,

        DuKienTuNgay,
        DuKienDenNgay,
        HanHienThi,

        GioCongDuKien,
        SoGioThucTe,

        DoUuTien,
        UuTienText,

        PhanTramHoanThanh,
        TienDoText,

        IsSubTask,
        IsDone,
        IsQuaHan,

        SoCongViecCon,
        SoCongViecConHoanThanh,

        IsNguoiThucHienHienTai,
        IsNguoiKiemTraHienTai,
        IsTruongPhongHienTai
    FROM SORTED
    WHERE RN <= @TakePerColumn
    ORDER BY TrangThaiId, RN;
END

GO

CREATE OR ALTER PROCEDURE sp_QCV_MoveStatus
(
    @Id UNIQUEIDENTIFIER,
    @TrangThaiId INT,
    @AssignTo UNIQUEIDENTIFIER = NULL,
    @Mode NVARCHAR(50) = NULL,
    @ItemType NVARCHAR(50) = NULL,
    @NguoiSua NVARCHAR(256)
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @OldTrangThaiId INT;

    -- Lấy trạng thái cũ
    SELECT @OldTrangThaiId = TrangThaiId
    FROM DUAN_QUANLYCONGVIEC
    WHERE Id = @Id;

    --------------------------------------------------
    -- UPDATE CHÍNH
    --------------------------------------------------
    UPDATE DUAN_QUANLYCONGVIEC
    SET 
        TrangThaiId = @TrangThaiId,
        AssignTo = ISNULL(@AssignTo, AssignTo),
        NgaySua = GETDATE(),
        NguoiSua = @NguoiSua
    WHERE Id = @Id;

    --------------------------------------------------
    -- 1️⃣ CỘT 1 → 2 (Mới → Đã giao)
    --------------------------------------------------
    IF @OldTrangThaiId = 1 AND @TrangThaiId = 2
    BEGIN
        UPDATE DUAN_QUANLYCONGVIEC
        SET IsXacNhan = 1
        WHERE Id = @Id;
    END

    --------------------------------------------------
    -- 2️⃣ CỘT 2 → 3 (Bắt đầu làm)
    --------------------------------------------------
    IF @OldTrangThaiId = 2 AND @TrangThaiId = 3
    BEGIN
        UPDATE DUAN_QUANLYCONGVIEC
        SET ThucTeTuNgay = ISNULL(ThucTeTuNgay, GETDATE())
        WHERE Id = @Id;
    END

    --------------------------------------------------
    -- 3️⃣ CỘT 3 → 6 (Hoàn thành nhanh)
    --------------------------------------------------
    IF @TrangThaiId = 6
    BEGIN
        UPDATE DUAN_QUANLYCONGVIEC
        SET 
            NgayHoanThanh = GETDATE(),
            IsXacNhan = 1,
            ThucTeDenNgay = ISNULL(ThucTeDenNgay, GETDATE())
        WHERE Id = @Id;
    END

    --------------------------------------------------
    -- 4️⃣ MỞ LẠI (6 → 3)
    --------------------------------------------------
    IF @OldTrangThaiId = 6 AND @TrangThaiId = 3
    BEGIN
        UPDATE DUAN_QUANLYCONGVIEC
        SET 
            NgayHoanThanh = NULL,
            IsXacNhan = 0
        WHERE Id = @Id;
    END

    --------------------------------------------------
    -- 5️⃣ RESET TEST nếu quay lại trạng thái làm
    --------------------------------------------------
    IF @TrangThaiId = 3
    BEGIN
        UPDATE DUAN_QUANLYCONGVIEC
        SET ThoiGianTest = NULL
        WHERE Id = @Id;
    END

    --------------------------------------------------
    -- 10/12/2026: trả BIT (ModelXacNhan.Success là bool; thư viện cũ báo «Int32 cannot be converted to Boolean»)
    SELECT CAST(1 AS BIT) AS Success, CAST(1 AS BIT) AS Status, N'Cập nhật trạng thái thành công' AS Message;
END
GO
