/* =====================================================================================================
   04/12/2026 — SỔ BM12 (quản lý nhân sự thời vụ dự án nhóm SỐ HOÁ – CHỈNH LÝ) thay file Excel
   «BM12 HNV T10 SoHoa DU-SH_<dự án>_T<tháng>.xlsm».
   - Mỗi DỰ ÁN × THÁNG = 1 sổ (CL_BM12_SO). Chỉ lưu Ô NHẬP (CL_BM12_O); toàn bộ công thức (Start → Nhap NS → Nang suat →
     CP NC chi tiet/CN → Bang luong → BC Tong hop/BC rut gon/% NS/Tra cuu/Bieu do/Theo doi chi phi) do bộ tính
     wwwroot/js/sb-bm12-ct.js chạy CHÍNH công thức của file mẫu (đã kiểm khớp 100% giá trị file T10).
   - Ô nhập: Sheet = tên sheet Excel, DiaChi = địa chỉ ô (Start!G4 …); năng suất từng ngày: Sheet = 'NS:yyyy-mm-dd', DiaChi = D36…G439
     (khối 4 cột T.gian/Loại/Nội dung/K.lượng của «Nhap NS»), A1 = 1 đánh dấu ngày đã CẬP NHẬT; '_NS'!G<3+k> = NhanSuId của dòng nhân sự k.
   - Lịch sử từng ô theo LẦN (CL_BM12_LS, LanId) → sheet «Log», phục hồi cả lần / từng ô / về gốc; sổ đã CHỐT (đã chi) khoá sửa.
   - Một SP cổng JSON: dbo.sp_CL_BM12 @iLenh, @iJson, @iNguoi → 1 cột Json.
   Chạy GIỐNG HỆT trên DEV (QUANLYDUAN_2024_DEV) và PROD (QUANLYDUAN_2024). Không đụng bảng/SP cũ.
   ===================================================================================================== */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
