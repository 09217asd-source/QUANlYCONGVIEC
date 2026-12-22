/* 15/12/2026 — ĐO SỬ DỤNG THEO ĐƠN VỊ — ĐỢT 3: GÓI + PHÍ THÁNG + LẬP / DUYỆT + MÀN «CỦA ĐƠN VỊ MÌNH»
   Thiết kế: DOCUMENTS/HeThong/ThietKe_DoLuong_SuDung_DonVi_ThuPhi_15-12.md (mục 9 đã trả lời, mục 12). Chạy SAU dot1 + dot2.
   Chủ dự án chốt 15/12:
     (1) phí = gói cố định + phụ phí phần vượt (tài khoản / GB tệp / lượt AI);
     (2) HINOVA chỉ đo, không tính phí (đăng ký «Miễn phí»);
     (3) tệp / dự án phân công chéo tính cho đơn vị sở hữu dự án (đã đúng từ Đợt 1);
     (4) chốt theo tháng dương lịch: Kế toán lập + trình, ceo duyệt (khoá số) / trả lại / mở khoá;
     (5) CEO đơn vị thuê xem màn «của đơn vị mình» (chỉ đọc, chỉ đơn vị đang chọn);
     (6) vượt hạn mức chỉ cảnh báo (Đợt 2); (7) chưa gửi số đo lên Sheet bản quyền.
   1. HT_DONVI_GOI (gói: phí tháng + phần đã gồm + đơn giá vượt), HT_DONVI_GOI_DANGKY (đơn vị ↔ gói / miễn phí, từ ngày),
      HT_DONVI_PHI_THANG (phí từng đơn vị × tháng, ảnh chụp số khi tính, trạng thái 0 nháp / 1 chờ duyệt / 2 đã duyệt khoá),
      HT_DONVI_PHI_LS (lịch sử mọi thay đổi gói / đăng ký / phí).
   2. fn_HT_DonVi_Phi_Tinh(@Thang): tính phí tạm từ số đo (TK_HOATDONG + TEP_MB cuối tháng, AI_LUOT cả tháng), tháng bắt đầu đăng ký tính theo ngày.
   3. sp_HT_DonVi_Phi: GOI_DS · GOI_LUU · DANGKY_LUU · TINH · DS · DIEUCHINH · TRINH · TRALAI · DUYET · MOKHOA · LS · CUATOI.
   4. SYS_MENU «cauhinhhethong_donviphicontroller» «Phí sử dụng theo đơn vị» (Xem · Cập nhật = lập / điều chỉnh / trình · Duyệt = duyệt / trả lại / mở khoá):
      ADMIN_TOANQUYEN đủ, KE_TOAN Xem + Cập nhật, ceo thêm riêng Xem + Duyệt.
      SYS_MENU «cauhinhhethong_donvicuatoicontroller» «Sử dụng & phí của đơn vị» (Xem): ADMIN_TOANQUYEN + người là lãnh đạo CEO đơn vị (HT_DONVI_LANHDAO) thêm riêng Xem.
      Gói / đăng ký gói thuộc quyền Cập nhật của «Sử dụng theo đơn vị» (admin). Admin chỉnh tất cả ở Phân quyền.
   5. Đăng ký sẵn HINOVA «Miễn phí». KHÔNG tạo sẵn gói / giá nào (admin nhập).
   Chạy lại được nhiều lần. Đã chạy: DEV 15/12/2026 (thử gói → gán O2 → tính → điều chỉnh → trình → duyệt → mở khoá + chuông đúng; công thức vượt đối chiếu tay; đã dọn). PROD 15/12/2026 (chủ dự án «Chạy PROD»; md5 2/2 = DEV; duyệt: admin, ceo, hieutc · lập: admin, hienltt, hieutc · xem của đơn vị: admin, ceo, hieutc; chưa có gói / phí nào). */
SET NOCOUNT ON;
GO

