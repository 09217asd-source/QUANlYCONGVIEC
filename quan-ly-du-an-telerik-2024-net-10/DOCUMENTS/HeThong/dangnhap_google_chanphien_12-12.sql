/* =====================================================================================================
   ĐĂNG NHẬP GOOGLE + CHẶN PHIÊN KHI KHOÁ / NGHỈ VIỆC — 12/12/2026 (phiên google-sso)
   Đặc tả chủ dự án «Tính thưởng động & Đăng nhập Google SSO» phần II; ghi chú DOCUMENTS/ClaudeMemory/dangnhap-google-chanphien-1212.md
   - Không ALTER bảng EF (TAIKHOAN), không trigger. Bảng riêng: HT_TAIKHOAN_GOOGLE (+ _LS), HT_TAIKHOAN_PHIEN, HT_DANGNHAP_GOOGLE_CAUHINH.
   - Không tự tạo tài khoản từ Google. Một tài khoản ↔ một Google (sub), sub không trùng.
   - Chặn phiên: sp_HT_TaiKhoan_KiemPhien (BE gọi mỗi request, nhớ 30 giây). Công tắc ChanPhienKhoa (mặc định BẬT).
     Nghỉ việc = fn_HR_NhanSu_LamTrongKy(hôm nay).CoLam = 0, trừ: admin/ceo, tài khoản không gắn hồ sơ, người CHƯA TỚI ngày vào làm.
   Idempotent (CREATE OR ALTER / IF NOT EXISTS). Chạy: DEV 12/12 ✓ (bản có MocHuyUtc; md5 KiemPhien 47520F6C, CauHinh_Doc 025A034C, CauHinh_Luu 6189EED2,
     Google_Ds 83E8AFC1, GhiLog 9B50D138, Huy 2027758D, LienKet AD78EAFD, Tim 75032EC2, TrangThai 041053E4; thử với BE thật trên máy ảo nối DEV rồi đã dọn)
     · PROD 12/12 ✓ (chủ dự án «Chạy PROD + ghi»; md5 9/9 = DEV; 72 tài khoản đang hoạt động, 0 bị chặn).
   PHỤC HỒI (gỡ hết): cuối tệp.
   ===================================================================================================== */
SET NOCOUNT ON;
GO
IF OBJECT_ID('dbo.HT_DANGNHAP_GOOGLE_CAUHINH') IS NULL
BEGIN
    CREATE TABLE dbo.HT_DANGNHAP_GOOGLE_CAUHINH
    (
        Id            INT            NOT NULL CONSTRAINT PK_HT_DANGNHAP_GOOGLE_CAUHINH PRIMARY KEY CONSTRAINT CK_HT_DNGG_MotDong CHECK (Id = 1),
        Bat           BIT            NOT NULL CONSTRAINT DF_HT_DNGG_Bat DEFAULT (0),
        ClientId      NVARCHAR(300)  NULL,
        SecretMaHoa   NVARCHAR(2000) NULL,          -- BE mã hoá (sb1:) trước khi ghi; không bao giờ trả về FE
        Hd            NVARCHAR(200)  NULL,          -- giới hạn Google Workspace (vd congty.vn); NULL = mọi Gmail
        ChanPhienKhoa BIT            NOT NULL CONSTRAINT DF_HT_DNGG_Chan DEFAULT (1),
        NgaySua       DATETIME2(0)   NULL,
        NguoiSua      NVARCHAR(100)  NULL
    );
    INSERT dbo.HT_DANGNHAP_GOOGLE_CAUHINH (Id, Bat, ChanPhienKhoa) VALUES (1, 0, 1);
