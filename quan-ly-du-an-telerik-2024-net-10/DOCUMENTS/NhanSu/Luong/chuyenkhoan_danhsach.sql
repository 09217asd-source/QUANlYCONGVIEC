/* =====================================================================
   DANH SÁCH CHUYỂN KHOẢN LƯƠNG / KHOẢN KHÁC THEO MẪU NGÂN HÀNG (01/12/2026)
   Mẫu "DANH SÁCH GIAO DỊCH (LIST OF TRANSACTIONS)" (file ck lương / ck phụ cấp / ck lễ của công ty):
   STT · Số tài khoản · Tên đơn vị thụ hưởng · Ngân hàng thụ hưởng/Chi nhánh · Số tiền · Chi tiết thanh toán.
   Lập danh sách (đọc) + LƯU LÔ (HR_CHUYENKHOAN_LO/_DONG). Tài khoản ngân hàng lấy từ hồ sơ nhân sự (THONGTINNHANSU.SoTaiKhoan / ChuTaiKhoan / NganHang / ChiNhanh).
   Loai:
     LUONG = thực lĩnh bảng lương kỳ (HR_BANGLUONG_THANG.ThucLinh) + tiền khoán CTV (HR_LUONGKHOAN_THANG.TongThucLanh), gộp theo người,
             TRỪ các lô KHAC cùng kỳ có đánh dấu "trừ vào lương" (công ty chuyển riêng phần ứng trước chi phí dự án — file ck phụ cấp).
     KHAC  = mọi nhân sự đang làm có tài khoản, số tiền 0 (phụ cấp / ứng trước chi phí dự án / hỗ trợ lễ… nhập tay ở màn hình).
   Chạy lại nhiều lần được. DEV trước, PROD sau — giống hệt.
   ===================================================================== */
