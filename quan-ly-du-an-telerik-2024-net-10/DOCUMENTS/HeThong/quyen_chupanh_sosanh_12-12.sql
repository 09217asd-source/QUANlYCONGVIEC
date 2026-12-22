/* ============================================================================
   P0-1 — Chụp ảnh / so sánh quyền hiệu lực mọi tài khoản (12/12/2026)
   Báo cáo: DOCUMENTS/HeThong/RaSoat_QuyenSYSMENU_12-12.md mục 8. Chủ dự án «Làm P0 trước» (12/12 tối), nguyên tắc «giữ nguyên quyền tài khoản đang có».

   Dùng trước / sau mỗi đợt đổi phân quyền: chụp → sửa → so (0 dòng khác = không ai mất / thêm quyền).
   Nguồn = ĐÚNG thứ FE/BE đọc: dbo.sp_HT_UYQUYEN_QuyenHieuLuc (vai trò chính ∪ nhóm ∪ nhóm mặc định ∪ cấp thêm ∪ uỷ quyền còn hạn − bỏ riêng,
   kèm dòng đánh dấu «qr:» hạn chế riêng). Mã 6 bit: 1 Xem · 2 Thêm · 4 Sửa · 8 Xoá · 16 Duyệt · 32 Thống kê. Chỉ lưu dòng mã > 0.

   Đối tượng:
     bảng dbo.HT_QUYEN_CHUPANH (Lo, Nhan, NguoiChup, NgayChup, UserName, ControllerName, Ma)
     dbo.sp_HT_Quyen_ChupAnh @iNhan, @iNguoi                    → Lo, SoTK, SoDong, SoXem
     dbo.sp_HT_Quyen_SoSanh  @iLo, @iLo2 = NULL (NULL = bây giờ) → dòng khác (UserName, ControllerName, TenGoi, MaTruoc, MaSau, Mat, Them)
     dbo.sp_HT_QuyenHieuLuc_Doc @UserName, @Controller          → 1 dòng MODELPhanQuyen (cho CORE C# hỏi quyền một chức năng)
   Chỉ ghi bảng ảnh chụp; không đổi quyền ai. Idempotent (CREATE OR ALTER, bảng tạo khi chưa có).
   ĐÃ CHẠY: DEV ✓ 12/12 (chụp «Trước P0 (DEV)» lô 8A1C28C8…, 50 TK / 3.321 dòng; so ngay 0 khác) · PROD ✓ 12/12 «chạy PROD» (lô «Trước P0 (PROD)» 265EFA16…, 72 TK / 3.185 dòng; md5 = DEV)
   PHỤC HỒI: cuối tệp.
   ============================================================================ */
