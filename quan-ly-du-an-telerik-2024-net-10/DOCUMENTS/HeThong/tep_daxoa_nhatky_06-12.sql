-- 06/12/2026 — NHẬT KÝ TỆP ĐÃ XOÁ cho các màn đính kèm cũ (xoá HẲN dòng: Công việc, ĐNTT, Tạm ứng, TT tạm ứng, Văn bản, Chứng từ, Tài sản,
-- Chi phí dự án, Ghi nhận chi phí, Nội dung yêu cầu, Thông báo, Chấm công cũ, Báo cáo công tác, Phiếu chi… — mọi bảng EF tên có «DINHKEM»).
-- BE ghi bằng EF SaveChangesInterceptor (TepDaXoaInterceptor — KHÔNG dùng trigger trên bảng EF): mỗi dòng bị xoá → 1 dòng ở đây (JSON đủ cột);
-- tệp vật lý chuyển vào Files/_ThungRac/... thay vì xoá (MODELS.COMMON.TepThungRac). Xem + phục hồi ở Hồ sơ chung › Thùng rác (CEO / người được uỷ quyền).
-- Idempotent. KHỐI GỠ: DROP PROCEDURE dbo.sp_HT_TepDaXoa_PhucHoi; DROP TABLE dbo.HT_TEP_DAXOA;  (BE tự bỏ qua khi chưa có bảng)
IF OBJECT_ID('dbo.HT_TEP_DAXOA') IS NULL
CREATE TABLE dbo.HT_TEP_DAXOA (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HT_TEP_DAXOA PRIMARY KEY CONSTRAINT DF_HT_TEP_DAXOA_Id DEFAULT NEWID(),
    Bang SYSNAME NOT NULL,
    TepId UNIQUEIDENTIFIER NULL,
    TenFile NVARCHAR(1000) NULL,
    DuongDan NVARCHAR(2000) NULL,
    DuLieu NVARCHAR(MAX) NOT NULL,
    NguoiXoa NVARCHAR(256) NULL,
    NgayXoa DATETIME NOT NULL CONSTRAINT DF_HT_TEP_DAXOA_NgayXoa DEFAULT GETDATE(),
    DaPhucHoi BIT NOT NULL CONSTRAINT DF_HT_TEP_DAXOA_DaPhucHoi DEFAULT 0,
    NgayPhucHoi DATETIME NULL,
    NguoiPhucHoi NVARCHAR(256) NULL
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HT_TEP_DAXOA_NgayXoa' AND object_id = OBJECT_ID('dbo.HT_TEP_DAXOA'))
    CREATE INDEX IX_HT_TEP_DAXOA_NgayXoa ON dbo.HT_TEP_DAXOA (DaPhucHoi, NgayXoa DESC) INCLUDE (Bang, TepId, TenFile, DuongDan, NguoiXoa);
GO
-- Phục hồi: chèn lại dòng gốc từ JSON (chỉ các cột còn ở bảng, kiểu theo sys.columns), đánh dấu DaPhucHoi; trả Bang + DuongDan để BE trả tệp vật lý về chỗ cũ.
CREATE OR ALTER PROCEDURE dbo.sp_HT_TepDaXoa_PhucHoi
    @Id UNIQUEIDENTIFIER, @Nguoi NVARCHAR(256) = N'system'
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @bang SYSNAME, @j NVARCHAR(MAX), @tep UNIQUEIDENTIFIER, @url NVARCHAR(2000);
    SELECT @bang = Bang, @j = DuLieu, @tep = TepId, @url = DuongDan FROM dbo.HT_TEP_DAXOA WHERE Id = @Id AND DaPhucHoi = 0;
    IF @bang IS NULL THROW 51901, N'Không tìm thấy tệp đã xoá (hoặc đã phục hồi rồi).', 1;
    IF @bang NOT LIKE N'%DINHKEM%' AND @bang <> N'NGHIEPVU_HOSOMAU_BIEUMAU' THROW 51904, N'Bảng không thuộc nhóm tệp đính kèm.', 1;
    DECLARE @oid INT = OBJECT_ID(N'dbo.' + QUOTENAME(@bang));
    IF @oid IS NULL THROW 51902, N'Bảng gốc của tệp không còn.', 1;
    DECLARE @sqlKiem NVARCHAR(MAX) = N'SELECT @n = COUNT(*) FROM dbo.' + QUOTENAME(@bang) + N' WHERE Id = @t';
    DECLARE @co INT = 0;
    IF @tep IS NOT NULL AND COL_LENGTH(N'dbo.' + QUOTENAME(@bang), 'Id') IS NOT NULL
        EXEC sp_executesql @sqlKiem, N'@t UNIQUEIDENTIFIER, @n INT OUTPUT', @tep, @co OUTPUT;
    IF @co > 0 THROW 51903, N'Tệp này đã có lại ở màn gốc.', 1;

    -- varbinary/binary: JSON (Newtonsoft) lưu base64 → đọc dạng chuỗi rồi giải base64
    DECLARE @cols NVARCHAR(MAX), @with NVARCHAR(MAX), @sel NVARCHAR(MAX);
    SELECT @cols = STRING_AGG(CAST(QUOTENAME(c.name) AS NVARCHAR(MAX)), N','),
           @sel = STRING_AGG(CAST(CASE WHEN t.name IN ('varbinary','binary') THEN N'CAST(N'''' AS XML).value(''xs:base64Binary(sql:column("' + REPLACE(REPLACE(c.name, '''', ''''''), '"', '') + N'"))'', ''varbinary(max)'')' ELSE QUOTENAME(c.name) END AS NVARCHAR(MAX)), N','),
           @with = STRING_AGG(CAST(QUOTENAME(c.name) + N' ' +
                CASE WHEN t.name IN ('varbinary','binary') THEN 'nvarchar(max)'
                     WHEN t.name IN ('nvarchar','nchar') THEN t.name + '(' + CASE WHEN c.max_length = -1 THEN 'max' ELSE CAST(c.max_length / 2 AS VARCHAR(10)) END + ')'
                     WHEN t.name IN ('varchar','char') THEN t.name + '(' + CASE WHEN c.max_length = -1 THEN 'max' ELSE CAST(c.max_length AS VARCHAR(10)) END + ')'
                     WHEN t.name IN ('decimal','numeric') THEN t.name + '(' + CAST(c.precision AS VARCHAR(5)) + ',' + CAST(c.scale AS VARCHAR(5)) + ')'
                     WHEN t.name IN ('datetime2','time','datetimeoffset') THEN t.name + '(' + CAST(c.scale AS VARCHAR(5)) + ')'
                     ELSE t.name END + N' N''$."' + REPLACE(c.name, '''', '''''') + N'"''' AS NVARCHAR(MAX)), N',')
    FROM sys.columns c JOIN sys.types t ON t.user_type_id = c.user_type_id
    WHERE c.object_id = @oid AND c.is_computed = 0 AND c.is_identity = 0 AND t.name NOT IN ('timestamp')
      AND EXISTS (SELECT 1 FROM OPENJSON(@j) k WHERE k.[key] COLLATE DATABASE_DEFAULT = c.name COLLATE DATABASE_DEFAULT);
    IF @cols IS NULL THROW 51905, N'Dữ liệu đã xoá không khớp cột của bảng gốc.', 1;
    DECLARE @sql NVARCHAR(MAX) = N'INSERT INTO dbo.' + QUOTENAME(@bang) + N' (' + @cols + N') SELECT ' + @sel + N' FROM OPENJSON(@j) WITH (' + @with + N');';
    BEGIN TRAN;
        EXEC sp_executesql @sql, N'@j NVARCHAR(MAX)', @j;
        UPDATE dbo.HT_TEP_DAXOA SET DaPhucHoi = 1, NgayPhucHoi = GETDATE(), NguoiPhucHoi = @Nguoi WHERE Id = @Id;
    COMMIT;
    SELECT @bang AS Bang, @url AS DuongDan, @tep AS TepId;
END
GO
-- ĐÃ CHẠY DEV + PROD 06/12/2026 (chủ dự án chọn «Nhật ký xoá chung + phục hồi, chạy DEV + PROD»): md5 OBJECT_DEFINITION sp_HT_TepDaXoa_PhucHoi
-- CEDD0E5D961791AACFBDB0DCA38898DF (DEV = PROD); HT_TEP_DAXOA 11 cột, 0 dòng. Đã thử DEV (rollback): ghi nhật ký như BE + xoá + phục hồi khớp nguyên dòng
-- gốc ở HR_QUYETDINH_NHANSU_DINHKEM (có datetime + varbinary), QUANLYTAMUNG_DINHKEM, DUAN_QUANLYCONGVIEC_TEPDINHKEM; phục hồi lần 2 → 51901.
