-- =====================================================================================
-- Giao diện từng tài khoản (11/12/2026) — chủ dự án: «trong quản lý tài khoản (TaiKhoan/Index) cho phép admin thấy
-- trong danh sách những tài khoản đang dùng theme gì».
-- Theme/phông/cỡ chữ/nền vẫn lưu trên trình duyệt như cũ; mỗi lần đổi (hoặc lần đầu mở trong ngày) FE gửi về
-- máy chủ để quản trị xem. Không đụng bảng EF TAIKHOAN (bảng riêng, không trigger).
-- Idempotent. Đã chạy: DEV 11/12/2026 · PROD 11/12/2026 (chủ dự án «Chạy PROD»; md5 Luu D1A2D4BA, Ds B2309E32 khớp DEV).
-- Phục hồi: DROP PROCEDURE dbo.sp_HT_TaiKhoan_GiaoDien_Luu; DROP PROCEDURE dbo.sp_HT_TaiKhoan_GiaoDien_Ds;
--           DROP TABLE dbo.HT_TAIKHOAN_GIAODIEN;
-- =====================================================================================
IF OBJECT_ID('dbo.HT_TAIKHOAN_GIAODIEN') IS NULL
BEGIN
    CREATE TABLE dbo.HT_TAIKHOAN_GIAODIEN (
        TaiKhoanId   UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HT_TAIKHOAN_GIAODIEN PRIMARY KEY,
        UserName     NVARCHAR(150)    NULL,
        Theme        VARCHAR(30)      NULL,   -- khoá theme: xanhla, do, notion, metronic-v9…
        PhongChu     VARCHAR(20)      NULL,   -- hethong | bvp | inter | theme
        CoChu        VARCHAR(10)      NULL,   -- nho | vua | lon | rlon
        Nen          VARCHAR(10)      NULL,   -- sang | toi
        MatDo        VARCHAR(10)      NULL,   -- gon | thoang
        NgayCapNhat  DATETIME2(0)     NOT NULL CONSTRAINT DF_HT_TAIKHOAN_GIAODIEN_Ngay DEFAULT (SYSDATETIME())
    );
END
GO

-- Người dùng tự ghi giao diện của CHÍNH MÌNH (BE truyền tên người đăng nhập thật, không nhận Id từ trình duyệt).
CREATE OR ALTER PROCEDURE dbo.sp_HT_TaiKhoan_GiaoDien_Luu
    @iUserName NVARCHAR(150),
    @iTheme    VARCHAR(30) = NULL,
    @iPhongChu VARCHAR(20) = NULL,
    @iCoChu    VARCHAR(10) = NULL,
    @iNen      VARCHAR(10) = NULL,
    @iMatDo    VARCHAR(10) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @id UNIQUEIDENTIFIER =
        (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0 ORDER BY ISNULL(IsActived, 0) DESC);
    IF @id IS NULL BEGIN SELECT CAST(0 AS BIT) AS DaLuu; RETURN; END

    -- chỉ nhận chữ thường/số/gạch ngang, quá dài → bỏ (chống ghi rác)
    IF @iTheme    IS NOT NULL AND (LEN(@iTheme) > 30    OR @iTheme    LIKE '%[^a-z0-9-]%') SET @iTheme = NULL;
    IF @iPhongChu NOT IN ('hethong', 'bvp', 'inter', 'theme') SET @iPhongChu = NULL;
    IF @iCoChu    NOT IN ('nho', 'vua', 'lon', 'rlon')        SET @iCoChu = NULL;
    IF @iNen      NOT IN ('sang', 'toi')                      SET @iNen = NULL;
    IF @iMatDo    NOT IN ('gon', 'thoang')                    SET @iMatDo = NULL;

    MERGE dbo.HT_TAIKHOAN_GIAODIEN AS d
    USING (SELECT @id AS TaiKhoanId) AS s ON d.TaiKhoanId = s.TaiKhoanId
    WHEN MATCHED THEN UPDATE SET
        UserName = @iUserName,
        Theme    = COALESCE(@iTheme, d.Theme),
        PhongChu = COALESCE(@iPhongChu, d.PhongChu),
        CoChu    = COALESCE(@iCoChu, d.CoChu),
        Nen      = COALESCE(@iNen, d.Nen),
        MatDo    = COALESCE(@iMatDo, d.MatDo),
        NgayCapNhat = SYSDATETIME()
    WHEN NOT MATCHED THEN INSERT (TaiKhoanId, UserName, Theme, PhongChu, CoChu, Nen, MatDo)
        VALUES (@id, @iUserName, @iTheme, @iPhongChu, @iCoChu, @iNen, @iMatDo);

    SELECT CAST(1 AS BIT) AS DaLuu;
END
GO

-- Danh sách cho TaiKhoan/Index (quyền Xem màn Tài khoản kiểm ở BE).
CREATE OR ALTER PROCEDURE dbo.sp_HT_TaiKhoan_GiaoDien_Ds
AS
BEGIN
    SET NOCOUNT ON;
    SELECT g.TaiKhoanId, g.UserName, g.Theme, g.PhongChu, g.CoChu, g.Nen, g.MatDo, g.NgayCapNhat
    FROM dbo.HT_TAIKHOAN_GIAODIEN g;
END
GO
