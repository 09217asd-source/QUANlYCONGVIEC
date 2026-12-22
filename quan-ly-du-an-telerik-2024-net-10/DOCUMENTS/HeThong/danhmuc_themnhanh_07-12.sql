/* =====================================================================================================================
   «＋ THÊM» DANH MỤC NGAY TRONG Ô CHỌN CỦA MÀN NGHIỆP VỤ (07/12/2026 khuya)
   Chủ dự án: «những gì liên quan đến thao tác bổ sung đến quản lý thì cho gọi trực tiếp trong chức năng đó» → chọn «＋ Thêm ngay trong ô chọn».
   (Sau go_quyen_quantri_danhmuc_hethong_07-12.sql: chỉ admin quản lý danh mục.)
   · dbo.sp_DM_ThemNhanh: chỉ THÊM một giá trị (tên) vào danh mục trong danh sách cho phép; trùng tên (cùng cột cha nếu có) → trả bản có sẵn, không thêm.
     Mã tự sinh «TN…» khi bảng bắt buộc mã. Cột cha (vd ChungLoaiTaiSanId, GiaiDoanId, LoaiTaiChinhId) lấy từ @ThamSo (tham số đọc của ô chọn).
     Quyền kiểm ở BE (MODELS.COMMON.DanhMucThemNhanh: có Thêm/Sửa ở một màn nghiệp vụ dùng danh mục) — SP không tự kiểm quyền.
   · dbo.DM_THEMNHANH_LS: nhật ký ai thêm gì, từ màn nào (admin rà / sửa / gộp ở màn danh mục như cũ).
   Idempotent (CREATE OR ALTER / IF NOT EXISTS). Phục hồi: DROP PROCEDURE dbo.sp_DM_ThemNhanh; (bảng nhật ký để lại không hại).
   Đã chạy: DEV 07/12/2026 ✓ (thử 24 danh mục + trùng tên + thiếu cấp trên + loại không cho phép; dữ liệu thử đã xoá) · PROD 07/12/2026 ✓ (chủ dự án «Chạy PROD»; md5 7D1421BB… khớp DEV; thử chặn 3 ca, không ghi dữ liệu thử)
   ===================================================================================================================== */
IF OBJECT_ID('dbo.DM_THEMNHANH_LS') IS NULL
CREATE TABLE dbo.DM_THEMNHANH_LS (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DM_THEMNHANH_LS PRIMARY KEY DEFAULT NEWID(),
    Loai VARCHAR(60) NOT NULL, Bang SYSNAME NOT NULL, BanGhiId VARCHAR(36) NOT NULL, Ten NVARCHAR(250) NOT NULL,
    DaCo BIT NOT NULL DEFAULT 0, ThamSo NVARCHAR(1000) NULL, Nguon NVARCHAR(300) NULL,
    NguoiTao VARCHAR(256) NOT NULL, NgayTao DATETIME NOT NULL DEFAULT GETDATE());
