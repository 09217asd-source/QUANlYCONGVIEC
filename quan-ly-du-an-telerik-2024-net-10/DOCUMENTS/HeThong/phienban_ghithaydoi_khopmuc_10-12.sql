/* phienban_ghithaydoi_khopmuc_10-12.sql — sửa sp_HT_PhienBan_GhiThayDoi ghi nhầm mục khi tên mục là phần đầu của mục khác
   (VD @Muc = N'Chấm công' rơi vào «## Chấm công dự án» nếu tài liệu bắt đầu bằng mục đó). Chỉ đổi cách tìm tiêu đề mục: khớp đúng cả dòng.
   Idempotent (CREATE OR ALTER). Đã chạy: DEV 10/12/2026, PROD 10/12/2026 (md5 OBJECT_DEFINITION khớp A3CD3E2071DBEE3E0B844B3D2A74A1EE).
   Phục hồi: DOCUMENTS/HeThong/phienban_ghithaydoi_khopmuc_10-12_phuchoi.sql (bản trước, md5 BEE3831B1E4BED6E2EFED6C011B76C08). */
GO
/* ===== QUẢN LÝ PHIÊN BẢN KHI ĐỒNG BỘ VÀO SRC (06/12/2026, theo yêu cầu chủ dự án) =====
   Mỗi lần một thay đổi người dùng nhìn thấy được chép vào src chính → ghi MỘT dòng mô tả vào ghi chú của BẢN KẾ TIẾP:
     EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.11.26-b1',   -- số trong _AppVersion.cshtml ở src (bản đang chạy thật)
          @Muc = N'Công việc', @NoiDung = N'**Xử lý công việc**: … — [/XuLyCongViec](/XuLyCongViec)', @Nguoi = 'claude:<tên phiên>';
   - @PhienBan bỏ trống → dùng bản nháp mới nhất có số > bản đang chạy; chưa có → tạo «v<hôm nay>-b1» (trùng/thấp hơn thì tăng -bN).
   - Dòng thêm vào dưới tiêu đề «## <Muc>» (chưa có thì tạo mục mới ở cuối); trùng nguyên văn thì bỏ qua.
   - Lưu qua sp_HETHONG_HuongDan_Save → mỗi lần ghi là một phiên bản tài liệu vX.Y (ai, khi nào, ghi chú) = LỊCH SỬ thay đổi; xem/khôi phục ở /Home/HuongDan.
   - Khi triển khai: chủ dự án đổi _AppVersion.cshtml sang số bản này → mọi người dùng thấy hộp «Có gì mới».
   Trả về: PhienBan, Ma, DaThem (0 = trùng, bỏ qua). */
CREATE OR ALTER PROCEDURE dbo.sp_HT_PhienBan_GhiThayDoi
    @PhienBanDangChay VARCHAR(40) = NULL,
    @PhienBan VARCHAR(40) = NULL,
    @Muc NVARCHAR(200) = N'Cải tiến khác',
    @NoiDung NVARCHAR(2000),
    @MoTa NVARCHAR(2000) = NULL,          -- tóm tắt một câu của cả phiên bản (tuỳ chọn, ghi đè)
    @Nguoi VARCHAR(256) = 'system'
