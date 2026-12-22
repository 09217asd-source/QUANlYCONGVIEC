/* 16/12/2026 — ĐỒNG BỘ SẢN LƯỢNG TỪ HỆ THỐNG SỐ HOÁ KHÁC (liên thông «get-san-luong») VÀO CHẤM CÔNG SẢN LƯỢNG
   Chủ dự án: «đồng bộ sản lượng và chấm công từ hệ thống được kết nối … đồng bộ tự động realtime».
   DEV + PROD: đã chạy 16/12 (xem ghi chú DOCUMENTS/ClaudeMemory/lienthong-sanluong-1612.md). PROD: CHƯA — chờ chủ dự án nói rõ «chạy PROD».
   · Bảng CL_SLLT_NGUON (kết nối, theo dự án; khoá chỉ lưu bản mã hoá) · _NGUOI (ghép người) · _VIEC (ghép công đoạn) · _GOC + _GOC_LS (bản gốc nhận về + thay đổi)
     · _O (một người × ngày × việc: số nguồn, số đã ghi, tình trạng) · _LAN (mỗi lần có việc) · _GHI (từng ô đã ghi, để hoàn tác theo lần).
   · sp_CL_SLLT_Nhan  cất bản gốc, so thay đổi. sp_CL_SLLT_Ghi  xét từng ô rồi ghi qua ĐƯỜNG GHI SẴN CÓ sp_CL_CHAMNHANH_GhiCong + lịch sử CL_CHAMCONG_O_LS (Nguon LIENTHONG).
   · sp_CL_SLLT_Job   cho BE (đọc kết nối đang bật, báo tình trạng). sp_CL_SLLT  cho màn hình (xét quyền ở đây).
   Không bao giờ: đè ô người quản lý nhập tay, ghi tháng đã khoá, suy ra giờ công từ sản lượng, tự ghép người chỉ vì trùng tên.
   Chạy lại được (idempotent). Phục hồi: cuối tệp. */
SET NOCOUNT ON;
GO
IF OBJECT_ID('dbo.CL_SLLT_NGUON') IS NULL
CREATE TABLE dbo.CL_SLLT_NGUON (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_CL_SLLT_NGUON PRIMARY KEY, Ten NVARCHAR(200) NOT NULL, DuAnId UNIQUEIDENTIFIER NOT NULL,
    DiaChi VARCHAR(500) NOT NULL, KhoaMa VARCHAR(MAX) NULL, KhoaDuoi VARCHAR(8) NULL,
    Bat BIT NOT NULL CONSTRAINT DF_CL_SLLT_N_Bat DEFAULT 0, NhipGiay INT NOT NULL CONSTRAINT DF_CL_SLLT_N_Nhip DEFAULT 30, SoNgay INT NOT NULL CONSTRAINT DF_CL_SLLT_N_SoNgay DEFAULT 3,
    TuNgay DATE NOT NULL, CheDo VARCHAR(10) NOT NULL CONSTRAINT DF_CL_SLLT_N_CheDo DEFAULT 'CHODUYET',   -- CHODUYET | GHITHANG
    ChuNhatOT BIT NOT NULL CONSTRAINT DF_CL_SLLT_N_CN DEFAULT 1, CauTruc NVARCHAR(MAX) NULL,             -- JSON tên trường khi hệ thống khác đặt tên khác
    YeuCau DATETIME2(0) NULL, LanGoi DATETIME2(0) NULL, LanThanhCong DATETIME2(0) NULL, CoSoCuoi DATETIME2(0) NULL, Loi NVARCHAR(500) NULL, SoLoi INT NOT NULL CONSTRAINT DF_CL_SLLT_N_SoLoi DEFAULT 0,
    SoNguoi INT NULL, SoDong INT NULL, MsTraLoi INT NULL, CanhBao NVARCHAR(500) NULL, CanChapNhan BIT NOT NULL CONSTRAINT DF_CL_SLLT_N_Can DEFAULT 0, ChapNhan BIT NOT NULL CONSTRAINT DF_CL_SLLT_N_Nhan DEFAULT 0,
    NgayTao DATETIME2(0) NOT NULL CONSTRAINT DF_CL_SLLT_N_Tao DEFAULT SYSDATETIME(), NguoiTao NVARCHAR(100) NULL, NgaySua DATETIME2(0) NULL, NguoiSua NVARCHAR(100) NULL,
    IsDeleted BIT NOT NULL CONSTRAINT DF_CL_SLLT_N_Xoa DEFAULT 0);
IF OBJECT_ID('dbo.CL_SLLT_NGUOI') IS NULL
CREATE TABLE dbo.CL_SLLT_NGUOI (
    Id BIGINT IDENTITY NOT NULL CONSTRAINT PK_CL_SLLT_NGUOI PRIMARY KEY, NguonId UNIQUEIDENTIFIER NOT NULL, Khoa VARCHAR(64) NOT NULL,
    HoTen NVARCHAR(200) NOT NULL, NgaySinh DATE NULL, CCCD VARCHAR(20) NULL, SDT VARCHAR(15) NULL, NhanSuId UNIQUEIDENTIFIER NULL,
    TrangThai TINYINT NOT NULL CONSTRAINT DF_CL_SLLT_P_TT DEFAULT 0,   -- 0 chưa ghép · 1 đã ghép · 2 bỏ qua
    TrungKhoa BIT NOT NULL CONSTRAINT DF_CL_SLLT_P_Tr DEFAULT 0, ConTrong BIT NOT NULL CONSTRAINT DF_CL_SLLT_P_Con DEFAULT 1,
    NguoiGhep NVARCHAR(100) NULL, LucGhep DATETIME2(0) NULL, ThayDau DATETIME2(0) NOT NULL CONSTRAINT DF_CL_SLLT_P_Dau DEFAULT SYSDATETIME(),
    CONSTRAINT UQ_CL_SLLT_NGUOI UNIQUE (NguonId, Khoa));
IF OBJECT_ID('dbo.CL_SLLT_VIEC') IS NULL
CREATE TABLE dbo.CL_SLLT_VIEC (
    Id BIGINT IDENTITY NOT NULL CONSTRAINT PK_CL_SLLT_VIEC PRIMARY KEY, NguonId UNIQUEIDENTIFIER NOT NULL, Cot VARCHAR(60) NOT NULL, CongViecId UNIQUEIDENTIFIER NULL,
    CungNhom NVARCHAR(MAX) NULL,   -- JSON [CongViecId] các việc cùng công đoạn (vd Scan A3 cạnh Scan A4): so tổng để không cộng hai lần
    NguoiSua NVARCHAR(100) NULL, NgaySua DATETIME2(0) NULL, CONSTRAINT UQ_CL_SLLT_VIEC UNIQUE (NguonId, Cot));
IF OBJECT_ID('dbo.CL_SLLT_GOC') IS NULL
CREATE TABLE dbo.CL_SLLT_GOC (
    Id BIGINT IDENTITY NOT NULL CONSTRAINT PK_CL_SLLT_GOC PRIMARY KEY, NguonId UNIQUEIDENTIFIER NOT NULL, Khoa VARCHAR(64) NOT NULL, Ngay DATE NOT NULL, Cot VARCHAR(60) NOT NULL,
    SoLuong FLOAT NOT NULL, Mat BIT NOT NULL CONSTRAINT DF_CL_SLLT_G_Mat DEFAULT 0, LucDau DATETIME2(0) NOT NULL CONSTRAINT DF_CL_SLLT_G_Dau DEFAULT SYSDATETIME(), LucSua DATETIME2(0) NULL,
    CONSTRAINT UQ_CL_SLLT_GOC UNIQUE (NguonId, Ngay, Khoa, Cot));
IF OBJECT_ID('dbo.CL_SLLT_GOC_LS') IS NULL
CREATE TABLE dbo.CL_SLLT_GOC_LS (
    Id BIGINT IDENTITY NOT NULL CONSTRAINT PK_CL_SLLT_GOC_LS PRIMARY KEY, LanId BIGINT NULL, GocId BIGINT NOT NULL, Cu FLOAT NULL, Moi FLOAT NULL, Loai VARCHAR(6) NOT NULL,   -- MOI | SUA | MAT | COLAI
    Luc DATETIME2(0) NOT NULL CONSTRAINT DF_CL_SLLT_GL DEFAULT SYSDATETIME(), INDEX IX_CL_SLLT_GOC_LS (GocId), INDEX IX_CL_SLLT_GOC_LS_LAN (LanId));
IF OBJECT_ID('dbo.CL_SLLT_O') IS NULL
CREATE TABLE dbo.CL_SLLT_O (
    Id BIGINT IDENTITY NOT NULL CONSTRAINT PK_CL_SLLT_O PRIMARY KEY, NguonId UNIQUEIDENTIFIER NOT NULL, NhanSuId UNIQUEIDENTIFIER NOT NULL, Ngay DATE NOT NULL, CongViecId UNIQUEIDENTIFIER NOT NULL,
    SoNguon FLOAT NOT NULL, SoDaGhi FLOAT NULL, SoDangCo FLOAT NULL, TrangThai VARCHAR(10) NOT NULL, LyDo NVARCHAR(400) NULL, GiuKhi FLOAT NULL,   -- GiuKhi: người quản lý chọn giữ khi nguồn = số này
    AnhHuongTien BIT NOT NULL CONSTRAINT DF_CL_SLLT_O_Tien DEFAULT 0, LucGhi DATETIME2(0) NULL, LucXet DATETIME2(0) NOT NULL CONSTRAINT DF_CL_SLLT_O_Xet DEFAULT SYSDATETIME(),
    CONSTRAINT UQ_CL_SLLT_O UNIQUE (NguonId, Ngay, NhanSuId, CongViecId));
IF OBJECT_ID('dbo.CL_SLLT_LAN') IS NULL
CREATE TABLE dbo.CL_SLLT_LAN (
    Id BIGINT IDENTITY NOT NULL CONSTRAINT PK_CL_SLLT_LAN PRIMARY KEY, NguonId UNIQUEIDENTIFIER NOT NULL, Luc DATETIME2(0) NOT NULL CONSTRAINT DF_CL_SLLT_L DEFAULT SYSDATETIME(),
    Loai VARCHAR(10) NOT NULL,   -- NHAN nguồn đổi số · TUDONG / DUYET ghi bảng công · GHEP · VIEC · HOANTAC · LOI mất kết nối · NOILAI · CAUHINH
    Nguoi NVARCHAR(100) NULL, SoGhi INT NOT NULL CONSTRAINT DF_CL_SLLT_L_So DEFAULT 0, GhiChu NVARCHAR(500) NULL, HoanTacLuc DATETIME2(0) NULL, NguoiHoanTac NVARCHAR(100) NULL,
    INDEX IX_CL_SLLT_LAN (NguonId, Luc));
IF OBJECT_ID('dbo.CL_SLLT_GHI') IS NULL
CREATE TABLE dbo.CL_SLLT_GHI (
    Id BIGINT IDENTITY NOT NULL CONSTRAINT PK_CL_SLLT_GHI PRIMARY KEY, LanId BIGINT NOT NULL, OId BIGINT NOT NULL, Cu FLOAT NULL, CuOT FLOAT NULL, Moi FLOAT NULL, MoiOT FLOAT NULL, DaGhiTruoc FLOAT NULL,
    HoanTac BIT NOT NULL CONSTRAINT DF_CL_SLLT_GHI_HT DEFAULT 0, Luc DATETIME2(0) NOT NULL CONSTRAINT DF_CL_SLLT_GHI_L DEFAULT SYSDATETIME(), INDEX IX_CL_SLLT_GHI (LanId), INDEX IX_CL_SLLT_GHI_O (OId));
