/* =====================================================================================================================
   07/12/2026 — RÀ SOÁT + SỬA CHỮA NHÓM QUYỀN (VAI TRÒ)
   Chủ dự án: «Làm thêm chức năng sửa chữa các nhóm quyền hoặc phát hiện các nhóm quyền có những quyền trùng lắp».
   Lối vào: Cấu hình hệ thống › tab «Sơ đồ phân quyền» › nút «Rà soát vai trò» (sb-sodo-quyen.js).
   Phát hiện (SP chỉ đọc sp_HT_PhanQuyen_RaSoat + phần so cặp vai trò tính ở trình duyệt từ sp_HT_PhanQuyen_SoDo R4):
     R1 dòng PHANQUYEN trùng (cùng vai trò × chức năng nhiều dòng — FE/BE chỉ lấy dòng đầu nên dễ «mất» quyền; DEV + PROD đã có chỉ mục
        duy nhất UX_PHANQUYEN_VaiTro_Controller nên thường 0 — giữ để phát hiện khi chỉ mục bị gỡ / CSDL khác)
     R2 dòng mồ côi (chức năng không còn trong SYS_MENU) · R3 có thao tác nhưng thiếu Xem (không mở được màn)
     R4 lịch sử sửa (theo lô) — cặp vai trò giống hệt / nằm trong nhau / gần giống: trình duyệt so từ R4 của sơ đồ.
   Sửa (sp_HT_PhanQuyen_SuaChua, CHỈ ceo / admin — như quyền riêng; lý do bắt buộc; mọi lần = một lô trong HT_PHANQUYEN_SUA_LS):
     GOPTRUNG  : gộp dòng trùng → giữ một dòng, thao tác = hợp (OR) các dòng, xoá dòng thừa
     (dòng mồ côi KHÔNG xoá hàng loạt — có thể code vẫn xét quyền theo khoá ngoài menu; giao diện cho chọn từng dòng → SUA m = 0)
     SUA       : đặt mã thao tác cho (vai trò, chức năng) theo @iJson [{"v":"<VaiTroId>","c":"<controller>","m":<0..63>}] (m = 0 → xoá dòng)
                 (dùng cho «sửa tại chỗ» khi so hai vai trò, «thêm Xem» cho dòng thiếu Xem…)
   Phục hồi theo lô: sp_HT_PhanQuyen_SuaChua_PhucHoi — trả từng dòng về mã cũ (chỉ khi hiện vẫn đúng mã lô đã đặt).
   Trả kèm danh sách tài khoản bị ảnh hưởng → BE/FE xoá bộ nhớ quyền của họ (có hiệu lực lần mở trang kế tiếp).
   Idempotent (bảng IF NOT EXISTS, CREATE OR ALTER). DEV trước → PROD chỉ khi chủ dự án nói rõ trong phiên.
   Đã chạy: DEV 07/12/2026  ·  PROD 07/12/2026 (chủ dự án «Chạy lên PROD»; md5 OBJECT_DEFINITION DEV = PROD 22/22 đối tượng; quyền hiệu lực 25 TK PROD y hệt trước; sao lưu _saoluu_quyen_rieng_PROD_truoc_chay_07-12.sql)
   ===================================================================================================================== */
