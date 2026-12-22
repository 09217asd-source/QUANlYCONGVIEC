/* =====================================================================================================================
   QUẢN TRỊ TÀI KHOẢN — hạ tầng cho màn TaiKhoan/Index (08/12/2026)
   Chủ dự án yêu cầu (phiên 08/12): reset mật khẩu ngay trong trang; mật khẩu tạm khi tạo/reset mà người dùng CHƯA đổi
   thì admin xem + copy được; khoá tài khoản khi nhân sự nghỉ (gắn ThongTinNhanSu / HR_NHANSU_DOTLAMVIEC) + mở khoá lại,
   có nhật ký; cảnh báo trùng / thiếu / lệch thông tin (TAIKHOAN ↔ THONGTINNHANSU). Admin toàn quyền các chức năng này.

   KHÔNG sửa SP danh sách dùng chung (sp_TaiKhoan_GetListPaging) và KHÔNG sửa entity EF — mọi thao tác mới đi qua SP riêng.
   Mật khẩu TẠM chỉ hiện khi IsFirstLogin = 1 (người dùng đổi mật khẩu -> ChangePassword đặt IsFirstLogin=0 -> ẩn ngay).
   Hash mật khẩu do BE tính (Encrypt_Decrypt.EncodePassword = Base64(MD5(UTF8(pass+salt)))), SP chỉ lưu hash + mật khẩu tạm.

   Idempotent / CREATE OR ALTER. Chạy: DEV QUANLYDUAN_2024_DEV (08/12) ✓ · PROD QUANLYDUAN_2024 (08/12, chủ dự án duyệt) ✓
   md5 OBJECT_DEFINITION DEV=PROD: (điền sau khi chạy)
   Phục hồi: các đối tượng đều mới (prefix sp_HT_TaiKhoan_*, bảng HT_TAIKHOAN_KHOA_LS, 3 cột MatKhauTam*) — gỡ bằng
   khối ở cuối tệp (đã chú thích). Không đụng dữ liệu lương / quyền.
   ===================================================================================================================== */
SET NOCOUNT ON;
GO
/* ---------- 1) Cột mật khẩu tạm trên TAIKHOAN (nullable, EF không map vẫn chạy) ---------- */
IF COL_LENGTH('dbo.TAIKHOAN','MatKhauTamThoi') IS NULL
    ALTER TABLE dbo.TAIKHOAN ADD MatKhauTamThoi NVARCHAR(256) NULL;
GO
IF COL_LENGTH('dbo.TAIKHOAN','MatKhauTamNgay') IS NULL
    ALTER TABLE dbo.TAIKHOAN ADD MatKhauTamNgay DATETIME NULL;
GO
IF COL_LENGTH('dbo.TAIKHOAN','MatKhauTamNguoi') IS NULL
    ALTER TABLE dbo.TAIKHOAN ADD MatKhauTamNguoi VARCHAR(255) NULL;
GO
/* ---------- 2) Nhật ký khoá / mở khoá / reset / xem mật khẩu tạm ---------- */
IF OBJECT_ID('dbo.HT_TAIKHOAN_KHOA_LS') IS NULL
BEGIN
    CREATE TABLE dbo.HT_TAIKHOAN_KHOA_LS(
        Id          UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HT_TAIKHOAN_KHOA_LS PRIMARY KEY DEFAULT NEWID(),
        TaiKhoanId  UNIQUEIDENTIFIER NOT NULL,
        HanhDong    VARCHAR(20)      NOT NULL,   -- KHOA | MOKHOA | KHOA_AUTO | RESETMK | XEMMK | DONGBO
        TuDong      BIT              NOT NULL DEFAULT 0,
        NhanSuId    UNIQUEIDENTIFIER NULL,
        LyDo        NVARCHAR(500)    NULL,
        ChiTiet     NVARCHAR(1000)   NULL,
        NguoiLam    VARCHAR(255)     NULL,
        NgayLam     DATETIME         NOT NULL DEFAULT GETDATE()
    );
    CREATE INDEX IX_HT_TAIKHOAN_KHOA_LS_TK ON dbo.HT_TAIKHOAN_KHOA_LS(TaiKhoanId, NgayLam DESC);