SET NOCOUNT ON;
IF OBJECT_ID('dbo.HT_QUYEN_CHUPANH') IS NULL
BEGIN
    CREATE TABLE dbo.HT_QUYEN_CHUPANH (
        Lo uniqueidentifier NOT NULL,
        Nhan nvarchar(200) NULL,
        NguoiChup varchar(256) NULL,
        NgayChup datetime NOT NULL CONSTRAINT DF_HT_QUYEN_CHUPANH_Ngay DEFAULT (GETDATE()),
        UserName varchar(256) NOT NULL,
        ControllerName varchar(300) NOT NULL,
        Ma int NOT NULL,
        CONSTRAINT PK_HT_QUYEN_CHUPANH PRIMARY KEY (Lo, UserName, ControllerName)
    );
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HT_Quyen_TinhTatCa
AS
BEGIN
    -- 12/12/2026: quyền hiệu lực mọi tài khoản đang hoạt động, đúng nguồn FE (sp_HT_UYQUYEN_QuyenHieuLuc).
    -- Người gọi tạo sẵn #KqQuyen (UserName varchar(256), ControllerName varchar(300), Ma int) thì ghi vào đó (tránh INSERT…EXEC lồng nhau);
    -- gọi trực tiếp thì trả bảng kết quả. Chỉ dòng Ma > 0.
    SET NOCOUNT ON;
    DECLARE @TraVe bit = 0;
    IF OBJECT_ID('tempdb..#KqQuyen') IS NULL
    BEGIN
        SET @TraVe = 1;
        CREATE TABLE #KqQuyen (UserName varchar(256), ControllerName varchar(300), Ma int);
    END
    CREATE TABLE #Mot (ControllerName varchar(300), IsXem bit, IsThem bit, IsCapNhat bit, IsXoa bit, IsDuyet bit, IsThongKe bit);
    DECLARE @Id uniqueidentifier, @U varchar(256);
    DECLARE cu CURSOR LOCAL FAST_FORWARD FOR
        SELECT Id, UserName FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND UserName IS NOT NULL;
    OPEN cu; FETCH NEXT FROM cu INTO @Id, @U;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        TRUNCATE TABLE #Mot;
        INSERT #Mot EXEC dbo.sp_HT_UYQUYEN_QuyenHieuLuc @UserId = @Id;
        INSERT #KqQuyen (UserName, ControllerName, Ma)
        SELECT @U, X.C, X.Ma FROM (
            SELECT C = LOWER(ControllerName),
                   Ma = MAX(CAST(IsXem AS int)) | MAX(CAST(IsThem AS int)) * 2 | MAX(CAST(IsCapNhat AS int)) * 4
                      | MAX(CAST(IsXoa AS int)) * 8 | MAX(CAST(IsDuyet AS int)) * 16 | MAX(CAST(IsThongKe AS int)) * 32
            FROM #Mot WHERE ControllerName IS NOT NULL GROUP BY LOWER(ControllerName)) X
        WHERE X.Ma > 0;
        FETCH NEXT FROM cu INTO @Id, @U;
    END
    CLOSE cu; DEALLOCATE cu;
    IF @TraVe = 1 SELECT UserName, ControllerName, Ma FROM #KqQuyen;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HT_Quyen_ChupAnh
    @iNhan nvarchar(200) = NULL,
    @iNguoi varchar(256) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Lo uniqueidentifier = NEWID();
    CREATE TABLE #KqQuyen (UserName varchar(256), ControllerName varchar(300), Ma int);
    EXEC dbo.sp_HT_Quyen_TinhTatCa;
    INSERT dbo.HT_QUYEN_CHUPANH (Lo, Nhan, NguoiChup, UserName, ControllerName, Ma)
    SELECT @Lo, @iNhan, @iNguoi, UserName, ControllerName, Ma FROM #KqQuyen;
    SELECT Lo = CAST(@Lo AS varchar(36)), Nhan = @iNhan, SoTK = COUNT(DISTINCT UserName), SoDong = COUNT(*), SoXem = SUM(Ma & 1) FROM #KqQuyen;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HT_Quyen_SoSanh
    @iLo uniqueidentifier,
    @iLo2 uniqueidentifier = NULL   -- NULL = quyền hiệu lực bây giờ
AS
BEGIN
    SET NOCOUNT ON;
    CREATE TABLE #A (UserName varchar(256), ControllerName varchar(300), Ma int);
    CREATE TABLE #KqQuyen (UserName varchar(256), ControllerName varchar(300), Ma int);
    INSERT #A SELECT UserName, ControllerName, Ma FROM dbo.HT_QUYEN_CHUPANH WHERE Lo = @iLo;
    IF @iLo2 IS NULL EXEC dbo.sp_HT_Quyen_TinhTatCa;
    ELSE INSERT #KqQuyen SELECT UserName, ControllerName, Ma FROM dbo.HT_QUYEN_CHUPANH WHERE Lo = @iLo2;
    -- chỉ so tài khoản có mặt ở cả hai bên (tài khoản mới tạo / vừa khoá báo riêng ở bảng thứ hai)
    SELECT UserName = COALESCE(a.UserName, b.UserName), ControllerName = COALESCE(a.ControllerName, b.ControllerName),
           TenGoi = (SELECT TOP 1 TenGoi FROM dbo.SYS_MENU m WHERE m.ControllerName = COALESCE(a.ControllerName, b.ControllerName)),
           MaTruoc = ISNULL(a.Ma, 0), MaSau = ISNULL(b.Ma, 0),
           Mat = ISNULL(a.Ma, 0) & ~ISNULL(b.Ma, 0), Them = ISNULL(b.Ma, 0) & ~ISNULL(a.Ma, 0)
    FROM #A a FULL JOIN #KqQuyen b ON b.UserName = a.UserName AND b.ControllerName = a.ControllerName
    WHERE ISNULL(a.Ma, 0) <> ISNULL(b.Ma, 0)
      AND COALESCE(a.UserName, b.UserName) IN (SELECT UserName FROM #A INTERSECT SELECT UserName FROM #KqQuyen)
    ORDER BY 1, 2;
    SELECT TKChiTruoc = (SELECT COUNT(DISTINCT UserName) FROM #A WHERE UserName NOT IN (SELECT UserName FROM #KqQuyen)),
           TKChiSau   = (SELECT COUNT(DISTINCT UserName) FROM #KqQuyen WHERE UserName NOT IN (SELECT UserName FROM #A)),
           SoTK = (SELECT COUNT(DISTINCT UserName) FROM #KqQuyen);
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HT_QuyenHieuLuc_Doc
    @UserName varchar(256),
    @Controller varchar(300)
AS
BEGIN
    -- 12/12/2026: quyền hiệu lực một tài khoản trên một chức năng (dạng MODELPhanQuyen) — cho CORE C# thay so tên tài khoản viết cứng.
    -- Như sp_HT_UYQUYEN_QuyenHieuLuc (gồm uỷ quyền, bỏ riêng). Không có tài khoản → mọi cờ 0.
    SET NOCOUNT ON;
    DECLARE @Id uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @UserName AND ISNULL(IsDeleted, 0) = 0);
    CREATE TABLE #Mot (ControllerName varchar(300), IsXem bit, IsThem bit, IsCapNhat bit, IsXoa bit, IsDuyet bit, IsThongKe bit);
    IF @Id IS NOT NULL INSERT #Mot EXEC dbo.sp_HT_UYQUYEN_QuyenHieuLuc @UserId = @Id;
    SELECT ControllerName = @Controller,
           IsXem = CAST(ISNULL(MAX(CAST(IsXem AS int)), 0) AS bit), IsThem = CAST(ISNULL(MAX(CAST(IsThem AS int)), 0) AS bit),
           IsCapNhat = CAST(ISNULL(MAX(CAST(IsCapNhat AS int)), 0) AS bit), IsXoa = CAST(ISNULL(MAX(CAST(IsXoa AS int)), 0) AS bit),
           IsDuyet = CAST(ISNULL(MAX(CAST(IsDuyet AS int)), 0) AS bit), IsThongKe = CAST(ISNULL(MAX(CAST(IsThongKe AS int)), 0) AS bit),
           ThanhPhanCongTac = CAST(NULL AS nvarchar(100))
    FROM #Mot WHERE LOWER(ControllerName) = LOWER(@Controller);
END
GO

/* ===== CÁCH DÙNG =====
EXEC dbo.sp_HT_Quyen_ChupAnh @iNhan = N'Trước P0', @iNguoi = 'claude:quyen-sysmenu';   -- ghi nhớ Lo
-- … chạy script đổi quyền …
EXEC dbo.sp_HT_Quyen_SoSanh @iLo = '<Lo>';                                                -- 0 dòng = giữ nguyên
   ===== PHỤC HỒI =====
DROP PROCEDURE IF EXISTS dbo.sp_HT_Quyen_SoSanh, dbo.sp_HT_Quyen_ChupAnh, dbo.sp_HT_Quyen_TinhTatCa, dbo.sp_HT_QuyenHieuLuc_Doc;
DROP TABLE IF EXISTS dbo.HT_QUYEN_CHUPANH;   -- (chỉ khi chắc không cần ảnh chụp cũ; CORE C# P0-3 gọi sp_HT_QuyenHieuLuc_Doc — hoàn code trước)
*/