IF OBJECT_ID('dbo.HT_PHANQUYEN_SUA_LS', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_PHANQUYEN_SUA_LS (
        Id             UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HT_PHANQUYEN_SUA_LS_Id DEFAULT NEWID() CONSTRAINT PK_HT_PHANQUYEN_SUA_LS PRIMARY KEY,
        Lo             UNIQUEIDENTIFIER NOT NULL,
        Loai           VARCHAR(20)      NOT NULL,
        VaiTroId       UNIQUEIDENTIFIER NOT NULL,
        ControllerName VARCHAR(256)     NOT NULL,
        MaCu           INT              NULL,      -- NULL = trước đó không có dòng
        SoDongCu       INT              NOT NULL CONSTRAINT DF_HT_PHANQUYEN_SUA_LS_SoDong DEFAULT 0,
        MaMoi          INT              NULL,      -- NULL = đã xoá dòng
        LyDo           NVARCHAR(500)    NULL,
        Nguoi          VARCHAR(256)     NOT NULL,
        Luc            DATETIME         NOT NULL CONSTRAINT DF_HT_PHANQUYEN_SUA_LS_Luc DEFAULT GETDATE(),
        DaPhucHoi      BIT              NOT NULL CONSTRAINT DF_HT_PHANQUYEN_SUA_LS_PH DEFAULT 0,
        NguoiPhucHoi   VARCHAR(256)     NULL,
        LucPhucHoi     DATETIME         NULL
    );
    CREATE INDEX IX_HT_PHANQUYEN_SUA_LS_Lo ON dbo.HT_PHANQUYEN_SUA_LS (Lo);
END
GO

/* Mã thao tác gộp (OR) của một (vai trò, chức năng) — NULL khi không có dòng */
CREATE OR ALTER FUNCTION dbo.fn_HT_PhanQuyen_Ma(@VaiTroId UNIQUEIDENTIFIER, @Controller VARCHAR(256))
RETURNS INT
AS
BEGIN
    RETURN (SELECT CASE WHEN COUNT(*) = 0 THEN NULL ELSE
                MAX(CASE WHEN IsXem = 1 THEN 1 ELSE 0 END) + MAX(CASE WHEN IsThem = 1 THEN 2 ELSE 0 END) + MAX(CASE WHEN IsCapNhat = 1 THEN 4 ELSE 0 END)
              + MAX(CASE WHEN IsXoa = 1 THEN 8 ELSE 0 END) + MAX(CASE WHEN IsDuyet = 1 THEN 16 ELSE 0 END) + MAX(CASE WHEN IsThongKe = 1 THEN 32 ELSE 0 END) END
            FROM dbo.PHANQUYEN WHERE VaiTroId = @VaiTroId AND ControllerName = @Controller);
END
GO

/* Chỉ đọc: R1 dòng trùng · R2 dòng mồ côi · R3 có thao tác nhưng thiếu Xem · R4 lịch sử 60 dòng gần nhất */
CREATE OR ALTER PROCEDURE dbo.sp_HT_PhanQuyen_RaSoat
AS
BEGIN
    SET NOCOUNT ON;
    SELECT CAST(P.VaiTroId AS VARCHAR(36)) VaiTroId, V.TenGoi VaiTro, P.ControllerName, M.TenGoi, COUNT(*) SoDong,
           STRING_AGG(CAST(CASE WHEN P.IsXem = 1 THEN 1 ELSE 0 END + CASE WHEN P.IsThem = 1 THEN 2 ELSE 0 END + CASE WHEN P.IsCapNhat = 1 THEN 4 ELSE 0 END
              + CASE WHEN P.IsXoa = 1 THEN 8 ELSE 0 END + CASE WHEN P.IsDuyet = 1 THEN 16 ELSE 0 END + CASE WHEN P.IsThongKe = 1 THEN 32 ELSE 0 END AS VARCHAR(3)), ',') CacMa,
           dbo.fn_HT_PhanQuyen_Ma(P.VaiTroId, P.ControllerName) MaGop
    FROM dbo.PHANQUYEN P
    JOIN dbo.VAITRO V ON V.Id = P.VaiTroId AND ISNULL(V.IsDeleted, 0) = 0
    OUTER APPLY (SELECT TOP 1 TenGoi FROM dbo.SYS_MENU S WHERE S.ControllerName = P.ControllerName) M
    GROUP BY P.VaiTroId, V.TenGoi, P.ControllerName, M.TenGoi
    HAVING COUNT(*) > 1
    ORDER BY V.TenGoi, M.TenGoi;

    SELECT CAST(P.VaiTroId AS VARCHAR(36)) VaiTroId, V.TenGoi VaiTro, P.ControllerName, COUNT(*) SoDong
    FROM dbo.PHANQUYEN P
    JOIN dbo.VAITRO V ON V.Id = P.VaiTroId AND ISNULL(V.IsDeleted, 0) = 0
    WHERE NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU S WHERE S.ControllerName = P.ControllerName)
    GROUP BY P.VaiTroId, V.TenGoi, P.ControllerName
    ORDER BY V.TenGoi, P.ControllerName;

    SELECT CAST(X.VaiTroId AS VARCHAR(36)) VaiTroId, V.TenGoi VaiTro, X.ControllerName, M.TenGoi, X.Ma
    FROM (SELECT DISTINCT VaiTroId, ControllerName, dbo.fn_HT_PhanQuyen_Ma(VaiTroId, ControllerName) Ma FROM dbo.PHANQUYEN) X
    JOIN dbo.VAITRO V ON V.Id = X.VaiTroId AND ISNULL(V.IsDeleted, 0) = 0
    OUTER APPLY (SELECT TOP 1 TenGoi FROM dbo.SYS_MENU S WHERE S.ControllerName = X.ControllerName) M
    WHERE X.Ma > 1 AND X.Ma & 1 = 0 AND M.TenGoi IS NOT NULL
    ORDER BY V.TenGoi, M.TenGoi;

    SELECT TOP 60 CAST(L.Lo AS VARCHAR(36)) Lo, L.Loai, CAST(L.VaiTroId AS VARCHAR(36)) VaiTroId, V.TenGoi VaiTro, L.ControllerName, M.TenGoi,
           L.MaCu, L.SoDongCu, L.MaMoi, L.LyDo, L.Nguoi, L.Luc, L.DaPhucHoi, L.NguoiPhucHoi, L.LucPhucHoi
    FROM dbo.HT_PHANQUYEN_SUA_LS L
    LEFT JOIN dbo.VAITRO V ON V.Id = L.VaiTroId
    OUTER APPLY (SELECT TOP 1 TenGoi FROM dbo.SYS_MENU S WHERE S.ControllerName = L.ControllerName) M
    ORDER BY L.Luc DESC;
