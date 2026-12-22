/* =====================================================================
   10/12/2026 — Cấu hình bảo hiểm: nút Lưu luôn lỗi vì BE truyền @TyLeKpcdDv mà thủ tục không có tham số
   (KETNOIDB gặp tên lạ → truyền theo vị trí → lỗi đổi kiểu). Thêm @TyLeKpcdDv = NULL và lưu vào cột có sẵn
   HR_CAUHINH_BAOHIEM.TyLeKpcdDv (màn InsuranceConfig có ô KPCĐ; tính lương đọc cột này). Không đổi dữ liệu.
   Đã chạy: DEV 10/12/2026 + PROD 10/12/2026 (chủ dự án «Chạy PROD») — md5 9E7274FD khớp hai bên (bản cũ 94453D5C).
   Phục hồi: _saoluu_sp_HR_CauHinhBaoHiem_Save_truoc_kpcd_10-12.sql
   ===================================================================== */
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_CauHinhBaoHiem_Save
(
    @Id UNIQUEIDENTIFIER = NULL,
    @TuNgay DATE,
    @DenNgay DATE = NULL,

    @TyLeBhxhNld DECIMAL(18,4),
    @TyLeBhxhDv DECIMAL(18,4),

    @TyLeBhytNld DECIMAL(18,4),
    @TyLeBhytDv DECIMAL(18,4),

    @TyLeBhtnNld DECIMAL(18,4),
    @TyLeBhtnDv DECIMAL(18,4),

    @TyLeKpcdDv DECIMAL(18,4) = NULL,   -- 10/12/2026: KPCĐ đơn vị đóng (cột HR_CAUHINH_BAOHIEM.TyLeKpcdDv có sẵn, màn có ô nhập)

    @GhiChu NVARCHAR(1000) = NULL,
    @IsActived BIT = 1,
    @NguoiThucHien NVARCHAR(256)
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @TuNgay IS NULL
    BEGIN
        SELECT CAST(0 AS BIT) Success, N'Vui lòng nhập ngày áp dụng.' Message, NULL Id;
        RETURN;
    END

    IF @DenNgay IS NOT NULL AND @DenNgay < @TuNgay
    BEGIN
        SELECT CAST(0 AS BIT) Success, N'Đến ngày phải lớn hơn hoặc bằng Từ ngày.' Message, NULL Id;
        RETURN;
    END

    IF EXISTS
    (
        SELECT 1
        FROM dbo.HR_CAUHINH_BAOHIEM X
        WHERE X.IsDeleted = 0
          AND (@Id IS NULL OR X.Id <> @Id)
          AND (
                @TuNgay BETWEEN X.TuNgay AND ISNULL(X.DenNgay, '9999-12-31')
                OR ISNULL(@DenNgay, '9999-12-31') BETWEEN X.TuNgay AND ISNULL(X.DenNgay, '9999-12-31')
                OR X.TuNgay BETWEEN @TuNgay AND ISNULL(@DenNgay, '9999-12-31')
          )
    )
    BEGIN
        SELECT CAST(0 AS BIT) Success, N'Khoảng thời gian áp dụng bị trùng với cấu hình khác.' Message, NULL Id;
        RETURN;
    END

    IF @Id IS NULL OR @Id = '00000000-0000-0000-0000-000000000000'
    BEGIN
        DECLARE @NewId UNIQUEIDENTIFIER = NEWID();

        INSERT INTO dbo.HR_CAUHINH_BAOHIEM
        (
            Id,
            TuNgay,
            DenNgay,
            TyLeBhxhNld,
            TyLeBhxhDv,
            TyLeBhytNld,
            TyLeBhytDv,
            TyLeBhtnNld,
            TyLeBhtnDv,
            TyLeKpcdDv,
            GhiChu,
            IsActived,
            NgayTao,
            NguoiTao,
            IsDeleted
        )
        VALUES
        (
            @NewId,
            @TuNgay,
            @DenNgay,
            @TyLeBhxhNld,
            @TyLeBhxhDv,
            @TyLeBhytNld,
            @TyLeBhytDv,
            @TyLeBhtnNld,
            @TyLeBhtnDv,
            @TyLeKpcdDv,
            @GhiChu,
            @IsActived,
            GETDATE(),
            @NguoiThucHien,
            0
        );

        SELECT CAST(1 AS BIT) Success, N'Thêm cấu hình bảo hiểm thành công.' Message, @NewId Id;
        RETURN;
    END

    UPDATE dbo.HR_CAUHINH_BAOHIEM
    SET
        TuNgay = @TuNgay,
        DenNgay = @DenNgay,
        TyLeBhxhNld = @TyLeBhxhNld,
        TyLeBhxhDv = @TyLeBhxhDv,
        TyLeBhytNld = @TyLeBhytNld,
        TyLeBhytDv = @TyLeBhytDv,
        TyLeBhtnNld = @TyLeBhtnNld,
        TyLeBhtnDv = @TyLeBhtnDv,
        TyLeKpcdDv = @TyLeKpcdDv,
        GhiChu = @GhiChu,
        IsActived = @IsActived,
        NgaySua = GETDATE(),
        NguoiSua = @NguoiThucHien
    WHERE Id = @Id
      AND IsDeleted = 0;

    SELECT CAST(1 AS BIT) Success, N'Cập nhật cấu hình bảo hiểm thành công.' Message, @Id Id;
END
GO