END
GO
IF OBJECT_ID('dbo.HT_TAIKHOAN_GOOGLE') IS NULL
BEGIN
    CREATE TABLE dbo.HT_TAIKHOAN_GOOGLE
    (
        Id            UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HT_TAIKHOAN_GOOGLE PRIMARY KEY CONSTRAINT DF_HT_TKGG_Id DEFAULT (NEWID()),
        TaiKhoanId    UNIQUEIDENTIFIER NOT NULL,
        GoogleSubId   NVARCHAR(100)    NOT NULL,
        Email         NVARCHAR(320)    NULL,
        NgayLienKet   DATETIME2(0)     NOT NULL CONSTRAINT DF_HT_TKGG_Ngay DEFAULT (SYSDATETIME()),
        NguoiLienKet  NVARCHAR(100)    NULL,
        IsDeleted     BIT              NOT NULL CONSTRAINT DF_HT_TKGG_Xoa DEFAULT (0),
        NgayHuy       DATETIME2(0)     NULL,
        NguoiHuy      NVARCHAR(100)    NULL,
        LyDoHuy       NVARCHAR(500)    NULL,
        LanDangNhapCuoi DATETIME2(0)   NULL
    );
    CREATE UNIQUE INDEX UX_HT_TKGG_Sub ON dbo.HT_TAIKHOAN_GOOGLE (GoogleSubId) WHERE IsDeleted = 0;
    CREATE UNIQUE INDEX UX_HT_TKGG_TaiKhoan ON dbo.HT_TAIKHOAN_GOOGLE (TaiKhoanId) WHERE IsDeleted = 0;
END
GO
IF OBJECT_ID('dbo.HT_TAIKHOAN_GOOGLE_LS') IS NULL
BEGIN
    CREATE TABLE dbo.HT_TAIKHOAN_GOOGLE_LS
    (
        Id          BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HT_TAIKHOAN_GOOGLE_LS PRIMARY KEY,
        TaiKhoanId  UNIQUEIDENTIFIER NULL,
        HanhDong    VARCHAR(30)      NOT NULL,   -- LIENKET / HUY / HUY_ADMIN / DANGNHAP / TUCHOI / CAUHINH / CHANPHIEN
        GoogleSubId NVARCHAR(100)    NULL,
        Email       NVARCHAR(320)    NULL,
        GhiChu      NVARCHAR(1000)   NULL,
        Nguoi       NVARCHAR(100)    NULL,
        NgayLam     DATETIME2(0)     NOT NULL CONSTRAINT DF_HT_TKGG_LS_Ngay DEFAULT (SYSDATETIME())
    );
    CREATE INDEX IX_HT_TKGG_LS_TK ON dbo.HT_TAIKHOAN_GOOGLE_LS (TaiKhoanId, NgayLam DESC);
END
GO
IF OBJECT_ID('dbo.HT_TAIKHOAN_PHIEN') IS NULL
BEGIN
    -- Dấu phiên: JWT phát TRƯỚC MocHuy bị từ chối (đăng nhập lại là xong). Ghi khi phát hiện tài khoản bị khoá / nghỉ.
    CREATE TABLE dbo.HT_TAIKHOAN_PHIEN
    (
        TaiKhoanId UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HT_TAIKHOAN_PHIEN PRIMARY KEY,
        MocHuy     DATETIME2(0)     NOT NULL,
        LyDo       NVARCHAR(200)    NULL
    );