END
GO

/* Ghi một (vai trò, chức năng) về đúng một dòng mang mã @Ma (NULL / 0 → xoá hết dòng) — nội bộ */
CREATE OR ALTER PROCEDURE dbo.sp_HT_PhanQuyen_DatMa
    @VaiTroId UNIQUEIDENTIFIER, @Controller VARCHAR(256), @Ma INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE dbo.PHANQUYEN WHERE VaiTroId = @VaiTroId AND ControllerName = @Controller;
    IF ISNULL(@Ma, 0) > 0
        INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
        VALUES (NEWID(), @VaiTroId, @Controller, IIF(@Ma & 1 > 0, 1, 0), IIF(@Ma & 2 > 0, 1, 0), IIF(@Ma & 4 > 0, 1, 0),
                IIF(@Ma & 8 > 0, 1, 0), IIF(@Ma & 16 > 0, 1, 0), IIF(@Ma & 32 > 0, 1, 0));
END
GO

/* Sửa: @iLoai GOPTRUNG | SUA; @iJson cho SUA = [{"v":"<VaiTroId>","c":"<controller>","m":<0..63>}]
   Trả 1) tóm tắt (SoThayDoi, Lo)  2) tài khoản bị ảnh hưởng (Id, UserName) để xoá bộ nhớ quyền */
