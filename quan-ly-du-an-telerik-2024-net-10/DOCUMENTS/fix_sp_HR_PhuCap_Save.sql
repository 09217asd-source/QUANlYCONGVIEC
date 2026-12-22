USE [QUANLYDUAN_2024_DEV]
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_PhuCap_Save
(
    @Id UNIQUEIDENTIFIER = NULL,
    @MaPhuCap NVARCHAR(50),
    @TenPhuCap NVARCHAR(255),
    @LoaiPhuCap INT = NULL,
    @GhiChu NVARCHAR(1000) = NULL,
    @ThuTu INT = NULL,
    @IsActived BIT = 1,
    @NguoiThucHien NVARCHAR(256)
)
AS
BEGIN
    SET NOCOUNT ON;

    -- Kiểm tra nếu Id chưa tồn tại trong bảng => INSERT
    IF @Id IS NULL OR @Id = '00000000-0000-0000-0000-000000000000'
       OR NOT EXISTS (SELECT 1 FROM dbo.HR_DM_PHUCAP WHERE Id = @Id)
    BEGIN
        IF @Id IS NULL OR @Id = '00000000-0000-0000-0000-000000000000'
            SET @Id = NEWID();

        -- Check trùng mã
        IF EXISTS (
            SELECT 1 FROM dbo.HR_DM_PHUCAP
            WHERE MaPhuCap = @MaPhuCap
              AND ISNULL(IsDeleted, 0) = 0
        )
        BEGIN
            SELECT CAST(0 AS BIT) Success, N'Mã phụ cấp đã tồn tại.' Message, CAST(NULL AS UNIQUEIDENTIFIER) Id;
            RETURN;
        END

        INSERT INTO dbo.HR_DM_PHUCAP
        (
            Id, MaPhuCap, TenPhuCap, LoaiPhuCap,
            GhiChu, ThuTu, IsActived,
            NgayTao, NguoiTao, IsDeleted
        )
        VALUES
        (
            @Id, @MaPhuCap, @TenPhuCap, @LoaiPhuCap,
            @GhiChu, @ThuTu, ISNULL(@IsActived, 1),
            GETDATE(), @NguoiThucHien, 0
        );

        SELECT CAST(1 AS BIT) Success, N'Thêm phụ cấp thành công.' Message, @Id Id;
        RETURN;
    END
    ELSE
    BEGIN
        -- UPDATE
        IF EXISTS (
            SELECT 1 FROM dbo.HR_DM_PHUCAP
            WHERE MaPhuCap = @MaPhuCap
              AND Id <> @Id
              AND ISNULL(IsDeleted, 0) = 0
        )
        BEGIN
            SELECT CAST(0 AS BIT) Success, N'Mã phụ cấp đã tồn tại.' Message, @Id Id;
            RETURN;
        END

        UPDATE dbo.HR_DM_PHUCAP
        SET
            MaPhuCap = @MaPhuCap,
            TenPhuCap = @TenPhuCap,
            LoaiPhuCap = @LoaiPhuCap,
            GhiChu = @GhiChu,
            ThuTu = @ThuTu,
            IsActived = ISNULL(@IsActived, 1),
            NgaySua = GETDATE(),
            NguoiSua = @NguoiThucHien
        WHERE Id = @Id
          AND ISNULL(IsDeleted, 0) = 0;

        SELECT CAST(1 AS BIT) Success, N'Cập nhật phụ cấp thành công.' Message, @Id Id;
        RETURN;
    END
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_PhuCapDinhMuc_Save
(
    @Id UNIQUEIDENTIFIER = NULL,
    @PhuCapId UNIQUEIDENTIFIER,
    @KieuTinh INT,
    @TuThang INT = NULL,
    @DenThang INT = NULL,
    @ChucVuId UNIQUEIDENTIFIER = NULL,
    @DonViTinh INT,
    @SoTien DECIMAL(18,2),
    @TyLe DECIMAL(18,4) = NULL,
    @IsTinhTheoNgayCong BIT = 1,
    @GhiChu NVARCHAR(1000) = NULL,
    @ThuTu INT = NULL,
    @IsActived BIT = 1,
    @NguoiThucHien NVARCHAR(256)
)
AS
BEGIN
    SET NOCOUNT ON;

    -- VALIDATE
    IF @PhuCapId IS NULL
    BEGIN
        SELECT CAST(0 AS BIT) Success, N'Phụ cấp không hợp lệ.', CAST(NULL AS UNIQUEIDENTIFIER) Id;
        RETURN;
    END

    IF @KieuTinh = 1 AND @TuThang IS NULL
    BEGIN
        SELECT CAST(0 AS BIT) Success, N'Phải nhập Từ tháng.', CAST(NULL AS UNIQUEIDENTIFIER) Id;
        RETURN;
    END

    IF @KieuTinh = 2 AND @ChucVuId IS NULL
    BEGIN
        SELECT CAST(0 AS BIT) Success, N'Phải chọn chức vụ.', CAST(NULL AS UNIQUEIDENTIFIER) Id;
        RETURN;
    END

    -- INSERT: nếu chưa có Id hoặc Id chưa có trong DB
    IF @Id IS NULL OR @Id = '00000000-0000-0000-0000-000000000000'
       OR NOT EXISTS (SELECT 1 FROM dbo.HR_DM_PHUCAP_DINHMUC WHERE Id = @Id)
    BEGIN
        IF @Id IS NULL OR @Id = '00000000-0000-0000-0000-000000000000'
            SET @Id = NEWID();

        INSERT INTO dbo.HR_DM_PHUCAP_DINHMUC
        (
            Id, PhuCapId, KieuTinh,
            TuThang, DenThang, ChucVuId,
            DonViTinh, SoTien, TyLe,
            IsTinhTheoNgayCong,
            GhiChu, ThuTu, IsActived,
            NgayTao, NguoiTao, IsDeleted
        )
        VALUES
        (
            @Id, @PhuCapId, @KieuTinh,
            @TuThang, @DenThang, @ChucVuId,
            @DonViTinh, @SoTien, @TyLe,
            ISNULL(@IsTinhTheoNgayCong, 1),
            @GhiChu, @ThuTu, ISNULL(@IsActived, 1),
            GETDATE(), @NguoiThucHien, 0
        );

        SELECT CAST(1 AS BIT) Success, N'Thêm định mức thành công.', @Id Id;
        RETURN;
    END
    ELSE
    BEGIN
        -- UPDATE
        UPDATE dbo.HR_DM_PHUCAP_DINHMUC
        SET
            KieuTinh = @KieuTinh,
            TuThang = @TuThang,
            DenThang = @DenThang,
            ChucVuId = @ChucVuId,
            DonViTinh = @DonViTinh,
            SoTien = @SoTien,
            TyLe = @TyLe,
            IsTinhTheoNgayCong = ISNULL(@IsTinhTheoNgayCong, 1),
            GhiChu = @GhiChu,
            ThuTu = @ThuTu,
            IsActived = ISNULL(@IsActived, 1),
            NgaySua = GETDATE(),
            NguoiSua = @NguoiThucHien
        WHERE Id = @Id
          AND ISNULL(IsDeleted, 0) = 0;

        SELECT CAST(1 AS BIT) Success, N'Cập nhật định mức thành công.', @Id Id;
        RETURN;
    END
END
GO
