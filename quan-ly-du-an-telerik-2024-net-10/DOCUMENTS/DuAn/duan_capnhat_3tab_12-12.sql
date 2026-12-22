/* =====================================================================================================
   «Cập nhật / Thêm dự án» 3 tab theo tệp mô tả «Cập nhật dư an.docx» (chủ dự án 12/12/2026 tối)
   ĐÃ CHẠY: DEV 12/12/2026 · PROD 12/12/2026 (chủ dự án «Chạy PROD»; md5 3 SP khớp: 19B91A4B / 44DF51D2 / 816176AF)

   Tab 2 «Giá trị hợp đồng»  — bảng giá HĐ theo hạng mục + điều khoản thanh toán:
     DUAN_HOPDONG_HANGMUC     dòng hạng mục (nội dung, ĐVT, SL, đơn giá, VAT) — tiền tính ở SP
     DUAN_HOPDONG_DIEUKHOAN   số đợt, % tạm ứng, đơn giá gồm VAT, phương thức xác định khối lượng (TYLE / KHOILUONG)
     DUAN_HOPDONG_DOT_KL      khối lượng từng hạng mục theo đợt (đợt = DUAN_QUANLYDUAN_DOTTHANHTOAN sẵn có, một nguồn với Thu dự án)
     DUAN_HOPDONG_GIATRI_LS   bản chụp trước mỗi lần lưu (phục hồi theo lần)
     dbo.sp_DUAN_HopDongGiaTri  DOC | LUU | LICHSU | PHUCHOI — chỉ người xem được hợp đồng (BE truyền @iXemHD = CanViewProjectContract)
       LUU ghi: tổng sau thuế → DUAN_QUANLYDUAN.GiaTriHD; VAT bình quân → DUAN_KHOAN.TyLeVAT (khoán ngầm sẵn có);
                đợt tạm ứng (LoaiDot 1, SoDot 0) + đợt 1..n (LoaiDot 2) → DUAN_QUANLYDUAN_DOTTHANHTOAN (SoTien = thực thu đợt);
                đợt thừa chưa thu / chưa đề nghị → xoá mềm; đợt đã thu giữ nguyên.

   Tab 3 «Kế hoạch thực hiện» — lưới riêng (chủ dự án: «viết lại riêng cho chức năng này»), ĐỒNG BỘ vào kế hoạch chi phí sẵn có:
     DUAN_KEHOACH_THUCHIEN     Hạng mục → Công việc → Khối lượng → Năng suất → Nhân sự → Máy móc → Từ–Đến → Chi phí
     DUAN_KEHOACH_THUCHIEN_LS  bản chụp trước mỗi lần lưu (phục hồi theo lần)
     dbo.sp_DUAN_KeHoachThucHien  DOC | LUU | LICHSU | PHUCHOI
       LUU: mỗi dòng lá → một dòng DUAN_KEHOACH_CHIPHI_CHITIET của kế hoạch mới nhất (GhiChu đầu «[KHTT]», liên kết công việc
            DUAN_KEHOACH_CHIPHI_CONGVIEC), dòng [KHTT] thừa xoá mềm, dòng khác của kế hoạch giữ nguyên, tính lại tổng như KeHoachChiPhiService.
            Chưa có kế hoạch → tạo phiên bản 1 (nháp). Kế hoạch đang CHỜ DUYỆT / ĐÃ DUYỆT → từ chối, dùng «Đề nghị điều chỉnh» sẵn có.
       Không trả giá trị hợp đồng / tỷ lệ khoán (mức khoán qua lệnh khcp-khoan-canhbao sẵn có).

   Văn bản «Kế hoạch triển khai» (Word mẫu mới):
     dbo.sp_DUAN_KHTK_VanBan — CHỈ ĐỌC, không tiền: dự án + hợp đồng + kế hoạch thực hiện + đợt (tỷ lệ, khối lượng) + mặc định đơn vị ký.

   Idempotent (IF NOT EXISTS / CREATE OR ALTER). Phục hồi: khối cuối tệp.
   ===================================================================================================== */
SET NOCOUNT ON;
GO
IF OBJECT_ID('dbo.DUAN_HOPDONG_HANGMUC') IS NULL
CREATE TABLE dbo.DUAN_HOPDONG_HANGMUC (
    Id        UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_HOPDONG_HANGMUC PRIMARY KEY,
    DuAnId    UNIQUEIDENTIFIER NOT NULL,
    ThuTu     INT              NOT NULL CONSTRAINT DF_DUAN_HDHM_ThuTu DEFAULT 0,
    NoiDung   NVARCHAR(500)    NOT NULL,
    DVT       NVARCHAR(50)     NULL,
    SoLuong   FLOAT            NULL,
    DonGia    FLOAT            NULL,
    VAT       FLOAT            NULL,
    IsDeleted BIT              NOT NULL CONSTRAINT DF_DUAN_HDHM_Xoa DEFAULT 0,
    NguoiSua  NVARCHAR(256)    NULL,
    NgaySua   DATETIME         NOT NULL CONSTRAINT DF_DUAN_HDHM_Ngay DEFAULT GETDATE());
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_HDHM_DuAn')
    CREATE INDEX IX_DUAN_HDHM_DuAn ON dbo.DUAN_HOPDONG_HANGMUC (DuAnId, IsDeleted, ThuTu);
GO
IF OBJECT_ID('dbo.DUAN_HOPDONG_DIEUKHOAN') IS NULL
CREATE TABLE dbo.DUAN_HOPDONG_DIEUKHOAN (
    DuAnId       UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_HOPDONG_DIEUKHOAN PRIMARY KEY,
    SoDot        INT              NULL,
    TyLeTamUng   FLOAT            NULL,
    DonGiaGomVAT BIT              NOT NULL CONSTRAINT DF_DUAN_HDDK_VAT DEFAULT 1,
    PhuongThuc   VARCHAR(20)      NOT NULL CONSTRAINT DF_DUAN_HDDK_PT DEFAULT 'TYLE',
    NguoiSua     NVARCHAR(256)    NULL,
    NgaySua      DATETIME         NOT NULL CONSTRAINT DF_DUAN_HDDK_Ngay DEFAULT GETDATE());
GO
IF OBJECT_ID('dbo.DUAN_HOPDONG_DOT_KL') IS NULL
CREATE TABLE dbo.DUAN_HOPDONG_DOT_KL (
    DotId     UNIQUEIDENTIFIER NOT NULL,
    HangMucId UNIQUEIDENTIFIER NOT NULL,
    KhoiLuong FLOAT            NULL,
    CONSTRAINT PK_DUAN_HOPDONG_DOT_KL PRIMARY KEY (DotId, HangMucId));
GO
IF OBJECT_ID('dbo.DUAN_HOPDONG_GIATRI_LS') IS NULL
CREATE TABLE dbo.DUAN_HOPDONG_GIATRI_LS (
    Id      BIGINT IDENTITY(1,1) CONSTRAINT PK_DUAN_HOPDONG_GIATRI_LS PRIMARY KEY,
    DuAnId  UNIQUEIDENTIFIER NOT NULL,
    TruocKhi NVARCHAR(MAX)   NULL,
    TongCu  FLOAT            NULL,
    TongMoi FLOAT            NULL,
    HanhDong VARCHAR(20)     NOT NULL,
    Nguoi   NVARCHAR(256)    NULL,
    Ngay    DATETIME         NOT NULL CONSTRAINT DF_DUAN_HDGT_LS_Ngay DEFAULT GETDATE());