END
GO
/* ---------- 3) Khoá / mở khoá 1 tài khoản (admin thao tác trên dòng) ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_HT_TaiKhoan_KhoaMo
    @iNguoi      VARCHAR(255),
    @iTaiKhoanId UNIQUEIDENTIFIER,
    @iHanhDong   VARCHAR(20),          -- 'KHOA' | 'MOKHOA'
    @iLyDo       NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @active BIT = CASE WHEN @iHanhDong = 'MOKHOA' THEN 1 ELSE 0 END;
    IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId AND IsDeleted = 0)
    BEGIN RAISERROR(N'Không tìm thấy tài khoản', 16, 1); RETURN; END
    UPDATE dbo.TAIKHOAN
       SET IsActived = @active, NguoiSua = @iNguoi, NgaySua = GETDATE()
     WHERE Id = @iTaiKhoanId AND IsDeleted = 0;
    INSERT dbo.HT_TAIKHOAN_KHOA_LS(Id, TaiKhoanId, HanhDong, TuDong, NhanSuId, LyDo, NguoiLam)
    SELECT NEWID(), @iTaiKhoanId, @iHanhDong, 0, NhanSuId, @iLyDo, @iNguoi FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId;
    SELECT @iTaiKhoanId AS Id, @active AS IsActived;
END
GO
/* ---------- 4) Khoá hàng loạt theo nhân sự đã nghỉ (CoLam hôm nay = 0) ---------- */
/*   @iChayThat = 0: chỉ XEM danh sách sẽ khoá (preview). = 1: khoá thật + ghi nhật ký KHOA_AUTO.            */
CREATE OR ALTER PROCEDURE dbo.sp_HT_TaiKhoan_KhoaTheoNghi
    @iNguoi    VARCHAR(255),
    @iChayThat BIT = 0,
    @iLyDo     NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @t DATE = CAST(GETDATE() AS DATE);
    DECLARE @ds TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, NhanSuId UNIQUEIDENTIFIER, UserName VARCHAR(255), HoTen NVARCHAR(255), MaNhanSu NVARCHAR(100));
    INSERT @ds
    SELECT TK.Id, TK.NhanSuId, TK.UserName, LTRIM(ISNULL(TK.HoLot,'') + ' ' + TK.Ten), N.MaNhanSu
    FROM dbo.TAIKHOAN TK
    CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(TK.NhanSuId, @t, @t) f
    LEFT JOIN dbo.THONGTINNHANSU N ON N.Id = TK.NhanSuId
    WHERE TK.IsDeleted = 0 AND TK.IsActived = 1 AND TK.NhanSuId IS NOT NULL AND f.CoLam = 0;

    IF @iChayThat = 1
    BEGIN
        UPDATE TK SET IsActived = 0, NguoiSua = @iNguoi, NgaySua = GETDATE()
        FROM dbo.TAIKHOAN TK JOIN @ds d ON d.Id = TK.Id;
        INSERT dbo.HT_TAIKHOAN_KHOA_LS(Id, TaiKhoanId, HanhDong, TuDong, NhanSuId, LyDo, ChiTiet, NguoiLam)
        SELECT NEWID(), d.Id, 'KHOA_AUTO', 1, d.NhanSuId,
               ISNULL(@iLyDo, N'Khoá tự động: nhân sự đã nghỉ / hết đợt làm việc'),
               N'NS ' + ISNULL(d.MaNhanSu, '') , @iNguoi
        FROM @ds d;
    END
    SELECT CAST(Id AS VARCHAR(36)) Id, CAST(NhanSuId AS VARCHAR(36)) NhanSuId, UserName, HoTen, MaNhanSu,
           @iChayThat AS DaKhoa FROM @ds ORDER BY UserName;