IF OBJECT_ID('dbo.HT_DONVI_GOI') IS NULL
CREATE TABLE dbo.HT_DONVI_GOI (
    Id        INT IDENTITY(1,1) CONSTRAINT PK_HT_DONVI_GOI PRIMARY KEY,
    Ten       NVARCHAR(200) NOT NULL,
    PhiThang  DECIMAL(19,0) NOT NULL CONSTRAINT DF_HT_DONVI_GOI_Phi DEFAULT 0,
    SoTK      INT NOT NULL CONSTRAINT DF_HT_DONVI_GOI_TK DEFAULT 0,          -- tài khoản hoạt động đã gồm (0 = không giới hạn)
    TepGB     DECIMAL(9,2) NOT NULL CONSTRAINT DF_HT_DONVI_GOI_GB DEFAULT 0, -- dung lượng tệp đã gồm (0 = không giới hạn)
    AiLuot    INT NOT NULL CONSTRAINT DF_HT_DONVI_GOI_AI DEFAULT 0,          -- lượt AI / tháng đã gồm (0 = không giới hạn)
    DonGiaTK  DECIMAL(19,0) NOT NULL CONSTRAINT DF_HT_DONVI_GOI_DGTK DEFAULT 0, -- / tài khoản vượt / tháng
    DonGiaGB  DECIMAL(19,0) NOT NULL CONSTRAINT DF_HT_DONVI_GOI_DGGB DEFAULT 0, -- / GB vượt (làm tròn lên) / tháng
    DonGiaAi  DECIMAL(19,0) NOT NULL CONSTRAINT DF_HT_DONVI_GOI_DGAI DEFAULT 0, -- / lượt AI vượt
    GhiChu    NVARCHAR(500) NULL,
    IsActive  BIT NOT NULL CONSTRAINT DF_HT_DONVI_GOI_Act DEFAULT 1,
    NguoiSua  NVARCHAR(256) NULL,
    NgaySua   DATETIME NOT NULL CONSTRAINT DF_HT_DONVI_GOI_Ngay DEFAULT GETDATE()
);
GO
IF OBJECT_ID('dbo.HT_DONVI_GOI_DANGKY') IS NULL
CREATE TABLE dbo.HT_DONVI_GOI_DANGKY (
    DonViId   UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HT_DONVI_GOI_DANGKY PRIMARY KEY,
    GoiId     INT NULL,
    MienPhi   BIT NOT NULL CONSTRAINT DF_HT_DONVI_GOI_DANGKY_Mien DEFAULT 0,
    TuNgay    DATE NOT NULL,
    GhiChu    NVARCHAR(500) NULL,
    NguoiSua  NVARCHAR(256) NULL,
    NgaySua   DATETIME NOT NULL CONSTRAINT DF_HT_DONVI_GOI_DANGKY_Ngay DEFAULT GETDATE()
);
GO
IF OBJECT_ID('dbo.HT_DONVI_PHI_THANG') IS NULL
CREATE TABLE dbo.HT_DONVI_PHI_THANG (
    DonViId      UNIQUEIDENTIFIER NOT NULL,
    Thang        DATE NOT NULL,
    GoiId        INT NULL,
    TenGoi       NVARCHAR(200) NULL,
    SoNgayTinh   INT NOT NULL, SoNgayThang INT NOT NULL,
    PhiGoi       DECIMAL(19,0) NOT NULL,
    SoTK         DECIMAL(19,2) NOT NULL, TkGoi INT NOT NULL, TkVuot DECIMAL(19,2) NOT NULL, PhuPhiTK DECIMAL(19,0) NOT NULL,
    TepMB        DECIMAL(19,2) NOT NULL, TepGoiGB DECIMAL(9,2) NOT NULL, GBVuot DECIMAL(19,0) NOT NULL, PhuPhiTep DECIMAL(19,0) NOT NULL,
    AiLuot       DECIMAL(19,2) NOT NULL, AiGoi INT NOT NULL, AiVuot DECIMAL(19,2) NOT NULL, PhuPhiAi DECIMAL(19,0) NOT NULL,
    DieuChinh    DECIMAL(19,0) NOT NULL CONSTRAINT DF_HT_DONVI_PHI_THANG_DC DEFAULT 0,
    LyDoDieuChinh NVARCHAR(500) NULL,
    TongPhi      DECIMAL(19,0) NOT NULL,
    TrangThai    TINYINT NOT NULL CONSTRAINT DF_HT_DONVI_PHI_THANG_TT DEFAULT 0,   -- 0 nháp · 1 chờ duyệt · 2 đã duyệt (khoá)
    LucTinh      DATETIME NOT NULL CONSTRAINT DF_HT_DONVI_PHI_THANG_Luc DEFAULT GETDATE(),
    NguoiTrinh   NVARCHAR(256) NULL, NgayTrinh DATETIME NULL,
    NguoiDuyet   NVARCHAR(256) NULL, NgayDuyet DATETIME NULL,
    CONSTRAINT PK_HT_DONVI_PHI_THANG PRIMARY KEY (Thang, DonViId)
);
GO
IF OBJECT_ID('dbo.HT_DONVI_PHI_LS') IS NULL
CREATE TABLE dbo.HT_DONVI_PHI_LS (
    Id        BIGINT IDENTITY(1,1) CONSTRAINT PK_HT_DONVI_PHI_LS PRIMARY KEY,
    Loai      VARCHAR(10) NOT NULL,          -- GOI · DANGKY · PHI
    DonViId   UNIQUEIDENTIFIER NULL,
    Thang     DATE NULL,
    HanhDong  NVARCHAR(50) NOT NULL,
    NoiDung   NVARCHAR(MAX) NULL,            -- JSON trước / sau hoặc mô tả
    LyDo      NVARCHAR(500) NULL,
    Nguoi     NVARCHAR(256) NULL,
    Luc       DATETIME NOT NULL CONSTRAINT DF_HT_DONVI_PHI_LS_Luc DEFAULT GETDATE()
);
GO

/* Phí tạm tính tháng @Thang (ngày bất kỳ trong tháng) cho mọi đơn vị đăng ký gói, không miễn phí, đăng ký từ ngày ≤ cuối tháng.
   Số đo: TK_HOATDONG + TEP_MB lấy ngày có số cuối cùng trong tháng, AI_LUOT cộng cả tháng (HT_DONVI_SUDUNG_NGAY).
   Tháng bắt đầu đăng ký: phí gói tính theo số ngày. Phần đã gồm = 0 → không tính vượt. GB vượt làm tròn lên. */
CREATE OR ALTER FUNCTION dbo.fn_HT_DonVi_Phi_Tinh (@Thang DATE)
RETURNS TABLE
AS RETURN
WITH k AS (
    SELECT DATEFROMPARTS(YEAR(@Thang), MONTH(@Thang), 1) AS t1, EOMONTH(@Thang) AS t2
), dk AS (
    SELECT d.DonViId, d.TuNgay, g.Id AS GoiId, g.Ten AS TenGoi, g.PhiThang, g.SoTK, g.TepGB, g.AiLuot, g.DonGiaTK, g.DonGiaGB, g.DonGiaAi, k.t1, k.t2,
           DATEDIFF(DAY, CASE WHEN d.TuNgay > k.t1 THEN d.TuNgay ELSE k.t1 END, k.t2) + 1 AS SoNgayTinh, DAY(k.t2) AS SoNgayThang
    FROM dbo.HT_DONVI_GOI_DANGKY d JOIN dbo.HT_DONVI_GOI g ON g.Id = d.GoiId CROSS JOIN k
    WHERE d.MienPhi = 0 AND d.TuNgay <= k.t2
), so AS (
    SELECT dk.*,
           ISNULL((SELECT TOP 1 n.GiaTri FROM dbo.HT_DONVI_SUDUNG_NGAY n WHERE n.DonViId = dk.DonViId AND n.MaChiSo = 'TK_HOATDONG' AND n.Ngay BETWEEN dk.t1 AND dk.t2 ORDER BY n.Ngay DESC), 0) AS SoTKDung,
           ISNULL((SELECT TOP 1 n.GiaTri FROM dbo.HT_DONVI_SUDUNG_NGAY n WHERE n.DonViId = dk.DonViId AND n.MaChiSo = 'TEP_MB' AND n.Ngay BETWEEN dk.t1 AND dk.t2 ORDER BY n.Ngay DESC), 0) AS TepMB,
           ISNULL((SELECT SUM(n.GiaTri) FROM dbo.HT_DONVI_SUDUNG_NGAY n WHERE n.DonViId = dk.DonViId AND n.MaChiSo = 'AI_LUOT' AND n.Ngay BETWEEN dk.t1 AND dk.t2), 0) AS AiDung
    FROM dk
), v AS (
    SELECT so.*,
           ROUND(so.PhiThang * so.SoNgayTinh / so.SoNgayThang, 0) AS PhiGoi,
           CASE WHEN so.SoTK > 0 AND so.SoTKDung > so.SoTK THEN so.SoTKDung - so.SoTK ELSE 0 END AS TkVuot,
           CASE WHEN so.TepGB > 0 AND so.TepMB / 1024.0 > so.TepGB THEN CEILING(so.TepMB / 1024.0 - so.TepGB) ELSE 0 END AS GBVuot,
           CASE WHEN so.AiLuot > 0 AND so.AiDung > so.AiLuot THEN so.AiDung - so.AiLuot ELSE 0 END AS AiVuot
    FROM so
)
SELECT v.DonViId, v.t1 AS Thang, v.GoiId, v.TenGoi, v.SoNgayTinh, v.SoNgayThang, CAST(v.PhiGoi AS DECIMAL(19,0)) AS PhiGoi,
       CAST(v.SoTKDung AS DECIMAL(19,2)) AS SoTK, v.SoTK AS TkGoi, CAST(v.TkVuot AS DECIMAL(19,2)) AS TkVuot, CAST(ROUND(v.TkVuot * v.DonGiaTK, 0) AS DECIMAL(19,0)) AS PhuPhiTK,
       CAST(v.TepMB AS DECIMAL(19,2)) AS TepMB, v.TepGB AS TepGoiGB, CAST(v.GBVuot AS DECIMAL(19,0)) AS GBVuot, CAST(ROUND(v.GBVuot * v.DonGiaGB, 0) AS DECIMAL(19,0)) AS PhuPhiTep,
       CAST(v.AiDung AS DECIMAL(19,2)) AS AiLuot, v.AiLuot AS AiGoi, CAST(v.AiVuot AS DECIMAL(19,2)) AS AiVuot, CAST(ROUND(v.AiVuot * v.DonGiaAi, 0) AS DECIMAL(19,0)) AS PhuPhiAi