GO
IF OBJECT_ID('dbo.DUAN_KEHOACH_THUCHIEN') IS NULL
CREATE TABLE dbo.DUAN_KEHOACH_THUCHIEN (
    Id            UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_KEHOACH_THUCHIEN PRIMARY KEY,
    DuAnId        UNIQUEIDENTIFIER NOT NULL,
    ChaId         UNIQUEIDENTIFIER NULL,          -- NULL = dòng hạng mục
    HangMucHdId   UNIQUEIDENTIFIER NULL,          -- hạng mục hợp đồng (tab 2) của dòng hạng mục
    CongViecId    UNIQUEIDENTIFIER NULL,          -- DM_CONGVIEC (danh mục công việc — đơn vị đo nhỏ nhất)
    TenGoi        NVARCHAR(500)    NOT NULL,
    DVT           NVARCHAR(50)     NULL,
    KhoiLuong     FLOAT            NULL,
    NangSuat      FLOAT            NULL,          -- đơn vị / ngày / người
    NhanSu        INT              NULL,
    MayMoc        INT              NULL,
    TuNgay        DATE             NULL,
    DenNgay       DATE             NULL,
    ChiPhi        FLOAT            NULL,
    GhiChu        NVARCHAR(500)    NULL,
    ThuTu         INT              NOT NULL CONSTRAINT DF_DUAN_KHTH_ThuTu DEFAULT 0,
    DongKeHoachId UNIQUEIDENTIFIER NULL,          -- dòng DUAN_KEHOACH_CHIPHI_CHITIET đã đồng bộ
    NguoiSua      NVARCHAR(256)    NULL,
    NgaySua       DATETIME         NOT NULL CONSTRAINT DF_DUAN_KHTH_Ngay DEFAULT GETDATE());
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_KHTH_DuAn')
    CREATE INDEX IX_DUAN_KHTH_DuAn ON dbo.DUAN_KEHOACH_THUCHIEN (DuAnId, ThuTu);
GO
IF OBJECT_ID('dbo.DUAN_KEHOACH_THUCHIEN_LS') IS NULL
CREATE TABLE dbo.DUAN_KEHOACH_THUCHIEN_LS (
    Id       BIGINT IDENTITY(1,1) CONSTRAINT PK_DUAN_KEHOACH_THUCHIEN_LS PRIMARY KEY,
    DuAnId   UNIQUEIDENTIFIER NOT NULL,
    TruocKhi NVARCHAR(MAX)    NULL,
    SoDong   INT              NULL,
    TongCu   FLOAT            NULL,
    TongMoi  FLOAT            NULL,
    HanhDong VARCHAR(20)      NOT NULL,
    Nguoi    NVARCHAR(256)    NULL,
    Ngay     DATETIME         NOT NULL CONSTRAINT DF_DUAN_KHTH_LS_Ngay DEFAULT GETDATE());
GO

