/* =====================================================================================================
   TỔNG QUAN TÀI CHÍNH — Thu · Chi · Lợi nhuận · Chia lợi nhuận theo Quy chế («Mô tả smartbee» 4.1, hình BGĐ)
   11/12/2026 khuya — chủ dự án chọn: tab đầu mới ở Tài chính › Tổng quan · cơ cấu thu theo LOẠI DỰ ÁN ·
   kế hoạch / tỷ suất LN kỳ vọng / tỷ lệ chia LN sửa tại màn (CEO + Kế toán) · làm đủ luồng Lập phương án → Trình → Duyệt → Chốt quyết toán.
   ĐÃ CHẠY: DEV ✓ 11/12/2026 khuya (thử đủ luồng, đã dọn) · PROD ✓ 11/12/2026 khuya (chủ dự án «Chạy PROD»; md5 sp_TC_TongQuan DEV = PROD 8A63DD14)

   SỐ THU / CHI lấy từ nguồn dùng chung của tab «Điều hành» (sp_DUAN_DieuHanhTaiChinh — doanh thu ghi nhận = nghiệm thu, chưa có thì thực thu;
   chi = fn_DUAN_ChiPhiThucTe + nhân công + định kỳ) — màn mới KHÔNG tính lại số, chỉ gom theo loại dự án + áp cấu hình.
   Thủ tục này chỉ giữ: cấu hình theo năm, loại dự án + tỷ lệ khoán (DUAN_KHOAN_TYLE, khoán ngầm DA-3), dự án → loại, phương án phân phối.

   Bảng: TC_TONGQUAN_CAUHINH (+_LS) · TC_PHANPHOI (+_LS). Không ALTER bảng EF.
   sp_TC_TongQuan @iLenh:
     DOC        — ai xem được lợi nhuận (@iMucXem ≥ 2): cấu hình năm, loại, dự án → loại, phương án kỳ, quyền
     LUU_CH     — @iSua = 1 (BE: CEO / Kế toán): lưu cấu hình năm {KeHoach{Thu,Chi,LN,TyLeLN}, BuLo, LnKyVong{Ma:%}, Quy[{Ma,Ten,TyLe}]}, tổng quỹ = 100
     LAP        — @iSua = 1: lưu phương án kỳ (NHAP) kèm số liệu chụp {SoLieu}; phương án đang Trình / Đã duyệt / Đã chốt thì không sửa
     TRINH      — @iSua = 1: NHAP → TRINH, nhắc chuông CEO
     DUYET      — CEO: TRINH → DUYET · TRALAI — CEO: TRINH → NHAP (lý do bắt buộc), nhắc người lập
     CHOT       — CEO: DUYET → CHOT (khoá số) · MOKHOA — CEO: CHOT → NHAP (lý do bắt buộc)
     LS         — lịch sử cấu hình + phương án năm
     PHUCHOI_CH — @iSua = 1: phục hồi cấu hình từ một lần lưu (@iJson {LsId})
   Idempotent. Phục hồi: khối cuối tệp.
   ===================================================================================================== */