AS
BEGIN
    SET NOCOUNT ON;
    SET @NoiDung = LTRIM(RTRIM(ISNULL(@NoiDung, N'')));
    IF @NoiDung = N'' THROW 51902, N'Thiếu nội dung thay đổi.', 1;
    IF LEFT(@NoiDung, 2) <> N'- ' SET @NoiDung = N'- ' + @NoiDung;
    SET @Muc = NULLIF(LTRIM(RTRIM(REPLACE(ISNULL(@Muc, N''), N'#', N''))), N'');
    SET @Muc = ISNULL(@Muc, N'Cải tiến khác');
    DECLARE @KhoaChay VARCHAR(20) = ISNULL(dbo.fn_HT_PhienBan_Khoa(@PhienBanDangChay), '00000000-000');

    IF @PhienBan IS NOT NULL AND dbo.fn_HT_PhienBan_Khoa(@PhienBan) IS NULL THROW 51903, N'Số phiên bản phải dạng v2026.12.06-b1.', 1;
    IF @PhienBan IS NULL
        SELECT TOP 1 @PhienBan = 'v' + REPLACE(STUFF(STUFF(SUBSTRING(Ma, 12, 30), 5, 1, '.'), 8, 1, '.'), '.b', '-b')
        FROM dbo.HETHONG_HUONGDAN
        WHERE IsDeleted = 0 AND Nhom = N'Bản cập nhật' AND Ma LIKE 'phien-ban-v%' AND dbo.fn_HT_PhienBan_Khoa(Ma) > @KhoaChay
        ORDER BY dbo.fn_HT_PhienBan_Khoa(Ma) DESC;
    IF @PhienBan IS NULL
    BEGIN
        DECLARE @b INT = 1, @ngay VARCHAR(10) = REPLACE(CONVERT(VARCHAR(10), GETDATE(), 102), '-', '.');   -- yyyy.mm.dd
        WHILE dbo.fn_HT_PhienBan_Khoa('v' + @ngay + '-b' + CAST(@b AS VARCHAR(5))) <= @KhoaChay SET @b += 1;
        SET @PhienBan = 'v' + @ngay + '-b' + CAST(@b AS VARCHAR(5));
    END

    DECLARE @Ma NVARCHAR(200) = N'phien-ban-' + REPLACE(LOWER(@PhienBan), '.', '-');
    DECLARE @ND NVARCHAR(MAX), @MoTaCu NVARCHAR(2000), @TieuDe NVARCHAR(600), @ThuTu INT, @DaThem BIT = 1, @MaCu NVARCHAR(200) = NULL;
    IF EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = @Ma AND IsDeleted = 1) THROW 51904, N'Ghi chú phiên bản này đã bị xoá — khôi phục ở /Home/HuongDan hoặc chọn số khác.', 1;
    SELECT @ND = NoiDung, @MoTaCu = MoTa, @TieuDe = TieuDe, @ThuTu = ThuTu, @MaCu = Ma FROM dbo.HETHONG_HUONGDAN WHERE Ma = @Ma AND IsDeleted = 0;
    IF @TieuDe IS NULL
        SELECT @ND = N'', @TieuDe = N'Phiên bản ' + @PhienBan, @ThuTu = 900, @MoTaCu = NULL;

    IF CHARINDEX(@NoiDung, ISNULL(@ND, N'')) > 0 SET @DaThem = 0;
    ELSE
    BEGIN
        DECLARE @CR NCHAR(1) = NCHAR(10), @TieuDeMuc NVARCHAR(220) = N'## ' + @Muc;
        -- 10/12/2026: khớp ĐÚNG CẢ DÒNG tiêu đề mục (trước đây so phần đầu tài liệu → «## Chấm công» khớp nhầm «## Chấm công dự án»); nhận cả xuống dòng LF và CRLF
        DECLARE @p INT = CASE WHEN LEFT(@ND + @CR, LEN(@TieuDeMuc) + 1) IN (@TieuDeMuc + @CR, @TieuDeMuc + NCHAR(13)) THEN 1 ELSE 0 END;
        IF @p = 0 SET @p = CHARINDEX(@CR + @TieuDeMuc + @CR, @ND + @CR);
        IF @p = 0 SET @p = CHARINDEX(@CR + @TieuDeMuc + NCHAR(13), @ND);
        IF @p = 0
            SET @ND = RTRIM(@ND) + CASE WHEN LEN(@ND) > 0 THEN @CR + @CR ELSE N'' END + @TieuDeMuc + @CR + @CR + @NoiDung;
        ELSE
        BEGIN
            DECLARE @sau INT = CHARINDEX(@CR + N'## ', @ND, @p + 3);           -- tiêu đề mục kế tiếp
            IF @sau = 0 SET @ND = RTRIM(@ND) + @CR + @NoiDung;
            ELSE
            BEGIN
                DECLARE @dau NVARCHAR(MAX) = RTRIM(LEFT(@ND, @sau - 1));
                WHILE RIGHT(@dau, 1) IN (NCHAR(10), NCHAR(13)) SET @dau = LEFT(@dau, LEN(@dau) - 1);
                SET @ND = @dau + @CR + @NoiDung + @CR + SUBSTRING(@ND, @sau, LEN(@ND));
            END
        END
        DECLARE @GC NVARCHAR(500) = LEFT(N'Đồng bộ src: [' + @Muc + N'] ' + REPLACE(@NoiDung, N'- ', N''), 500);
        DECLARE @MoTaMoi NVARCHAR(1000) = COALESCE(NULLIF(@MoTa, N''), @MoTaCu, N'Các thay đổi trong phiên bản ' + @PhienBan + N'.');
        SET @MoTaMoi = LEFT(@MoTaMoi, 1000);
        EXEC dbo.sp_HETHONG_HuongDan_Save @MaCu = @MaCu, @Ma = @Ma, @TieuDe = @TieuDe, @Nhom = N'Bản cập nhật', @ViTri = N'',
             @TuKhoa = N'có gì mới, phiên bản, cập nhật', @MoTa = @MoTaMoi, @ThuTu = @ThuTu, @NoiDung = @ND,
             @GhiChu = @GC, @ThayDoiLon = 0, @NguoiSua = @Nguoi;
    END
    SELECT @PhienBan AS PhienBan, @Ma AS Ma, @DaThem AS DaThem;
END

GO
