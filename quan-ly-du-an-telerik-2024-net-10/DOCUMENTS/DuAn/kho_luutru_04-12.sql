/* =====================================================================================
   04/12/2026 — KHO LƯU TRỮ (hình Drive «kho w / kho x»: Danh mục · Quản lý phông tài liệu · Quản lý giao nộp hồ sơ · Quản lý huỷ tài liệu ·
   Quản lý kho · Khai thác tài liệu). Gắn vào «Hồ sơ chung» (Hồ sơ dự án), dùng chung quyền «Hồ sơ dự án» (xem = XEM, ghi = CAPNHAT).
   Chạy giống hệt trên DEV và PROD. Bảng MỚI (không đụng bảng cũ). Không xoá cứng: xoá = IsDeleted; huỷ tài liệu = phiếu huỷ + trạng thái DAHUY (giữ dấu vết).
   ===================================================================================== */
IF OBJECT_ID('dbo.HT_LUUTRU_KHO') IS NULL
CREATE TABLE dbo.HT_LUUTRU_KHO (   -- vị trí: kho › giá › hộp
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HT_LUUTRU_KHO PRIMARY KEY DEFAULT NEWID(),
    ChaId UNIQUEIDENTIFIER NULL, Loai VARCHAR(5) NOT NULL,   -- KHO · GIA · HOP
    Ma NVARCHAR(50) NOT NULL, Ten NVARCHAR(300) NOT NULL, SucChua INT NULL, GhiChu NVARCHAR(500) NULL,
    NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NguoiTao VARCHAR(256) NULL, NgaySua DATETIME NULL, NguoiSua VARCHAR(256) NULL, IsDeleted BIT NOT NULL DEFAULT 0
);
GO
IF OBJECT_ID('dbo.HT_LUUTRU_PHONG') IS NULL
CREATE TABLE dbo.HT_LUUTRU_PHONG (   -- phông lưu trữ
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HT_LUUTRU_PHONG PRIMARY KEY DEFAULT NEWID(),
    Ma NVARCHAR(50) NOT NULL, Ten NVARCHAR(300) NOT NULL, ThoiGianTu INT NULL, ThoiGianDen INT NULL, MoTa NVARCHAR(1000) NULL,
    NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NguoiTao VARCHAR(256) NULL, NgaySua DATETIME NULL, NguoiSua VARCHAR(256) NULL, IsDeleted BIT NOT NULL DEFAULT 0
);
GO
IF OBJECT_ID('dbo.HT_LUUTRU_HOSO') IS NULL
CREATE TABLE dbo.HT_LUUTRU_HOSO (   -- hồ sơ lưu trữ
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HT_LUUTRU_HOSO PRIMARY KEY DEFAULT NEWID(),
    PhongId UNIQUEIDENTIFIER NULL, ViTriId UNIQUEIDENTIFIER NULL, DuAnId UNIQUEIDENTIFIER NULL,
    NguonLoai VARCHAR(20) NULL, NguonId UNIQUEIDENTIFIER NULL,   -- liên thông Hồ sơ chung (VANBAN/HOSODUAN/HOPDONG…)
    MaHoSo NVARCHAR(100) NOT NULL, TieuDe NVARCHAR(1000) NOT NULL, TuNgay DATE NULL, DenNgay DATE NULL, SoTo INT NULL,
    ThoiHanNam INT NULL,   -- NULL = vĩnh viễn (nhập 0 hoặc «VV»)
    NgayNop DATE NULL, TrangThai VARCHAR(10) NOT NULL DEFAULT 'LUU',   -- LUU · MUON · DAHUY
    GhiChu NVARCHAR(1000) NULL,
    NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NguoiTao VARCHAR(256) NULL, NgaySua DATETIME NULL, NguoiSua VARCHAR(256) NULL, IsDeleted BIT NOT NULL DEFAULT 0
);
GO
IF OBJECT_ID('dbo.HT_LUUTRU_PHIEU') IS NULL
CREATE TABLE dbo.HT_LUUTRU_PHIEU (   -- phiếu giao nộp / huỷ / mượn (khai thác)
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HT_LUUTRU_PHIEU PRIMARY KEY DEFAULT NEWID(),
    Loai VARCHAR(10) NOT NULL,   -- GIAONOP · HUY · MUON
    SoPhieu NVARCHAR(100) NULL, Ngay DATE NOT NULL, BenGiao NVARCHAR(300) NULL, BenNhan NVARCHAR(300) NULL,
    NguoiMuonId UNIQUEIDENTIFIER NULL, MucDich NVARCHAR(1000) NULL, HenTra DATE NULL, NgayTra DATE NULL,
    SoQuyetDinh NVARCHAR(100) NULL, GhiChu NVARCHAR(1000) NULL,
    NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NguoiTao VARCHAR(256) NULL, NgaySua DATETIME NULL, NguoiSua VARCHAR(256) NULL, IsDeleted BIT NOT NULL DEFAULT 0
);
GO
IF OBJECT_ID('dbo.HT_LUUTRU_PHIEU_DONG') IS NULL
CREATE TABLE dbo.HT_LUUTRU_PHIEU_DONG (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HT_LUUTRU_PHIEU_DONG PRIMARY KEY DEFAULT NEWID(),
    PhieuId UNIQUEIDENTIFIER NOT NULL, HoSoId UNIQUEIDENTIFIER NOT NULL, TrangThaiTruoc VARCHAR(10) NULL,
    NgayTao DATETIME NOT NULL DEFAULT GETDATE()
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HT_LUUTRU_HOSO_Nguon')
    CREATE INDEX IX_HT_LUUTRU_HOSO_Nguon ON dbo.HT_LUUTRU_HOSO (NguonId) WHERE IsDeleted = 0;
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HT_LUUTRU_PHIEU_DONG_HoSo')
    CREATE INDEX IX_HT_LUUTRU_PHIEU_DONG_HoSo ON dbo.HT_LUUTRU_PHIEU_DONG (HoSoId, PhieuId);
GO

/* sp_HT_LuuTru @iThaoTac:
   Đọc  : TONG (tổng quan + danh mục) · HOSO (danh sách hồ sơ: PhongId, ViTriId, TrangThai, TextSearch, HetHan=1) · PHIEU (Loai) · NGUON (hồ sơ chung chưa vào lưu trữ, DuAnId)
   Ghi  : KHO_LUU / KHO_XOA · PHONG_LUU / PHONG_XOA · HOSO_LUU / HOSO_XOA
          GIAONOP {Phieu{SoPhieu,Ngay,BenGiao,BenNhan,GhiChu}, PhongId, ViTriId, ThoiHanNam, Nguon:[{NguonLoai,NguonId}], HoSo:[{MaHoSo,TieuDe,…}]} → tạo phiếu + hồ sơ
          HUY {Phieu{SoPhieu,Ngay,SoQuyetDinh,GhiChu}, HoSoIds:[]} · MUON {Phieu{Ngay,NguoiMuonId,MucDich,HenTra}, HoSoIds:[]} · TRA {PhieuId, NgayTra}
   Quyền: BE xem = XEM, ghi = CAPNHAT màn «Hồ sơ dự án». */
CREATE OR ALTER PROCEDURE dbo.sp_HT_LuuTru
    @iUserName varchar(256), @iThaoTac varchar(20), @iJson nvarchar(max) = N'{}'
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @iJson = ISNULL(NULLIF(@iJson, N''), N'{}');
    DECLARE @tt varchar(20) = UPPER(ISNULL(@iThaoTac, 'TONG')), @Hom date = CAST(GETDATE() AS date),
            @Id uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS uniqueidentifier);

    IF @tt = 'TONG'
    BEGIN
        -- 0: đếm
        SELECT SoHoSo = (SELECT COUNT(*) FROM dbo.HT_LUUTRU_HOSO WHERE IsDeleted = 0 AND TrangThai <> 'DAHUY'),
               DangMuon = (SELECT COUNT(*) FROM dbo.HT_LUUTRU_HOSO WHERE IsDeleted = 0 AND TrangThai = 'MUON'),
               QuaHanTra = (SELECT COUNT(DISTINCT d.HoSoId) FROM dbo.HT_LUUTRU_PHIEU p JOIN dbo.HT_LUUTRU_PHIEU_DONG d ON d.PhieuId = p.Id
                            WHERE p.IsDeleted = 0 AND p.Loai = 'MUON' AND p.NgayTra IS NULL AND p.HenTra < @Hom),
               HetHan = (SELECT COUNT(*) FROM dbo.HT_LUUTRU_HOSO WHERE IsDeleted = 0 AND TrangThai = 'LUU' AND ThoiHanNam IS NOT NULL
                         AND DATEADD(YEAR, ThoiHanNam, ISNULL(DenNgay, ISNULL(NgayNop, CAST(NgayTao AS date)))) < @Hom),
               DaHuy = (SELECT COUNT(*) FROM dbo.HT_LUUTRU_HOSO WHERE IsDeleted = 0 AND TrangThai = 'DAHUY'),
               SoPhong = (SELECT COUNT(*) FROM dbo.HT_LUUTRU_PHONG WHERE IsDeleted = 0),
               SoTo = (SELECT ISNULL(SUM(SoTo), 0) FROM dbo.HT_LUUTRU_HOSO WHERE IsDeleted = 0 AND TrangThai <> 'DAHUY');
        -- 1: phông
        SELECT Id = CAST(p.Id AS varchar(36)), p.Ma, p.Ten, p.ThoiGianTu, p.ThoiGianDen, p.MoTa,
               SoHoSo = (SELECT COUNT(*) FROM dbo.HT_LUUTRU_HOSO h WHERE h.PhongId = p.Id AND h.IsDeleted = 0 AND h.TrangThai <> 'DAHUY')
        FROM dbo.HT_LUUTRU_PHONG p WHERE p.IsDeleted = 0 ORDER BY p.Ma;
        -- 2: kho › giá › hộp (cây phẳng, có đường dẫn)
        ;WITH c AS (
            SELECT k.Id, k.ChaId, k.Loai, k.Ma, k.Ten, k.SucChua, k.GhiChu, CAST(k.Ma AS nvarchar(400)) DuongDan, 0 Cap
            FROM dbo.HT_LUUTRU_KHO k WHERE k.IsDeleted = 0 AND k.ChaId IS NULL
            UNION ALL
            SELECT k.Id, k.ChaId, k.Loai, k.Ma, k.Ten, k.SucChua, k.GhiChu, CAST(c.DuongDan + N' › ' + k.Ma AS nvarchar(400)), c.Cap + 1
            FROM dbo.HT_LUUTRU_KHO k JOIN c ON k.ChaId = c.Id WHERE k.IsDeleted = 0 AND c.Cap < 5)
        SELECT Id = CAST(c.Id AS varchar(36)), ChaId = CAST(c.ChaId AS varchar(36)), c.Loai, c.Ma, c.Ten, c.SucChua, c.GhiChu, c.DuongDan, c.Cap,
               SoHoSo = (SELECT COUNT(*) FROM dbo.HT_LUUTRU_HOSO h WHERE h.ViTriId = c.Id AND h.IsDeleted = 0 AND h.TrangThai <> 'DAHUY')
        FROM c ORDER BY c.DuongDan;
        RETURN;
    END

    IF @tt = 'HOSO'
    BEGIN
        DECLARE @Ph uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.PhongId') AS uniqueidentifier),
                @Vt uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.ViTriId') AS uniqueidentifier),
                @Tg varchar(10) = NULLIF(JSON_VALUE(@iJson, '$.TrangThai'), ''),
                @Hh bit = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.HetHan') AS bit), 0),
                @Q nvarchar(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.TextSearch'))), N'');
        SELECT TOP 3000 Id = CAST(h.Id AS varchar(36)), h.MaHoSo, h.TieuDe, h.TuNgay, h.DenNgay, h.SoTo, h.ThoiHanNam, h.NgayNop, h.TrangThai, h.GhiChu,
               h.NguonLoai, NguonId = CAST(h.NguonId AS varchar(36)), PhongId = CAST(h.PhongId AS varchar(36)), Phong = p.Ten,
               ViTriId = CAST(h.ViTriId AS varchar(36)), ViTri = ISNULL(k2.Ma + N' › ', N'') + ISNULL(k1.Ma + N' › ', N'') + k.Ma,   -- kho › giá › hộp DuAnId = CAST(h.DuAnId AS varchar(36)), da.MaDuAn, da.TenDuAn,
               HanBaoQuan = CASE WHEN h.ThoiHanNam IS NULL THEN NULL ELSE DATEADD(YEAR, h.ThoiHanNam, ISNULL(h.DenNgay, ISNULL(h.NgayNop, CAST(h.NgayTao AS date)))) END,
               NguoiMuon = (SELECT TOP 1 NULLIF(LTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N'')), N'') FROM dbo.HT_LUUTRU_PHIEU_DONG d JOIN dbo.HT_LUUTRU_PHIEU pm ON pm.Id = d.PhieuId
                            LEFT JOIN dbo.TAIKHOAN t ON t.Id = pm.NguoiMuonId WHERE d.HoSoId = h.Id AND pm.Loai = 'MUON' AND pm.NgayTra IS NULL AND pm.IsDeleted = 0 ORDER BY pm.Ngay DESC),
               HenTra = (SELECT TOP 1 pm.HenTra FROM dbo.HT_LUUTRU_PHIEU_DONG d JOIN dbo.HT_LUUTRU_PHIEU pm ON pm.Id = d.PhieuId
                         WHERE d.HoSoId = h.Id AND pm.Loai = 'MUON' AND pm.NgayTra IS NULL AND pm.IsDeleted = 0 ORDER BY pm.Ngay DESC)
        INTO #H
        FROM dbo.HT_LUUTRU_HOSO h
        LEFT JOIN dbo.HT_LUUTRU_PHONG p ON p.Id = h.PhongId
        LEFT JOIN dbo.HT_LUUTRU_KHO k ON k.Id = h.ViTriId
        LEFT JOIN dbo.HT_LUUTRU_KHO k1 ON k1.Id = k.ChaId
        LEFT JOIN dbo.HT_LUUTRU_KHO k2 ON k2.Id = k1.ChaId
        LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = h.DuAnId
        WHERE h.IsDeleted = 0 AND (@Ph IS NULL OR h.PhongId = @Ph)
          AND (@Vt IS NULL OR h.ViTriId = @Vt OR h.ViTriId IN (SELECT Id FROM dbo.HT_LUUTRU_KHO WHERE ChaId = @Vt OR ChaId IN (SELECT Id FROM dbo.HT_LUUTRU_KHO WHERE ChaId = @Vt)))
          AND (@Tg IS NULL OR h.TrangThai = @Tg OR (@Tg = 'CON' AND h.TrangThai <> 'DAHUY'))
          AND (@Q IS NULL OR REPLACE(CONCAT(h.MaHoSo, N' ', h.TieuDe, N' ', p.Ten, N' ', da.MaDuAn, N' ', da.TenDuAn, N' ', h.GhiChu) COLLATE Latin1_General_CI_AI, N'đ', N'd')
                             LIKE N'%' + REPLACE(@Q COLLATE Latin1_General_CI_AI, N'đ', N'd') + N'%')
        ORDER BY h.NgayNop DESC, h.MaHoSo;
        SELECT * FROM #H WHERE @Hh = 0 OR (TrangThai = 'LUU' AND HanBaoQuan < @Hom) ORDER BY CASE WHEN @Hh = 1 THEN HanBaoQuan END, NgayNop DESC, MaHoSo;
        RETURN;
    END

    IF @tt = 'PHIEU'
    BEGIN
        DECLARE @Lp varchar(10) = NULLIF(JSON_VALUE(@iJson, '$.Loai'), '');
        SELECT TOP 1000 Id = CAST(p.Id AS varchar(36)), p.Loai, p.SoPhieu, p.Ngay, p.BenGiao, p.BenNhan, p.MucDich, p.HenTra, p.NgayTra, p.SoQuyetDinh, p.GhiChu, p.NguoiTao,
               NguoiMuon = NULLIF(LTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N'')), N''),
               SoHoSo = (SELECT COUNT(*) FROM dbo.HT_LUUTRU_PHIEU_DONG d WHERE d.PhieuId = p.Id),
               HoSo = STUFF((SELECT TOP 20 N'; ' + h.MaHoSo FROM dbo.HT_LUUTRU_PHIEU_DONG d JOIN dbo.HT_LUUTRU_HOSO h ON h.Id = d.HoSoId WHERE d.PhieuId = p.Id ORDER BY h.MaHoSo FOR XML PATH('')), 1, 2, ''),
               QuaHan = CAST(CASE WHEN p.Loai = 'MUON' AND p.NgayTra IS NULL AND p.HenTra < @Hom THEN 1 ELSE 0 END AS bit)
        FROM dbo.HT_LUUTRU_PHIEU p LEFT JOIN dbo.TAIKHOAN t ON t.Id = p.NguoiMuonId
        WHERE p.IsDeleted = 0 AND (@Lp IS NULL OR p.Loai = @Lp)
        ORDER BY CASE WHEN p.Loai = 'MUON' AND p.NgayTra IS NULL THEN 0 ELSE 1 END, p.Ngay DESC, p.NgayTao DESC;
        RETURN;
    END

    IF @tt = 'NGUON'   -- hồ sơ của dự án (Hồ sơ chung) chưa đưa vào lưu trữ → chọn để giao nộp
    BEGIN
        DECLARE @Da uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS uniqueidentifier);
        IF @Da IS NULL BEGIN SELECT TOP 0 1 x; RETURN; END
        CREATE TABLE #N (NguonLoai varchar(20), TenNguon nvarchar(60), NguonId uniqueidentifier, SoKyHieu nvarchar(200), Ngay date, NoiDung nvarchar(max), Loai nvarchar(200), NoiBanHanh nvarchar(500), SoTep int, Url nvarchar(1000), DaDung bit);
        INSERT #N EXEC dbo.sp_DUAN_HSQT_NguonVanBan @iUserName, @Da;
        SELECT n.NguonLoai, n.TenNguon, NguonId = CAST(n.NguonId AS varchar(36)), n.SoKyHieu, n.Ngay, n.NoiDung, n.Loai, n.SoTep,
               DaLuu = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.HT_LUUTRU_HOSO h WHERE h.NguonId = n.NguonId AND h.IsDeleted = 0) THEN 1 ELSE 0 END AS bit)
        FROM #N n ORDER BY n.Ngay DESC;
        RETURN;
    END

    /* ================= GHI ================= */
    IF @tt = 'KHO_LUU'
    BEGIN
        DECLARE @kLoai varchar(5) = UPPER(ISNULL(JSON_VALUE(@iJson, '$.Loai'), 'KHO')), @kCha uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.ChaId') AS uniqueidentifier),
                @kMa nvarchar(50) = LTRIM(RTRIM(JSON_VALUE(@iJson, '$.Ma'))), @kTen nvarchar(300) = LTRIM(RTRIM(JSON_VALUE(@iJson, '$.Ten')));
        IF @kLoai NOT IN ('KHO', 'GIA', 'HOP') THROW 51601, N'Loại vị trí không hợp lệ (kho / giá / hộp).', 1;
        IF ISNULL(@kMa, N'') = N'' OR ISNULL(@kTen, N'') = N'' THROW 51602, N'Nhập mã và tên vị trí.', 1;
        IF @kLoai <> 'KHO' AND NOT EXISTS (SELECT 1 FROM dbo.HT_LUUTRU_KHO WHERE Id = @kCha AND IsDeleted = 0 AND Loai = CASE @kLoai WHEN 'GIA' THEN 'KHO' ELSE 'GIA' END)
            THROW 51603, N'Giá phải thuộc một kho, hộp phải thuộc một giá.', 1;
        IF @Id IS NULL
        BEGIN
            SET @Id = NEWID();
            INSERT dbo.HT_LUUTRU_KHO (Id, ChaId, Loai, Ma, Ten, SucChua, GhiChu, NguoiTao)
            VALUES (@Id, CASE WHEN @kLoai = 'KHO' THEN NULL ELSE @kCha END, @kLoai, @kMa, @kTen, TRY_CAST(JSON_VALUE(@iJson, '$.SucChua') AS int), JSON_VALUE(@iJson, '$.GhiChu'), @iUserName);
        END
        ELSE UPDATE dbo.HT_LUUTRU_KHO SET Ma = @kMa, Ten = @kTen, SucChua = TRY_CAST(JSON_VALUE(@iJson, '$.SucChua') AS int), GhiChu = JSON_VALUE(@iJson, '$.GhiChu'),
                    NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @Id AND IsDeleted = 0;
        SELECT Id = CAST(@Id AS varchar(36)); RETURN;
    END
    IF @tt = 'KHO_XOA'
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.HT_LUUTRU_KHO WHERE ChaId = @Id AND IsDeleted = 0) THROW 51604, N'Vị trí còn giá / hộp bên trong — xoá các vị trí con trước.', 1;
        IF EXISTS (SELECT 1 FROM dbo.HT_LUUTRU_HOSO WHERE ViTriId = @Id AND IsDeleted = 0 AND TrangThai <> 'DAHUY') THROW 51605, N'Vị trí còn hồ sơ — chuyển hồ sơ sang vị trí khác trước.', 1;
        UPDATE dbo.HT_LUUTRU_KHO SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @Id;
        SELECT Id = CAST(@Id AS varchar(36)); RETURN;
    END
    IF @tt = 'PHONG_LUU'
    BEGIN
        DECLARE @pMa nvarchar(50) = LTRIM(RTRIM(JSON_VALUE(@iJson, '$.Ma'))), @pTen nvarchar(300) = LTRIM(RTRIM(JSON_VALUE(@iJson, '$.Ten')));
        IF ISNULL(@pMa, N'') = N'' OR ISNULL(@pTen, N'') = N'' THROW 51606, N'Nhập mã và tên phông.', 1;
        IF EXISTS (SELECT 1 FROM dbo.HT_LUUTRU_PHONG WHERE Ma = @pMa AND IsDeleted = 0 AND (@Id IS NULL OR Id <> @Id)) THROW 51607, N'Mã phông đã có.', 1;
        IF @Id IS NULL
        BEGIN
            SET @Id = NEWID();
            INSERT dbo.HT_LUUTRU_PHONG (Id, Ma, Ten, ThoiGianTu, ThoiGianDen, MoTa, NguoiTao)
            VALUES (@Id, @pMa, @pTen, TRY_CAST(JSON_VALUE(@iJson, '$.ThoiGianTu') AS int), TRY_CAST(JSON_VALUE(@iJson, '$.ThoiGianDen') AS int), JSON_VALUE(@iJson, '$.MoTa'), @iUserName);
        END
        ELSE UPDATE dbo.HT_LUUTRU_PHONG SET Ma = @pMa, Ten = @pTen, ThoiGianTu = TRY_CAST(JSON_VALUE(@iJson, '$.ThoiGianTu') AS int), ThoiGianDen = TRY_CAST(JSON_VALUE(@iJson, '$.ThoiGianDen') AS int),
                    MoTa = JSON_VALUE(@iJson, '$.MoTa'), NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @Id AND IsDeleted = 0;
        SELECT Id = CAST(@Id AS varchar(36)); RETURN;
    END
    IF @tt = 'PHONG_XOA'
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.HT_LUUTRU_HOSO WHERE PhongId = @Id AND IsDeleted = 0 AND TrangThai <> 'DAHUY') THROW 51608, N'Phông còn hồ sơ — không xoá được.', 1;
        UPDATE dbo.HT_LUUTRU_PHONG SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @Id;
        SELECT Id = CAST(@Id AS varchar(36)); RETURN;
    END
    IF @tt = 'HOSO_LUU'
    BEGIN
        DECLARE @hMa nvarchar(100) = LTRIM(RTRIM(JSON_VALUE(@iJson, '$.MaHoSo'))), @hTd nvarchar(1000) = LTRIM(RTRIM(JSON_VALUE(@iJson, '$.TieuDe')));
        IF ISNULL(@hMa, N'') = N'' OR ISNULL(@hTd, N'') = N'' THROW 51609, N'Nhập mã hồ sơ và tiêu đề.', 1;
        IF EXISTS (SELECT 1 FROM dbo.HT_LUUTRU_HOSO WHERE MaHoSo = @hMa AND IsDeleted = 0 AND (@Id IS NULL OR Id <> @Id)) THROW 51610, N'Mã hồ sơ đã có trong kho.', 1;
        IF @Id IS NULL THROW 51611, N'Hồ sơ mới vào kho qua «Giao nộp hồ sơ».', 1;
        UPDATE dbo.HT_LUUTRU_HOSO SET MaHoSo = @hMa, TieuDe = @hTd,
               PhongId = TRY_CAST(JSON_VALUE(@iJson, '$.PhongId') AS uniqueidentifier), ViTriId = TRY_CAST(JSON_VALUE(@iJson, '$.ViTriId') AS uniqueidentifier),
               TuNgay = TRY_CAST(JSON_VALUE(@iJson, '$.TuNgay') AS date), DenNgay = TRY_CAST(JSON_VALUE(@iJson, '$.DenNgay') AS date),
               SoTo = TRY_CAST(JSON_VALUE(@iJson, '$.SoTo') AS int), ThoiHanNam = NULLIF(TRY_CAST(REPLACE(UPPER(JSON_VALUE(@iJson, '$.ThoiHanNam')), 'VV', '0') AS int), 0),
               GhiChu = JSON_VALUE(@iJson, '$.GhiChu'), NgaySua = GETDATE(), NguoiSua = @iUserName
        WHERE Id = @Id AND IsDeleted = 0 AND TrangThai <> 'DAHUY';
        IF @@ROWCOUNT = 0 THROW 51612, N'Hồ sơ không còn / đã huỷ.', 1;
        SELECT Id = CAST(@Id AS varchar(36)); RETURN;
    END
    IF @tt = 'HOSO_XOA'   -- chỉ xoá hồ sơ nhập nhầm (chưa có phiếu mượn / huỷ)
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.HT_LUUTRU_PHIEU_DONG d JOIN dbo.HT_LUUTRU_PHIEU p ON p.Id = d.PhieuId WHERE d.HoSoId = @Id AND p.Loai IN ('MUON', 'HUY') AND p.IsDeleted = 0)
            THROW 51613, N'Hồ sơ đã có phiếu mượn / huỷ — không xoá được (giữ dấu vết).', 1;
        UPDATE dbo.HT_LUUTRU_HOSO SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @Id;
        SELECT Id = CAST(@Id AS varchar(36)); RETURN;
    END

    IF @tt IN ('GIAONOP', 'HUY', 'MUON')
    BEGIN
        DECLARE @P uniqueidentifier = NEWID(), @Ngay date = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Phieu.Ngay') AS date), @Hom),
                @So nvarchar(100) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.Phieu.SoPhieu'))), N'');
        IF @So IS NULL SET @So = CASE @tt WHEN 'GIAONOP' THEN N'GN' WHEN 'HUY' THEN N'HUY' ELSE N'MUON' END + N'-' + FORMAT(@Ngay, 'yyyyMMdd') + N'-'
                                  + CAST((SELECT COUNT(*) + 1 FROM dbo.HT_LUUTRU_PHIEU WHERE Loai = @tt AND Ngay = @Ngay) AS nvarchar(5));
        BEGIN TRAN;
        INSERT dbo.HT_LUUTRU_PHIEU (Id, Loai, SoPhieu, Ngay, BenGiao, BenNhan, NguoiMuonId, MucDich, HenTra, SoQuyetDinh, GhiChu, NguoiTao)
        VALUES (@P, @tt, @So, @Ngay, JSON_VALUE(@iJson, '$.Phieu.BenGiao'), JSON_VALUE(@iJson, '$.Phieu.BenNhan'),
                TRY_CAST(JSON_VALUE(@iJson, '$.Phieu.NguoiMuonId') AS uniqueidentifier), JSON_VALUE(@iJson, '$.Phieu.MucDich'),
                TRY_CAST(JSON_VALUE(@iJson, '$.Phieu.HenTra') AS date), JSON_VALUE(@iJson, '$.Phieu.SoQuyetDinh'), JSON_VALUE(@iJson, '$.Phieu.GhiChu'), @iUserName);

        IF @tt = 'GIAONOP'
        BEGIN
            DECLARE @gPh uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.PhongId') AS uniqueidentifier), @gVt uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.ViTriId') AS uniqueidentifier),
                    @gTh int = NULLIF(TRY_CAST(REPLACE(UPPER(JSON_VALUE(@iJson, '$.ThoiHanNam')), 'VV', '0') AS int), 0) /* 0 / VV = vĩnh viễn */, @gDa uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS uniqueidentifier);
            CREATE TABLE #G (Id uniqueidentifier, MaHoSo nvarchar(100), TieuDe nvarchar(1000), TuNgay date, DenNgay date, SoTo int, ThoiHanNam int, NguonLoai varchar(20), NguonId uniqueidentifier, DuAnId uniqueidentifier);
            INSERT #G SELECT NEWID(), LTRIM(RTRIM(j.MaHoSo)), LTRIM(RTRIM(j.TieuDe)), TRY_CAST(j.TuNgay AS date), TRY_CAST(j.DenNgay AS date), TRY_CAST(j.SoTo AS int),
                             CASE WHEN UPPER(LTRIM(j.ThoiHanNam)) IN ('0', 'VV') THEN NULL ELSE ISNULL(TRY_CAST(j.ThoiHanNam AS int), @gTh) END /* dòng ghi 0 / VV = vĩnh viễn, trống = theo phiếu */, NULLIF(j.NguonLoai, ''), TRY_CAST(j.NguonId AS uniqueidentifier), ISNULL(TRY_CAST(j.DuAnId AS uniqueidentifier), @gDa)
            FROM OPENJSON(@iJson, '$.HoSo') WITH (MaHoSo nvarchar(100), TieuDe nvarchar(1000), TuNgay varchar(30), DenNgay varchar(30), SoTo varchar(20), ThoiHanNam varchar(10),
                                                   NguonLoai varchar(20), NguonId varchar(40), DuAnId varchar(40)) j;
            -- mã trống → tự sinh theo phông + số thứ tự
            UPDATE g SET MaHoSo = ISNULL((SELECT Ma FROM dbo.HT_LUUTRU_PHONG WHERE Id = @gPh), N'HS') + N'.' + FORMAT(@Ngay, 'yyyy') + N'.' +
                                  RIGHT(N'0000' + CAST((SELECT COUNT(*) FROM dbo.HT_LUUTRU_HOSO) + x.rn AS nvarchar(10)), 4)
            FROM #G g JOIN (SELECT Id, ROW_NUMBER() OVER (ORDER BY TieuDe) rn FROM #G WHERE ISNULL(MaHoSo, N'') = N'') x ON x.Id = g.Id;
            IF NOT EXISTS (SELECT 1 FROM #G) THROW 51614, N'Chọn ít nhất một hồ sơ để giao nộp.', 1;
            IF EXISTS (SELECT 1 FROM #G WHERE ISNULL(TieuDe, N'') = N'') THROW 51615, N'Mỗi hồ sơ cần tiêu đề.', 1;
            IF EXISTS (SELECT MaHoSo FROM #G GROUP BY MaHoSo HAVING COUNT(*) > 1) OR EXISTS (SELECT 1 FROM #G g JOIN dbo.HT_LUUTRU_HOSO h ON h.MaHoSo = g.MaHoSo AND h.IsDeleted = 0)
                THROW 51616, N'Mã hồ sơ bị trùng với hồ sơ đã có trong kho.', 1;
            IF EXISTS (SELECT 1 FROM #G g JOIN dbo.HT_LUUTRU_HOSO h ON h.NguonId = g.NguonId AND h.IsDeleted = 0 WHERE g.NguonId IS NOT NULL)
                THROW 51617, N'Có hồ sơ đã được giao nộp vào kho trước đó.', 1;
            INSERT dbo.HT_LUUTRU_HOSO (Id, PhongId, ViTriId, DuAnId, NguonLoai, NguonId, MaHoSo, TieuDe, TuNgay, DenNgay, SoTo, ThoiHanNam, NgayNop, TrangThai, NguoiTao)
            SELECT Id, @gPh, @gVt, DuAnId, NguonLoai, NguonId, MaHoSo, TieuDe, TuNgay, DenNgay, SoTo, ThoiHanNam, @Ngay, 'LUU', @iUserName FROM #G;
            INSERT dbo.HT_LUUTRU_PHIEU_DONG (PhieuId, HoSoId, TrangThaiTruoc) SELECT @P, Id, NULL FROM #G;
        END
        ELSE
        BEGIN
            CREATE TABLE #S (HoSoId uniqueidentifier PRIMARY KEY);
            INSERT #S SELECT DISTINCT TRY_CAST(value AS uniqueidentifier) FROM OPENJSON(@iJson, '$.HoSoIds') WHERE TRY_CAST(value AS uniqueidentifier) IS NOT NULL;
            IF NOT EXISTS (SELECT 1 FROM #S) THROW 51618, N'Chọn ít nhất một hồ sơ.', 1;
            IF EXISTS (SELECT 1 FROM #S s LEFT JOIN dbo.HT_LUUTRU_HOSO h ON h.Id = s.HoSoId AND h.IsDeleted = 0 WHERE h.Id IS NULL OR h.TrangThai <> 'LUU')
                THROW 51619, N'Chỉ chọn hồ sơ đang lưu trong kho (không đang mượn / đã huỷ).', 1;
            IF @tt = 'MUON' AND TRY_CAST(JSON_VALUE(@iJson, '$.Phieu.NguoiMuonId') AS uniqueidentifier) IS NULL THROW 51620, N'Chọn người mượn.', 1;
            IF @tt = 'HUY' AND EXISTS (SELECT 1 FROM #S s JOIN dbo.HT_LUUTRU_HOSO h ON h.Id = s.HoSoId WHERE h.ThoiHanNam IS NULL)
                THROW 51621, N'Hồ sơ bảo quản vĩnh viễn không được huỷ.', 1;
            INSERT dbo.HT_LUUTRU_PHIEU_DONG (PhieuId, HoSoId, TrangThaiTruoc) SELECT @P, s.HoSoId, h.TrangThai FROM #S s JOIN dbo.HT_LUUTRU_HOSO h ON h.Id = s.HoSoId;
            UPDATE h SET TrangThai = CASE @tt WHEN 'HUY' THEN 'DAHUY' ELSE 'MUON' END, NgaySua = GETDATE(), NguoiSua = @iUserName
            FROM dbo.HT_LUUTRU_HOSO h JOIN #S s ON s.HoSoId = h.Id;
        END
        COMMIT;
        SELECT Id = CAST(@P AS varchar(36)), SoPhieu = @So, SoHoSo = (SELECT COUNT(*) FROM dbo.HT_LUUTRU_PHIEU_DONG WHERE PhieuId = @P);
        RETURN;
    END

    IF @tt = 'TRA'
    BEGIN
        DECLARE @Pt uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.PhieuId') AS uniqueidentifier);
        IF NOT EXISTS (SELECT 1 FROM dbo.HT_LUUTRU_PHIEU WHERE Id = @Pt AND Loai = 'MUON' AND NgayTra IS NULL AND IsDeleted = 0) THROW 51622, N'Phiếu mượn không còn / đã trả.', 1;
        BEGIN TRAN;
        UPDATE dbo.HT_LUUTRU_PHIEU SET NgayTra = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.NgayTra') AS date), @Hom), NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @Pt;
        UPDATE h SET TrangThai = 'LUU', NgaySua = GETDATE(), NguoiSua = @iUserName
        FROM dbo.HT_LUUTRU_HOSO h JOIN dbo.HT_LUUTRU_PHIEU_DONG d ON d.HoSoId = h.Id AND d.PhieuId = @Pt WHERE h.TrangThai = 'MUON';
        COMMIT;
        SELECT Id = CAST(@Pt AS varchar(36)); RETURN;
    END

    ;THROW 51600, N'Thao tác không hợp lệ.', 1;
END
GO
