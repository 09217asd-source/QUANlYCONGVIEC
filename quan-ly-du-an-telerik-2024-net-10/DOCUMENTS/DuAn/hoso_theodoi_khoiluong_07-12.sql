/* =====================================================================================
   07/12/2026 — HỒ SƠ DỰ ÁN: THEO DÕI + KHỐI LƯỢNG LƯU TRỮ THEO ĐỊA BÀN (hình Drive Smartbee — tab «Hồ sơ» Xem dự án)
   (1) Theo dõi từng giấy tờ của bộ hồ sơ dự án: loại hồ sơ, số / ngày văn bản, NGƯỜI THỰC HIỆN (TAIKHOAN.Id), HẠN hoàn thành, TRẠNG THÁI
       (DTH đang thực hiện · CBS cần bổ sung · CD chờ duyệt · HT hoàn thành; «Quá hạn» = tự tính khi chưa HT mà quá hạn), ghi chú.
       Khoá giấy tờ = KhoaMuc (BieuMauId của bộ hồ sơ, giấy tờ tự thêm thì 'T:' + tên) — không đổi bảng hồ sơ cũ.
       Phân công hàng loạt / cập nhật trạng thái hàng loạt / import Excel đều qua thao tác LUU (chỉ ghi các trường trong «Truong»).
       Mỗi lần ghi lưu lịch sử DUAN_HOSO_THEODOI_LS (trước/sau, ai, khi, lô) → PHUCHOI theo lần.
   (2) Khối lượng lưu trữ theo địa bàn (mét giá): Phụ lục điều chỉnh · Kiểm tra trước đây · Kiểm tra mới nhất · Vĩnh viễn · Có thời hạn · Hồ sơ loại;
       «Còn lại», tổng cộng, tỷ lệ, quy đổi hộp (HopMoiMet) và «dự kiến số hoá» (TyLeSoHoa × Có thời hạn) do màn tính.
   Quyền: BE xét (không tạo quyền mới) — đọc = Xem «Hồ sơ dự án» hoặc «Theo dõi dự án»; ghi = Cập nhật một trong hai.
   Chạy giống hệt DEV và PROD, idempotent. Bảng MỚI, không đụng bảng cũ. Không xoá cứng (khối lượng: IsDeleted).
   Đã chạy: DEV 07/12/2026 · PROD 07/12/2026 (md5 sp 365252861E447FE8C5A27DB5BAFE93F2 khớp DEV; 4 bảng)
   Phục hồi: DROP PROCEDURE dbo.sp_DUAN_HoSo_TheoDoi; (bảng mới để nguyên, không ảnh hưởng chức năng cũ)
   ===================================================================================== */