FROM v;
GO

CREATE OR ALTER PROCEDURE dbo.sp_HT_DonVi_Phi
    @Lenh    VARCHAR(20),
    @Thang   CHAR(7) = NULL,                -- yyyy-MM
    @DonViId UNIQUEIDENTIFIER = NULL,
    @DuLieu  NVARCHAR(MAX) = NULL,
    @Nguoi   NVARCHAR(256) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @homNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @t1 DATE = ISNULL(TRY_CONVERT(DATE, ISNULL(@Thang, JSON_VALUE(@DuLieu, '$.Thang')) + '-01'), DATEFROMPARTS(YEAR(@homNay), MONTH(@homNay), 1));
    DECLARE @dvJ UNIQUEIDENTIFIER = ISNULL(@DonViId, TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@DuLieu, '$.DonViId')));
    DECLARE @lyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(@DuLieu, '$.LyDo'), 500))), N'');

    /* ---------- gói + đăng ký ---------- */
    IF @Lenh = 'GOI_DS'
    BEGIN
        SELECT g.*, (SELECT COUNT(*) FROM dbo.HT_DONVI_GOI_DANGKY d WHERE d.GoiId = g.Id) AS SoDonVi FROM dbo.HT_DONVI_GOI g ORDER BY g.IsActive DESC, g.PhiThang, g.Id;
        SELECT u.Id AS DonViId, LTRIM(RTRIM(u.TenGoi)) AS TenDonVi, d.GoiId, g.Ten AS TenGoi, d.MienPhi, d.TuNgay, d.GhiChu, d.NguoiSua, d.NgaySua,
               (SELECT COUNT(*) FROM dbo.TAIKHOAN t WHERE t.DonViId = u.Id AND ISNULL(t.IsDeleted, 0) = 0) AS SoTaiKhoan
        FROM dbo.DM_DONVI u
        LEFT JOIN dbo.HT_DONVI_GOI_DANGKY d ON d.DonViId = u.Id
        LEFT JOIN dbo.HT_DONVI_GOI g ON g.Id = d.GoiId
        WHERE ISNULL(u.IsDeleted, 0) = 0 OR d.DonViId IS NOT NULL
        ORDER BY CASE WHEN d.DonViId IS NULL THEN 1 ELSE 0 END, u.TenGoi;
        RETURN;
    END

    IF @Lenh = 'GOI_LUU'
    BEGIN
        DECLARE @gId INT = TRY_CONVERT(INT, JSON_VALUE(@DuLieu, '$.Id')),
                @gTen NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@DuLieu, '$.Ten'))), N''),
                @gPhi DECIMAL(19,0) = ISNULL(TRY_CONVERT(DECIMAL(19,0), JSON_VALUE(@DuLieu, '$.PhiThang')), 0),
                @gTK INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@DuLieu, '$.SoTK')), 0),
                @gGB DECIMAL(9,2) = ISNULL(TRY_CONVERT(DECIMAL(9,2), JSON_VALUE(@DuLieu, '$.TepGB')), 0),
                @gAi INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@DuLieu, '$.AiLuot')), 0),
                @gDgTK DECIMAL(19,0) = ISNULL(TRY_CONVERT(DECIMAL(19,0), JSON_VALUE(@DuLieu, '$.DonGiaTK')), 0),
                @gDgGB DECIMAL(19,0) = ISNULL(TRY_CONVERT(DECIMAL(19,0), JSON_VALUE(@DuLieu, '$.DonGiaGB')), 0),
                @gDgAi DECIMAL(19,0) = ISNULL(TRY_CONVERT(DECIMAL(19,0), JSON_VALUE(@DuLieu, '$.DonGiaAi')), 0),
                @gGhi NVARCHAR(500) = LEFT(JSON_VALUE(@DuLieu, '$.GhiChu'), 500),
                @gAct BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@DuLieu, '$.IsActive')), 1);
        IF @gTen IS NULL BEGIN; THROW 51910, N'Nhập tên gói.', 1; END
        IF @gPhi < 0 OR @gTK < 0 OR @gGB < 0 OR @gAi < 0 OR @gDgTK < 0 OR @gDgGB < 0 OR @gDgAi < 0 BEGIN; THROW 51911, N'Giá và số lượng không được âm.', 1; END
        DECLARE @gCu NVARCHAR(MAX) = (SELECT * FROM dbo.HT_DONVI_GOI WHERE Id = @gId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        IF @gId IS NOT NULL AND @gCu IS NULL BEGIN; THROW 51912, N'Không tìm thấy gói.', 1; END
        BEGIN TRAN;
            IF @gId IS NULL
            BEGIN
                INSERT dbo.HT_DONVI_GOI (Ten, PhiThang, SoTK, TepGB, AiLuot, DonGiaTK, DonGiaGB, DonGiaAi, GhiChu, IsActive, NguoiSua, NgaySua)
                VALUES (@gTen, @gPhi, @gTK, @gGB, @gAi, @gDgTK, @gDgGB, @gDgAi, @gGhi, @gAct, @Nguoi, GETDATE());
                SET @gId = SCOPE_IDENTITY();
            END
            ELSE
                UPDATE dbo.HT_DONVI_GOI SET Ten = @gTen, PhiThang = @gPhi, SoTK = @gTK, TepGB = @gGB, AiLuot = @gAi, DonGiaTK = @gDgTK, DonGiaGB = @gDgGB, DonGiaAi = @gDgAi,
                       GhiChu = @gGhi, IsActive = @gAct, NguoiSua = @Nguoi, NgaySua = GETDATE() WHERE Id = @gId;
            INSERT dbo.HT_DONVI_PHI_LS (Loai, HanhDong, NoiDung, Nguoi)
            VALUES ('GOI', CASE WHEN @gCu IS NULL THEN N'Thêm gói' ELSE N'Sửa gói' END,
                    N'{"Truoc":' + ISNULL(@gCu, N'null') + N',"Sau":' + (SELECT * FROM dbo.HT_DONVI_GOI WHERE Id = @gId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) + N'}', @Nguoi);
        COMMIT;
        SELECT @gId AS Id;
        RETURN;
    END

    IF @Lenh = 'DANGKY_LUU'
    BEGIN
        DECLARE @kGoi INT = TRY_CONVERT(INT, JSON_VALUE(@DuLieu, '$.GoiId')),
                @kMien BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@DuLieu, '$.MienPhi')), 0),
                @kTu DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@DuLieu, '$.TuNgay')), @homNay),
                @kGhi NVARCHAR(500) = LEFT(JSON_VALUE(@DuLieu, '$.GhiChu'), 500);
        IF @dvJ IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DM_DONVI WHERE Id = @dvJ) BEGIN; THROW 51913, N'Chọn đơn vị.', 1; END
        IF @kMien = 1 SET @kGoi = NULL;
        IF @kGoi IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.HT_DONVI_GOI WHERE Id = @kGoi AND IsActive = 1) BEGIN; THROW 51914, N'Gói không còn dùng.', 1; END
        DECLARE @kCu NVARCHAR(MAX) = (SELECT * FROM dbo.HT_DONVI_GOI_DANGKY WHERE DonViId = @dvJ FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        BEGIN TRAN;
            IF @kGoi IS NULL AND @kMien = 0
                DELETE dbo.HT_DONVI_GOI_DANGKY WHERE DonViId = @dvJ;
            ELSE
            BEGIN
                UPDATE dbo.HT_DONVI_GOI_DANGKY SET GoiId = @kGoi, MienPhi = @kMien, TuNgay = @kTu, GhiChu = @kGhi, NguoiSua = @Nguoi, NgaySua = GETDATE() WHERE DonViId = @dvJ;
                IF @@ROWCOUNT = 0
                    INSERT dbo.HT_DONVI_GOI_DANGKY (DonViId, GoiId, MienPhi, TuNgay, GhiChu, NguoiSua, NgaySua) VALUES (@dvJ, @kGoi, @kMien, @kTu, @kGhi, @Nguoi, GETDATE());
            END
            INSERT dbo.HT_DONVI_PHI_LS (Loai, DonViId, HanhDong, NoiDung, Nguoi)
            VALUES ('DANGKY', @dvJ, CASE WHEN @kGoi IS NULL AND @kMien = 0 THEN N'Bỏ đăng ký' WHEN @kMien = 1 THEN N'Miễn phí' ELSE N'Gán gói' END,
                    N'{"Truoc":' + ISNULL(@kCu, N'null') + N',"Sau":' + ISNULL((SELECT * FROM dbo.HT_DONVI_GOI_DANGKY WHERE DonViId = @dvJ FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), N'null') + N'}', @Nguoi);
        COMMIT;
        SELECT @dvJ AS DonViId;
        RETURN;
    END

    /* ---------- phí tháng ---------- */
    IF @Lenh = 'TINH'
    BEGIN
        -- tính lại các dòng còn nháp (0) / chưa có; dòng chờ duyệt / đã duyệt giữ nguyên. Đơn vị bỏ gói / miễn phí: xoá dòng nháp.
        IF @t1 > DATEFROMPARTS(YEAR(@homNay), MONTH(@homNay), 1) BEGIN; THROW 51915, N'Không tính phí tháng chưa tới.', 1; END
        SELECT * INTO #p FROM dbo.fn_HT_DonVi_Phi_Tinh(@t1) WHERE @dvJ IS NULL OR DonViId = @dvJ;
        BEGIN TRAN;
            DELETE p FROM dbo.HT_DONVI_PHI_THANG p
            WHERE p.Thang = @t1 AND p.TrangThai = 0 AND (@dvJ IS NULL OR p.DonViId = @dvJ) AND NOT EXISTS (SELECT 1 FROM #p x WHERE x.DonViId = p.DonViId);
            UPDATE p SET GoiId = x.GoiId, TenGoi = x.TenGoi, SoNgayTinh = x.SoNgayTinh, SoNgayThang = x.SoNgayThang, PhiGoi = x.PhiGoi,
                   SoTK = x.SoTK, TkGoi = x.TkGoi, TkVuot = x.TkVuot, PhuPhiTK = x.PhuPhiTK, TepMB = x.TepMB, TepGoiGB = x.TepGoiGB, GBVuot = x.GBVuot, PhuPhiTep = x.PhuPhiTep,
                   AiLuot = x.AiLuot, AiGoi = x.AiGoi, AiVuot = x.AiVuot, PhuPhiAi = x.PhuPhiAi,
                   TongPhi = x.PhiGoi + x.PhuPhiTK + x.PhuPhiTep + x.PhuPhiAi + p.DieuChinh, LucTinh = GETDATE()
            FROM dbo.HT_DONVI_PHI_THANG p JOIN #p x ON x.DonViId = p.DonViId WHERE p.Thang = @t1 AND p.TrangThai = 0;
            INSERT dbo.HT_DONVI_PHI_THANG (DonViId, Thang, GoiId, TenGoi, SoNgayTinh, SoNgayThang, PhiGoi, SoTK, TkGoi, TkVuot, PhuPhiTK, TepMB, TepGoiGB, GBVuot, PhuPhiTep,
                                          AiLuot, AiGoi, AiVuot, PhuPhiAi, DieuChinh, TongPhi, TrangThai, LucTinh)
            SELECT x.DonViId, @t1, x.GoiId, x.TenGoi, x.SoNgayTinh, x.SoNgayThang, x.PhiGoi, x.SoTK, x.TkGoi, x.TkVuot, x.PhuPhiTK, x.TepMB, x.TepGoiGB, x.GBVuot, x.PhuPhiTep,
                   x.AiLuot, x.AiGoi, x.AiVuot, x.PhuPhiAi, 0, x.PhiGoi + x.PhuPhiTK + x.PhuPhiTep + x.PhuPhiAi, 0, GETDATE()
            FROM #p x WHERE NOT EXISTS (SELECT 1 FROM dbo.HT_DONVI_PHI_THANG p WHERE p.Thang = @t1 AND p.DonViId = x.DonViId);
        COMMIT;
        DROP TABLE #p;
        SET @Lenh = 'DS';   -- trả danh sách luôn
    END

    IF @Lenh = 'DS'
    BEGIN
        SELECT p.*, LTRIM(RTRIM(u.TenGoi)) AS TenDonVi FROM dbo.HT_DONVI_PHI_THANG p LEFT JOIN dbo.DM_DONVI u ON u.Id = p.DonViId
        WHERE p.Thang = @t1 ORDER BY p.TongPhi DESC;
        -- đơn vị có dùng trong tháng nhưng chưa gán gói / miễn phí → cần admin gán
        SELECT u.Id AS DonViId, LTRIM(RTRIM(u.TenGoi)) AS TenDonVi, SUM(CASE WHEN n.MaChiSo = 'LUOT_API' THEN n.GiaTri ELSE 0 END) AS LuotDung
        FROM dbo.HT_DONVI_SUDUNG_NGAY n JOIN dbo.DM_DONVI u ON u.Id = n.DonViId
        WHERE n.Ngay BETWEEN @t1 AND EOMONTH(@t1) AND NOT EXISTS (SELECT 1 FROM dbo.HT_DONVI_GOI_DANGKY d WHERE d.DonViId = u.Id)
        GROUP BY u.Id, u.TenGoi HAVING SUM(CASE WHEN n.MaChiSo = 'LUOT_API' THEN n.GiaTri ELSE 0 END) > 0;
        SELECT d.DonViId, LTRIM(RTRIM(u.TenGoi)) AS TenDonVi FROM dbo.HT_DONVI_GOI_DANGKY d JOIN dbo.DM_DONVI u ON u.Id = d.DonViId WHERE d.MienPhi = 1;
        SELECT @t1 AS Thang, (SELECT MAX(Ngay) FROM dbo.HT_DONVI_SUDUNG_CHOT) AS SoDoDenNgay;
        RETURN;
    END

    IF @Lenh = 'DIEUCHINH'
    BEGIN
        DECLARE @dcTien DECIMAL(19,0) = TRY_CONVERT(DECIMAL(19,0), JSON_VALUE(@DuLieu, '$.SoTien'));
        IF @dvJ IS NULL OR @dcTien IS NULL BEGIN; THROW 51916, N'Thiếu đơn vị hoặc số tiền điều chỉnh.', 1; END
        IF @lyDo IS NULL AND @dcTien <> 0 BEGIN; THROW 51917, N'Nhập lý do điều chỉnh.', 1; END
        DECLARE @dcCu DECIMAL(19,0), @dcTT TINYINT;
        SELECT @dcCu = DieuChinh, @dcTT = TrangThai FROM dbo.HT_DONVI_PHI_THANG WHERE Thang = @t1 AND DonViId = @dvJ;
        IF @dcTT IS NULL BEGIN; THROW 51918, N'Chưa có dòng phí tháng này — bấm «Tính phí» trước.', 1; END
        IF @dcTT <> 0 BEGIN; THROW 51919, N'Phí đã trình / đã duyệt — không sửa được (ceo trả lại / mở khoá trước).', 1; END
        BEGIN TRAN;
            UPDATE dbo.HT_DONVI_PHI_THANG SET DieuChinh = @dcTien, LyDoDieuChinh = @lyDo, TongPhi = PhiGoi + PhuPhiTK + PhuPhiTep + PhuPhiAi + @dcTien
            WHERE Thang = @t1 AND DonViId = @dvJ;
            INSERT dbo.HT_DONVI_PHI_LS (Loai, DonViId, Thang, HanhDong, NoiDung, LyDo, Nguoi)
            VALUES ('PHI', @dvJ, @t1, N'Điều chỉnh', CONCAT(N'{"Truoc":', ISNULL(@dcCu, 0), N',"Sau":', @dcTien, N'}'), @lyDo, @Nguoi);
        COMMIT;
        SELECT @dvJ AS DonViId; RETURN;
    END

    IF @Lenh IN ('TRINH', 'TRALAI', 'DUYET', 'MOKHOA')
    BEGIN
        -- áp cho một đơn vị (@DonViId / $.DonViId) hoặc cả tháng
        DECLARE @tu TINYINT = CASE @Lenh WHEN 'TRINH' THEN 0 WHEN 'TRALAI' THEN 1 WHEN 'DUYET' THEN 1 ELSE 2 END,
                @den TINYINT = CASE @Lenh WHEN 'TRINH' THEN 1 WHEN 'TRALAI' THEN 0 WHEN 'DUYET' THEN 2 ELSE 0 END;
        IF @Lenh IN ('TRALAI', 'MOKHOA') AND @lyDo IS NULL BEGIN; THROW 51920, N'Nhập lý do.', 1; END
        DECLARE @doi TABLE (DonViId UNIQUEIDENTIFIER);
        BEGIN TRAN;
            UPDATE dbo.HT_DONVI_PHI_THANG
            SET TrangThai = @den,
                NguoiTrinh = CASE WHEN @Lenh = 'TRINH' THEN @Nguoi ELSE NguoiTrinh END, NgayTrinh = CASE WHEN @Lenh = 'TRINH' THEN GETDATE() ELSE NgayTrinh END,
                NguoiDuyet = CASE WHEN @Lenh = 'DUYET' THEN @Nguoi WHEN @den = 0 THEN NULL ELSE NguoiDuyet END,
                NgayDuyet  = CASE WHEN @Lenh = 'DUYET' THEN GETDATE() WHEN @den = 0 THEN NULL ELSE NgayDuyet END
            OUTPUT inserted.DonViId INTO @doi
            WHERE Thang = @t1 AND TrangThai = @tu AND (@dvJ IS NULL OR DonViId = @dvJ);
            INSERT dbo.HT_DONVI_PHI_LS (Loai, DonViId, Thang, HanhDong, NoiDung, LyDo, Nguoi)
            SELECT 'PHI', d.DonViId, @t1, CASE @Lenh WHEN 'TRINH' THEN N'Trình duyệt' WHEN 'TRALAI' THEN N'Trả lại' WHEN 'DUYET' THEN N'Duyệt' ELSE N'Mở khoá' END,
                   (SELECT p.TongPhi FROM dbo.HT_DONVI_PHI_THANG p WHERE p.Thang = @t1 AND p.DonViId = d.DonViId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @lyDo, @Nguoi
            FROM @doi d;
        COMMIT;
        IF NOT EXISTS (SELECT 1 FROM @doi) BEGIN; THROW 51921, N'Không có dòng phí nào ở trạng thái phù hợp.', 1; END

        /* chuông: trình → người có quyền Duyệt; trả lại / duyệt / mở khoá → người đã trình */
        IF OBJECT_ID('dbo.sp_HT_Nhac_Gui') IS NOT NULL
        BEGIN
            CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo VARCHAR(20), Khoa NVARCHAR(300));
            DECLARE @soDv INT = (SELECT COUNT(*) FROM @doi), @tong DECIMAL(19,0) = (SELECT SUM(p.TongPhi) FROM dbo.HT_DONVI_PHI_THANG p JOIN @doi d ON d.DonViId = p.DonViId WHERE p.Thang = @t1);
            DECLARE @nd NVARCHAR(MAX) = N'Phí sử dụng tháng ' + CONVERT(VARCHAR(7), @t1, 126) + N': ' + CAST(@soDv AS NVARCHAR(10)) + N' đơn vị, tổng ' + FORMAT(@tong, 'N0', 'vi-VN') + N' đ'
                                      + ISNULL(N'. Lý do: ' + @lyDo, N'') + N'.';
            IF @Lenh = 'TRINH'
                INSERT #NhacGui SELECT DISTINCT q.TaiKhoanId, N'Chờ duyệt phí sử dụng theo đơn vị', @nd, N'/CauHinhHeThong/DonViSuDung#phi', 'info',
                       N'DVPHI|TRINH|' + CONVERT(VARCHAR(7), @t1, 126) + N'|' + CONVERT(VARCHAR(19), GETDATE(), 126)
                FROM dbo.fn_HT_QuyenHieuLuc_Bang(NULL) q WHERE q.ControllerName = 'cauhinhhethong_donviphicontroller' AND q.Ma & 16 = 16;
            ELSE
                INSERT #NhacGui SELECT DISTINCT t.Id, CASE @Lenh WHEN 'DUYET' THEN N'Đã duyệt phí sử dụng theo đơn vị' WHEN 'TRALAI' THEN N'Phí sử dụng bị trả lại' ELSE N'Phí sử dụng đã mở khoá' END,
                       @nd, N'/CauHinhHeThong/DonViSuDung#phi', CASE WHEN @Lenh = 'DUYET' THEN 'info' ELSE 'warn' END,
                       N'DVPHI|' + @Lenh + N'|' + CONVERT(VARCHAR(7), @t1, 126) + N'|' + CONVERT(VARCHAR(19), GETDATE(), 126)
                FROM dbo.HT_DONVI_PHI_THANG p JOIN @doi d ON d.DonViId = p.DonViId JOIN dbo.TAIKHOAN t ON t.UserName = p.NguoiTrinh
                WHERE p.Thang = @t1 AND p.NguoiTrinh IS NOT NULL AND p.NguoiTrinh <> ISNULL(@Nguoi, N'');
            IF EXISTS (SELECT 1 FROM #NhacGui) EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'donviphi', @iLoaiNhac = N'NHAC';
            DROP TABLE #NhacGui;
        END
        SELECT COUNT(*) AS SoDong FROM @doi; RETURN;
    END

    IF @Lenh = 'LS'
    BEGIN
        SELECT TOP 300 l.Id, l.Loai, l.DonViId, LTRIM(RTRIM(u.TenGoi)) AS TenDonVi, l.Thang, l.HanhDong, l.NoiDung, l.LyDo, l.Nguoi, l.Luc
        FROM dbo.HT_DONVI_PHI_LS l LEFT JOIN dbo.DM_DONVI u ON u.Id = l.DonViId
        WHERE @Thang IS NULL OR l.Thang = @t1 OR l.Thang IS NULL
        ORDER BY l.Id DESC;
        RETURN;
    END

    /* ---------- màn «của đơn vị mình» (chỉ đọc): đơn vị = đơn vị đang chọn của @Nguoi ---------- */
    IF @Lenh = 'CUATOI'
    BEGIN
        DECLARE @dvT UNIQUEIDENTIFIER;
        SELECT TOP 1 @dvT = d.DonViId FROM dbo.TAIKHOAN t JOIN dbo.TAIKHOAN_DONVI d ON d.TaiKhoanId = t.Id AND d.IsDangChon = 1 AND d.IsActived = 1
        WHERE t.UserName = @Nguoi AND ISNULL(t.IsDeleted, 0) = 0;
        IF @dvT IS NULL SELECT TOP 1 @dvT = t.DonViId FROM dbo.TAIKHOAN t WHERE t.UserName = @Nguoi AND ISNULL(t.IsDeleted, 0) = 0;
        IF @dvT IS NULL BEGIN; THROW 51922, N'Tài khoản chưa thuộc đơn vị nào.', 1; END
        DECLARE @c1 DATE = DATEFROMPARTS(YEAR(@homNay), MONTH(@homNay), 1), @c0 DATE = DATEADD(MONTH, -11, DATEFROMPARTS(YEAR(@homNay), MONTH(@homNay), 1));
        -- 1. đơn vị + gói
        SELECT u.Id AS DonViId, LTRIM(RTRIM(u.TenGoi)) AS TenDonVi, d.MienPhi, d.TuNgay, g.Ten AS TenGoi, g.PhiThang, g.SoTK, g.TepGB, g.AiLuot, g.DonGiaTK, g.DonGiaGB, g.DonGiaAi,
               (SELECT MAX(Ngay) FROM dbo.HT_DONVI_SUDUNG_CHOT) AS SoDoDenNgay
        FROM dbo.DM_DONVI u LEFT JOIN dbo.HT_DONVI_GOI_DANGKY d ON d.DonViId = u.Id LEFT JOIN dbo.HT_DONVI_GOI g ON g.Id = d.GoiId WHERE u.Id = @dvT;
        -- 2. số đo 12 tháng (cuối tháng cho số tích luỹ, cộng cho số lượt) + người dùng thật trong tháng
        SELECT CONVERT(VARCHAR(7), DATEFROMPARTS(YEAR(n.Ngay), MONTH(n.Ngay), 1), 126) AS Thang, n.MaChiSo,
               CASE WHEN n.MaChiSo IN ('TK_HOATDONG', 'TEP_MB', 'HOSO_NS', 'DUAN') THEN MAX(CASE WHEN n.Ngay = x.NgayCuoi THEN n.GiaTri END) ELSE SUM(n.GiaTri) END AS GiaTri
        FROM dbo.HT_DONVI_SUDUNG_NGAY n
        CROSS APPLY (SELECT MAX(m.Ngay) AS NgayCuoi FROM dbo.HT_DONVI_SUDUNG_NGAY m WHERE m.DonViId = n.DonViId AND m.MaChiSo = n.MaChiSo
                                                     AND m.Ngay >= DATEFROMPARTS(YEAR(n.Ngay), MONTH(n.Ngay), 1) AND m.Ngay <= EOMONTH(n.Ngay)) x
        WHERE n.DonViId = @dvT AND n.Ngay >= @c0 AND n.MaChiSo IN ('TK_HOATDONG', 'TEP_MB', 'LUOT_API', 'LUOT_MO_MAN', 'AI_LUOT', 'TELEGRAM_TIN', 'ZALO_TIN', 'HOSO_NS', 'DUAN')
        GROUP BY DATEFROMPARTS(YEAR(n.Ngay), MONTH(n.Ngay), 1), n.MaChiSo
        UNION ALL
        SELECT CONVERT(VARCHAR(7), DATEFROMPARTS(YEAR(Ngay), MONTH(Ngay), 1), 126), 'NGUOI_THANG', COUNT(DISTINCT UserName)
        FROM dbo.HT_DONVI_SUDUNG_NGUOI WHERE DonViId = @dvT AND Ngay >= @c0 GROUP BY DATEFROMPARTS(YEAR(Ngay), MONTH(Ngay), 1);
        -- 3. phí các tháng đã duyệt + tạm tính tháng này
        SELECT p.Thang, p.TenGoi, p.PhiGoi, p.PhuPhiTK, p.PhuPhiTep, p.PhuPhiAi, p.DieuChinh, p.LyDoDieuChinh, p.TongPhi, CAST(1 AS BIT) AS DaDuyet,
               p.SoTK, p.TkGoi, p.TepMB, p.TepGoiGB, p.AiLuot, p.AiGoi
        FROM dbo.HT_DONVI_PHI_THANG p WHERE p.DonViId = @dvT AND p.TrangThai = 2 AND p.Thang >= @c0
        UNION ALL
        SELECT f.Thang, f.TenGoi, f.PhiGoi, f.PhuPhiTK, f.PhuPhiTep, f.PhuPhiAi, 0, NULL, f.PhiGoi + f.PhuPhiTK + f.PhuPhiTep + f.PhuPhiAi, CAST(0 AS BIT),
               f.SoTK, f.TkGoi, f.TepMB, f.TepGoiGB, f.AiLuot, f.AiGoi
        FROM dbo.fn_HT_DonVi_Phi_Tinh(@c1) f WHERE f.DonViId = @dvT
          AND NOT EXISTS (SELECT 1 FROM dbo.HT_DONVI_PHI_THANG p WHERE p.DonViId = @dvT AND p.Thang = @c1 AND p.TrangThai = 2)
        ORDER BY 1 DESC;
        -- 4. hạn mức tháng (Đợt 2)
        IF OBJECT_ID('dbo.HT_DONVI_HANMUC') IS NOT NULL
            SELECT MaChiSo, HanMuc, NguongCanhBao FROM dbo.HT_DONVI_HANMUC WHERE DonViId = @dvT;
        ELSE SELECT CAST(NULL AS VARCHAR(30)) AS MaChiSo WHERE 1 = 0;
        RETURN;
    END

    ;THROW 51909, N'Lệnh không hợp lệ (GOI_DS | GOI_LUU | DANGKY_LUU | TINH | DS | DIEUCHINH | TRINH | TRALAI | DUYET | MOKHOA | LS | CUATOI).', 1;
END
GO

/* ---------- chức năng (SYS_MENU) — ngay sau «Sử dụng theo đơn vị» ---------- */
INSERT INTO dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
SELECT 'cauhinhhethong_donviphicontroller', 'cauhinhhethong', 'donvisudung', N'Phí sử dụng theo đơn vị', g.NhomQuyenId, g.Sort + 1, 1, 0, 1, 0, 1, 0, 1, 0
FROM dbo.SYS_MENU g WHERE g.ControllerName = 'cauhinhhethong_donvisudungcontroller'
  AND NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU x WHERE x.ControllerName = 'cauhinhhethong_donviphicontroller');
INSERT INTO dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
SELECT 'cauhinhhethong_donvicuatoicontroller', 'cauhinhhethong', 'donvicuatoi', N'Sử dụng & phí của đơn vị', g.NhomQuyenId, g.Sort + 2, 1, 0, 0, 0, 0, 0, 1, 1
FROM dbo.SYS_MENU g WHERE g.ControllerName = 'cauhinhhethong_donvisudungcontroller'
  AND NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU x WHERE x.ControllerName = 'cauhinhhethong_donvicuatoicontroller');

INSERT dbo.PHANQUYEN (VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT V.Id, c.Ma, 1, 1, 1, 1, 1, 1
FROM dbo.VAITRO V CROSS JOIN (VALUES ('cauhinhhethong_donviphicontroller'), ('cauhinhhethong_donvicuatoicontroller')) c(Ma)
WHERE V.Ma = 'ADMIN_TOANQUYEN' AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN P WHERE P.VaiTroId = V.Id AND P.ControllerName = c.Ma);
INSERT dbo.PHANQUYEN (VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT V.Id, 'cauhinhhethong_donviphicontroller', 1, 0, 1, 0, 0, 0
FROM dbo.VAITRO V WHERE V.Ma = 'KE_TOAN' AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN P WHERE P.VaiTroId = V.Id AND P.ControllerName = 'cauhinhhethong_donviphicontroller');

-- ceo: Xem + Duyệt phí (thêm riêng, admin bỏ được)
UPDATE r SET MaThem = ISNULL(r.MaThem, 0) | 17, NgaySua = GETDATE(), NguoiSua = 'admin'
FROM dbo.HT_QUYEN_RIENG r JOIN dbo.TAIKHOAN t ON t.Id = r.TaiKhoanId
WHERE t.UserName = 'ceo' AND r.ControllerName = 'cauhinhhethong_donviphicontroller' AND ISNULL(r.MaThem, 0) & 17 <> 17;
INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, MaThem, LyDo, NguoiSua, NgaySua)
SELECT t.Id, 'cauhinhhethong_donviphicontroller', 0, 17, N'15/12/2026 Phí sử dụng theo đơn vị — ceo duyệt phí (admin bỏ được)', 'admin', GETDATE()
FROM dbo.TAIKHOAN t WHERE t.UserName = 'ceo' AND ISNULL(t.IsDeleted, 0) = 0
  AND NOT EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG r WHERE r.TaiKhoanId = t.Id AND r.ControllerName = 'cauhinhhethong_donviphicontroller');
