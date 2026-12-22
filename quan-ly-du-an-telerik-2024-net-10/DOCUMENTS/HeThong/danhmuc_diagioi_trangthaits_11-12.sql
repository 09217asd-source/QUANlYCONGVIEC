/* =====================================================================================================================
   MÀN «ĐỊA GIỚI HÀNH CHÍNH» (Tỉnh/Thành · Quận/Huyện · Phường/Xã) + «TRẠNG THÁI TÀI SẢN» — 11/12/2026 khuya
   Chủ dự án: «Làm màn cho Tỉnh/Quận/Phường và Trạng thái tài sản» (đưa vào «03. Danh mục dùng chung», chỉ admin — xem
   danhmuc_dungchung_gom_goquyen_11-12.sql).
   · Bảng nhật ký DM_DIAGIOI_LS (mọi lần thêm / sửa / xoá / phục hồi: trước–sau JSON) → phục hồi theo lần.
   · dbo.sp_DM_DiaGioi @Lenh (ds | luu | xoa | phuchoi | ls), @Json, @Nguoi → một cột JSON.
       Cap: tinh (SYS_TINHTHANH) · huyen (SYS_QUANHUYEN, ChaId = TinhThanhId) · xa (SYS_PHUONGXA, ChaId = QuanHuyenId) · tts (SYS_TRANGTHAITAISAN).
       Địa giới: xoá = xoá mềm (IsDeleted), chặn khi còn cấp dưới đang dùng. Trạng thái TS: không có cột xoá mềm → chỉ xoá khi
       không tài sản nào đang dùng, bản trước ghi nhật ký, phục hồi giữ nguyên Id (IDENTITY_INSERT).
       Tìm không dấu (COLLATE Latin1_General_CI_AI). Quyền kiểm ở BE (controller tinhthanh / quanhuyen / phuongxa / trangthaitaisan).
   · SYS_MENU nhóm «03. Danh mục dùng chung»: tinhthanh (hiện menu: «Địa giới hành chính»), quanhuyen + phuongxa (ẩn menu, giữ khoá quyền),
     trangthaitaisan («Trạng thái tài sản») + PHANQUYEN đủ quyền cho vai trò của admin (chỉ admin — như mọi danh mục nhóm 03).
   Idempotent (CREATE OR ALTER). Sao lưu: _bk_SYS_MENU_diagioi_20261211. Phục hồi: khối cuối tệp.
   Đã chạy: DEV ✓ 11/12 khuya (thử ds/luu/xoa/phuchoi/ls cả 4 cấp, đã dọn dữ liệu thử) · PROD ✓ 11/12 khuya (chủ dự án «Chạy PROD»; md5 sp_DM_DiaGioi DEV = PROD 32351CAE; PHANQUYEN chỉ admin 4 dòng)
   ===================================================================================================================== */
