/* =====================================================================================================
   14/12/2026 — Claude hỗ trợ: (1) cảnh báo công việc / dòng giờ khai trùng, (2) tóm tắt tuần từng nhân viên gửi trưởng phòng
   Chủ dự án yêu cầu 14/12: «kết nối nhờ API, nhờ Claude cảnh báo việc trùng, tiết kiệm token nhất + tóm tắt hàng tuần gửi trưởng phòng».
   Nền: rà soát RaSoat_ViecLapLai_TheoNguoi_14-12.md (716 giờ khai trùng cùng ngày, 75 việc tạo trùng…).

   TIẾT KIỆM TOKEN — thứ tự:
     1. QUY TẮC (miễn phí, SQL): cùng người · cùng ngày · cùng nội dung (bỏ dấu, hoa/thường, dấu câu) → trùng chắc chắn;
        cùng người · cùng dự án · cùng tên việc · tạo cách nhau ≤ 3 ngày → trùng chắc chắn. KHÔNG gọi AI.
     2. AI chỉ cho cặp MƠ HỒ: cùng người, cùng ngày, khác chữ nhưng trùng ≥ 50 % từ (hoặc tên việc gần giống) → gửi Claude.
        Mỗi cặp chỉ hỏi MỘT LẦN (khoá AI_CV_TRUNG.Khoa, kể cả cặp AI kết luận «không trùng»).
     3. Dữ liệu gửi đi gọn: không tên người (BE đặt bí danh N1, N2…), cắt chữ, không mã dự án đầy đủ.
     4. BE dùng Message Batches (giảm 50 %), mô hình mặc định claude-haiku-5-5, effort low, kết quả JSON ngắn; trần token / tháng.
   Người nhận tóm tắt = dbo.fn_QCV_NguoiDuyetMacDinh (người quản lý trực tiếp → lãnh đạo phòng) — cùng nguồn với thông báo sự kiện nhân viên.
   Cấu hình: HT_CAUHINH_CHUNG khoá AI_CONGVIEC (thẻ trong Cấu hình chung). Khoá API: biến môi trường ANTHROPIC_API_KEY trên máy chủ BE (như trợ lý Hỏi AI).

   BẢN 2 (chủ dự án 14/12 chiều «… khai báo trong phần mềm, bảo mật, bảng tóm tắt mỗi ngày khi đăng nhập, cảnh báo khi lập việc …»):
     · HT_AI_KHOA: khoá Claude khai báo TRONG PHẦN MỀM (chỉ quản trị), lưu đã mã hoá AES-GCM ở BE (dạng «ai1:…», SQL không thấy khoá thật),
       không bao giờ trả về màn hình (chỉ 4 ký tự cuối), nhật ký HT_AI_KHOA_LS; công tắc Bat tắt mọi chức năng Claude toàn hệ thống.
     · ai-homnay: bảng «Hôm nay của bạn» (hỏi – đáp tự động, SQL thuần, KHÔNG tốn token) + lưu ảnh chụp theo ngày AI_CV_HOMNAY để gọi lại.
     · Bản 3 (14/12 tối): «Hôm nay của bạn» thêm thống kê việc tồn (theo tuổi quá hạn · dự án · trạng thái; người quản lý: tồn từng nhân viên), tự hiện mỗi lần đăng nhập.
     · ai-tuongtu: khi lập việc — có việc tương tự đang mở / việc lặp lại nhiều lần → gợi ý (không chặn lưu).
     · Quy tắc «dòng giờ trùng» bỏ phần đã có ở «Gợi ý xem lại giờ công» (CV_NGOAILE loại TRUNG: cùng việc · ngày · giờ · nội dung) để không báo hai lần.
   Idempotent. ĐÃ CHẠY: DEV 14/12 (bản 2, md5 sp_AI_CongViec 54480F42) · PROD 14/12 ✓ (md5 khớp)
   ===================================================================================================== */
SET XACT_ABORT ON;
GO
IF OBJECT_ID('dbo.AI_CV_TRUNG') IS NULL
CREATE TABLE dbo.AI_CV_TRUNG (
    Id BIGINT IDENTITY(1,1) PRIMARY KEY,
    Khoa NVARCHAR(200) NOT NULL,                 -- khoá chống hỏi / báo lại
    Loai VARCHAR(10) NOT NULL,                   -- DONG (dòng giờ trùng) · VIEC (việc tạo trùng) · AI_DONG · AI_VIEC
    Nguon VARCHAR(5) NOT NULL,                   -- LUAT · AI
    NguoiId UNIQUEIDENTIFIER NOT NULL,
    Ngay DATE NULL,
    KetLuan TINYINT NOT NULL DEFAULT 1,          -- 1 trùng · 0 AI kết luận không trùng (giữ để không hỏi lại)
    SoMuc INT NOT NULL DEFAULT 2,
    GioThua FLOAT NULL,                          -- giờ có thể bị tính hai lần (tổng − dòng lớn nhất)
    DsId NVARCHAR(MAX) NULL,                     -- JSON mảng Id dòng giờ (DONG) hoặc Id công việc (VIEC)
    MoTa NVARCHAR(500) NULL,
    LyDo NVARCHAR(300) NULL,                     -- lý do AI nêu
    TrangThai TINYINT NOT NULL DEFAULT 0,        -- 0 mới · 1 đã xử lý · 2 không phải trùng (người dùng bỏ qua)
    NguoiXuLy NVARCHAR(256) NULL, NgayXuLy DATETIME NULL, GhiChuXuLy NVARCHAR(300) NULL,
    LoId BIGINT NULL,
    NgayTao DATETIME NOT NULL DEFAULT GETDATE());
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_AI_CV_TRUNG_Khoa')
    CREATE UNIQUE INDEX UX_AI_CV_TRUNG_Khoa ON dbo.AI_CV_TRUNG (Khoa);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_AI_CV_TRUNG_Nguoi')
    CREATE INDEX IX_AI_CV_TRUNG_Nguoi ON dbo.AI_CV_TRUNG (NguoiId, TrangThai, KetLuan) INCLUDE (Ngay, GioThua);
GO
IF OBJECT_ID('dbo.AI_CV_TOMTAT') IS NULL
CREATE TABLE dbo.AI_CV_TOMTAT (
    Id BIGINT IDENTITY(1,1) PRIMARY KEY,
    Tuan DATE NOT NULL,                          -- thứ Hai đầu tuần
    NguoiId UNIQUEIDENTIFIER NOT NULL,           -- nhân viên
    NguoiNhanId UNIQUEIDENTIFIER NULL,           -- trưởng phòng / người quản lý trực tiếp
    NoiDung NVARCHAR(MAX) NOT NULL,
    Nguon VARCHAR(5) NOT NULL,                   -- AI · SQL (không có khoá / AI lỗi → tóm tắt bằng số)
    SoLieu NVARCHAR(MAX) NULL,                   -- JSON số liệu SQL (giờ, ngày, xong, quá hạn, trùng)
    LoId BIGINT NULL,
    NgayTao DATETIME NOT NULL DEFAULT GETDATE());
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_AI_CV_TOMTAT')
    CREATE UNIQUE INDEX UX_AI_CV_TOMTAT ON dbo.AI_CV_TOMTAT (Tuan, NguoiId);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_AI_CV_TOMTAT_Nhan')
    CREATE INDEX IX_AI_CV_TOMTAT_Nhan ON dbo.AI_CV_TOMTAT (NguoiNhanId, Tuan);
GO
IF OBJECT_ID('dbo.AI_CV_LO') IS NULL
CREATE TABLE dbo.AI_CV_LO (                     -- mỗi lần gửi Claude (một lô Message Batches) — theo dõi chi phí
    Id BIGINT IDENTITY(1,1) PRIMARY KEY,
    Loai VARCHAR(10) NOT NULL,                   -- TRUNG · TOMTAT
    Khoa NVARCHAR(100) NOT NULL,                 -- TRUNG|yyyy-MM-dd · TOMTAT|yyyy-MM-dd — chống gửi hai lần khi nhiều máy chủ
    BatchId NVARCHAR(200) NULL,
    MoHinh VARCHAR(60) NULL,
    SoYeuCau INT NOT NULL DEFAULT 0,
    DuLieu NVARCHAR(MAX) NULL,                   -- ánh xạ bí danh ↔ Id (ở lại máy chủ, KHÔNG gửi đi)
    TrangThai VARCHAR(10) NOT NULL DEFAULT 'TAO', -- TAO · CHO · XONG · LOI
    TokenVao INT NULL, TokenRa INT NULL, ChiPhiUSD DECIMAL(12,6) NULL,
    Loi NVARCHAR(1000) NULL,
    NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NgayXong DATETIME NULL);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_AI_CV_LO_Khoa')
    CREATE UNIQUE INDEX UX_AI_CV_LO_Khoa ON dbo.AI_CV_LO (Khoa);
GO
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'AI_CONGVIEC')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
    VALUES ('AI_CONGVIEC',
            N'{"Bat":true,"TrungBat":true,"TrungAI":true,"SoNgayQuet":14,"ToiDaCapAI":300,"TomTatBat":true,"TomTatAI":true,"TomTatThu":2,"TomTatGio":7,"MoHinh":"claude-haiku-5-5","TranTokenThang":3000000,"BaoNhanVien":true}',
            N'Claude hỗ trợ cảnh báo việc trùng + tóm tắt tuần gửi trưởng phòng (14/12/2026)', 'claude:ai-congviec', GETDATE());
GO
IF OBJECT_ID('dbo.HT_AI_KHOA') IS NULL
CREATE TABLE dbo.HT_AI_KHOA (                    -- MỘT dòng (Id = 1): khoá Claude của công ty
    Id TINYINT NOT NULL PRIMARY KEY CHECK (Id = 1),
    KhoaMaHoa NVARCHAR(1000) NULL,               -- «ai1:» + AES-GCM do BE mã hoá (khoá mã hoá ở máy chủ BE: SB_AI_KEY / SB_DB_KEY / nhúng) — SQL không giải được
    Cuoi4 NVARCHAR(8) NULL,                      -- 4 ký tự cuối để nhận biết
    Bat BIT NOT NULL DEFAULT 1,                  -- 0 = tắt MỌI chức năng Claude (trợ lý, tách việc, cảnh báo trùng, tóm tắt) — chỉ còn phần quy tắc / số liệu
    KiemTraLuc DATETIME NULL, KiemTraKq NVARCHAR(300) NULL,
    NguoiSua NVARCHAR(256) NULL, NgaySua DATETIME NULL);
