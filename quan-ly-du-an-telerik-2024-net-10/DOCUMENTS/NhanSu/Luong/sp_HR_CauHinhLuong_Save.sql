
CREATE OR ALTER PROCEDURE dbo.sp_HR_CauHinhLuong_Save
(
    @Id UNIQUEIDENTIFIER = NULL,
    @Nam INT,
    @Thang INT,

    @LuongCoSo DECIMAL(18,2) = NULL,
    @LuongToiThieuVung DECIMAL(18,2) = NULL,
    @SoNgayCongChuan DECIMAL(18,2) = NULL,

    @TyLeBhxhNld DECIMAL(18,4) = NULL,
    @TyLeBhytNld DECIMAL(18,4) = NULL,
    @TyLeBhtnNld DECIMAL(18,4) = NULL,
    @TyLeBhxhDv DECIMAL(18,4) = NULL,
    @TyLeBhytDv DECIMAL(18,4) = NULL,
    @TyLeBhtnDv DECIMAL(18,4) = NULL,
    @TyLeKpcdDv DECIMAL(18,4) = NULL,

    @HeSoOtNgayThuong DECIMAL(18,4) = NULL,
    @HeSoOtNgayNghi DECIMAL(18,4) = NULL,
    @HeSoOtNgayLe DECIMAL(18,4) = NULL,

    @GiamTruBanThan DECIMAL(18,2) = NULL,
    @GiamTruNguoiPhuThuoc DECIMAL(18,2) = NULL,
    @TyLeThuViec DECIMAL(18,4) = NULL,
    @ChuyenCanMacDinh DECIMAL(18,2) = NULL,

    @IsKhoa BIT = 0,
    @ChiXangXe BIT = 1,
    @IsActived BIT = 1,
    @GhiChu NVARCHAR(1000) = NULL,
    @NguoiThucHien NVARCHAR(256)
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @Nam IS NULL OR @Nam < 2000
    BEGIN
        SELECT CAST(0 AS BIT) Success, N'Năm không hợp lệ.' Message, NULL Id;
        RETURN;
    END

    IF @Thang IS NULL OR @Thang < 1 OR @Thang > 12
    BEGIN
        SELECT CAST(0 AS BIT) Success, N'Tháng không hợp lệ.' Message, NULL Id;
        RETURN;
    END

    IF EXISTS (
        SELECT 1
        FROM dbo.HR_CAUHINH_LUONG
        WHERE Nam = @Nam
          AND Thang = @Thang
          AND IsDeleted = 0
          AND (@Id IS NULL OR Id <> @Id)
    )
    BEGIN
        SELECT CAST(0 AS BIT) Success, N'Cấu hình lương tháng này đã tồn tại.' Message, NULL Id;
        RETURN;
    END

    IF @Id IS NULL OR @Id = '00000000-0000-0000-0000-000000000000'
    BEGIN
        DECLARE @NewId UNIQUEIDENTIFIER = NEWID();

        INSERT INTO dbo.HR_CAUHINH_LUONG
        (
            Id, Nam, Thang,
            LuongCoSo, LuongToiThieuVung, SoNgayCongChuan,
            TyLeBhxhNld, TyLeBhytNld, TyLeBhtnNld,
            TyLeBhxhDv, TyLeBhytDv, TyLeBhtnDv, TyLeKpcdDv,
            HeSoOtNgayThuong, HeSoOtNgayNghi, HeSoOtNgayLe,
            GiamTruBanThan, GiamTruNguoiPhuThuoc,
            TyLeThuViec, ChuyenCanMacDinh,
            IsKhoa, ChiXangXe, GhiChu,
            NgayTao, NguoiTao,
            IsDeleted, IsActived
        )
        VALUES
        (
            @NewId, @Nam, @Thang,
            @LuongCoSo, @LuongToiThieuVung, @SoNgayCongChuan,
            @TyLeBhxhNld, @TyLeBhytNld, @TyLeBhtnNld,
            @TyLeBhxhDv, @TyLeBhytDv, @TyLeBhtnDv, @TyLeKpcdDv,
            @HeSoOtNgayThuong, @HeSoOtNgayNghi, @HeSoOtNgayLe,
            @GiamTruBanThan, @GiamTruNguoiPhuThuoc,
            @TyLeThuViec, @ChuyenCanMacDinh,
            @IsKhoa, @ChiXangXe, @GhiChu,
            GETDATE(), @NguoiThucHien,
            0, @IsActived
        );

        SELECT CAST(1 AS BIT) Success, N'Thêm cấu hình lương thành công.' Message, @NewId Id;
        RETURN;
    END

    UPDATE dbo.HR_CAUHINH_LUONG
    SET
        Nam = @Nam,
        Thang = @Thang,
        LuongCoSo = @LuongCoSo,
        LuongToiThieuVung = @LuongToiThieuVung,
        SoNgayCongChuan = @SoNgayCongChuan,
        TyLeBhxhNld = @TyLeBhxhNld,
        TyLeBhytNld = @TyLeBhytNld,
        TyLeBhtnNld = @TyLeBhtnNld,
        TyLeBhxhDv = @TyLeBhxhDv,
        TyLeBhytDv = @TyLeBhytDv,
        TyLeBhtnDv = @TyLeBhtnDv,
        TyLeKpcdDv = @TyLeKpcdDv,
        HeSoOtNgayThuong = @HeSoOtNgayThuong,
        HeSoOtNgayNghi = @HeSoOtNgayNghi,
        HeSoOtNgayLe = @HeSoOtNgayLe,
        GiamTruBanThan = @GiamTruBanThan,
        GiamTruNguoiPhuThuoc = @GiamTruNguoiPhuThuoc,
        TyLeThuViec = @TyLeThuViec,
        ChuyenCanMacDinh = @ChuyenCanMacDinh,
        IsKhoa = @IsKhoa,
        ChiXangXe = @ChiXangXe,
        IsActived = @IsActived,
        GhiChu = @GhiChu,
        NgaySua = GETDATE(),
        NguoiSua = @NguoiThucHien
    WHERE Id = @Id
      AND IsDeleted = 0;

    SELECT CAST(1 AS BIT) Success, N'Cập nhật cấu hình lương thành công.' Message, @Id Id;
END