SET NOCOUNT ON;
GO
/* Lô chuyển khoản đã lập (lưu để: lô lương tự TRỪ các khoản khác đã chuyển trong kỳ, xuất lại file, đối chiếu "Chi lương") */
IF OBJECT_ID('dbo.HR_CHUYENKHOAN_LO') IS NULL
CREATE TABLE dbo.HR_CHUYENKHOAN_LO (
    Id          uniqueidentifier NOT NULL CONSTRAINT PK_HR_CK_LO PRIMARY KEY CONSTRAINT DF_HR_CK_LO_Id DEFAULT NEWID(),
    Nam         int              NOT NULL,
    Thang       int              NOT NULL CONSTRAINT CK_HR_CK_LO_Thang CHECK (Thang BETWEEN 1 AND 12),
    Loai        varchar(10)      NOT NULL CONSTRAINT CK_HR_CK_LO_Loai CHECK (Loai IN ('LUONG', 'KHAC')),
    TenLo       nvarchar(200)    NOT NULL,
    NoiDung     nvarchar(200)    NOT NULL,          -- "Chi tiết thanh toán" mặc định của các dòng
    TruVaoLuong bit              NOT NULL CONSTRAINT DF_HR_CK_LO_Tru DEFAULT 0,   -- KHAC: số đã chuyển được trừ khỏi lô lương cùng kỳ
    TongTien    decimal(18,2)    NOT NULL CONSTRAINT DF_HR_CK_LO_Tong DEFAULT 0,
    SoDong      int              NOT NULL CONSTRAINT DF_HR_CK_LO_SoDong DEFAULT 0,
    NgayTao     datetime         NOT NULL CONSTRAINT DF_HR_CK_LO_NgayTao DEFAULT GETDATE(),
    NguoiTao    nvarchar(100)    NULL,
    NgaySua     datetime         NULL,
    NguoiSua    nvarchar(100)    NULL,
    IsDeleted   bit              NOT NULL CONSTRAINT DF_HR_CK_LO_Del DEFAULT 0
);
IF OBJECT_ID('dbo.HR_CHUYENKHOAN_DONG') IS NULL
CREATE TABLE dbo.HR_CHUYENKHOAN_DONG (
    Id          uniqueidentifier NOT NULL CONSTRAINT PK_HR_CK_DONG PRIMARY KEY CONSTRAINT DF_HR_CK_DONG_Id DEFAULT NEWID(),
    LoId        uniqueidentifier NOT NULL CONSTRAINT FK_HR_CK_DONG_Lo REFERENCES dbo.HR_CHUYENKHOAN_LO(Id),
    STT         int              NOT NULL,
    NhanSuId    uniqueidentifier NULL CONSTRAINT FK_HR_CK_DONG_NhanSu REFERENCES dbo.THONGTINNHANSU(Id),
    SoTaiKhoan  varchar(40)      NOT NULL,
    TenThuHuong nvarchar(200)    NOT NULL,
    NganHang    nvarchar(200)    NOT NULL,
    SoTien      decimal(18,2)    NOT NULL CONSTRAINT CK_HR_CK_DONG_Tien CHECK (SoTien > 0),
    NoiDung     nvarchar(200)    NOT NULL
);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_CK_DONG_Lo' AND object_id = OBJECT_ID('dbo.HR_CHUYENKHOAN_DONG'))
    CREATE INDEX IX_HR_CK_DONG_Lo ON dbo.HR_CHUYENKHOAN_DONG (LoId);
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_CHUYENKHOAN_DanhSach @ThamSo nvarchar(max), @Nguoi nvarchar(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nam int = JSON_VALUE(@ThamSo, '$.Nam'), @Thang int = JSON_VALUE(@ThamSo, '$.Thang'),
            @Loai varchar(10) = UPPER(ISNULL(NULLIF(JSON_VALUE(@ThamSo, '$.Loai'), ''), 'LUONG'));
    IF @Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12 THROW 50101, N'Chọn kỳ (tháng/năm).', 1;
    IF @Loai NOT IN ('LUONG', 'KHAC') THROW 50102, N'Loại danh sách không hợp lệ.', 1;

    CREATE TABLE #T (NhanSuId uniqueidentifier, SoTien decimal(18,2), Nguon nvarchar(260), DaDuyet bit);
    IF @Loai = 'LUONG'
    BEGIN
        INSERT INTO #T SELECT b.NhanSuId, ISNULL(b.ThucLinh, 0), N'Bảng lương', CAST(CASE WHEN ISNULL(b.TrangThaiDuyet, 0) >= 2 THEN 1 ELSE 0 END AS bit)
        FROM dbo.HR_BANGLUONG_THANG b WHERE b.Nam = @Nam AND b.Thang = @Thang AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.ThucLinh, 0) > 0;
        INSERT INTO #T SELECT k.NhanSuId, ISNULL(k.TongThucLanh, 0), N'Lương khoán CTV', CAST(ISNULL(k.IsKhoaDuLieu, 0) AS bit)
        FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.Nam = @Nam AND k.Thang = @Thang AND ISNULL(k.IsDeleted, 0) = 0 AND ISNULL(k.TongThucLanh, 0) > 0;
        -- Khoản khác đã chuyển riêng trong kỳ (ứng trước chi phí dự án…) được trừ khỏi số chuyển lương
        INSERT INTO #T SELECT d.NhanSuId, -d.SoTien, N'Trừ: ' + l.TenLo, 1
        FROM dbo.HR_CHUYENKHOAN_DONG d JOIN dbo.HR_CHUYENKHOAN_LO l ON l.Id = d.LoId
        WHERE l.Nam = @Nam AND l.Thang = @Thang AND l.Loai = 'KHAC' AND l.TruVaoLuong = 1 AND l.IsDeleted = 0 AND d.NhanSuId IS NOT NULL
          AND EXISTS (SELECT 1 FROM #T t WHERE t.NhanSuId = d.NhanSuId);
    END
    ELSE
        INSERT INTO #T SELECT n.Id, 0, N'Nhập tay', 0
        FROM dbo.THONGTINNHANSU n WHERE ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(n.IsActived, 1) = 1 AND NULLIF(LTRIM(RTRIM(n.SoTaiKhoan)), '') IS NOT NULL;

    SELECT (SELECT Nam = @Nam, Thang = @Thang, Loai = @Loai,
        Dong = JSON_QUERY(ISNULL((
            SELECT n.Id AS NhanSuId, n.MaNhanSu, n.HoTen,
                   SoTaiKhoan = NULLIF(LTRIM(RTRIM(n.SoTaiKhoan)), ''), ChuTaiKhoan = COALESCE(NULLIF(LTRIM(RTRIM(n.ChuTaiKhoan)), ''), n.HoTen),
                   NganHang = NULLIF(LTRIM(RTRIM(n.NganHang)), ''), ChiNhanh = NULLIF(LTRIM(RTRIM(n.ChiNhanh)), ''),
                   SoTien = SUM(t.SoTien), Nguon = STRING_AGG(t.Nguon, N' · '), DaDuyet = CAST(MIN(CAST(t.DaDuyet AS int)) AS bit),
                   DaTru = SUM(CASE WHEN t.SoTien < 0 THEN -t.SoTien ELSE 0 END)
            FROM #T t JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
            GROUP BY n.Id, n.MaNhanSu, n.HoTen, n.SoTaiKhoan, n.ChuTaiKhoan, n.NganHang, n.ChiNhanh
            ORDER BY n.HoTen FOR JSON PATH, INCLUDE_NULL_VALUES), '[]'))
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

/* Lưu một lô (mới hoặc sửa): {Id?, Nam, Thang, Loai, TenLo, NoiDung, TruVaoLuong, GhiHoSo, Dong:[{NhanSuId, SoTaiKhoan, TenThuHuong, NganHang, SoTien, NoiDung}]}
   GhiHoSo = true: số tài khoản / ngân hàng sửa trên dòng được ghi về hồ sơ nhân sự (THONGTINNHANSU) — chỉ khi khác. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_CHUYENKHOAN_Luu @ThamSo nvarchar(max), @Nguoi nvarchar(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @Id uniqueidentifier = TRY_CONVERT(uniqueidentifier, JSON_VALUE(@ThamSo, '$.Id')),
            @Nam int = JSON_VALUE(@ThamSo, '$.Nam'), @Thang int = JSON_VALUE(@ThamSo, '$.Thang'),
            @Loai varchar(10) = UPPER(JSON_VALUE(@ThamSo, '$.Loai')), @Ten nvarchar(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.TenLo'))), ''),
            @ND nvarchar(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.NoiDung'))), ''),
            @Tru bit = ISNULL(TRY_CONVERT(bit, JSON_VALUE(@ThamSo, '$.TruVaoLuong')), 0), @GhiHoSo bit = ISNULL(TRY_CONVERT(bit, JSON_VALUE(@ThamSo, '$.GhiHoSo')), 0);
    IF @Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12 THROW 50110, N'Chọn kỳ (tháng/năm).', 1;
    IF @Loai NOT IN ('LUONG', 'KHAC') THROW 50111, N'Loại lô không hợp lệ.', 1;
    IF @Ten IS NULL THROW 50112, N'Nhập tên lô (vd: Ứng trước chi phí dự án tháng 01/2026).', 1;
    IF @ND IS NULL THROW 50113, N'Nhập nội dung chuyển khoản.', 1;
    DECLARE @D TABLE (STT int IDENTITY(1,1), NhanSuId uniqueidentifier, SoTaiKhoan varchar(40), TenThuHuong nvarchar(200), NganHang nvarchar(200), SoTien decimal(18,2), NoiDung nvarchar(200));
    INSERT INTO @D (NhanSuId, SoTaiKhoan, TenThuHuong, NganHang, SoTien, NoiDung)
    SELECT TRY_CONVERT(uniqueidentifier, j.NhanSuId), LTRIM(RTRIM(j.SoTaiKhoan)), LTRIM(RTRIM(j.TenThuHuong)), LTRIM(RTRIM(j.NganHang)), ROUND(j.SoTien, 0), COALESCE(NULLIF(LTRIM(RTRIM(j.NoiDung)), ''), @ND)
    FROM OPENJSON(@ThamSo, '$.Dong') WITH (NhanSuId nvarchar(40), SoTaiKhoan nvarchar(60), TenThuHuong nvarchar(200), NganHang nvarchar(200), SoTien decimal(18,2), NoiDung nvarchar(200)) j
    WHERE ISNULL(j.SoTien, 0) > 0;
    IF NOT EXISTS (SELECT 1 FROM @D) THROW 50114, N'Lô chưa có dòng nào có số tiền.', 1;
    IF EXISTS (SELECT 1 FROM @D WHERE NULLIF(SoTaiKhoan, '') IS NULL OR NULLIF(NganHang, '') IS NULL OR NULLIF(TenThuHuong, '') IS NULL)
        THROW 50115, N'Có dòng thiếu số tài khoản, ngân hàng hoặc tên thụ hưởng.', 1;
    BEGIN TRAN;
    IF @Id IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.HR_CHUYENKHOAN_LO WHERE Id = @Id AND IsDeleted = 0)
    BEGIN
        SET @Id = NEWID();
        INSERT INTO dbo.HR_CHUYENKHOAN_LO (Id, Nam, Thang, Loai, TenLo, NoiDung, TruVaoLuong, NguoiTao) VALUES (@Id, @Nam, @Thang, @Loai, @Ten, @ND, CASE WHEN @Loai = 'KHAC' THEN @Tru ELSE 0 END, @Nguoi);
    END
    ELSE
    BEGIN
        UPDATE dbo.HR_CHUYENKHOAN_LO SET Nam = @Nam, Thang = @Thang, Loai = @Loai, TenLo = @Ten, NoiDung = @ND, TruVaoLuong = CASE WHEN @Loai = 'KHAC' THEN @Tru ELSE 0 END, NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @Id;
        DELETE FROM dbo.HR_CHUYENKHOAN_DONG WHERE LoId = @Id;
    END
    INSERT INTO dbo.HR_CHUYENKHOAN_DONG (LoId, STT, NhanSuId, SoTaiKhoan, TenThuHuong, NganHang, SoTien, NoiDung)
    SELECT @Id, STT, NhanSuId, SoTaiKhoan, TenThuHuong, NganHang, SoTien, NoiDung FROM @D;
    UPDATE dbo.HR_CHUYENKHOAN_LO SET TongTien = (SELECT SUM(SoTien) FROM @D), SoDong = (SELECT COUNT(*) FROM @D) WHERE Id = @Id;
    DECLARE @GhiHS int = 0;
    IF @GhiHoSo = 1
    BEGIN
        UPDATE n SET SoTaiKhoan = d.SoTaiKhoan, NganHang = d.NganHang
        FROM dbo.THONGTINNHANSU n JOIN @D d ON d.NhanSuId = n.Id
        WHERE ISNULL(LTRIM(RTRIM(n.SoTaiKhoan)), '') <> d.SoTaiKhoan OR ISNULL(LTRIM(RTRIM(n.NganHang)), '') = '';
        SET @GhiHS = @@ROWCOUNT;
    END
    COMMIT;
    SELECT (SELECT Id = @Id, TongTien = (SELECT SUM(SoTien) FROM @D), SoDong = (SELECT COUNT(*) FROM @D), GhiHoSo = @GhiHS FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

/* Các lô của một kỳ (hoặc một lô kèm dòng khi có Id) */
CREATE OR ALTER PROCEDURE dbo.sp_HR_CHUYENKHOAN_Lo @ThamSo nvarchar(max), @Nguoi nvarchar(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Id uniqueidentifier = TRY_CONVERT(uniqueidentifier, JSON_VALUE(@ThamSo, '$.Id')), @Nam int = JSON_VALUE(@ThamSo, '$.Nam'), @Thang int = JSON_VALUE(@ThamSo, '$.Thang');
    IF @Id IS NOT NULL
        SELECT (SELECT l.Id, l.Nam, l.Thang, l.Loai, l.TenLo, l.NoiDung, l.TruVaoLuong, l.TongTien, l.SoDong,
                       Dong = JSON_QUERY(ISNULL((SELECT d.STT, d.NhanSuId, d.SoTaiKhoan, d.TenThuHuong, d.NganHang, d.SoTien, d.NoiDung FROM dbo.HR_CHUYENKHOAN_DONG d WHERE d.LoId = l.Id ORDER BY d.STT FOR JSON PATH, INCLUDE_NULL_VALUES), '[]'))
                FROM dbo.HR_CHUYENKHOAN_LO l WHERE l.Id = @Id AND l.IsDeleted = 0 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
    ELSE
        SELECT (SELECT JSON_QUERY(ISNULL((SELECT l.Id, l.Loai, l.TenLo, l.NoiDung, l.TruVaoLuong, l.TongTien, l.SoDong, l.NgayTao, l.NguoiTao
                FROM dbo.HR_CHUYENKHOAN_LO l WHERE l.Nam = @Nam AND l.Thang = @Thang AND l.IsDeleted = 0 ORDER BY l.NgayTao FOR JSON PATH), '[]')) AS Lo
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_CHUYENKHOAN_Xoa @ThamSo nvarchar(max), @Nguoi nvarchar(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Id uniqueidentifier = TRY_CONVERT(uniqueidentifier, JSON_VALUE(@ThamSo, '$.Id'));
    UPDATE dbo.HR_CHUYENKHOAN_LO SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @Id AND IsDeleted = 0;
    IF @@ROWCOUNT = 0 THROW 50116, N'Không tìm thấy lô.', 1;
    SELECT (SELECT Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
PRINT N'Danh sách chuyển khoản: đã cài xong.';