END
GO
/* ---------- Kiểm phiên: BE gọi mỗi request (nhớ 30 giây/tài khoản), đăng nhập mật khẩu, đăng nhập Google, liên kết ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_HT_TaiKhoan_KiemPhien
    @iTaiKhoanId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @h DATE = CAST(GETDATE() AS DATE);
    DECLARE @Chan BIT = ISNULL((SELECT ChanPhienKhoa FROM dbo.HT_DANGNHAP_GOOGLE_CAUHINH WHERE Id = 1), 1);
    DECLARE @User NVARCHAR(256), @Act BIT, @Del BIT, @NsId UNIQUEIDENTIFIER;
    SELECT @User = UserName, @Act = IsActived, @Del = IsDeleted, @NsId = NhanSuId FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId;

    DECLARE @LyDo NVARCHAR(200) = NULL;
    IF @User IS NULL OR @Del = 1 SET @LyDo = N'KHONGCON';
    ELSE IF @Act = 0 SET @LyDo = N'KHOA';
    ELSE IF @NsId IS NOT NULL AND LOWER(@User) NOT IN (N'admin', N'ceo')
        AND EXISTS (SELECT 1 FROM dbo.fn_HR_NhanSu_LamTrongKy(@NsId, @h, @h) L WHERE L.CoLam = 0)
        -- chưa tới ngày vào làm (đợt sau hôm nay / NgayVaoCty sau hôm nay) thì KHÔNG coi là nghỉ
        AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = @NsId AND d.IsDeleted = 0 AND d.TuNgay > @h)
        AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n WHERE n.Id = @NsId AND n.NgayVaoCty > @h)
        SET @LyDo = N'NGHIVIEC';

    -- phát hiện bị chặn → dời dấu phiên (token cũ không sống lại khi mở khoá); tối đa 1 lần / phút
    IF @LyDo IS NOT NULL AND @Chan = 1 AND @User IS NOT NULL
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_PHIEN WHERE TaiKhoanId = @iTaiKhoanId)
            INSERT dbo.HT_TAIKHOAN_PHIEN (TaiKhoanId, MocHuy, LyDo) VALUES (@iTaiKhoanId, SYSDATETIME(), @LyDo);
        ELSE
            UPDATE dbo.HT_TAIKHOAN_PHIEN SET MocHuy = SYSDATETIME(), LyDo = @LyDo
            WHERE TaiKhoanId = @iTaiKhoanId AND MocHuy < DATEADD(MINUTE, -1, SYSDATETIME());
    END

    SELECT ConHoatDong = CAST(CASE WHEN @LyDo IS NULL THEN 1 ELSE 0 END AS BIT),
           LyDo        = @LyDo,
           ChanPhien   = @Chan,
           -- trả giờ UTC (đổi theo đồng hồ chính máy SQL) để BE so với «iat» của JWT dù hai máy khác múi giờ
           MocHuyUtc   = (SELECT DATEADD(SECOND, DATEDIFF(SECOND, SYSDATETIME(), SYSUTCDATETIME()), MocHuy) FROM dbo.HT_TAIKHOAN_PHIEN WHERE TaiKhoanId = @iTaiKhoanId);
END
GO
/* ---------- Cấu hình (chỉ admin, BE kiểm) ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_HT_DangNhapGoogle_CauHinh_Doc
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Bat, ClientId, SecretMaHoa, Hd, ChanPhienKhoa, NgaySua, NguoiSua,
           SoLienKet = (SELECT COUNT(*) FROM dbo.HT_TAIKHOAN_GOOGLE WHERE IsDeleted = 0)
    FROM dbo.HT_DANGNHAP_GOOGLE_CAUHINH WHERE Id = 1;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HT_DangNhapGoogle_CauHinh_Luu
    @iNguoi NVARCHAR(100), @iBat BIT, @iClientId NVARCHAR(300), @iSecretMaHoa NVARCHAR(2000) = NULL,   -- NULL = giữ Secret cũ
    @iHd NVARCHAR(200) = NULL, @iChanPhienKhoa BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.HT_DANGNHAP_GOOGLE_CAUHINH WHERE Id = 1)
        INSERT dbo.HT_DANGNHAP_GOOGLE_CAUHINH (Id, Bat, ChanPhienKhoa) VALUES (1, 0, 1);
    DECLARE @cu NVARCHAR(1000) = (SELECT CONCAT(N'Bat=', Bat, N'; ClientId=', ClientId, N'; Hd=', Hd, N'; ChanPhien=', ChanPhienKhoa) FROM dbo.HT_DANGNHAP_GOOGLE_CAUHINH WHERE Id = 1);
    UPDATE dbo.HT_DANGNHAP_GOOGLE_CAUHINH
       SET Bat = ISNULL(@iBat, 0), ClientId = NULLIF(LTRIM(RTRIM(@iClientId)), N''),
           SecretMaHoa = CASE WHEN @iSecretMaHoa IS NULL THEN SecretMaHoa ELSE NULLIF(@iSecretMaHoa, N'') END,
           Hd = NULLIF(LOWER(LTRIM(RTRIM(@iHd))), N''), ChanPhienKhoa = ISNULL(@iChanPhienKhoa, 1),
           NgaySua = SYSDATETIME(), NguoiSua = @iNguoi
     WHERE Id = 1;
    INSERT dbo.HT_TAIKHOAN_GOOGLE_LS (HanhDong, GhiChu, Nguoi)
    VALUES ('CAUHINH', CONCAT(N'Trước: ', @cu, N' → Sau: Bat=', ISNULL(@iBat, 0), N'; ClientId=', @iClientId, N'; Hd=', @iHd, N'; ChanPhien=', ISNULL(@iChanPhienKhoa, 1),
                              CASE WHEN @iSecretMaHoa IS NOT NULL THEN N'; ĐỔI SECRET' ELSE N'' END), @iNguoi);
    SELECT DaLuu = CAST(1 AS BIT);
END
GO
/* ---------- Tìm tài khoản theo Google sub ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_HT_Google_Tim
    @iSub NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1 G.TaiKhoanId, T.UserName, G.Email
    FROM dbo.HT_TAIKHOAN_GOOGLE G JOIN dbo.TAIKHOAN T ON T.Id = G.TaiKhoanId
    WHERE G.GoogleSubId = @iSub AND G.IsDeleted = 0;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HT_Google_GhiLog
    @iTaiKhoanId UNIQUEIDENTIFIER = NULL, @iHanhDong VARCHAR(30), @iSub NVARCHAR(100) = NULL, @iEmail NVARCHAR(320) = NULL,
    @iGhiChu NVARCHAR(1000) = NULL, @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT dbo.HT_TAIKHOAN_GOOGLE_LS (TaiKhoanId, HanhDong, GoogleSubId, Email, GhiChu, Nguoi)
    VALUES (@iTaiKhoanId, @iHanhDong, @iSub, @iEmail, @iGhiChu, @iNguoi);
    IF @iHanhDong = 'DANGNHAP' AND @iTaiKhoanId IS NOT NULL
        UPDATE dbo.HT_TAIKHOAN_GOOGLE SET LanDangNhapCuoi = SYSDATETIME() WHERE TaiKhoanId = @iTaiKhoanId AND IsDeleted = 0;
    SELECT DaGhi = CAST(1 AS BIT);
END
GO
/* ---------- Liên kết (tài khoản đang đăng nhập; BE đã kiểm còn hoạt động) ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_HT_Google_LienKet
    @iTaiKhoanId UNIQUEIDENTIFIER, @iSub NVARCHAR(100), @iEmail NVARCHAR(320), @iNguoi NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF NULLIF(LTRIM(RTRIM(@iSub)), N'') IS NULL BEGIN SELECT KetQua = 'LOI', ThongBao = N'Thiếu mã tài khoản Google.'; RETURN; END
    IF EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_GOOGLE WHERE GoogleSubId = @iSub AND IsDeleted = 0 AND TaiKhoanId <> @iTaiKhoanId)
    BEGIN
        INSERT dbo.HT_TAIKHOAN_GOOGLE_LS (TaiKhoanId, HanhDong, GoogleSubId, Email, GhiChu, Nguoi)
        VALUES (@iTaiKhoanId, 'TUCHOI', @iSub, @iEmail, N'Liên kết: Google đã thuộc tài khoản khác', @iNguoi);
        SELECT KetQua = 'TRUNG', ThongBao = N'Tài khoản Google này đã được liên kết với một nhân sự khác. Vui lòng dùng Gmail khác hoặc liên hệ quản trị viên.';
        RETURN;
    END
    IF EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_GOOGLE WHERE GoogleSubId = @iSub AND IsDeleted = 0 AND TaiKhoanId = @iTaiKhoanId)
    BEGIN
        UPDATE dbo.HT_TAIKHOAN_GOOGLE SET Email = @iEmail WHERE GoogleSubId = @iSub AND IsDeleted = 0;
        SELECT KetQua = 'OK', ThongBao = N''; RETURN;
    END
    BEGIN TRAN;
        -- đổi sang Gmail khác: huỷ liên kết cũ (giữ dòng để phục hồi)
        UPDATE dbo.HT_TAIKHOAN_GOOGLE SET IsDeleted = 1, NgayHuy = SYSDATETIME(), NguoiHuy = @iNguoi, LyDoHuy = N'Đổi sang Gmail khác'
        WHERE TaiKhoanId = @iTaiKhoanId AND IsDeleted = 0;
        INSERT dbo.HT_TAIKHOAN_GOOGLE (TaiKhoanId, GoogleSubId, Email, NguoiLienKet) VALUES (@iTaiKhoanId, @iSub, @iEmail, @iNguoi);
        INSERT dbo.HT_TAIKHOAN_GOOGLE_LS (TaiKhoanId, HanhDong, GoogleSubId, Email, Nguoi) VALUES (@iTaiKhoanId, 'LIENKET', @iSub, @iEmail, @iNguoi);
    COMMIT;
    SELECT KetQua = 'OK', ThongBao = N'';
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HT_Google_Huy
    @iTaiKhoanId UNIQUEIDENTIFIER, @iNguoi NVARCHAR(100), @iLyDo NVARCHAR(500) = NULL, @iAdmin BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @sub NVARCHAR(100), @em NVARCHAR(320);
    SELECT @sub = GoogleSubId, @em = Email FROM dbo.HT_TAIKHOAN_GOOGLE WHERE TaiKhoanId = @iTaiKhoanId AND IsDeleted = 0;
    IF @sub IS NULL BEGIN SELECT DaHuy = CAST(0 AS BIT); RETURN; END
    UPDATE dbo.HT_TAIKHOAN_GOOGLE SET IsDeleted = 1, NgayHuy = SYSDATETIME(), NguoiHuy = @iNguoi, LyDoHuy = @iLyDo
    WHERE TaiKhoanId = @iTaiKhoanId AND IsDeleted = 0;
    INSERT dbo.HT_TAIKHOAN_GOOGLE_LS (TaiKhoanId, HanhDong, GoogleSubId, Email, GhiChu, Nguoi)
    VALUES (@iTaiKhoanId, CASE WHEN @iAdmin = 1 THEN 'HUY_ADMIN' ELSE 'HUY' END, @sub, @em, @iLyDo, @iNguoi);
    SELECT DaHuy = CAST(1 AS BIT);
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HT_Google_TrangThai
    @iTaiKhoanId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Bat = ISNULL((SELECT CAST(CASE WHEN Bat = 1 AND ClientId IS NOT NULL THEN 1 ELSE 0 END AS BIT) FROM dbo.HT_DANGNHAP_GOOGLE_CAUHINH WHERE Id = 1), CAST(0 AS BIT)),
           DaLienKet = CAST(CASE WHEN G.Id IS NULL THEN 0 ELSE 1 END AS BIT),
           G.Email, G.NgayLienKet, G.LanDangNhapCuoi
    FROM (SELECT 1 x) d LEFT JOIN dbo.HT_TAIKHOAN_GOOGLE G ON G.TaiKhoanId = @iTaiKhoanId AND G.IsDeleted = 0;
END
GO
/* ---------- Quản trị: danh sách đã liên kết ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_HT_Google_Ds
AS
BEGIN
    SET NOCOUNT ON;
    SELECT G.TaiKhoanId, T.UserName, HoTen = LTRIM(RTRIM(CONCAT(T.HoLot, N' ', T.Ten))), G.Email, G.NgayLienKet, G.NguoiLienKet,
           G.LanDangNhapCuoi, T.IsActived
    FROM dbo.HT_TAIKHOAN_GOOGLE G JOIN dbo.TAIKHOAN T ON T.Id = G.TaiKhoanId
    WHERE G.IsDeleted = 0 AND T.IsDeleted = 0
    ORDER BY G.NgayLienKet DESC;
END
GO
/* =====================================================================================================
   PHỤC HỒI (gỡ toàn bộ — chỉ chạy khi chủ dự án yêu cầu):
   DROP PROCEDURE IF EXISTS dbo.sp_HT_Google_Ds, dbo.sp_HT_Google_TrangThai, dbo.sp_HT_Google_Huy, dbo.sp_HT_Google_LienKet,
        dbo.sp_HT_Google_GhiLog, dbo.sp_HT_Google_Tim, dbo.sp_HT_DangNhapGoogle_CauHinh_Luu, dbo.sp_HT_DangNhapGoogle_CauHinh_Doc,
        dbo.sp_HT_TaiKhoan_KiemPhien;
   DROP TABLE IF EXISTS dbo.HT_TAIKHOAN_PHIEN, dbo.HT_TAIKHOAN_GOOGLE_LS, dbo.HT_TAIKHOAN_GOOGLE, dbo.HT_DANGNHAP_GOOGLE_CAUHINH;
   (BE tự bỏ qua khi thiếu thủ tục: không chặn ai, nút Google ẩn.)
   Chỉ tắt chặn phiên: UPDATE dbo.HT_DANGNHAP_GOOGLE_CAUHINH SET ChanPhienKhoa = 0 WHERE Id = 1;
   ===================================================================================================== */