/* ============================== TAB 2: GIÁ TRỊ HỢP ĐỒNG ============================== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_HopDongGiaTri
    @iLenh     VARCHAR(20),
    @iDuAnId   UNIQUEIDENTIFIER,
    @iDanhSach NVARCHAR(MAX) = NULL,
    @iNguoi    NVARCHAR(256) = NULL,
    @iXemHD    BIT = 0
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF ISNULL(@iXemHD, 0) = 0 THROW 51950, N'Chỉ CEO / người toàn quyền Quản lý dự án / Kế toán xem và sửa giá trị hợp đồng.', 1;
    IF @iDuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND ISNULL(IsDeleted, 0) = 0)
        THROW 51951, N'Không tìm thấy dự án — lưu Thông tin chung trước.', 1;
    DECLARE @lenh VARCHAR(20) = UPPER(ISNULL(@iLenh, 'DOC')), @u NVARCHAR(256) = LEFT(ISNULL(NULLIF(@iNguoi, N''), N'system'), 256);

    IF @lenh = 'LICHSU'
    BEGIN
        SELECT (SELECT TOP 30 Id, HanhDong, TongCu, TongMoi, Nguoi, CONVERT(varchar(16), Ngay, 120) Ngay
                FROM dbo.DUAN_HOPDONG_GIATRI_LS WHERE DuAnId = @iDuAnId ORDER BY Id DESC FOR JSON PATH) AS Json;
        RETURN;
    END

    DECLARE @json NVARCHAR(MAX) = @iDanhSach;
    IF @lenh = 'PHUCHOI'
    BEGIN
        DECLARE @lsId BIGINT = TRY_CAST(JSON_VALUE(@iDanhSach, '$.LsId') AS BIGINT);
        SELECT @json = TruocKhi FROM dbo.DUAN_HOPDONG_GIATRI_LS WHERE Id = @lsId AND DuAnId = @iDuAnId;
        IF @json IS NULL THROW 51952, N'Không tìm thấy lần lưu cần phục hồi.', 1;
        SET @lenh = 'LUU';
    END

    /* bản đọc hiện tại (dùng cho DOC và làm bản chụp trước khi LUU) */
    DECLARE @doc NVARCHAR(MAX) = (SELECT
        JSON_QUERY((SELECT CAST(da.GiaTriHD AS float) GiaTriHD, da.TenDuAn, da.MaDuAn FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) AS DuAn,
        JSON_QUERY((SELECT dk.SoDot, dk.TyLeTamUng, dk.DonGiaGomVAT, dk.PhuongThuc FROM dbo.DUAN_HOPDONG_DIEUKHOAN dk WHERE dk.DuAnId = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) AS DieuKhoan,
        (SELECT h.Id, h.ThuTu, h.NoiDung, h.DVT, h.SoLuong, h.DonGia, h.VAT FROM dbo.DUAN_HOPDONG_HANGMUC h
         WHERE h.DuAnId = @iDuAnId AND h.IsDeleted = 0 ORDER BY h.ThuTu FOR JSON PATH, INCLUDE_NULL_VALUES) AS HangMuc,
        (SELECT d.Id, ISNULL(d.SoDot, 0) SoDot, d.LoaiDot, d.TenDot, d.MocDieuKien, d.TyLePhanTram TyLe, d.SoTien, d.DaThanhToan,
                CASE WHEN d.DeNghiThanhToanId IS NOT NULL OR ISNULL(d.DaThanhToan, 0) = 1 THEN 1 ELSE 0 END DaThu,
                (SELECT k.HangMucId, k.KhoiLuong FROM dbo.DUAN_HOPDONG_DOT_KL k WHERE k.DotId = d.Id FOR JSON PATH) AS KL
         FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d
         WHERE d.DuAnId = @iDuAnId AND ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.LoaiDot, 2) IN (1, 2)
         ORDER BY CASE WHEN d.LoaiDot = 1 THEN 0 ELSE 1 END, d.SoDot FOR JSON PATH, INCLUDE_NULL_VALUES) AS Dot
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);

    IF @lenh = 'DOC' BEGIN SELECT @doc AS Json; RETURN; END
    IF @lenh <> 'LUU' THROW 51953, N'Lệnh không hợp lệ.', 1;
    IF ISJSON(@json) <> 1 THROW 51954, N'Dữ liệu lưu không hợp lệ.', 1;

    DECLARE @gomVat BIT = ISNULL(TRY_CAST(JSON_VALUE(@json, '$.DieuKhoan.DonGiaGomVAT') AS BIT), ISNULL(TRY_CAST(JSON_VALUE(@json, '$.DonGiaGomVAT') AS BIT), 1)),
            @soDot INT = TRY_CAST(ISNULL(JSON_VALUE(@json, '$.DieuKhoan.SoDot'), JSON_VALUE(@json, '$.SoDot')) AS INT),
            @tamUng FLOAT = TRY_CAST(ISNULL(JSON_VALUE(@json, '$.DieuKhoan.TyLeTamUng'), JSON_VALUE(@json, '$.TyLeTamUng')) AS FLOAT),
            @pt VARCHAR(20) = UPPER(ISNULL(ISNULL(JSON_VALUE(@json, '$.DieuKhoan.PhuongThuc'), JSON_VALUE(@json, '$.PhuongThuc')), 'TYLE'));
    IF @pt NOT IN ('TYLE', 'KHOILUONG') SET @pt = 'TYLE';
    IF @soDot IS NOT NULL AND (@soDot < 0 OR @soDot > 24) THROW 51955, N'Số đợt thanh toán từ 0 đến 24.', 1;
    IF @tamUng IS NOT NULL AND (@tamUng < 0 OR @tamUng > 100) THROW 51956, N'Tỷ lệ tạm ứng từ 0 đến 100%.', 1;

    CREATE TABLE #hm (Id UNIQUEIDENTIFIER PRIMARY KEY, ThuTu INT, NoiDung NVARCHAR(500), DVT NVARCHAR(50), SoLuong FLOAT, DonGia FLOAT, VAT FLOAT, Truoc FLOAT, Sau FLOAT);
    INSERT #hm (Id, ThuTu, NoiDung, DVT, SoLuong, DonGia, VAT)
    SELECT ISNULL(TRY_CAST(j.Id AS UNIQUEIDENTIFIER), NEWID()), ROW_NUMBER() OVER (ORDER BY TRY_CAST(j.[key] AS INT)),
           LEFT(LTRIM(RTRIM(j.NoiDung)), 500), LEFT(LTRIM(RTRIM(j.DVT)), 50), j.SoLuong, j.DonGia, j.VAT
    FROM (SELECT o.[key], x.* FROM OPENJSON(@json, '$.HangMuc') o
          CROSS APPLY OPENJSON(o.[value]) WITH (Id NVARCHAR(50), NoiDung NVARCHAR(500), DVT NVARCHAR(50), SoLuong FLOAT, DonGia FLOAT, VAT FLOAT) x) j
    WHERE ISNULL(LTRIM(RTRIM(j.NoiDung)), N'') <> N'';
    IF EXISTS (SELECT 1 FROM #hm WHERE ISNULL(SoLuong, 0) < 0 OR ISNULL(DonGia, 0) < 0 OR ISNULL(VAT, 0) < 0 OR ISNULL(VAT, 0) > 100)
        THROW 51957, N'Số lượng / đơn giá không âm, VAT từ 0 đến 100%.', 1;
    IF EXISTS (SELECT 1 FROM #hm WHERE ISNULL(DVT, N'') = N'' OR SoLuong IS NULL)
        THROW 51958, N'Mỗi hạng mục cần ĐVT và số lượng.', 1;
    -- hạng mục đang có ở dự án khác thì không nhận (chống sửa nhầm Id)
    IF EXISTS (SELECT 1 FROM #hm t JOIN dbo.DUAN_HOPDONG_HANGMUC h ON h.Id = t.Id WHERE h.DuAnId <> @iDuAnId)
        THROW 51959, N'Dữ liệu hạng mục không thuộc dự án này.', 1;
    UPDATE #hm SET Sau = CASE WHEN @gomVat = 1 THEN ISNULL(SoLuong, 0) * ISNULL(DonGia, 0) ELSE ISNULL(SoLuong, 0) * ISNULL(DonGia, 0) * (1 + ISNULL(VAT, 0) / 100.0) END;
    UPDATE #hm SET Truoc = CASE WHEN @gomVat = 1 THEN Sau / (1 + ISNULL(VAT, 0) / 100.0) ELSE ISNULL(SoLuong, 0) * ISNULL(DonGia, 0) END;
    DECLARE @tongSau FLOAT = (SELECT ROUND(SUM(Sau), 0) FROM #hm), @tongTruoc FLOAT = (SELECT SUM(Truoc) FROM #hm),
            @tongCu FLOAT = (SELECT GiaTriHD FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId);

    /* đợt: 0 = tạm ứng; 1..n theo nghiệm thu */
    CREATE TABLE #dot (SoDot INT PRIMARY KEY, LoaiDot TINYINT, TenDot NVARCHAR(500), MocDieuKien NVARCHAR(MAX), TyLe FLOAT, SoTien FLOAT, KL NVARCHAR(MAX), DotId UNIQUEIDENTIFIER);
    INSERT #dot (SoDot, LoaiDot, TenDot, MocDieuKien, TyLe, KL)
    SELECT x.SoDot, CASE WHEN x.SoDot = 0 THEN 1 ELSE 2 END,
           LEFT(ISNULL(NULLIF(LTRIM(RTRIM(x.TenDot)), N''), CASE WHEN x.SoDot = 0 THEN N'Tạm ứng hợp đồng' ELSE N'Đợt ' + CAST(x.SoDot AS nvarchar(5)) END), 500),
           x.MocDieuKien, x.TyLe, x.KL
    FROM OPENJSON(@json, '$.Dot') WITH (SoDot INT, TenDot NVARCHAR(500), MocDieuKien NVARCHAR(MAX), TyLe FLOAT, KL NVARCHAR(MAX) AS JSON) x
    WHERE x.SoDot IS NOT NULL AND x.SoDot BETWEEN 0 AND ISNULL(@soDot, 24);
    IF ISNULL(@tamUng, 0) > 0 AND NOT EXISTS (SELECT 1 FROM #dot WHERE SoDot = 0)
        INSERT #dot (SoDot, LoaiDot, TenDot, TyLe) VALUES (0, 1, N'Tạm ứng hợp đồng', @tamUng);
    UPDATE #dot SET TyLe = ISNULL(@tamUng, 0) WHERE SoDot = 0;
    DELETE #dot WHERE SoDot = 0 AND ISNULL(TyLe, 0) <= 0;
    IF EXISTS (SELECT 1 FROM #dot WHERE ISNULL(TyLe, 0) < 0 OR ISNULL(TyLe, 0) > 100) THROW 51960, N'Tỷ lệ mỗi đợt từ 0 đến 100%.', 1;
    IF EXISTS (SELECT 1 FROM #dot WHERE SoDot > 0) AND ABS((SELECT SUM(ISNULL(TyLe, 0)) FROM #dot WHERE SoDot > 0) - 100) > 0.01
        THROW 51961, N'Tổng tỷ lệ các đợt thanh toán (không gồm tạm ứng) phải bằng 100%.', 1;
    -- thực thu: tạm ứng = HĐ × %TU; đợt k = nghiệm thu − thu hồi tạm ứng (thu hồi dồn từ đợt đầu cho tới hết)
    DECLARE @tu FLOAT = ROUND(ISNULL(@tongSau, 0) * ISNULL(@tamUng, 0) / 100.0, 0), @con FLOAT, @k INT;
    SET @con = @tu;
    UPDATE #dot SET SoTien = @tu WHERE SoDot = 0;
    DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT SoDot FROM #dot WHERE SoDot > 0 ORDER BY SoDot;
    OPEN c; FETCH NEXT FROM c INTO @k;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        DECLARE @nt FLOAT = ROUND(ISNULL(@tongSau, 0) * (SELECT ISNULL(TyLe, 0) FROM #dot WHERE SoDot = @k) / 100.0, 0);
        DECLARE @th FLOAT = CASE WHEN @con > @nt THEN @nt ELSE @con END;
        UPDATE #dot SET SoTien = @nt - @th WHERE SoDot = @k; SET @con = @con - @th;
        FETCH NEXT FROM c INTO @k;
    END
    CLOSE c; DEALLOCATE c;

    BEGIN TRAN;
        INSERT dbo.DUAN_HOPDONG_GIATRI_LS (DuAnId, TruocKhi, TongCu, TongMoi, HanhDong, Nguoi)
        VALUES (@iDuAnId, @doc, @tongCu, @tongSau, CASE WHEN UPPER(@iLenh) = 'PHUCHOI' THEN 'PHUCHOI' ELSE 'LUU' END, @u);

        UPDATE h SET IsDeleted = 1, NguoiSua = @u, NgaySua = GETDATE()
        FROM dbo.DUAN_HOPDONG_HANGMUC h WHERE h.DuAnId = @iDuAnId AND h.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM #hm t WHERE t.Id = h.Id);
        UPDATE h SET ThuTu = t.ThuTu, NoiDung = t.NoiDung, DVT = t.DVT, SoLuong = t.SoLuong, DonGia = t.DonGia, VAT = t.VAT, IsDeleted = 0, NguoiSua = @u, NgaySua = GETDATE()
        FROM dbo.DUAN_HOPDONG_HANGMUC h JOIN #hm t ON t.Id = h.Id;
        INSERT dbo.DUAN_HOPDONG_HANGMUC (Id, DuAnId, ThuTu, NoiDung, DVT, SoLuong, DonGia, VAT, NguoiSua)
        SELECT t.Id, @iDuAnId, t.ThuTu, t.NoiDung, t.DVT, t.SoLuong, t.DonGia, t.VAT, @u FROM #hm t
        WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_HOPDONG_HANGMUC h WHERE h.Id = t.Id);

        MERGE dbo.DUAN_HOPDONG_DIEUKHOAN AS d
        USING (SELECT @iDuAnId DuAnId) s ON d.DuAnId = s.DuAnId
        WHEN MATCHED THEN UPDATE SET SoDot = @soDot, TyLeTamUng = @tamUng, DonGiaGomVAT = @gomVat, PhuongThuc = @pt, NguoiSua = @u, NgaySua = GETDATE()
        WHEN NOT MATCHED THEN INSERT (DuAnId, SoDot, TyLeTamUng, DonGiaGomVAT, PhuongThuc, NguoiSua) VALUES (@iDuAnId, @soDot, @tamUng, @gomVat, @pt, @u);

        IF EXISTS (SELECT 1 FROM #hm)
        BEGIN
            UPDATE dbo.DUAN_QUANLYDUAN SET GiaTriHD = @tongSau, NguoiSua = @u, NgaySua = GETDATE() WHERE Id = @iDuAnId;
            IF @tongTruoc > 0
            BEGIN
                DECLARE @vat FLOAT = ROUND((@tongSau - @tongTruoc) / @tongTruoc * 100.0, 2);
                IF EXISTS (SELECT 1 FROM dbo.DUAN_KHOAN WHERE DuAnId = @iDuAnId)
                BEGIN
                    IF EXISTS (SELECT 1 FROM dbo.DUAN_KHOAN WHERE DuAnId = @iDuAnId AND ISNULL(TyLeVAT, -1) <> @vat)
                    BEGIN
                        INSERT dbo.DUAN_KHOAN_LS (Id, LanId, DuAnId, Khoa, Cu, Moi, LyDo, Nguoi, Ngay)
                        SELECT NEWID(), NEWID(), @iDuAnId, N'TyLeVAT', CONVERT(nvarchar(50), TyLeVAT), CONVERT(nvarchar(50), @vat), N'Tự tính từ bảng giá hợp đồng', @u, GETDATE()
                        FROM dbo.DUAN_KHOAN WHERE DuAnId = @iDuAnId;
                        UPDATE dbo.DUAN_KHOAN SET TyLeVAT = @vat, NguoiSua = @u, NgaySua = GETDATE() WHERE DuAnId = @iDuAnId;
                    END
                END
                ELSE INSERT dbo.DUAN_KHOAN (DuAnId, TyLeVAT, GhiChu, NguoiSua, NgaySua) VALUES (@iDuAnId, @vat, N'VAT tự tính từ bảng giá hợp đồng', @u, GETDATE());
            END
        END

        -- đợt thanh toán (một nguồn DUAN_QUANLYDUAN_DOTTHANHTOAN)
        UPDATE t SET DotId = d.Id
        FROM #dot t CROSS APPLY (SELECT TOP 1 x.Id FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x
                                 WHERE x.DuAnId = @iDuAnId AND ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.SoDot, 0) = t.SoDot
                                   AND ISNULL(x.LoaiDot, CASE WHEN ISNULL(x.SoDot, 0) = 0 THEN 1 ELSE 2 END) = t.LoaiDot ORDER BY x.NgayTao) d;
        UPDATE x SET TenDot = t.TenDot, MocDieuKien = t.MocDieuKien, TyLePhanTram = t.TyLe, SoTien = t.SoTien, LoaiDot = t.LoaiDot, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256)
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #dot t ON t.DotId = x.Id
        WHERE ISNULL(x.DaThanhToan, 0) = 0;   -- đợt đã thu giữ nguyên số
        UPDATE #dot SET DotId = NEWID() WHERE DotId IS NULL;
        /* dự án chưa có hợp đồng → tạo «hợp đồng chính» (cùng cách sp_DUAN_KHCP_Thu) */
        IF EXISTS (SELECT 1 FROM #dot t WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.Id = t.DotId))
           AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = @iDuAnId AND ISNULL(h.IsDeleted, 0) = 0)
            INSERT dbo.DUAN_QUANLYDUAN_HOPDONG (Id, DuAnId, SoHopDong, TenHopDong, GiaTriHopDong, NgayKy, TrangThai, GhiChu, NgayTao, NguoiTao, IsActived, IsDeleted)
            SELECT NEWID(), da.Id, COALESCE(NULLIF(da.HopDongSo, N''), NULLIF(da.SoHopDong, N''), N'HĐ ' + ISNULL(da.MaDuAn, N'')), N'Hợp đồng chính — ' + ISNULL(da.TenDuAn, N''),
                   ISNULL(da.GiaTriHD, 0), da.KyNgay, 1, N'Tự tạo khi lập giá trị hợp đồng (Cập nhật dự án)', GETDATE(), LEFT(@u, 256), 1, 0
            FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @iDuAnId;
        DECLARE @hdId UNIQUEIDENTIFIER = (SELECT TOP 1 h.Id FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = @iDuAnId AND ISNULL(h.IsDeleted, 0) = 0 ORDER BY h.NgayTao);
        INSERT dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN (Id, HopDongId, DuAnId, SoDot, TenDot, MocDieuKien, TyLePhanTram, SoTien, DaThanhToan, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted, LoaiDot)
        SELECT t.DotId, @hdId, @iDuAnId, t.SoDot, t.TenDot, t.MocDieuKien, t.TyLe, t.SoTien, 0, GETDATE(), LEFT(@u, 256), GETDATE(), LEFT(@u, 256), 1, 0, t.LoaiDot
        FROM #dot t WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.Id = t.DotId);
        -- đợt thừa (chưa thu, chưa đề nghị thanh toán) → xoá mềm
        UPDATE x SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = LEFT(@u, 256)
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x
        WHERE x.DuAnId = @iDuAnId AND ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.LoaiDot, 2) IN (1, 2)
          AND ISNULL(x.DaThanhToan, 0) = 0 AND x.DeNghiThanhToanId IS NULL
          AND NOT EXISTS (SELECT 1 FROM #dot t WHERE t.DotId = x.Id);

        -- khối lượng theo đợt × hạng mục (theo tỷ lệ: SL × % đợt; theo khối lượng: số nhập)
        DELETE k FROM dbo.DUAN_HOPDONG_DOT_KL k WHERE k.DotId IN (SELECT DotId FROM #dot) OR k.HangMucId IN (SELECT Id FROM dbo.DUAN_HOPDONG_HANGMUC WHERE DuAnId = @iDuAnId);
        INSERT dbo.DUAN_HOPDONG_DOT_KL (DotId, HangMucId, KhoiLuong)
        SELECT t.DotId, h.Id,
               CASE WHEN @pt = 'KHOILUONG' THEN TRY_CAST((SELECT TOP 1 JSON_VALUE(v.[value], '$.KhoiLuong') FROM OPENJSON(t.KL) v
                                                       WHERE TRY_CAST(JSON_VALUE(v.[value], '$.HangMucId') AS UNIQUEIDENTIFIER) = h.Id
                                                          OR TRY_CAST(JSON_VALUE(v.[value], '$.ThuTu') AS INT) = h.ThuTu) AS FLOAT)
                    ELSE ROUND(ISNULL(h.SoLuong, 0) * ISNULL(t.TyLe, 0) / 100.0, 2) END
        FROM #dot t CROSS JOIN #hm h WHERE t.SoDot > 0;
    COMMIT;

    SELECT (SELECT
        JSON_QUERY((SELECT CAST(da.GiaTriHD AS float) GiaTriHD, da.TenDuAn, da.MaDuAn FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) AS DuAn,
        JSON_QUERY((SELECT dk.SoDot, dk.TyLeTamUng, dk.DonGiaGomVAT, dk.PhuongThuc FROM dbo.DUAN_HOPDONG_DIEUKHOAN dk WHERE dk.DuAnId = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) AS DieuKhoan,
        (SELECT h.Id, h.ThuTu, h.NoiDung, h.DVT, h.SoLuong, h.DonGia, h.VAT FROM dbo.DUAN_HOPDONG_HANGMUC h
         WHERE h.DuAnId = @iDuAnId AND h.IsDeleted = 0 ORDER BY h.ThuTu FOR JSON PATH, INCLUDE_NULL_VALUES) AS HangMuc,
        (SELECT d.Id, ISNULL(d.SoDot, 0) SoDot, d.LoaiDot, d.TenDot, d.MocDieuKien, d.TyLePhanTram TyLe, d.SoTien, d.DaThanhToan,
                CASE WHEN d.DeNghiThanhToanId IS NOT NULL OR ISNULL(d.DaThanhToan, 0) = 1 THEN 1 ELSE 0 END DaThu,
                (SELECT k.HangMucId, k.KhoiLuong FROM dbo.DUAN_HOPDONG_DOT_KL k WHERE k.DotId = d.Id FOR JSON PATH) AS KL
         FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d
         WHERE d.DuAnId = @iDuAnId AND ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.LoaiDot, 2) IN (1, 2)
         ORDER BY CASE WHEN d.LoaiDot = 1 THEN 0 ELSE 1 END, d.SoDot FOR JSON PATH, INCLUDE_NULL_VALUES) AS Dot
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

/* ============================== TAB 3: KẾ HOẠCH THỰC HIỆN ============================== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KeHoachThucHien
    @iLenh                VARCHAR(20),
    @iDuAnId              UNIQUEIDENTIFIER,
    @iDanhSach            NVARCHAR(MAX) = NULL,
    @iNguoi               NVARCHAR(256) = NULL,
    @iTaiKhoanId          UNIQUEIDENTIFIER = NULL,
    @iChiDuAnDuocPhanCong BIT = 0
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF @iDuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @iDuAnId AND ISNULL(da.IsDeleted, 0) = 0
           AND (ISNULL(@iChiDuAnDuocPhanCong, 0) = 0 OR da.NguoiChuTriId = @iTaiKhoanId
                OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = da.Id AND p.IsDeleted = 0 AND p.NhanSuId = @iTaiKhoanId)))
        THROW 51970, N'Không tìm thấy dự án hoặc bạn không được phân công dự án này.', 1;
    DECLARE @lenh VARCHAR(20) = UPPER(ISNULL(@iLenh, 'DOC')), @u NVARCHAR(256) = LEFT(ISNULL(NULLIF(@iNguoi, N''), N'system'), 256),
            @NhomMacDinh UNIQUEIDENTIFIER = '48D213E5-3F01-44A8-B96C-334E5AAECDD4';   -- «Nhân sự - Giai đoạn thi công» (như sp_DUAN_KHCP_TuThemCongViec)

    IF @lenh = 'LICHSU'
    BEGIN
        SELECT (SELECT TOP 30 Id, HanhDong, SoDong, TongCu, TongMoi, Nguoi, CONVERT(varchar(16), Ngay, 120) Ngay
                FROM dbo.DUAN_KEHOACH_THUCHIEN_LS WHERE DuAnId = @iDuAnId ORDER BY Id DESC FOR JSON PATH) AS Json;
        RETURN;
    END

    DECLARE @kh UNIQUEIDENTIFIER, @khTT INT, @khPB INT;
    SELECT TOP 1 @kh = Id, @khTT = TrangThai, @khPB = PhienBan FROM dbo.DUAN_KEHOACH_CHIPHI
    WHERE DuAnId = @iDuAnId AND IsDeleted = 0 ORDER BY PhienBan DESC, NgaySua DESC;

    DECLARE @json NVARCHAR(MAX) = @iDanhSach, @laPhucHoi BIT = 0;
    IF @lenh = 'PHUCHOI'
    BEGIN
        DECLARE @lsId BIGINT = TRY_CAST(JSON_VALUE(@iDanhSach, '$.LsId') AS BIGINT);
        SELECT @json = TruocKhi FROM dbo.DUAN_KEHOACH_THUCHIEN_LS WHERE Id = @lsId AND DuAnId = @iDuAnId;
        IF @json IS NULL THROW 51971, N'Không tìm thấy lần lưu cần phục hồi.', 1;
        SET @json = N'{"Dong":' + @json + N'}'; SET @lenh = 'LUU'; SET @laPhucHoi = 1;
    END

    IF @lenh = 'LUU'
    BEGIN
        IF ISJSON(@json) <> 1 THROW 51972, N'Dữ liệu lưu không hợp lệ.', 1;
        IF @khTT IN (1, 2)
        BEGIN
            DECLARE @tb NVARCHAR(400) = N'Kế hoạch chi phí phiên bản ' + CAST(@khPB AS nvarchar(10)) + CASE WHEN @khTT = 1 THEN N' đang chờ duyệt' ELSE N' đã duyệt' END
                + N' — bấm «Đề nghị điều chỉnh» để tạo phiên bản mới rồi sửa.';
            THROW 51973, @tb, 1;
        END
        CREATE TABLE #r (Id UNIQUEIDENTIFIER PRIMARY KEY, ChaId UNIQUEIDENTIFIER, HangMucHdId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, TenGoi NVARCHAR(500),
                         DVT NVARCHAR(50), KhoiLuong FLOAT, NangSuat FLOAT, NhanSu INT, MayMoc INT, TuNgay DATE, DenNgay DATE, ChiPhi FLOAT, GhiChu NVARCHAR(500),
                         ThuTu INT, DongKeHoachId UNIQUEIDENTIFIER, La BIT, TenCha NVARCHAR(500));
        INSERT #r (Id, ChaId, HangMucHdId, CongViecId, TenGoi, DVT, KhoiLuong, NangSuat, NhanSu, MayMoc, TuNgay, DenNgay, ChiPhi, GhiChu, ThuTu, DongKeHoachId)
        SELECT ISNULL(TRY_CAST(x.Id AS UNIQUEIDENTIFIER), NEWID()), TRY_CAST(x.ChaId AS UNIQUEIDENTIFIER), TRY_CAST(x.HangMucHdId AS UNIQUEIDENTIFIER),
               TRY_CAST(x.CongViecId AS UNIQUEIDENTIFIER), LEFT(LTRIM(RTRIM(x.TenGoi)), 500), LEFT(LTRIM(RTRIM(x.DVT)), 50),
               x.KhoiLuong, x.NangSuat, x.NhanSu, x.MayMoc, TRY_CAST(x.TuNgay AS DATE), TRY_CAST(x.DenNgay AS DATE), x.ChiPhi, LEFT(x.GhiChu, 500),
               ROW_NUMBER() OVER (ORDER BY TRY_CAST(o.[key] AS INT)), TRY_CAST(x.DongKeHoachId AS UNIQUEIDENTIFIER)
        FROM OPENJSON(@json, '$.Dong') o
        CROSS APPLY OPENJSON(o.[value]) WITH (Id NVARCHAR(50), ChaId NVARCHAR(50), HangMucHdId NVARCHAR(50), CongViecId NVARCHAR(50), TenGoi NVARCHAR(500), DVT NVARCHAR(50),
                    KhoiLuong FLOAT, NangSuat FLOAT, NhanSu INT, MayMoc INT, TuNgay NVARCHAR(30), DenNgay NVARCHAR(30), ChiPhi FLOAT, GhiChu NVARCHAR(500), DongKeHoachId NVARCHAR(50)) x
        WHERE ISNULL(LTRIM(RTRIM(x.TenGoi)), N'') <> N'';
        -- cha phải là dòng hạng mục có trong bản lưu
        UPDATE r SET ChaId = NULL FROM #r r WHERE r.ChaId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM #r c WHERE c.Id = r.ChaId AND c.ChaId IS NULL);
        IF EXISTS (SELECT 1 FROM #r WHERE ISNULL(KhoiLuong, 0) < 0 OR ISNULL(NangSuat, 0) < 0 OR ISNULL(NhanSu, 0) < 0 OR ISNULL(MayMoc, 0) < 0 OR ISNULL(ChiPhi, 0) < 0)
            THROW 51974, N'Khối lượng, năng suất, nhân sự, máy móc, chi phí không được âm.', 1;
        IF EXISTS (SELECT 1 FROM #r WHERE TuNgay IS NOT NULL AND DenNgay IS NOT NULL AND DenNgay < TuNgay)
            THROW 51975, N'Có dòng «Đến ngày» trước «Từ ngày».', 1;
        IF EXISTS (SELECT 1 FROM #r r JOIN dbo.DUAN_KEHOACH_THUCHIEN t ON t.Id = r.Id WHERE t.DuAnId <> @iDuAnId)
            THROW 51976, N'Dữ liệu kế hoạch không thuộc dự án này.', 1;
        UPDATE r SET CongViecId = NULL FROM #r r WHERE r.CongViecId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC d WHERE d.Id = r.CongViecId);
        -- dòng lá = công việc, hoặc hạng mục không có công việc con → mỗi dòng lá một dòng kế hoạch chi phí
        UPDATE r SET La = CASE WHEN r.ChaId IS NOT NULL OR NOT EXISTS (SELECT 1 FROM #r c WHERE c.ChaId = r.Id) THEN 1 ELSE 0 END,
                     TenCha = (SELECT c.TenGoi FROM #r c WHERE c.Id = r.ChaId)
        FROM #r r;

        DECLARE @truoc NVARCHAR(MAX) = (SELECT Id, ChaId, HangMucHdId, CongViecId, TenGoi, DVT, KhoiLuong, NangSuat, NhanSu, MayMoc,
                                               CONVERT(varchar(10), TuNgay, 23) TuNgay, CONVERT(varchar(10), DenNgay, 23) DenNgay, ChiPhi, GhiChu, DongKeHoachId
                                        FROM dbo.DUAN_KEHOACH_THUCHIEN WHERE DuAnId = @iDuAnId ORDER BY ThuTu FOR JSON PATH, INCLUDE_NULL_VALUES);
        DECLARE @tongCu FLOAT = (SELECT SUM(ISNULL(ChiPhi, 0)) FROM dbo.DUAN_KEHOACH_THUCHIEN t WHERE t.DuAnId = @iDuAnId
                                 AND (t.ChaId IS NOT NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_THUCHIEN c WHERE c.ChaId = t.Id))),
                @tongMoi FLOAT = (SELECT SUM(ISNULL(ChiPhi, 0)) FROM #r WHERE La = 1);

        BEGIN TRAN;
            INSERT dbo.DUAN_KEHOACH_THUCHIEN_LS (DuAnId, TruocKhi, SoDong, TongCu, TongMoi, HanhDong, Nguoi)
            VALUES (@iDuAnId, ISNULL(@truoc, N'[]'), (SELECT COUNT(*) FROM #r), @tongCu, @tongMoi, CASE WHEN @laPhucHoi = 1 THEN 'PHUCHOI' ELSE 'LUU' END, @u);

            -- kế hoạch chi phí: chưa có thì lập phiên bản 1 (nháp)
            IF @kh IS NULL
            BEGIN
                SET @kh = NEWID();
                INSERT dbo.DUAN_KEHOACH_CHIPHI (Id, DuAnId, NgayKeHoach, TongChiPhiKeHoach, SoNhomViec, TrangThai, PhienBan, NgayTao, NguoiTao, NgaySua, NguoiSua,
                                                IsActived, IsDeleted, ChiPhiTrienKhai, PhanTramThuong, ChiPhiThuong, DonViId)
                SELECT @kh, @iDuAnId, CAST(GETDATE() AS date), 0, 0, 0, 1, GETDATE(), LEFT(@u, 256), GETDATE(), LEFT(@u, 256), 1, 0, 0, 0, 0, da.DonViId
                FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @iDuAnId;
            END
            ELSE SELECT @kh = Id FROM dbo.DUAN_KEHOACH_CHIPHI WITH (UPDLOCK, HOLDLOCK) WHERE Id = @kh;

            -- ghép dòng kế hoạch chi phí: (1) dòng đã đồng bộ còn trong kế hoạch này; (2) dòng [KHTT] cùng nội dung (sau «Đề nghị điều chỉnh» chép sang bản mới)
            UPDATE r SET DongKeHoachId = NULL FROM #r r
            WHERE r.DongKeHoachId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d WHERE d.Id = r.DongKeHoachId AND d.KeHoachId = @kh AND d.IsDeleted = 0);
            UPDATE r SET DongKeHoachId = NULL FROM #r r WHERE r.La = 0;
            ;WITH trung AS (SELECT DongKeHoachId, ROW_NUMBER() OVER (PARTITION BY DongKeHoachId ORDER BY ThuTu) rn FROM #r WHERE DongKeHoachId IS NOT NULL)
            UPDATE trung SET DongKeHoachId = NULL WHERE rn > 1;
            UPDATE r SET DongKeHoachId = m.Id
            FROM #r r CROSS APPLY (SELECT TOP 1 d.Id FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d
                                   WHERE d.KeHoachId = @kh AND d.IsDeleted = 0 AND d.GhiChu LIKE N'[[]KHTT]%' AND LTRIM(RTRIM(d.NoiDungChi)) = r.TenGoi
                                     AND NOT EXISTS (SELECT 1 FROM #r x WHERE x.DongKeHoachId = d.Id) ORDER BY d.NgayTao) m
            WHERE r.La = 1 AND r.DongKeHoachId IS NULL;

            DECLARE @nhom UNIQUEIDENTIFIER = (SELECT TOP 1 d.NhomViecId FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d WHERE d.KeHoachId = @kh AND d.IsDeleted = 0
                                              GROUP BY d.NhomViecId ORDER BY COUNT(*) DESC);
            SET @nhom = ISNULL(@nhom, @NhomMacDinh);

            -- dòng [KHTT] không còn trong kế hoạch thực hiện → xoá mềm (dòng khác của kế hoạch giữ nguyên)
            UPDATE d SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = LEFT(@u, 256)
            FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d
            WHERE d.KeHoachId = @kh AND d.IsDeleted = 0 AND d.GhiChu LIKE N'[[]KHTT]%' AND NOT EXISTS (SELECT 1 FROM #r r WHERE r.DongKeHoachId = d.Id);

            UPDATE d SET NoiDungChi = r.TenGoi, DVT = r.DVT, SoLuong = r.KhoiLuong, KhoiLuong = r.KhoiLuong, SoNhanSu = r.NhanSu,
                         ThoiGian = CASE WHEN r.TuNgay IS NOT NULL AND r.DenNgay IS NOT NULL THEN DATEDIFF(day, r.TuNgay, r.DenNgay) + 1 END,
                         DonGia = CASE WHEN ISNULL(r.KhoiLuong, 0) > 0 THEN ROUND(ISNULL(r.ChiPhi, 0) / r.KhoiLuong, 2) ELSE ISNULL(r.ChiPhi, 0) END,
                         ThanhTien = ISNULL(r.ChiPhi, 0),
                         GhiChu = LEFT(N'[KHTT] ' + ISNULL(r.TenCha + N' · ', N'') + ISNULL(r.GhiChu, N'') +
                                       CASE WHEN d.GhiChu IS NOT NULL AND d.GhiChu NOT LIKE N'[[]KHTT]%' THEN N' | ' + d.GhiChu ELSE N'' END, 4000),
                         NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256)
            FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d JOIN #r r ON r.DongKeHoachId = d.Id;

            UPDATE #r SET DongKeHoachId = NEWID() WHERE La = 1 AND DongKeHoachId IS NULL;
            INSERT dbo.DUAN_KEHOACH_CHIPHI_CHITIET (Id, KeHoachId, NhomViecId, NoiDungChi, CachTinhId, SoNhanSu, KhoiLuong, DonGia, ThanhTien, GhiChu,
                                                    NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted, DVT, SoLuong, ThoiGian, IsDauRa, HeSoQuyDoi)
            SELECT r.DongKeHoachId, @kh, @nhom, r.TenGoi, 0, r.NhanSu, r.KhoiLuong,
                   CASE WHEN ISNULL(r.KhoiLuong, 0) > 0 THEN ROUND(ISNULL(r.ChiPhi, 0) / r.KhoiLuong, 2) ELSE ISNULL(r.ChiPhi, 0) END, ISNULL(r.ChiPhi, 0),
                   LEFT(N'[KHTT] ' + ISNULL(r.TenCha + N' · ', N'') + ISNULL(r.GhiChu, N''), 4000),
                   GETDATE(), LEFT(@u, 256), GETDATE(), LEFT(@u, 256), 1, 0, r.DVT, r.KhoiLuong,
                   CASE WHEN r.TuNgay IS NOT NULL AND r.DenNgay IS NOT NULL THEN DATEDIFF(day, r.TuNgay, r.DenNgay) + 1 END, 0, 1
            FROM #r r WHERE r.La = 1 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d WHERE d.Id = r.DongKeHoachId);

            -- liên kết công việc (một nguồn cho giao việc / chấm công)
            DECLARE @lan UNIQUEIDENTIFIER = NEWID();
            INSERT dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC_LS (Id, LanId, DongKeHoachId, KeHoachId, CongViecCu, CongViecMoi, HeSoCu, HeSoMoi, NguoiSua)
            SELECT NEWID(), @lan, r.DongKeHoachId, @kh, l.CongViecId, r.CongViecId, l.HeSo, CASE WHEN r.CongViecId IS NULL THEN NULL ELSE ISNULL(l.HeSo, 1) END, LEFT(@u, 256)
            FROM #r r LEFT JOIN dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC l ON l.DongKeHoachId = r.DongKeHoachId
            WHERE r.La = 1 AND ISNULL(l.CongViecId, '00000000-0000-0000-0000-000000000000') <> ISNULL(r.CongViecId, '00000000-0000-0000-0000-000000000000');
            DELETE l FROM dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC l JOIN #r r ON r.DongKeHoachId = l.DongKeHoachId
            WHERE r.La = 1 AND ISNULL(r.CongViecId, '00000000-0000-0000-0000-000000000000') <> l.CongViecId;
            INSERT dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC (DongKeHoachId, KeHoachId, CongViecId, HeSo, NguoiSua, NgaySua)
            SELECT r.DongKeHoachId, @kh, r.CongViecId, 1, LEFT(@u, 256), GETDATE() FROM #r r
            WHERE r.La = 1 AND r.CongViecId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC l WHERE l.DongKeHoachId = r.DongKeHoachId);

            -- tổng kế hoạch (cùng cách KeHoachChiPhiService.Update)
            UPDATE k SET ChiPhiTrienKhai = s.Tong, ChiPhiThuong = ROUND(s.Tong * ISNULL(k.PhanTramThuong, 0) / 100.0, 2),
                         TongChiPhiKeHoach = s.Tong + ROUND(s.Tong * ISNULL(k.PhanTramThuong, 0) / 100.0, 2), SoNhomViec = s.Nhom,
                         NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256)
            FROM dbo.DUAN_KEHOACH_CHIPHI k
            CROSS APPLY (SELECT ISNULL(SUM(d.ThanhTien), 0) Tong, COUNT(DISTINCT d.NhomViecId) Nhom FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d WHERE d.KeHoachId = k.Id AND d.IsDeleted = 0) s
            WHERE k.Id = @kh;

            DELETE dbo.DUAN_KEHOACH_THUCHIEN WHERE DuAnId = @iDuAnId;
            INSERT dbo.DUAN_KEHOACH_THUCHIEN (Id, DuAnId, ChaId, HangMucHdId, CongViecId, TenGoi, DVT, KhoiLuong, NangSuat, NhanSu, MayMoc, TuNgay, DenNgay, ChiPhi, GhiChu, ThuTu, DongKeHoachId, NguoiSua)
            SELECT Id, @iDuAnId, ChaId, HangMucHdId, CongViecId, TenGoi, DVT, KhoiLuong, NangSuat, NhanSu, MayMoc, TuNgay, DenNgay, ChiPhi, GhiChu, ThuTu, DongKeHoachId, @u FROM #r;
        COMMIT;
        SET @lenh = 'DOC';
        SELECT TOP 1 @kh = Id, @khTT = TrangThai, @khPB = PhienBan FROM dbo.DUAN_KEHOACH_CHIPHI WHERE DuAnId = @iDuAnId AND IsDeleted = 0 ORDER BY PhienBan DESC, NgaySua DESC;
    END

    IF @lenh <> 'DOC' THROW 51977, N'Lệnh không hợp lệ.', 1;

    /* khối lượng đã thực hiện theo công việc (chấm công sản lượng dự án) → tiến độ */
    SELECT v.CongViecId, SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) DaLam
    INTO #dl
    FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
    WHERE c.DuAnId = @iDuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND v.CongViecId IS NOT NULL
    GROUP BY v.CongViecId;

    SELECT (SELECT
        JSON_QUERY((SELECT da.MaDuAn, da.TenDuAn, CONVERT(varchar(10), CAST(COALESCE(da.ThoiGianBatDau, da.NgayBatDau) AS date), 23) BatDau,
                CONVERT(varchar(10), CAST(COALESCE(da.ThoiGianKetThuc, da.NgayBanGiao) AS date), 23) KetThuc
         FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) AS DuAn,
        JSON_QUERY((SELECT k.Id, k.PhienBan, k.TrangThai, k.LyDoKhongDuyet, CONVERT(varchar(10), k.NgayDuyet, 23) NgayDuyet, k.NguoiDuyet,
                CAST(k.TongChiPhiKeHoach AS float) TongKeHoach,
                (SELECT CAST(ISNULL(SUM(d.ThanhTien), 0) AS float) FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d WHERE d.KeHoachId = k.Id AND d.IsDeleted = 0
                   AND ISNULL(d.GhiChu, N'') NOT LIKE N'[[]KHTT]%') DongKhac,
                (SELECT COUNT(*) FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d WHERE d.KeHoachId = k.Id AND d.IsDeleted = 0
                   AND ISNULL(d.GhiChu, N'') NOT LIKE N'[[]KHTT]%') SoDongKhac
         FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.Id = @kh FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) AS KeHoach,
        (SELECT h.Id, h.NoiDung, h.DVT, h.SoLuong FROM dbo.DUAN_HOPDONG_HANGMUC h WHERE h.DuAnId = @iDuAnId AND h.IsDeleted = 0 ORDER BY h.ThuTu FOR JSON PATH) AS HangMucHd,
        (SELECT t.Id, t.ChaId, t.HangMucHdId, t.CongViecId, dm.Ma MaCongViec, t.TenGoi, t.DVT, t.KhoiLuong, t.NangSuat, t.NhanSu, t.MayMoc,
                CONVERT(varchar(10), t.TuNgay, 23) TuNgay, CONVERT(varchar(10), t.DenNgay, 23) DenNgay, t.ChiPhi, t.GhiChu, t.DongKeHoachId, dl.DaLam
         FROM dbo.DUAN_KEHOACH_THUCHIEN t LEFT JOIN dbo.DM_CONGVIEC dm ON dm.Id = t.CongViecId LEFT JOIN #dl dl ON dl.CongViecId = t.CongViecId
         WHERE t.DuAnId = @iDuAnId ORDER BY t.ThuTu FOR JSON PATH, INCLUDE_NULL_VALUES) AS Dong,
        /* chưa lập kế hoạch thực hiện → gợi ý từ dòng kế hoạch chi phí sẵn có (giữ Id dòng để lưu là cập nhật tại chỗ, không nhân đôi) */
        (SELECT d.Id DongKeHoachId, l.CongViecId, LTRIM(RTRIM(d.NoiDungChi)) TenGoi, d.DVT, COALESCE(d.SoLuong, d.KhoiLuong) KhoiLuong, d.SoNhanSu NhanSu,
                CAST(d.ThanhTien AS float) ChiPhi, dl.DaLam
         FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d LEFT JOIN dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC l ON l.DongKeHoachId = d.Id LEFT JOIN #dl dl ON dl.CongViecId = l.CongViecId
         WHERE d.KeHoachId = @kh AND d.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_THUCHIEN t WHERE t.DuAnId = @iDuAnId)
         ORDER BY d.NgayTao FOR JSON PATH, INCLUDE_NULL_VALUES) AS GoiY,
        (SELECT CAST(COUNT(*) AS int) FROM dbo.DUAN_KEHOACH_THUCHIEN_LS WHERE DuAnId = @iDuAnId) AS SoLanLuu,
        CONVERT(varchar(10), GETDATE(), 23) AS HomNay
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

/* ============================== VĂN BẢN «KẾ HOẠCH TRIỂN KHAI» (Word mẫu mới) ============================== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHTK_VanBan
    @iDuAnId              UNIQUEIDENTIFIER,
    @iTaiKhoanId          UNIQUEIDENTIFIER = NULL,
    @iChiDuAnDuocPhanCong BIT = 0,
    @iMucXem              INT = 1
AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(@iMucXem, 0) < 1 THROW 51980, N'Cần quyền xem chi phí dự án.', 1;
    IF @iDuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @iDuAnId AND ISNULL(da.IsDeleted, 0) = 0
           AND (ISNULL(@iChiDuAnDuocPhanCong, 0) = 0 OR da.NguoiChuTriId = @iTaiKhoanId
                OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = da.Id AND p.IsDeleted = 0 AND p.NhanSuId = @iTaiKhoanId)))
        THROW 51981, N'Không tìm thấy dự án hoặc bạn không được phân công dự án này.', 1;

    SELECT (SELECT
        JSON_QUERY((SELECT da.MaDuAn, da.TenDuAn,
                COALESCE(NULLIF(cdt.TenDayDu, N''), cdt.TenToChuc, da.ChuDauTu) ChuDauTu,
                NULLIF(da.DonViKyHD, N'') NhaThau,
                COALESCE(NULLIF(hd.SoHopDong, N''), NULLIF(da.SoHopDong, N''), NULLIF(da.HopDongSo, N'')) SoHopDong,
                CONVERT(varchar(10), CAST(COALESCE(hd.NgayKy, da.KyNgay) AS date), 23) NgayKy,
                COALESCE(NULLIF(gt.TenGoiThau, N''), da.TenDuAn) TenGoiThau,
                CONVERT(varchar(10), CAST(COALESCE(da.ThoiGianBatDau, da.NgayBatDau) AS date), 23) BatDau,
                CONVERT(varchar(10), CAST(COALESCE(da.ThoiGianKetThuc, da.NgayBanGiao) AS date), 23) KetThuc,
                da.MucDichYeuCau, da.KienNghi, tt.Ten TinhThanh,
                dv.TenGoi DonVi, dv.NguoiDaiDien, dv.ChucVuDaiDien, dv.DiaDanh,
                LTRIM(CONCAT(ct.HoLot, N' ', ct.Ten)) ChuTri,
                CONVERT(varchar(10), GETDATE(), 23) NgayXuat
         FROM dbo.DUAN_QUANLYDUAN da
         LEFT JOIN dbo.DM_CHUDAUTU cdt ON cdt.Id = da.ChuDauTuId
         LEFT JOIN dbo.SYS_TINHTHANH tt ON tt.Id = da.TinhThanhId
         LEFT JOIN dbo.DM_DONVI dv ON dv.Id = da.DonViId
         LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = da.NguoiChuTriId
         OUTER APPLY (SELECT TOP 1 h.SoHopDong, h.NgayKy, h.GoiThauId FROM dbo.DUAN_QUANLYDUAN_HOPDONG h
                      WHERE h.DuAnId = da.Id AND ISNULL(h.IsDeleted, 0) = 0 ORDER BY h.NgayKy DESC, h.NgayTao DESC) hd
         OUTER APPLY (SELECT TOP 1 g.TenGoiThau FROM dbo.DUAN_QUANLYDUAN_GOITHAU g
                      WHERE g.DuAnId = da.Id AND ISNULL(g.IsDeleted, 0) = 0 ORDER BY CASE WHEN g.Id = hd.GoiThauId THEN 0 ELSE 1 END, g.NgayTao DESC) gt
         WHERE da.Id = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) AS DuAn,
        (SELECT t.Id, t.ChaId, t.HangMucHdId, t.TenGoi, t.DVT, t.KhoiLuong, t.NangSuat, t.NhanSu, t.MayMoc,
                CONVERT(varchar(10), t.TuNgay, 23) TuNgay, CONVERT(varchar(10), t.DenNgay, 23) DenNgay
         FROM dbo.DUAN_KEHOACH_THUCHIEN t WHERE t.DuAnId = @iDuAnId ORDER BY t.ThuTu FOR JSON PATH, INCLUDE_NULL_VALUES) AS KeHoach,
        (SELECT h.Id, h.NoiDung, h.DVT, h.SoLuong FROM dbo.DUAN_HOPDONG_HANGMUC h WHERE h.DuAnId = @iDuAnId AND h.IsDeleted = 0 ORDER BY h.ThuTu FOR JSON PATH) AS HangMucHd,
        (SELECT ISNULL(d.SoDot, 0) SoDot, d.LoaiDot, d.TenDot, d.MocDieuKien, d.TyLePhanTram TyLe, CONVERT(varchar(10), d.NgayDuKien, 23) NgayDuKien,
                (SELECT k.HangMucId, h.NoiDung, h.DVT, k.KhoiLuong FROM dbo.DUAN_HOPDONG_DOT_KL k JOIN dbo.DUAN_HOPDONG_HANGMUC h ON h.Id = k.HangMucId AND h.IsDeleted = 0
                 WHERE k.DotId = d.Id ORDER BY h.ThuTu FOR JSON PATH) AS KL
         FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d
         WHERE d.DuAnId = @iDuAnId AND ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.LoaiDot, 2) = 2
         ORDER BY d.SoDot FOR JSON PATH, INCLUDE_NULL_VALUES) AS Dot
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

/* ============================== PHỤC HỒI (chạy tay khi cần gỡ) ==============================
-- Dữ liệu đã đồng bộ vào kế hoạch chi phí: dòng DUAN_KEHOACH_CHIPHI_CHITIET có GhiChu bắt đầu «[KHTT]» (xoá mềm nếu muốn gỡ) +
--   liên kết DUAN_KEHOACH_CHIPHI_CONGVIEC_LS theo LanId; đợt thanh toán do tab 2 tạo: NguoiTao = người lưu, LoaiDot 1/2;
--   GiaTriHD cũ của dự án trong DUAN_HOPDONG_GIATRI_LS.TongCu; VAT khoán trong DUAN_KHOAN_LS (Khoa = TyLeVAT).
DROP PROCEDURE IF EXISTS dbo.sp_DUAN_KHTK_VanBan, dbo.sp_DUAN_KeHoachThucHien, dbo.sp_DUAN_HopDongGiaTri;
DROP TABLE IF EXISTS dbo.DUAN_KEHOACH_THUCHIEN_LS, dbo.DUAN_KEHOACH_THUCHIEN, dbo.DUAN_HOPDONG_GIATRI_LS, dbo.DUAN_HOPDONG_DOT_KL,
                     dbo.DUAN_HOPDONG_DIEUKHOAN, dbo.DUAN_HOPDONG_HANGMUC;
*/