CREATE OR ALTER PROCEDURE dbo.sp_HT_PhanQuyen_SuaChua
    @iNguoi VARCHAR(256), @iLoai VARCHAR(20), @iJson NVARCHAR(MAX) = NULL, @iLyDo NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @nguoi VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, '')))), @lo UNIQUEIDENTIFIER = NEWID(),
            @lyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(@iLyDo)), N''), @loai VARCHAR(20) = UPPER(LTRIM(RTRIM(ISNULL(@iLoai, ''))));
    IF @nguoi NOT IN ('ceo', 'admin') THROW 52150, N'Chỉ tài khoản ceo / admin được sửa nhóm quyền ở đây.', 1;
    IF @lyDo IS NULL THROW 52151, N'Nhập lý do sửa nhóm quyền.', 1;
    IF @loai NOT IN ('GOPTRUNG', 'SUA') THROW 52152, N'Loại sửa không hợp lệ.', 1;

    DECLARE @doi TABLE (VaiTroId UNIQUEIDENTIFIER, ControllerName VARCHAR(256), MaCu INT NULL, SoDongCu INT, MaMoi INT NULL, PRIMARY KEY (VaiTroId, ControllerName));
    IF @loai = 'GOPTRUNG'
        INSERT @doi SELECT P.VaiTroId, P.ControllerName, dbo.fn_HT_PhanQuyen_Ma(P.VaiTroId, P.ControllerName), COUNT(*), dbo.fn_HT_PhanQuyen_Ma(P.VaiTroId, P.ControllerName)
        FROM dbo.PHANQUYEN P JOIN dbo.VAITRO V ON V.Id = P.VaiTroId AND ISNULL(V.IsDeleted, 0) = 0
        GROUP BY P.VaiTroId, P.ControllerName HAVING COUNT(*) > 1;
    ELSE
    BEGIN
        IF ISJSON(@iJson) = 0 THROW 52153, N'Dữ liệu không hợp lệ.', 1;
        INSERT @doi
        SELECT J.v, J.c, dbo.fn_HT_PhanQuyen_Ma(J.v, J.c), (SELECT COUNT(*) FROM dbo.PHANQUYEN P WHERE P.VaiTroId = J.v AND P.ControllerName = J.c), NULLIF(J.m & 63, 0)
        FROM (SELECT DISTINCT TRY_CAST(JSON_VALUE([value], '$.v') AS UNIQUEIDENTIFIER) v, LTRIM(RTRIM(JSON_VALUE([value], '$.c'))) c,
                     TRY_CAST(JSON_VALUE([value], '$.m') AS INT) m FROM OPENJSON(@iJson)) J
        JOIN dbo.VAITRO V ON V.Id = J.v AND ISNULL(V.IsDeleted, 0) = 0
        WHERE J.c IS NOT NULL AND J.c <> '' AND J.m IS NOT NULL;
        IF EXISTS (SELECT 1 FROM @doi D WHERE D.MaMoi IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU S WHERE S.ControllerName = D.ControllerName))
            THROW 52154, N'Có chức năng không còn trong menu hệ thống.', 1;
        DELETE @doi WHERE ISNULL(MaCu, 0) = ISNULL(MaMoi, 0) AND SoDongCu <= 1;   -- không đổi gì
    END

    BEGIN TRAN;
        INSERT dbo.HT_PHANQUYEN_SUA_LS (Lo, Loai, VaiTroId, ControllerName, MaCu, SoDongCu, MaMoi, LyDo, Nguoi)
        SELECT @lo, @loai, VaiTroId, ControllerName, MaCu, SoDongCu, MaMoi, @lyDo, @nguoi FROM @doi;
        DECLARE @v UNIQUEIDENTIFIER, @c VARCHAR(256), @m INT;
        DECLARE cu CURSOR LOCAL FAST_FORWARD FOR SELECT VaiTroId, ControllerName, MaMoi FROM @doi;
        OPEN cu; FETCH NEXT FROM cu INTO @v, @c, @m;
        WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_HT_PhanQuyen_DatMa @v, @c, @m; FETCH NEXT FROM cu INTO @v, @c, @m; END
        CLOSE cu; DEALLOCATE cu;
    COMMIT;

    SELECT (SELECT COUNT(*) FROM @doi) SoThayDoi, CASE WHEN EXISTS (SELECT 1 FROM @doi) THEN CAST(@lo AS VARCHAR(36)) END Lo;
    SELECT CAST(T.Id AS VARCHAR(36)) Id, T.UserName FROM dbo.TAIKHOAN T WHERE T.VaiTroId IN (SELECT DISTINCT VaiTroId FROM @doi) AND ISNULL(T.IsDeleted, 0) = 0;