IF OBJECT_ID('dbo.TC_TONGQUAN_CAUHINH') IS NULL
CREATE TABLE dbo.TC_TONGQUAN_CAUHINH (
    Nam      INT NOT NULL CONSTRAINT PK_TC_TONGQUAN_CAUHINH PRIMARY KEY,
    Json     NVARCHAR(MAX) NOT NULL,
    NguoiSua NVARCHAR(256) NULL,
    NgaySua  DATETIME NOT NULL CONSTRAINT DF_TC_TONGQUAN_CAUHINH_NgaySua DEFAULT (GETDATE())
);
GO
IF OBJECT_ID('dbo.TC_TONGQUAN_CAUHINH_LS') IS NULL
CREATE TABLE dbo.TC_TONGQUAN_CAUHINH_LS (
    Id      UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_TC_TONGQUAN_CAUHINH_LS PRIMARY KEY DEFAULT (NEWID()),
    Nam     INT NOT NULL,
    JsonCu  NVARCHAR(MAX) NULL,
    JsonMoi NVARCHAR(MAX) NULL,
    LyDo    NVARCHAR(500) NULL,
    Nguoi   NVARCHAR(256) NULL,
    Ngay    DATETIME NOT NULL DEFAULT (GETDATE())
);
GO
IF OBJECT_ID('dbo.TC_PHANPHOI') IS NULL
CREATE TABLE dbo.TC_PHANPHOI (
    Id         UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_TC_PHANPHOI PRIMARY KEY DEFAULT (NEWID()),
    Nam        INT NOT NULL,
    Ky         VARCHAR(5) NOT NULL,          -- THANG · QUY · NAM
    So         INT NOT NULL,                 -- số tháng / quý; NAM = 0
    TrangThai  VARCHAR(10) NOT NULL,         -- NHAP · TRINH · DUYET · CHOT
    SoLieu     NVARCHAR(MAX) NULL,           -- số chụp lúc lập (thu, chi, LN, bù lỗ, phân phối, quỹ)
    GhiChu     NVARCHAR(1000) NULL,
    NguoiLap   NVARCHAR(256) NULL, NgayLap   DATETIME NULL,
    NguoiTrinh NVARCHAR(256) NULL, NgayTrinh DATETIME NULL,
    NguoiDuyet NVARCHAR(256) NULL, NgayDuyet DATETIME NULL,
    NguoiChot  NVARCHAR(256) NULL, NgayChot  DATETIME NULL,
    CONSTRAINT UX_TC_PHANPHOI_Ky UNIQUE (Nam, Ky, So)
);
GO
IF OBJECT_ID('dbo.TC_PHANPHOI_LS') IS NULL
CREATE TABLE dbo.TC_PHANPHOI_LS (
    Id           UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_TC_PHANPHOI_LS PRIMARY KEY DEFAULT (NEWID()),
    PhanPhoiId   UNIQUEIDENTIFIER NOT NULL,
    HanhDong     VARCHAR(10) NOT NULL,
    TrangThaiCu  VARCHAR(10) NULL,
    TrangThaiMoi VARCHAR(10) NULL,
    SoLieu       NVARCHAR(MAX) NULL,
    LyDo         NVARCHAR(500) NULL,
    Nguoi        NVARCHAR(256) NULL,
    Ngay         DATETIME NOT NULL DEFAULT (GETDATE())
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TC_PHANPHOI_LS_PP')
    CREATE INDEX IX_TC_PHANPHOI_LS_PP ON dbo.TC_PHANPHOI_LS (PhanPhoiId, Ngay DESC);
GO

CREATE OR ALTER PROCEDURE dbo.sp_TC_TongQuan
    @iLenh     VARCHAR(12),
    @iUserName NVARCHAR(256),
    @iNam      INT = NULL,
    @iKy       VARCHAR(5) = NULL,
    @iSo       INT = NULL,
    @iMucXem   INT = 0,
    @iSua      BIT = 0,              -- BE: CEO / Kế toán (QuanLyDuAnController.CanViewProjectContract)
    @iJson     NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @iLenh = UPPER(LTRIM(RTRIM(ISNULL(@iLenh, 'DOC'))));
    SET @iNam = ISNULL(@iNam, YEAR(GETDATE()));
    SET @iKy = UPPER(ISNULL(NULLIF(LTRIM(RTRIM(@iKy)), ''), 'NAM'));
    IF @iKy NOT IN ('THANG', 'QUY', 'NAM') SET @iKy = 'NAM';
    SET @iSo = CASE WHEN @iKy = 'NAM' THEN 0 WHEN @iKy = 'QUY' THEN ISNULL(NULLIF(@iSo, 0), (MONTH(GETDATE()) + 2) / 3)
                    ELSE ISNULL(NULLIF(@iSo, 0), MONTH(GETDATE())) END;
    IF (@iKy = 'QUY' AND @iSo NOT BETWEEN 1 AND 4) OR (@iKy = 'THANG' AND @iSo NOT BETWEEN 1 AND 12) THROW 52801, N'Kỳ không hợp lệ.', 1;
    IF ISNULL(@iMucXem, 0) < 2 THROW 52802, N'Cần quyền xem lợi nhuận (Bảng lương) để xem Tổng quan tài chính.', 1;

    DECLARE @LaCeo BIT = CASE WHEN dbo.fn_HT_LaCeo(@iUserName) = 1 THEN 1 ELSE 0 END;
    DECLARE @Sua BIT = CASE WHEN @iSua = 1 OR @LaCeo = 1 THEN 1 ELSE 0 END;
    DECLARE @iLyDo NVARCHAR(500) = CASE WHEN ISJSON(@iJson) = 1 THEN NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N'') END;

    /* cấu hình mặc định (theo hình mẫu 4.1) — LnKyVong theo Ma loại dự án (Id DEV ≠ PROD) */
    DECLARE @MacDinh NVARCHAR(MAX) = N'{"KeHoach":{"Thu":22000000000,"Chi":15500000000,"LN":5500000000,"TyLeLN":25},"BuLo":0,'
        + N'"LnKyVong":{"PM":35,"SH":20,"CL":30,"TV":25,"PC":15,"TM":10},'
        + N'"Quy":[{"Ma":"DTPT","Ten":"Quỹ đầu tư phát triển","TyLe":9},{"Ma":"KT","Ten":"Quỹ khen thưởng","TyLe":9},{"Ma":"PL","Ten":"Quỹ phúc lợi","TyLe":12},'
        + N'{"Ma":"BGD","Ten":"Thưởng Ban Giám đốc và NLĐ","TyLe":50},{"Ma":"CT","Ten":"Chia cổ tức","TyLe":20}]}';
    DECLARE @CauHinh NVARCHAR(MAX) = (SELECT Json FROM dbo.TC_TONGQUAN_CAUHINH WHERE Nam = @iNam);
    IF @CauHinh IS NULL
        SET @CauHinh = ISNULL((SELECT TOP 1 Json FROM dbo.TC_TONGQUAN_CAUHINH WHERE Nam < @iNam ORDER BY Nam DESC), @MacDinh);   -- năm chưa đặt → lấy năm gần nhất

    DECLARE @pp UNIQUEIDENTIFIER, @tt VARCHAR(10), @SoLieu NVARCHAR(MAX), @NguoiLap NVARCHAR(256);
    SELECT @pp = Id, @tt = TrangThai, @SoLieu = SoLieu, @NguoiLap = NguoiLap FROM dbo.TC_PHANPHOI WHERE Nam = @iNam AND Ky = @iKy AND So = @iSo;

    /* ---------------- GHI ---------------- */
    IF @iLenh IN ('LUU_CH', 'PHUCHOI_CH')
    BEGIN
        IF @Sua = 0 THROW 52803, N'Chỉ CEO / Kế toán sửa kế hoạch và quy chế chia lợi nhuận.', 1;
        DECLARE @moi NVARCHAR(MAX) = CASE WHEN @iLenh = 'LUU_CH' THEN JSON_QUERY(@iJson, '$.CauHinh') END;
        IF @iLenh = 'PHUCHOI_CH'
            SELECT @moi = l.JsonCu FROM dbo.TC_TONGQUAN_CAUHINH_LS l
            WHERE l.Id = TRY_CAST(JSON_VALUE(@iJson, '$.LsId') AS UNIQUEIDENTIFIER) AND l.Nam = @iNam;
        IF @moi IS NULL OR ISJSON(@moi) = 0 THROW 52804, N'Cấu hình không hợp lệ.', 1;
        DECLARE @tongQuy FLOAT = (SELECT SUM(TRY_CAST(JSON_VALUE(q.value, '$.TyLe') AS FLOAT)) FROM OPENJSON(@moi, '$.Quy') q);
        IF ABS(ISNULL(@tongQuy, 0) - 100) > 0.001 THROW 52805, N'Tổng tỷ lệ các quỹ phân phối phải bằng 100%.', 1;
        IF EXISTS (SELECT 1 FROM OPENJSON(@moi, '$.Quy') q WHERE TRY_CAST(JSON_VALUE(q.value, '$.TyLe') AS FLOAT) < 0
                                                              OR NULLIF(LTRIM(JSON_VALUE(q.value, '$.Ten')), N'') IS NULL)
            THROW 52806, N'Mỗi quỹ cần tên và tỷ lệ không âm.', 1;
        IF EXISTS (SELECT 1 FROM dbo.TC_PHANPHOI WHERE Nam = @iNam AND TrangThai = 'CHOT')
           AND @LaCeo = 0 THROW 52807, N'Năm đã có kỳ chốt quyết toán — chỉ CEO sửa quy chế năm này.', 1;
        DECLARE @cu NVARCHAR(MAX) = (SELECT Json FROM dbo.TC_TONGQUAN_CAUHINH WHERE Nam = @iNam);
        IF @cu IS NULL INSERT dbo.TC_TONGQUAN_CAUHINH (Nam, Json, NguoiSua) VALUES (@iNam, @moi, @iUserName);
        ELSE UPDATE dbo.TC_TONGQUAN_CAUHINH SET Json = @moi, NguoiSua = @iUserName, NgaySua = GETDATE() WHERE Nam = @iNam;
        INSERT dbo.TC_TONGQUAN_CAUHINH_LS (Nam, JsonCu, JsonMoi, LyDo, Nguoi)
        VALUES (@iNam, ISNULL(@cu, @CauHinh), @moi, CASE WHEN @iLenh = 'PHUCHOI_CH' THEN N'Phục hồi' + ISNULL(N': ' + @iLyDo, N'') ELSE @iLyDo END, @iUserName);
        SET @iLenh = 'DOC';
        SET @CauHinh = @moi;
    END
    ELSE IF @iLenh IN ('LAP', 'TRINH', 'DUYET', 'TRALAI', 'CHOT', 'MOKHOA')
    BEGIN
        IF @iLenh IN ('LAP', 'TRINH') AND @Sua = 0 THROW 52803, N'Chỉ CEO / Kế toán lập và trình phương án phân phối.', 1;
        IF @iLenh IN ('DUYET', 'TRALAI', 'CHOT', 'MOKHOA') AND @LaCeo = 0 THROW 52808, N'Chỉ CEO duyệt, trả lại, chốt và mở khoá quyết toán.', 1;
        IF @iLenh IN ('TRALAI', 'MOKHOA') AND @iLyDo IS NULL THROW 52809, N'Nhập lý do.', 1;
        DECLARE @ttMoi VARCHAR(10) = CASE @iLenh WHEN 'LAP' THEN 'NHAP' WHEN 'TRINH' THEN 'TRINH' WHEN 'DUYET' THEN 'DUYET'
                                                 WHEN 'TRALAI' THEN 'NHAP' WHEN 'CHOT' THEN 'CHOT' WHEN 'MOKHOA' THEN 'NHAP' END;
        IF @iLenh = 'LAP' AND ISNULL(@tt, 'NHAP') <> 'NHAP'
            THROW 52810, N'Phương án đang trình / đã duyệt / đã chốt — không sửa được (CEO trả lại hoặc mở khoá trước).', 1;
        IF @iLenh = 'TRINH' AND ISNULL(@tt, '') <> 'NHAP' THROW 52811, N'Lập phương án trước khi trình.', 1;
        IF @iLenh IN ('DUYET', 'TRALAI') AND ISNULL(@tt, '') <> 'TRINH' THROW 52812, N'Phương án chưa được trình.', 1;
        IF @iLenh = 'CHOT' AND ISNULL(@tt, '') <> 'DUYET' THROW 52813, N'Phương án cần được duyệt trước khi chốt quyết toán.', 1;
        IF @iLenh = 'MOKHOA' AND ISNULL(@tt, '') <> 'CHOT' THROW 52814, N'Kỳ chưa chốt quyết toán.', 1;

        DECLARE @soMoi NVARCHAR(MAX) = CASE WHEN @iLenh = 'LAP' THEN JSON_QUERY(@iJson, '$.SoLieu') END;
        IF @iLenh = 'LAP' AND (@soMoi IS NULL OR ISJSON(@soMoi) = 0) THROW 52815, N'Thiếu số liệu phương án.', 1;

        BEGIN TRAN;
        IF @pp IS NULL
        BEGIN
            SET @pp = NEWID();
            INSERT dbo.TC_PHANPHOI (Id, Nam, Ky, So, TrangThai, SoLieu, GhiChu, NguoiLap, NgayLap)
            VALUES (@pp, @iNam, @iKy, @iSo, 'NHAP', @soMoi, LEFT(JSON_VALUE(@iJson, '$.GhiChu'), 1000), @iUserName, GETDATE());
        END
        ELSE
            UPDATE dbo.TC_PHANPHOI SET TrangThai = @ttMoi,
                   SoLieu = ISNULL(@soMoi, SoLieu),
                   GhiChu = CASE WHEN @iLenh = 'LAP' THEN LEFT(JSON_VALUE(@iJson, '$.GhiChu'), 1000) ELSE GhiChu END,
                   NguoiLap = CASE WHEN @iLenh = 'LAP' THEN @iUserName ELSE NguoiLap END, NgayLap = CASE WHEN @iLenh = 'LAP' THEN GETDATE() ELSE NgayLap END,
                   NguoiTrinh = CASE WHEN @iLenh = 'TRINH' THEN @iUserName ELSE NguoiTrinh END, NgayTrinh = CASE WHEN @iLenh = 'TRINH' THEN GETDATE() ELSE NgayTrinh END,
                   NguoiDuyet = CASE WHEN @iLenh = 'DUYET' THEN @iUserName WHEN @iLenh IN ('TRALAI', 'MOKHOA') THEN NULL ELSE NguoiDuyet END,
                   NgayDuyet = CASE WHEN @iLenh = 'DUYET' THEN GETDATE() WHEN @iLenh IN ('TRALAI', 'MOKHOA') THEN NULL ELSE NgayDuyet END,
                   NguoiChot = CASE WHEN @iLenh = 'CHOT' THEN @iUserName WHEN @iLenh = 'MOKHOA' THEN NULL ELSE NguoiChot END,
                   NgayChot = CASE WHEN @iLenh = 'CHOT' THEN GETDATE() WHEN @iLenh = 'MOKHOA' THEN NULL ELSE NgayChot END
            WHERE Id = @pp;
        INSERT dbo.TC_PHANPHOI_LS (PhanPhoiId, HanhDong, TrangThaiCu, TrangThaiMoi, SoLieu, LyDo, Nguoi)
        VALUES (@pp, @iLenh, @tt, @ttMoi, @soMoi, @iLyDo, @iUserName);
        COMMIT;

        /* nhắc chuông: trình → CEO; trả lại / duyệt / chốt / mở khoá → người lập */
        DECLARE @Rong UNIQUEIDENTIFIER = '00000000-0000-0000-0000-000000000000';
        DECLARE @tenKy NVARCHAR(40) = CASE @iKy WHEN 'NAM' THEN N'năm ' + CAST(@iNam AS NVARCHAR(4))
                                               WHEN 'QUY' THEN N'quý ' + CAST(@iSo AS NVARCHAR(2)) + N'/' + CAST(@iNam AS NVARCHAR(4))
                                               ELSE N'tháng ' + CAST(@iSo AS NVARCHAR(2)) + N'/' + CAST(@iNam AS NVARCHAR(4)) END;
        DECLARE @Den TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY);
        IF @iLenh = 'TRINH'
            INSERT @Den SELECT Id FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND dbo.fn_HT_LaCeo(UserName) = 1 AND UserName <> @iUserName;
        ELSE IF @iLenh IN ('TRALAI', 'DUYET', 'CHOT', 'MOKHOA')
            INSERT @Den SELECT TOP 1 Id FROM dbo.TAIKHOAN
            WHERE ISNULL(IsDeleted, 0) = 0 AND UserName = (SELECT NguoiLap FROM dbo.TC_PHANPHOI WHERE Id = @pp) AND UserName <> @iUserName;
        IF EXISTS (SELECT 1 FROM @Den)
        BEGIN TRY
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), @Rong, UserId, 'NHAC',
                   LEFT(CASE @iLenh WHEN 'TRINH' THEN N'Trình duyệt phương án chia lợi nhuận ' WHEN 'TRALAI' THEN N'Trả lại phương án chia lợi nhuận '
                                    WHEN 'DUYET' THEN N'Đã duyệt phương án chia lợi nhuận ' WHEN 'CHOT' THEN N'Đã chốt quyết toán '
                                    ELSE N'Mở khoá quyết toán ' END + @tenKy, 300),
                   (SELECT Nd = LEFT(ISNULL(@iLyDo, N'Người gửi: ' + @iUserName), 500), Kieu = 'MOTLAN', Khoa = 'TCPP|' + CAST(@pp AS VARCHAR(36)) + '|' + @iLenh
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   N'/DashBoardTaiChinh/Index#tong-quan', CASE WHEN @iLenh IN ('TRINH', 'TRALAI') THEN 'warning' ELSE 'info' END,
                   0, 0, GETDATE(), @iUserName, GETDATE()
            FROM @Den;
        END TRY BEGIN CATCH END CATCH;   -- nhắc lỗi không chặn duyệt (đã COMMIT ở trên)
        SET @iLenh = 'DOC';
        SELECT @tt = TrangThai, @SoLieu = SoLieu FROM dbo.TC_PHANPHOI WHERE Id = @pp;
    END

    /* ---------------- LỊCH SỬ ---------------- */
    IF @iLenh = 'LS'
    BEGIN
        SELECT (SELECT
            (SELECT CAST(l.Id AS VARCHAR(36)) Id, N'Quy chế / kế hoạch' Loai, l.LyDo, l.Nguoi, CONVERT(VARCHAR(16), l.Ngay, 120) Ngay, 1 PhucHoi
             FROM dbo.TC_TONGQUAN_CAUHINH_LS l WHERE l.Nam = @iNam ORDER BY l.Ngay DESC FOR JSON PATH) CauHinh,
            (SELECT CAST(l.Id AS VARCHAR(36)) Id, p.Ky, p.So, l.HanhDong, l.TrangThaiCu, l.TrangThaiMoi, l.LyDo, l.Nguoi, CONVERT(VARCHAR(16), l.Ngay, 120) Ngay
             FROM dbo.TC_PHANPHOI_LS l JOIN dbo.TC_PHANPHOI p ON p.Id = l.PhanPhoiId WHERE p.Nam = @iNam ORDER BY l.Ngay DESC FOR JSON PATH) PhanPhoi
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    /* ---------------- ĐỌC ---------------- */
    DECLARE @dpThue DECIMAL(9, 2) = ISNULL((SELECT TyLe FROM dbo.DUAN_KHOAN_TYLE WHERE LoaiDuAnId = '00000000-0000-0000-0000-000000000000'), 17);
    SELECT (SELECT
        @iNam Nam, @iKy Ky, @iSo So, @Sua CoSua, @LaCeo LaCeo, @dpThue DuPhongThue,
        JSON_QUERY(@CauHinh) CauHinh,
        CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.TC_TONGQUAN_CAUHINH WHERE Nam = @iNam) THEN 1 ELSE 0 END AS BIT) DaDatNam,
        (SELECT CAST(l.Id AS VARCHAR(36)) Id, UPPER(l.Ma) Ma, l.TenGoi Ten, t.TyLe TyLeKhoan
         FROM dbo.DM_LOAIDUAN l LEFT JOIN dbo.DUAN_KHOAN_TYLE t ON t.LoaiDuAnId = l.Id
         WHERE ISNULL(l.IsDeleted, 0) = 0 ORDER BY l.TenGoi FOR JSON PATH) Loai,
        (SELECT CAST(d.Id AS VARCHAR(36)) Id, CAST(d.LoaiDuAnId AS VARCHAR(36)) L
         FROM dbo.DUAN_QUANLYDUAN d WHERE ISNULL(d.IsDeleted, 0) = 0 AND d.LoaiDuAnId IS NOT NULL FOR JSON PATH) DuAn,
        (SELECT CAST(p.Id AS VARCHAR(36)) Id, p.TrangThai, JSON_QUERY(p.SoLieu) SoLieu, p.GhiChu,
                p.NguoiLap, CONVERT(VARCHAR(16), p.NgayLap, 120) NgayLap, p.NguoiTrinh, CONVERT(VARCHAR(16), p.NgayTrinh, 120) NgayTrinh,
                p.NguoiDuyet, CONVERT(VARCHAR(16), p.NgayDuyet, 120) NgayDuyet, p.NguoiChot, CONVERT(VARCHAR(16), p.NgayChot, 120) NgayChot
         FROM dbo.TC_PHANPHOI p WHERE p.Nam = @iNam AND p.Ky = @iKy AND p.So = @iSo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) PhuongAn,
        (SELECT p.Ky, p.So, p.TrangThai FROM dbo.TC_PHANPHOI p WHERE p.Nam = @iNam ORDER BY p.Ky, p.So FOR JSON PATH) KyKhac
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
END
GO

/* ===================== PHỤC HỒI (bỏ toàn bộ chức năng) =====================
DROP PROCEDURE IF EXISTS dbo.sp_TC_TongQuan;
DROP TABLE IF EXISTS dbo.TC_PHANPHOI_LS, dbo.TC_PHANPHOI, dbo.TC_TONGQUAN_CAUHINH_LS, dbo.TC_TONGQUAN_CAUHINH;
============================================================================== */