-- lãnh đạo CEO đơn vị: Xem màn «của đơn vị mình»
INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, MaThem, LyDo, NguoiSua, NgaySua)
SELECT DISTINCT l.TaiKhoanId, 'cauhinhhethong_donvicuatoicontroller', 0, 1, N'15/12/2026 CEO đơn vị xem sử dụng & phí của đơn vị mình (admin bỏ được)', 'admin', GETDATE()
FROM dbo.HT_DONVI_LANHDAO l WHERE l.VaiTro = 'CEO' AND l.IsActived = 1
  AND NOT EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG r WHERE r.TaiKhoanId = l.TaiKhoanId AND r.ControllerName = 'cauhinhhethong_donvicuatoicontroller');
GO

/* HINOVA (đơn vị chủ nhà): chỉ đo, không tính phí */
IF NOT EXISTS (SELECT 1 FROM dbo.HT_DONVI_GOI_DANGKY WHERE DonViId = '06F58867-F9A1-4F3D-84A9-7C78352ED824')
   AND EXISTS (SELECT 1 FROM dbo.DM_DONVI WHERE Id = '06F58867-F9A1-4F3D-84A9-7C78352ED824')
BEGIN
    INSERT dbo.HT_DONVI_GOI_DANGKY (DonViId, GoiId, MienPhi, TuNgay, GhiChu, NguoiSua) VALUES ('06F58867-F9A1-4F3D-84A9-7C78352ED824', NULL, 1, '2026-01-01', N'Đơn vị chủ nhà — chỉ đo, không tính phí (chủ dự án 15/12)', 'admin');
    INSERT dbo.HT_DONVI_PHI_LS (Loai, DonViId, HanhDong, NoiDung, Nguoi) VALUES ('DANGKY', '06F58867-F9A1-4F3D-84A9-7C78352ED824', N'Miễn phí', N'Đơn vị chủ nhà (script Đợt 3)', 'admin');