IF OBJECT_ID('dbo.DUAN_HOSO_THEODOI') IS NULL
CREATE TABLE dbo.DUAN_HOSO_THEODOI (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_HOSO_THEODOI PRIMARY KEY DEFAULT NEWID(),
    DuAnId UNIQUEIDENTIFIER NOT NULL, KhoaMuc NVARCHAR(450) NOT NULL, TenMuc NVARCHAR(500) NULL,
    LoaiHoSo NVARCHAR(200) NULL, SoVanBan NVARCHAR(100) NULL, NgayVanBan DATE NULL,
    NguoiThucHienId UNIQUEIDENTIFIER NULL, HanHoanThanh DATE NULL, TrangThai VARCHAR(5) NULL, GhiChu NVARCHAR(1000) NULL,
    NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NguoiTao VARCHAR(256) NULL, NgaySua DATETIME NULL, NguoiSua VARCHAR(256) NULL
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_DUAN_HOSO_THEODOI_Muc' AND object_id = OBJECT_ID('dbo.DUAN_HOSO_THEODOI'))
    CREATE UNIQUE INDEX UX_DUAN_HOSO_THEODOI_Muc ON dbo.DUAN_HOSO_THEODOI (DuAnId, KhoaMuc);
GO
IF OBJECT_ID('dbo.DUAN_HOSO_THEODOI_LS') IS NULL
CREATE TABLE dbo.DUAN_HOSO_THEODOI_LS (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_HOSO_THEODOI_LS PRIMARY KEY DEFAULT NEWID(),
    Lo UNIQUEIDENTIFIER NOT NULL, DuAnId UNIQUEIDENTIFIER NOT NULL, KhoaMuc NVARCHAR(450) NOT NULL, TenMuc NVARCHAR(500) NULL,
    Truoc NVARCHAR(MAX) NULL, Sau NVARCHAR(MAX) NULL, ThaoTac NVARCHAR(100) NULL, Nguoi VARCHAR(256) NULL, Ngay DATETIME NOT NULL DEFAULT GETDATE()
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_HOSO_THEODOI_LS_DuAn' AND object_id = OBJECT_ID('dbo.DUAN_HOSO_THEODOI_LS'))
    CREATE INDEX IX_DUAN_HOSO_THEODOI_LS_DuAn ON dbo.DUAN_HOSO_THEODOI_LS (DuAnId, Ngay DESC);
GO
IF OBJECT_ID('dbo.DUAN_HOSO_KHOILUONG') IS NULL
CREATE TABLE dbo.DUAN_HOSO_KHOILUONG (   -- khối lượng lưu trữ theo địa bàn (mét giá)
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_HOSO_KHOILUONG PRIMARY KEY DEFAULT NEWID(),
    DuAnId UNIQUEIDENTIFIER NOT NULL, ThuTu INT NOT NULL DEFAULT 0, DiaBan NVARCHAR(300) NOT NULL,
    PhuLucDieuChinh DECIMAL(18,2) NULL, KiemTraTruoc DECIMAL(18,2) NULL, KiemTraMoi DECIMAL(18,2) NULL,
    VinhVien DECIMAL(18,2) NULL, CoThoiHan DECIMAL(18,2) NULL, HoSoLoai DECIMAL(18,2) NULL, GhiChu NVARCHAR(500) NULL,
    NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NguoiTao VARCHAR(256) NULL, NgaySua DATETIME NULL, NguoiSua VARCHAR(256) NULL, IsDeleted BIT NOT NULL DEFAULT 0
);
GO
IF OBJECT_ID('dbo.DUAN_HOSO_KHOILUONG_CH') IS NULL
CREATE TABLE dbo.DUAN_HOSO_KHOILUONG_CH (   -- cấu hình khối lượng theo dự án
    DuAnId UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_HOSO_KHOILUONG_CH PRIMARY KEY,
    HopMoiMet DECIMAL(9,2) NOT NULL DEFAULT 10, TyLeSoHoa DECIMAL(5,2) NOT NULL DEFAULT 80, GhiChu NVARCHAR(2000) NULL,
    NgaySua DATETIME NULL, NguoiSua VARCHAR(256) NULL
);
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_HoSo_TheoDoi
    @iUserName varchar(256), @iThaoTac varchar(20), @iJson nvarchar(max) = N'{}'
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @iJson = ISNULL(NULLIF(@iJson, N''), N'{}');
    DECLARE @tt varchar(20) = UPPER(ISNULL(@iThaoTac, 'DS')), @Hom date = CAST(GETDATE() AS date),
            @DuAn uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS uniqueidentifier);
    IF @DuAn IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAn AND ISNULL(IsDeleted, 0) = 0)
        THROW 52301, N'Không tìm thấy dự án.', 1;

    IF @tt = 'DS'
    BEGIN
        -- 0: theo dõi từng giấy tờ
        SELECT Id = CAST(t.Id AS varchar(36)), t.KhoaMuc, t.TenMuc, t.LoaiHoSo, t.SoVanBan, t.NgayVanBan,
               NguoiThucHienId = CAST(t.NguoiThucHienId AS varchar(36)),
               NguoiThucHien = NULLIF(LTRIM(ISNULL(k.HoLot, N'') + N' ' + ISNULL(k.Ten, N'')), N''), AnhDaiDien = k.AnhDaiDien,
               t.HanHoanThanh, t.TrangThai, QuaHan = CAST(CASE WHEN ISNULL(t.TrangThai, '') <> 'HT' AND t.HanHoanThanh < @Hom THEN 1 ELSE 0 END AS bit),
               t.GhiChu, t.NgayTao, t.NguoiTao, t.NgaySua, t.NguoiSua
        FROM dbo.DUAN_HOSO_THEODOI t LEFT JOIN dbo.TAIKHOAN k ON k.Id = t.NguoiThucHienId
        WHERE t.DuAnId = @DuAn;
        -- 1: người có thể giao (người phân công trong dự án trước, rồi tài khoản đang hoạt động)
        SELECT TOP 600 Id = CAST(k.Id AS varchar(36)), k.UserName, HoTen = NULLIF(LTRIM(ISNULL(k.HoLot, N'') + N' ' + ISNULL(k.Ten, N'')), N''), k.AnhDaiDien,
               TrongDuAn = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = @DuAn AND p.NhanSuId = k.Id AND ISNULL(p.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS bit)
        FROM dbo.TAIKHOAN k
        WHERE ISNULL(k.IsDeleted, 0) = 0 AND ISNULL(k.IsActived, 1) = 1
        ORDER BY TrongDuAn DESC, k.Ten, k.HoLot;
        -- 2: khối lượng lưu trữ theo địa bàn
        SELECT Id = CAST(Id AS varchar(36)), ThuTu, DiaBan, PhuLucDieuChinh, KiemTraTruoc, KiemTraMoi, VinhVien, CoThoiHan, HoSoLoai, GhiChu, NgaySua, NguoiSua
        FROM dbo.DUAN_HOSO_KHOILUONG WHERE DuAnId = @DuAn AND IsDeleted = 0 ORDER BY ThuTu, DiaBan;
        -- 3: cấu hình khối lượng
        SELECT HopMoiMet = ISNULL(c.HopMoiMet, 10), TyLeSoHoa = ISNULL(c.TyLeSoHoa, 80), GhiChu = c.GhiChu, c.NgaySua, c.NguoiSua
        FROM (SELECT 1 x) z LEFT JOIN dbo.DUAN_HOSO_KHOILUONG_CH c ON c.DuAnId = @DuAn;
        RETURN;
    END

    IF @tt = 'LS'
    BEGIN
        SELECT TOP 300 Id = CAST(Id AS varchar(36)), Lo = CAST(Lo AS varchar(36)), KhoaMuc, TenMuc, Truoc, Sau, ThaoTac, Nguoi, Ngay
        FROM dbo.DUAN_HOSO_THEODOI_LS
        WHERE DuAnId = @DuAn AND (JSON_VALUE(@iJson, '$.KhoaMuc') IS NULL OR KhoaMuc = JSON_VALUE(@iJson, '$.KhoaMuc'))
        ORDER BY Ngay DESC;
        RETURN;
    END

    IF @tt = 'LUU'
    BEGIN
        -- Truong: danh sách trường được ghi, ví dụ "NguoiThucHienId,HanHoanThanh" (phân công hàng loạt) / "TrangThai" (cập nhật trạng thái hàng loạt).
        DECLARE @Tr nvarchar(400) = N',' + REPLACE(ISNULL(JSON_VALUE(@iJson, '$.Truong'), N'LoaiHoSo,SoVanBan,NgayVanBan,NguoiThucHienId,HanHoanThanh,TrangThai,GhiChu'), N' ', N'') + N',',
                @Lo uniqueidentifier = NEWID(), @Ly nvarchar(100) = LEFT(ISNULL(NULLIF(JSON_VALUE(@iJson, '$.ThaoTac'), N''), N'Cập nhật'), 100);
        CREATE TABLE #D (KhoaMuc nvarchar(450) NOT NULL PRIMARY KEY, TenMuc nvarchar(500), LoaiHoSo nvarchar(200), SoVanBan nvarchar(100), NgayVanBan date,
                         NguoiThucHienId uniqueidentifier, HanHoanThanh date, TrangThai varchar(5), GhiChu nvarchar(1000));
        INSERT #D
        SELECT DISTINCT LEFT(LTRIM(RTRIM(j.KhoaMuc)), 450), NULLIF(LTRIM(RTRIM(j.TenMuc)), N''), NULLIF(LTRIM(RTRIM(j.LoaiHoSo)), N''), NULLIF(LTRIM(RTRIM(j.SoVanBan)), N''),
               TRY_CAST(NULLIF(j.NgayVanBan, N'') AS date), TRY_CAST(NULLIF(j.NguoiThucHienId, N'') AS uniqueidentifier), TRY_CAST(NULLIF(j.HanHoanThanh, N'') AS date),
               NULLIF(UPPER(LTRIM(RTRIM(j.TrangThai))), ''), NULLIF(LTRIM(RTRIM(j.GhiChu)), N'')
        FROM OPENJSON(@iJson, '$.Dong') WITH (KhoaMuc nvarchar(450), TenMuc nvarchar(500), LoaiHoSo nvarchar(200), SoVanBan nvarchar(100), NgayVanBan nvarchar(30),
             NguoiThucHienId nvarchar(40), HanHoanThanh nvarchar(30), TrangThai nvarchar(10), GhiChu nvarchar(1000)) j
        WHERE NULLIF(LTRIM(RTRIM(j.KhoaMuc)), N'') IS NOT NULL;
        IF NOT EXISTS (SELECT 1 FROM #D) THROW 52302, N'Chưa chọn hồ sơ nào.', 1;
        IF EXISTS (SELECT 1 FROM #D WHERE TrangThai IS NOT NULL AND TrangThai NOT IN ('DTH', 'CBS', 'CD', 'HT'))
            THROW 52303, N'Trạng thái không hợp lệ (Đang thực hiện / Cần bổ sung / Chờ duyệt / Hoàn thành).', 1;
        IF CHARINDEX(N',NguoiThucHienId,', @Tr) > 0 AND EXISTS (SELECT 1 FROM #D d WHERE d.NguoiThucHienId IS NOT NULL
               AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN k WHERE k.Id = d.NguoiThucHienId AND ISNULL(k.IsDeleted, 0) = 0))
            THROW 52304, N'Người thực hiện không tồn tại hoặc đã bị xoá.', 1;
        IF CHARINDEX(N',HanHoanThanh,', @Tr) > 0 AND CHARINDEX(N',NgayVanBan,', @Tr) > 0
           AND EXISTS (SELECT 1 FROM #D WHERE HanHoanThanh IS NOT NULL AND NgayVanBan IS NOT NULL AND HanHoanThanh < NgayVanBan)
            THROW 52305, N'Hạn hoàn thành không được trước ngày văn bản.', 1;

        BEGIN TRAN;
        INSERT dbo.DUAN_HOSO_THEODOI (DuAnId, KhoaMuc, TenMuc, NguoiTao)
        SELECT @DuAn, d.KhoaMuc, d.TenMuc, @iUserName FROM #D d
        WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_HOSO_THEODOI t WITH (UPDLOCK, HOLDLOCK) WHERE t.DuAnId = @DuAn AND t.KhoaMuc = d.KhoaMuc);

        SELECT t.Id, t.KhoaMuc, t.TenMuc,
               Truoc = (SELECT t.LoaiHoSo, t.SoVanBan, t.NgayVanBan, NguoiThucHienId = CAST(t.NguoiThucHienId AS varchar(36)), t.HanHoanThanh, t.TrangThai, t.GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)
        INTO #Tr FROM dbo.DUAN_HOSO_THEODOI t JOIN #D d ON d.KhoaMuc = t.KhoaMuc WHERE t.DuAnId = @DuAn;

        UPDATE t SET
            TenMuc = ISNULL(d.TenMuc, t.TenMuc),
            LoaiHoSo = CASE WHEN CHARINDEX(N',LoaiHoSo,', @Tr) > 0 THEN d.LoaiHoSo ELSE t.LoaiHoSo END,
            SoVanBan = CASE WHEN CHARINDEX(N',SoVanBan,', @Tr) > 0 THEN d.SoVanBan ELSE t.SoVanBan END,
            NgayVanBan = CASE WHEN CHARINDEX(N',NgayVanBan,', @Tr) > 0 THEN d.NgayVanBan ELSE t.NgayVanBan END,
            NguoiThucHienId = CASE WHEN CHARINDEX(N',NguoiThucHienId,', @Tr) > 0 THEN d.NguoiThucHienId ELSE t.NguoiThucHienId END,
            HanHoanThanh = CASE WHEN CHARINDEX(N',HanHoanThanh,', @Tr) > 0 THEN d.HanHoanThanh ELSE t.HanHoanThanh END,
            TrangThai = CASE WHEN CHARINDEX(N',TrangThai,', @Tr) > 0 THEN d.TrangThai ELSE t.TrangThai END,
            GhiChu = CASE WHEN CHARINDEX(N',GhiChu,', @Tr) > 0 THEN d.GhiChu ELSE t.GhiChu END,
            NgaySua = GETDATE(), NguoiSua = @iUserName
        FROM dbo.DUAN_HOSO_THEODOI t JOIN #D d ON d.KhoaMuc = t.KhoaMuc WHERE t.DuAnId = @DuAn;

        INSERT dbo.DUAN_HOSO_THEODOI_LS (Lo, DuAnId, KhoaMuc, TenMuc, Truoc, Sau, ThaoTac, Nguoi)
        SELECT @Lo, @DuAn, t.KhoaMuc, t.TenMuc, r.Truoc, s.Sau, @Ly, @iUserName
        FROM dbo.DUAN_HOSO_THEODOI t JOIN #Tr r ON r.Id = t.Id
        CROSS APPLY (SELECT Sau = (SELECT t.LoaiHoSo, t.SoVanBan, t.NgayVanBan, NguoiThucHienId = CAST(t.NguoiThucHienId AS varchar(36)), t.HanHoanThanh, t.TrangThai, t.GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) s
        WHERE ISNULL(r.Truoc, N'') <> ISNULL(s.Sau, N'');
        DECLARE @n int = @@ROWCOUNT;
        COMMIT;
        SELECT SoThayDoi = @n, Lo = CAST(@Lo AS varchar(36));
        RETURN;
    END

    IF @tt = 'PHUCHOI'   -- đưa các dòng của một lần ghi (Lo) về giá trị TRƯỚC lần đó; bản thân lần phục hồi cũng ghi lịch sử
    BEGIN
        DECLARE @LoPh uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.Lo') AS uniqueidentifier), @LoMoi uniqueidentifier = NEWID();
        IF @LoPh IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_HOSO_THEODOI_LS WHERE Lo = @LoPh AND DuAnId = @DuAn) THROW 52306, N'Không tìm thấy lần cập nhật cần phục hồi.', 1;
        BEGIN TRAN;
        SELECT t.Id, t.KhoaMuc, t.TenMuc, l.Truoc AS Ve,
               Hien = (SELECT t.LoaiHoSo, t.SoVanBan, t.NgayVanBan, NguoiThucHienId = CAST(t.NguoiThucHienId AS varchar(36)), t.HanHoanThanh, t.TrangThai, t.GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)
        INTO #P FROM dbo.DUAN_HOSO_THEODOI_LS l JOIN dbo.DUAN_HOSO_THEODOI t WITH (UPDLOCK) ON t.DuAnId = l.DuAnId AND t.KhoaMuc = l.KhoaMuc
        WHERE l.Lo = @LoPh AND l.DuAnId = @DuAn;
        UPDATE t SET LoaiHoSo = JSON_VALUE(p.Ve, '$.LoaiHoSo'), SoVanBan = JSON_VALUE(p.Ve, '$.SoVanBan'), NgayVanBan = TRY_CAST(JSON_VALUE(p.Ve, '$.NgayVanBan') AS date),
                     NguoiThucHienId = TRY_CAST(JSON_VALUE(p.Ve, '$.NguoiThucHienId') AS uniqueidentifier), HanHoanThanh = TRY_CAST(JSON_VALUE(p.Ve, '$.HanHoanThanh') AS date),
                     TrangThai = JSON_VALUE(p.Ve, '$.TrangThai'), GhiChu = JSON_VALUE(p.Ve, '$.GhiChu'), NgaySua = GETDATE(), NguoiSua = @iUserName
        FROM dbo.DUAN_HOSO_THEODOI t JOIN #P p ON p.Id = t.Id;
        INSERT dbo.DUAN_HOSO_THEODOI_LS (Lo, DuAnId, KhoaMuc, TenMuc, Truoc, Sau, ThaoTac, Nguoi)
        SELECT @LoMoi, @DuAn, p.KhoaMuc, p.TenMuc, p.Hien, p.Ve, N'Phục hồi', @iUserName FROM #P p WHERE ISNULL(p.Hien, N'') <> ISNULL(p.Ve, N'');
        DECLARE @np int = @@ROWCOUNT;
        COMMIT;
        SELECT SoThayDoi = @np, Lo = CAST(@LoMoi AS varchar(36));
        RETURN;
    END

    IF @tt = 'KL-LUU'   -- lưu cả bảng khối lượng của dự án (dòng không còn gửi lên = xoá mềm) + cấu hình
    BEGIN
        CREATE TABLE #K (Id uniqueidentifier NULL, ThuTu int, DiaBan nvarchar(300), PL decimal(18,2), KTT decimal(18,2), KTM decimal(18,2), VV decimal(18,2), CTH decimal(18,2), HSL decimal(18,2), GhiChu nvarchar(500));
        INSERT #K
        SELECT TRY_CAST(NULLIF(j.Id, N'') AS uniqueidentifier), ISNULL(j.ThuTu, 0), LEFT(LTRIM(RTRIM(j.DiaBan)), 300),
               TRY_CAST(j.PhuLucDieuChinh AS decimal(18,2)), TRY_CAST(j.KiemTraTruoc AS decimal(18,2)), TRY_CAST(j.KiemTraMoi AS decimal(18,2)),
               TRY_CAST(j.VinhVien AS decimal(18,2)), TRY_CAST(j.CoThoiHan AS decimal(18,2)), TRY_CAST(j.HoSoLoai AS decimal(18,2)), NULLIF(LTRIM(RTRIM(j.GhiChu)), N'')
        FROM OPENJSON(@iJson, '$.Dong') WITH (Id nvarchar(40), ThuTu int, DiaBan nvarchar(300), PhuLucDieuChinh nvarchar(40), KiemTraTruoc nvarchar(40), KiemTraMoi nvarchar(40),
             VinhVien nvarchar(40), CoThoiHan nvarchar(40), HoSoLoai nvarchar(40), GhiChu nvarchar(500)) j
        WHERE NULLIF(LTRIM(RTRIM(j.DiaBan)), N'') IS NOT NULL;
        IF EXISTS (SELECT 1 FROM #K WHERE PL < 0 OR KTT < 0 OR KTM < 0 OR VV < 0 OR CTH < 0 OR HSL < 0) THROW 52307, N'Khối lượng không được âm.', 1;
        IF EXISTS (SELECT DiaBan FROM #K GROUP BY DiaBan HAVING COUNT(*) > 1) THROW 52308, N'Trùng tên địa bàn.', 1;
        DECLARE @Hop decimal(9,2) = TRY_CAST(JSON_VALUE(@iJson, '$.CauHinh.HopMoiMet') AS decimal(9,2)), @Tl decimal(5,2) = TRY_CAST(JSON_VALUE(@iJson, '$.CauHinh.TyLeSoHoa') AS decimal(5,2));
        IF @Hop IS NOT NULL AND @Hop <= 0 THROW 52309, N'Số hộp / mét phải lớn hơn 0.', 1;
        IF @Tl IS NOT NULL AND (@Tl < 0 OR @Tl > 100) THROW 52310, N'Tỷ lệ số hoá phải từ 0 đến 100%.', 1;
        BEGIN TRAN;
        UPDATE k SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @iUserName
        FROM dbo.DUAN_HOSO_KHOILUONG k WHERE k.DuAnId = @DuAn AND k.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM #K x WHERE x.Id = k.Id);
        UPDATE k SET ThuTu = x.ThuTu, DiaBan = x.DiaBan, PhuLucDieuChinh = x.PL, KiemTraTruoc = x.KTT, KiemTraMoi = x.KTM, VinhVien = x.VV, CoThoiHan = x.CTH, HoSoLoai = x.HSL,
                     GhiChu = x.GhiChu, NgaySua = GETDATE(), NguoiSua = @iUserName
        FROM dbo.DUAN_HOSO_KHOILUONG k JOIN #K x ON x.Id = k.Id WHERE k.DuAnId = @DuAn AND k.IsDeleted = 0;
        INSERT dbo.DUAN_HOSO_KHOILUONG (DuAnId, ThuTu, DiaBan, PhuLucDieuChinh, KiemTraTruoc, KiemTraMoi, VinhVien, CoThoiHan, HoSoLoai, GhiChu, NguoiTao)
        SELECT @DuAn, x.ThuTu, x.DiaBan, x.PL, x.KTT, x.KTM, x.VV, x.CTH, x.HSL, x.GhiChu, @iUserName FROM #K x
        WHERE x.Id IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_HOSO_KHOILUONG k WHERE k.Id = x.Id AND k.DuAnId = @DuAn AND k.IsDeleted = 0);
        IF JSON_QUERY(@iJson, '$.CauHinh') IS NOT NULL
        BEGIN
            IF EXISTS (SELECT 1 FROM dbo.DUAN_HOSO_KHOILUONG_CH WITH (UPDLOCK, HOLDLOCK) WHERE DuAnId = @DuAn)
                UPDATE dbo.DUAN_HOSO_KHOILUONG_CH SET HopMoiMet = ISNULL(@Hop, HopMoiMet), TyLeSoHoa = ISNULL(@Tl, TyLeSoHoa),
                       GhiChu = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.CauHinh.GhiChu'))), N''), NgaySua = GETDATE(), NguoiSua = @iUserName WHERE DuAnId = @DuAn;
            ELSE
                INSERT dbo.DUAN_HOSO_KHOILUONG_CH (DuAnId, HopMoiMet, TyLeSoHoa, GhiChu, NgaySua, NguoiSua)
                VALUES (@DuAn, ISNULL(@Hop, 10), ISNULL(@Tl, 80), NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.CauHinh.GhiChu'))), N''), GETDATE(), @iUserName);
        END
        COMMIT;
        SELECT SoDong = (SELECT COUNT(*) FROM dbo.DUAN_HOSO_KHOILUONG WHERE DuAnId = @DuAn AND IsDeleted = 0);
        RETURN;
    END

    ;THROW 52300, N'Thao tác không hợp lệ.', 1;
END
GO
