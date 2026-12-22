/* 02/12/2026 — QUY ƯỚC LƯƠNG: «số liên kết đổi nhưng ô đã sửa tay» → cảnh báo, người dùng chấp nhận.
   sp_HR_SOLUONG_DieuChinh_Luu thêm tham số CapNhatGoc = 1: GIỮ số sửa tay nhưng ghi nhận «số theo công thức» mới (GiaTriGoc) để thôi cảnh báo;
   lịch sử ô ghi HanhDong = 'GIU' (số trước = số sau, GiaTriGoc = số liên kết mới). Chọn «Theo số mới» = phục hồi ô (sl-dc-phuchoi) như cũ.
   Phục hồi theo LẦN: FE gọi lại sl-dc-luu với số của lần đã chọn (ghi thêm 1 lần mới, không xoá lịch sử).
   Bản gốc lấy từ OBJECT_DEFINITION trên PROD 02/12 (đã có chặn tháng đã chi 51101). PROD + DEV. Chạy lại được. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_SOLUONG_DieuChinh_Luu
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT),
            @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @Sheet VARCHAR(30) = JSON_VALUE(@ThamSo, '$.Sheet'),
            @KhoaDong NVARCHAR(200) = JSON_VALUE(@ThamSo, '$.KhoaDong'),
            @Cot NVARCHAR(100) = JSON_VALUE(@ThamSo, '$.Cot'),
            @TenCot NVARCHAR(200) = JSON_VALUE(@ThamSo, '$.TenCot'),
            @Goc NVARCHAR(500) = JSON_VALUE(@ThamSo, '$.GiaTriGoc'),
            @Moi NVARCHAR(500) = JSON_VALUE(@ThamSo, '$.GiaTriMoi'),
            @LyDo NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.LyDo'))), N''),
            @CapNhatGoc BIT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.CapNhatGoc') AS BIT), 0);   -- [02/12] giữ số sửa tay, ghi nhận số liên kết mới
    IF @Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12 OR ISNULL(@Sheet, '') = '' OR ISNULL(@KhoaDong, '') = '' OR ISNULL(@Cot, '') = ''
        THROW 50001, N'Thiếu kỳ, sheet, dòng hoặc cột cần sửa.', 1;

    DECLARE @Id UNIQUEIDENTIFIER, @GocCu NVARCHAR(500), @Truoc NVARCHAR(500);
    SELECT @Id = Id, @GocCu = GiaTriGoc, @Truoc = GiaTriMoi FROM dbo.HR_SOLUONG_DIEUCHINH
    WHERE IsDeleted = 0 AND Nam = @Nam AND Thang = @Thang AND Sheet = @Sheet AND KhoaDong = @KhoaDong AND Cot = @Cot;
    DECLARE @GocDung NVARCHAR(500) = CASE WHEN @CapNhatGoc = 1 AND @Goc IS NOT NULL THEN @Goc ELSE ISNULL(@GocCu, @Goc) END;
    DECLARE @Lan INT = 1 + (SELECT COUNT(*) FROM dbo.HR_SOLUONG_DIEUCHINH_LS WHERE Nam = @Nam AND Thang = @Thang AND Sheet = @Sheet AND KhoaDong = @KhoaDong AND Cot = @Cot);
    IF ISNULL(@Moi, N'') <> ISNULL(@GocDung, N'') AND @LyDo IS NULL
        THROW 50002, N'Nhập ghi chú (lý do / căn cứ) cho lần sửa này — comment sẽ hiện tại ô.', 1;

    IF dbo.fn_HR_LUONG_KhoaChiTra(@Nam, @Thang) = 1 THROW 51101, N'Tháng đã chi trả — số liệu thực tế đã khoá (không sửa / phục hồi). Chỉ ceo mới mở khoá sửa được.', 1;   -- [01/12] khoá kỳ đã chi
    BEGIN TRAN;
    IF ISNULL(@Moi, N'') = ISNULL(@GocDung, N'')
    BEGIN   -- sửa về đúng số gốc = phục hồi
        IF @Id IS NOT NULL
        BEGIN
            UPDATE dbo.HR_SOLUONG_DIEUCHINH SET IsDeleted = 1, NguoiPhucHoi = @Nguoi, NgayPhucHoi = GETDATE() WHERE Id = @Id;
            INSERT dbo.HR_SOLUONG_DIEUCHINH_LS (Nam, Thang, Sheet, KhoaDong, Cot, TenCot, Lan, HanhDong, GiaTriGoc, GiaTriTruoc, GiaTriSau, GhiChu, NguoiSua)
            VALUES (@Nam, @Thang, @Sheet, @KhoaDong, @Cot, @TenCot, @Lan, 'PHUCHOI', @GocDung, @Truoc, @GocDung, ISNULL(@LyDo, N'Về số theo công thức'), @Nguoi);
        END
    END
    ELSE
    BEGIN
        IF @Id IS NULL
            INSERT dbo.HR_SOLUONG_DIEUCHINH (Nam, Thang, Sheet, KhoaDong, Cot, TenCot, GiaTriGoc, GiaTriMoi, LyDo, NguoiSua, SoLan)
            VALUES (@Nam, @Thang, @Sheet, @KhoaDong, @Cot, @TenCot, @Goc, @Moi, @LyDo, @Nguoi, @Lan);
        ELSE
            UPDATE dbo.HR_SOLUONG_DIEUCHINH   -- giữ GiaTriGoc của lần sửa đầu; trạng thái hiện tại = lần mới nhất
            SET GiaTriMoi = @Moi, LyDo = @LyDo, GiaTriGoc = CASE WHEN @CapNhatGoc = 1 THEN @GocDung ELSE GiaTriGoc END, TenCot = ISNULL(@TenCot, TenCot), NguoiSua = @Nguoi, NgaySua = GETDATE(), SoLan = @Lan
            WHERE Id = @Id;
        INSERT dbo.HR_SOLUONG_DIEUCHINH_LS (Nam, Thang, Sheet, KhoaDong, Cot, TenCot, Lan, HanhDong, GiaTriGoc, GiaTriTruoc, GiaTriSau, GhiChu, NguoiSua)
        VALUES (@Nam, @Thang, @Sheet, @KhoaDong, @Cot, @TenCot, @Lan, CASE WHEN @CapNhatGoc = 1 THEN 'GIU' ELSE 'SUA' END, @GocDung, ISNULL(@Truoc, @GocDung), @Moi, @LyDo, @Nguoi);
    END
    COMMIT;
    EXEC dbo.sp_HR_SOLUONG_DieuChinh_DS @ThamSo, @Nguoi;
END
GO