END
GO

SELECT (SELECT COUNT(*) FROM dbo.SYS_MENU WHERE ControllerName IN ('cauhinhhethong_donviphicontroller', 'cauhinhhethong_donvicuatoicontroller')) AS ChucNang,
       (SELECT STRING_AGG(UserName, ',') FROM dbo.fn_HT_QuyenHieuLuc_Bang(NULL) WHERE ControllerName = 'cauhinhhethong_donviphicontroller' AND Ma & 16 = 16) AS NguoiDuyet,
       (SELECT STRING_AGG(UserName, ',') FROM dbo.fn_HT_QuyenHieuLuc_Bang(NULL) WHERE ControllerName = 'cauhinhhethong_donviphicontroller' AND Ma & 4 = 4) AS NguoiLap,
       (SELECT STRING_AGG(UserName, ',') FROM dbo.fn_HT_QuyenHieuLuc_Bang(NULL) WHERE ControllerName = 'cauhinhhethong_donvicuatoicontroller' AND Ma & 1 = 1) AS XemCuaDonVi;

/* ===== PHỤC HỒI =====
DELETE FROM dbo.PHANQUYEN     WHERE ControllerName IN ('cauhinhhethong_donviphicontroller', 'cauhinhhethong_donvicuatoicontroller');
DELETE FROM dbo.HT_QUYEN_RIENG WHERE ControllerName IN ('cauhinhhethong_donviphicontroller', 'cauhinhhethong_donvicuatoicontroller');
DELETE FROM dbo.SYS_MENU       WHERE ControllerName IN ('cauhinhhethong_donviphicontroller', 'cauhinhhethong_donvicuatoicontroller');
DROP PROCEDURE IF EXISTS dbo.sp_HT_DonVi_Phi; DROP FUNCTION IF EXISTS dbo.fn_HT_DonVi_Phi_Tinh;
DROP TABLE IF EXISTS dbo.HT_DONVI_PHI_THANG, dbo.HT_DONVI_PHI_LS, dbo.HT_DONVI_GOI_DANGKY, dbo.HT_DONVI_GOI;
*/