SET NOCOUNT ON;
GO
IF OBJECT_ID('dbo.DM_DIAGIOI_LS') IS NULL
CREATE TABLE dbo.DM_DIAGIOI_LS
(
    Id       BIGINT IDENTITY(1,1) PRIMARY KEY,
    Cap      VARCHAR(10)   NOT NULL,
    KhoaId   NVARCHAR(50)  NOT NULL,
    ThaoTac  VARCHAR(10)   NOT NULL,          -- THEM / SUA / XOA / PHUCHOI
    Truoc    NVARCHAR(MAX) NULL,
    Sau      NVARCHAR(MAX) NULL,
    Nguoi    NVARCHAR(100) NULL,
    Ngay     DATETIME      NOT NULL DEFAULT GETDATE()
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DM_DIAGIOI_LS_Cap' AND object_id = OBJECT_ID('dbo.DM_DIAGIOI_LS'))
    CREATE INDEX IX_DM_DIAGIOI_LS_Cap ON dbo.DM_DIAGIOI_LS (Cap, Ngay DESC);
GO
CREATE OR ALTER PROCEDURE dbo.sp_DM_DiaGioi
    @Lenh  VARCHAR(20),
    @Json  NVARCHAR(MAX) = NULL,
    @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @Json = ISNULL(NULLIF(@Json, N''), N'{}');
    IF ISJSON(@Json) = 0 THROW 51000, N'Tham số không hợp lệ.', 1;

    DECLARE @Cap   VARCHAR(10)   = LOWER(JSON_VALUE(@Json, '$.Cap')),
            @Tim   NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@Json, '$.Tim'))), N''),
            @DaXoa BIT           = CASE WHEN JSON_VALUE(@Json, '$.DaXoa') IN ('true', '1') THEN 1 ELSE 0 END,
            @ChaId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@Json, '$.ChaId') AS UNIQUEIDENTIFIER),
            @IdTxt NVARCHAR(50)  = NULLIF(JSON_VALUE(@Json, '$.Id'), N''),
            @Ma    NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@Json, '$.Ma'))), N''),
            @Ten   NVARCHAR(600) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@Json, '$.Ten'))), N''),
            @MoTa  NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@Json, '$.MoTa'))), N''),
            @ThuTu INT           = TRY_CAST(JSON_VALUE(@Json, '$.ThuTu') AS INT),
            @ThanhThi BIT        = CASE WHEN JSON_VALUE(@Json, '$.IsThanhThi') IN ('true', '1') THEN 1 ELSE 0 END,
            @Nay   DATETIME      = GETDATE();
    IF @Cap NOT IN ('tinh', 'huyen', 'xa', 'tts') THROW 51000, N'Cấp danh mục không hợp lệ.', 1;
    DECLARE @TimL NVARCHAR(210) = N'%' + REPLACE(REPLACE(REPLACE(@Tim, N'[', N'[[]'), N'%', N'[%]'), N'_', N'[_]') + N'%';

    /* ------------------------------ DANH SÁCH ------------------------------ */
    IF @Lenh = 'ds'
    BEGIN
        IF @Cap = 'tinh'
            SELECT (SELECT T.Id, T.Ma, T.Ten, ThuTu = T.ThuTuHienThi, T.IsDeleted, T.NguoiSua, T.NgaySua,
                           SoCon = (SELECT COUNT(*) FROM dbo.SYS_QUANHUYEN Q WHERE Q.TinhThanhId = T.Id AND Q.IsDeleted = 0)
                    FROM dbo.SYS_TINHTHANH T
                    WHERE T.IsDeleted = @DaXoa
                      AND (@Tim IS NULL OR T.Ten COLLATE Latin1_General_CI_AI LIKE @TimL OR T.Ma COLLATE Latin1_General_CI_AI LIKE @TimL)
                    ORDER BY ISNULL(T.ThuTuHienThi, 9999), T.Ten
                    FOR JSON PATH, INCLUDE_NULL_VALUES) AS Kq;
        ELSE IF @Cap = 'huyen'
            SELECT (SELECT TOP (500) Q.Id, Q.Ma, Q.Ten, Q.MoTa, ThuTu = Q.ThuTuHienThi, Q.IsDeleted, Q.NguoiSua, Q.NgaySua,
                           ChaId = Q.TinhThanhId, TenCha = T.Ten,
                           SoCon = (SELECT COUNT(*) FROM dbo.SYS_PHUONGXA X WHERE X.QuanHuyenId = Q.Id AND X.IsDeleted = 0)
                    FROM dbo.SYS_QUANHUYEN Q LEFT JOIN dbo.SYS_TINHTHANH T ON T.Id = Q.TinhThanhId
                    WHERE Q.IsDeleted = @DaXoa
                      AND (Q.TinhThanhId = @ChaId OR (@ChaId IS NULL AND (@Tim IS NOT NULL OR @DaXoa = 1)))
                      AND (@Tim IS NULL OR Q.Ten COLLATE Latin1_General_CI_AI LIKE @TimL OR Q.Ma COLLATE Latin1_General_CI_AI LIKE @TimL)
                    ORDER BY ISNULL(Q.ThuTuHienThi, 9999), Q.Ten
                    FOR JSON PATH, INCLUDE_NULL_VALUES) AS Kq;
        ELSE IF @Cap = 'xa'
            SELECT (SELECT TOP (500) X.Id, X.Ma, X.Ten, X.MoTa, ThuTu = X.ThuTuHienThi, X.IsThanhThi, X.IsDeleted, X.NguoiSua, X.NgaySua,
                           ChaId = X.QuanHuyenId, TenCha = Q.Ten, TenTinh = T.Ten, TinhId = Q.TinhThanhId
                    FROM dbo.SYS_PHUONGXA X LEFT JOIN dbo.SYS_QUANHUYEN Q ON Q.Id = X.QuanHuyenId LEFT JOIN dbo.SYS_TINHTHANH T ON T.Id = Q.TinhThanhId
                    WHERE X.IsDeleted = @DaXoa
                      AND (X.QuanHuyenId = @ChaId OR (@ChaId IS NULL AND (@Tim IS NOT NULL OR @DaXoa = 1)))
                      AND (@Tim IS NULL OR X.Ten COLLATE Latin1_General_CI_AI LIKE @TimL OR X.Ma COLLATE Latin1_General_CI_AI LIKE @TimL)
                    ORDER BY ISNULL(X.ThuTuHienThi, 9999), X.Ten
                    FOR JSON PATH, INCLUDE_NULL_VALUES) AS Kq;
        ELSE IF @DaXoa = 1   -- trạng thái tài sản đã xoá: lấy bản cuối trong nhật ký, chưa được phục hồi
            SELECT (SELECT Id = TRY_CAST(L.KhoaId AS INT), Ten = JSON_VALUE(L.Truoc, '$.Ten'), IsDeleted = CAST(1 AS BIT),
                           NguoiSua = L.Nguoi, NgaySua = L.Ngay, SoDung = 0
                    FROM dbo.DM_DIAGIOI_LS L
                    WHERE L.Cap = 'tts' AND L.ThaoTac = 'XOA'
                      AND L.Id = (SELECT MAX(L2.Id) FROM dbo.DM_DIAGIOI_LS L2 WHERE L2.Cap = 'tts' AND L2.KhoaId = L.KhoaId)
                      AND NOT EXISTS (SELECT 1 FROM dbo.SYS_TRANGTHAITAISAN S WHERE S.Id = TRY_CAST(L.KhoaId AS INT))
                    ORDER BY L.Ngay DESC
                    FOR JSON PATH, INCLUDE_NULL_VALUES) AS Kq;
        ELSE
            SELECT (SELECT S.Id, Ten = S.TenGoi, IsDeleted = CAST(0 AS BIT),
                           SoDung = (SELECT COUNT(*) FROM dbo.THONGTINTAISAN A WHERE A.TrangThaiId = S.Id AND ISNULL(A.IsDeleted, 0) = 0)
                    FROM dbo.SYS_TRANGTHAITAISAN S
                    WHERE @Tim IS NULL OR S.TenGoi COLLATE Latin1_General_CI_AI LIKE @TimL
                    ORDER BY S.Id
                    FOR JSON PATH, INCLUDE_NULL_VALUES) AS Kq;
        RETURN;
    END

    /* ------------------------------ NHẬT KÝ ------------------------------ */
    IF @Lenh = 'ls'
    BEGIN
        SELECT (SELECT TOP (200) L.Id, L.KhoaId, L.ThaoTac, L.Truoc, L.Sau, L.Nguoi, L.Ngay
                FROM dbo.DM_DIAGIOI_LS L
                WHERE L.Cap = @Cap AND (@IdTxt IS NULL OR L.KhoaId = @IdTxt)
                ORDER BY L.Id DESC
                FOR JSON PATH, INCLUDE_NULL_VALUES) AS Kq;
        RETURN;
    END

    /* ------------------------------ LƯU (thêm / sửa) ------------------------------ */
    IF @Lenh = 'luu'
    BEGIN
        IF @Ten IS NULL THROW 51000, N'Chưa nhập tên.', 1;
        DECLARE @Truoc NVARCHAR(MAX), @Sau NVARCHAR(MAX), @Khoa NVARCHAR(50), @Moi BIT = CASE WHEN @IdTxt IS NULL THEN 1 ELSE 0 END;
        BEGIN TRAN;
        IF @Cap = 'tts'
        BEGIN
            DECLARE @IdI INT = TRY_CAST(@IdTxt AS INT);
            IF @Moi = 0 AND NOT EXISTS (SELECT 1 FROM dbo.SYS_TRANGTHAITAISAN WHERE Id = @IdI) THROW 51000, N'Không tìm thấy trạng thái.', 1;
            IF EXISTS (SELECT 1 FROM dbo.SYS_TRANGTHAITAISAN WHERE TenGoi = @Ten AND (@Moi = 1 OR Id <> @IdI)) THROW 51000, N'Đã có trạng thái cùng tên.', 1;
            IF @Moi = 1
            BEGIN
                INSERT dbo.SYS_TRANGTHAITAISAN (TenGoi) VALUES (@Ten);
                SET @IdI = SCOPE_IDENTITY();
            END
            ELSE
            BEGIN
                SET @Truoc = (SELECT Id, Ten = TenGoi FROM dbo.SYS_TRANGTHAITAISAN WHERE Id = @IdI FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                UPDATE dbo.SYS_TRANGTHAITAISAN SET TenGoi = @Ten WHERE Id = @IdI;
            END
            SET @Khoa = CAST(@IdI AS NVARCHAR(50));
            SET @Sau = (SELECT Id, Ten = TenGoi FROM dbo.SYS_TRANGTHAITAISAN WHERE Id = @IdI FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        END
        ELSE
        BEGIN
            DECLARE @Id UNIQUEIDENTIFIER = CASE WHEN @Moi = 1 THEN NEWID() ELSE TRY_CAST(@IdTxt AS UNIQUEIDENTIFIER) END;
            IF @Id IS NULL THROW 51000, N'Mã bản ghi không hợp lệ.', 1;
            IF @Cap = 'tinh'
            BEGIN
                IF @Moi = 0 AND NOT EXISTS (SELECT 1 FROM dbo.SYS_TINHTHANH WHERE Id = @Id) THROW 51000, N'Không tìm thấy tỉnh/thành.', 1;
                IF EXISTS (SELECT 1 FROM dbo.SYS_TINHTHANH WHERE IsDeleted = 0 AND Id <> @Id AND (Ten = @Ten OR (@Ma IS NOT NULL AND Ma = @Ma)))
                    THROW 51000, N'Đã có tỉnh/thành cùng tên hoặc cùng mã.', 1;
                SET @Truoc = (SELECT Id, Ma, Ten, ThuTu = ThuTuHienThi FROM dbo.SYS_TINHTHANH WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                IF @Moi = 1
                    INSERT dbo.SYS_TINHTHANH (Id, MaLienThong, Ma, Ten, ThuTuHienThi, NguoiTao, NgayTao, NguoiSua, NgaySua, IsDeleted)
                    VALUES (@Id, @Ma, @Ma, @Ten, @ThuTu, @Nguoi, @Nay, @Nguoi, @Nay, 0);
                ELSE
                    UPDATE dbo.SYS_TINHTHANH SET Ma = @Ma, Ten = @Ten, ThuTuHienThi = @ThuTu, NguoiSua = @Nguoi, NgaySua = @Nay WHERE Id = @Id;
                SET @Sau = (SELECT Id, Ma, Ten, ThuTu = ThuTuHienThi FROM dbo.SYS_TINHTHANH WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            END
            ELSE IF @Cap = 'huyen'
            BEGIN
                IF @Moi = 0 AND NOT EXISTS (SELECT 1 FROM dbo.SYS_QUANHUYEN WHERE Id = @Id) THROW 51000, N'Không tìm thấy quận/huyện.', 1;
                IF @Moi = 1 AND @ChaId IS NULL THROW 51000, N'Chưa chọn tỉnh/thành.', 1;
                IF @ChaId IS NULL SET @ChaId = (SELECT TinhThanhId FROM dbo.SYS_QUANHUYEN WHERE Id = @Id);
                IF NOT EXISTS (SELECT 1 FROM dbo.SYS_TINHTHANH WHERE Id = @ChaId AND IsDeleted = 0) THROW 51000, N'Tỉnh/thành không tồn tại hoặc đã xoá.', 1;
                IF EXISTS (SELECT 1 FROM dbo.SYS_QUANHUYEN WHERE IsDeleted = 0 AND Id <> @Id AND TinhThanhId = @ChaId AND (Ten = @Ten OR (@Ma IS NOT NULL AND Ma = @Ma)))
                    THROW 51000, N'Tỉnh/thành này đã có quận/huyện cùng tên hoặc cùng mã.', 1;
                SET @Truoc = (SELECT Id, Ma, Ten, MoTa, ThuTu = ThuTuHienThi, ChaId = TinhThanhId FROM dbo.SYS_QUANHUYEN WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                IF @Moi = 1
                    INSERT dbo.SYS_QUANHUYEN (Id, MaLienThong, Ma, Ten, MoTa, ThuTuHienThi, TinhThanhId, NguoiTao, NgayTao, NguoiSua, NgaySua, IsDeleted)
                    VALUES (@Id, @Ma, @Ma, @Ten, @MoTa, @ThuTu, @ChaId, @Nguoi, @Nay, @Nguoi, @Nay, 0);
                ELSE
                    UPDATE dbo.SYS_QUANHUYEN SET Ma = @Ma, Ten = @Ten, MoTa = @MoTa, ThuTuHienThi = @ThuTu, TinhThanhId = @ChaId, NguoiSua = @Nguoi, NgaySua = @Nay WHERE Id = @Id;
                SET @Sau = (SELECT Id, Ma, Ten, MoTa, ThuTu = ThuTuHienThi, ChaId = TinhThanhId FROM dbo.SYS_QUANHUYEN WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            END
            ELSE
            BEGIN
                IF @Moi = 0 AND NOT EXISTS (SELECT 1 FROM dbo.SYS_PHUONGXA WHERE Id = @Id) THROW 51000, N'Không tìm thấy phường/xã.', 1;
                IF @Moi = 1 AND @ChaId IS NULL THROW 51000, N'Chưa chọn quận/huyện.', 1;
                IF @ChaId IS NULL SET @ChaId = (SELECT QuanHuyenId FROM dbo.SYS_PHUONGXA WHERE Id = @Id);
                IF NOT EXISTS (SELECT 1 FROM dbo.SYS_QUANHUYEN WHERE Id = @ChaId AND IsDeleted = 0) THROW 51000, N'Quận/huyện không tồn tại hoặc đã xoá.', 1;
                IF EXISTS (SELECT 1 FROM dbo.SYS_PHUONGXA WHERE IsDeleted = 0 AND Id <> @Id AND QuanHuyenId = @ChaId AND (Ten = @Ten OR (@Ma IS NOT NULL AND Ma = @Ma)))
                    THROW 51000, N'Quận/huyện này đã có phường/xã cùng tên hoặc cùng mã.', 1;
                SET @Truoc = (SELECT Id, Ma, Ten, MoTa, ThuTu = ThuTuHienThi, IsThanhThi, ChaId = QuanHuyenId FROM dbo.SYS_PHUONGXA WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                IF @Moi = 1
                    INSERT dbo.SYS_PHUONGXA (Id, MaLienThong, Ma, Ten, MoTa, ThuTuHienThi, QuanHuyenId, IsThanhThi, NguoiTao, NgayTao, NguoiSua, NgaySua, IsDeleted)
                    VALUES (@Id, @Ma, @Ma, @Ten, @MoTa, @ThuTu, @ChaId, @ThanhThi, @Nguoi, @Nay, @Nguoi, @Nay, 0);
                ELSE
                    UPDATE dbo.SYS_PHUONGXA SET Ma = @Ma, Ten = @Ten, MoTa = @MoTa, ThuTuHienThi = @ThuTu, IsThanhThi = @ThanhThi, QuanHuyenId = @ChaId, NguoiSua = @Nguoi, NgaySua = @Nay WHERE Id = @Id;
                SET @Sau = (SELECT Id, Ma, Ten, MoTa, ThuTu = ThuTuHienThi, IsThanhThi, ChaId = QuanHuyenId FROM dbo.SYS_PHUONGXA WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            END
            SET @Khoa = CAST(@Id AS NVARCHAR(50));
        END
        INSERT dbo.DM_DIAGIOI_LS (Cap, KhoaId, ThaoTac, Truoc, Sau, Nguoi) VALUES (@Cap, @Khoa, CASE WHEN @Moi = 1 THEN 'THEM' ELSE 'SUA' END, @Truoc, @Sau, @Nguoi);
        COMMIT;
        SELECT @Sau AS Kq;
        RETURN;
    END

    /* ------------------------------ XOÁ / PHỤC HỒI (theo danh sách Ids) ------------------------------ */
    IF @Lenh IN ('xoa', 'phuchoi')
    BEGIN
        DECLARE @ds TABLE (K NVARCHAR(50) PRIMARY KEY);
        INSERT @ds SELECT DISTINCT CAST([value] AS NVARCHAR(50)) FROM OPENJSON(@Json, '$.Ids') WHERE NULLIF([value], '') IS NOT NULL;
        IF NOT EXISTS (SELECT 1 FROM @ds) THROW 51000, N'Chưa chọn dòng nào.', 1;
        DECLARE @n INT = 0;
        BEGIN TRAN;
        IF @Cap = 'tts'
        BEGIN
            IF @Lenh = 'xoa'
            BEGIN
                IF EXISTS (SELECT 1 FROM @ds d JOIN dbo.THONGTINTAISAN A ON A.TrangThaiId = TRY_CAST(d.K AS INT) AND ISNULL(A.IsDeleted, 0) = 0)
                    THROW 51000, N'Có trạng thái đang được tài sản sử dụng — không xoá được (đổi tên hoặc chuyển tài sản sang trạng thái khác trước).', 1;
                INSERT dbo.DM_DIAGIOI_LS (Cap, KhoaId, ThaoTac, Truoc, Nguoi)
                SELECT 'tts', CAST(S.Id AS NVARCHAR(50)), 'XOA', (SELECT S.Id, Ten = S.TenGoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @Nguoi
                FROM dbo.SYS_TRANGTHAITAISAN S JOIN @ds d ON TRY_CAST(d.K AS INT) = S.Id;
                DELETE S FROM dbo.SYS_TRANGTHAITAISAN S JOIN @ds d ON TRY_CAST(d.K AS INT) = S.Id;
                SET @n = @@ROWCOUNT;
            END
            ELSE
            BEGIN
                DECLARE @ph TABLE (Id INT PRIMARY KEY, Ten NVARCHAR(MAX));
                INSERT @ph
                SELECT TRY_CAST(L.KhoaId AS INT), JSON_VALUE(L.Truoc, '$.Ten')
                FROM dbo.DM_DIAGIOI_LS L JOIN @ds d ON d.K = L.KhoaId
                WHERE L.Cap = 'tts' AND L.ThaoTac = 'XOA'
                  AND L.Id = (SELECT MAX(L2.Id) FROM dbo.DM_DIAGIOI_LS L2 WHERE L2.Cap = 'tts' AND L2.KhoaId = L.KhoaId)
                  AND NOT EXISTS (SELECT 1 FROM dbo.SYS_TRANGTHAITAISAN S WHERE S.Id = TRY_CAST(L.KhoaId AS INT));
                IF EXISTS (SELECT 1 FROM @ph p JOIN dbo.SYS_TRANGTHAITAISAN S ON S.TenGoi = p.Ten) THROW 51000, N'Đã có trạng thái cùng tên — không phục hồi được.', 1;
                SET IDENTITY_INSERT dbo.SYS_TRANGTHAITAISAN ON;
                INSERT dbo.SYS_TRANGTHAITAISAN (Id, TenGoi) SELECT Id, Ten FROM @ph;
                SET @n = @@ROWCOUNT;
                SET IDENTITY_INSERT dbo.SYS_TRANGTHAITAISAN OFF;
                INSERT dbo.DM_DIAGIOI_LS (Cap, KhoaId, ThaoTac, Sau, Nguoi)
                SELECT 'tts', CAST(p.Id AS NVARCHAR(50)), 'PHUCHOI', (SELECT p.Id, p.Ten FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @Nguoi FROM @ph p;
            END
        END
        ELSE
        BEGIN
            DECLARE @g TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
            INSERT @g SELECT DISTINCT TRY_CAST(K AS UNIQUEIDENTIFIER) FROM @ds WHERE TRY_CAST(K AS UNIQUEIDENTIFIER) IS NOT NULL;
            DECLARE @xoa BIT = CASE WHEN @Lenh = 'xoa' THEN 1 ELSE 0 END;
            IF @xoa = 1 AND @Cap = 'tinh' AND EXISTS (SELECT 1 FROM dbo.SYS_QUANHUYEN Q JOIN @g g ON g.Id = Q.TinhThanhId WHERE Q.IsDeleted = 0)
                THROW 51000, N'Tỉnh/thành còn quận/huyện — xoá quận/huyện trước.', 1;
            IF @xoa = 1 AND @Cap = 'huyen' AND EXISTS (SELECT 1 FROM dbo.SYS_PHUONGXA X JOIN @g g ON g.Id = X.QuanHuyenId WHERE X.IsDeleted = 0)
                THROW 51000, N'Quận/huyện còn phường/xã — xoá phường/xã trước.', 1;
            IF @xoa = 0 AND @Cap = 'huyen' AND EXISTS (SELECT 1 FROM dbo.SYS_QUANHUYEN Q JOIN @g g ON g.Id = Q.Id JOIN dbo.SYS_TINHTHANH T ON T.Id = Q.TinhThanhId WHERE T.IsDeleted = 1)
                THROW 51000, N'Tỉnh/thành của quận/huyện đang bị xoá — phục hồi tỉnh/thành trước.', 1;
            IF @xoa = 0 AND @Cap = 'xa' AND EXISTS (SELECT 1 FROM dbo.SYS_PHUONGXA X JOIN @g g ON g.Id = X.Id JOIN dbo.SYS_QUANHUYEN Q ON Q.Id = X.QuanHuyenId WHERE Q.IsDeleted = 1)
                THROW 51000, N'Quận/huyện của phường/xã đang bị xoá — phục hồi quận/huyện trước.', 1;
            IF @Cap = 'tinh'
                UPDATE T SET IsDeleted = @xoa, NguoiXoa = CASE WHEN @xoa = 1 THEN @Nguoi ELSE NguoiXoa END, NgayXoa = CASE WHEN @xoa = 1 THEN @Nay ELSE NgayXoa END, NguoiSua = @Nguoi, NgaySua = @Nay
                FROM dbo.SYS_TINHTHANH T JOIN @g g ON g.Id = T.Id WHERE T.IsDeleted <> @xoa;
            ELSE IF @Cap = 'huyen'
                UPDATE Q SET IsDeleted = @xoa, NguoiXoa = CASE WHEN @xoa = 1 THEN @Nguoi ELSE NguoiXoa END, NgayXoa = CASE WHEN @xoa = 1 THEN @Nay ELSE NgayXoa END, NguoiSua = @Nguoi, NgaySua = @Nay
                FROM dbo.SYS_QUANHUYEN Q JOIN @g g ON g.Id = Q.Id WHERE Q.IsDeleted <> @xoa;
            ELSE
                UPDATE X SET IsDeleted = @xoa, NguoiXoa = CASE WHEN @xoa = 1 THEN @Nguoi ELSE NguoiXoa END, NgayXoa = CASE WHEN @xoa = 1 THEN @Nay ELSE NgayXoa END, NguoiSua = @Nguoi, NgaySua = @Nay
                FROM dbo.SYS_PHUONGXA X JOIN @g g ON g.Id = X.Id WHERE X.IsDeleted <> @xoa;
            SET @n = @@ROWCOUNT;
            INSERT dbo.DM_DIAGIOI_LS (Cap, KhoaId, ThaoTac, Nguoi) SELECT @Cap, CAST(g.Id AS NVARCHAR(50)), CASE WHEN @xoa = 1 THEN 'XOA' ELSE 'PHUCHOI' END, @Nguoi FROM @g g;
        END
        COMMIT;
        SELECT (SELECT SoDong = @n FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Kq;
        RETURN;
    END;

    THROW 51000, N'Lệnh không hợp lệ.', 1;
END
GO

/* ---------- Menu nhóm 03 + quyền admin ---------- */
SET XACT_ABORT ON;
BEGIN TRAN;
IF OBJECT_ID('dbo._bk_SYS_MENU_diagioi_20261211') IS NULL
    SELECT *, NgaySaoLuu = GETDATE() INTO dbo._bk_SYS_MENU_diagioi_20261211 FROM dbo.SYS_MENU;
DECLARE @nhom03 UNIQUEIDENTIFIER = (SELECT TOP 1 g.Id FROM dbo.PHANQUYEN_NHOMQUYEN g JOIN dbo.PHANQUYEN_NHOMQUYEN p ON p.Id = g.ParentId
                                    WHERE g.TenGoi = N'03. Danh mục dùng chung' AND p.TenGoi = N'Quản trị hệ thống');
DECLARE @vtAdmin UNIQUEIDENTIFIER = (SELECT TOP 1 VaiTroId FROM dbo.TAIKHOAN WHERE LOWER(UserName) = 'admin' AND IsDeleted = 0);
IF @nhom03 IS NULL OR @vtAdmin IS NULL THROW 51000, N'Thiếu nhóm «03. Danh mục dùng chung» hoặc vai trò admin.', 1;
DECLARE @m TABLE (Ctl VARCHAR(200), C VARCHAR(100), Ten NVARCHAR(200), Sort INT, Hien BIT);
INSERT @m VALUES ('tinhthanhcontroller', 'tinhthanh', N'Địa giới hành chính', 46, 1),
                 ('quanhuyencontroller', 'quanhuyen', N'Quận/Huyện', 47, 0),
                 ('phuongxacontroller', 'phuongxa', N'Phường/Xã', 48, 0),
                 ('trangthaitaisancontroller', 'trangthaitaisan', N'Trạng thái tài sản', 49, 1);
INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
SELECT x.Ctl, x.C, 'index', x.Ten, @nhom03, x.Sort, 1, 1, 1, 1, 0, 0, 1, x.Hien
FROM @m x WHERE NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU s WHERE s.ControllerName = x.Ctl);
INSERT dbo.PHANQUYEN (VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT @vtAdmin, x.Ctl, 1, 1, 1, 1, 0, 0 FROM @m x
WHERE NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @vtAdmin AND p.ControllerName = x.Ctl);
COMMIT;
GO

/* ===== PHỤC HỒI =====
-- Dữ liệu: mỗi lần sửa có trong DM_DIAGIOI_LS (Truoc) — phục hồi theo lần bằng tay hoặc nút «Phục hồi» trên màn (xoá).
DELETE p FROM dbo.PHANQUYEN p WHERE p.ControllerName IN ('tinhthanhcontroller','quanhuyencontroller','phuongxacontroller','trangthaitaisancontroller')
  AND NOT EXISTS (SELECT 1 FROM dbo._bk_SYS_MENU_diagioi_20261211 b WHERE b.ControllerName = p.ControllerName);
DELETE m FROM dbo.SYS_MENU m WHERE m.ControllerName IN ('tinhthanhcontroller','quanhuyencontroller','phuongxacontroller','trangthaitaisancontroller')
  AND NOT EXISTS (SELECT 1 FROM dbo._bk_SYS_MENU_diagioi_20261211 b WHERE b.ControllerName = m.ControllerName);
DROP PROCEDURE IF EXISTS dbo.sp_DM_DiaGioi;   -- giữ bảng DM_DIAGIOI_LS (nhật ký)
*/