GO
CREATE OR ALTER PROCEDURE dbo.sp_DM_ThemNhanh
    @Loai VARCHAR(60), @Ten NVARCHAR(250), @Nguoi VARCHAR(256), @ThamSo NVARCHAR(MAX) = NULL, @Nguon NVARCHAR(300) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @m TABLE (Loai VARCHAR(60) PRIMARY KEY, Bang SYSNAME, CotTen SYSNAME, CotMa SYSNAME NULL);
    INSERT @m VALUES
     ('chucdanh','DM_CHUCDANH','TenGoi','Ma'),('nhomchucdanh','DM_NHOMCHUCDANH','TenGoi','Ma'),('chucvu','DM_CHUCVU','TenChucVu','MaChucVu'),
     ('loaihopdonglaodong','DM_LOAIHOPDONGLAODONG','TenGoi','Ma'),('hinhthucdaotao','DM_HINHTHUCDAOTAO','TenGoi','Ma'),
     ('hinhthuckhenthuong','DM_HINHTHUCKHENTHUONG','TenGoi','Ma'),('danhhieukhenthuong','DM_DANHHIEUKHENTHUONG','TenGoi','Ma'),
     ('dantoc','DM_DANTOC','TenGoi',NULL),('tongiao','DM_TONGIAO','TenGoi',NULL),
     ('loaitaisan','DM_LOAITAISAN','TenGoi','Ma'),('chungloaitaisan','DM_CHUNGLOAITAISAN','TenGoi','Ma'),('hangsanxuat','DM_HANGSANXUAT','TenGoi','Ma'),
     ('donvitinh','DM_DONVITINH','TenGoi','Ma'),('loaiduan','DM_LOAIDUAN','TenGoi','Ma'),('giaidoanduan','DM_GIAIDOANDUAN','TenGoi','Ma'),
     ('congviectronggiaidoan','DM_CONGVIECTRONGGIAIDOAN','TenGoi','Ma'),('loaihoso','DM_LOAIHOSO','TenGoi','MaLoaiHoSo'),
     ('loaitaichinh','DM_LOAITAICHINH','TenGoi','Ma'),('lydo','DM_LYDO','TenGoi','Ma'),('phanloaithuchi','DM_PHANLOAITHUCHI','TenGoi',NULL),
     ('nganhang','DM_NGANHANG','TenGoi','Ma'),('loaicongviec','DM_LOAICONGVIEC','TenGoi','Ma'),('loaihopdong','DM_LOAIHOPDONG','TenGoi','Ma'),
     ('loaihanghoa','DM_LOAIHANGHOA','TenGoi','Ma');

    DECLARE @bang SYSNAME, @cotTen SYSNAME, @cotMa SYSNAME;
    SELECT @bang = Bang, @cotTen = CotTen, @cotMa = CotMa FROM @m WHERE Loai = LOWER(LTRIM(RTRIM(@Loai)));
    IF @bang IS NULL OR OBJECT_ID('dbo.' + @bang) IS NULL THROW 51301, N'Danh mục này không cho thêm nhanh.', 1;
    SET @Ten = LTRIM(RTRIM(REPLACE(REPLACE(ISNULL(@Ten, N''), CHAR(13), N' '), CHAR(10), N' ')));
    WHILE CHARINDEX(N'  ', @Ten) > 0 SET @Ten = REPLACE(@Ten, N'  ', N' ');
    IF LEN(@Ten) < 1 THROW 51302, N'Chưa nhập tên.', 1;
    DECLARE @dai INT = (SELECT CASE WHEN c.max_length = -1 THEN 4000 WHEN t.name LIKE 'n%' THEN c.max_length / 2 ELSE c.max_length END
                        FROM sys.columns c JOIN sys.types t ON t.user_type_id = c.user_type_id WHERE c.object_id = OBJECT_ID('dbo.' + @bang) AND c.name = @cotTen);
    IF LEN(@Ten) > ISNULL(@dai, 250) THROW 51303, N'Tên quá dài.', 1;
    IF ISJSON(ISNULL(@ThamSo, '{}')) = 0 SET @ThamSo = NULL;

    -- cột cha: GUID không phải Id, có trong @ThamSo (khớp tên cột, không phân biệt hoa thường) và có giá trị
    DECLARE @cha TABLE (Cot SYSNAME, GiaTri UNIQUEIDENTIFIER, BatBuoc BIT);
    INSERT @cha SELECT c.name, TRY_CONVERT(UNIQUEIDENTIFIER, j.value), CASE WHEN c.is_nullable = 0 AND c.default_object_id = 0 THEN 1 ELSE 0 END
    FROM sys.columns c JOIN sys.types t ON t.user_type_id = c.user_type_id
    LEFT JOIN OPENJSON(ISNULL(@ThamSo, '{}')) j ON LOWER(j.[key]) COLLATE DATABASE_DEFAULT = LOWER(c.name) COLLATE DATABASE_DEFAULT
    WHERE c.object_id = OBJECT_ID('dbo.' + @bang) AND t.name = 'uniqueidentifier' AND c.name <> 'Id'
      AND (TRY_CONVERT(UNIQUEIDENTIFIER, j.value) IS NOT NULL OR (c.is_nullable = 0 AND c.default_object_id = 0));
    IF EXISTS (SELECT 1 FROM @cha WHERE BatBuoc = 1 AND GiaTri IS NULL) THROW 51304, N'Chọn mục cấp trên trước (vd giai đoạn / chủng loại) rồi thêm.', 1;
    DELETE @cha WHERE GiaTri IS NULL;

    DECLARE @coXoa BIT = CASE WHEN COL_LENGTH('dbo.' + @bang, 'IsDeleted') IS NULL THEN 0 ELSE 1 END;
    DECLARE @dk NVARCHAR(MAX) = N'LTRIM(RTRIM(' + QUOTENAME(@cotTen) + N')) = @Ten' + CASE WHEN @coXoa = 1 THEN N' AND ISNULL(IsDeleted, 0) = 0' ELSE N'' END
        + ISNULL((SELECT N' AND ' + QUOTENAME(Cot) + N' = ''' + CAST(GiaTri AS VARCHAR(36)) + N'''' FROM @cha FOR XML PATH(''), TYPE).value('.', 'nvarchar(max)'), N'');
    DECLARE @id UNIQUEIDENTIFIER, @sql NVARCHAR(MAX) = N'SELECT TOP 1 @id = Id FROM dbo.' + QUOTENAME(@bang) + N' WHERE ' + @dk + N' ORDER BY NgayTao';
    EXEC sp_executesql @sql, N'@id UNIQUEIDENTIFIER OUTPUT, @Ten NVARCHAR(250)', @id OUTPUT, @Ten;

    DECLARE @daCo BIT = CASE WHEN @id IS NULL THEN 0 ELSE 1 END;
    IF @id IS NULL
    BEGIN
        SET @id = NEWID();
        DECLARE @ma NVARCHAR(20) = N'TN' + UPPER(RIGHT(REPLACE(CAST(@id AS VARCHAR(36)), '-', ''), 6));
        -- mọi cột: Id, tên, mã, ngày/người tạo-sửa, cờ, cột cha; cột NOT NULL khác không có mặc định → báo lỗi (không đoán số liệu)
        DECLARE @cot TABLE (Cot SYSNAME, Gt NVARCHAR(400));
        INSERT @cot SELECT c.name,
            CASE WHEN c.name = 'Id' THEN N'@id' WHEN c.name = @cotTen THEN N'@Ten' WHEN c.name = @cotMa THEN N'@ma'
                 WHEN c.name IN ('NgayTao', 'NgaySua') THEN N'GETDATE()' WHEN c.name IN ('NguoiTao', 'NguoiSua') THEN N'@Nguoi'
                 WHEN c.name = 'IsActived' THEN N'1' WHEN c.name = 'IsDeleted' THEN N'0'
                 WHEN h.Cot IS NOT NULL THEN N'''' + CAST(h.GiaTri AS VARCHAR(36)) + N''''
                 WHEN t.name = 'bit' AND c.is_nullable = 0 AND c.default_object_id = 0 THEN N'0' END
        FROM sys.columns c JOIN sys.types t ON t.user_type_id = c.user_type_id LEFT JOIN @cha h ON h.Cot COLLATE DATABASE_DEFAULT = c.name COLLATE DATABASE_DEFAULT
        WHERE c.object_id = OBJECT_ID('dbo.' + @bang) AND c.is_identity = 0 AND c.is_computed = 0
          AND (c.name IN ('Id', 'NgayTao', 'NgaySua', 'NguoiTao', 'NguoiSua', 'IsActived', 'IsDeleted') OR c.name = @cotTen OR c.name = @cotMa OR h.Cot IS NOT NULL
               OR (c.is_nullable = 0 AND c.default_object_id = 0));
        IF EXISTS (SELECT 1 FROM @cot WHERE Gt IS NULL) THROW 51305, N'Danh mục cần thêm thông tin khác — nhờ admin thêm ở màn danh mục.', 1;
        SET @sql = N'INSERT dbo.' + QUOTENAME(@bang) + N' (' + STUFF((SELECT N',' + QUOTENAME(Cot) FROM @cot FOR XML PATH(''), TYPE).value('.', 'nvarchar(max)'), 1, 1, N'')
                 + N') VALUES (' + STUFF((SELECT N',' + Gt FROM @cot FOR XML PATH(''), TYPE).value('.', 'nvarchar(max)'), 1, 1, N'') + N')';
        BEGIN TRAN;
            EXEC sp_executesql @sql, N'@id UNIQUEIDENTIFIER, @Ten NVARCHAR(250), @ma NVARCHAR(20), @Nguoi VARCHAR(256)', @id, @Ten, @ma, @Nguoi;
            INSERT dbo.DM_THEMNHANH_LS (Loai, Bang, BanGhiId, Ten, DaCo, ThamSo, Nguon, NguoiTao)
            VALUES (LOWER(@Loai), @bang, CAST(@id AS VARCHAR(36)), @Ten, 0, LEFT(@ThamSo, 1000), LEFT(@Nguon, 300), @Nguoi);
        COMMIT;
    END
    SELECT Id = CAST(@id AS VARCHAR(36)), Ten = @Ten, DaCo = @daCo, Loai = LOWER(@Loai);
END
GO
