/* =====================================================================================
   13/12/2026 — ẢNH ĐẠI DIỆN (AVATAR) DỰ ÁN
   Chủ dự án: «Các dự án ngoài có mã QR code, còn cho phép người dùng cập nhật lại thêm Avatar đại diện».
   - KHÔNG ALTER bảng EF DUAN_QUANLYDUAN: bảng phụ DUAN_ANHDAIDIEN (1 dòng / dự án) + nhật ký DUAN_ANHDAIDIEN_LS (giữ ảnh cũ → phục hồi).
   - Ảnh đã cắt vuông + nén trên trình duyệt (≤ 256px JPEG/WEBP/PNG ~10–20 KB) lưu dạng data URL — không ghi tệp lên máy chủ,
     không phụ thuộc thư mục Files / chế độ «tệp sau đăng nhập», phục hồi chỉ là chép lại chuỗi.
   - Quyền: BE api/quanlyduan/anh-ghi-* = quyền CẬP NHẬT màn Quản lý dự án HOẶC người chủ trì (ngoại lệ ChuTriQuyen, admin chỉnh ở
     «Quyền người chủ trì»). Đọc (anh-ds) chỉ cần đăng nhập; SP nối DUAN_QUANLYDUAN nên RLS đa đơn vị vẫn áp.
   - Idempotent (CREATE IF NOT EXISTS / CREATE OR ALTER).
   Đã chạy: DEV 13/12/2026 (md5 sp 92B5CC7E…, thử lưu / gỡ / phục hồi / chặn ảnh sai rồi dọn) · PROD 13/12/2026 (chủ dự án «Chạy PROD + ghi»; md5 khớp DEV)
   ===================================================================================== */