IF OBJECT_ID('dbo.CL_BM12_SO') IS NULL
CREATE TABLE dbo.CL_BM12_SO (
    Id          UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_CL_BM12_SO PRIMARY KEY DEFAULT NEWID(),
    DuAnId      UNIQUEIDENTIFIER NOT NULL,
    Thang       DATE NOT NULL,                       -- ngày 01 của tháng
    TrangThai   INT NOT NULL CONSTRAINT DF_CL_BM12_SO_TT DEFAULT 0,   -- 0 đang nhập, 1 đã chốt (khoá sửa)
    GhiChu      NVARCHAR(500) NULL,
    NgayTao     DATETIME NOT NULL CONSTRAINT DF_CL_BM12_SO_NT DEFAULT GETDATE(),
    NguoiTao    NVARCHAR(100) NULL,
    NgaySua     DATETIME NULL,
    NguoiSua    NVARCHAR(100) NULL,
    NgayChot    DATETIME NULL,
    NguoiChot   NVARCHAR(100) NULL,
    IsDeleted   BIT NOT NULL CONSTRAINT DF_CL_BM12_SO_XOA DEFAULT 0
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_CL_BM12_SO_DuAnThang')
    CREATE UNIQUE INDEX UX_CL_BM12_SO_DuAnThang ON dbo.CL_BM12_SO (DuAnId, Thang) WHERE IsDeleted = 0;
GO
IF OBJECT_ID('dbo.CL_BM12_O') IS NULL
CREATE TABLE dbo.CL_BM12_O (
    Id       BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_CL_BM12_O PRIMARY KEY,
    SoId     UNIQUEIDENTIFIER NOT NULL,
    Sheet    NVARCHAR(40) NOT NULL,
    DiaChi   VARCHAR(12) NOT NULL,
    GiaTri   NVARCHAR(4000) NULL,
    Kieu     CHAR(1) NOT NULL CONSTRAINT DF_CL_BM12_O_K DEFAULT 's',   -- n số, s chữ, d ngày (yyyy-mm-dd), b đúng/sai
    NgaySua  DATETIME NOT NULL CONSTRAINT DF_CL_BM12_O_NS DEFAULT GETDATE(),
    NguoiSua NVARCHAR(100) NULL
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_CL_BM12_O')
    CREATE UNIQUE INDEX UX_CL_BM12_O ON dbo.CL_BM12_O (SoId, Sheet, DiaChi) INCLUDE (GiaTri, Kieu);
GO
IF OBJECT_ID('dbo.CL_BM12_LS') IS NULL
CREATE TABLE dbo.CL_BM12_LS (
    Id        BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_CL_BM12_LS PRIMARY KEY,
    SoId      UNIQUEIDENTIFIER NOT NULL,
    LanId     UNIQUEIDENTIFIER NOT NULL,
    HanhDong  NVARCHAR(30) NOT NULL,          -- tao | sua | nhap-file | cap-nhat-ngay | phuc-hoi | chot | mo-khoa
    Sheet     NVARCHAR(40) NULL,
    DiaChi    VARCHAR(12) NULL,
    Cu        NVARCHAR(4000) NULL,
    KieuCu    CHAR(1) NULL,
    Moi       NVARCHAR(4000) NULL,
    KieuMoi   CHAR(1) NULL,
    GhiChu    NVARCHAR(500) NULL,
    NgayTao   DATETIME NOT NULL CONSTRAINT DF_CL_BM12_LS_NT DEFAULT GETDATE(),
    NguoiTao  NVARCHAR(100) NULL
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_BM12_LS_So')
    CREATE INDEX IX_CL_BM12_LS_So ON dbo.CL_BM12_LS (SoId, Sheet, DiaChi, Id);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_BM12_LS_Lan')
    CREATE INDEX IX_CL_BM12_LS_Lan ON dbo.CL_BM12_LS (LanId);
GO
/* dự án thuộc nhóm số hoá – chỉnh lý: loại dự án «Số hóa» (DM_LOAIDUAN.Ma = 'sh') hoặc mã/tên dự án chỉnh lý, số hoá */
CREATE OR ALTER FUNCTION dbo.fn_CL_BM12_LaSoHoa (@iDuAnId UNIQUEIDENTIFIER)
RETURNS BIT
AS
BEGIN
    RETURN (SELECT CASE WHEN EXISTS (
        SELECT 1 FROM dbo.DUAN_QUANLYDUAN d
        LEFT JOIN dbo.DM_LOAIDUAN l ON l.Id = d.LoaiDuAnId
        WHERE d.Id = @iDuAnId
          AND (l.Ma = 'sh' OR d.MaDuAn LIKE '%clsh%' OR d.MaDuAn LIKE '%.cl.%' OR d.MaDuAn LIKE '%.cly.%' OR d.MaDuAn LIKE 'clsh%'
               OR d.MaDuAn LIKE '%[_]SH%' OR d.MaDuAn LIKE 'SH-%' OR d.MaDuAn LIKE '%CL[_]%'
               OR d.TenDuAn LIKE N'%chỉnh lý%' OR d.TenDuAn LIKE N'%số hóa%' OR d.TenDuAn LIKE N'%số hoá%')
    ) THEN 1 ELSE 0 END);
END
GO
/* 04/12: chỉ ceo hoặc tài khoản có quyền CẬP NHẬT «Kế toán» (PHANQUYEN.ketoancontroller theo vai trò) được MỞ KHOÁ sổ đã chốt */
CREATE OR ALTER FUNCTION dbo.fn_CL_BM12_DuocMoKhoa (@iNguoi NVARCHAR(100))
RETURNS BIT
AS
BEGIN
    IF LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, N'')))) = N'ceo' RETURN 1;
    RETURN (SELECT CASE WHEN EXISTS (
        SELECT 1 FROM dbo.TAIKHOAN t JOIN dbo.PHANQUYEN p ON p.VaiTroId = t.VaiTroId AND p.ControllerName = 'ketoancontroller' AND p.IsCapNhat = 1
        WHERE t.UserName = @iNguoi AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1) THEN 1 ELSE 0 END);
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_CL_BM12
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}');
    DECLARE @SoId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.SoId'));
    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
    DECLARE @Thang DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Thang'));
    IF @Thang IS NOT NULL SET @Thang = DATEFROMPARTS(YEAR(@Thang), MONTH(@Thang), 1);
    DECLARE @kq NVARCHAR(MAX);

    /* ---------- danh sách dự án (nhóm số hoá – chỉnh lý trước) ---------- */
    IF @iLenh = 'duan'
    BEGIN
        DECLARE @TatCa BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TatCa')), 0);
        SET @kq = (
            SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn, d.ChuDauTu, dbo.fn_CL_BM12_LaSoHoa(d.Id) AS LaSoHoa,
                   (SELECT COUNT(*) FROM dbo.CL_BM12_SO s WHERE s.DuAnId = d.Id AND s.IsDeleted = 0) AS SoSo,
                   (SELECT COUNT(*) FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = d.Id AND ISNULL(n.IsDeleted, 0) = 0) AS SoPhanCong,
                   (SELECT CONVERT(VARCHAR(10), MAX(s.Thang), 23) FROM dbo.CL_BM12_SO s WHERE s.DuAnId = d.Id AND s.IsDeleted = 0) AS ThangMoi
            FROM dbo.DUAN_QUANLYDUAN d
            WHERE ISNULL(d.IsDeleted, 0) = 0 AND (@TatCa = 1 OR dbo.fn_CL_BM12_LaSoHoa(d.Id) = 1 OR EXISTS (SELECT 1 FROM dbo.CL_BM12_SO s WHERE s.DuAnId = d.Id AND s.IsDeleted = 0))
            ORDER BY dbo.fn_CL_BM12_LaSoHoa(d.Id) DESC, d.MaDuAn
            FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    /* ---------- các sổ của 1 dự án ---------- */
    IF @iLenh = 'ds'
    BEGIN
        SET @kq = (
            SELECT CAST(s.Id AS VARCHAR(36)) AS Id, CONVERT(VARCHAR(10), s.Thang, 23) AS Thang, s.TrangThai, s.NguoiTao,
                   CONVERT(VARCHAR(19), ISNULL(s.NgaySua, s.NgayTao), 120) AS NgaySua, s.NguoiSua,
                   (SELECT COUNT(*) FROM dbo.CL_BM12_O o WHERE o.SoId = s.Id AND o.Sheet = N'Start' AND o.DiaChi LIKE 'G%' AND ISNULL(o.GiaTri, N'') <> N'') AS SoNhanSu,
                   (SELECT COUNT(DISTINCT o.Sheet) FROM dbo.CL_BM12_O o WHERE o.SoId = s.Id AND o.Sheet LIKE N'NS:%') AS SoNgay
            FROM dbo.CL_BM12_SO s WHERE s.DuAnId = @DuAnId AND s.IsDeleted = 0 ORDER BY s.Thang DESC
            FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    IF @SoId IS NULL AND @DuAnId IS NOT NULL AND @Thang IS NOT NULL
        SELECT @SoId = Id FROM dbo.CL_BM12_SO WHERE DuAnId = @DuAnId AND Thang = @Thang AND IsDeleted = 0;

    /* ---------- mở sổ: đầu sổ + dự án + toàn bộ ô nhập + ô đã sửa (bản gốc) ---------- */
    IF @iLenh = 'mo'
    BEGIN
        IF @SoId IS NULL BEGIN SELECT N'{"ChuaCo":1}' AS Json; RETURN; END
        SET @kq = (
            SELECT CAST(s.Id AS VARCHAR(36)) AS Id, CAST(s.DuAnId AS VARCHAR(36)) AS DuAnId, CONVERT(VARCHAR(10), s.Thang, 23) AS Thang, s.TrangThai,
                   s.NguoiTao, CONVERT(VARCHAR(19), s.NgayTao, 120) AS NgayTao, dbo.fn_CL_BM12_DuocMoKhoa(@iNguoi) AS DuocMoKhoa, s.NguoiChot, CONVERT(VARCHAR(19), s.NgayChot, 120) AS NgayChot,
                   d.MaDuAn, d.TenDuAn, d.ChuDauTu, d.SoHopDong, d.HopDongSo, CONVERT(VARCHAR(10), d.ThoiGianBatDau, 23) AS DuAnBatDau, CONVERT(VARCHAR(10), d.ThoiGianKetThuc, 23) AS DuAnKetThuc,
                   JSON_QUERY(ISNULL((SELECT o.Sheet AS S, o.DiaChi AS D, o.GiaTri AS V, o.Kieu AS K FROM dbo.CL_BM12_O o WHERE o.SoId = s.Id FOR JSON PATH), N'[]')) AS O,
                   JSON_QUERY(ISNULL((
                        SELECT x.Sheet AS S, x.DiaChi AS D, x.Goc AS G, x.KieuGoc AS KG, x.SoLan AS N
                        FROM (SELECT l.Sheet, l.DiaChi, COUNT(*) AS SoLan,
                                     (SELECT TOP 1 l2.Cu FROM dbo.CL_BM12_LS l2 WHERE l2.SoId = s.Id AND l2.Sheet = l.Sheet AND l2.DiaChi = l.DiaChi ORDER BY l2.Id) AS Goc,
                                     (SELECT TOP 1 l2.KieuCu FROM dbo.CL_BM12_LS l2 WHERE l2.SoId = s.Id AND l2.Sheet = l.Sheet AND l2.DiaChi = l.DiaChi ORDER BY l2.Id) AS KieuGoc
                              FROM dbo.CL_BM12_LS l WHERE l.SoId = s.Id AND l.HanhDong IN (N'sua', N'phuc-hoi', N'cap-nhat-ngay') AND l.Sheet IS NOT NULL
                              GROUP BY l.Sheet, l.DiaChi) x FOR JSON PATH), N'[]')) AS Sua
            FROM dbo.CL_BM12_SO s LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = s.DuAnId
            WHERE s.Id = @SoId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        SELECT @kq AS Json; RETURN;
    END

    /* ---------- tạo sổ (tuỳ chọn chép cấu hình từ sổ tháng trước) ---------- */
    IF @iLenh = 'tao'
    BEGIN
        IF @DuAnId IS NULL OR @Thang IS NULL THROW 51201, N'Thiếu dự án hoặc tháng.', 1;
        IF @SoId IS NOT NULL THROW 51202, N'Dự án đã có sổ BM12 tháng này.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND ISNULL(IsDeleted, 0) = 0) THROW 51206, N'Không tìm thấy dự án.', 1;
        DECLARE @TuSoId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.TuSoId'));
        DECLARE @Lan0 UNIQUEIDENTIFIER = NEWID();
        SET @SoId = NEWID();
        BEGIN TRAN;
            INSERT dbo.CL_BM12_SO (Id, DuAnId, Thang, NguoiTao) VALUES (@SoId, @DuAnId, @Thang, @iNguoi);
            IF @TuSoId IS NOT NULL
                INSERT dbo.CL_BM12_O (SoId, Sheet, DiaChi, GiaTri, Kieu, NguoiSua)
                SELECT @SoId, o.Sheet, o.DiaChi, o.GiaTri, o.Kieu, @iNguoi FROM dbo.CL_BM12_O o
                WHERE o.SoId = @TuSoId AND (o.Sheet IN (N'Start', N'_NS')
                      OR (o.Sheet = N'BC Tong hop' AND (o.DiaChi IN ('C2','C3','C4','E2','E3','F2','F3','G2','G3','H2','H3','K2','K3','K4') OR o.DiaChi LIKE 'F[0-9]%' OR o.DiaChi LIKE 'N[0-9]%' OR o.DiaChi LIKE 'M[0-9]%')));
            -- ô khởi tạo từ trình duyệt (ngày bắt đầu, khoảng thống kê, nhân sự lấy từ Nhân lực dự án …) — ghi đè ô chép
            MERGE dbo.CL_BM12_O AS t
            USING (SELECT S, D, V, ISNULL(K, 's') AS K FROM OPENJSON(@j, '$.O') WITH (S NVARCHAR(40), D VARCHAR(12), V NVARCHAR(4000), K CHAR(1)) WHERE ISNULL(V, N'') <> N'') AS n
            ON t.SoId = @SoId AND t.Sheet = n.S AND t.DiaChi = n.D
            WHEN MATCHED THEN UPDATE SET GiaTri = n.V, Kieu = n.K
            WHEN NOT MATCHED THEN INSERT (SoId, Sheet, DiaChi, GiaTri, Kieu, NguoiSua) VALUES (@SoId, n.S, n.D, n.V, n.K, @iNguoi);
            INSERT dbo.CL_BM12_LS (SoId, LanId, HanhDong, GhiChu, NguoiTao)
            VALUES (@SoId, @Lan0, N'tao', CASE WHEN @TuSoId IS NULL THEN N'Tạo sổ mới' ELSE N'Tạo sổ, chép cấu hình từ sổ ' + CONVERT(NVARCHAR(7), (SELECT Thang FROM dbo.CL_BM12_SO WHERE Id = @TuSoId), 126) END, @iNguoi);
        COMMIT;
        SELECT (SELECT CAST(@SoId AS VARCHAR(36)) AS SoId, CAST(@Lan0 AS VARCHAR(36)) AS LanId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    IF @SoId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.CL_BM12_SO WHERE Id = @SoId AND IsDeleted = 0) THROW 51203, N'Không tìm thấy sổ BM12.', 1;
    DECLARE @TrangThai INT = (SELECT TrangThai FROM dbo.CL_BM12_SO WHERE Id = @SoId);

    /* ---------- lưu ô (1 lần = 1 LanId) ---------- */
    IF @iLenh IN ('luu', 'phuchoi')
    BEGIN
        IF @TrangThai = 1 THROW 51204, N'Sổ đã CHỐT (đã chi) — không sửa được. Người có quyền cập nhật mở khoá trước nếu cần điều chỉnh.', 1;
        DECLARE @HanhDong NVARCHAR(30) = ISNULL(JSON_VALUE(@j, '$.HanhDong'), CASE WHEN @iLenh = 'phuchoi' THEN N'phuc-hoi' ELSE N'sua' END);
        DECLARE @GhiChu NVARCHAR(500) = JSON_VALUE(@j, '$.GhiChu');
        DECLARE @Lan UNIQUEIDENTIFIER = NEWID();
        DECLARE @moi TABLE (S NVARCHAR(40), D VARCHAR(12), V NVARCHAR(4000), K CHAR(1), PRIMARY KEY (S, D));
        IF @iLenh = 'luu'
            INSERT @moi (S, D, V, K)
            SELECT S, D, MAX(NULLIF(V, N'')), MAX(ISNULL(K, 's')) FROM OPENJSON(@j, '$.O') WITH (S NVARCHAR(40), D VARCHAR(12), V NVARCHAR(4000), K CHAR(1))
            WHERE S IS NOT NULL AND D IS NOT NULL GROUP BY S, D;
        ELSE
        BEGIN
            -- phục hồi: cả một lần (LanId) → giá trị TRƯỚC lần đó; hoặc 1 ô (LsId + Lay = cu | moi | goc)
            DECLARE @PhLan UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.LanId'));
            DECLARE @LsId BIGINT = TRY_CONVERT(BIGINT, JSON_VALUE(@j, '$.LsId')), @Lay VARCHAR(5) = ISNULL(JSON_VALUE(@j, '$.Lay'), 'cu');
            IF @PhLan IS NOT NULL
                INSERT @moi (S, D, V, K)
                SELECT l.Sheet, l.DiaChi, l.Cu, ISNULL(l.KieuCu, 's') FROM dbo.CL_BM12_LS l
                WHERE l.SoId = @SoId AND l.LanId = @PhLan AND l.Sheet IS NOT NULL
                  AND l.Id = (SELECT MIN(l2.Id) FROM dbo.CL_BM12_LS l2 WHERE l2.LanId = @PhLan AND l2.Sheet = l.Sheet AND l2.DiaChi = l.DiaChi);
            ELSE IF @LsId IS NOT NULL
                INSERT @moi (S, D, V, K)
                SELECT l.Sheet, l.DiaChi,
                       CASE @Lay WHEN 'moi' THEN l.Moi WHEN 'goc' THEN (SELECT TOP 1 g.Cu FROM dbo.CL_BM12_LS g WHERE g.SoId = @SoId AND g.Sheet = l.Sheet AND g.DiaChi = l.DiaChi ORDER BY g.Id) ELSE l.Cu END,
                       ISNULL(CASE @Lay WHEN 'moi' THEN l.KieuMoi WHEN 'goc' THEN (SELECT TOP 1 g.KieuCu FROM dbo.CL_BM12_LS g WHERE g.SoId = @SoId AND g.Sheet = l.Sheet AND g.DiaChi = l.DiaChi ORDER BY g.Id) ELSE l.KieuCu END, 's')
                FROM dbo.CL_BM12_LS l WHERE l.Id = @LsId AND l.SoId = @SoId AND l.Sheet IS NOT NULL;
            IF NOT EXISTS (SELECT 1 FROM @moi) THROW 51205, N'Không có gì để phục hồi.', 1;
            IF @GhiChu IS NULL SET @GhiChu = CASE WHEN @PhLan IS NOT NULL THEN N'Phục hồi về trước lần ' + CAST(@PhLan AS NVARCHAR(36)) ELSE N'Phục hồi ô (lịch sử #' + CAST(@LsId AS NVARCHAR(20)) + N', ' + @Lay + N')' END;
        END
        BEGIN TRAN;
            INSERT dbo.CL_BM12_LS (SoId, LanId, HanhDong, Sheet, DiaChi, Cu, KieuCu, Moi, KieuMoi, GhiChu, NguoiTao)
            SELECT @SoId, @Lan, @HanhDong, m.S, m.D, o.GiaTri, o.Kieu, m.V, CASE WHEN m.V IS NULL THEN NULL ELSE m.K END, @GhiChu, @iNguoi
            FROM @moi m LEFT JOIN dbo.CL_BM12_O o ON o.SoId = @SoId AND o.Sheet = m.S AND o.DiaChi = m.D
            WHERE (ISNULL(o.GiaTri, N'') COLLATE Latin1_General_BIN <> ISNULL(m.V, N'') COLLATE Latin1_General_BIN) OR (m.V IS NOT NULL AND ISNULL(o.Kieu, 's') <> m.K);
            DELETE o FROM dbo.CL_BM12_O o JOIN @moi m ON o.SoId = @SoId AND o.Sheet = m.S AND o.DiaChi = m.D WHERE m.V IS NULL;
            UPDATE o SET GiaTri = m.V, Kieu = m.K, NgaySua = GETDATE(), NguoiSua = @iNguoi
            FROM dbo.CL_BM12_O o JOIN @moi m ON o.SoId = @SoId AND o.Sheet = m.S AND o.DiaChi = m.D
            WHERE m.V IS NOT NULL AND (o.GiaTri COLLATE Latin1_General_BIN <> m.V COLLATE Latin1_General_BIN OR o.Kieu <> m.K);
            INSERT dbo.CL_BM12_O (SoId, Sheet, DiaChi, GiaTri, Kieu, NguoiSua)
            SELECT @SoId, m.S, m.D, m.V, m.K, @iNguoi FROM @moi m
            WHERE m.V IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.CL_BM12_O o WHERE o.SoId = @SoId AND o.Sheet = m.S AND o.DiaChi = m.D);
            DECLARE @SoDong INT = (SELECT COUNT(*) FROM dbo.CL_BM12_LS WHERE LanId = @Lan);
            IF @SoDong = 0 AND @HanhDong IN (N'nhap-file', N'cap-nhat-ngay')
                INSERT dbo.CL_BM12_LS (SoId, LanId, HanhDong, GhiChu, NguoiTao) VALUES (@SoId, @Lan, @HanhDong, ISNULL(@GhiChu, N'Không có thay đổi'), @iNguoi);
            UPDATE dbo.CL_BM12_SO SET NgaySua = GETDATE(), NguoiSua = @iNguoi WHERE Id = @SoId AND @SoDong > 0;
        COMMIT;
        SELECT (SELECT CAST(@Lan AS VARCHAR(36)) AS LanId, @SoDong AS SoO FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- lịch sử (sheet «Log») ---------- */
    IF @iLenh = 'ls'
    BEGIN
        DECLARE @Top INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.Top')), 3000);
        DECLARE @LsSheet NVARCHAR(40) = JSON_VALUE(@j, '$.Sheet'), @LsDiaChi VARCHAR(12) = JSON_VALUE(@j, '$.DiaChi');
        SET @kq = (
            SELECT TOP (@Top) l.Id, CAST(l.LanId AS VARCHAR(36)) AS LanId, l.HanhDong, l.Sheet, l.DiaChi, l.Cu, l.KieuCu, l.Moi, l.KieuMoi, l.GhiChu,
                   CONVERT(VARCHAR(19), l.NgayTao, 120) AS NgayTao, l.NguoiTao
            FROM dbo.CL_BM12_LS l
            WHERE l.SoId = @SoId AND (@LsSheet IS NULL OR l.Sheet = @LsSheet) AND (@LsDiaChi IS NULL OR l.DiaChi = @LsDiaChi)
            ORDER BY l.Id DESC FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    /* ---------- chốt / mở khoá ---------- */
    IF @iLenh = 'khoa'
    BEGIN
        DECLARE @Khoa INT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Khoa')), 1), @LanK UNIQUEIDENTIFIER = NEWID();
        IF @Khoa = 0 AND @TrangThai = 1 AND dbo.fn_CL_BM12_DuocMoKhoa(@iNguoi) = 0
            THROW 51207, N'Chỉ ceo hoặc người có quyền cập nhật Kế toán mới mở khoá được sổ đã chốt.', 1;
        IF @Khoa = @TrangThai THROW 51208, N'Sổ đã ở trạng thái này.', 1;
        UPDATE dbo.CL_BM12_SO SET TrangThai = CASE WHEN @Khoa = 1 THEN 1 ELSE 0 END,
               NgayChot = CASE WHEN @Khoa = 1 THEN GETDATE() ELSE NgayChot END, NguoiChot = CASE WHEN @Khoa = 1 THEN @iNguoi ELSE NguoiChot END
        WHERE Id = @SoId;
        INSERT dbo.CL_BM12_LS (SoId, LanId, HanhDong, GhiChu, NguoiTao) VALUES (@SoId, @LanK, CASE WHEN @Khoa = 1 THEN N'chot' ELSE N'mo-khoa' END, JSON_VALUE(@j, '$.GhiChu'), @iNguoi);
        SELECT (SELECT CASE WHEN @Khoa = 1 THEN 1 ELSE 0 END AS TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- nhân lực dự án (thời vụ) trong tháng → «Start» ---------- */
    IF @iLenh = 'nhanluc'
    BEGIN
        DECLARE @Thang2 DATE = (SELECT Thang FROM dbo.CL_BM12_SO WHERE Id = @SoId), @DuAn2 UNIQUEIDENTIFIER = (SELECT DuAnId FROM dbo.CL_BM12_SO WHERE Id = @SoId);
        SET @kq = (
            SELECT CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, t.CCCD, t.LoaiNhanVienId, MAX(n.HinhThucTra) AS HinhThucTra, MAX(n.DonGia) AS DonGia, MAX(n.VaiTro) AS VaiTro,
                   CONVERT(VARCHAR(10), MIN(n.TuNgay), 23) AS TuNgay, CONVERT(VARCHAR(10), MAX(ISNULL(n.DenNgay, '9999-12-31')), 23) AS DenNgay
            FROM dbo.HR_NHANSU_DUAN n JOIN dbo.THONGTINNHANSU t ON t.Id = n.NhanSuId
            WHERE n.DuAnId = @DuAn2 AND ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(t.IsDeleted, 0) = 0
              AND ISNULL(n.TuNgay, '1900-01-01') <= EOMONTH(@Thang2) AND ISNULL(n.DenNgay, '9999-12-31') >= @Thang2
            GROUP BY t.Id, t.HoTen, t.CCCD, t.LoaiNhanVienId ORDER BY t.HoTen FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    /* ---------- đối chiếu chi trả thời vụ (HR_THOIVU_CHITRA) cùng dự án · tháng — CHỈ ĐỌC ---------- */
    IF @iLenh = 'chitra'
    BEGIN
        DECLARE @Thang3 DATE = (SELECT Thang FROM dbo.CL_BM12_SO WHERE Id = @SoId), @DuAn3 UNIQUEIDENTIFIER = (SELECT DuAnId FROM dbo.CL_BM12_SO WHERE Id = @SoId);
        SET @kq = (
            SELECT CAST(c.NhanSuId AS VARCHAR(36)) AS NhanSuId, MAX(c.HoTen) AS HoTen, MAX(c.CCCD) AS CCCD, SUM(ISNULL(c.ThanhTien, 0)) AS ThanhTien,
                   SUM(ISNULL(c.ThucNhan, 0)) AS ThucNhan, COUNT(*) AS SoDong, MAX(CONVERT(VARCHAR(10), c.NgayChi, 23)) AS NgayChi
            FROM dbo.HR_THOIVU_CHITRA c
            WHERE c.DuAnId = @DuAn3 AND c.Nam = YEAR(@Thang3) AND c.Thang = MONTH(@Thang3) AND ISNULL(c.IsDeleted, 0) = 0
            GROUP BY c.NhanSuId, CASE WHEN c.NhanSuId IS NULL THEN c.HoTen END
            FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    /* ---------- KẾ THỪA dữ liệu sẵn có (chỉ đọc) — danh mục công việc + định mức (DM_CONGVIEC), nhân sự chỉnh lý của dự án
       (NHANSUCHINHLY + đơn giá NHANSUCHINHLY_CONGVIEC), chấm công chỉnh lý trong tháng (CHAMCONGNHANSUCHINHLY[_CONGVIEC])
       Ánh xạ sang «Nhap NS»: phần giờ thường → NS (việc có định mức) / CC; phần OT → NS.OT / CC.OT ---------- */
    IF @iLenh = 'kethua'
    BEGIN
        DECLARE @Thang4 DATE = (SELECT Thang FROM dbo.CL_BM12_SO WHERE Id = @SoId), @DuAn4 UNIQUEIDENTIFIER = (SELECT DuAnId FROM dbo.CL_BM12_SO WHERE Id = @SoId);
        -- 05/12: thành tiền chấm công theo mức công hiện hành (cùng quy tắc bảng công / bảng lương chỉnh lý) trước khi đọc
        IF OBJECT_ID('dbo.sp_CL_DongBoThanhTien') IS NOT NULL EXEC dbo.sp_CL_DongBoThanhTien @DuAnId = @DuAn4, @Thang = @Thang4;
        SET @kq = (SELECT
            JSON_QUERY(ISNULL((SELECT CAST(k.Id AS VARCHAR(36)) AS Id, k.Ma, k.TenGoi, k.DinhMuc AS DonViTinh, k.DonVi AS DinhMuc8h, k.MucCongMin, k.MucCongMinCN, k.LoaiChamCongId
                FROM dbo.DM_CONGVIEC k WHERE ISNULL(k.IsDeleted, 0) = 0 ORDER BY k.Ma FOR JSON PATH), N'[]')) AS CongViec,
            JSON_QUERY(ISNULL((SELECT CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, t.CCCD, t.LoaiNhanVienId, n.HeSoOT, n.HeSoCN,
                    (SELECT MAX(c.MucCong) FROM dbo.NHANSUCHINHLY_CONGVIEC c WHERE c.NhanSuChinhLyId = n.Id AND ISNULL(c.IsDeleted, 0) = 0) AS MucCong,
                    -- 04/12: một nhân sự nhiều công việc, mỗi việc mức công / định mức riêng (cấu hình ở «Nhân sự chỉnh lý»)
                    JSON_QUERY(ISNULL((SELECT k.TenGoi, k.Ma, k.LoaiChamCongId, c.MucCong, c.DinhMuc AS DonViTinh, c.DonVi AS DinhMuc8h, CONVERT(VARCHAR(10), c.NgayApDung, 23) AS NgayApDung
                        FROM dbo.NHANSUCHINHLY_CONGVIEC c LEFT JOIN dbo.DM_CONGVIEC k ON k.Id = c.CongViecId
                        WHERE c.NhanSuChinhLyId = n.Id AND ISNULL(c.IsDeleted, 0) = 0
                        -- 05/12: cùng quy tắc fn_CL_MucCongNgay — mức hiệu lực trong tháng trước (mới nhất), chưa có thì mức áp dụng sớm nhất
                        ORDER BY CASE WHEN c.NgayApDung IS NULL OR c.NgayApDung <= EOMONTH(@Thang4) THEN 0 ELSE 1 END,
                                 CASE WHEN c.NgayApDung <= EOMONTH(@Thang4) THEN c.NgayApDung END DESC, c.NgayApDung FOR JSON PATH), N'[]')) AS CongViec
                FROM dbo.NHANSUCHINHLY n JOIN dbo.THONGTINNHANSU t ON t.Id = n.NhanSuId
                WHERE n.DuAnId = @DuAn4 AND ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(t.IsDeleted, 0) = 0 ORDER BY t.HoTen FOR JSON PATH), N'[]')) AS NhanSu,
            JSON_QUERY(ISNULL((SELECT CONVERT(VARCHAR(10), c.NgayChamCong, 23) AS Ngay, CAST(c.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.HoTen,
                    k.TenGoi AS CongViec, k.DonVi AS DinhMuc8h, k.LoaiChamCongId, v.TGian, v.KLuong, v.OT_TGian, v.OT_KLuong, v.MucCong, v.ThanhTien, v.TienThuongThem
                FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                LEFT JOIN dbo.DM_CONGVIEC k ON k.Id = v.CongViecId LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = c.NhanSuId
                WHERE c.DuAnId = @DuAn4 AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @Thang4 AND c.NgayChamCong < DATEADD(MONTH, 1, @Thang4)
                ORDER BY c.NgayChamCong, t.HoTen FOR JSON PATH), N'[]')) AS ChamCong,
            (SELECT ISNULL(SUM(ISNULL(v.ThanhTien, 0)), 0) FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                WHERE c.DuAnId = @DuAn4 AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @Thang4 AND c.NgayChamCong < DATEADD(MONTH, 1, @Thang4)) AS TienChamCong
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        SELECT @kq AS Json; RETURN;
    END

    /* ---------- GHI NGƯỢC Nhap NS → bảng chấm công sẵn có (CHAMCONGNHANSUCHINHLY + _CONGVIEC) — 1 nguồn dữ liệu với «Chấm công nhân sự chỉnh lý»
       Dùng lại dbo.sp_CL_CHAMNHANH_GhiCong (tính thành tiền theo quy tắc thống nhất, chặn tháng đã duyệt cuối). Mỗi người·ngày: dòng việc không còn trên sổ → xoá mềm.
       @iJson: { SoId, Ngay, Nguoi:[{ NhanSuId, Dong:[{ CongViecId, TGian, OT_TGian, KLuong, OT_KLuong }] }] } ---------- */
    IF @iLenh = 'ghicc'
    BEGIN
        IF @TrangThai = 1 THROW 51204, N'Sổ đã CHỐT (đã chi) — không sửa được. Người có quyền cập nhật mở khoá trước nếu cần điều chỉnh.', 1;
        DECLARE @Ngay5 DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), @DuAn5 UNIQUEIDENTIFIER = (SELECT DuAnId FROM dbo.CL_BM12_SO WHERE Id = @SoId);
        IF @Ngay5 IS NULL THROW 51209, N'Thiếu ngày chấm công.', 1;
        IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT WHERE DuAnId = @DuAn5 AND Thang = DATEFROMPARTS(YEAR(@Ngay5), MONTH(@Ngay5), 1) AND TrangThai = 1)
            THROW 51390, N'Tháng này của dự án đã DUYỆT CUỐI (đã ra chi phí) — muốn sửa công phải hủy duyệt cuối trước.', 1;
        DECLARE @ng TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, Dong NVARCHAR(MAX));
        INSERT @ng SELECT TRY_CONVERT(UNIQUEIDENTIFIER, NhanSuId), Dong FROM OPENJSON(@j, '$.Nguoi') WITH (NhanSuId VARCHAR(36), Dong NVARCHAR(MAX) AS JSON) WHERE TRY_CONVERT(UNIQUEIDENTIFIER, NhanSuId) IS NOT NULL;
        DECLARE @dg TABLE (NhanSuId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, TGian FLOAT, OT_TGian FLOAT, KLuong FLOAT, OT_KLuong FLOAT, TenViec NVARCHAR(300));
        INSERT @dg SELECT n.NhanSuId, TRY_CONVERT(UNIQUEIDENTIFIER, d.CongViecId), SUM(ISNULL(d.TGian, 0)), SUM(ISNULL(d.OT_TGian, 0)), SUM(ISNULL(d.KLuong, 0)), SUM(ISNULL(d.OT_KLuong, 0)), MAX(k.TenGoi)
        FROM @ng n CROSS APPLY OPENJSON(n.Dong) WITH (CongViecId VARCHAR(36), TGian FLOAT, OT_TGian FLOAT, KLuong FLOAT, OT_KLuong FLOAT) d
        LEFT JOIN dbo.DM_CONGVIEC k ON k.Id = TRY_CONVERT(UNIQUEIDENTIFIER, d.CongViecId)
        WHERE TRY_CONVERT(UNIQUEIDENTIFIER, d.CongViecId) IS NOT NULL
        GROUP BY n.NhanSuId, TRY_CONVERT(UNIQUEIDENTIFIER, d.CongViecId);
        DECLARE @SoXoa INT = 0, @SoGhi INT = 0;
        BEGIN TRAN;
            -- xoá mềm dòng việc của người·ngày không còn trên sổ
            UPDATE v SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = LEFT(ISNULL(@iNguoi, 'shsl'), 256)
            FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v JOIN dbo.CHAMCONGNHANSUCHINHLY c ON c.Id = v.ChamCongId
            JOIN @ng n ON n.NhanSuId = c.NhanSuId
            WHERE c.DuAnId = @DuAn5 AND CAST(c.NgayChamCong AS DATE) = @Ngay5 AND ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(v.IsDeleted, 0) = 0
              AND NOT EXISTS (SELECT 1 FROM @dg g WHERE g.NhanSuId = c.NhanSuId AND g.CongViecId = v.CongViecId);
            SET @SoXoa = @@ROWCOUNT;
            DECLARE @gNs UNIQUEIDENTIFIER, @gCv UNIQUEIDENTIFIER, @gT FLOAT, @gOT FLOAT, @gK FLOAT, @gOK FLOAT, @gTen NVARCHAR(300);
            DECLARE cG CURSOR LOCAL FAST_FORWARD FOR SELECT NhanSuId, CongViecId, TGian, OT_TGian, KLuong, OT_KLuong, TenViec FROM @dg;
            OPEN cG; FETCH NEXT FROM cG INTO @gNs, @gCv, @gT, @gOT, @gK, @gOK, @gTen;
            WHILE @@FETCH_STATUS = 0
            BEGIN
                EXEC dbo.sp_CL_CHAMNHANH_GhiCong @NhanSuId = @gNs, @DuAnId = @DuAn5, @Ngay = @Ngay5, @CongViecId = @gCv,
                     @TGian = @gT, @OT_TGian = @gOT, @KLuong = @gK, @OT_KLuong = @gOK, @NoiDung = @gTen, @Nguoi = @iNguoi;
                SET @SoGhi += 1;
                FETCH NEXT FROM cG INTO @gNs, @gCv, @gT, @gOT, @gK, @gOK, @gTen;
            END
            CLOSE cG; DEALLOCATE cG;
            INSERT dbo.CL_BM12_LS (SoId, LanId, HanhDong, GhiChu, NguoiTao)
            VALUES (@SoId, NEWID(), N'ghi-cham-cong', N'Ghi vào Chấm công nhân sự chỉnh lý ngày ' + CONVERT(NVARCHAR(10), @Ngay5, 103) + N': ' + CAST(@SoGhi AS NVARCHAR(10)) + N' dòng việc, xoá ' + CAST(@SoXoa AS NVARCHAR(10)), @iNguoi);
        COMMIT;
        SELECT (SELECT @SoGhi AS SoGhi, @SoXoa AS SoXoa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    ;THROW 51200, N'Lệnh sổ BM12 không hợp lệ.', 1;
END
GO