END
GO
/* ---------- 5) Reset mật khẩu (BE tính hash rồi gọi) + lưu mật khẩu tạm ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_HT_TaiKhoan_ResetMatKhau
    @iNguoi      VARCHAR(255),
    @iTaiKhoanId UNIQUEIDENTIFIER,
    @iMatKhau    NVARCHAR(256),       -- mật khẩu tạm (rõ) để admin xem lại khi chưa đổi
    @iHash       NVARCHAR(256),       -- Encrypt_Decrypt.EncodePassword(matkhau, salt)
    @iSalt       NVARCHAR(256)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId AND IsDeleted = 0)
    BEGIN RAISERROR(N'Không tìm thấy tài khoản', 16, 1); RETURN; END
    UPDATE dbo.TAIKHOAN
       SET MatKhau = @iHash, MatKhauSalt = @iSalt,
           MatKhauTamThoi = @iMatKhau, MatKhauTamNgay = GETDATE(), MatKhauTamNguoi = @iNguoi,
           IsFirstLogin = 1, TimeChangePassword = GETDATE(),
           CountLoginFail = 0, TimeLoginFail = NULL,
           NguoiSua = @iNguoi, NgaySua = GETDATE()
     WHERE Id = @iTaiKhoanId AND IsDeleted = 0;
    INSERT dbo.HT_TAIKHOAN_KHOA_LS(Id, TaiKhoanId, HanhDong, TuDong, NhanSuId, LyDo, NguoiLam)
    SELECT NEWID(), @iTaiKhoanId, 'RESETMK', 0, NhanSuId, N'Admin reset mật khẩu theo yêu cầu người dùng', @iNguoi
    FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId;
    SELECT @iTaiKhoanId AS Id;
END
GO
/* ---------- 6) Xem mật khẩu tạm (chỉ khi người dùng CHƯA đổi); tự dọn khi đã đổi ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_HT_TaiKhoan_XemMatKhauTam
    @iNguoi      VARCHAR(255),
    @iTaiKhoanId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @first BIT, @mk NVARCHAR(256), @ng DATETIME, @by VARCHAR(255);
    SELECT @first = ISNULL(IsFirstLogin,0), @mk = MatKhauTamThoi, @ng = MatKhauTamNgay, @by = MatKhauTamNguoi
    FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId AND IsDeleted = 0;
    IF @@ROWCOUNT = 0 BEGIN RAISERROR(N'Không tìm thấy tài khoản', 16, 1); RETURN; END

    IF @first = 1 AND @mk IS NOT NULL
    BEGIN
        INSERT dbo.HT_TAIKHOAN_KHOA_LS(Id, TaiKhoanId, HanhDong, TuDong, LyDo, NguoiLam)
        VALUES (NEWID(), @iTaiKhoanId, 'XEMMK', 0, N'Admin xem mật khẩu tạm', @iNguoi);
        SELECT @mk AS MatKhauTam, @ng AS NgayCap, @by AS NguoiCap, CAST(1 AS BIT) AS ConHieuLuc;
    END
    ELSE
    BEGIN
        -- người dùng đã đổi mật khẩu -> dọn mật khẩu tạm, không còn hiện
        IF @mk IS NOT NULL
            UPDATE dbo.TAIKHOAN SET MatKhauTamThoi = NULL WHERE Id = @iTaiKhoanId;
        SELECT CAST(NULL AS NVARCHAR(256)) AS MatKhauTam, CAST(NULL AS DATETIME) AS NgayCap,
               CAST(NULL AS VARCHAR(255)) AS NguoiCap, CAST(0 AS BIT) AS ConHieuLuc;
    END
END
GO
/* ---------- 7) Đồng bộ TÀI KHOẢN ← HỒ SƠ NHÂN SỰ (một cú bấm; có nhật ký) ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_HT_TaiKhoan_DongBoTuNS
    @iNguoi      VARCHAR(255),
    @iTaiKhoanId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @nsId UNIQUEIDENTIFIER, @truoc NVARCHAR(1000);
    SELECT @nsId = NhanSuId FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId AND IsDeleted = 0;
    IF @nsId IS NULL BEGIN RAISERROR(N'Tài khoản chưa gắn hồ sơ nhân sự', 16, 1); RETURN; END
    SELECT @truoc = N'TK cũ: SĐT=' + ISNULL(SoDienThoai,'∅') + N', Email=' + ISNULL(Email,'∅')
    FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId;
    UPDATE TK
       SET TK.SoDienThoai = ISNULL(N.SoDienThoai, TK.SoDienThoai),
           TK.Email       = ISNULL(N.Email,       TK.Email),
           TK.NguoiSua    = @iNguoi, TK.NgaySua = GETDATE()
    FROM dbo.TAIKHOAN TK JOIN dbo.THONGTINNHANSU N ON N.Id = @nsId
    WHERE TK.Id = @iTaiKhoanId;
    INSERT dbo.HT_TAIKHOAN_KHOA_LS(Id, TaiKhoanId, HanhDong, TuDong, NhanSuId, LyDo, ChiTiet, NguoiLam)
    VALUES (NEWID(), @iTaiKhoanId, 'DONGBO', 0, @nsId, N'Đồng bộ SĐT/Email từ hồ sơ nhân sự', @truoc, @iNguoi);
    SELECT @iTaiKhoanId AS Id;
END
GO
/* ---------- 8) Rà soát trùng / thiếu / lệch thông tin (CHỈ ĐỌC — cảnh báo trên màn) ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_HT_TaiKhoan_RaSoatTrung
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @t DATE = CAST(GETDATE() AS DATE);
    DECLARE @kq TABLE (Loai VARCHAR(20), MucDo VARCHAR(10), NhomKhoa NVARCHAR(300), SoLuong INT, DanhSach NVARCHAR(MAX), GoiY NVARCHAR(400));

    -- Trùng UserName tài khoản (hiếm, nghiêm trọng)
    INSERT @kq
    SELECT 'USERNAME','CAO', TK.UserName, COUNT(*),
           STRING_AGG(CAST(TK.UserName AS NVARCHAR(MAX)), N'; '), N'Trùng tên đăng nhập — phải sửa để không đăng nhập nhầm'
    FROM dbo.TAIKHOAN TK WHERE TK.IsDeleted = 0 GROUP BY TK.UserName HAVING COUNT(*) > 1;

    -- Trùng Email tài khoản
    INSERT @kq
    SELECT 'EMAIL','TB', TK.Email, COUNT(*),
           STRING_AGG(CAST(TK.UserName + N' (' + LTRIM(ISNULL(TK.HoLot,'')+' '+TK.Ten) + N')' AS NVARCHAR(MAX)), N'; '),
           N'Nhiều tài khoản chung 1 email — kiểm tra lại người sở hữu'
    FROM dbo.TAIKHOAN TK WHERE TK.IsDeleted = 0 AND NULLIF(LTRIM(RTRIM(TK.Email)),'') IS NOT NULL
    GROUP BY TK.Email HAVING COUNT(*) > 1;

    -- Trùng SĐT tài khoản
    INSERT @kq
    SELECT 'SDT','TB', TK.SoDienThoai, COUNT(*),
           STRING_AGG(CAST(TK.UserName + N' (' + LTRIM(ISNULL(TK.HoLot,'')+' '+TK.Ten) + N')' AS NVARCHAR(MAX)), N'; '),
           N'Nhiều tài khoản chung 1 số điện thoại'
    FROM dbo.TAIKHOAN TK WHERE TK.IsDeleted = 0 AND NULLIF(LTRIM(RTRIM(TK.SoDienThoai)),'') IS NOT NULL
    GROUP BY TK.SoDienThoai HAVING COUNT(*) > 1;

    -- Trùng CCCD hồ sơ nhân sự
    INSERT @kq
    SELECT 'CCCD','CAO', N.CCCD, COUNT(*),
           STRING_AGG(CAST(ISNULL(N.MaNhanSu,'?') + N' - ' + ISNULL(N.HoTen,'') AS NVARCHAR(MAX)), N'; '),
           N'Trùng CCCD giữa các hồ sơ nhân sự — gộp/sửa cho khớp'
    FROM dbo.THONGTINNHANSU N WHERE ISNULL(N.IsDeleted,0) = 0 AND NULLIF(LTRIM(RTRIM(N.CCCD)),'') IS NOT NULL
    GROUP BY N.CCCD HAVING COUNT(*) > 1;

    -- Trùng Mã nhân sự
    INSERT @kq
    SELECT 'MANV','TB', N.MaNhanSu, COUNT(*),
           STRING_AGG(CAST(ISNULL(N.HoTen,'') AS NVARCHAR(MAX)), N'; '),
           N'Trùng mã nhân sự'
    FROM dbo.THONGTINNHANSU N WHERE ISNULL(N.IsDeleted,0) = 0 AND NULLIF(LTRIM(RTRIM(N.MaNhanSu)),'') IS NOT NULL
    GROUP BY N.MaNhanSu HAVING COUNT(*) > 1;

    -- Lệch TK ↔ hồ sơ NS (SĐT/Email khác nhau) -> gợi ý đồng bộ
    INSERT @kq
    SELECT 'LECH','TB', TK.UserName + N' ↔ ' + ISNULL(N.MaNhanSu,'?'), 1,
           CAST(N'TK: SĐT=' + ISNULL(TK.SoDienThoai,'∅') + N', Email=' + ISNULL(TK.Email,'∅')
              + N' | NS: SĐT=' + ISNULL(N.SoDienThoai,'∅') + N', Email=' + ISNULL(N.Email,'∅') AS NVARCHAR(MAX)),
           N'Tài khoản lệch hồ sơ nhân sự — bấm «Đồng bộ từ hồ sơ»'
    FROM dbo.TAIKHOAN TK JOIN dbo.THONGTINNHANSU N ON N.Id = TK.NhanSuId AND ISNULL(N.IsDeleted,0)=0
    WHERE TK.IsDeleted = 0
      AND ( ISNULL(NULLIF(TK.SoDienThoai,''),'~') <> ISNULL(NULLIF(N.SoDienThoai,''),'~')
         OR ISNULL(NULLIF(TK.Email,''),'~')       <> ISNULL(NULLIF(N.Email,''),'~') );

    -- Thiếu thông tin: hồ sơ gắn TK mà thiếu CCCD hoặc SĐT
    INSERT @kq
    SELECT 'THIEU','THAP', TK.UserName, 1,
           CAST(N'Thiếu: ' + STUFF(
               ISNULL(CASE WHEN NULLIF(LTRIM(RTRIM(N.CCCD)),'') IS NULL THEN N', CCCD' END,'')
             + ISNULL(CASE WHEN NULLIF(LTRIM(RTRIM(N.SoDienThoai)),'') IS NULL THEN N', SĐT' END,'')
             , 1, 2, '') AS NVARCHAR(MAX)),
           N'Bổ sung CCCD/SĐT cho hồ sơ nhân sự'
    FROM dbo.TAIKHOAN TK JOIN dbo.THONGTINNHANSU N ON N.Id = TK.NhanSuId AND ISNULL(N.IsDeleted,0)=0
    WHERE TK.IsDeleted = 0
      AND ( NULLIF(LTRIM(RTRIM(N.CCCD)),'') IS NULL OR NULLIF(LTRIM(RTRIM(N.SoDienThoai)),'') IS NULL );

    -- Nhân sự đã nghỉ nhưng tài khoản còn mở
    INSERT @kq
    SELECT 'NGHI','CAO', TK.UserName, 1,
           CAST(N'Nhân sự ' + ISNULL(N.MaNhanSu,'') + N' đã nghỉ / hết đợt làm việc nhưng tài khoản còn hoạt động' AS NVARCHAR(MAX)),
           N'Khoá tài khoản (nút khoá trên dòng hoặc «Khoá theo nhân sự nghỉ»)'
    FROM dbo.TAIKHOAN TK
    CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(TK.NhanSuId, @t, @t) f
    LEFT JOIN dbo.THONGTINNHANSU N ON N.Id = TK.NhanSuId
    WHERE TK.IsDeleted = 0 AND TK.IsActived = 1 AND TK.NhanSuId IS NOT NULL AND f.CoLam = 0;

    SELECT Loai, MucDo, NhomKhoa, SoLuong, DanhSach, GoiY FROM @kq
    ORDER BY CASE MucDo WHEN 'CAO' THEN 0 WHEN 'TB' THEN 1 ELSE 2 END, Loai;
END
GO
/* =====================================================================================================================
   KHỐI PHỤC HỒI (chạy tay nếu cần gỡ) — KHÔNG chạy khi triển khai:
   DROP PROCEDURE IF EXISTS dbo.sp_HT_TaiKhoan_KhoaMo, dbo.sp_HT_TaiKhoan_KhoaTheoNghi, dbo.sp_HT_TaiKhoan_ResetMatKhau,
        dbo.sp_HT_TaiKhoan_XemMatKhauTam, dbo.sp_HT_TaiKhoan_DongBoTuNS, dbo.sp_HT_TaiKhoan_RaSoatTrung;
   DROP TABLE IF EXISTS dbo.HT_TAIKHOAN_KHOA_LS;
   ALTER TABLE dbo.TAIKHOAN DROP COLUMN MatKhauTamThoi, MatKhauTamNgay, MatKhauTamNguoi;
   ===================================================================================================================== */