IF OBJECT_ID('dbo.HT_AI_KHOA_LS') IS NULL
CREATE TABLE dbo.HT_AI_KHOA_LS (Id BIGINT IDENTITY PRIMARY KEY, HanhDong NVARCHAR(30) NOT NULL, Cuoi4 NVARCHAR(8) NULL, Bat BIT NULL,
    Nguoi NVARCHAR(256) NOT NULL, Luc DATETIME NOT NULL DEFAULT GETDATE(), IP NVARCHAR(60) NULL);   -- không lưu khoá
IF OBJECT_ID('dbo.AI_CV_HOMNAY') IS NULL
CREATE TABLE dbo.AI_CV_HOMNAY (                  -- ảnh chụp bảng «Hôm nay của bạn» theo ngày (gọi lại xem)
    UserId UNIQUEIDENTIFIER NOT NULL, Ngay DATE NOT NULL, NoiDung NVARCHAR(MAX) NOT NULL, LanCuoi DATETIME NOT NULL DEFAULT GETDATE(),
    CONSTRAINT PK_AI_CV_HOMNAY PRIMARY KEY (UserId, Ngay));
GO
/* chuẩn hoá chữ để so trùng theo quy tắc: bỏ dấu câu, khoảng trắng thừa (so bằng COLLATE Vietnamese_CI_AI → không phân biệt dấu / hoa) */
CREATE OR ALTER FUNCTION dbo.fn_AI_ChuanChu (@s NVARCHAR(4000))
RETURNS NVARCHAR(400)
WITH SCHEMABINDING
AS
BEGIN
    DECLARE @c NVARCHAR(40) = N'.,;:-_/\()[]{}"''!?*+•–—|#&%';
    DECLARE @t NVARCHAR(4000) = LOWER(LTRIM(RTRIM(TRANSLATE(ISNULL(@s, N''), @c, REPLICATE(N' ', LEN(@c))))));
    SET @t = REPLACE(REPLACE(REPLACE(@t, CHAR(13), N' '), CHAR(10), N' '), CHAR(9), N' ');
    WHILE CHARINDEX(N'  ', @t) > 0 SET @t = REPLACE(@t, N'  ', N' ');
    RETURN LEFT(@t, 400);
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_AI_CongViec
    @iLenh VARCHAR(30), @iJson NVARCHAR(MAX) = NULL, @iNguoi NVARCHAR(256) = NULL