GO
IF NOT EXISTS (SELECT 1 FROM sys.security_policies WHERE name = 'pol_CL_SLLT')
    EXEC ('CREATE SECURITY POLICY dbo.pol_CL_SLLT ADD FILTER PREDICATE dbo.fn_RLS_DuAn(DuAnId) ON dbo.CL_SLLT_NGUON WITH (STATE = ON)');
GO
/* Vì sao một ngày của dự án không ghi được (cùng điều kiện màn Chấm công sản lượng New). NULL = ghi được. */
CREATE OR ALTER FUNCTION dbo.fn_CL_SLLT_Khoa (@DuAnId UNIQUEIDENTIFIER, @Ngay DATE)
RETURNS NVARCHAR(200)
AS
BEGIN
    DECLARE @Th DATE = DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1), @h DATE = CAST(GETDATE() AS DATE);
    RETURN CASE
        WHEN @Ngay > @h THEN N'Chưa tới ngày này.'
        WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT c WHERE c.DuAnId = @DuAnId AND c.Thang = @Th AND c.TrangThai = 1) THEN N'Tháng này đã duyệt cuối.'
        WHEN EXISTS (SELECT 1 FROM dbo.CL_BM12_SO s WHERE s.DuAnId = @DuAnId AND s.Thang = @Th AND s.TrangThai = 1 AND ISNULL(s.IsDeleted, 0) = 0) THEN N'Sổ chấm công tháng này đã chốt.'
        WHEN EXISTS (SELECT 1 FROM dbo.BANGLUONGCHINHLY b WHERE b.DuAnId = @DuAnId AND b.Thang >= @Th AND b.Thang < DATEADD(MONTH, 1, @Th)) THEN N'Tháng này đã chốt bảng tiền công.'
        WHEN @h >= DATEADD(DAY, 9, DATEADD(MONTH, 1, @Th)) AND EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA t WHERE t.DuAnId = @DuAnId AND t.Nam = YEAR(@Th) AND t.Thang = MONTH(@Th) AND t.IsDeleted = 0) THEN N'Tháng này đã chi trả.'
        END;
END
GO
/* Ghi MỘT ô qua đường ghi sẵn có. @GiaTri = tổng số lượng của ô (bình thường + tăng ca). Trả lỗi bằng THROW, gọi trong TRY của nơi gọi. */
CREATE OR ALTER PROCEDURE dbo.sp_CL_SLLT_GhiMot
    @OId BIGINT, @LanId BIGINT, @Nguoi NVARCHAR(100), @GiaTri FLOAT, @KyVong FLOAT = NULL, @KL FLOAT = NULL, @OT FLOAT = NULL, @LyDo NVARCHAR(300) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Da UNIQUEIDENTIFIER, @Ns UNIQUEIDENTIFIER, @Ng DATE, @Cv UNIQUEIDENTIFIER, @CnOT BIT, @Truoc FLOAT, @Dong UNIQUEIDENTIFIER, @Cc UNIQUEIDENTIFIER, @cK FLOAT, @cO FLOAT, @cT FLOAT, @Chot BIT = 0, @Moi BIT = 0;
    SELECT @Da = n.DuAnId, @Ns = o.NhanSuId, @Ng = o.Ngay, @Cv = o.CongViecId, @CnOT = n.ChuNhatOT, @Truoc = o.SoDaGhi FROM dbo.CL_SLLT_O o JOIN dbo.CL_SLLT_NGUON n ON n.Id = o.NguonId WHERE o.Id = @OId;
    IF @Da IS NULL THROW 52301, N'Không tìm thấy ô cần ghi.', 1;
    IF @GiaTri < 0 THROW 52305, N'Số lượng không được âm.', 1;
    DECLARE @k NVARCHAR(300) = dbo.fn_CL_SLLT_Khoa(@Da, @Ng); IF @k IS NOT NULL THROW 52302, @k, 1;
    BEGIN TRY
        BEGIN TRAN;
        SELECT TOP 1 @Cc = h.Id FROM dbo.CHAMCONGNHANSUCHINHLY h WITH (UPDLOCK, HOLDLOCK) WHERE h.NhanSuId = @Ns AND h.DuAnId = @Da AND CAST(h.NgayChamCong AS DATE) = @Ng AND ISNULL(h.IsDeleted, 0) = 0 ORDER BY h.NgayTao;
        SELECT TOP 1 @Dong = v.Id, @cK = v.KLuong, @cO = v.OT_KLuong, @cT = v.ThanhTien, @Chot = CASE WHEN v.IsDieuChinh = 0 THEN 1 ELSE 0 END
        FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v WITH (UPDLOCK, HOLDLOCK) WHERE v.ChamCongId = @Cc AND v.CongViecId = @Cv AND ISNULL(v.IsDeleted, 0) = 0 ORDER BY v.NgayTao;
        IF @Chot = 1 THROW 52303, N'Dòng công này đã chốt.', 1;
        IF @KyVong IS NOT NULL AND ABS(ISNULL(@cK, 0) + ISNULL(@cO, 0) - @KyVong) > 0.0001 THROW 52304, N'Số trên bảng công vừa được người khác sửa.', 1;
        DECLARE @Cn BIT = CASE WHEN @CnOT = 1 AND DATEDIFF(DAY, '19000107', @Ng) % 7 = 0 THEN 1 ELSE 0 END;
        IF @KL IS NULL AND @OT IS NULL   -- giữ phần còn lại (bình thường / tăng ca) đang có, phần thay đổi vào cột chính của ngày đó
        BEGIN
            IF @Cn = 1 SELECT @KL = CASE WHEN ISNULL(@cK, 0) <= @GiaTri THEN ISNULL(@cK, 0) ELSE 0 END, @OT = @GiaTri - CASE WHEN ISNULL(@cK, 0) <= @GiaTri THEN ISNULL(@cK, 0) ELSE 0 END;
            ELSE SELECT @OT = CASE WHEN ISNULL(@cO, 0) <= @GiaTri THEN ISNULL(@cO, 0) ELSE 0 END, @KL = @GiaTri - CASE WHEN ISNULL(@cO, 0) <= @GiaTri THEN ISNULL(@cO, 0) ELSE 0 END;
        END
        SELECT @KL = ISNULL(@KL, 0), @OT = ISNULL(@OT, 0);
        IF @Dong IS NOT NULL OR @KL + @OT > 0
        BEGIN
            IF @Dong IS NULL AND @KL = 0 SET @KL = NULL; IF @Dong IS NULL AND @OT = 0 SET @OT = NULL;   -- dòng mới: cột không dùng để trống
            IF @Dong IS NOT NULL AND @cK IS NULL AND @KL = 0 SET @KL = NULL; IF @Dong IS NOT NULL AND @cO IS NULL AND @OT = 0 SET @OT = NULL;
            EXEC dbo.sp_CL_CHAMNHANH_GhiCong @NhanSuId = @Ns, @DuAnId = @Da, @Ngay = @Ng, @CongViecId = @Cv, @KLuong = @KL, @OT_KLuong = @OT, @Nguoi = @Nguoi;
            DECLARE @nT FLOAT;
            SELECT TOP 1 @Dong = v.Id, @Cc = v.ChamCongId, @nT = v.ThanhTien FROM dbo.CHAMCONGNHANSUCHINHLY h JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = h.Id AND v.CongViecId = @Cv AND ISNULL(v.IsDeleted, 0) = 0
            WHERE h.NhanSuId = @Ns AND h.DuAnId = @Da AND CAST(h.NgayChamCong AS DATE) = @Ng AND ISNULL(h.IsDeleted, 0) = 0 ORDER BY h.NgayTao, v.NgayTao;
            INSERT dbo.CL_CHAMCONG_O_LS (DongId, ChamCongId, Truong, Cu, Moi, Nguoi, Nguon, LyDo)
            SELECT @Dong, @Cc, t.f, CONVERT(NVARCHAR(300), t.a), CONVERT(NVARCHAR(300), t.b), @Nguoi, N'LIENTHONG', @LyDo
            FROM (VALUES ('KLuong', @cK, ISNULL(@KL, @cK)), ('OT_KLuong', @cO, ISNULL(@OT, @cO)), ('ThanhTien', @cT, @nT)) t(f, a, b) WHERE ISNULL(t.a, 0) <> ISNULL(t.b, 0);
            -- dòng do đồng bộ tạo, nay không còn số nào → bỏ dòng (không để ngày công trống)
            UPDATE dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = @Nguoi
            WHERE Id = @Dong AND NguoiTao LIKE 'lienthong:%' AND ISNULL(TGian, 0) + ISNULL(OT_TGian, 0) + ISNULL(KLuong, 0) + ISNULL(OT_KLuong, 0) + ISNULL(TienThuongThem, 0) = 0 AND ISNULL(NoiDung, N'') = N'';
            IF @@ROWCOUNT > 0
                UPDATE h SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = @Nguoi FROM dbo.CHAMCONGNHANSUCHINHLY h
                WHERE h.Id = @Cc AND h.NguoiTao LIKE 'lienthong:%' AND NOT EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v WHERE v.ChamCongId = h.Id AND ISNULL(v.IsDeleted, 0) = 0);
        END
        INSERT dbo.CL_SLLT_GHI (LanId, OId, Cu, CuOT, Moi, MoiOT, DaGhiTruoc) VALUES (@LanId, @OId, @cK, @cO, ISNULL(@KL, ISNULL(@cK, 0)), ISNULL(@OT, ISNULL(@cO, 0)), @Truoc);
        UPDATE dbo.CL_SLLT_O SET SoDaGhi = @GiaTri, SoDangCo = @GiaTri, TrangThai = 'DAGHI', LyDo = NULL, GiuKhi = NULL, LucGhi = SYSDATETIME(), LucXet = SYSDATETIME() WHERE Id = @OId;
        COMMIT;
    END TRY
    BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; THROW; END CATCH
