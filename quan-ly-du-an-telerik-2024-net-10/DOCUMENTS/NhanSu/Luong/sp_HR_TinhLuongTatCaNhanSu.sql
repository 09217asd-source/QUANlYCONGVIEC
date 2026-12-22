 CREATE OR ALTER PROCEDURE dbo.sp_HR_TinhLuongTatCaNhanSu
(
    @Nam INT,
    @Thang INT,
    @NguoiThucHien NVARCHAR(256)
)
AS
BEGIN
    SET NOCOUNT ON;

    IF ISNULL(@Nam, 0) <= 0 SET @Nam = YEAR(GETDATE());
    IF ISNULL(@Thang, 0) <= 0 SET @Thang = MONTH(GETDATE());
    IF ISNULL(@NguoiThucHien, N'') = N'' SET @NguoiThucHien = N'system';

    DECLARE @SoNgayCongChuan DECIMAL(18,2);

    SET @SoNgayCongChuan = dbo.fn_GetTongNgayTrongThang(@Nam, @Thang);

    IF ISNULL(@SoNgayCongChuan, 0) = 0
    BEGIN
        EXEC dbo.sp_HR_GenerateThangCong
            @TuNam = @Nam,
            @DenNam = @Nam,
            @ChinhSachNgayCongId = NULL,
            @NguoiThucHien = @NguoiThucHien;

        SET @SoNgayCongChuan = dbo.fn_GetTongNgayTrongThang(@Nam, @Thang);
    END

    DECLARE
        @NhanSuId UNIQUEIDENTIFIER,
        @TongSo INT = 0,
        @ThanhCong INT = 0,
        @Loi INT = 0,
        @Message NVARCHAR(MAX) = N'',
        @SoNhomB INT = 0;

    DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
        SELECT Id
        FROM dbo.THONGTINNHANSU
        WHERE ISNULL(IsDeleted, 0) = 0
          AND ISNULL(IsActived, 1) = 1
          AND ISNULL(LoaiNhanVienId, 0) = 1
        ORDER BY ISNULL(ThuTu, 999999), HoTen;

    OPEN cur;
    FETCH NEXT FROM cur INTO @NhanSuId;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @TongSo += 1;

        BEGIN TRY
            EXEC dbo.sp_HR_TinhLuongNhanSu
                @NhanSuId = @NhanSuId,
                @Nam = @Nam,
                @Thang = @Thang,
                @NguoiThucHien = @NguoiThucHien,
                @IsReturnResult = 0;

            SET @ThanhCong += 1;
        END TRY
        BEGIN CATCH
            SET @Loi += 1;
            SET @Message += CONVERT(NVARCHAR(50), @NhanSuId) + N': ' + ERROR_MESSAGE() + CHAR(13);
        END CATCH;

        FETCH NEXT FROM cur INTO @NhanSuId;
    END

    CLOSE cur;
    DEALLOCATE cur;

    -- [V2] Phat sinh them ban luong NHAP cho NHOM B (CTV/khoan/theo ngay); khong dung ban da duyet.
    BEGIN TRY
        EXEC dbo.sp_HR_BangLuong_PhatSinhThang
            @iNam = @Nam, @iThang = @Thang, @iNguoiThucHien = @NguoiThucHien,
            @iTraKetQua = 0, @oSoDong = @SoNhomB OUTPUT;
    END TRY
    BEGIN CATCH
        SET @Loi += 1;
        SET @Message += N'PhatSinhNhomB: ' + ERROR_MESSAGE() + CHAR(13);
    END CATCH;

    SELECT
        CAST(CASE WHEN @Loi = 0 THEN 1 ELSE 0 END AS BIT) AS Success,
        @TongSo AS TongSo,
        @ThanhCong AS ThanhCong,
        @Loi AS Loi,
        CASE
            WHEN @Loi = 0
                THEN N'Tính lương thành công ' + CAST(@ThanhCong AS NVARCHAR(20)) + N'/' + CAST(@TongSo AS NVARCHAR(20)) + N' nhân sự chính thức + ' + CAST(@SoNhomB AS NVARCHAR(20)) + N' nhóm B (CTV/khoán/ngày).'
            ELSE
                N'Tính lương xong. Thành công: ' + CAST(@ThanhCong AS NVARCHAR(20))
                + N', lỗi: ' + CAST(@Loi AS NVARCHAR(20)) + CHAR(13) + @Message
        END AS Message;
END