AS
BEGIN
    /* Lệnh của máy chủ (chỉ @iNguoi = 'he-thong:ai', BE gọi thẳng, không qua API):
         ai-cauhinh · ai-luat (quét quy tắc + báo) · ai-ungvien (cặp mơ hồ cho Claude) · ai-luu (lưu kết luận Claude + báo)
         ai-tt-dulieu (dữ liệu tuần gọn theo người nhận) · ai-tt-luu (lưu tóm tắt + báo trưởng phòng)
         ai-lo-tao · ai-lo-cho · ai-lo-xong · ai-lo-thang
       Lệnh người dùng (qua /ChamCongNhanVien/ChamNhanhApi/ai-*):
         ai-trung-ds (của tôi + người tôi quản lý) · ai-trung-xl (đánh dấu đã xử lý / không phải trùng)
         ai-tt-ds (tóm tắt tuần tôi nhận / của tôi) · ai-thongke (quản trị: token, số cảnh báo) · ai-quet (quản trị: quét quy tắc ngay) */
    SET NOCOUNT ON;
    DECLARE @u NVARCHAR(256) = LTRIM(RTRIM(ISNULL(@iNguoi, N''))), @kq NVARCHAR(MAX);
    DECLARE @HeThong BIT = CASE WHEN @u = N'he-thong:ai' THEN 1 ELSE 0 END;
    DECLARE @TkMe UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @QuanTri BIT = CASE WHEN dbo.fn_HT_LaCeo(@u) = 1 OR dbo.fn_HT_LaQuanTriHeThong(@u) = 1 THEN 1 ELSE 0 END;
    DECLARE @cfg NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'AI_CONGVIEC');
    IF ISJSON(@cfg) <> 1 SET @cfg = N'{}';
    DECLARE @SoNgay INT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.SoNgayQuet') AS INT), 14);
    IF @SoNgay < 1 SET @SoNgay = 14; IF @SoNgay > 400 SET @SoNgay = 400;
    DECLARE @HomNay DATE = CAST(DATEADD(HOUR, 7, GETUTCDATE()) AS DATE);
    IF @iJson IS NULL OR ISJSON(@iJson) <> 1 SET @iJson = N'{}';

    IF @iLenh IN ('ai-cauhinh','ai-luat','ai-ungvien','ai-luu','ai-tt-dulieu','ai-tt-luu','ai-lo-tao','ai-lo-cho','ai-lo-xong','ai-lo-thang') AND @HeThong = 0
       AND NOT (@iLenh = 'ai-luat' AND @QuanTri = 1)
        THROW 52901, N'Lệnh chỉ dành cho máy chủ.', 1;
    IF @HeThong = 0 AND @TkMe IS NULL AND @iLenh <> 'ai-luat' THROW 52902, N'Hết phiên đăng nhập.', 1;

    /* ================= cấu hình + token tháng ================= */
    IF @iLenh = 'ai-cauhinh'
    BEGIN
        SELECT @kq = (SELECT CauHinh = JSON_QUERY(@cfg),
                             TokenThang = (SELECT ISNULL(SUM(ISNULL(TokenVao, 0) + ISNULL(TokenRa, 0)), 0) FROM dbo.AI_CV_LO WHERE NgayTao >= DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1))
                      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        SELECT @kq; RETURN;
    END

    /* ================= 1. quét QUY TẮC (miễn phí) ================= */
    IF @iLenh IN ('ai-luat', 'ai-quet')
    BEGIN
        IF @iLenh = 'ai-quet' AND @QuanTri = 0 THROW 52903, N'Chỉ quản trị hệ thống được quét ngay.', 1;
        DECLARE @Tu DATE = DATEADD(DAY, -ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.SoNgay') AS INT), @SoNgay), @HomNay);
        IF @Tu < DATEADD(DAY, -400, @HomNay) SET @Tu = DATEADD(DAY, -400, @HomNay);
        DECLARE @moi TABLE (NguoiId UNIQUEIDENTIFIER, GioThua FLOAT);

        /* 1a. dòng giờ: cùng người, cùng ngày, cùng nội dung chuẩn hoá */
        ;WITH d AS (
            SELECT c.Id, c.CongViecId, t.Id NguoiId, CAST(c.NgayHoanThanh AS DATE) Ngay, CAST(ISNULL(c.SoGioCong, 0) AS FLOAT) Gio,
                   dbo.fn_AI_ChuanChu(c.TenCongViecCon) COLLATE Vietnamese_CI_AI Nd, LEFT(LTRIM(RTRIM(c.TenCongViecCon)), 200) Goc
            FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c
            JOIN dbo.TAIKHOAN t ON t.UserName = c.NguoiTao AND ISNULL(t.IsDeleted, 0) = 0
            WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayHoanThanh >= @Tu AND c.NgayHoanThanh < DATEADD(DAY, 1, @HomNay)
              AND ISNULL(c.SoGioCong, 0) > 0 AND LEN(LTRIM(RTRIM(ISNULL(c.TenCongViecCon, N'')))) >= 3),
        g AS (
            SELECT NguoiId, Ngay, Nd, COUNT(*) SoMuc, SUM(Gio) - MAX(Gio) GioThua, MIN(Goc) MoTa, MIN(CAST(Id AS NVARCHAR(36))) IdDau,
                   (SELECT '[' + STRING_AGG('"' + CAST(x.Id AS VARCHAR(36)) + '"', ',') WITHIN GROUP (ORDER BY x.Id) + ']' FROM d x
                    WHERE x.NguoiId = d.NguoiId AND x.Ngay = d.Ngay AND x.Nd = d.Nd) DsId
            FROM d GROUP BY NguoiId, Ngay, Nd HAVING COUNT(*) >= 2
               -- chỉ nhóm khác việc hoặc khác số giờ: nhóm «cùng việc · cùng giờ» đã có ở Gợi ý xem lại giờ công (CV_NGOAILE TRUNG)
               AND COUNT(DISTINCT CAST(CongViecId AS NVARCHAR(36)) + N'|' + CAST(Gio AS NVARCHAR(20))) >= 2)
        INSERT dbo.AI_CV_TRUNG (Khoa, Loai, Nguon, NguoiId, Ngay, SoMuc, GioThua, DsId, MoTa)
        OUTPUT inserted.NguoiId, inserted.GioThua INTO @moi
        SELECT N'DONG|' + IdDau,   -- khoá theo dòng nhỏ nhất của nhóm: thêm dòng trùng sau không báo lại
               'DONG', 'LUAT', NguoiId, Ngay, SoMuc, GioThua, DsId, MoTa
        FROM g
        WHERE NOT EXISTS (SELECT 1 FROM dbo.AI_CV_TRUNG z WHERE z.Khoa = N'DONG|' + g.IdDau);

        /* 1b. việc: cùng người làm, cùng dự án, cùng tên chuẩn hoá, tạo cách nhau ≤ 3 ngày */
        ;WITH v AS (
            SELECT v.Id, v.NguoiThucHienId NguoiId, v.DuAnId, v.NgayTao, dbo.fn_AI_ChuanChu(v.TenCongViec) COLLATE Vietnamese_CI_AI Ten, LEFT(v.TenCongViec, 200) Goc
            FROM dbo.DUAN_QUANLYCONGVIEC v
            WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.NguoiThucHienId IS NOT NULL AND v.NgayTao >= @Tu AND LEN(LTRIM(RTRIM(ISNULL(v.TenCongViec, N'')))) >= 6)
        INSERT dbo.AI_CV_TRUNG (Khoa, Loai, Nguon, NguoiId, Ngay, SoMuc, GioThua, DsId, MoTa)
        OUTPUT inserted.NguoiId, inserted.GioThua INTO @moi
        SELECT N'VIEC|' + CAST(a.Id AS NVARCHAR(36)) + N'|' + CAST(b.Id AS NVARCHAR(36)), 'VIEC', 'LUAT', a.NguoiId, CAST(b.NgayTao AS DATE), 2, NULL,
               N'["' + CAST(a.Id AS NVARCHAR(36)) + N'","' + CAST(b.Id AS NVARCHAR(36)) + N'"]', a.Goc
        FROM v a JOIN v b ON b.NguoiId = a.NguoiId AND ISNULL(b.DuAnId, '00000000-0000-0000-0000-000000000000') = ISNULL(a.DuAnId, '00000000-0000-0000-0000-000000000000')
                         AND b.Ten = a.Ten AND b.NgayTao > a.NgayTao AND b.NgayTao <= DATEADD(DAY, 3, a.NgayTao)
        WHERE NOT EXISTS (SELECT 1 FROM dbo.AI_CV_TRUNG z WHERE z.Khoa = N'VIEC|' + CAST(a.Id AS NVARCHAR(36)) + N'|' + CAST(b.Id AS NVARCHAR(36)));

        DECLARE @soMoi INT = (SELECT COUNT(*) FROM @moi);
        IF @soMoi > 0 AND ISNULL(JSON_VALUE(@cfg, '$.BaoNhanVien'), 'true') <> 'false' EXEC dbo.sp_AI_CongViec_BaoTrung;
        SELECT @kq = (SELECT Moi = @soMoi, GioThua = (SELECT ISNULL(SUM(GioThua), 0) FROM @moi) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        SELECT @kq; RETURN;
    END

    /* ================= 2. cặp MƠ HỒ cho Claude ================= */
    IF @iLenh = 'ai-ungvien'
    BEGIN
        DECLARE @Tu2 DATE = DATEADD(DAY, -@SoNgay, @HomNay), @ToiDa INT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.ToiDaCapAI') AS INT), 300);
        CREATE TABLE #l (Id UNIQUEIDENTIFIER PRIMARY KEY, NguoiId UNIQUEIDENTIFIER, Ngay DATE, Gio FLOAT, Nd NVARCHAR(400), Goc NVARCHAR(160), CvId UNIQUEIDENTIFIER);
        INSERT #l
        SELECT c.Id, t.Id, CAST(c.NgayHoanThanh AS DATE), CAST(ISNULL(c.SoGioCong, 0) AS FLOAT), dbo.fn_AI_ChuanChu(c.TenCongViecCon), LEFT(LTRIM(RTRIM(c.TenCongViecCon)), 160), c.CongViecId
        FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c JOIN dbo.TAIKHOAN t ON t.UserName = c.NguoiTao AND ISNULL(t.IsDeleted, 0) = 0
        WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayHoanThanh >= @Tu2 AND c.NgayHoanThanh < DATEADD(DAY, 1, @HomNay)
          AND ISNULL(c.SoGioCong, 0) > 0 AND LEN(LTRIM(RTRIM(ISNULL(c.TenCongViecCon, N'')))) >= 10;
        CREATE TABLE #w (Id UNIQUEIDENTIFIER, W NVARCHAR(100));
        INSERT #w SELECT DISTINCT l.Id, LEFT(s.value, 100) COLLATE Vietnamese_CI_AI FROM #l l CROSS APPLY STRING_SPLIT(l.Nd, N' ') s WHERE LEN(s.value) >= 2;
        CREATE TABLE #sw (Id UNIQUEIDENTIFIER PRIMARY KEY, N INT);
        INSERT #sw SELECT Id, COUNT(*) FROM #w GROUP BY Id;
        ;WITH p AS (
            SELECT a.Id A, b.Id B, a.NguoiId, a.Ngay
            FROM #l a JOIN #l b ON b.NguoiId = a.NguoiId AND b.Ngay = a.Ngay AND b.Id > a.Id
            WHERE a.Nd COLLATE Vietnamese_CI_AI <> b.Nd COLLATE Vietnamese_CI_AI),
        j AS (
            SELECT p.A, p.B, p.NguoiId, p.Ngay, COUNT(*) Chung
            FROM p JOIN #w wa ON wa.Id = p.A JOIN #w wb ON wb.Id = p.B AND wb.W = wa.W
            GROUP BY p.A, p.B, p.NguoiId, p.Ngay)
        SELECT TOP (@ToiDa) K = N'AI_DONG|' + CAST(j.A AS NVARCHAR(36)) + N'|' + CAST(j.B AS NVARCHAR(36)),
               j.NguoiId, j.Ngay, A = la.Goc, B = lb.Goc, Ga = la.Gio, Gb = lb.Gio,
               CungViec = CAST(CASE WHEN la.CvId = lb.CvId THEN 1 ELSE 0 END AS BIT),
               Va = LEFT(va.TenCongViec, 80), Vb = LEFT(vb.TenCongViec, 80),
               Tl = CAST(j.Chung AS FLOAT) / NULLIF(sa.N + sb.N - j.Chung, 0)
        INTO #cap
        FROM j JOIN #sw sa ON sa.Id = j.A JOIN #sw sb ON sb.Id = j.B
        JOIN #l la ON la.Id = j.A JOIN #l lb ON lb.Id = j.B
        LEFT JOIN dbo.DUAN_QUANLYCONGVIEC va ON va.Id = la.CvId LEFT JOIN dbo.DUAN_QUANLYCONGVIEC vb ON vb.Id = lb.CvId
        WHERE CAST(j.Chung AS FLOAT) / NULLIF(sa.N + sb.N - j.Chung, 0) >= 0.5
          AND NOT EXISTS (SELECT 1 FROM dbo.AI_CV_TRUNG z WHERE z.Khoa = N'AI_DONG|' + CAST(j.A AS NVARCHAR(36)) + N'|' + CAST(j.B AS NVARCHAR(36)))
          -- cặp đã nằm trong nhóm quy tắc thì không hỏi
          AND NOT EXISTS (SELECT 1 FROM dbo.AI_CV_TRUNG z WHERE z.Loai = 'DONG' AND z.NguoiId = j.NguoiId AND z.Ngay = j.Ngay
                          AND z.DsId LIKE N'%' + CAST(j.A AS NVARCHAR(36)) + N'%' AND z.DsId LIKE N'%' + CAST(j.B AS NVARCHAR(36)) + N'%')
        ORDER BY CAST(j.Chung AS FLOAT) / NULLIF(sa.N + sb.N - j.Chung, 0) DESC;
        SELECT @kq = (SELECT K, A, B, Ga, Gb, CungViec, Va = CASE WHEN CungViec = 1 THEN NULL ELSE Va END, Vb = CASE WHEN CungViec = 1 THEN NULL ELSE Vb END
                      FROM #cap FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]'); RETURN;
    END

    /* ================= 3. lưu kết luận Claude ================= */
    IF @iLenh = 'ai-luu'
    BEGIN
        -- @iJson {Lo, Kq:[{K, Trung (0/1), Ly}]}
        DECLARE @lo BIGINT = TRY_CAST(JSON_VALUE(@iJson, '$.Lo') AS BIGINT), @n2 INT;
        INSERT dbo.AI_CV_TRUNG (Khoa, Loai, Nguon, NguoiId, Ngay, KetLuan, SoMuc, GioThua, DsId, MoTa, LyDo, LoId)
        SELECT r.K, 'AI_DONG', 'AI', t.Id, CAST(ca.NgayHoanThanh AS DATE), CASE WHEN r.Trung = 1 THEN 1 ELSE 0 END, 2,
               CASE WHEN r.Trung = 1 THEN CASE WHEN ISNULL(ca.SoGioCong, 0) < ISNULL(cb.SoGioCong, 0) THEN ca.SoGioCong ELSE cb.SoGioCong END END,
               N'["' + PARSENAME(REPLACE(r.K, N'|', N'.'), 2) + N'","' + PARSENAME(REPLACE(r.K, N'|', N'.'), 1) + N'"]',
               LEFT(ca.TenCongViecCon, 200), LEFT(r.Ly, 300), @lo
        FROM OPENJSON(@iJson, '$.Kq') WITH (K NVARCHAR(200), Trung INT, Ly NVARCHAR(300)) r
        JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET ca ON CAST(ca.Id AS NVARCHAR(36)) = PARSENAME(REPLACE(r.K, N'|', N'.'), 2)
        JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET cb ON CAST(cb.Id AS NVARCHAR(36)) = PARSENAME(REPLACE(r.K, N'|', N'.'), 1)
        JOIN dbo.TAIKHOAN t ON t.UserName = ca.NguoiTao AND ISNULL(t.IsDeleted, 0) = 0
        WHERE r.K LIKE N'AI[_]DONG|%' AND NOT EXISTS (SELECT 1 FROM dbo.AI_CV_TRUNG z WHERE z.Khoa = r.K);
        SET @n2 = (SELECT COUNT(*) FROM dbo.AI_CV_TRUNG WHERE LoId = @lo AND KetLuan = 1);
        IF @n2 > 0 AND ISNULL(JSON_VALUE(@cfg, '$.BaoNhanVien'), 'true') <> 'false' EXEC dbo.sp_AI_CongViec_BaoTrung;
        SELECT @kq = (SELECT Trung = @n2 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER); SELECT @kq; RETURN;
    END

    /* ================= 4. dữ liệu tóm tắt tuần (gọn) ================= */
    IF @iLenh = 'ai-tt-dulieu'
    BEGIN
        DECLARE @Tuan DATE = TRY_CAST(JSON_VALUE(@iJson, '$.Tuan') AS DATE);
        IF @Tuan IS NULL SET @Tuan = DATEADD(DAY, -7, DATEADD(DAY, -((DATEPART(WEEKDAY, @HomNay) + @@DATEFIRST - 2) % 7), @HomNay));   -- thứ Hai tuần trước
        DECLARE @Cuoi DATE = DATEADD(DAY, 6, @Tuan);
        CREATE TABLE #d (NguoiId UNIQUEIDENTIFIER, CvId UNIQUEIDENTIFIER, Ngay DATE, Gio FLOAT, OT BIT, Nd NVARCHAR(160));
        INSERT #d
        SELECT t.Id, c.CongViecId, CAST(c.NgayHoanThanh AS DATE), CAST(ISNULL(c.SoGioCong, 0) AS FLOAT), ISNULL(c.IsOT, 0), LEFT(LTRIM(RTRIM(c.TenCongViecCon)), 160)
        FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c
        JOIN dbo.TAIKHOAN t ON t.UserName = c.NguoiTao AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1
        WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayHoanThanh >= @Tuan AND c.NgayHoanThanh < DATEADD(DAY, 1, @Cuoi);
        CREATE TABLE #nv (Id UNIQUEIDENTIFIER PRIMARY KEY, NhanId UNIQUEIDENTIFIER);
        INSERT #nv SELECT DISTINCT d.NguoiId, NULL FROM #d d
        WHERE NOT EXISTS (SELECT 1 FROM dbo.AI_CV_TOMTAT z WHERE z.Tuan = @Tuan AND z.NguoiId = d.NguoiId);
        UPDATE #nv SET NhanId = dbo.fn_QCV_NguoiDuyetMacDinh(Id);
        DELETE #nv WHERE NhanId IS NULL OR NhanId = Id
            OR NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.Id = #nv.NhanId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1);
        /* người hay khai giờ (8 tuần trước) mà tuần này chưa khai — tính bằng SQL, không gửi Claude; chỉ lần chạy đầu của tuần */
        CREATE TABLE #ck (Id UNIQUEIDENTIFIER PRIMARY KEY, NhanId UNIQUEIDENTIFIER, HoTen NVARCHAR(256));
        IF NOT EXISTS (SELECT 1 FROM dbo.AI_CV_TOMTAT WHERE Tuan = @Tuan)
        BEGIN
            INSERT #ck SELECT t.Id, NULL, ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName)
            FROM dbo.TAIKHOAN t
            WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1
              AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.NguoiTao = t.UserName AND ISNULL(c.IsDeleted, 0) = 0
                          AND c.NgayHoanThanh >= DATEADD(DAY, -56, @Tuan) AND c.NgayHoanThanh < @Tuan)
              AND NOT EXISTS (SELECT 1 FROM #d WHERE #d.NguoiId = t.Id);
            UPDATE #ck SET NhanId = dbo.fn_QCV_NguoiDuyetMacDinh(Id);
            DELETE #ck WHERE NhanId IS NULL OR NhanId = Id;
        END
        SELECT @kq = (
            SELECT Tuan = @Tuan, Den = @Cuoi,
                   Nhan = (SELECT r.NhanId Id,
                              ChuaKhai = (SELECT HoTen FROM #ck WHERE #ck.NhanId = r.NhanId FOR JSON PATH),
                              Nv = (SELECT n.Id,
                                        HoTen = (SELECT ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(HoLot, N'') + N' ' + ISNULL(Ten, N''))), N''), UserName) FROM dbo.TAIKHOAN WHERE Id = n.Id),
                                        Gio = (SELECT ROUND(SUM(Gio), 1) FROM #d WHERE NguoiId = n.Id),
                                        GioOT = (SELECT ROUND(SUM(Gio), 1) FROM #d WHERE NguoiId = n.Id AND OT = 1),
                                        SoNgay = (SELECT COUNT(DISTINCT Ngay) FROM #d WHERE NguoiId = n.Id),
                                        Xong = (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC v WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.NguoiThucHienId = n.Id AND v.TrangThaiId IN (4, 6)
                                                AND v.NgayHoanThanh >= @Tuan AND v.NgayHoanThanh < DATEADD(DAY, 1, @Cuoi)),
                                        QuaHan = (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC v WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.NguoiThucHienId = n.Id AND ISNULL(v.TrangThaiId, 0) <> 6
                                                  AND v.DuKienDenNgay < @HomNay),
                                        Trung = (SELECT COUNT(*) FROM dbo.AI_CV_TRUNG z WHERE z.NguoiId = n.Id AND z.KetLuan = 1 AND z.TrangThai = 0 AND z.Ngay BETWEEN @Tuan AND @Cuoi),
                                        GioTrung = (SELECT ROUND(ISNULL(SUM(z.GioThua), 0), 1) FROM dbo.AI_CV_TRUNG z WHERE z.NguoiId = n.Id AND z.KetLuan = 1 AND z.TrangThai = 0 AND z.Ngay BETWEEN @Tuan AND @Cuoi),
                                        Viec = (SELECT TOP 12 T = LEFT(v.TenCongViec, 90), Da = LEFT(da.MaDuAn, 24), G = ROUND(SUM(d.Gio), 1), N = COUNT(DISTINCT d.Ngay),
                                                       S = MAX(ISNULL(v.TrangThaiId, 0)),
                                                       Nd = (SELECT STRING_AGG(x.Nd, N' · ') FROM (SELECT DISTINCT TOP 3 d2.Nd FROM #d d2 WHERE d2.NguoiId = n.Id AND d2.CvId = d.CvId
                                                                                                  AND d2.Nd COLLATE Vietnamese_CI_AI <> LEFT(v.TenCongViec, 160) COLLATE Vietnamese_CI_AI) x)
                                                FROM #d d LEFT JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = d.CvId LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId
                                                WHERE d.NguoiId = n.Id GROUP BY d.CvId, v.TenCongViec, da.MaDuAn ORDER BY SUM(d.Gio) DESC FOR JSON PATH),
                                        SoViec = (SELECT COUNT(DISTINCT CvId) FROM #d WHERE NguoiId = n.Id)
                                    FROM #nv n WHERE n.NhanId = r.NhanId FOR JSON PATH)
                           FROM (SELECT NhanId FROM #nv UNION SELECT NhanId FROM #ck) r FOR JSON PATH)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        SELECT @kq; RETURN;
    END

    /* ================= 5. lưu tóm tắt + báo người nhận ================= */
    IF @iLenh = 'ai-tt-luu'
    BEGIN
        -- @iJson {Tuan, Lo, Kq:[{NguoiId, NhanId, NoiDung, Nguon, SoLieu}]}
        DECLARE @Tuan2 DATE = TRY_CAST(JSON_VALUE(@iJson, '$.Tuan') AS DATE), @lo2 BIGINT = TRY_CAST(JSON_VALUE(@iJson, '$.Lo') AS BIGINT);
        IF @Tuan2 IS NULL THROW 52904, N'Thiếu tuần.', 1;
        DECLARE @them TABLE (NguoiId UNIQUEIDENTIFIER, NhanId UNIQUEIDENTIFIER, NoiDung NVARCHAR(MAX));
        INSERT dbo.AI_CV_TOMTAT (Tuan, NguoiId, NguoiNhanId, NoiDung, Nguon, SoLieu, LoId)
        OUTPUT inserted.NguoiId, inserted.NguoiNhanId, inserted.NoiDung INTO @them
        SELECT @Tuan2, r.NguoiId, r.NhanId, LEFT(r.NoiDung, 4000), CASE WHEN r.Nguon = 'AI' THEN 'AI' ELSE 'SQL' END, r.SoLieu, @lo2
        FROM OPENJSON(@iJson, '$.Kq') WITH (NguoiId UNIQUEIDENTIFIER, NhanId UNIQUEIDENTIFIER, NoiDung NVARCHAR(MAX), Nguon VARCHAR(5), SoLieu NVARCHAR(MAX) AS JSON) r
        WHERE r.NguoiId IS NOT NULL AND NULLIF(LTRIM(r.NoiDung), N'') IS NOT NULL
          AND NOT EXISTS (SELECT 1 FROM dbo.AI_CV_TOMTAT z WHERE z.Tuan = @Tuan2 AND z.NguoiId = r.NguoiId);
        -- ChuaKhai: [{NhanId, Ten:"A, B"}] — người hay khai giờ mà tuần này chưa khai (SQL tính ở ai-tt-dulieu)
        DECLARE @ck2 TABLE (NhanId UNIQUEIDENTIFIER PRIMARY KEY, Ten NVARCHAR(2000), SoNguoi INT);
        INSERT @ck2 SELECT NhanId, LEFT(Ten, 2000), SoNguoi FROM OPENJSON(@iJson, '$.ChuaKhai') WITH (NhanId UNIQUEIDENTIFIER, Ten NVARCHAR(MAX), SoNguoi INT) WHERE NhanId IS NOT NULL;
        DECLARE @Lan INT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Lan') AS INT), 1);
        CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo VARCHAR(10), Khoa NVARCHAR(200));
        ;WITH h AS (
            SELECT h.NhanId, COUNT(*) SoNv,
                   STRING_AGG(CAST(ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))), N''), a.UserName) + N': ' + LEFT(h.NoiDung, 260) AS NVARCHAR(MAX)), CHAR(10)) Nd
            FROM @them h JOIN dbo.TAIKHOAN a ON a.Id = h.NguoiId WHERE h.NhanId IS NOT NULL GROUP BY h.NhanId),
        r AS (SELECT NhanId FROM h UNION SELECT NhanId FROM @ck2)
        INSERT #NhacGui
        SELECT r.NhanId,
               N'Tóm tắt tuần ' + FORMAT(@Tuan2, 'dd/MM') + N'–' + FORMAT(DATEADD(DAY, 6, @Tuan2), 'dd/MM')
                 + CASE WHEN @Lan > 1 THEN N' (bổ sung)' ELSE N'' END
                 + CASE WHEN h.SoNv > 0 THEN N': ' + CAST(h.SoNv AS NVARCHAR(10)) + N' nhân viên' ELSE N'' END
                 + CASE WHEN c.SoNguoi > 0 THEN N' · ' + CAST(c.SoNguoi AS NVARCHAR(10)) + N' chưa khai giờ' ELSE N'' END,
               LEFT(ISNULL(h.Nd, N'') + CASE WHEN c.Ten IS NOT NULL THEN CHAR(10) + N'Chưa khai giờ tuần này: ' + c.Ten ELSE N'' END, 2900),
               N'/QuanLyCongViec/Index?module=phanViec&sbaitt=' + CONVERT(NVARCHAR(10), @Tuan2, 23), 'info',
               N'ai-tt-' + CONVERT(NVARCHAR(10), @Tuan2, 23) + N'-' + CAST(@Lan AS NVARCHAR(3)) + N'-' + CAST(r.NhanId AS NVARCHAR(36))
        FROM r LEFT JOIN h ON h.NhanId = r.NhanId LEFT JOIN @ck2 c ON c.NhanId = r.NhanId
        WHERE ISNULL(h.SoNv, 0) > 0 OR c.SoNguoi > 0;
        DECLARE @sc TABLE (n INT);
        INSERT @sc EXEC dbo.sp_HT_Nhac_Gui N'ai-tomtat', N'NHAC';
        SELECT @kq = (SELECT Luu = (SELECT COUNT(*) FROM @them), Chuong = (SELECT TOP 1 n FROM @sc) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        SELECT @kq; RETURN;
    END

    /* ================= 6. lô gửi Claude ================= */
    IF @iLenh = 'ai-lo-tao'
    BEGIN
        DECLARE @kh NVARCHAR(100) = JSON_VALUE(@iJson, '$.Khoa');
        IF EXISTS (SELECT 1 FROM dbo.AI_CV_LO WHERE Khoa = @kh) BEGIN SELECT N'null'; RETURN; END
        INSERT dbo.AI_CV_LO (Loai, Khoa, MoHinh, SoYeuCau, DuLieu) VALUES (JSON_VALUE(@iJson, '$.Loai'), @kh, JSON_VALUE(@iJson, '$.MoHinh'),
            ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.SoYeuCau') AS INT), 0), JSON_QUERY(@iJson, '$.DuLieu'));
        SELECT CAST(SCOPE_IDENTITY() AS NVARCHAR(20)); RETURN;
    END
    IF @iLenh = 'ai-lo-cho'
    BEGIN
        SELECT @kq = (SELECT Id, Loai, Khoa, BatchId, MoHinh, DuLieu = JSON_QUERY(DuLieu), NgayTao FROM dbo.AI_CV_LO
                      WHERE TrangThai = 'CHO' AND NgayTao >= DATEADD(DAY, -3, GETDATE()) FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]'); RETURN;
    END
    IF @iLenh = 'ai-lo-xong'
    BEGIN
        UPDATE dbo.AI_CV_LO SET
            BatchId = ISNULL(JSON_VALUE(@iJson, '$.BatchId'), BatchId),
            TrangThai = ISNULL(JSON_VALUE(@iJson, '$.TrangThai'), TrangThai),
            TokenVao = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TokenVao') AS INT), TokenVao),
            TokenRa = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TokenRa') AS INT), TokenRa),
            ChiPhiUSD = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.ChiPhiUSD') AS DECIMAL(12, 6)), ChiPhiUSD),
            Loi = ISNULL(LEFT(JSON_VALUE(@iJson, '$.Loi'), 1000), Loi),
            NgayXong = CASE WHEN JSON_VALUE(@iJson, '$.TrangThai') IN ('XONG', 'LOI') THEN GETDATE() ELSE NgayXong END
        WHERE Id = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS BIGINT);
        SELECT N'{"Ok":1}'; RETURN;
    END
    IF @iLenh = 'ai-lo-thang'
    BEGIN
        SELECT CAST(ISNULL(SUM(ISNULL(TokenVao, 0) + ISNULL(TokenRa, 0)), 0) AS NVARCHAR(20)) FROM dbo.AI_CV_LO
        WHERE NgayTao >= DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1);
        RETURN;
    END

    /* ================= NGƯỜI DÙNG ================= */
    IF @iLenh = 'ai-trung-ds'
    BEGIN
        -- của tôi + người tôi là người quản lý / lãnh đạo phòng mặc định; quản trị xem tất cả khi TatCa = 1
        DECLARE @TatCa BIT = CASE WHEN @QuanTri = 1 AND JSON_VALUE(@iJson, '$.TatCa') IN ('1', 'true') THEN 1 ELSE 0 END;
        DECLARE @XemTt TINYINT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TrangThai') AS TINYINT), 0);
        -- người tôi quản lý: tính hàm người duyệt mặc định một lần / người (không theo từng dòng cảnh báo)
        DECLARE @nvql TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @nvql SELECT p.NguoiId FROM (SELECT DISTINCT NguoiId FROM dbo.AI_CV_TRUNG WHERE KetLuan = 1 AND TrangThai = @XemTt AND NguoiId <> ISNULL(@TkMe, NEWID())) p
        WHERE dbo.fn_QCV_NguoiDuyetMacDinh(p.NguoiId) = @TkMe;
        IF JSON_VALUE(@iJson, '$.Dem') IN ('1', 'true')   -- dải «Việc của tôi còn»: chỉ đếm (nhẹ), kèm có tóm tắt tuần để xem không
        BEGIN
            SELECT @kq = (SELECT
                Toi = (SELECT COUNT(*) FROM dbo.AI_CV_TRUNG z WHERE z.KetLuan = 1 AND z.TrangThai = 0 AND z.NguoiId = @TkMe),
                GioToi = (SELECT ROUND(ISNULL(SUM(z.GioThua), 0), 1) FROM dbo.AI_CV_TRUNG z WHERE z.KetLuan = 1 AND z.TrangThai = 0 AND z.NguoiId = @TkMe),
                NhanVien = (SELECT COUNT(*) FROM dbo.AI_CV_TRUNG z JOIN @nvql q ON q.Id = z.NguoiId WHERE z.KetLuan = 1 AND z.TrangThai = 0),
                TomTat = (SELECT MAX(Tuan) FROM dbo.AI_CV_TOMTAT WHERE NguoiNhanId = @TkMe OR NguoiId = @TkMe)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
            SELECT @kq; RETURN;
        END
        SELECT @kq = (
            SELECT TOP 300 z.Id, z.Loai, z.Nguon, z.Ngay, z.SoMuc, GioThua = ROUND(z.GioThua, 2), z.MoTa, z.LyDo, z.TrangThai, z.GhiChuXuLy,
                   LaToi = CAST(CASE WHEN z.NguoiId = @TkMe THEN 1 ELSE 0 END AS BIT),
                   UserName = a.UserName, HoTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))), N''), a.UserName),
                   Dong = JSON_QUERY(CASE WHEN z.Loai IN ('DONG', 'AI_DONG') THEN (SELECT c.Id, c.CongViecId, Viec = LEFT(v.TenCongViec, 120), Nd = LEFT(c.TenCongViecCon, 200), Gio = c.SoGioCong,
                                                                     Ngay = CAST(c.NgayHoanThanh AS DATE), Tao = c.NgayTao, c.IsOT
                                                              FROM OPENJSON(z.DsId) j JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET c ON CAST(c.Id AS NVARCHAR(36)) = j.value AND ISNULL(c.IsDeleted, 0) = 0
                                                              LEFT JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = c.CongViecId FOR JSON PATH) END),
                   Viec = JSON_QUERY(CASE WHEN z.Loai = 'VIEC' THEN (SELECT v.Id, Ten = LEFT(v.TenCongViec, 160), Da = da.MaDuAn, v.TrangThaiId, Tao = v.NgayTao,
                                                                Gio = (SELECT SUM(ISNULL(c.SoGioCong, 0)) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0)
                                                         FROM OPENJSON(z.DsId) j JOIN dbo.DUAN_QUANLYCONGVIEC v ON CAST(v.Id AS NVARCHAR(36)) = j.value AND ISNULL(v.IsDeleted, 0) = 0
                                                         LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId FOR JSON PATH) END)
            FROM dbo.AI_CV_TRUNG z JOIN dbo.TAIKHOAN a ON a.Id = z.NguoiId
            WHERE z.KetLuan = 1 AND z.TrangThai = @XemTt
              AND (@TatCa = 1 OR z.NguoiId = @TkMe OR z.NguoiId IN (SELECT Id FROM @nvql))
            ORDER BY CASE WHEN z.NguoiId = @TkMe THEN 0 ELSE 1 END, z.Ngay DESC, z.Id DESC
            FOR JSON PATH, INCLUDE_NULL_VALUES);
        SELECT ISNULL(@kq, N'[]'); RETURN;
    END
    IF @iLenh = 'ai-trung-xl'
    BEGIN
        DECLARE @zid BIGINT = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS BIGINT), @tt TINYINT = TRY_CAST(JSON_VALUE(@iJson, '$.TrangThai') AS TINYINT);
        IF @tt NOT IN (0, 1, 2) THROW 52905, N'Trạng thái không hợp lệ.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.AI_CV_TRUNG z WHERE z.Id = @zid AND (z.NguoiId = @TkMe OR dbo.fn_QCV_NguoiDuyetMacDinh(z.NguoiId) = @TkMe OR @QuanTri = 1))
            THROW 52906, N'Bạn chỉ xử lý được cảnh báo của mình hoặc người mình quản lý.', 1;
        UPDATE dbo.AI_CV_TRUNG SET TrangThai = @tt, NguoiXuLy = CASE WHEN @tt = 0 THEN NULL ELSE @u END, NgayXuLy = CASE WHEN @tt = 0 THEN NULL ELSE GETDATE() END,
               GhiChuXuLy = LEFT(NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.GhiChu'))), N''), 300)
        WHERE Id = @zid;
        SELECT N'{"Ok":1}'; RETURN;
    END
    IF @iLenh = 'ai-tt-ds'
    BEGIN
        DECLARE @Tuan3 DATE = TRY_CAST(JSON_VALUE(@iJson, '$.Tuan') AS DATE);
        IF @Tuan3 IS NULL SET @Tuan3 = (SELECT MAX(Tuan) FROM dbo.AI_CV_TOMTAT WHERE NguoiNhanId = @TkMe OR NguoiId = @TkMe OR @QuanTri = 1);
        SELECT @kq = (
            SELECT Tuan = @Tuan3, Den = DATEADD(DAY, 6, @Tuan3),
                   Tuans = (SELECT DISTINCT TOP 12 Tuan FROM dbo.AI_CV_TOMTAT WHERE NguoiNhanId = @TkMe OR NguoiId = @TkMe OR @QuanTri = 1 ORDER BY Tuan DESC FOR JSON PATH),
                   Ds = (SELECT z.Id, z.Nguon, z.NoiDung, SoLieu = JSON_QUERY(z.SoLieu), a.UserName,
                                HoTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))), N''), a.UserName),
                                PhongBan = pb.TenGoi, LaToi = CAST(CASE WHEN z.NguoiId = @TkMe THEN 1 ELSE 0 END AS BIT)
                         FROM dbo.AI_CV_TOMTAT z JOIN dbo.TAIKHOAN a ON a.Id = z.NguoiId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = a.PhongBanId
                         WHERE z.Tuan = @Tuan3 AND (z.NguoiNhanId = @TkMe OR z.NguoiId = @TkMe OR @QuanTri = 1)
                         ORDER BY CASE WHEN z.NguoiId = @TkMe THEN 0 ELSE 1 END, pb.TenGoi, a.Ten FOR JSON PATH)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END
    IF @iLenh = 'ai-thongke'
    BEGIN
        IF @QuanTri = 0 THROW 52907, N'Chỉ quản trị hệ thống.', 1;
        SELECT @kq = (SELECT CauHinh = JSON_QUERY(@cfg),
            Thang = (SELECT Thang = FORMAT(NgayTao, 'yyyy-MM'), Lo = COUNT(*), TokenVao = SUM(ISNULL(TokenVao, 0)), TokenRa = SUM(ISNULL(TokenRa, 0)), ChiPhiUSD = SUM(ISNULL(ChiPhiUSD, 0))
                     FROM dbo.AI_CV_LO GROUP BY FORMAT(NgayTao, 'yyyy-MM') ORDER BY 1 DESC FOR JSON PATH),
            LoCuoi = (SELECT TOP 10 Id, Loai, Khoa, MoHinh, SoYeuCau, TrangThai, TokenVao, TokenRa, ChiPhiUSD, Loi, NgayTao, NgayXong FROM dbo.AI_CV_LO ORDER BY Id DESC FOR JSON PATH),
            Trung = (SELECT Nguon, Loai, KetLuan, TrangThai, SoLuong = COUNT(*), Gio = ROUND(SUM(ISNULL(GioThua, 0)), 1) FROM dbo.AI_CV_TRUNG GROUP BY Nguon, Loai, KetLuan, TrangThai FOR JSON PATH),
            CoKhoa = CAST(NULL AS BIT)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END
    /* ================= KHOÁ CLAUDE (chỉ quản trị hệ thống / ceo) — BE mã hoá trước khi gửi xuống ================= */
    IF @iLenh IN ('ai-khoa-doc', 'ai-khoa-luu', 'ai-khoa-xoa', 'ai-khoa-kq')
    BEGIN
        IF @QuanTri = 0 THROW 52908, N'Chỉ quản trị hệ thống được khai báo khoá Claude.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.HT_AI_KHOA) INSERT dbo.HT_AI_KHOA (Id, Bat) VALUES (1, 1);
        DECLARE @ip NVARCHAR(60) = LEFT(JSON_VALUE(@iJson, '$.IP'), 60);
        IF @iLenh = 'ai-khoa-luu'
        BEGIN
            DECLARE @km NVARCHAR(1000) = JSON_VALUE(@iJson, '$.KhoaMaHoa'), @bat BIT = TRY_CAST(JSON_VALUE(@iJson, '$.Bat') AS BIT);
            IF @km IS NOT NULL AND @km NOT LIKE N'ai1:%' THROW 52909, N'Khoá phải được máy chủ mã hoá trước khi lưu.', 1;
            UPDATE dbo.HT_AI_KHOA SET KhoaMaHoa = ISNULL(@km, KhoaMaHoa), Cuoi4 = CASE WHEN @km IS NULL THEN Cuoi4 ELSE LEFT(JSON_VALUE(@iJson, '$.Cuoi4'), 8) END,
                   Bat = ISNULL(@bat, Bat), KiemTraLuc = CASE WHEN @km IS NULL THEN KiemTraLuc END, KiemTraKq = CASE WHEN @km IS NULL THEN KiemTraKq END,
                   NguoiSua = @u, NgaySua = GETDATE() WHERE Id = 1;
            INSERT dbo.HT_AI_KHOA_LS (HanhDong, Cuoi4, Bat, Nguoi, IP) SELECT CASE WHEN @km IS NULL THEN N'DOI_TRANG_THAI' ELSE N'LUU_KHOA' END, Cuoi4, Bat, @u, @ip FROM dbo.HT_AI_KHOA WHERE Id = 1;
        END
        IF @iLenh = 'ai-khoa-xoa'
        BEGIN
            UPDATE dbo.HT_AI_KHOA SET KhoaMaHoa = NULL, Cuoi4 = NULL, KiemTraLuc = NULL, KiemTraKq = NULL, NguoiSua = @u, NgaySua = GETDATE() WHERE Id = 1;
            INSERT dbo.HT_AI_KHOA_LS (HanhDong, Nguoi, IP) VALUES (N'XOA_KHOA', @u, @ip);
        END
        IF @iLenh = 'ai-khoa-kq'
            UPDATE dbo.HT_AI_KHOA SET KiemTraLuc = GETDATE(), KiemTraKq = LEFT(JSON_VALUE(@iJson, '$.Kq'), 300) WHERE Id = 1;
        SELECT @kq = (SELECT CoKhoa = CAST(CASE WHEN KhoaMaHoa IS NULL THEN 0 ELSE 1 END AS BIT), Cuoi4, Bat, KiemTraLuc, KiemTraKq, NguoiSua, NgaySua,
                             LichSu = (SELECT TOP 10 HanhDong, Cuoi4, Bat, Nguoi, Luc FROM dbo.HT_AI_KHOA_LS ORDER BY Id DESC FOR JSON PATH)
                      FROM dbo.HT_AI_KHOA WHERE Id = 1 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    /* ================= «HÔM NAY CỦA BẠN» — hỏi đáp tự động khi đăng nhập (SQL thuần, không gọi Claude) ================= */
    IF @iLenh IN ('ai-homnay', 'ai-homnay-ls')
    BEGIN
        IF ISNULL(JSON_VALUE(@cfg, '$.HomNayBat'), 'true') = 'false' AND @iLenh = 'ai-homnay' AND JSON_VALUE(@iJson, '$.TuMo') IN ('1', 'true')
        BEGIN SELECT N'{"Tat":1}'; RETURN; END
        IF @iLenh = 'ai-homnay-ls'
        BEGIN
            SELECT @kq = (SELECT TOP 30 Ngay, LanCuoi FROM dbo.AI_CV_HOMNAY WHERE UserId = @TkMe ORDER BY Ngay DESC FOR JSON PATH); SELECT ISNULL(@kq, N'[]'); RETURN;
        END
        DECLARE @NgayXem DATE = TRY_CAST(JSON_VALUE(@iJson, '$.Ngay') AS DATE);
        IF @NgayXem IS NOT NULL AND @NgayXem < @HomNay   -- xem lại ngày cũ: trả ảnh chụp đã lưu
        BEGIN SELECT ISNULL((SELECT NoiDung FROM dbo.AI_CV_HOMNAY WHERE UserId = @TkMe AND Ngay = @NgayXem), N'{"Rong":1}'); RETURN; END

        DECLARE @DauTuanH DATE = DATEADD(DAY, -((DATEPART(WEEKDAY, @HomNay) + @@DATEFIRST - 2) % 7), @HomNay);
        DECLARE @LamTruoc DATE = DATEADD(DAY, -1, @HomNay);   -- ngày làm việc gần nhất trước hôm nay
        WHILE (DATEPART(WEEKDAY, @LamTruoc) + @@DATEFIRST - 2) % 7 >= 5
              OR EXISTS (SELECT 1 FROM dbo.HR_DM_NGAYNGHI_LE l WHERE l.Ngay = @LamTruoc AND ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(l.IsActived, 1) = 1)
            SET @LamTruoc = DATEADD(DAY, -1, @LamTruoc);
        DECLARE @ChuanTuan FLOAT = 0, @dh DATE = DATEADD(DAY, -7, @DauTuanH), @GioTuanTruoc FLOAT;
        WHILE @dh < @DauTuanH
        BEGIN
            IF (DATEPART(WEEKDAY, @dh) + @@DATEFIRST - 2) % 7 < 5 AND NOT EXISTS (SELECT 1 FROM dbo.HR_DM_NGAYNGHI_LE l WHERE l.Ngay = @dh AND ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(l.IsActived, 1) = 1)
                SET @ChuanTuan += 8;
            SET @dh = DATEADD(DAY, 1, @dh);
        END

        CREATE TABLE #v (Id UNIQUEIDENTIFIER PRIMARY KEY, Ten NVARCHAR(300), Da NVARCHAR(60), Han DATE, TT INT, CoGio BIT, Moi BIT, Nguoi NVARCHAR(200));
        INSERT #v
        SELECT v.Id, LEFT(v.TenCongViec, 300), LEFT(da.MaDuAn, 60), CAST(v.DuKienDenNgay AS DATE), ISNULL(v.TrangThaiId, 0),
               CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.SoGioCong, 0) > 0) THEN 1 ELSE 0 END AS BIT),
               CAST(CASE WHEN v.NgayTao >= DATEADD(DAY, -7, @HomNay) AND v.NguoiTao <> @u THEN 1 ELSE 0 END AS BIT),
               (SELECT TOP 1 ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))), N''), a.UserName) FROM dbo.TAIKHOAN a WHERE a.UserName = v.NguoiTao)
        FROM dbo.DUAN_QUANLYCONGVIEC v LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId
        WHERE ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) NOT IN (4, 5, 6) AND (v.NguoiThucHienId = @TkMe OR v.AssignTo = @TkMe)
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = v.Id AND ISNULL(x.IsDeleted, 0) = 0);   -- việc cấp lá

        DECLARE @nv TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);   -- nhân viên tôi là người duyệt mặc định (tính một lần / người còn làm)
        INSERT @nv SELECT t.Id FROM dbo.TAIKHOAN t WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND t.Id <> @TkMe
            AND (t.NguoiQuanLyId = @TkMe OR (t.PhongBanId IS NOT NULL AND t.PhongBanId = (SELECT PhongBanId FROM dbo.TAIKHOAN WHERE Id = @TkMe)))
            AND dbo.fn_QCV_NguoiDuyetMacDinh(t.Id) = @TkMe;

        DECLARE @GioHq FLOAT, @GioTuan FLOAT;
        SELECT @GioHq = SUM(CASE WHEN CAST(c.NgayHoanThanh AS DATE) = @LamTruoc THEN CAST(c.SoGioCong AS FLOAT) ELSE 0 END),
               @GioTuan = SUM(CASE WHEN c.NgayHoanThanh >= @DauTuanH THEN CAST(c.SoGioCong AS FLOAT) ELSE 0 END),
               @GioTuanTruoc = SUM(CASE WHEN c.NgayHoanThanh < @DauTuanH THEN CAST(c.SoGioCong AS FLOAT) ELSE 0 END)
        FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c
        WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NguoiTao = @u AND c.NgayHoanThanh >= DATEADD(DAY, -7, @DauTuanH) AND c.NgayHoanThanh < DATEADD(DAY, 1, @HomNay);

        DECLARE @QuaHanH INT = (SELECT COUNT(*) FROM #v WHERE Han < @HomNay), @XongTuanTruoc INT =
            (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC v WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.NguoiThucHienId = @TkMe AND v.TrangThaiId IN (4, 6)
             AND v.NgayHoanThanh >= DATEADD(DAY, -7, @DauTuanH) AND v.NgayHoanThanh < @DauTuanH);
        DECLARE @Khen NVARCHAR(400) = CASE
            WHEN @ChuanTuan > 0 AND ISNULL(@GioTuanTruoc, 0) >= @ChuanTuan AND @QuaHanH = 0 THEN N'Cảm ơn bạn! Tuần trước bạn khai đủ ' + REPLACE(FORMAT(@GioTuanTruoc, '0.#'), '.', ',') + N' giờ và không có việc quá hạn — giữ phong độ nhé 👏'
            WHEN @XongTuanTruoc >= 3 THEN N'Tuần trước bạn hoàn thành ' + CAST(@XongTuanTruoc AS NVARCHAR(10)) + N' việc — cảm ơn sự cố gắng của bạn 👍'
            WHEN @ChuanTuan > 0 AND ISNULL(@GioTuanTruoc, 0) >= @ChuanTuan THEN N'Tuần trước bạn khai đủ giờ — cảm ơn bạn! Xử lý nốt việc quá hạn để tuần này trọn vẹn hơn.'
        END;
        DECLARE @Nam INT = YEAR(@HomNay), @Thang INT = MONTH(@HomNay);

        SELECT @kq = (SELECT
            Ngay = @HomNay, LanCuoi = GETDATE(), HoTen = (SELECT ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(HoLot, N'') + N' ' + ISNULL(Ten, N''))), N''), UserName) FROM dbo.TAIKHOAN WHERE Id = @TkMe),
            Ton = (SELECT COUNT(*) FROM #v), QuaHan = @QuaHanH,
            DenHanHomNay = (SELECT COUNT(*) FROM #v WHERE Han = @HomNay),
            TuanNay = (SELECT COUNT(*) FROM #v WHERE Han > @HomNay AND Han < DATEADD(DAY, 7, @DauTuanH)),
            ChuaLam = (SELECT COUNT(*) FROM #v WHERE CoGio = 0 AND (Han IS NULL OR Han <= DATEADD(DAY, 7, @HomNay))),
            MoiGiao = (SELECT COUNT(*) FROM #v WHERE Moi = 1),
            -- gợi ý làm trước: quá hạn (lâu nhất trước) → đến hạn hôm nay → 3 ngày tới → việc mới giao
            UuTien = (SELECT TOP 5 Id, Ten, Da, Han, CoGio, Moi, Nguoi,
                             Ly = CASE WHEN Han < DATEADD(DAY, -30, @HomNay) THEN N'Quá hạn ' + CAST(DATEDIFF(DAY, Han, @HomNay) AS NVARCHAR(10)) + N' ngày — còn làm thì dời hạn, không thì đóng'
                                       WHEN Han < @HomNay THEN N'Quá hạn ' + CAST(DATEDIFF(DAY, Han, @HomNay) AS NVARCHAR(10)) + N' ngày'
                                       WHEN Han = @HomNay THEN N'Đến hạn hôm nay' WHEN Han <= DATEADD(DAY, 3, @HomNay) THEN N'Đến hạn ' + FORMAT(Han, 'dd/MM')
                                       WHEN Moi = 1 THEN N'Mới được giao' ELSE N'Hạn ' + ISNULL(FORMAT(Han, 'dd/MM'), N'chưa đặt') END
                      -- quá hạn gần (≤ 30 ngày) trước, việc quá hạn lâu (thường là việc bỏ quên) xuống sau — đếm riêng ở CuTon để gợi ý «Dọn việc tồn»
                      FROM #v ORDER BY CASE WHEN Han < DATEADD(DAY, -30, @HomNay) THEN 5 WHEN Han < @HomNay THEN 0 WHEN Han = @HomNay THEN 1 WHEN Han <= DATEADD(DAY, 3, @HomNay) THEN 2 WHEN Moi = 1 THEN 3 ELSE 4 END,
                               ISNULL(Han, '2099-01-01') FOR JSON PATH),
            CuTon = (SELECT COUNT(*) FROM #v WHERE Han < DATEADD(DAY, -30, @HomNay)),
            -- thống kê việc tồn (chủ dự án 14/12 tối: «khi đăng nhập tự động thống kê những công việc đang tồn»)
            TonTuoi = (SELECT Nhom, So FROM (
                        SELECT Nhom = CASE WHEN Han IS NULL THEN N'Chưa đặt hạn' WHEN Han >= @HomNay THEN N'Chưa đến hạn'
                                           WHEN Han >= DATEADD(DAY, -7, @HomNay) THEN N'Quá hạn 1–7 ngày' WHEN Han >= DATEADD(DAY, -30, @HomNay) THEN N'Quá hạn 8–30 ngày'
                                           WHEN Han >= DATEADD(DAY, -90, @HomNay) THEN N'Quá hạn 31–90 ngày' ELSE N'Quá hạn trên 90 ngày' END,
                               Tt = CASE WHEN Han IS NULL THEN 6 WHEN Han >= @HomNay THEN 1 WHEN Han >= DATEADD(DAY, -7, @HomNay) THEN 2 WHEN Han >= DATEADD(DAY, -30, @HomNay) THEN 3
                                         WHEN Han >= DATEADD(DAY, -90, @HomNay) THEN 4 ELSE 5 END, So = COUNT(*)
                        FROM #v GROUP BY CASE WHEN Han IS NULL THEN N'Chưa đặt hạn' WHEN Han >= @HomNay THEN N'Chưa đến hạn'
                                           WHEN Han >= DATEADD(DAY, -7, @HomNay) THEN N'Quá hạn 1–7 ngày' WHEN Han >= DATEADD(DAY, -30, @HomNay) THEN N'Quá hạn 8–30 ngày'
                                           WHEN Han >= DATEADD(DAY, -90, @HomNay) THEN N'Quá hạn 31–90 ngày' ELSE N'Quá hạn trên 90 ngày' END,
                                 CASE WHEN Han IS NULL THEN 6 WHEN Han >= @HomNay THEN 1 WHEN Han >= DATEADD(DAY, -7, @HomNay) THEN 2 WHEN Han >= DATEADD(DAY, -30, @HomNay) THEN 3
                                      WHEN Han >= DATEADD(DAY, -90, @HomNay) THEN 4 ELSE 5 END) x ORDER BY Tt FOR JSON PATH),
            TonDuAn = (SELECT TOP 8 Da = ISNULL(Da, N'(không dự án)'), So = COUNT(*), QuaHan = SUM(CASE WHEN Han < @HomNay THEN 1 ELSE 0 END)
                       FROM #v GROUP BY ISNULL(Da, N'(không dự án)') ORDER BY COUNT(*) DESC FOR JSON PATH),
            TonTrangThai = (SELECT TrangThai = ISNULL(t.TenGoi, N'Khác'), So = COUNT(*) FROM #v v LEFT JOIN dbo.SYS_TRANGTHAICONGVIEC t ON t.Id = v.TT
                            GROUP BY t.TenGoi, v.TT ORDER BY v.TT FOR JSON PATH),
            -- người quản lý: tồn của từng nhân viên (việc cấp lá chưa xong)
            NvTon = (SELECT TOP 15 HoTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))), N''), a.UserName), a.UserName,
                            Ton = COUNT(*), QuaHan = SUM(CASE WHEN CAST(v.DuKienDenNgay AS DATE) < @HomNay THEN 1 ELSE 0 END),
                            CuTon = SUM(CASE WHEN CAST(v.DuKienDenNgay AS DATE) < DATEADD(DAY, -30, @HomNay) THEN 1 ELSE 0 END)
                     FROM @nv n JOIN dbo.TAIKHOAN a ON a.Id = n.Id
                     JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.NguoiThucHienId = n.Id AND ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) NOT IN (4, 5, 6)
                     WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = v.Id AND ISNULL(x.IsDeleted, 0) = 0)
                     GROUP BY a.HoLot, a.Ten, a.UserName ORDER BY SUM(CASE WHEN CAST(v.DuKienDenNgay AS DATE) < @HomNay THEN 1 ELSE 0 END) DESC, COUNT(*) DESC FOR JSON PATH),
            -- ai trình đến bạn: việc đã trình (chờ test / lỗi) đang chuyển tới bạn, không phải việc của bạn
            ChoToi = (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC v WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.TrangThaiId IN (4, 5) AND v.AssignTo = @TkMe AND ISNULL(v.NguoiThucHienId, NEWID()) <> @TkMe),
            ChoToiDs = (SELECT TOP 5 v.Id, Ten = LEFT(v.TenCongViec, 200), Nguoi = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))), N''), a.UserName)
                        FROM dbo.DUAN_QUANLYCONGVIEC v LEFT JOIN dbo.TAIKHOAN a ON a.Id = v.NguoiThucHienId
                        WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.TrangThaiId IN (4, 5) AND v.AssignTo = @TkMe AND ISNULL(v.NguoiThucHienId, NEWID()) <> @TkMe ORDER BY v.NgaySua, v.NgayTao FOR JSON PATH),
            ToiDaTrinh = (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC v WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.TrangThaiId = 4 AND v.NguoiThucHienId = @TkMe),
            GioHomQua = ROUND(ISNULL(@GioHq, 0), 2), NgayLamTruoc = @LamTruoc, GioTuan = ROUND(ISNULL(@GioTuan, 0), 2),
            GioTuanTruoc = ROUND(ISNULL(@GioTuanTruoc, 0), 2), ChuanTuanTruoc = @ChuanTuan,
            Diem = (SELECT TOP 1 Diem FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @TkMe AND Nam = @Nam AND Thang = @Thang),
            XepLoai = (SELECT TOP 1 XepLoai FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @TkMe AND Nam = @Nam AND Thang = @Thang),
            TichLuyThang = (SELECT TOP 1 DiemTichLuy FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @TkMe AND Nam = @Nam AND Thang = @Thang),
            TichLuyNam = (SELECT SUM(ISNULL(DiemTichLuy, 0)) FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @TkMe AND Nam = @Nam),
            Trung = (SELECT COUNT(*) FROM dbo.AI_CV_TRUNG WHERE NguoiId = @TkMe AND KetLuan = 1 AND TrangThai = 0)
                  + (SELECT COUNT(*) FROM dbo.CV_NGOAILE WHERE TkId = @TkMe AND Loai = 'TRUNG' AND TrangThai = 'MO'),
            Khen = @Khen,
            -- người quản lý: nhân viên có việc quá hạn / chưa khai giờ hôm qua
            NhanVien = (SELECT COUNT(*) FROM @nv),
            NvQuaHan = (SELECT TOP 5 HoTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))), N''), a.UserName), So = COUNT(*)
                        FROM @nv n JOIN dbo.TAIKHOAN a ON a.Id = n.Id JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.NguoiThucHienId = n.Id
                        WHERE ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) NOT IN (4, 5, 6) AND CAST(v.DuKienDenNgay AS DATE) < @HomNay
                        GROUP BY a.HoLot, a.Ten, a.UserName ORDER BY COUNT(*) DESC FOR JSON PATH),
            NvChuaKhai = (SELECT STRING_AGG(CAST(ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))), N''), a.UserName) AS NVARCHAR(MAX)), N', ')
                          FROM @nv n JOIN dbo.TAIKHOAN a ON a.Id = n.Id
                          WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.NguoiTao = a.UserName AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayHoanThanh AS DATE) = @LamTruoc)
                            AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.NguoiTao = a.UserName AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayHoanThanh >= DATEADD(DAY, -30, @HomNay))),
            TomTatTuan = (SELECT MAX(Tuan) FROM dbo.AI_CV_TOMTAT WHERE NguoiNhanId = @TkMe)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        -- lưu ảnh chụp hôm nay (gọi lại xem)
        MERGE dbo.AI_CV_HOMNAY t USING (SELECT @TkMe UserId, @HomNay Ngay) s ON t.UserId = s.UserId AND t.Ngay = s.Ngay
        WHEN MATCHED THEN UPDATE SET NoiDung = @kq, LanCuoi = GETDATE()
        WHEN NOT MATCHED THEN INSERT (UserId, Ngay, NoiDung) VALUES (s.UserId, s.Ngay, @kq);
        DELETE dbo.AI_CV_HOMNAY WHERE UserId = @TkMe AND Ngay < DATEADD(DAY, -90, @HomNay);
        SELECT @kq; RETURN;
    END

    /* ================= LẬP VIỆC: có việc tương tự / việc lặp lại → gợi ý (không chặn lưu) ================= */
    IF @iLenh = 'ai-tuongtu'
    BEGIN
        DECLARE @TenMoi NVARCHAR(400) = dbo.fn_AI_ChuanChu(JSON_VALUE(@iJson, '$.Ten')) COLLATE Vietnamese_CI_AI;
        DECLARE @NguoiLam UNIQUEIDENTIFIER = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.NguoiId') AS UNIQUEIDENTIFIER), @TkMe);
        IF LEN(@TenMoi) < 6 BEGIN SELECT N'{"Ds":[]}'; RETURN; END
        DECLARE @tm TABLE (W NVARCHAR(100) PRIMARY KEY);
        INSERT @tm SELECT DISTINCT LEFT(value, 100) COLLATE Vietnamese_CI_AI FROM STRING_SPLIT(@TenMoi, N' ') WHERE LEN(value) >= 2;
        DECLARE @nw INT = (SELECT COUNT(*) FROM @tm);
        ;WITH c AS (
            SELECT v.Id, v.TenCongViec, v.TrangThaiId, v.NgayTao, v.DuKienDenNgay, da.MaDuAn, dbo.fn_AI_ChuanChu(v.TenCongViec) COLLATE Vietnamese_CI_AI Ten
            FROM dbo.DUAN_QUANLYCONGVIEC v LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId
            WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.NguoiThucHienId = @NguoiLam AND v.NgayTao >= DATEADD(DAY, -400, @HomNay)),
        s AS (
            SELECT c.*, Chung = (SELECT COUNT(*) FROM (SELECT DISTINCT LEFT(value, 100) COLLATE Vietnamese_CI_AI W FROM STRING_SPLIT(c.Ten, N' ') WHERE LEN(value) >= 2) x JOIN @tm t ON t.W = x.W),
                   Tong = (SELECT COUNT(DISTINCT LEFT(value, 100)) FROM STRING_SPLIT(c.Ten, N' ') WHERE LEN(value) >= 2)
            FROM c)
        SELECT * , Tl = CAST(Chung AS FLOAT) / NULLIF(Tong + @nw - Chung, 0) INTO #tt FROM s WHERE Chung > 0;
        SELECT @kq = (SELECT
            Ds = (SELECT TOP 5 Id, Ten = LEFT(TenCongViec, 200), Da = MaDuAn, TrangThaiId, Tao = NgayTao, Han = CAST(DuKienDenNgay AS DATE), Tl = ROUND(Tl, 2)
                  FROM #tt WHERE ISNULL(TrangThaiId, 0) NOT IN (6) AND Tl >= 0.6 ORDER BY Tl DESC, NgayTao DESC FOR JSON PATH),
            -- cùng tên đã tạo ≥ 3 lần (đã xong) → gợi ý «Việc thường kỳ» tự sinh
            LapLai = (SELECT COUNT(*) FROM #tt WHERE Tl >= 0.8),
            LapLaiThang = (SELECT COUNT(DISTINCT FORMAT(NgayTao, 'yyyy-MM')) FROM #tt WHERE Tl >= 0.8)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        SELECT @kq; RETURN;
    END
    ;THROW 52900, N'Lệnh không hợp lệ.', 1;
END
GO
/* báo người có cảnh báo trùng mới (một chuông / người / ngày, gộp số) */
CREATE OR ALTER PROCEDURE dbo.sp_AI_CongViec_BaoTrung
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @hn DATE = CAST(DATEADD(HOUR, 7, GETUTCDATE()) AS DATE);
    IF OBJECT_ID('tempdb..#NhacGui') IS NOT NULL DROP TABLE #NhacGui;
    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo VARCHAR(10), Khoa NVARCHAR(200));
    INSERT #NhacGui
    SELECT z.NguoiId, N'Có ' + CAST(COUNT(*) AS NVARCHAR(10)) + N' chỗ có thể khai trùng' + CASE WHEN SUM(ISNULL(z.GioThua, 0)) > 0 THEN N' (' + FORMAT(SUM(ISNULL(z.GioThua, 0)), '0.#', 'vi-VN') + N' giờ)' ELSE N'' END,
           N'Bạn xem lại và sửa / xoá dòng thừa, hoặc bấm «Không phải trùng». ' + LEFT(STRING_AGG(CAST(ISNULL(FORMAT(z.Ngay, 'dd/MM') + N' ', N'') + LEFT(ISNULL(z.MoTa, N''), 80) AS NVARCHAR(MAX)), N' · '), 800),
           N'/QuanLyCongViec/Index?module=phanViec&sbtrung=1', 'warn', N'ai-trung-' + CAST(z.NguoiId AS NVARCHAR(36)) + N'-' + CONVERT(NVARCHAR(10), @hn, 23)
    FROM dbo.AI_CV_TRUNG z JOIN dbo.TAIKHOAN a ON a.Id = z.NguoiId AND ISNULL(a.IsActived, 1) = 1 AND ISNULL(a.IsDeleted, 0) = 0
    WHERE z.KetLuan = 1 AND z.TrangThai = 0 AND z.NgayTao >= DATEADD(HOUR, -26, GETDATE())
    GROUP BY z.NguoiId;
    DECLARE @sc TABLE (n INT);
    INSERT @sc EXEC dbo.sp_HT_Nhac_Gui N'ai-trung', N'NHAC';
END
GO