END
GO
/* Cất bản gốc. @Json = [{K khoá, T tên, S ngày sinh, C CCCD, Tr trùng khoá, N ngày, D điện thoại, V:{cột:số}}]. Trả: SoDoi, CanhBao. */
CREATE OR ALTER PROCEDURE dbo.sp_CL_SLLT_Nhan
    @NguonId UNIQUEIDENTIFIER, @Tu DATE, @Den DATE, @Json NVARCHAR(MAX), @ChapNhan BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cb NVARCHAR(500) = NULL, @doi INT = 0, @luc DATETIME2(0) = SYSDATETIME(), @can BIT = 0;
    IF EXISTS (SELECT 1 FROM dbo.CL_SLLT_NGUON WHERE Id = @NguonId AND ChapNhan = 1) SET @ChapNhan = 1;   -- người quản lý vừa bấm «Chấp nhận số mới»
    SELECT K, MAX(T) AS T, MAX(S) AS S, MAX(C) AS C, MAX(D) AS D, MAX(ISNULL(Tr, 0)) AS Tr INTO #p FROM OPENJSON(@Json) WITH (K VARCHAR(64), T NVARCHAR(200), S DATE, C VARCHAR(20), D VARCHAR(15), Tr INT) GROUP BY K;
    IF NOT EXISTS (SELECT 1 FROM #p) THROW 52310, N'Hệ thống nguồn trả về danh sách rỗng, giữ nguyên số đang có.', 1;
    SELECT DISTINCT K, N INTO #c FROM OPENJSON(@Json) WITH (K VARCHAR(64), N DATE) WHERE N BETWEEN @Tu AND @Den;
    SELECT d.K, d.N, LEFT(v.[key], 60) COLLATE DATABASE_DEFAULT AS Cot, SUM(TRY_CONVERT(FLOAT, v.value)) AS So INTO #v
    FROM OPENJSON(@Json) WITH (K VARCHAR(64), N DATE, V NVARCHAR(MAX) AS JSON) d CROSS APPLY OPENJSON(d.V) v WHERE d.N BETWEEN @Tu AND @Den GROUP BY d.K, d.N, LEFT(v.[key], 60) COLLATE DATABASE_DEFAULT;
    BEGIN TRY
        BEGIN TRAN;
        DECLARE @cu INT = (SELECT COUNT(*) FROM dbo.CL_SLLT_NGUOI WITH (UPDLOCK, HOLDLOCK) WHERE NguonId = @NguonId AND ConTrong = 1), @moi INT = (SELECT COUNT(*) FROM #p), @thieu BIT = 0;
        IF @cu >= 10 AND @moi < @cu * 0.7 AND @ChapNhan = 0 SELECT @thieu = 1, @cb = CONCAT(N'Nguồn chỉ trả về ', @moi, N' / ', @cu, N' người, có thể thiếu. Chưa đánh dấu ai là đã bỏ.');
        UPDATE p SET ConTrong = 1, TrungKhoa = s.Tr, SDT = ISNULL(s.D, p.SDT) FROM dbo.CL_SLLT_NGUOI p JOIN #p s ON s.K = p.Khoa WHERE p.NguonId = @NguonId AND (p.ConTrong = 0 OR p.TrungKhoa <> s.Tr OR ISNULL(p.SDT, '') <> ISNULL(s.D, ISNULL(p.SDT, '')));
        IF @thieu = 0 UPDATE p SET ConTrong = 0 FROM dbo.CL_SLLT_NGUOI p WHERE p.NguonId = @NguonId AND p.ConTrong = 1 AND NOT EXISTS (SELECT 1 FROM #p s WHERE s.K = p.Khoa);
        INSERT dbo.CL_SLLT_NGUOI (NguonId, Khoa, HoTen, NgaySinh, CCCD, SDT, TrungKhoa) SELECT @NguonId, s.K, ISNULL(s.T, N'?'), s.S, s.C, s.D, s.Tr FROM #p s WHERE NOT EXISTS (SELECT 1 FROM dbo.CL_SLLT_NGUOI p WHERE p.NguonId = @NguonId AND p.Khoa = s.K);
        INSERT dbo.CL_SLLT_VIEC (NguonId, Cot) SELECT DISTINCT @NguonId, v.Cot FROM #v v WHERE NOT EXISTS (SELECT 1 FROM dbo.CL_SLLT_VIEC x WHERE x.NguonId = @NguonId AND x.Cot = v.Cot);
        -- cả ngày đang có số bỗng về 0 hết (≥ 3 người): nghi nguồn lỗi → giữ số cũ, chờ người quản lý bấm «Chấp nhận»
        SELECT g.Ngay INTO #nghi FROM dbo.CL_SLLT_GOC g LEFT JOIN #v v ON v.K = g.Khoa AND v.N = g.Ngay AND v.Cot = g.Cot
        WHERE g.NguonId = @NguonId AND g.Ngay BETWEEN @Tu AND @Den AND g.Mat = 0 AND g.SoLuong > 0 AND EXISTS (SELECT 1 FROM #c c WHERE c.N = g.Ngay)
        GROUP BY g.Ngay HAVING COUNT(DISTINCT g.Khoa) >= 3 AND NOT EXISTS (SELECT 1 FROM #v z WHERE z.N = g.Ngay AND z.So > 0);
        IF @ChapNhan = 1 DELETE FROM #nghi;
        IF @thieu = 1 OR EXISTS (SELECT 1 FROM #nghi) SET @can = 1;
        IF EXISTS (SELECT 1 FROM #nghi) SET @cb = CONCAT(@cb + N' ', N'Ngày ', (SELECT STRING_AGG(CONVERT(VARCHAR(5), Ngay, 103), ', ') FROM #nghi), N' nguồn bỗng trả về 0 cho mọi người. Đang giữ số cũ.');
        DECLARE @ls TABLE (GocId BIGINT, Cu FLOAT, Moi FLOAT, Loai VARCHAR(6));
        UPDATE g SET SoLuong = v.So, Mat = 0, LucSua = @luc OUTPUT inserted.Id, deleted.SoLuong, inserted.SoLuong, CASE WHEN deleted.Mat = 1 THEN 'COLAI' ELSE 'SUA' END INTO @ls
        FROM dbo.CL_SLLT_GOC g JOIN #v v ON v.K = g.Khoa AND v.N = g.Ngay AND v.Cot = g.Cot WHERE g.NguonId = @NguonId AND v.So IS NOT NULL AND v.So >= 0 AND (g.SoLuong <> v.So OR g.Mat = 1) AND g.Ngay NOT IN (SELECT Ngay FROM #nghi);
        IF @thieu = 0
            UPDATE g SET Mat = 1, LucSua = @luc OUTPUT inserted.Id, deleted.SoLuong, NULL, 'MAT' INTO @ls
            FROM dbo.CL_SLLT_GOC g WHERE g.NguonId = @NguonId AND g.Ngay BETWEEN @Tu AND @Den AND g.Mat = 0 AND NOT EXISTS (SELECT 1 FROM #c c WHERE c.K = g.Khoa AND c.N = g.Ngay);
        INSERT dbo.CL_SLLT_GOC (NguonId, Khoa, Ngay, Cot, SoLuong) OUTPUT inserted.Id, NULL, inserted.SoLuong, 'MOI' INTO @ls
        SELECT @NguonId, v.K, v.N, v.Cot, v.So FROM #v v WHERE v.So > 0 AND NOT EXISTS (SELECT 1 FROM dbo.CL_SLLT_GOC g WHERE g.NguonId = @NguonId AND g.Ngay = v.N AND g.Khoa = v.K AND g.Cot = v.Cot);
        IF EXISTS (SELECT 1 FROM #v WHERE So < 0 OR So IS NULL) SET @cb = LEFT(CONCAT(@cb + N' ', N'Có số âm hoặc không phải số, đã bỏ qua.'), 500);
        -- nhiều người cùng ngày nhận đúng một bộ số: nguồn chia đều cho cả tổ, không phải sản lượng từng người (sp_CL_SLLT_Ghi sẽ không tự ghi các ô này)
        DECLARE @deu INT, @deuTu DATE, @deuDen DATE;
        SELECT @deu = MAX(z.So), @deuTu = MIN(z.N), @deuDen = MAX(z.N) FROM (SELECT b.N, COUNT(*) AS So FROM (SELECT v.K, v.N, STRING_AGG(CONCAT(v.Cot, ':', v.So), '|') WITHIN GROUP (ORDER BY v.Cot) AS Bo FROM #v v WHERE v.So > 0 GROUP BY v.K, v.N) b GROUP BY b.N, b.Bo HAVING COUNT(*) >= 5) z;
        IF @deu IS NOT NULL SET @cb = LEFT(CONCAT(@cb + N' ', N'Ngày ', CONVERT(VARCHAR(5), @deuTu, 103), CASE WHEN @deuDen > @deuTu THEN N' – ' + CONVERT(VARCHAR(5), @deuDen, 103) END, N': có tới ', @deu, N' người cùng một số. Nguồn đang chia đều cho cả tổ, chưa phải sản lượng từng người nên không tự ghi.'), 500);
        SET @doi = (SELECT COUNT(*) FROM @ls);
        IF @doi > 0
        BEGIN
            INSERT dbo.CL_SLLT_LAN (NguonId, Loai, SoGhi, GhiChu) SELECT @NguonId, 'NHAN', @doi, CONCAT(N'Ngày ', CONVERT(VARCHAR(5), MIN(g.Ngay), 103), CASE WHEN MIN(g.Ngay) <> MAX(g.Ngay) THEN N' – ' + CONVERT(VARCHAR(5), MAX(g.Ngay), 103) END) FROM @ls l JOIN dbo.CL_SLLT_GOC g ON g.Id = l.GocId;
            INSERT dbo.CL_SLLT_GOC_LS (LanId, GocId, Cu, Moi, Loai) SELECT SCOPE_IDENTITY(), GocId, Cu, Moi, Loai FROM @ls;
        END
        UPDATE dbo.CL_SLLT_NGUON SET SoNguoi = @moi, SoDong = (SELECT COUNT(*) FROM #c), CanhBao = @cb, CanChapNhan = @can, CoSoCuoi = CASE WHEN EXISTS (SELECT 1 FROM #v WHERE So > 0) THEN @luc ELSE CoSoCuoi END WHERE Id = @NguonId;
        COMMIT;
    END TRY
    BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; THROW; END CATCH
    SELECT @doi AS SoDoi, @cb AS CanhBao;
END
GO
/* Xét lại từng ô rồi ghi những ô được phép. @Ids (JSON [Id ô]) + @Ep = 1: người quản lý chọn «Ghi số của hệ thống» cho đúng các ô đó. */
CREATE OR ALTER PROCEDURE dbo.sp_CL_SLLT_Ghi
    @NguonId UNIQUEIDENTIFIER, @Nguoi NVARCHAR(100) = NULL, @Ids NVARCHAR(MAX) = NULL, @Ep BIT = 0, @Loai VARCHAR(10) = 'TUDONG',
    @Tra BIT = 1, @oGhi INT = NULL OUTPUT, @oLoi INT = NULL OUTPUT, @oLan BIGINT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Da UNIQUEIDENTIFIER, @Tu DATE, @CheDo VARCHAR(10), @Lan BIGINT, @n INT = 0, @loi INT = 0, @r INT;
    -- 16/12 (lienthong_tughep_16-12.sql): lượt tự động → tự ghép người / công đoạn chưa ghép trước khi xét ô
    IF @Ep = 0 AND @Ids IS NULL AND OBJECT_ID('dbo.sp_CL_SLLT_TuGhep') IS NOT NULL EXEC dbo.sp_CL_SLLT_TuGhep @NguonId;
    SELECT @Da = DuAnId, @Tu = TuNgay, @CheDo = CheDo FROM dbo.CL_SLLT_NGUON WHERE Id = @NguonId AND IsDeleted = 0; IF @Da IS NULL RETURN;
    DECLARE @kh NVARCHAR(100) = N'SLLT:' + CAST(@NguonId AS NVARCHAR(36));
    EXEC @r = sp_getapplock @Resource = @kh, @LockMode = 'Exclusive', @LockOwner = 'Session', @LockTimeout = 20000; IF @r < 0 THROW 52320, N'Đang có lượt đồng bộ khác chạy, thử lại sau ít giây.', 1;
    DECLARE @u NVARCHAR(100) = ISNULL(NULLIF(@Nguoi, N''), N'lienthong:' + LEFT(CAST(@NguonId AS NVARCHAR(36)), 8));
    BEGIN TRY
        -- mục tiêu: cộng mọi mã nguồn của cùng một người, mọi cột cùng vào một việc
        SELECT p.NhanSuId, g.Ngay, w.CongViecId, SUM(CASE WHEN g.Mat = 0 THEN g.SoLuong ELSE 0 END) AS So, MAX(CASE WHEN g.Mat = 0 AND g.SoLuong > 0 THEN 1 ELSE 0 END) AS Song, MAX(CASE WHEN g.Mat = 1 THEN 1 ELSE 0 END) AS Mat
        INTO #t FROM dbo.CL_SLLT_GOC g JOIN dbo.CL_SLLT_NGUOI p ON p.NguonId = g.NguonId AND p.Khoa = g.Khoa AND p.TrangThai = 1 AND p.NhanSuId IS NOT NULL AND p.TrungKhoa = 0
             JOIN dbo.CL_SLLT_VIEC w ON w.NguonId = g.NguonId AND w.Cot = g.Cot AND w.CongViecId IS NOT NULL
        WHERE g.NguonId = @NguonId AND g.Ngay >= @Tu GROUP BY p.NhanSuId, g.Ngay, w.CongViecId;
        INSERT dbo.CL_SLLT_O (NguonId, NhanSuId, Ngay, CongViecId, SoNguon, TrangThai)
        SELECT @NguonId, t.NhanSuId, t.Ngay, t.CongViecId, t.So, 'MOI' FROM #t t WHERE t.So > 0 AND NOT EXISTS (SELECT 1 FROM dbo.CL_SLLT_O o WHERE o.NguonId = @NguonId AND o.Ngay = t.Ngay AND o.NhanSuId = t.NhanSuId AND o.CongViecId = t.CongViecId);
        -- ô lấy từ bộ số giống hệt nhau của ≥ 5 người trong ngày = nguồn chia đều → không tự ghi
        SELECT g.Khoa, g.Ngay, STRING_AGG(CONCAT(g.Cot, ':', g.SoLuong), '|') WITHIN GROUP (ORDER BY g.Cot) AS Bo INTO #bo FROM dbo.CL_SLLT_GOC g WHERE g.NguonId = @NguonId AND g.Ngay >= @Tu AND g.Mat = 0 AND g.SoLuong > 0 GROUP BY g.Khoa, g.Ngay;
        SELECT DISTINCT p.NhanSuId, b.Ngay, d.So INTO #deu FROM #bo b JOIN (SELECT Ngay, Bo, COUNT(*) AS So FROM #bo GROUP BY Ngay, Bo HAVING COUNT(*) >= 5) d ON d.Ngay = b.Ngay AND d.Bo = b.Bo JOIN dbo.CL_SLLT_NGUOI p ON p.NguonId = @NguonId AND p.Khoa = b.Khoa AND p.NhanSuId IS NOT NULL;
        -- việc cùng nhóm với việc chính (để so tổng)
        SELECT DISTINCT w.CongViecId AS Chinh, TRY_CONVERT(UNIQUEIDENTIFIER, j.value) AS Cv INTO #nh FROM dbo.CL_SLLT_VIEC w CROSS APPLY OPENJSON(CASE WHEN ISJSON(w.CungNhom) = 1 THEN w.CungNhom ELSE N'[]' END) j
        WHERE w.NguonId = @NguonId AND w.CongViecId IS NOT NULL AND TRY_CONVERT(UNIQUEIDENTIFIER, j.value) <> w.CongViecId;
        SELECT o.Id, o.NhanSuId, o.Ngay, o.CongViecId, ISNULL(t.So, 0) AS So, CASE WHEN ISNULL(t.Mat, 0) = 1 AND ISNULL(t.Song, 0) = 0 THEN 1 ELSE 0 END AS Mat, o.SoDaGhi, o.GiuKhi, o.TrangThai AS TtCu,
               ISNULL(c.Chinh, 0) AS Chinh, ISNULL(k.Khac, 0) AS Khac, ISNULL(c.Chot, 0) AS Chot, CAST(NULL AS VARCHAR(10)) AS Tt, CAST(NULL AS NVARCHAR(400)) AS LyDo,
               CASE WHEN ISNULL(qd.Cach, CASE WHEN dm.LoaiChamCongId = 2 THEN 'SANLUONG' ELSE 'GIO' END) IN ('GIO', 'KY') THEN 0 ELSE 1 END AS Tien, (SELECT MAX(u.So) FROM #deu u WHERE u.NhanSuId = o.NhanSuId AND u.Ngay = o.Ngay) AS Deu, dm.TenGoi AS Viec, dm.IsDeleted AS ViecXoa
        INTO #x FROM dbo.CL_SLLT_O o LEFT JOIN #t t ON t.NhanSuId = o.NhanSuId AND t.Ngay = o.Ngay AND t.CongViecId = o.CongViecId
        LEFT JOIN dbo.DM_CONGVIEC dm ON dm.Id = o.CongViecId LEFT JOIN dbo.DM_CONGVIEC_QUYDOI qd ON qd.CongViecId = o.CongViecId
        OUTER APPLY (SELECT SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) AS Chinh, MAX(CASE WHEN v.IsDieuChinh = 0 THEN 1 ELSE 0 END) AS Chot FROM dbo.CHAMCONGNHANSUCHINHLY h JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = h.Id AND ISNULL(v.IsDeleted, 0) = 0
                     WHERE h.DuAnId = @Da AND h.NhanSuId = o.NhanSuId AND h.NgayChamCong >= o.Ngay AND h.NgayChamCong < DATEADD(DAY, 1, CAST(o.Ngay AS DATETIME)) AND ISNULL(h.IsDeleted, 0) = 0 AND v.CongViecId = o.CongViecId) c
        OUTER APPLY (SELECT SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) AS Khac FROM dbo.CHAMCONGNHANSUCHINHLY h JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = h.Id AND ISNULL(v.IsDeleted, 0) = 0
                     JOIN #nh g ON g.Chinh = o.CongViecId AND g.Cv = v.CongViecId
                     WHERE h.DuAnId = @Da AND h.NhanSuId = o.NhanSuId AND h.NgayChamCong >= o.Ngay AND h.NgayChamCong < DATEADD(DAY, 1, CAST(o.Ngay AS DATETIME)) AND ISNULL(h.IsDeleted, 0) = 0) k
        WHERE o.NguonId = @NguonId AND (@Ids IS NULL OR o.Id IN (SELECT TRY_CONVERT(BIGINT, value) FROM OPENJSON(@Ids)));
        SELECT Ngay, dbo.fn_CL_SLLT_Khoa(@Da, Ngay) AS Khoa INTO #k FROM (SELECT DISTINCT Ngay FROM #x) z;
        UPDATE x SET Tt = CASE
                WHEN x.Mat = 1 AND (x.SoDaGhi > 0 OR x.Chinh + x.Khac > 0) AND @Ep = 0 THEN 'MAT'
                WHEN ABS(x.Chinh + x.Khac - x.So) < 0.0001 THEN CASE WHEN x.SoDaGhi IS NOT NULL AND ABS(x.SoDaGhi - x.So) < 0.0001 THEN 'DAGHI' ELSE 'KHOP' END
                WHEN k.Khoa IS NOT NULL OR x.Chot = 1 THEN 'KHOA'
                WHEN @Ep = 0 AND x.GiuKhi IS NOT NULL AND ABS(x.GiuKhi - x.So) < 0.0001 THEN CASE WHEN x.TtCu = 'HOANTAC' THEN 'HOANTAC' ELSE 'GIUTAY' END
                WHEN ISNULL(x.ViecXoa, 1) = 1 THEN 'CHUAGIAO'
                WHEN NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @Da AND n.NhanSuId = x.NhanSuId AND ISNULL(n.IsDeleted, 0) = 0) THEN 'NGOAIDA'
                WHEN @Ep = 0 AND ((x.SoDaGhi IS NULL AND x.Chinh + x.Khac > 0) OR (x.SoDaGhi IS NOT NULL AND ABS(x.Chinh + x.Khac - x.SoDaGhi) > 0.0001)) THEN 'XUNGDOT'
                WHEN x.So < x.Khac THEN 'XUNGDOT'
                WHEN @Ep = 0 AND (@CheDo <> 'GHITHANG' OR x.Tien = 1 OR x.Deu IS NOT NULL) THEN 'CHODUYET'
                ELSE 'GHI' END,
            LyDo = CASE WHEN k.Khoa IS NOT NULL THEN k.Khoa WHEN x.Chot = 1 THEN N'Dòng công này đã chốt.' END
        FROM #x x JOIN #k k ON k.Ngay = x.Ngay;
        -- việc chưa phân công cho người đó: giữ đúng quy định hiện có (không tự phân công)
        UPDATE x SET Tt = 'CHUAGIAO' FROM #x x CROSS APPLY dbo.fn_CL_CHAMNHANH_PhatSinh(x.NhanSuId, @Da, x.Ngay, x.CongViecId, 0) f WHERE x.Tt IN ('GHI', 'CHODUYET') AND x.So > 0 AND f.PhatSinh = 1;
        UPDATE #x SET LyDo = CASE Tt WHEN 'DAGHI' THEN NULL WHEN 'KHOP' THEN NULL WHEN 'KHOA' THEN LyDo
            WHEN 'MAT' THEN N'Hệ thống nguồn không còn người này. Số đã ghi được giữ lại.' WHEN 'NGOAIDA' THEN N'Người này chưa có trong nhân lực dự án.'
            WHEN 'CHUAGIAO' THEN N'Chưa phân công việc «' + ISNULL(Viec, N'?') + N'» cho người này.'
            WHEN 'XUNGDOT' THEN CASE WHEN So < Khac THEN N'Số đã nhập ở việc cùng công đoạn lớn hơn số của hệ thống. Sửa trên bảng công trước.' WHEN SoDaGhi IS NULL THEN N'Bảng công đã có số nhập tay.' ELSE N'Số đã ghi bị sửa tay sau đó.' END
            WHEN 'CHODUYET' THEN CASE WHEN Deu IS NOT NULL THEN CONCAT(Deu, N' người cùng một số trong ngày: nguồn chia đều cho cả tổ, chưa phải sản lượng của riêng người này.') WHEN Tien = 1 THEN N'Việc này trả tiền theo sản lượng nên luôn chờ duyệt.' END WHEN 'HOANTAC' THEN N'Đã hoàn tác, giữ nguyên tới khi nguồn đổi số.' WHEN 'GIUTAY' THEN N'Người quản lý chọn giữ số nhập tay.' END;
        UPDATE o SET SoNguon = x.So, SoDangCo = x.Chinh + x.Khac, AnhHuongTien = x.Tien, TrangThai = CASE WHEN x.Tt = 'GHI' THEN o.TrangThai ELSE x.Tt END, LyDo = CASE WHEN x.Tt = 'GHI' THEN o.LyDo ELSE x.LyDo END,
                     GiuKhi = CASE WHEN x.Tt IN ('HOANTAC', 'GIUTAY') THEN o.GiuKhi WHEN x.Tt = 'KHOA' THEN o.GiuKhi ELSE NULL END, LucXet = SYSDATETIME()
        FROM dbo.CL_SLLT_O o JOIN #x x ON x.Id = o.Id
        WHERE o.SoNguon <> x.So OR ISNULL(o.SoDangCo, -1) <> x.Chinh + x.Khac OR o.TrangThai <> x.Tt OR ISNULL(o.LyDo, N'') <> ISNULL(x.LyDo, N'') OR o.AnhHuongTien <> x.Tien;
        DELETE o FROM dbo.CL_SLLT_O o JOIN #x x ON x.Id = o.Id WHERE x.So = 0 AND x.Mat = 0 AND x.SoDaGhi IS NULL AND NOT EXISTS (SELECT 1 FROM dbo.CL_SLLT_GHI g WHERE g.OId = o.Id);

        DECLARE @Id BIGINT, @So FLOAT, @Ky FLOAT, @coTien BIT = 0, @m NVARCHAR(400), @ldG NVARCHAR(300) = CASE WHEN @Ep = 1 THEN N'Người quản lý ghi số của hệ thống số hoá' ELSE N'Đồng bộ từ hệ thống số hoá' END;
        DECLARE cg CURSOR LOCAL STATIC FOR SELECT x.Id, x.So - x.Khac, x.Chinh FROM #x x JOIN dbo.CL_SLLT_O o ON o.Id = x.Id WHERE x.Tt = 'GHI' ORDER BY x.Ngay, x.Id;
        OPEN cg; FETCH NEXT FROM cg INTO @Id, @So, @Ky;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            IF @Lan IS NULL BEGIN INSERT dbo.CL_SLLT_LAN (NguonId, Loai, Nguoi) VALUES (@NguonId, @Loai, @Nguoi); SET @Lan = SCOPE_IDENTITY(); END
            BEGIN TRY
                EXEC dbo.sp_CL_SLLT_GhiMot @OId = @Id, @LanId = @Lan, @Nguoi = @u, @GiaTri = @So, @KyVong = @Ky, @LyDo = @ldG;
                UPDATE o SET SoDaGhi = o.SoNguon, SoDangCo = o.SoNguon FROM dbo.CL_SLLT_O o WHERE o.Id = @Id; SET @n += 1;
            END TRY
            BEGIN CATCH
                SELECT @m = LEFT(ERROR_MESSAGE(), 400), @loi += 1; IF @@TRANCOUNT > 0 ROLLBACK;
                UPDATE dbo.CL_SLLT_O SET TrangThai = CASE WHEN ERROR_NUMBER() IN (52302, 52303, 51390, 51204) THEN 'KHOA' WHEN ERROR_NUMBER() = 52304 THEN 'XUNGDOT' ELSE 'LOI' END, LyDo = @m, LucXet = SYSDATETIME() WHERE Id = @Id;
            END CATCH
            FETCH NEXT FROM cg INTO @Id, @So, @Ky;
        END
        CLOSE cg; DEALLOCATE cg;
        IF @Lan IS NOT NULL UPDATE dbo.CL_SLLT_LAN SET SoGhi = @n, GhiChu = CASE WHEN @loi > 0 THEN CONCAT(@loi, N' ô chưa ghi được') END WHERE Id = @Lan;
        -- việc trả theo sản lượng → cập nhật chi phí tạm tính như màn nhập tay
        DECLARE @Th DATE; DECLARE ct CURSOR LOCAL STATIC FOR SELECT DISTINCT DATEFROMPARTS(YEAR(Ngay), MONTH(Ngay), 1) FROM #x WHERE Tt = 'GHI' AND Tien = 1;
        OPEN ct; FETCH NEXT FROM ct INTO @Th;
        WHILE @@FETCH_STATUS = 0 BEGIN BEGIN TRY EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @Da, @Th, @u; END TRY BEGIN CATCH END CATCH; FETCH NEXT FROM ct INTO @Th; END
        CLOSE ct; DEALLOCATE ct;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK; EXEC sp_releaseapplock @Resource = @kh, @LockOwner = 'Session'; THROW;
    END CATCH
    EXEC sp_releaseapplock @Resource = @kh, @LockOwner = 'Session';
    SELECT @oGhi = @n, @oLoi = @loi, @oLan = @Lan;
    IF @Tra = 1 SELECT @n AS SoGhi, @loi AS SoLoi, @Lan AS LanId;
END
GO
/* Cho BE: ds = kết nối cần chạy (kèm khoá ĐÃ MÃ HOÁ) · xong / loi = tình trạng lần gọi. */
CREATE OR ALTER PROCEDURE dbo.sp_CL_SLLT_Job
    @iLenh VARCHAR(10), @iNguonId UNIQUEIDENTIFIER = NULL, @iLoi NVARCHAR(500) = NULL, @iMs INT = NULL, @iYeuCau DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @iLenh = 'ds'
        SELECT n.Id, n.DiaChi, n.KhoaMa, n.NhipGiay, n.SoNgay, n.TuNgay, n.CauTruc, n.YeuCau, n.LanThanhCong, n.Bat FROM dbo.CL_SLLT_NGUON n JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = n.DuAnId AND ISNULL(d.IsDeleted, 0) = 0
        WHERE n.IsDeleted = 0 AND n.KhoaMa IS NOT NULL AND (n.Bat = 1 OR n.YeuCau IS NOT NULL) AND (@iNguonId IS NULL OR n.Id = @iNguonId);
    ELSE IF @iLenh = 'xong'
    BEGIN
        INSERT dbo.CL_SLLT_LAN (NguonId, Loai, GhiChu) SELECT Id, 'NOILAI', CASE WHEN SoLoi > 0 THEN CONCAT(N'Sau ', SoLoi, N' lần lỗi') END FROM dbo.CL_SLLT_NGUON WHERE Id = @iNguonId AND Loi IS NOT NULL;
        UPDATE dbo.CL_SLLT_NGUON SET LanGoi = SYSDATETIME(), LanThanhCong = SYSDATETIME(), Loi = NULL, SoLoi = 0, MsTraLoi = @iMs, ChapNhan = CASE WHEN @iYeuCau IS NULL THEN ChapNhan ELSE 0 END, YeuCau = CASE WHEN YeuCau <= @iYeuCau THEN NULL ELSE YeuCau END WHERE Id = @iNguonId;
    END
    ELSE IF @iLenh = 'loi'
    BEGIN
        INSERT dbo.CL_SLLT_LAN (NguonId, Loai, GhiChu) SELECT Id, 'LOI', @iLoi FROM dbo.CL_SLLT_NGUON WHERE Id = @iNguonId AND ISNULL(Loi, N'') <> @iLoi;   -- cùng một lỗi lặp lại chỉ ghi một dòng
        UPDATE dbo.CL_SLLT_NGUON SET LanGoi = SYSDATETIME(), Loi = @iLoi, SoLoi += 1, ChapNhan = CASE WHEN @iYeuCau IS NULL THEN ChapNhan ELSE 0 END, YeuCau = CASE WHEN YeuCau <= @iYeuCau THEN NULL ELSE YeuCau END WHERE Id = @iNguonId;
    END
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_CL_SLLT
    @iLenh VARCHAR(20), @iJson NVARCHAR(MAX) = NULL, @iNguoi NVARCHAR(100) = NULL, @iKhoaMa VARCHAR(MAX) = NULL, @iKhoaDuoi VARCHAR(8) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @j NVARCHAR(MAX) = CASE WHEN ISJSON(@iJson) = 1 THEN @iJson ELSE N'{}' END, @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N''))), @MA VARCHAR(100) = 'chamcongnhansuchinhly_lienthongsanluongcontroller';
    IF @u = N'' OR @u LIKE N'ns:%' THROW 52330, N'Vui lòng đăng nhập bằng tài khoản.', 1;
    /* quyền chức năng (admin bật / tắt ở Phân quyền): Xem = theo dõi · Duyệt = ghép người / việc, ghi số, hoàn tác · Cập nhật = địa chỉ, khoá, bật / tắt. Nhân với phạm vi dự án được giao chấm công. */
    DECLARE @q INT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenRieng_MienTru(@u) = 1 THEN 63 ELSE ISNULL(dbo.fn_HT_QuyenHieuLuc_Ma(@u, @MA), 0) END;
    IF @q & 1 = 0 THROW 52331, N'Bạn chưa được cấp quyền xem chức năng này.', 1;

    IF @iLenh = 'ds'
    BEGIN
        SELECT (SELECT CASE WHEN @q & 4 = 4 THEN 1 ELSE 0 END AS CauHinh, JSON_QUERY(ISNULL((
            SELECT CAST(n.Id AS VARCHAR(36)) AS Id, n.Ten, CAST(n.DuAnId AS VARCHAR(36)) AS DuAnId, d.MaDuAn, d.TenDuAn, n.Bat, n.CheDo, n.NhipGiay, n.SoNgay, CONVERT(VARCHAR(10), n.TuNgay, 23) AS TuNgay, n.ChuNhatOT,
                   CASE WHEN @q & 4 = 4 THEN n.DiaChi END AS DiaChi, CASE WHEN n.KhoaMa IS NULL THEN NULL WHEN @q & 4 = 4 THEN n.KhoaDuoi ELSE '' END AS KhoaDuoi, CASE WHEN @q & 4 = 4 THEN n.CauTruc END AS CauTruc,
                   CONVERT(VARCHAR(19), n.LanGoi, 126) AS LanGoi, CONVERT(VARCHAR(19), n.LanThanhCong, 126) AS LanThanhCong, CONVERT(VARCHAR(19), n.CoSoCuoi, 126) AS CoSoCuoi, n.Loi, n.SoLoi, n.CanhBao, n.CanChapNhan, n.SoNguoi, n.SoDong, n.MsTraLoi,
                   CASE WHEN n.YeuCau IS NULL THEN 0 ELSE 1 END AS DangCho, CONVERT(VARCHAR(19), SYSDATETIME(), 126) AS BayGio,
                   CASE WHEN @q & 16 = 16 AND dbo.fn_CL_CHAMNHANH_Quyen(@u, n.DuAnId) & 4 = 4 THEN 1 ELSE 0 END AS Duyet,
                   (SELECT COUNT(*) FROM dbo.CL_SLLT_O o WHERE o.NguonId = n.Id AND o.TrangThai = 'CHODUYET') AS ChoDuyet,
                   (SELECT COUNT(*) FROM dbo.CL_SLLT_O o WHERE o.NguonId = n.Id AND o.TrangThai IN ('XUNGDOT', 'KHOA', 'CHUAGIAO', 'NGOAIDA', 'MAT', 'LOI')) AS CanXem
            FROM dbo.CL_SLLT_NGUON n JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = n.DuAnId WHERE n.IsDeleted = 0 AND (@q & 4 = 4 OR dbo.fn_CL_CHAMNHANH_Quyen(@u, n.DuAnId) & 1 = 1) ORDER BY n.Ten FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS Ds
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END
    IF @iLenh = 'duan'
    BEGIN
        IF @q & 4 = 0 THROW 52332, N'Bạn chưa có quyền khai báo kết nối.', 1;
        SELECT ISNULL((SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn FROM dbo.DUAN_QUANLYDUAN d WHERE ISNULL(d.IsDeleted, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = d.Id AND ISNULL(n.IsDeleted, 0) = 0) ORDER BY d.MaDuAn FOR JSON PATH), N'[]') AS Json; RETURN;
    END

    DECLARE @Id UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')), @Da UNIQUEIDENTIFIER, @Xem BIT = 0, @Duyet BIT = 0;
    IF @iLenh IN ('luu', 'xoa')
    BEGIN
        IF @q & 4 = 0 THROW 52332, N'Bạn chưa có quyền khai báo kết nối.', 1;
        IF @iLenh = 'xoa' BEGIN UPDATE dbo.CL_SLLT_NGUON SET IsDeleted = 1, Bat = 0, KhoaMa = NULL, KhoaDuoi = NULL, YeuCau = NULL, NgaySua = SYSDATETIME(), NguoiSua = @u WHERE Id = @Id; SELECT N'{"Ok":1}' AS Json; RETURN; END
        DECLARE @Ten NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Ten'))), N''), @Dc VARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.DiaChi'))), ''), @Bat BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Bat')), 0), @Tu DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay')),
                @Nhip INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.NhipGiay')), 30), @Sn INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.SoNgay')), 3), @Cd VARCHAR(10) = JSON_VALUE(@j, '$.CheDo'), @Ct NVARCHAR(MAX) = JSON_QUERY(@j, '$.CauTruc');
        SET @Da = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
        IF @Ten IS NULL OR @Dc IS NULL THROW 52333, N'Nhập tên và địa chỉ kết nối.', 1;
        IF @Dc NOT LIKE 'https://%' THROW 52334, N'Địa chỉ phải bắt đầu bằng https://', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @Da AND ISNULL(IsDeleted, 0) = 0) THROW 52335, N'Chọn dự án nhận sản lượng.', 1;
        IF @Tu IS NULL SET @Tu = CAST(GETDATE() AS DATE);
        SELECT @Nhip = CASE WHEN @Nhip < 15 THEN 15 WHEN @Nhip > 3600 THEN 3600 ELSE @Nhip END, @Sn = CASE WHEN @Sn < 1 THEN 1 WHEN @Sn > 31 THEN 31 ELSE @Sn END, @Cd = CASE WHEN @Cd = 'GHITHANG' THEN 'GHITHANG' ELSE 'CHODUYET' END;
        IF @Id IS NULL
        BEGIN
            IF EXISTS (SELECT 1 FROM dbo.CL_SLLT_NGUON WHERE DuAnId = @Da AND DiaChi = @Dc AND IsDeleted = 0) THROW 52336, N'Dự án này đã có kết nối tới địa chỉ đó.', 1;
            IF @Bat = 1 AND @iKhoaMa IS NULL THROW 52337, N'Nhập khoá truy cập trước khi bật.', 1;
            SET @Id = NEWID();
            INSERT dbo.CL_SLLT_NGUON (Id, Ten, DuAnId, DiaChi, KhoaMa, KhoaDuoi, Bat, NhipGiay, SoNgay, TuNgay, CheDo, ChuNhatOT, CauTruc, NguoiTao) VALUES (@Id, @Ten, @Da, @Dc, @iKhoaMa, @iKhoaDuoi, @Bat, @Nhip, @Sn, @Tu, @Cd, ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.ChuNhatOT')), 1), @Ct, @u);
        END
        ELSE
        BEGIN
            DECLARE @dcCu VARCHAR(500), @daCu UNIQUEIDENTIFIER, @km VARCHAR(MAX); SELECT @dcCu = DiaChi, @daCu = DuAnId, @km = KhoaMa FROM dbo.CL_SLLT_NGUON WHERE Id = @Id AND IsDeleted = 0;
            IF @dcCu IS NULL THROW 52338, N'Không tìm thấy kết nối.', 1;
            IF @daCu <> @Da AND EXISTS (SELECT 1 FROM dbo.CL_SLLT_O WHERE NguonId = @Id) THROW 52339, N'Kết nối đã có số liệu nên không đổi dự án được. Hãy thêm kết nối mới.', 1;
            IF @dcCu <> @Dc AND @iKhoaMa IS NULL THROW 52340, N'Đổi địa chỉ thì phải nhập lại khoá truy cập.', 1;   -- không gửi khoá cũ tới nơi khác
            IF @Bat = 1 AND @iKhoaMa IS NULL AND @km IS NULL THROW 52337, N'Nhập khoá truy cập trước khi bật.', 1;
            UPDATE dbo.CL_SLLT_NGUON SET Ten = @Ten, DuAnId = @Da, DiaChi = @Dc, KhoaMa = ISNULL(@iKhoaMa, KhoaMa), KhoaDuoi = CASE WHEN @iKhoaMa IS NULL THEN KhoaDuoi ELSE @iKhoaDuoi END, Bat = @Bat, NhipGiay = @Nhip, SoNgay = @Sn, TuNgay = @Tu, CheDo = @Cd,
                   ChuNhatOT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.ChuNhatOT')), ChuNhatOT), CauTruc = ISNULL(@Ct, CauTruc), NgaySua = SYSDATETIME(), NguoiSua = @u, SoLoi = 0, YeuCau = CASE WHEN @Bat = 1 THEN SYSDATETIME() ELSE YeuCau END WHERE Id = @Id;
        END
        INSERT dbo.CL_SLLT_LAN (NguonId, Loai, Nguoi, GhiChu) VALUES (@Id, 'CAUHINH', @u, CONCAT(CASE WHEN @Bat = 1 THEN N'Bật' ELSE N'Tắt' END, N' · ', CASE WHEN @Cd = 'GHITHANG' THEN N'ghi thẳng' ELSE N'chờ duyệt' END, N' · ', @Nhip, N' giây · từ ngày ', CONVERT(VARCHAR(10), @Tu, 103), CASE WHEN @iKhoaMa IS NOT NULL THEN N' · đổi khoá' END));
        SELECT (SELECT 1 AS Ok, CAST(@Id AS VARCHAR(36)) AS Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    SELECT @Da = DuAnId FROM dbo.CL_SLLT_NGUON WHERE Id = @Id AND IsDeleted = 0; IF @Da IS NULL THROW 52338, N'Không tìm thấy kết nối.', 1;
    DECLARE @qd INT = dbo.fn_CL_CHAMNHANH_Quyen(@u, @Da); SELECT @Xem = CASE WHEN @qd & 1 = 1 OR @q & 4 = 4 THEN 1 ELSE 0 END, @Duyet = CASE WHEN @q & 16 = 16 AND @qd & 4 = 4 THEN 1 ELSE 0 END;
    IF @Xem = 0 THROW 52341, N'Bạn chưa được giao chấm công dự án này.', 1;
    IF @iLenh = 'nguoi'
    BEGIN
        SELECT NhanSuId INTO #da FROM dbo.NHANSUCHINHLY WHERE DuAnId = @Da AND ISNULL(IsDeleted, 0) = 0 GROUP BY NhanSuId;
        SELECT t.Id, t.HoTen, t.MaNhanSu, NULLIF(LTRIM(RTRIM(t.CCCD)), '') AS CCCD, NULLIF(REPLACE(REPLACE(LTRIM(RTRIM(t.SoDienThoai)), ' ', ''), '.', ''), '') AS SDT, t.NgaySinh, REPLACE(REPLACE(LTRIM(RTRIM(t.HoTen)), N'đ', N'd'), N'Đ', N'D') COLLATE Latin1_General_CI_AI AS TenG, CASE WHEN a.NhanSuId IS NULL THEN 0 ELSE 1 END AS TrongDa INTO #ns FROM dbo.THONGTINNHANSU t LEFT JOIN #da a ON a.NhanSuId = t.Id WHERE ISNULL(t.IsDeleted, 0) = 0;
        SELECT p.Khoa, COUNT(DISTINCT p.Ngay) AS SoNgay, SUM(p.SoLuong) AS Tong INTO #sl FROM dbo.CL_SLLT_GOC p WHERE p.NguonId = @Id AND p.Mat = 0 AND p.SoLuong > 0 GROUP BY p.Khoa;
        SELECT (SELECT @Duyet AS Duyet, JSON_QUERY(ISNULL((
            SELECT p.Id, p.HoTen, CONVERT(VARCHAR(10), p.NgaySinh, 23) AS NgaySinh, CASE WHEN p.CCCD IS NULL THEN NULL ELSE '…' + RIGHT(p.CCCD, 4) END AS CCCD, '…' + RIGHT(p.SDT, 4) AS SDT, p.TrangThai, p.TrungKhoa, p.ConTrong, p.NguoiGhep, CONVERT(VARCHAR(19), p.LucGhep, 126) AS LucGhep,
                   CAST(p.NhanSuId AS VARCHAR(36)) AS NhanSuId, g.HoTen AS GhepTen,
                   JSON_QUERY((SELECT l.Truong, l.GiaTriHoSo, l.GiaTriNguon, CONVERT(VARCHAR(19), l.Luc, 126) AS Luc FROM dbo.CL_SLLT_NGUOI_LS l WHERE l.NguoiId = p.Id ORDER BY l.Id DESC FOR JSON PATH)) AS KhacHoSo, g.MaNhanSu AS GhepMa, ISNULL(s.SoNgay, 0) AS SoNgay, ISNULL(s.Tong, 0) AS Tong,
                   COUNT(*) OVER (PARTITION BY REPLACE(REPLACE(p.HoTen, N'đ', N'd'), N'Đ', N'D') COLLATE Latin1_General_CI_AI) AS SoTrungTen,
                   JSON_QUERY(CASE WHEN p.TrangThai = 0 THEN (SELECT TOP 5 CAST(n.Id AS VARCHAR(36)) AS Id, n.HoTen, n.MaNhanSu, n.TrongDa, CASE WHEN n.CCCD = p.CCCD THEN 1 ELSE 0 END AS KhopCccd, CASE WHEN n.SDT = p.SDT THEN 1 ELSE 0 END AS KhopSdt, CASE WHEN n.NgaySinh = p.NgaySinh THEN 1 ELSE 0 END AS KhopSinh
                       FROM #ns n WHERE n.CCCD = p.CCCD OR n.TenG = REPLACE(REPLACE(LTRIM(RTRIM(p.HoTen)), N'đ', N'd'), N'Đ', N'D') COLLATE Latin1_General_CI_AI ORDER BY CASE WHEN n.CCCD = p.CCCD THEN 0 WHEN n.SDT = p.SDT THEN 1 ELSE 2 END, n.TrongDa DESC, n.HoTen FOR JSON PATH) END) AS GoiY
            FROM dbo.CL_SLLT_NGUOI p LEFT JOIN #ns g ON g.Id = p.NhanSuId LEFT JOIN #sl s ON s.Khoa = p.Khoa WHERE p.NguonId = @Id ORDER BY p.TrangThai, p.HoTen FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS Ds,
            JSON_QUERY(ISNULL((SELECT CAST(n.Id AS VARCHAR(36)) AS Id, n.HoTen, n.MaNhanSu FROM #ns n WHERE n.TrongDa = 1 ORDER BY n.HoTen FOR JSON PATH), N'[]')) AS DuAn
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json; RETURN;
    END
    IF @iLenh = 'viec'
    BEGIN
        SELECT (SELECT @Duyet AS Duyet, JSON_QUERY(ISNULL((SELECT w.Id, w.Cot, CAST(w.CongViecId AS VARCHAR(36)) AS CongViecId, JSON_QUERY(w.CungNhom) AS CungNhom, w.NguoiSua, CONVERT(VARCHAR(19), w.NgaySua, 126) AS NgaySua,
                ISNULL((SELECT SUM(g.SoLuong) FROM dbo.CL_SLLT_GOC g WHERE g.NguonId = w.NguonId AND g.Cot = w.Cot AND g.Mat = 0), 0) AS Tong FROM dbo.CL_SLLT_VIEC w WHERE w.NguonId = @Id ORDER BY w.Id FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS Ds,
            JSON_QUERY(ISNULL((SELECT CAST(c.Id AS VARCHAR(36)) AS Id, LTRIM(RTRIM(c.TenGoi)) AS Ten, c.DinhMuc AS DonViTinh, CASE WHEN d.CongViecId IS NULL THEN 0 ELSE 1 END AS TrongDa, CASE WHEN ISNULL(q.Cach, CASE WHEN c.LoaiChamCongId = 2 THEN 'SANLUONG' ELSE 'GIO' END) IN ('GIO', 'KY') THEN 0 ELSE 1 END AS Tien
                FROM dbo.DM_CONGVIEC c LEFT JOIN dbo.DM_CONGVIEC_QUYDOI q ON q.CongViecId = c.Id LEFT JOIN (SELECT DISTINCT v.CongViecId FROM dbo.NHANSUCHINHLY n JOIN dbo.NHANSUCHINHLY_CONGVIEC v ON v.NhanSuChinhLyId = n.Id AND ISNULL(v.IsDeleted, 0) = 0 WHERE n.DuAnId = @Da AND ISNULL(n.IsDeleted, 0) = 0) d ON d.CongViecId = c.Id
                WHERE ISNULL(c.IsDeleted, 0) = 0 ORDER BY CASE WHEN d.CongViecId IS NULL THEN 1 ELSE 0 END, c.TenGoi FOR JSON PATH), N'[]')) AS DanhMuc
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json; RETURN;
    END
    IF @iLenh = 'o' AND TRY_CONVERT(BIGINT, JSON_VALUE(@j, '$.OId')) IS NOT NULL   -- 16/12: lịch sử một ô (lienthong_o_lichsu_16-12.sql) — đổi trạng thái / số + lần ghi bảng công
    BEGIN
        DECLARE @Oid BIGINT = TRY_CONVERT(BIGINT, JSON_VALUE(@j, '$.OId'));
        SELECT (SELECT JSON_QUERY(ISNULL((SELECT TOP 200 * FROM (
                SELECT CONVERT(VARCHAR(19), l.Luc, 126) AS Luc, 'TT' AS Loai, l.TrangThaiCu, l.TrangThai, l.SoNguonCu, l.SoNguon, l.SoDangCoCu, l.SoDangCo, l.LyDo, CAST(NULL AS NVARCHAR(100)) AS Nguoi, l.Id AS Thu
                FROM dbo.CL_SLLT_O_LS l WHERE l.OId = @Oid AND l.NguonId = @Id
                UNION ALL
                SELECT CONVERT(VARCHAR(19), g.Luc, 126), CASE WHEN g.HoanTac = 1 THEN 'HT' ELSE 'GHI' END, NULL, NULL, NULL, NULL, ISNULL(g.Cu, 0) + ISNULL(g.CuOT, 0), ISNULL(g.Moi, 0) + ISNULL(g.MoiOT, 0), NULL, n.Nguoi, g.Id
                FROM dbo.CL_SLLT_GHI g JOIN dbo.CL_SLLT_LAN n ON n.Id = g.LanId AND n.NguonId = @Id WHERE g.OId = @Oid) x ORDER BY x.Luc DESC, x.Thu DESC FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS LichSu
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json; RETURN;
    END
    IF @iLenh = 'o'
    BEGIN
        DECLARE @Loc VARCHAR(20) = ISNULL(JSON_VALUE(@j, '$.Loc'), 'canxem');
        SELECT (SELECT @Duyet AS Duyet, JSON_QUERY(ISNULL((SELECT o.TrangThai, COUNT(*) AS So FROM dbo.CL_SLLT_O o WHERE o.NguonId = @Id GROUP BY o.TrangThai FOR JSON PATH), N'[]')) AS Dem,
            JSON_QUERY(ISNULL((SELECT TOP 1000 o.Id, CONVERT(VARCHAR(10), o.Ngay, 23) AS Ngay, t.HoTen, t.MaNhanSu, LTRIM(RTRIM(c.TenGoi)) AS Viec, o.SoNguon, o.SoDangCo, o.SoDaGhi, o.TrangThai, o.LyDo, o.AnhHuongTien, CONVERT(VARCHAR(19), o.LucGhi, 126) AS LucGhi,
                       (SELECT COUNT(*) FROM dbo.CL_SLLT_O_LS l WHERE l.OId = o.Id) + (SELECT COUNT(*) FROM dbo.CL_SLLT_GHI g WHERE g.OId = o.Id) AS SoLS
                FROM dbo.CL_SLLT_O o LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = o.NhanSuId LEFT JOIN dbo.DM_CONGVIEC c ON c.Id = o.CongViecId
                WHERE o.NguonId = @Id AND ((@Loc = 'tatca') OR (@Loc = 'choduyet' AND o.TrangThai = 'CHODUYET') OR (@Loc = 'daghi' AND o.TrangThai IN ('DAGHI', 'KHOP')) OR (@Loc = 'giu' AND o.TrangThai IN ('GIUTAY', 'HOANTAC'))
                      OR (@Loc = 'canxem' AND o.TrangThai IN ('XUNGDOT', 'KHOA', 'CHUAGIAO', 'NGOAIDA', 'MAT', 'LOI'))) ORDER BY o.Ngay DESC, t.HoTen FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS Ds
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END
    IF @iLenh = 'lan'   -- cửa sổ «Lịch sử đồng bộ»: lọc theo loại, khoảng ngày; tải thêm theo Truoc
    BEGIN
        DECLARE @lo VARCHAR(10) = NULLIF(JSON_VALUE(@j, '$.Loai'), ''), @tn DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Tu')), @dn DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Den')), @tr BIGINT = TRY_CONVERT(BIGINT, JSON_VALUE(@j, '$.Truoc'));
        SELECT (SELECT @Duyet AS Duyet, JSON_QUERY(ISNULL((SELECT TOP 50 l.Id, CONVERT(VARCHAR(19), l.Luc, 126) AS Luc, l.Loai, ISNULL(t.HoTen, l.Nguoi) AS Nguoi, l.SoGhi, l.GhiChu, CONVERT(VARCHAR(19), l.HoanTacLuc, 126) AS HoanTacLuc, l.NguoiHoanTac
            FROM dbo.CL_SLLT_LAN l LEFT JOIN dbo.TAIKHOAN a ON a.UserName = l.Nguoi AND ISNULL(a.IsDeleted, 0) = 0 LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId
            WHERE l.NguonId = @Id AND (@lo IS NULL OR l.Loai = @lo OR (@lo = 'GHI' AND l.Loai IN ('TUDONG', 'DUYET', 'HOANTAC')) OR (@lo = 'KETNOI' AND l.Loai IN ('LOI', 'NOILAI', 'CAUHINH')) OR (@lo = 'GHEPCA' AND l.Loai IN ('GHEP', 'VIEC')))
              AND (@tn IS NULL OR l.Luc >= @tn) AND (@dn IS NULL OR l.Luc < DATEADD(DAY, 1, @dn)) AND (@tr IS NULL OR l.Id < @tr) ORDER BY l.Id DESC FOR JSON PATH), N'[]')) AS Ds FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END
    IF @iLenh = 'lan-ct'   -- từng ô của một lần: số cũ → số mới
    BEGIN
        DECLARE @lct BIGINT = TRY_CONVERT(BIGINT, JSON_VALUE(@j, '$.LanId'));
        IF NOT EXISTS (SELECT 1 FROM dbo.CL_SLLT_LAN WHERE Id = @lct AND NguonId = @Id) THROW 52346, N'Không tìm thấy lần đồng bộ.', 1;
        SELECT ISNULL((SELECT TOP 1000 * FROM (
                SELECT CONVERT(VARCHAR(10), g.Ngay, 23) AS Ngay, p.HoTen, ISNULL(LTRIM(RTRIM(c.TenGoi)), g.Cot) AS Viec, s.Cu, s.Moi, s.Loai, CAST(0 AS BIT) AS HoanTac FROM dbo.CL_SLLT_GOC_LS s JOIN dbo.CL_SLLT_GOC g ON g.Id = s.GocId JOIN dbo.CL_SLLT_NGUOI p ON p.NguonId = g.NguonId AND p.Khoa = g.Khoa
                LEFT JOIN dbo.CL_SLLT_VIEC w ON w.NguonId = g.NguonId AND w.Cot = g.Cot LEFT JOIN dbo.DM_CONGVIEC c ON c.Id = w.CongViecId WHERE s.LanId = @lct
                UNION ALL
                SELECT CONVERT(VARCHAR(10), o.Ngay, 23), t.HoTen, LTRIM(RTRIM(c.TenGoi)), ISNULL(h.Cu, 0) + ISNULL(h.CuOT, 0), ISNULL(h.Moi, 0) + ISNULL(h.MoiOT, 0), 'GHI', h.HoanTac FROM dbo.CL_SLLT_GHI h JOIN dbo.CL_SLLT_O o ON o.Id = h.OId LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = o.NhanSuId LEFT JOIN dbo.DM_CONGVIEC c ON c.Id = o.CongViecId WHERE h.LanId = @lct) z
            ORDER BY z.Ngay DESC, z.HoTen FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]') AS Json; RETURN;
    END
    IF @iLenh = 'ngay' BEGIN IF @Duyet = 0 AND @q & 4 = 0 THROW 52342, N'Bạn chỉ có quyền xem.', 1; UPDATE dbo.CL_SLLT_NGUON SET YeuCau = SYSDATETIME() WHERE Id = @Id; SELECT N'{"Ok":1}' AS Json; RETURN; END

    IF @Duyet = 0 THROW 52343, N'Bạn chưa có quyền duyệt chấm công dự án này.', 1;
    DECLARE @sg INT = 0, @sl INT = 0, @li BIGINT, @Ids NVARCHAR(MAX) = ISNULL(JSON_QUERY(@j, '$.Ids'), N'[]');
    IF @iLenh = 'ghep'   -- Ds [{Id, NhanSuId | null, BoQua}]
    BEGIN
        IF EXISTS (SELECT 1 FROM OPENJSON(@j, '$.Ds') WITH (NhanSuId UNIQUEIDENTIFIER) x WHERE x.NhanSuId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU t WHERE t.Id = x.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0)) THROW 52344, N'Có người không còn hồ sơ nhân sự.', 1;
        UPDATE p SET NhanSuId = x.NhanSuId, TrangThai = CASE WHEN x.NhanSuId IS NOT NULL THEN 1 WHEN x.BoQua = 1 THEN 2 ELSE 0 END, NguoiGhep = @u, LucGhep = SYSDATETIME()
        FROM dbo.CL_SLLT_NGUOI p JOIN OPENJSON(@j, '$.Ds') WITH (Id BIGINT, NhanSuId UNIQUEIDENTIFIER, BoQua BIT) x ON x.Id = p.Id WHERE p.NguonId = @Id;
        INSERT dbo.CL_SLLT_LAN (NguonId, Loai, Nguoi, GhiChu) VALUES (@Id, 'GHEP', @u, CONCAT(N'Ghép / đổi ', @@ROWCOUNT, N' người'));
        EXEC dbo.sp_CL_SLLT_Ghi @NguonId = @Id, @Tra = 0, @oGhi = @sg OUTPUT, @oLoi = @sl OUTPUT, @oLan = @li OUTPUT;
    END
    ELSE IF @iLenh = 'ghep-viec'   -- Ds [{Id, CongViecId, CungNhom:[...]}]
    BEGIN
        UPDATE w SET CongViecId = x.CongViecId, CungNhom = x.CungNhom, NguoiSua = @u, NgaySua = SYSDATETIME() FROM dbo.CL_SLLT_VIEC w JOIN OPENJSON(@j, '$.Ds') WITH (Id BIGINT, CongViecId UNIQUEIDENTIFIER, CungNhom NVARCHAR(MAX) AS JSON) x ON x.Id = w.Id WHERE w.NguonId = @Id;
        INSERT dbo.CL_SLLT_LAN (NguonId, Loai, Nguoi, GhiChu) VALUES (@Id, 'VIEC', @u, N'Đổi cách ghép công đoạn');
        EXEC dbo.sp_CL_SLLT_Ghi @NguonId = @Id, @Tra = 0, @oGhi = @sg OUTPUT, @oLoi = @sl OUTPUT, @oLan = @li OUTPUT;
    END
    ELSE IF @iLenh = 'chapnhan'   -- đọc lại từ đầu và nhận cả số 0 / danh sách thiếu người của nguồn
    BEGIN
        UPDATE dbo.CL_SLLT_NGUON SET ChapNhan = 1, YeuCau = SYSDATETIME() WHERE Id = @Id AND CanChapNhan = 1; IF @@ROWCOUNT = 0 THROW 52347, N'Không còn gì cần chấp nhận.', 1;
        INSERT dbo.CL_SLLT_LAN (NguonId, Loai, Nguoi, GhiChu) VALUES (@Id, 'CAUHINH', @u, N'Chấp nhận số mới của hệ thống nguồn');
    END
    ELSE IF @iLenh = 'ghi' EXEC dbo.sp_CL_SLLT_Ghi @NguonId = @Id, @Nguoi = @u, @Ids = @Ids, @Ep = 1, @Loai = 'DUYET', @Tra = 0, @oGhi = @sg OUTPUT, @oLoi = @sl OUTPUT, @oLan = @li OUTPUT;
    ELSE IF @iLenh = 'giu'
    BEGIN UPDATE dbo.CL_SLLT_O SET GiuKhi = SoNguon, TrangThai = 'GIUTAY', LyDo = N'Người quản lý chọn giữ số nhập tay.' WHERE NguonId = @Id AND TrangThai IN ('XUNGDOT', 'CHODUYET', 'MAT') AND Id IN (SELECT TRY_CONVERT(BIGINT, value) FROM OPENJSON(@Ids)); SET @sg = @@ROWCOUNT; END
    ELSE IF @iLenh = 'hoantac'
    BEGIN
        DECLARE @Lan BIGINT = TRY_CONVERT(BIGINT, JSON_VALUE(@j, '$.LanId')), @LanM BIGINT, @g BIGINT, @o BIGINT, @a FLOAT, @b FLOAT, @m1 FLOAT, @dt FLOAT, @ok INT = 0, @bo INT = 0, @ld NVARCHAR(400), @tong FLOAT;
        IF NOT EXISTS (SELECT 1 FROM dbo.CL_SLLT_LAN WHERE Id = @Lan AND NguonId = @Id AND HoanTacLuc IS NULL AND Loai IN ('TUDONG', 'DUYET')) THROW 52345, N'Lần này không hoàn tác được hoặc đã hoàn tác.', 1;
        INSERT dbo.CL_SLLT_LAN (NguonId, Loai, Nguoi) VALUES (@Id, 'HOANTAC', @u); SET @LanM = SCOPE_IDENTITY();
        DECLARE ch CURSOR LOCAL STATIC FOR SELECT Id, OId, ISNULL(Cu, 0), ISNULL(CuOT, 0), ISNULL(Moi, 0) + ISNULL(MoiOT, 0), DaGhiTruoc FROM dbo.CL_SLLT_GHI WHERE LanId = @Lan AND HoanTac = 0 ORDER BY Id DESC;
        OPEN ch; FETCH NEXT FROM ch INTO @g, @o, @a, @b, @m1, @dt;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            BEGIN TRY
                SET @tong = @a + @b;
                EXEC dbo.sp_CL_SLLT_GhiMot @OId = @o, @LanId = @LanM, @Nguoi = @u, @GiaTri = @tong, @KyVong = @m1, @KL = @a, @OT = @b, @LyDo = N'Hoàn tác lần đồng bộ';
                UPDATE dbo.CL_SLLT_GHI SET HoanTac = 1 WHERE Id = @g;
                UPDATE dbo.CL_SLLT_O SET SoDaGhi = @dt, GiuKhi = SoNguon, TrangThai = 'HOANTAC', LyDo = N'Đã hoàn tác, giữ nguyên tới khi nguồn đổi số.' WHERE Id = @o; SET @ok += 1;
            END TRY
            BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; SELECT @bo += 1, @ld = ERROR_MESSAGE(); END CATCH
            FETCH NEXT FROM ch INTO @g, @o, @a, @b, @m1, @dt;
        END
        CLOSE ch; DEALLOCATE ch;
        UPDATE dbo.CL_SLLT_LAN SET SoGhi = @ok, GhiChu = CONCAT(N'Hoàn tác lần ', @Lan, CASE WHEN @bo > 0 THEN CONCAT(N', ', @bo, N' ô giữ nguyên: ', @ld) END) WHERE Id = @LanM;
        IF @bo = 0 UPDATE dbo.CL_SLLT_LAN SET HoanTacLuc = SYSDATETIME(), NguoiHoanTac = @u WHERE Id = @Lan;
        SELECT @sg = @ok, @sl = @bo, @li = @LanM;
    END
    ELSE BEGIN; THROW 52399, N'Lệnh không hợp lệ.', 1; END
    SELECT (SELECT 1 AS Ok, @sg AS SoGhi, @sl AS SoLoi, @li AS LanId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
/* SYS_MENU (admin bật / tắt ở Phân quyền). Chủ dự án 16/12: «hãy phân giúp cho tôi, admin cập nhật sau» → chỉ cấp các nhóm đang dùng cho chấm công / điều hành:
   · Xem + Duyệt: Quản lý chấm công dự án, Chấm công, Dự án – Điều phối, Ban Giám đốc, Hỗ trợ quản lý (như admin) · Chỉ xem: Chấm công (xem)
   · Xem + Duyệt + Cập nhật (khai báo kết nối, khoá, bật / tắt): Admin · Toàn quyền, Điều hành (CEO)
   · KHÔNG cấp vai trò cũ (Hành chính, Developer, Triển khai…) dù màn gốc có. Hạn chế riêng của từng người ở màn gốc vẫn giữ; phần cấp thêm riêng không chép. */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @M VARCHAR(100) = 'chamcongnhansuchinhly_lienthongsanluongcontroller', @G VARCHAR(100) = 'chamcongnhansuchinhlycontroller';
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @G) THROW 50001, N'Thiếu dòng SYS_MENU màn gốc.', 1;
BEGIN TRAN;
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @M)
BEGIN
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    SELECT @M, 'chamcongnhansuchinhly', 'lienthongsanluong', N'Đồng bộ sản lượng', NhomQuyenId, Sort, 1, 0, 1, 0, 1, 0, 1, 0 FROM dbo.SYS_MENU WHERE ControllerName = @G;   -- IsShowMenu bật sau khi cài BE + FE
    INSERT dbo.PHANQUYEN (VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    SELECT v.Id, @M, 1, 0, m.CapNhat, 0, m.Duyet, 0
    FROM (VALUES (N'Nhóm · Quản lý chấm công dự án', 0, 1), (N'Nhóm · Chấm công', 0, 1), (N'Nhóm · Dự án – Điều phối', 0, 1), (N'Nhóm · Ban Giám đốc', 0, 1), (N'Nhóm · Hỗ trợ quản lý (như admin)', 0, 1),
                 (N'Nhóm · Chấm công (xem)', 0, 0), (N'Admin · Toàn quyền', 1, 1), (N'Điều hành (CEO)', 1, 1)) m (Ten, CapNhat, Duyet)
    JOIN dbo.VAITRO v ON v.TenGoi = m.Ten AND ISNULL(v.IsDeleted, 0) = 0
    WHERE NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN q WHERE q.VaiTroId = v.Id AND q.ControllerName = @M);
    INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, MaThem, HetHan, LyDo, NguoiSua, NgaySua) SELECT r.TaiKhoanId, @M, r.MaBo & 21, 0, r.HetHan, N'16/12/2026 giữ hạn chế riêng của màn gốc [sllt-1612]', 'claude:sllt', GETDATE()
    FROM dbo.HT_QUYEN_RIENG r WHERE r.ControllerName = @G AND r.MaBo & 21 > 0 AND NOT EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG q WHERE q.TaiKhoanId = r.TaiKhoanId AND q.ControllerName = @M);
END
COMMIT;
GO
/* PHỤC HỒI (gỡ chức năng; số đã ghi vào bảng công vẫn giữ — muốn trả số thì bấm «Hoàn tác» từng lần TRƯỚC khi gỡ):
DROP PROCEDURE dbo.sp_CL_SLLT; DROP PROCEDURE dbo.sp_CL_SLLT_Job; DROP PROCEDURE dbo.sp_CL_SLLT_Ghi; DROP PROCEDURE dbo.sp_CL_SLLT_Nhan; DROP PROCEDURE dbo.sp_CL_SLLT_GhiMot; DROP FUNCTION dbo.fn_CL_SLLT_Khoa;
DROP SECURITY POLICY dbo.pol_CL_SLLT;
DROP TABLE dbo.CL_SLLT_GHI, dbo.CL_SLLT_LAN, dbo.CL_SLLT_O, dbo.CL_SLLT_GOC_LS, dbo.CL_SLLT_GOC, dbo.CL_SLLT_VIEC, dbo.CL_SLLT_NGUOI, dbo.CL_SLLT_NGUON;
DELETE dbo.HT_QUYEN_RIENG WHERE ControllerName = 'chamcongnhansuchinhly_lienthongsanluongcontroller'; DELETE dbo.PHANQUYEN WHERE ControllerName = 'chamcongnhansuchinhly_lienthongsanluongcontroller'; DELETE dbo.SYS_MENU WHERE ControllerName = 'chamcongnhansuchinhly_lienthongsanluongcontroller'; */