END
GO

/* Phục hồi một lô: chỉ dòng mà mã hiện vẫn đúng mã lô đã đặt (MaMoi; NULL = vẫn không có dòng) */
CREATE OR ALTER PROCEDURE dbo.sp_HT_PhanQuyen_SuaChua_PhucHoi
    @iNguoi VARCHAR(256), @iLo UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @nguoi VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, ''))));
    IF @nguoi NOT IN ('ceo', 'admin') THROW 52155, N'Chỉ tài khoản ceo / admin được sửa nhóm quyền ở đây.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.HT_PHANQUYEN_SUA_LS WHERE Lo = @iLo AND DaPhucHoi = 0) THROW 52156, N'Lần sửa này không còn gì để phục hồi.', 1;

    DECLARE @tra TABLE (Id UNIQUEIDENTIFIER, VaiTroId UNIQUEIDENTIFIER, ControllerName VARCHAR(256), MaCu INT NULL, SoDongCu INT, Duoc BIT);
    INSERT @tra SELECT L.Id, L.VaiTroId, L.ControllerName, L.MaCu, L.SoDongCu,
                       CASE WHEN ISNULL(dbo.fn_HT_PhanQuyen_Ma(L.VaiTroId, L.ControllerName), -1) = ISNULL(L.MaMoi, -1)
                                 OR (L.MaMoi IS NULL AND dbo.fn_HT_PhanQuyen_Ma(L.VaiTroId, L.ControllerName) IS NULL) THEN 1 ELSE 0 END
    FROM dbo.HT_PHANQUYEN_SUA_LS L WHERE L.Lo = @iLo AND L.DaPhucHoi = 0;

    BEGIN TRAN;
        DECLARE @v UNIQUEIDENTIFIER, @c VARCHAR(256), @m INT, @n INT;
        DECLARE cu CURSOR LOCAL FAST_FORWARD FOR SELECT VaiTroId, ControllerName, MaCu, SoDongCu FROM @tra WHERE Duoc = 1;
        OPEN cu; FETCH NEXT FROM cu INTO @v, @c, @m, @n;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            EXEC dbo.sp_HT_PhanQuyen_DatMa @v, @c, @m;
            -- dòng trùng đã gộp: KHÔNG tạo lại dòng trùng (chỉ mục duy nhất UX_PHANQUYEN_VaiTro_Controller) — mã gộp = quyền hiệu lực như trước
            FETCH NEXT FROM cu INTO @v, @c, @m, @n;
        END
        CLOSE cu; DEALLOCATE cu;
        UPDATE L SET DaPhucHoi = 1, NguoiPhucHoi = @nguoi, LucPhucHoi = GETDATE() FROM dbo.HT_PHANQUYEN_SUA_LS L JOIN @tra T ON T.Id = L.Id AND T.Duoc = 1;
    COMMIT;

    SELECT (SELECT COUNT(*) FROM @tra WHERE Duoc = 1) DaPhucHoi, (SELECT COUNT(*) FROM @tra WHERE Duoc = 0) BoQua;
    SELECT CAST(T.Id AS VARCHAR(36)) Id, T.UserName FROM dbo.TAIKHOAN T WHERE T.VaiTroId IN (SELECT DISTINCT VaiTroId FROM @tra WHERE Duoc = 1) AND ISNULL(T.IsDeleted, 0) = 0;
END
GO
