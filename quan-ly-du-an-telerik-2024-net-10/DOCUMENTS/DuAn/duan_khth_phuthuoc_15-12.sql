/* duan_khth_phuthuoc_15-12.sql — Cập nhật dự án › 03. Kế hoạch thực hiện: PHỤ THUỘC GIỮA CÔNG VIỆC + ĐƯỜNG GĂNG (như Primavera / MS Project).
   Chủ dự án 15/12 «làm tiếp tab Kế hoạch».
   - Bảng phụ DUAN_KHTH_PHUTHUOC (DuAnId, DongId = công việc sau, TruocId = công việc trước, TreNgay) — quan hệ kết thúc → bắt đầu (FS).
     Id dòng = Id dòng kế hoạch thực hiện (khth-doc); dòng đã xoá khỏi kế hoạch thì FE bỏ qua quan hệ đó.
   - DUAN_KHTH_PHUTHUOC_LS: mỗi lần lưu giữ bản trước (JSON) để phục hồi.
   - sp_DUAN_KHTH_PhienBan thêm lệnh PHUTHUOC (thay toàn bộ) + DS trả thêm PhuThuoc. THAY bản trong duan_khth_phienban_dutoan_15-12.sql
     (giữ nguyên mọi lệnh cũ, chỉ thêm). Không sửa bảng / thủ tục kế hoạch thực hiện có sẵn.
   Idempotent. Đã chạy: DEV ✓ 15/12 (md5 sp CF8C2789…, thử 5 ca SQL + giao diện, đã dọn) · PROD ✓ 15/12 (chủ dự án «Chạy PROD», md5 khớp DEV).
   Phục hồi bộ phụ thuộc cũ: lấy NoiDungTruoc mới nhất trong DUAN_KHTH_PHUTHUOC_LS của dự án → gọi lại lệnh PHUTHUOC với {"PhuThuoc": <NoiDungTruoc>}.
*/
IF OBJECT_ID('dbo.DUAN_KHTH_PHUTHUOC', 'U') IS NULL
CREATE TABLE dbo.DUAN_KHTH_PHUTHUOC (
    DuAnId   UNIQUEIDENTIFIER NOT NULL,
    DongId   UNIQUEIDENTIFIER NOT NULL,
    TruocId  UNIQUEIDENTIFIER NOT NULL,
    TreNgay  INT NOT NULL CONSTRAINT DF_DUAN_KHTH_PHUTHUOC_Tre DEFAULT 0,
    NguoiTao NVARCHAR(100) NULL,
    NgayTao  DATETIME NOT NULL CONSTRAINT DF_DUAN_KHTH_PHUTHUOC_Ngay DEFAULT GETDATE(),
    CONSTRAINT PK_DUAN_KHTH_PHUTHUOC PRIMARY KEY (DuAnId, DongId, TruocId),
    CONSTRAINT CK_DUAN_KHTH_PHUTHUOC_Khac CHECK (DongId <> TruocId)
);
GO
IF OBJECT_ID('dbo.DUAN_KHTH_PHUTHUOC_LS', 'U') IS NULL
CREATE TABLE dbo.DUAN_KHTH_PHUTHUOC_LS (
    Id           UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_DUAN_KHTH_PHUTHUOC_LS_Id DEFAULT NEWID() PRIMARY KEY,
    DuAnId       UNIQUEIDENTIFIER NOT NULL,
    NoiDungTruoc NVARCHAR(MAX) NULL,
    Nguoi        NVARCHAR(100) NULL,
    Ngay         DATETIME NOT NULL CONSTRAINT DF_DUAN_KHTH_PHUTHUOC_LS_Ngay DEFAULT GETDATE()
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_KHTH_PHUTHUOC_LS_DuAn')
    CREATE INDEX IX_DUAN_KHTH_PHUTHUOC_LS_DuAn ON dbo.DUAN_KHTH_PHUTHUOC_LS (DuAnId, Ngay DESC);
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHTH_PhienBan
    @iLenh      VARCHAR(20),                -- DS · CHUP · XOA · THAMSO · PHUTHUOC
    @iDuAnId    UNIQUEIDENTIFIER,
    @iId        UNIQUEIDENTIFIER = NULL,
    @iDanhSach  NVARCHAR(MAX)    = NULL,
    @iNguoi     NVARCHAR(100)    = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF @iDuAnId IS NULL THROW 51990, N'Lưu Thông tin chung của dự án trước.', 1;

    IF @iLenh = 'CHUP'
    BEGIN
        IF ISJSON(@iDanhSach) <> 1 THROW 51991, N'Nội dung phiên bản không hợp lệ.', 1;
        DECLARE @loai VARCHAR(10) = UPPER(JSON_VALUE(@iDanhSach, '$.Loai')),
                @dong NVARCHAR(MAX) = JSON_QUERY(@iDanhSach, '$.Dong');
        IF @loai NOT IN ('DUTOAN', 'GOC', 'DIEUCHINH') THROW 51992, N'Loại phiên bản không hợp lệ.', 1;
        IF @dong IS NULL OR NOT EXISTS (SELECT 1 FROM OPENJSON(@dong)) THROW 51993, N'Kế hoạch chưa có dòng nào để chốt.', 1;
        DECLARE @coHd BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_HOPDONG_HANGMUC h WHERE h.DuAnId = @iDuAnId AND ISNULL(h.IsDeleted, 0) = 0
                                                AND ISNULL(h.LaConLai, 0) = 0 AND ISNULL(h.SoLuong, 0) * ISNULL(h.DonGia, 0) <> 0) THEN 1 ELSE 0 END;
        DECLARE @coGoc BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_PHIENBAN WHERE DuAnId = @iDuAnId AND Loai = 'GOC' AND IsDelete = 0) THEN 1 ELSE 0 END;
        IF @loai = 'GOC' AND @coGoc = 1 THROW 51994, N'Dự án đã có kế hoạch gốc — thay đổi sau đó chốt thành «bản điều chỉnh» (có lý do).', 1;
        IF @loai = 'GOC' AND @coHd = 0 THROW 51995, N'Chưa có Bảng giá hợp đồng — trước khi ký chỉ chốt được «dự toán».', 1;
        IF @loai = 'DIEUCHINH' AND @coGoc = 0 THROW 51996, N'Chưa có kế hoạch gốc — chốt kế hoạch gốc trước.', 1;
        IF @loai = 'DIEUCHINH' AND LEN(LTRIM(ISNULL(JSON_VALUE(@iDanhSach, '$.GhiChu'), ''))) = 0 THROW 51997, N'Bản điều chỉnh cần ghi lý do.', 1;
        DECLARE @stt INT = 1 + ISNULL((SELECT MAX(SoThuTu) FROM dbo.DUAN_KHTH_PHIENBAN WHERE DuAnId = @iDuAnId AND Loai = @loai), 0);
        DECLARE @moi UNIQUEIDENTIFIER = NEWID();
        INSERT dbo.DUAN_KHTH_PHIENBAN (Id, DuAnId, Loai, SoThuTu, Ten, GhiChu, NoiDung, TongChiPhi, TongGiaTri, BienLN, NguoiTao)
        VALUES (@moi, @iDuAnId, @loai, @stt,
                COALESCE(NULLIF(LTRIM(JSON_VALUE(@iDanhSach, '$.Ten')), N''),
                         CASE @loai WHEN 'DUTOAN' THEN N'Dự toán ' + CAST(@stt AS NVARCHAR(10)) WHEN 'GOC' THEN N'Kế hoạch gốc' ELSE N'Điều chỉnh ' + CAST(@stt AS NVARCHAR(10)) END),
                LEFT(JSON_VALUE(@iDanhSach, '$.GhiChu'), 1000),
                (SELECT JSON_QUERY(@dong) AS Dong FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                TRY_CAST(JSON_VALUE(@iDanhSach, '$.TongChiPhi') AS DECIMAL(18, 2)),
                TRY_CAST(JSON_VALUE(@iDanhSach, '$.TongGiaTri') AS DECIMAL(18, 2)),
                TRY_CAST(JSON_VALUE(@iDanhSach, '$.BienLN') AS DECIMAL(9, 4)),
                @iNguoi);
        SET @iLenh = 'DS';
    END
    ELSE IF @iLenh = 'XOA'
    BEGIN
        DECLARE @lyDo NVARCHAR(500) = LTRIM(ISNULL(JSON_VALUE(@iDanhSach, '$.LyDo'), N''));
        IF LEN(@lyDo) = 0 THROW 51998, N'Huỷ phiên bản cần ghi lý do.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_PHIENBAN WHERE Id = @iId AND DuAnId = @iDuAnId AND IsDelete = 0) THROW 51999, N'Không tìm thấy phiên bản.', 1;
        IF EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_PHIENBAN WHERE Id = @iId AND Loai = 'GOC')
           AND EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_PHIENBAN WHERE DuAnId = @iDuAnId AND Loai = 'DIEUCHINH' AND IsDelete = 0)
            THROW 51989, N'Đã có bản điều chỉnh dựa trên kế hoạch gốc — huỷ các bản điều chỉnh trước.', 1;
        UPDATE dbo.DUAN_KHTH_PHIENBAN SET IsDelete = 1, NguoiXoa = @iNguoi, NgayXoa = GETDATE(), LyDoXoa = @lyDo WHERE Id = @iId;
        SET @iLenh = 'DS';
    END
    ELSE IF @iLenh = 'THAMSO'
    BEGIN
        DECLARE @bien DECIMAL(9, 4) = TRY_CAST(JSON_VALUE(@iDanhSach, '$.BienLN') AS DECIMAL(9, 4));
        IF @bien IS NULL OR @bien < 0 OR @bien >= 100 THROW 51988, N'% lợi nhuận mong muốn phải từ 0 đến dưới 100.', 1;
        MERGE dbo.DUAN_KHTH_THAMSO AS t USING (SELECT @iDuAnId AS DuAnId) AS s ON t.DuAnId = s.DuAnId
        WHEN MATCHED THEN UPDATE SET BienLN = @bien, NguoiSua = @iNguoi, NgaySua = GETDATE()
        WHEN NOT MATCHED THEN INSERT (DuAnId, BienLN, NguoiSua) VALUES (@iDuAnId, @bien, @iNguoi);
        SET @iLenh = 'DS';
    END

    ELSE IF @iLenh = 'PHUTHUOC'
    BEGIN
        -- 15/12: thay toàn bộ quan hệ phụ thuộc (kết thúc → bắt đầu, trễ n ngày) của dự án; bản cũ lưu vào nhật ký để phục hồi
        IF ISJSON(@iDanhSach) <> 1 THROW 51987, N'Danh sách phụ thuộc không hợp lệ.', 1;
        DECLARE @pt TABLE (DongId UNIQUEIDENTIFIER NOT NULL, TruocId UNIQUEIDENTIFIER NOT NULL, TreNgay INT NOT NULL, PRIMARY KEY (DongId, TruocId));
        INSERT @pt (DongId, TruocId, TreNgay)
        SELECT DISTINCT TRY_CAST(DongId AS UNIQUEIDENTIFIER), TRY_CAST(TruocId AS UNIQUEIDENTIFIER), ISNULL(TRY_CAST(TreNgay AS INT), 0)
        FROM OPENJSON(@iDanhSach, '$.PhuThuoc') WITH (DongId NVARCHAR(50), TruocId NVARCHAR(50), TreNgay NVARCHAR(20))
        WHERE TRY_CAST(DongId AS UNIQUEIDENTIFIER) IS NOT NULL AND TRY_CAST(TruocId AS UNIQUEIDENTIFIER) IS NOT NULL;
        IF EXISTS (SELECT 1 FROM @pt WHERE DongId = TruocId) THROW 51986, N'Công việc không thể phụ thuộc chính nó.', 1;
        IF EXISTS (SELECT 1 FROM @pt WHERE TreNgay < -365 OR TreNgay > 365) THROW 51985, N'Số ngày trễ phải từ −365 đến 365.', 1;
        IF (SELECT COUNT(*) FROM @pt) > 3000 THROW 51984, N'Quá nhiều quan hệ phụ thuộc (tối đa 3.000).', 1;
        DECLARE @cu NVARCHAR(MAX) = (SELECT DongId, TruocId, TreNgay FROM dbo.DUAN_KHTH_PHUTHUOC WHERE DuAnId = @iDuAnId FOR JSON PATH);
        BEGIN TRAN;
            IF @cu IS NOT NULL INSERT dbo.DUAN_KHTH_PHUTHUOC_LS (DuAnId, NoiDungTruoc, Nguoi) VALUES (@iDuAnId, @cu, @iNguoi);
            DELETE dbo.DUAN_KHTH_PHUTHUOC WHERE DuAnId = @iDuAnId;
            INSERT dbo.DUAN_KHTH_PHUTHUOC (DuAnId, DongId, TruocId, TreNgay, NguoiTao) SELECT @iDuAnId, DongId, TruocId, TreNgay, @iNguoi FROM @pt;
        COMMIT;
        SET @iLenh = 'DS';
    END

    IF @iLenh = 'DS'
    BEGIN
        DECLARE @macDinh DECIMAL(9, 4) = ISNULL((SELECT TOP 1 TRY_CAST(GiaTri AS DECIMAL(9, 4)) FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'DUAN_DUTOAN_BIENLN'), 20);
        SELECT
            CoHopDong = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_HOPDONG_HANGMUC h WHERE h.DuAnId = @iDuAnId AND ISNULL(h.IsDeleted, 0) = 0
                                                 AND ISNULL(h.LaConLai, 0) = 0 AND ISNULL(h.SoLuong, 0) * ISNULL(h.DonGia, 0) <> 0) THEN 1 ELSE 0 END AS BIT),
            BienLN = ISNULL((SELECT BienLN FROM dbo.DUAN_KHTH_THAMSO WHERE DuAnId = @iDuAnId), @macDinh),
            BienMacDinh = @macDinh,
            PhienBan = JSON_QUERY(ISNULL((
                SELECT p.Id, p.Loai, p.SoThuTu, p.Ten, p.GhiChu, p.TongChiPhi, p.TongGiaTri, p.BienLN, p.NguoiTao,
                       NgayTao = CONVERT(VARCHAR(19), p.NgayTao, 126), Dong = JSON_QUERY(p.NoiDung, '$.Dong')
                FROM dbo.DUAN_KHTH_PHIENBAN p
                WHERE p.DuAnId = @iDuAnId AND p.IsDelete = 0
                ORDER BY p.NgayTao
                FOR JSON PATH), '[]')),
            PhuThuoc = JSON_QUERY(ISNULL((
                SELECT DongId, TruocId, TreNgay FROM dbo.DUAN_KHTH_PHUTHUOC WHERE DuAnId = @iDuAnId FOR JSON PATH), '[]'))
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER;
    END
END
GO