SET NOCOUNT ON;
GO
IF OBJECT_ID('dbo.DUAN_ANHDAIDIEN', 'U') IS NULL
CREATE TABLE dbo.DUAN_ANHDAIDIEN (
    DuAnId     UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_ANHDAIDIEN PRIMARY KEY,
    Anh        VARCHAR(MAX)     NOT NULL,           -- data:image/...;base64,...
    Phien      INT              NOT NULL CONSTRAINT DF_DUAN_ANHDAIDIEN_Phien DEFAULT (1),   -- tăng mỗi lần đổi → FE nhớ đệm theo phiên
    NguoiSua   NVARCHAR(100)    NULL,
    NgaySua    DATETIME2(0)     NOT NULL CONSTRAINT DF_DUAN_ANHDAIDIEN_NgaySua DEFAULT (SYSDATETIME())
);
GO
IF OBJECT_ID('dbo.DUAN_ANHDAIDIEN_LS', 'U') IS NULL
CREATE TABLE dbo.DUAN_ANHDAIDIEN_LS (
    LanId      UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_ANHDAIDIEN_LS PRIMARY KEY CONSTRAINT DF_DUAN_ANHDAIDIEN_LS_LanId DEFAULT (NEWID()),
    DuAnId     UNIQUEIDENTIFIER NOT NULL,
    Loai       VARCHAR(10)      NOT NULL,           -- DOI · GO · PHUCHOI
    AnhCu      VARCHAR(MAX)     NULL,
    AnhMoi     VARCHAR(MAX)     NULL,
    Nguoi      NVARCHAR(100)    NULL,
    Ngay       DATETIME2(3)     NOT NULL CONSTRAINT DF_DUAN_ANHDAIDIEN_LS_Ngay DEFAULT (SYSDATETIME()),
    GhiChu     NVARCHAR(300)    NULL
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_ANHDAIDIEN_LS_DuAn' AND object_id = OBJECT_ID('dbo.DUAN_ANHDAIDIEN_LS'))
    CREATE INDEX IX_DUAN_ANHDAIDIEN_LS_DuAn ON dbo.DUAN_ANHDAIDIEN_LS (DuAnId, Ngay DESC);
GO
/* sp_DUAN_AnhDaiDien @Lenh, @Nguoi, @Json → một cột JSON
   ds      {Ids:[guid…], Biet:{"<id>":phien,…}} → [{Id, Phien, Anh?}]  (Anh chỉ trả khi phiên khác phiên máy khách đã nhớ)
   ls      {DuAnId}                            → [{LanId, Loai, Anh, Nguoi, HoTen, Ngay, GhiChu}]  (Anh = ảnh của lần đó: ảnh mới, lần gỡ thì ảnh đã gỡ)
   luu     {DuAnId, Anh, GhiChu}               → {Phien}
   go      {DuAnId}                            → {Phien:0}
   phuchoi {DuAnId, LanId}                     → {Phien} */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_AnhDaiDien
    @Lenh  VARCHAR(20),
    @Nguoi NVARCHAR(100),
    @Json  NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @da UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@Json, '$.DuAnId'));
    DECLARE @kq NVARCHAR(MAX);

    IF @Lenh = 'ds'
    BEGIN
        ;WITH I AS (
            SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, [value]) AS Id FROM OPENJSON(@Json, '$.Ids')
        )
        SELECT @kq = (
            SELECT CAST(A.DuAnId AS VARCHAR(36)) AS Id, A.Phien,
                   CASE WHEN ISNULL(TRY_CONVERT(INT, JSON_VALUE(@Json, '$.Biet."' + LOWER(CAST(A.DuAnId AS VARCHAR(36))) + '"')), -1) = A.Phien THEN NULL ELSE A.Anh END AS Anh
            FROM I
            JOIN dbo.DUAN_ANHDAIDIEN A ON A.DuAnId = I.Id
            JOIN dbo.DUAN_QUANLYDUAN D ON D.Id = A.DuAnId AND D.IsDeleted = 0   -- RLS đa đơn vị
            WHERE I.Id IS NOT NULL
            FOR JSON PATH);
        SELECT ISNULL(@kq, '[]') AS Json; RETURN;
    END

    IF @da IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @da AND IsDeleted = 0)
        THROW 51901, N'Không tìm thấy dự án.', 1;

    IF @Lenh = 'ls'
    BEGIN
        SELECT @kq = (
            SELECT TOP (40) CAST(L.LanId AS VARCHAR(36)) AS LanId, L.Loai,
                   CASE WHEN L.Loai = 'GO' THEN L.AnhCu ELSE L.AnhMoi END AS Anh,
                   L.Nguoi, ISNULL(NULLIF(T.HoTen, N''), L.Nguoi) AS HoTen,
                   CONVERT(VARCHAR(19), L.Ngay, 120) AS Ngay, L.GhiChu
            FROM dbo.DUAN_ANHDAIDIEN_LS L
            OUTER APPLY (SELECT TOP (1) LTRIM(ISNULL(HoLot, N'') + N' ' + Ten) AS HoTen FROM dbo.TAIKHOAN WHERE UserName = L.Nguoi AND ISNULL(IsDeleted, 0) = 0) T
            WHERE L.DuAnId = @da
            ORDER BY L.Ngay DESC
            FOR JSON PATH);
        SELECT ISNULL(@kq, '[]') AS Json; RETURN;
    END

    DECLARE @anh VARCHAR(MAX), @loai VARCHAR(10), @ghi NVARCHAR(300) = LEFT(JSON_VALUE(@Json, '$.GhiChu'), 300);
    IF @Lenh = 'luu'
        SELECT @anh = JSON_VALUE(@Json, '$.Anh'), @loai = 'DOI';
    ELSE IF @Lenh = 'phuchoi'
    BEGIN
        SELECT @anh = CASE WHEN Loai = 'GO' THEN AnhCu ELSE AnhMoi END, @loai = 'PHUCHOI',
               @ghi = N'Phục hồi ảnh lần ' + CONVERT(VARCHAR(16), Ngay, 120)
        FROM dbo.DUAN_ANHDAIDIEN_LS
        WHERE LanId = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@Json, '$.LanId')) AND DuAnId = @da;
        IF @anh IS NULL THROW 51902, N'Không tìm thấy ảnh của lần này để phục hồi.', 1;
    END
    ELSE IF @Lenh <> 'go'
        THROW 51900, N'Lệnh không hợp lệ.', 1;

    IF @Lenh IN ('luu', 'phuchoi')
    BEGIN
        -- JSON_VALUE cắt chuỗi > 4000 ký tự → đọc bằng OPENJSON kiểu VARCHAR(MAX)
        IF @Lenh = 'luu' SELECT @anh = Anh FROM OPENJSON(@Json) WITH (Anh VARCHAR(MAX) '$.Anh');
        IF @anh IS NULL OR NOT (@anh LIKE 'data:image/jpeg;base64,%' OR @anh LIKE 'data:image/png;base64,%' OR @anh LIKE 'data:image/webp;base64,%') OR LEN(@anh) > 400000
            THROW 51903, N'Ảnh không hợp lệ (chỉ JPEG / PNG / WEBP, tối đa ~300 KB sau nén).', 1;
        IF (SELECT COUNT(*) FROM dbo.DUAN_ANHDAIDIEN_LS WHERE Nguoi = @Nguoi AND Ngay >= CAST(SYSDATETIME() AS DATE)) >= 60
            THROW 51904, N'Bạn đã đổi ảnh quá nhiều lần hôm nay — thử lại ngày mai.', 1;
    END

    DECLARE @cu VARCHAR(MAX), @phien INT;
    SELECT @cu = Anh, @phien = Phien FROM dbo.DUAN_ANHDAIDIEN WHERE DuAnId = @da;

    BEGIN TRAN;
    IF @Lenh = 'go'
    BEGIN
        IF @cu IS NULL BEGIN ROLLBACK; SELECT N'{"Phien":0}' AS Json; RETURN; END
        INSERT dbo.DUAN_ANHDAIDIEN_LS (DuAnId, Loai, AnhCu, AnhMoi, Nguoi, GhiChu) VALUES (@da, 'GO', @cu, NULL, @Nguoi, @ghi);
        DELETE dbo.DUAN_ANHDAIDIEN WHERE DuAnId = @da;
        COMMIT; SELECT N'{"Phien":0}' AS Json; RETURN;
    END

    INSERT dbo.DUAN_ANHDAIDIEN_LS (DuAnId, Loai, AnhCu, AnhMoi, Nguoi, GhiChu) VALUES (@da, @loai, @cu, @anh, @Nguoi, @ghi);
    IF @cu IS NULL
        INSERT dbo.DUAN_ANHDAIDIEN (DuAnId, Anh, Phien, NguoiSua, NgaySua)
        VALUES (@da, @anh, ISNULL((SELECT COUNT(*) FROM dbo.DUAN_ANHDAIDIEN_LS WHERE DuAnId = @da), 1), @Nguoi, SYSDATETIME());   -- phiên không lặp lại sau khi gỡ rồi gắn lại
    ELSE
        UPDATE dbo.DUAN_ANHDAIDIEN SET Anh = @anh, Phien = Phien + 1, NguoiSua = @Nguoi, NgaySua = SYSDATETIME() WHERE DuAnId = @da;
    COMMIT;
    SELECT (SELECT Phien FROM dbo.DUAN_ANHDAIDIEN WHERE DuAnId = @da FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
/* Phục hồi toàn bộ (gỡ chức năng):
   DROP PROCEDURE dbo.sp_DUAN_AnhDaiDien; DROP TABLE dbo.DUAN_ANHDAIDIEN_LS; DROP TABLE dbo.DUAN_ANHDAIDIEN;   */
