/* =====================================================================================================
   Cấu hình thưởng động — ĐỢT 1 (nền) — 12/12/2026
   Thiết kế: DOCUMENTS/TaiChinh/ThietKe_CauHinhThuong_Dong_12-12.md (chủ dự án «Duyệt theo đề xuất» 12/12)
   - THUONG_KHOA       danh mục khoá tham số + biến đầu vào (danh sách trắng cho biểu thức)
   - THUONG_THAMSO(_LS) giá trị theo cấp DUAN → LOAIDUAN → PHONGBAN → HETHONG, hiệu lực [HieuLucTu, HieuLucDen]
   - THUONG_CONGTHUC(_LS) biểu thức chia quỹ theo cấp + hiệu lực + phiên bản
   - THUONG_CHOT       ảnh chụp bất biến khi chốt (đợt 4 mới ghi)
   - fn_THUONG_ThamSo / fn_THUONG_ThamSo_Bo / fn_THUONG_CongThuc  phân giải
   - sp_THUONG_ThamSo  DOC · BO · DAT · HUY · LS · PHUCHOI
   - sp_THUONG_CongThuc DOC · LUU · DUYET · NGUNG
   - sp_THUONG_Chot    DOC · GHI · MOKHOA
   ĐỢT 1 KHÔNG đổi SP nào đang chạy (chưa SP nghiệp vụ nào đọc các bảng này) → không đổi số liệu.
   Giá trị khởi tạo = đúng số đang chạy (thang điểm DIEMTHANG, DUAN_KHOAN_TYLE, DUAN_QUYTHUONG_CAUHINH, số viết cứng).
   Idempotent: chạy lại không nhân dòng, không đè giá trị đã sửa.
   Mã lỗi 52901–52929.
   ⚠ ĐÃ CÓ ĐỢT 3 (thuong_cauhinh_dong_dot3_12-12.sql): nếu chạy lại tệp này thì PHẢI chạy lại tệp đợt 3 rồi tệp đợt 4 (thuong_cauhinh_dong_dot4_12-12.sql) ngay sau (đợt 3 thay fn_THUONG_ThamSo/_Bo + sp_THUONG_ThamSo; đợt 4 thay sp_THUONG_Chot).
   Đã chạy: DEV 12/12/2026 · PROD 12/12/2026 (chủ dự án «Chạy PROD»; md5 10/10 đối tượng khớp DEV, 41 khoá / 33 giá trị / 4 công thức giống DEV)
   Phục hồi (gỡ hẳn — chỉ khi chưa có dữ liệu dùng thật): khối cuối tệp.
   ===================================================================================================== */
SET NOCOUNT ON;
GO
/* ---------------- 1. Bảng ---------------- */
IF OBJECT_ID('dbo.THUONG_KHOA') IS NULL
CREATE TABLE dbo.THUONG_KHOA (
    Khoa          varchar(60)   NOT NULL CONSTRAINT PK_THUONG_KHOA PRIMARY KEY,
    Nhom          varchar(20)   NOT NULL,          -- QUY | NANGSUAT | VAITRO | CONGTY | CHUYENCAN | DAUVAO
    Ten           nvarchar(200) NOT NULL,
    TenBien       varchar(40)   NULL,              -- tên dùng trong biểu thức (chữ/số, bắt đầu bằng chữ)
    KieuGiaTri    varchar(10)   NOT NULL CONSTRAINT CK_THUONG_KHOA_Kieu CHECK (KieuGiaTri IN ('SO','PHANTRAM','TIEN','NGAY','CHUOI')),
    GiaTriMin     decimal(19,4) NULL,
    GiaTriMax     decimal(19,4) NULL,
    GiaTriChon    nvarchar(200) NULL,              -- CHUOI: danh sách cho phép, phân cách bằng dấu phẩy
    MacDinhAnToan decimal(19,4) NULL,              -- khi không cấp nào có giá trị
    ChoPhepPhamVi varchar(40)   NOT NULL CONSTRAINT DF_THUONG_KHOA_PV DEFAULT 'HETHONG,LOAIDUAN,PHONGBAN,DUAN',
    LaBien        bit           NOT NULL CONSTRAINT DF_THUONG_KHOA_LaBien DEFAULT 1,
    MoTa          nvarchar(1000) NULL,
    NguonCu       nvarchar(300) NULL,              -- nơi số này nằm trước đây
    ThuTu         int           NOT NULL CONSTRAINT DF_THUONG_KHOA_ThuTu DEFAULT 0,
    IsActived     bit           NOT NULL CONSTRAINT DF_THUONG_KHOA_Act DEFAULT 1
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_THUONG_KHOA_TenBien')
    CREATE UNIQUE INDEX UX_THUONG_KHOA_TenBien ON dbo.THUONG_KHOA (TenBien) WHERE TenBien IS NOT NULL;
GO
IF OBJECT_ID('dbo.THUONG_THAMSO') IS NULL
CREATE TABLE dbo.THUONG_THAMSO (
    Id          uniqueidentifier NOT NULL CONSTRAINT DF_THUONG_THAMSO_Id DEFAULT NEWID() CONSTRAINT PK_THUONG_THAMSO PRIMARY KEY NONCLUSTERED,
    Khoa        varchar(60)  NOT NULL CONSTRAINT FK_THUONG_THAMSO_Khoa REFERENCES dbo.THUONG_KHOA(Khoa),
    PhamVi      varchar(10)  NOT NULL CONSTRAINT CK_THUONG_THAMSO_PV CHECK (PhamVi IN ('HETHONG','LOAIDUAN','PHONGBAN','DUAN')),
    PhamViId    uniqueidentifier NOT NULL CONSTRAINT DF_THUONG_THAMSO_PVId DEFAULT '00000000-0000-0000-0000-000000000000',
    GiaTri      decimal(19,4) NULL,
    GiaTriChuoi nvarchar(400) NULL,
    HieuLucTu   date NOT NULL,
    HieuLucDen  date NULL,
    HieuLucDenX AS ISNULL(HieuLucDen, CONVERT(date, '99991231', 112)) PERSISTED,
    TrangThai   tinyint NOT NULL CONSTRAINT DF_THUONG_THAMSO_TT DEFAULT 1,   -- 1 hiệu lực · 0 đã huỷ
    LyDo        nvarchar(500) NOT NULL,
    NguoiTao    varchar(256) NOT NULL,
    NgayTao     datetime NOT NULL CONSTRAINT DF_THUONG_THAMSO_NT DEFAULT GETDATE(),
    NguoiSua    varchar(256) NULL,
    NgaySua     datetime NULL,
    CONSTRAINT CK_THUONG_THAMSO_Khoang CHECK (HieuLucDen IS NULL OR HieuLucDen >= HieuLucTu),
    CONSTRAINT CK_THUONG_THAMSO_HT CHECK ((CASE WHEN PhamVi = 'HETHONG' THEN 1 ELSE 0 END) = (CASE WHEN PhamViId = '00000000-0000-0000-0000-000000000000' THEN 1 ELSE 0 END))
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'CX_THUONG_THAMSO')
    CREATE CLUSTERED INDEX CX_THUONG_THAMSO ON dbo.THUONG_THAMSO (Khoa, PhamVi, PhamViId, HieuLucTu DESC);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_THUONG_THAMSO_Tu')
    CREATE UNIQUE INDEX UX_THUONG_THAMSO_Tu ON dbo.THUONG_THAMSO (Khoa, PhamVi, PhamViId, HieuLucTu) WHERE TrangThai = 1;
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_THUONG_THAMSO_Den')
    CREATE INDEX IX_THUONG_THAMSO_Den ON dbo.THUONG_THAMSO (Khoa, PhamVi, PhamViId, HieuLucDenX) INCLUDE (HieuLucTu, GiaTri, GiaTriChuoi) WHERE TrangThai = 1;
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_THUONG_THAMSO_PhamVi')
    CREATE INDEX IX_THUONG_THAMSO_PhamVi ON dbo.THUONG_THAMSO (PhamViId, PhamVi) INCLUDE (Khoa, HieuLucTu, HieuLucDen) WHERE TrangThai = 1;
GO
IF OBJECT_ID('dbo.THUONG_THAMSO_LS') IS NULL
CREATE TABLE dbo.THUONG_THAMSO_LS (
    Id        bigint IDENTITY(1,1) CONSTRAINT PK_THUONG_THAMSO_LS PRIMARY KEY,
    ThamSoId  uniqueidentifier NOT NULL,
    Lan       uniqueidentifier NOT NULL,
    HanhDong  varchar(10) NOT NULL,           -- DAT | DONG | HUY | PHUCHOI | KHOITAO
    TruocJson nvarchar(max) NULL,             -- NULL = dòng mới tạo trong lần này
    SauJson   nvarchar(max) NULL,
    LyDo      nvarchar(500) NULL,
    Nguoi     varchar(256) NOT NULL,
    Ngay      datetime NOT NULL CONSTRAINT DF_THUONG_THAMSO_LS_N DEFAULT GETDATE()
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_THUONG_THAMSO_LS_Lan')
    CREATE INDEX IX_THUONG_THAMSO_LS_Lan ON dbo.THUONG_THAMSO_LS (Lan) INCLUDE (ThamSoId, HanhDong);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_THUONG_THAMSO_LS_TS')
    CREATE INDEX IX_THUONG_THAMSO_LS_TS ON dbo.THUONG_THAMSO_LS (ThamSoId, Ngay DESC);
GO
IF OBJECT_ID('dbo.THUONG_CONGTHUC') IS NULL
CREATE TABLE dbo.THUONG_CONGTHUC (
    Id           uniqueidentifier NOT NULL CONSTRAINT DF_THUONG_CT_Id DEFAULT NEWID() CONSTRAINT PK_THUONG_CONGTHUC PRIMARY KEY,
    Ma           varchar(40) NOT NULL,          -- CHIA_THUONGNAM · CHIA_DUAN_QUANLY · CHIA_DUAN_THUCHIEN · QUY_DUAN
    Ten          nvarchar(200) NULL,
    PhamVi       varchar(10) NOT NULL CONSTRAINT CK_THUONG_CT_PV CHECK (PhamVi IN ('HETHONG','LOAIDUAN','PHONGBAN','DUAN')),
    PhamViId     uniqueidentifier NOT NULL CONSTRAINT DF_THUONG_CT_PVId DEFAULT '00000000-0000-0000-0000-000000000000',
    PhienBan     int NOT NULL,
    BieuThuc     nvarchar(2000) NOT NULL,
    CachChia     varchar(12) NOT NULL CONSTRAINT CK_THUONG_CT_Chia CHECK (CachChia IN ('TRONGSO','TRUCTIEP')),
    LamTron      int NOT NULL CONSTRAINT DF_THUONG_CT_LT DEFAULT 0,       -- 0 = đồng, 3 = nghìn
    DonLe        bit NOT NULL CONSTRAINT DF_THUONG_CT_DL DEFAULT 0,       -- 1 = dồn phần lẻ làm tròn vào người trọng số lớn nhất (tổng = quỹ)
    LamTronTyLe  int NULL,                                                -- TRONGSO: làm tròn tỷ lệ w/Σw tới n chữ số trước khi nhân quỹ (NULL = không) — thưởng năm cũ = 6
    BienDungJson nvarchar(1000) NOT NULL,       -- ["SoGio","MucPhucTap"] — BE phân tích khi lưu
    CaThuJson    nvarchar(max) NOT NULL,        -- [{"Bien":{...},"KetQua":x}]
    HieuLucTu    date NOT NULL,
    HieuLucDen   date NULL,
    HieuLucDenX  AS ISNULL(HieuLucDen, CONVERT(date, '99991231', 112)) PERSISTED,
    TrangThai    tinyint NOT NULL CONSTRAINT DF_THUONG_CT_TT DEFAULT 0,   -- 0 nháp · 1 hiệu lực · 9 ngừng
    LyDo         nvarchar(500) NOT NULL,
    NguoiTao     varchar(256) NOT NULL,
    NgayTao      datetime NOT NULL CONSTRAINT DF_THUONG_CT_NT DEFAULT GETDATE(),
    NguoiDuyet   varchar(256) NULL,
    NgayDuyet    datetime NULL,
    CONSTRAINT CK_THUONG_CT_Khoang CHECK (HieuLucDen IS NULL OR HieuLucDen >= HieuLucTu),
    CONSTRAINT CK_THUONG_CT_HT CHECK ((CASE WHEN PhamVi = 'HETHONG' THEN 1 ELSE 0 END) = (CASE WHEN PhamViId = '00000000-0000-0000-0000-000000000000' THEN 1 ELSE 0 END))
);
GO
IF COL_LENGTH('dbo.THUONG_CONGTHUC', 'LamTronTyLe') IS NULL ALTER TABLE dbo.THUONG_CONGTHUC ADD LamTronTyLe int NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_THUONG_CONGTHUC')
    CREATE UNIQUE INDEX UX_THUONG_CONGTHUC ON dbo.THUONG_CONGTHUC (Ma, PhamVi, PhamViId, PhienBan);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_THUONG_CONGTHUC_HL')
    CREATE INDEX IX_THUONG_CONGTHUC_HL ON dbo.THUONG_CONGTHUC (Ma, PhamVi, PhamViId, HieuLucTu DESC) INCLUDE (HieuLucDenX, BieuThuc, CachChia, LamTron, DonLe) WHERE TrangThai = 1;
GO
IF OBJECT_ID('dbo.THUONG_CONGTHUC_LS') IS NULL
CREATE TABLE dbo.THUONG_CONGTHUC_LS (
    Id         bigint IDENTITY(1,1) CONSTRAINT PK_THUONG_CONGTHUC_LS PRIMARY KEY,
    CongThucId uniqueidentifier NOT NULL,
    HanhDong   varchar(10) NOT NULL,          -- LUU | DUYET | DONG | NGUNG | KHOITAO
    TruocJson  nvarchar(max) NULL, SauJson nvarchar(max) NULL,
    LyDo nvarchar(500) NULL, Nguoi varchar(256) NOT NULL,
    Ngay datetime NOT NULL CONSTRAINT DF_THUONG_CONGTHUC_LS_N DEFAULT GETDATE()
);
GO
IF OBJECT_ID('dbo.THUONG_CHOT') IS NULL
CREATE TABLE dbo.THUONG_CHOT (
    Id           uniqueidentifier NOT NULL CONSTRAINT DF_THUONG_CHOT_Id DEFAULT NEWID() CONSTRAINT PK_THUONG_CHOT PRIMARY KEY,
    Loai         varchar(20) NOT NULL,          -- THUONGNAM | CHITHUONG_DUAN | PHANPHOI_CONGTY
    Nam          int NOT NULL,
    Ky           varchar(4) NULL,
    DuAnId       uniqueidentifier NULL,
    NguonId      uniqueidentifier NULL,
    LanChot      int NOT NULL,
    TuNgay       date NOT NULL,                 -- khoảng kỳ được chốt (chặn sửa tham số giao khoảng này)
    DenNgay      date NOT NULL,
    NgayTinh     date NOT NULL,                 -- ngày T dùng để phân giải tham số
    ThamSoJson   nvarchar(max) NOT NULL,
    CongThucJson nvarchar(max) NOT NULL,
    DauVaoJson   nvarchar(max) NOT NULL,
    KetQuaJson   nvarchar(max) NOT NULL,
    TongTien     decimal(18,0) NOT NULL,
    BamSha256    varbinary(32) NOT NULL,
    TrangThai    tinyint NOT NULL CONSTRAINT DF_THUONG_CHOT_TT DEFAULT 1,   -- 1 hiệu lực · 2 đã bị thay bằng lần chốt sau
    NguoiChot    varchar(256) NOT NULL,
    NgayChot     datetime NOT NULL CONSTRAINT DF_THUONG_CHOT_NC DEFAULT GETDATE(),
    LyDoMoKhoa   nvarchar(500) NULL, NguoiMoKhoa varchar(256) NULL, NgayMoKhoa datetime NULL
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_THUONG_CHOT')
    CREATE UNIQUE INDEX UX_THUONG_CHOT ON dbo.THUONG_CHOT (Loai, Nam, Ky, DuAnId, LanChot);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_THUONG_CHOT_HL')
    CREATE INDEX IX_THUONG_CHOT_HL ON dbo.THUONG_CHOT (TuNgay, DenNgay) INCLUDE (Loai, Nam, Ky, DuAnId) WHERE TrangThai = 1;
GO
/* ---------------- 2. Trigger: chống chồng khoảng + bất biến ảnh chụp ---------------- */
CREATE OR ALTER TRIGGER dbo.trg_THUONG_THAMSO_KhongChong ON dbo.THUONG_THAMSO AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.THUONG_THAMSO t
                 ON t.Khoa = i.Khoa AND t.PhamVi = i.PhamVi AND t.PhamViId = i.PhamViId AND t.Id <> i.Id
                WHERE i.TrangThai = 1 AND t.TrangThai = 1 AND t.HieuLucTu <= i.HieuLucDenX AND i.HieuLucTu <= t.HieuLucDenX)
        THROW 52901, N'Khoảng hiệu lực bị chồng với một giá trị khác cùng khoá và cùng phạm vi.', 1;
END
GO
CREATE OR ALTER TRIGGER dbo.trg_THUONG_CONGTHUC_KhongChong ON dbo.THUONG_CONGTHUC AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.THUONG_CONGTHUC t
                 ON t.Ma = i.Ma AND t.PhamVi = i.PhamVi AND t.PhamViId = i.PhamViId AND t.Id <> i.Id
                WHERE i.TrangThai = 1 AND t.TrangThai = 1 AND t.HieuLucTu <= i.HieuLucDenX AND i.HieuLucTu <= t.HieuLucDenX)
        THROW 52903, N'Khoảng hiệu lực công thức bị chồng với một phiên bản khác cùng mã và cùng phạm vi.', 1;
END
GO
CREATE OR ALTER TRIGGER dbo.trg_THUONG_CHOT_BatBien ON dbo.THUONG_CHOT INSTEAD OF UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) THROW 52910, N'Ảnh chụp chốt thưởng không được xoá.', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.Id = i.Id
                WHERE i.Loai <> d.Loai OR i.Nam <> d.Nam OR ISNULL(i.Ky,'') <> ISNULL(d.Ky,'')
                   OR ISNULL(i.DuAnId, '00000000-0000-0000-0000-000000000000') <> ISNULL(d.DuAnId, '00000000-0000-0000-0000-000000000000')
                   OR ISNULL(i.NguonId, '00000000-0000-0000-0000-000000000000') <> ISNULL(d.NguonId, '00000000-0000-0000-0000-000000000000')
                   OR i.LanChot <> d.LanChot OR i.TuNgay <> d.TuNgay OR i.DenNgay <> d.DenNgay OR i.NgayTinh <> d.NgayTinh
                   OR i.ThamSoJson <> d.ThamSoJson OR i.CongThucJson <> d.CongThucJson OR i.DauVaoJson <> d.DauVaoJson OR i.KetQuaJson <> d.KetQuaJson
                   OR i.TongTien <> d.TongTien OR i.BamSha256 <> d.BamSha256 OR i.NguoiChot <> d.NguoiChot OR i.NgayChot <> d.NgayChot
                   OR NOT (d.TrangThai = i.TrangThai OR (d.TrangThai = 1 AND i.TrangThai = 2)))
        THROW 52910, N'Ảnh chụp chốt thưởng là bất biến — chỉ được đánh dấu «đã thay bằng lần chốt sau» khi mở khoá.', 1;
    UPDATE c SET TrangThai = i.TrangThai, LyDoMoKhoa = i.LyDoMoKhoa, NguoiMoKhoa = i.NguoiMoKhoa, NgayMoKhoa = i.NgayMoKhoa
    FROM dbo.THUONG_CHOT c JOIN inserted i ON i.Id = c.Id;
END
GO
/* ---------------- 3. Phân giải ---------------- */
/* Giá trị một khoá tại ngày @Ngay cho dự án @DuAnId (NULL = chỉ cấp hệ thống).
   Thứ tự (chủ dự án 12/12): DUAN → LOAIDUAN → PHONGBAN (đơn vị chủ trì DUAN_QUANLYDUAN.DonViId) → HETHONG → MacDinhAnToan.
   Luôn trả 1 dòng nếu khoá tồn tại (Nguon = 'MACDINH' khi không cấp nào có). */
CREATE OR ALTER FUNCTION dbo.fn_THUONG_ThamSo (@Khoa varchar(60), @Ngay date, @DuAnId uniqueidentifier)
RETURNS TABLE AS RETURN
WITH da AS (SELECT TOP (1) LoaiDuAnId, DonViId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId),
ung AS (
    SELECT t.Id, t.GiaTri, t.GiaTriChuoi, t.PhamVi, t.PhamViId, t.HieuLucTu, t.HieuLucDen,
           CASE t.PhamVi WHEN 'DUAN' THEN 1 WHEN 'LOAIDUAN' THEN 2 WHEN 'PHONGBAN' THEN 3 ELSE 4 END CapUuTien
    FROM dbo.THUONG_THAMSO t
    WHERE t.Khoa = @Khoa AND t.TrangThai = 1 AND t.HieuLucTu <= @Ngay AND t.HieuLucDenX >= @Ngay
      AND (   t.PhamVi = 'HETHONG'
           OR (t.PhamVi = 'DUAN'     AND t.PhamViId = @DuAnId)
           OR (t.PhamVi = 'LOAIDUAN' AND t.PhamViId = (SELECT LoaiDuAnId FROM da))
           OR (t.PhamVi = 'PHONGBAN' AND t.PhamViId = (SELECT DonViId FROM da))))
SELECT TOP (1) k.Khoa, k.TenBien, k.KieuGiaTri,
       CASE WHEN u.Id IS NULL THEN k.MacDinhAnToan ELSE u.GiaTri END GiaTri,
       u.GiaTriChuoi, ISNULL(u.PhamVi, 'MACDINH') Nguon, u.PhamViId, u.Id ThamSoId, u.HieuLucTu, u.HieuLucDen
FROM dbo.THUONG_KHOA k LEFT JOIN ung u ON 1 = 1
WHERE k.Khoa = @Khoa
ORDER BY ISNULL(u.CapUuTien, 9);
GO
/* Cả bộ khoá (đang dùng) tại ngày @Ngay cho dự án @DuAnId — cho màn cấu hình, bộ tính và ảnh chụp. */
CREATE OR ALTER FUNCTION dbo.fn_THUONG_ThamSo_Bo (@Ngay date, @DuAnId uniqueidentifier)
RETURNS TABLE AS RETURN
WITH da AS (SELECT TOP (1) LoaiDuAnId, DonViId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId),
ung AS (
    SELECT t.Khoa, t.Id, t.GiaTri, t.GiaTriChuoi, t.PhamVi, t.PhamViId, t.HieuLucTu, t.HieuLucDen,
           ROW_NUMBER() OVER (PARTITION BY t.Khoa ORDER BY CASE t.PhamVi WHEN 'DUAN' THEN 1 WHEN 'LOAIDUAN' THEN 2 WHEN 'PHONGBAN' THEN 3 ELSE 4 END) rn
    FROM dbo.THUONG_THAMSO t
    WHERE t.TrangThai = 1 AND t.HieuLucTu <= @Ngay AND t.HieuLucDenX >= @Ngay
      AND (   t.PhamVi = 'HETHONG'
           OR (t.PhamVi = 'DUAN'     AND t.PhamViId = @DuAnId)
           OR (t.PhamVi = 'LOAIDUAN' AND t.PhamViId = (SELECT LoaiDuAnId FROM da))
           OR (t.PhamVi = 'PHONGBAN' AND t.PhamViId = (SELECT DonViId FROM da))))
SELECT k.Khoa, k.Nhom, k.Ten, k.TenBien, k.KieuGiaTri, k.ThuTu,
       CASE WHEN u.Id IS NULL THEN k.MacDinhAnToan ELSE u.GiaTri END GiaTri,
       u.GiaTriChuoi, ISNULL(u.PhamVi, 'MACDINH') Nguon, u.PhamViId, u.Id ThamSoId, u.HieuLucTu, u.HieuLucDen
FROM dbo.THUONG_KHOA k LEFT JOIN ung u ON u.Khoa = k.Khoa AND u.rn = 1
WHERE k.IsActived = 1 AND k.Nhom <> 'DAUVAO';
GO
/* Công thức hiệu lực của mã @Ma tại @Ngay cho dự án @DuAnId (cùng thứ tự cấp). */
CREATE OR ALTER FUNCTION dbo.fn_THUONG_CongThuc (@Ma varchar(40), @Ngay date, @DuAnId uniqueidentifier)
RETURNS TABLE AS RETURN
WITH da AS (SELECT TOP (1) LoaiDuAnId, DonViId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId)
SELECT TOP (1) c.Id, c.Ma, c.Ten, c.PhamVi Nguon, c.PhamViId, c.PhienBan, c.BieuThuc, c.CachChia, c.LamTron, c.DonLe, c.LamTronTyLe, c.BienDungJson, c.HieuLucTu, c.HieuLucDen
FROM dbo.THUONG_CONGTHUC c
WHERE c.Ma = @Ma AND c.TrangThai = 1 AND c.HieuLucTu <= @Ngay AND c.HieuLucDenX >= @Ngay
  AND (   c.PhamVi = 'HETHONG'
       OR (c.PhamVi = 'DUAN'     AND c.PhamViId = @DuAnId)
       OR (c.PhamVi = 'LOAIDUAN' AND c.PhamViId = (SELECT LoaiDuAnId FROM da))
       OR (c.PhamVi = 'PHONGBAN' AND c.PhamViId = (SELECT DonViId FROM da)))
ORDER BY CASE c.PhamVi WHEN 'DUAN' THEN 1 WHEN 'LOAIDUAN' THEN 2 WHEN 'PHONGBAN' THEN 3 ELSE 4 END;
GO
/* Quyền: 0 không · 1 xem · 2 sửa.
   Sửa HETHONG/LOAIDUAN/PHONGBAN: ceo hoặc quyền Duyệt «Điểm đánh giá & KPI».
   Sửa DUAN: thêm kế toán (quyền Duyệt màn Lương — cùng định nghĩa truy thu).
   Xem: những người trên; chủ trì xem được phạm vi dự án mình chủ trì. */
CREATE OR ALTER FUNCTION dbo.fn_THUONG_Quyen (@u varchar(256), @PhamVi varchar(10), @DuAnId uniqueidentifier)
RETURNS tinyint
AS
BEGIN
    IF ISNULL(dbo.fn_HT_LaCeo(@u), 0) = 1 RETURN 2;
    IF (ISNULL(dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'thongtinnhansu_diemdanhgiacontroller'), 0) & 16) = 16 RETURN 2;
    DECLARE @kt bit = CASE WHEN (ISNULL(dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller'), 0) & 16) = 16 THEN 1 ELSE 0 END;
    IF @PhamVi = 'DUAN' AND @kt = 1 RETURN 2;
    IF @kt = 1 RETURN 1;
    IF @PhamVi = 'DUAN' AND @DuAnId IS NOT NULL AND EXISTS (
        SELECT 1 FROM dbo.DUAN_QUANLYDUAN d JOIN dbo.TAIKHOAN t ON t.Id = d.NguoiChuTriId
        WHERE d.Id = @DuAnId AND t.UserName = @u) RETURN 1;
    RETURN 0;
END
GO
/* ---------------- 4. SP tham số ---------------- */
/* @iLenh: DOC {Ngay, DuAnId?, PhamVi?, PhamViId?} · BO {Ngay, DuAnId?} · DAT {Khoa, PhamVi, PhamViId?, GiaTri?, GiaTriChuoi?, HieuLucTu, HieuLucDen?, LyDo}
           HUY {Id, LyDo} · LS {PhamVi?, PhamViId?, Khoa?} · PHUCHOI {Lan, LyDo} */
CREATE OR ALTER PROCEDURE dbo.sp_THUONG_ThamSo
    @iLenh varchar(10), @iJson nvarchar(max) = NULL, @iUserName varchar(256)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF ISJSON(ISNULL(@iJson, N'{}')) = 0 THROW 52920, N'Dữ liệu gửi lên không hợp lệ.', 1;
    SET @iJson = ISNULL(@iJson, N'{}');
    DECLARE @rong uniqueidentifier = '00000000-0000-0000-0000-000000000000';
    DECLARE @Ngay date = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Ngay') AS date), CAST(GETDATE() AS date)),
            @DuAnId uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS uniqueidentifier),
            @PhamVi varchar(10) = UPPER(NULLIF(LTRIM(JSON_VALUE(@iJson, '$.PhamVi')), '')),
            @PhamViId uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.PhamViId') AS uniqueidentifier),
            @LyDo nvarchar(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N'');
    IF @PhamVi = 'HETHONG' OR @PhamVi IS NULL SET @PhamViId = @rong;
    IF @PhamVi = 'DUAN' AND @DuAnId IS NULL SET @DuAnId = @PhamViId;
    DECLARE @q tinyint = dbo.fn_THUONG_Quyen(@iUserName, ISNULL(@PhamVi, CASE WHEN @DuAnId IS NULL THEN 'HETHONG' ELSE 'DUAN' END), @DuAnId);

    IF @iLenh IN ('DOC', 'BO')
    BEGIN
        IF @q = 0 THROW 52921, N'Bạn không có quyền xem chính sách thưởng.', 1;
        SELECT CAST(@q AS int) Quyen, @Ngay Ngay, CAST(@DuAnId AS varchar(36)) DuAnId,
            (SELECT b.Khoa, b.Nhom, b.Ten, b.TenBien, b.KieuGiaTri, b.GiaTri, b.GiaTriChuoi, b.Nguon,
                    CAST(b.PhamViId AS varchar(36)) PhamViId, CAST(b.ThamSoId AS varchar(36)) ThamSoId, b.HieuLucTu, b.HieuLucDen
             FROM dbo.fn_THUONG_ThamSo_Bo(@Ngay, @DuAnId) b ORDER BY b.Nhom, b.ThuTu, b.Khoa FOR JSON PATH) Bo,
            CASE WHEN @iLenh = 'DOC' THEN (
                SELECT k.Khoa, k.Nhom, k.Ten, k.TenBien, k.KieuGiaTri, k.GiaTriMin, k.GiaTriMax, k.GiaTriChon, k.MacDinhAnToan,
                       k.ChoPhepPhamVi, k.LaBien, k.MoTa, k.NguonCu, k.ThuTu
                FROM dbo.THUONG_KHOA k WHERE k.IsActived = 1 ORDER BY k.Nhom, k.ThuTu, k.Khoa FOR JSON PATH) END Khoa,
            CASE WHEN @iLenh = 'DOC' AND @PhamVi IS NOT NULL THEN (
                SELECT CAST(t.Id AS varchar(36)) Id, t.Khoa, t.GiaTri, t.GiaTriChuoi, t.HieuLucTu, t.HieuLucDen, t.LyDo, t.NguoiTao, t.NgayTao,
                       CASE WHEN t.HieuLucTu > @Ngay THEN 1 ELSE 0 END SapToi
                FROM dbo.THUONG_THAMSO t WHERE t.TrangThai = 1 AND t.PhamVi = @PhamVi AND t.PhamViId = ISNULL(@PhamViId, @rong)
                ORDER BY t.Khoa, t.HieuLucTu FOR JSON PATH) END DongPhamVi,
            CASE WHEN @iLenh = 'DOC' THEN (
                SELECT c.Loai, c.Nam, c.Ky, CAST(c.DuAnId AS varchar(36)) DuAnId, c.LanChot, c.TuNgay, c.DenNgay, c.NguoiChot, c.NgayChot
                FROM dbo.THUONG_CHOT c WHERE c.TrangThai = 1 ORDER BY c.NgayChot DESC FOR JSON PATH) END Chot;
        RETURN;
    END

    IF @iLenh = 'LS'
    BEGIN
        IF @q = 0 THROW 52921, N'Bạn không có quyền xem chính sách thưởng.', 1;
        DECLARE @kLs varchar(60) = NULLIF(JSON_VALUE(@iJson, '$.Khoa'), '');
        SELECT (SELECT TOP (300) CAST(l.Lan AS varchar(36)) Lan, l.HanhDong, l.TruocJson, l.SauJson, l.LyDo, l.Nguoi, l.Ngay, t.Khoa, t.PhamVi
                FROM dbo.THUONG_THAMSO_LS l JOIN dbo.THUONG_THAMSO t ON t.Id = l.ThamSoId
                WHERE (@PhamVi IS NULL OR (t.PhamVi = @PhamVi AND t.PhamViId = ISNULL(@PhamViId, @rong))) AND (@kLs IS NULL OR t.Khoa = @kLs)
                ORDER BY l.Ngay DESC, l.Id DESC FOR JSON PATH) LichSu;
        RETURN;
    END

    IF @iLenh NOT IN ('DAT', 'HUY', 'PHUCHOI') THROW 52920, N'Lệnh không hợp lệ.', 1;
    IF @LyDo IS NULL THROW 52922, N'Phải nhập lý do thay đổi.', 1;
    DECLARE @Lan uniqueidentifier = NEWID();

    IF @iLenh = 'DAT'
    BEGIN
        DECLARE @Khoa varchar(60) = JSON_VALUE(@iJson, '$.Khoa'),
                @GiaTri decimal(19,4) = TRY_CAST(JSON_VALUE(@iJson, '$.GiaTri') AS decimal(19,4)),
                @GiaTriChuoi nvarchar(400) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.GiaTriChuoi'))), N''),
                @Tu date = TRY_CAST(JSON_VALUE(@iJson, '$.HieuLucTu') AS date),
                @Den date = TRY_CAST(JSON_VALUE(@iJson, '$.HieuLucDen') AS date);
        IF @PhamVi IS NULL OR @PhamVi NOT IN ('HETHONG','LOAIDUAN','PHONGBAN','DUAN') THROW 52923, N'Phạm vi không hợp lệ.', 1;
        IF @PhamVi <> 'HETHONG' AND (@PhamViId IS NULL OR @PhamViId = @rong) THROW 52923, N'Thiếu dự án / loại dự án / phòng ban.', 1;
        IF dbo.fn_THUONG_Quyen(@iUserName, @PhamVi, @PhamViId) < 2 THROW 52921, N'Bạn không có quyền sửa chính sách thưởng ở phạm vi này.', 1;
        DECLARE @kieu varchar(10), @min decimal(19,4), @max decimal(19,4), @chon nvarchar(200), @cho varchar(40);
        SELECT @kieu = KieuGiaTri, @min = GiaTriMin, @max = GiaTriMax, @chon = GiaTriChon, @cho = ChoPhepPhamVi
        FROM dbo.THUONG_KHOA WHERE Khoa = @Khoa AND IsActived = 1 AND Nhom <> 'DAUVAO';
        IF @kieu IS NULL THROW 52924, N'Khoá tham số không tồn tại hoặc đã ngừng.', 1;
        IF CHARINDEX(',' + @PhamVi + ',', ',' + @cho + ',') = 0 THROW 52924, N'Tham số này không cho đặt riêng ở phạm vi đã chọn.', 1;
        IF @Tu IS NULL THROW 52925, N'Thiếu ngày bắt đầu hiệu lực.', 1;
        IF @Den IS NOT NULL AND @Den < @Tu THROW 52925, N'Ngày kết thúc phải sau ngày bắt đầu.', 1;
        IF @kieu = 'CHUOI'
        BEGIN
            IF @GiaTriChuoi IS NULL THROW 52926, N'Thiếu giá trị.', 1;
            IF @chon IS NOT NULL AND CHARINDEX(',' + @GiaTriChuoi + ',', ',' + REPLACE(@chon, ' ', '') + ',') = 0 THROW 52926, N'Giá trị không nằm trong danh sách cho phép.', 1;
            SET @GiaTri = NULL;
        END
        ELSE
        BEGIN
            IF @GiaTri IS NULL THROW 52926, N'Thiếu giá trị số.', 1;
            IF (@min IS NOT NULL AND @GiaTri < @min) OR (@max IS NOT NULL AND @GiaTri > @max)
            BEGIN
                DECLARE @msg nvarchar(300) = CONCAT(N'Giá trị phải trong khoảng ', ISNULL(FORMAT(@min, 'G29'), N'…'), N' – ', ISNULL(FORMAT(@max, 'G29'), N'…'), N'.');
                THROW 52926, @msg, 1;
            END
            SET @GiaTriChuoi = NULL;
        END
        -- không đổi kỳ đã chốt
        IF EXISTS (SELECT 1 FROM dbo.THUONG_CHOT c WHERE c.TrangThai = 1 AND c.TuNgay <= ISNULL(@Den, '99991231') AND @Tu <= c.DenNgay
                      AND (@PhamVi <> 'DUAN' OR c.DuAnId IS NULL OR c.DuAnId = @PhamViId))
            THROW 52902, N'Khoảng hiệu lực giao với kỳ thưởng đã chốt — chỉ đặt cho kỳ sau, hoặc ceo mở khoá kỳ đó trước.', 1;
        -- dòng tương lai: không cho phủ; còn mở thì tự kết thúc trước dòng tương lai gần nhất
        DECLARE @tuSau date = (SELECT MIN(HieuLucTu) FROM dbo.THUONG_THAMSO WHERE Khoa = @Khoa AND PhamVi = @PhamVi AND PhamViId = @PhamViId AND TrangThai = 1 AND HieuLucTu > @Tu);
        IF @tuSau IS NOT NULL AND @Den IS NOT NULL AND @Den >= @tuSau THROW 52927, N'Khoảng mới phủ lên giá trị đã đặt trước cho kỳ sau — huỷ giá trị đó trước.', 1;
        IF @tuSau IS NOT NULL AND @Den IS NULL SET @Den = DATEADD(day, -1, @tuSau);

        BEGIN TRAN;
        -- cùng ngày bắt đầu → huỷ dòng cũ (sửa giá trị)
        INSERT dbo.THUONG_THAMSO_LS (ThamSoId, Lan, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
        SELECT t.Id, @Lan, 'HUY', (SELECT t.GiaTri, t.GiaTriChuoi, t.HieuLucTu, t.HieuLucDen, t.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               (SELECT t.GiaTri, t.GiaTriChuoi, t.HieuLucTu, t.HieuLucDen, 0 TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @iUserName
        FROM dbo.THUONG_THAMSO t WHERE t.Khoa = @Khoa AND t.PhamVi = @PhamVi AND t.PhamViId = @PhamViId AND t.TrangThai = 1 AND t.HieuLucTu = @Tu;
        UPDATE dbo.THUONG_THAMSO SET TrangThai = 0, NguoiSua = @iUserName, NgaySua = GETDATE()
        WHERE Khoa = @Khoa AND PhamVi = @PhamVi AND PhamViId = @PhamViId AND TrangThai = 1 AND HieuLucTu = @Tu;
        -- dòng trước đang phủ @Tu → kết thúc ở @Tu − 1
        INSERT dbo.THUONG_THAMSO_LS (ThamSoId, Lan, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
        SELECT t.Id, @Lan, 'DONG', (SELECT t.GiaTri, t.GiaTriChuoi, t.HieuLucTu, t.HieuLucDen, t.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               (SELECT t.GiaTri, t.GiaTriChuoi, t.HieuLucTu, DATEADD(day, -1, @Tu) HieuLucDen, t.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @iUserName
        FROM dbo.THUONG_THAMSO t WHERE t.Khoa = @Khoa AND t.PhamVi = @PhamVi AND t.PhamViId = @PhamViId AND t.TrangThai = 1 AND t.HieuLucTu < @Tu AND t.HieuLucDenX >= @Tu;
        UPDATE dbo.THUONG_THAMSO SET HieuLucDen = DATEADD(day, -1, @Tu), NguoiSua = @iUserName, NgaySua = GETDATE()
        WHERE Khoa = @Khoa AND PhamVi = @PhamVi AND PhamViId = @PhamViId AND TrangThai = 1 AND HieuLucTu < @Tu AND HieuLucDenX >= @Tu;
        DECLARE @moi uniqueidentifier = NEWID();
        INSERT dbo.THUONG_THAMSO (Id, Khoa, PhamVi, PhamViId, GiaTri, GiaTriChuoi, HieuLucTu, HieuLucDen, LyDo, NguoiTao)
        VALUES (@moi, @Khoa, @PhamVi, @PhamViId, @GiaTri, @GiaTriChuoi, @Tu, @Den, @LyDo, @iUserName);
        INSERT dbo.THUONG_THAMSO_LS (ThamSoId, Lan, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
        VALUES (@moi, @Lan, 'DAT', NULL, (SELECT @GiaTri GiaTri, @GiaTriChuoi GiaTriChuoi, @Tu HieuLucTu, @Den HieuLucDen, 1 TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @iUserName);
        COMMIT;
        SELECT CAST(@moi AS varchar(36)) Id, CAST(@Lan AS varchar(36)) Lan;
        RETURN;
    END

    IF @iLenh = 'HUY'
    BEGIN
        DECLARE @hId uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS uniqueidentifier);
        DECLARE @hK varchar(60), @hPv varchar(10), @hPvId uniqueidentifier, @hTu date, @hDen date;
        SELECT @hK = Khoa, @hPv = PhamVi, @hPvId = PhamViId, @hTu = HieuLucTu, @hDen = HieuLucDen FROM dbo.THUONG_THAMSO WHERE Id = @hId AND TrangThai = 1;
        IF @hK IS NULL THROW 52928, N'Không tìm thấy giá trị cần huỷ.', 1;
        IF dbo.fn_THUONG_Quyen(@iUserName, @hPv, @hPvId) < 2 THROW 52921, N'Bạn không có quyền sửa chính sách thưởng ở phạm vi này.', 1;
        IF EXISTS (SELECT 1 FROM dbo.THUONG_CHOT c WHERE c.TrangThai = 1 AND c.TuNgay <= ISNULL(@hDen, '99991231') AND @hTu <= c.DenNgay
                      AND (@hPv <> 'DUAN' OR c.DuAnId IS NULL OR c.DuAnId = @hPvId))
            THROW 52902, N'Giá trị này đã dùng cho kỳ thưởng đã chốt — không huỷ được.', 1;
        BEGIN TRAN;
        INSERT dbo.THUONG_THAMSO_LS (ThamSoId, Lan, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
        SELECT t.Id, @Lan, 'HUY', (SELECT t.GiaTri, t.GiaTriChuoi, t.HieuLucTu, t.HieuLucDen, t.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               (SELECT t.GiaTri, t.GiaTriChuoi, t.HieuLucTu, t.HieuLucDen, 0 TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @iUserName
        FROM dbo.THUONG_THAMSO t WHERE t.Id = @hId;
        UPDATE dbo.THUONG_THAMSO SET TrangThai = 0, NguoiSua = @iUserName, NgaySua = GETDATE() WHERE Id = @hId;
        -- dòng liền trước nối dài để không hở khoảng
        INSERT dbo.THUONG_THAMSO_LS (ThamSoId, Lan, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
        SELECT t.Id, @Lan, 'DONG', (SELECT t.GiaTri, t.GiaTriChuoi, t.HieuLucTu, t.HieuLucDen, t.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               (SELECT t.GiaTri, t.GiaTriChuoi, t.HieuLucTu, @hDen HieuLucDen, t.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @iUserName
        FROM dbo.THUONG_THAMSO t WHERE t.Khoa = @hK AND t.PhamVi = @hPv AND t.PhamViId = @hPvId AND t.TrangThai = 1 AND t.HieuLucDen = DATEADD(day, -1, @hTu);
        UPDATE dbo.THUONG_THAMSO SET HieuLucDen = @hDen, NguoiSua = @iUserName, NgaySua = GETDATE()
        WHERE Khoa = @hK AND PhamVi = @hPv AND PhamViId = @hPvId AND TrangThai = 1 AND HieuLucDen = DATEADD(day, -1, @hTu);
        COMMIT;
        SELECT CAST(@Lan AS varchar(36)) Lan;
        RETURN;
    END

    IF @iLenh = 'PHUCHOI'
    BEGIN
        DECLARE @pLan uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.Lan') AS uniqueidentifier);
        IF NOT EXISTS (SELECT 1 FROM dbo.THUONG_THAMSO_LS WHERE Lan = @pLan) THROW 52928, N'Không tìm thấy lần thay đổi.', 1;
        IF EXISTS (SELECT 1 FROM dbo.THUONG_THAMSO_LS l JOIN dbo.THUONG_THAMSO t ON t.Id = l.ThamSoId
                    WHERE l.Lan = @pLan AND dbo.fn_THUONG_Quyen(@iUserName, t.PhamVi, t.PhamViId) < 2)
            THROW 52921, N'Bạn không có quyền sửa chính sách thưởng ở phạm vi này.', 1;
        IF EXISTS (SELECT 1 FROM dbo.THUONG_THAMSO_LS l JOIN dbo.THUONG_THAMSO t ON t.Id = l.ThamSoId JOIN dbo.THUONG_CHOT c ON c.TrangThai = 1
                    WHERE l.Lan = @pLan AND c.TuNgay <= t.HieuLucDenX AND t.HieuLucTu <= c.DenNgay AND (t.PhamVi <> 'DUAN' OR c.DuAnId IS NULL OR c.DuAnId = t.PhamViId))
            THROW 52902, N'Lần thay đổi này chạm kỳ thưởng đã chốt — không phục hồi được.', 1;
        BEGIN TRAN;
        -- trạng thái hiện tại → lịch sử, rồi trả từng dòng về TruocJson (dòng mới tạo trong lần đó → huỷ)
        INSERT dbo.THUONG_THAMSO_LS (ThamSoId, Lan, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
        SELECT t.Id, @Lan, 'PHUCHOI', (SELECT t.GiaTri, t.GiaTriChuoi, t.HieuLucTu, t.HieuLucDen, t.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               ISNULL(x.TruocJson, (SELECT t.GiaTri, t.GiaTriChuoi, t.HieuLucTu, t.HieuLucDen, 0 TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)), @LyDo, @iUserName
        FROM dbo.THUONG_THAMSO t
        JOIN (SELECT ThamSoId, TruocJson, ROW_NUMBER() OVER (PARTITION BY ThamSoId ORDER BY Id) rn FROM dbo.THUONG_THAMSO_LS WHERE Lan = @pLan) x ON x.ThamSoId = t.Id AND x.rn = 1;
        -- huỷ trước (tránh trigger chồng khoảng), rồi khôi phục
        UPDATE t SET TrangThai = 0, NguoiSua = @iUserName, NgaySua = GETDATE()
        FROM dbo.THUONG_THAMSO t JOIN (SELECT ThamSoId, TruocJson, ROW_NUMBER() OVER (PARTITION BY ThamSoId ORDER BY Id) rn FROM dbo.THUONG_THAMSO_LS WHERE Lan = @pLan) x ON x.ThamSoId = t.Id AND x.rn = 1;
        UPDATE t SET GiaTri = TRY_CAST(JSON_VALUE(x.TruocJson, '$.GiaTri') AS decimal(19,4)), GiaTriChuoi = JSON_VALUE(x.TruocJson, '$.GiaTriChuoi'),
                     HieuLucTu = TRY_CAST(JSON_VALUE(x.TruocJson, '$.HieuLucTu') AS date), HieuLucDen = TRY_CAST(JSON_VALUE(x.TruocJson, '$.HieuLucDen') AS date),
                     TrangThai = TRY_CAST(JSON_VALUE(x.TruocJson, '$.TrangThai') AS tinyint)
        FROM dbo.THUONG_THAMSO t JOIN (SELECT ThamSoId, TruocJson, ROW_NUMBER() OVER (PARTITION BY ThamSoId ORDER BY Id) rn FROM dbo.THUONG_THAMSO_LS WHERE Lan = @pLan) x ON x.ThamSoId = t.Id AND x.rn = 1
        WHERE x.TruocJson IS NOT NULL;
        COMMIT;
        SELECT CAST(@Lan AS varchar(36)) Lan;
        RETURN;
    END
END
GO
/* ---------------- 5. SP công thức ---------------- */
/* DOC {Ma?} · LUU {Ma, Ten?, PhamVi, PhamViId?, BieuThuc, CachChia, LamTron?, DonLe?, BienDungJson, CaThuJson, HieuLucTu, LyDo, DaKiem:true}
   DUYET {Id, LyDo?} (ceo; hoặc người có quyền sửa khi chính ceo lập) · NGUNG {Id, LyDo}
   BE kiểm cú pháp + danh sách trắng + ca thử TRƯỚC khi gọi LUU (DaKiem = true); SP kiểm lại các ràng buộc dữ liệu. */
CREATE OR ALTER PROCEDURE dbo.sp_THUONG_CongThuc
    @iLenh varchar(10), @iJson nvarchar(max) = NULL, @iUserName varchar(256)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @iJson = ISNULL(@iJson, N'{}');
    IF ISJSON(@iJson) = 0 THROW 52920, N'Dữ liệu gửi lên không hợp lệ.', 1;
    DECLARE @rong uniqueidentifier = '00000000-0000-0000-0000-000000000000';
    DECLARE @LyDo nvarchar(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N'');

    IF @iLenh = 'DOC'
    BEGIN
        IF dbo.fn_THUONG_Quyen(@iUserName, 'HETHONG', NULL) = 0 THROW 52921, N'Bạn không có quyền xem chính sách thưởng.', 1;
        DECLARE @dMa varchar(40) = NULLIF(JSON_VALUE(@iJson, '$.Ma'), '');
        SELECT (SELECT CAST(c.Id AS varchar(36)) Id, c.Ma, c.Ten, c.PhamVi, CAST(c.PhamViId AS varchar(36)) PhamViId, c.PhienBan, c.BieuThuc, c.CachChia, c.LamTron, c.DonLe, c.LamTronTyLe,
                       JSON_QUERY(c.BienDungJson) BienDung, JSON_QUERY(c.CaThuJson) CaThu, c.HieuLucTu, c.HieuLucDen, c.TrangThai, c.LyDo,
                       c.NguoiTao, c.NgayTao, c.NguoiDuyet, c.NgayDuyet,
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.THUONG_CHOT h WHERE h.CongThucJson LIKE '%' + CAST(c.Id AS varchar(36)) + '%') THEN 1 ELSE 0 END DaDung
                FROM dbo.THUONG_CONGTHUC c WHERE @dMa IS NULL OR c.Ma = @dMa
                ORDER BY c.Ma, c.PhamVi, c.PhienBan DESC FOR JSON PATH) CongThuc,
               (SELECT k.TenBien, k.Ten, k.Nhom, k.KieuGiaTri FROM dbo.THUONG_KHOA k WHERE k.IsActived = 1 AND k.LaBien = 1 AND k.TenBien IS NOT NULL
                ORDER BY CASE WHEN k.Nhom = 'DAUVAO' THEN 0 ELSE 1 END, k.ThuTu FOR JSON PATH) Bien;
        RETURN;
    END

    IF @LyDo IS NULL THROW 52922, N'Phải nhập lý do thay đổi.', 1;

    IF @iLenh = 'LUU'
    BEGIN
        DECLARE @Ma varchar(40) = UPPER(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.Ma')))), @Ten nvarchar(200) = JSON_VALUE(@iJson, '$.Ten'),
                @PhamVi varchar(10) = UPPER(ISNULL(NULLIF(JSON_VALUE(@iJson, '$.PhamVi'), ''), 'HETHONG')),
                @PhamViId uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.PhamViId') AS uniqueidentifier),
                @BieuThuc nvarchar(2000) = LTRIM(RTRIM(JSON_VALUE(@iJson, '$.BieuThuc'))),
                @CachChia varchar(12) = UPPER(JSON_VALUE(@iJson, '$.CachChia')),
                @LamTron int = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.LamTron') AS int), 0),
                @DonLe bit = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.DonLe') AS bit), 0),
                @LamTronTyLe int = TRY_CAST(JSON_VALUE(@iJson, '$.LamTronTyLe') AS int),
                @Bien nvarchar(1000) = JSON_QUERY(@iJson, '$.BienDungJson'),
                @CaThu nvarchar(max) = JSON_QUERY(@iJson, '$.CaThuJson'),
                @Tu date = TRY_CAST(JSON_VALUE(@iJson, '$.HieuLucTu') AS date),
                @DaKiem bit = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.DaKiem') AS bit), 0);
        IF @PhamVi = 'HETHONG' SET @PhamViId = @rong;
        IF @PhamVi NOT IN ('HETHONG','LOAIDUAN','PHONGBAN','DUAN') OR (@PhamVi <> 'HETHONG' AND (@PhamViId IS NULL OR @PhamViId = @rong)) THROW 52923, N'Phạm vi không hợp lệ.', 1;
        IF dbo.fn_THUONG_Quyen(@iUserName, @PhamVi, @PhamViId) < 2 THROW 52921, N'Bạn không có quyền sửa công thức ở phạm vi này.', 1;
        IF @Ma IS NULL OR @Ma LIKE '%[^A-Z0-9_]%' THROW 52929, N'Mã công thức chỉ gồm chữ in, số, gạch dưới.', 1;
        IF @BieuThuc IS NULL OR LEN(@BieuThuc) > 2000 THROW 52929, N'Biểu thức trống hoặc quá dài (tối đa 2.000 ký tự).', 1;
        IF @CachChia NOT IN ('TRONGSO','TRUCTIEP') THROW 52929, N'Cách chia không hợp lệ.', 1;
        IF @LamTron NOT BETWEEN 0 AND 6 THROW 52929, N'Làm tròn từ 0 đến 6 chữ số.', 1;
        IF @DaKiem = 0 OR ISJSON(@Bien) = 0 OR ISJSON(@CaThu) = 0 OR (SELECT COUNT(*) FROM OPENJSON(@CaThu)) = 0
            THROW 52929, N'Công thức phải được kiểm tra (cú pháp, biến cho phép, ít nhất một ca thử đạt) trước khi lưu.', 1;
        IF EXISTS (SELECT 1 FROM OPENJSON(@Bien) b WHERE NOT EXISTS (SELECT 1 FROM dbo.THUONG_KHOA k WHERE k.TenBien = b.value AND k.IsActived = 1 AND k.LaBien = 1))
            THROW 52929, N'Biểu thức dùng biến không nằm trong danh sách cho phép.', 1;
        IF @Tu IS NULL THROW 52925, N'Thiếu ngày bắt đầu hiệu lực.', 1;
        DECLARE @pb int = ISNULL((SELECT MAX(PhienBan) FROM dbo.THUONG_CONGTHUC WHERE Ma = @Ma AND PhamVi = @PhamVi AND PhamViId = @PhamViId), 0) + 1;
        DECLARE @cId uniqueidentifier = NEWID();
        IF @LamTronTyLe IS NOT NULL AND @LamTronTyLe NOT BETWEEN 0 AND 12 THROW 52929, N'Làm tròn tỷ lệ từ 0 đến 12 chữ số.', 1;
        INSERT dbo.THUONG_CONGTHUC (Id, Ma, Ten, PhamVi, PhamViId, PhienBan, BieuThuc, CachChia, LamTron, DonLe, LamTronTyLe, BienDungJson, CaThuJson, HieuLucTu, TrangThai, LyDo, NguoiTao)
        VALUES (@cId, @Ma, @Ten, @PhamVi, @PhamViId, @pb, @BieuThuc, @CachChia, @LamTron, @DonLe, @LamTronTyLe, @Bien, @CaThu, @Tu, 0, @LyDo, @iUserName);
        INSERT dbo.THUONG_CONGTHUC_LS (CongThucId, HanhDong, SauJson, LyDo, Nguoi)
        VALUES (@cId, 'LUU', (SELECT @Ma Ma, @pb PhienBan, @BieuThuc BieuThuc, @CachChia CachChia, @LamTron LamTron, @Tu HieuLucTu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @iUserName);
        SELECT CAST(@cId AS varchar(36)) Id, @pb PhienBan;
        RETURN;
    END

    DECLARE @Id uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS uniqueidentifier);
    DECLARE @cMa varchar(40), @cPv varchar(10), @cPvId uniqueidentifier, @cTu date, @cTT tinyint, @cTao varchar(256);
    SELECT @cMa = Ma, @cPv = PhamVi, @cPvId = PhamViId, @cTu = HieuLucTu, @cTT = TrangThai, @cTao = NguoiTao FROM dbo.THUONG_CONGTHUC WHERE Id = @Id;
    IF @cMa IS NULL THROW 52928, N'Không tìm thấy công thức.', 1;

    IF @iLenh = 'DUYET'
    BEGIN
        IF @cTT <> 0 THROW 52929, N'Chỉ duyệt được công thức đang ở trạng thái nháp.', 1;
        -- người thứ hai: ceo duyệt; ceo tự lập thì tự duyệt được
        IF ISNULL(dbo.fn_HT_LaCeo(@iUserName), 0) = 0 THROW 52921, N'Công thức cần ceo duyệt.', 1;
        IF EXISTS (SELECT 1 FROM dbo.THUONG_CHOT c WHERE c.TrangThai = 1 AND c.DenNgay >= @cTu AND (@cPv <> 'DUAN' OR c.DuAnId IS NULL OR c.DuAnId = @cPvId))
            THROW 52902, N'Ngày hiệu lực giao với kỳ thưởng đã chốt — chọn ngày sau kỳ đã chốt.', 1;
        BEGIN TRAN;
        INSERT dbo.THUONG_CONGTHUC_LS (CongThucId, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
        SELECT c.Id, 'DONG', (SELECT c.HieuLucDen FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), (SELECT DATEADD(day, -1, @cTu) HieuLucDen FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @iUserName
        FROM dbo.THUONG_CONGTHUC c WHERE c.Ma = @cMa AND c.PhamVi = @cPv AND c.PhamViId = @cPvId AND c.TrangThai = 1 AND c.HieuLucTu < @cTu AND c.HieuLucDenX >= @cTu;
        UPDATE dbo.THUONG_CONGTHUC SET HieuLucDen = DATEADD(day, -1, @cTu)
        WHERE Ma = @cMa AND PhamVi = @cPv AND PhamViId = @cPvId AND TrangThai = 1 AND HieuLucTu < @cTu AND HieuLucDenX >= @cTu;
        -- phiên bản đang hiệu lực bắt đầu cùng/ sau ngày đó → ngừng
        UPDATE dbo.THUONG_CONGTHUC SET TrangThai = 9
        WHERE Ma = @cMa AND PhamVi = @cPv AND PhamViId = @cPvId AND TrangThai = 1 AND HieuLucTu >= @cTu;
        UPDATE dbo.THUONG_CONGTHUC SET TrangThai = 1, NguoiDuyet = @iUserName, NgayDuyet = GETDATE() WHERE Id = @Id;
        INSERT dbo.THUONG_CONGTHUC_LS (CongThucId, HanhDong, SauJson, LyDo, Nguoi) VALUES (@Id, 'DUYET', (SELECT 1 TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @iUserName);
        COMMIT;
        SELECT CAST(@Id AS varchar(36)) Id;
        RETURN;
    END

    IF @iLenh = 'NGUNG'
    BEGIN
        IF dbo.fn_THUONG_Quyen(@iUserName, @cPv, @cPvId) < 2 THROW 52921, N'Bạn không có quyền sửa công thức ở phạm vi này.', 1;
        IF @cTT = 1 AND ISNULL(dbo.fn_HT_LaCeo(@iUserName), 0) = 0 THROW 52921, N'Ngừng công thức đang hiệu lực cần ceo.', 1;
        IF @cTT = 1 AND EXISTS (SELECT 1 FROM dbo.THUONG_CHOT c WHERE c.CongThucJson LIKE '%' + CAST(@Id AS varchar(36)) + '%' AND c.TrangThai = 1)
            THROW 52902, N'Công thức đã dùng cho kỳ thưởng đã chốt — duyệt phiên bản mới thay vì ngừng.', 1;
        UPDATE dbo.THUONG_CONGTHUC SET TrangThai = 9 WHERE Id = @Id;
        INSERT dbo.THUONG_CONGTHUC_LS (CongThucId, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
        VALUES (@Id, 'NGUNG', (SELECT @cTT TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), (SELECT 9 TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @iUserName);
        SELECT CAST(@Id AS varchar(36)) Id;
        RETURN;
    END;
    THROW 52920, N'Lệnh không hợp lệ.', 1;
END
GO
/* ---------------- 6. SP ảnh chụp chốt (đợt 4 mới gọi từ các luồng chốt) ---------------- */
/* DOC {Loai?, Nam?, DuAnId?} · GHI {Loai, Nam, Ky?, DuAnId?, NguonId?, TuNgay, DenNgay, NgayTinh, ThamSoJson, CongThucJson, DauVaoJson, KetQuaJson, TongTien}
   MOKHOA {Id, LyDo} (chỉ ceo). GHI do SP nghiệp vụ / BE gọi trong cùng luồng chốt. */
CREATE OR ALTER PROCEDURE dbo.sp_THUONG_Chot
    @iLenh varchar(10), @iJson nvarchar(max) = NULL, @iUserName varchar(256)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @iJson = ISNULL(@iJson, N'{}');
    IF ISJSON(@iJson) = 0 THROW 52920, N'Dữ liệu gửi lên không hợp lệ.', 1;
    DECLARE @Loai varchar(20) = UPPER(JSON_VALUE(@iJson, '$.Loai')), @Nam int = TRY_CAST(JSON_VALUE(@iJson, '$.Nam') AS int),
            @Ky varchar(4) = NULLIF(JSON_VALUE(@iJson, '$.Ky'), ''), @DuAnId uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS uniqueidentifier);
    IF @iLenh = 'DOC'
    BEGIN
        IF dbo.fn_THUONG_Quyen(@iUserName, CASE WHEN @DuAnId IS NULL THEN 'HETHONG' ELSE 'DUAN' END, @DuAnId) = 0 THROW 52921, N'Bạn không có quyền xem chính sách thưởng.', 1;
        SELECT (SELECT CAST(c.Id AS varchar(36)) Id, c.Loai, c.Nam, c.Ky, CAST(c.DuAnId AS varchar(36)) DuAnId, c.LanChot, c.TuNgay, c.DenNgay, c.NgayTinh,
                       JSON_QUERY(c.ThamSoJson) ThamSo, JSON_QUERY(c.CongThucJson) CongThuc, JSON_QUERY(c.KetQuaJson) KetQua, c.TongTien,
                       CONVERT(varchar(64), c.BamSha256, 2) Bam,
                       CASE WHEN c.BamSha256 = HASHBYTES('SHA2_256', CONCAT(c.ThamSoJson, N'|', c.CongThucJson, N'|', c.DauVaoJson, N'|', c.KetQuaJson)) THEN 1 ELSE 0 END BamKhop,
                       c.TrangThai, c.NguoiChot, c.NgayChot, c.LyDoMoKhoa, c.NguoiMoKhoa, c.NgayMoKhoa
                FROM dbo.THUONG_CHOT c
                WHERE (@Loai IS NULL OR c.Loai = @Loai) AND (@Nam IS NULL OR c.Nam = @Nam) AND (@DuAnId IS NULL OR c.DuAnId = @DuAnId)
                ORDER BY c.NgayChot DESC FOR JSON PATH) Chot;
        RETURN;
    END
    IF @iLenh = 'GHI'
    BEGIN
        IF dbo.fn_THUONG_Quyen(@iUserName, CASE WHEN @DuAnId IS NULL THEN 'HETHONG' ELSE 'DUAN' END, @DuAnId) < 2 THROW 52921, N'Bạn không có quyền chốt thưởng.', 1;
        IF @Loai NOT IN ('THUONGNAM','CHITHUONG_DUAN','PHANPHOI_CONGTY') OR @Nam IS NULL THROW 52920, N'Thiếu loại / năm.', 1;
        DECLARE @ts nvarchar(max) = JSON_QUERY(@iJson, '$.ThamSoJson'), @ct nvarchar(max) = JSON_QUERY(@iJson, '$.CongThucJson'),
                @dv nvarchar(max) = JSON_QUERY(@iJson, '$.DauVaoJson'), @kq nvarchar(max) = JSON_QUERY(@iJson, '$.KetQuaJson');
        IF @ts IS NULL OR @ct IS NULL OR @dv IS NULL OR @kq IS NULL THROW 52920, N'Thiếu tham số / công thức / đầu vào / kết quả.', 1;
        IF EXISTS (SELECT 1 FROM dbo.THUONG_CHOT WHERE Loai = @Loai AND Nam = @Nam AND ISNULL(Ky,'') = ISNULL(@Ky,'') AND ISNULL(DuAnId, '00000000-0000-0000-0000-000000000000') = ISNULL(@DuAnId, '00000000-0000-0000-0000-000000000000') AND TrangThai = 1)
            THROW 52911, N'Kỳ này đã chốt — ceo mở khoá trước khi chốt lại.', 1;
        DECLARE @lan int = 1 + ISNULL((SELECT MAX(LanChot) FROM dbo.THUONG_CHOT WHERE Loai = @Loai AND Nam = @Nam AND ISNULL(Ky,'') = ISNULL(@Ky,'') AND ISNULL(DuAnId, '00000000-0000-0000-0000-000000000000') = ISNULL(@DuAnId, '00000000-0000-0000-0000-000000000000')), 0);
        DECLARE @nId uniqueidentifier = NEWID();
        INSERT dbo.THUONG_CHOT (Id, Loai, Nam, Ky, DuAnId, NguonId, LanChot, TuNgay, DenNgay, NgayTinh, ThamSoJson, CongThucJson, DauVaoJson, KetQuaJson, TongTien, BamSha256, NguoiChot)
        VALUES (@nId, @Loai, @Nam, @Ky, @DuAnId, TRY_CAST(JSON_VALUE(@iJson, '$.NguonId') AS uniqueidentifier), @lan,
                ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TuNgay') AS date), DATEFROMPARTS(@Nam, 1, 1)), ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.DenNgay') AS date), DATEFROMPARTS(@Nam, 12, 31)),
                ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.NgayTinh') AS date), DATEFROMPARTS(@Nam, 12, 31)),
                @ts, @ct, @dv, @kq, ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TongTien') AS decimal(18,0)), 0),
                HASHBYTES('SHA2_256', CONCAT(@ts, N'|', @ct, N'|', @dv, N'|', @kq)), @iUserName);
        SELECT CAST(@nId AS varchar(36)) Id, @lan LanChot;
        RETURN;
    END
    IF @iLenh = 'MOKHOA'
    BEGIN
        IF ISNULL(dbo.fn_HT_LaCeo(@iUserName), 0) = 0 THROW 52921, N'Chỉ ceo mở khoá kỳ thưởng đã chốt.', 1;
        DECLARE @mLyDo nvarchar(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N'');
        IF @mLyDo IS NULL THROW 52922, N'Phải nhập lý do mở khoá.', 1;
        UPDATE dbo.THUONG_CHOT SET TrangThai = 2, LyDoMoKhoa = @mLyDo, NguoiMoKhoa = @iUserName, NgayMoKhoa = GETDATE()
        WHERE Id = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS uniqueidentifier) AND TrangThai = 1;
        IF @@ROWCOUNT = 0 THROW 52928, N'Không tìm thấy kỳ đang chốt.', 1;
        RETURN;
    END;
    THROW 52920, N'Lệnh không hợp lệ.', 1;
END
GO
/* ---------------- 7. Danh mục khoá (MERGE theo Khoa — chạy lại cập nhật mô tả, không đổi giá trị) ---------------- */
MERGE dbo.THUONG_KHOA AS d
USING (VALUES
 -- Khoa, Nhom, Ten, TenBien, Kieu, Min, Max, Chon, MacDinhAnToan, ChoPhep, LaBien, MoTa, NguonCu, ThuTu
 ('QUY.TRICH_DUAN_PCT','QUY',N'Tỷ lệ trích quỹ thưởng dự án','TyLeTrich','PHANTRAM',0,100,NULL,10,'HETHONG,LOAIDUAN,PHONGBAN,DUAN',1,N'% trên cơ sở quỹ (thực thu cho chi thưởng dự án; lãi dự án cho thưởng cuối năm)',N'DIEMTHANG $.quy.tyLeTrichMacDinh; ghi đè DUAN_QUYTHUONG_CAUHINH.TyLeTrichRieng',10),
 ('QUY.CO_SO_DUAN','QUY',N'Cơ sở quỹ chi thưởng dự án',NULL,'CHUOI',NULL,NULL,N'THUCTHU,LAILO',NULL,'HETHONG',0,N'THUCTHU = thực thu dự án (đang chạy) · LAILO = lãi dự án',N'sp_DUAN_ChiThuong_ChiTiet (fn_DUAN_ThucThu)',11),
 ('QUY.CO_SO_NAM','QUY',N'Cơ sở quỹ thưởng cuối năm',NULL,'CHUOI',NULL,NULL,N'LAILO',NULL,'HETHONG',0,N'Lãi dự án cả năm, lỗ = 0',N'sp_THUONGNAM_Tinh',12),
 ('QUY.CACH_CHIA_NAM','QUY',N'Cách chia quỹ thưởng cuối năm',NULL,'CHUOI',NULL,NULL,N'DUAN,CHUNG',NULL,'HETHONG',0,N'DUAN = quỹ từng dự án chia theo điểm tích luỹ trong dự án · CHUNG = gộp một quỹ',N'DIEMTHANG $.quy.cachChia',13),
 ('QUY.GIULAI_PCT','QUY',N'Tỷ lệ giữ lại bảo hành / công nợ','TyLeGiuLai','PHANTRAM',0,100,NULL,0,'HETHONG,LOAIDUAN,PHONGBAN,DUAN',1,N'Tắt (0) theo quyết định 12/12 — chức năng giải ngân 2 đợt chưa bật',N'HR_DANHGIA_CAUHINH MACDINH $.quy.baoHanh (chưa dùng)',14),
 ('QUY.GIULAI_NGAY','QUY',N'Số ngày giải ngân phần giữ lại',NULL,'SO',0,3650,NULL,90,'HETHONG,LOAIDUAN,PHONGBAN,DUAN',0,NULL,NULL,15),
 ('QUY.DOT1_PCT','QUY',N'Tỷ lệ giải ngân khi nghiệm thu',NULL,'PHANTRAM',0,100,NULL,100,'HETHONG,LOAIDUAN,PHONGBAN,DUAN',0,NULL,NULL,16),
 ('CONGTY.DUPHONG_THUE_PCT','CONGTY',N'Dự phòng thuế trên doanh thu','TyLeDuPhongThue','PHANTRAM',0,100,NULL,17,'HETHONG',1,N'Sửa ở Tài chính › Tổng quan (màn gốc)',N'DUAN_KHOAN_TYLE (GUID rỗng) + ISNULL(…,17) sp_TC_TongQuan',20),
 ('CONGTY.QUY.DTPT_PCT','CONGTY',N'Quỹ đầu tư phát triển (% lợi nhuận)',NULL,'PHANTRAM',0,100,NULL,9,'HETHONG',0,N'Sửa ở Tài chính › Tổng quan (màn gốc)',N'mặc định sp_TC_TongQuan / TC_TONGQUAN_CAUHINH',21),
 ('CONGTY.QUY.KT_PCT','CONGTY',N'Quỹ khen thưởng (% lợi nhuận)',NULL,'PHANTRAM',0,100,NULL,9,'HETHONG',0,N'Sửa ở Tài chính › Tổng quan (màn gốc)',N'mặc định sp_TC_TongQuan / TC_TONGQUAN_CAUHINH',22),
 ('CONGTY.QUY.PL_PCT','CONGTY',N'Quỹ phúc lợi (% lợi nhuận)',NULL,'PHANTRAM',0,100,NULL,12,'HETHONG',0,N'Sửa ở Tài chính › Tổng quan (màn gốc)',N'mặc định sp_TC_TongQuan / TC_TONGQUAN_CAUHINH',23),
 ('CONGTY.QUY.BGD_PCT','CONGTY',N'Thưởng Ban Giám đốc và NLĐ (% lợi nhuận)',NULL,'PHANTRAM',0,100,NULL,50,'HETHONG',0,N'Trần thưởng năm (Q1). Sửa ở Tài chính › Tổng quan',N'mặc định sp_TC_TongQuan / TC_TONGQUAN_CAUHINH',24),
 ('CONGTY.QUY.CT_PCT','CONGTY',N'Chia cổ tức (% lợi nhuận)',NULL,'PHANTRAM',0,100,NULL,20,'HETHONG',0,N'Sửa ở Tài chính › Tổng quan (màn gốc)',N'mặc định sp_TC_TongQuan / TC_TONGQUAN_CAUHINH',25),
 ('LOAIDUAN.KHOAN_PCT','QUY',N'Tỷ lệ khoán theo loại dự án','TyLeKhoan','PHANTRAM',0,100,NULL,NULL,'LOAIDUAN,DUAN',1,N'Sửa ở Tài chính › Tổng quan (màn gốc)',N'DUAN_KHOAN_TYLE theo LoaiDuAnId',30),
 ('VAITRO.QL.GD_PCT','VAITRO',N'% quản lý gợi ý cho Giám đốc','TyLeQLGiamDoc','PHANTRAM',0,100,NULL,12,'HETHONG,LOAIDUAN,PHONGBAN,DUAN',1,N'Gợi ý khi lập chi thưởng dự án lần đầu',N'viết cứng sp_DUAN_ChiThuong_ChiTiet (12)',40),
 ('VAITRO.QL.CHUTRI_PCT','VAITRO',N'% quản lý gợi ý cho Chủ trì (Leader)','TyLeQLChuTri','PHANTRAM',0,100,NULL,10,'HETHONG,LOAIDUAN,PHONGBAN,DUAN',1,N'Gợi ý khi lập chi thưởng dự án lần đầu',N'viết cứng sp_DUAN_ChiThuong_ChiTiet (10)',41),
 ('VAITRO.PHUCTAP.LAPTRINH','VAITRO',N'Mức phức tạp: lập trình','PhucTapLapTrinh','SO',0,10,NULL,4,'HETHONG,LOAIDUAN,PHONGBAN,DUAN',1,N'Người chưa gán vai trò dự án — đoán theo chức vụ (lập trình / coder / dev)',N'fn_DUAN_MucPhucTapMacDinh',42),
 ('VAITRO.PHUCTAP.KYTHUAT','VAITRO',N'Mức phức tạp: kỹ thuật / kế toán','PhucTapKyThuat','SO',0,10,NULL,4,'HETHONG,LOAIDUAN,PHONGBAN,DUAN',1,NULL,N'fn_DUAN_MucPhucTapMacDinh',43),
 ('VAITRO.PHUCTAP.KIEMTHU','VAITRO',N'Mức phức tạp: kiểm thử','PhucTapKiemThu','SO',0,10,NULL,3,'HETHONG,LOAIDUAN,PHONGBAN,DUAN',1,NULL,N'fn_DUAN_MucPhucTapMacDinh',44),
 ('VAITRO.PHUCTAP.TRIENKHAI','VAITRO',N'Mức phức tạp: triển khai','PhucTapTrienKhai','SO',0,10,NULL,2,'HETHONG,LOAIDUAN,PHONGBAN,DUAN',1,NULL,N'fn_DUAN_MucPhucTapMacDinh',45),
 ('VAITRO.PHUCTAP.KHAC','VAITRO',N'Mức phức tạp: chức vụ khác','PhucTapKhac','SO',0,10,NULL,3,'HETHONG,LOAIDUAN,PHONGBAN,DUAN',1,N'Cũng là mức mặc định khi thêm dòng tay',N'fn_DUAN_MucPhucTapMacDinh + sb-taichinh-duan.js',46),
 ('VAITRO.HESO.MACDINH','VAITRO',N'Hệ số vai trò dự án mặc định','HeSoVaiTroMacDinh','SO',0,10,NULL,1,'HETHONG,LOAIDUAN,PHONGBAN,DUAN',1,N'Vai trò chưa có hệ số riêng',NULL,50),
 ('NANGSUAT.TRONGSO_GIO_PCT','NANGSUAT',N'Trọng số giờ công hiệu suất','TrongSoGio','PHANTRAM',0,100,NULL,100,'HETHONG,LOAIDUAN,PHONGBAN,DUAN',1,N'Chỉ dùng khi công thức mới có dùng biến này',NULL,60),
 ('NANGSUAT.TRONGSO_DIEM_PCT','NANGSUAT',N'Trọng số điểm đánh giá','TrongSoDiem','PHANTRAM',0,100,NULL,0,'HETHONG,LOAIDUAN,PHONGBAN,DUAN',1,NULL,NULL,61),
 ('NANGSUAT.DONGIA_GIO','NANGSUAT',N'Đơn giá thưởng 1 giờ chuẩn','DonGiaGio','TIEN',0,NULL,NULL,0,'HETHONG,LOAIDUAN,PHONGBAN,DUAN',1,N'0 = không thưởng trực tiếp theo giờ',NULL,62),
 ('CHUYENCAN.THUONG','CHUYENCAN',N'Thưởng chuyên cần cả năm','ThuongChuyenCan','TIEN',0,NULL,NULL,0,'HETHONG',1,N'Sửa ở Cấu hình chung › Nhắc nhở chấm công (màn gốc)',N'HT_CAUHINH_CHUNG TRUYTHU_CUOINAM.ThuongChuyenCan',70),
 ('CHUYENCAN.SOTHANG_TOITHIEU','CHUYENCAN',N'Số tháng tối thiểu xét chuyên cần',NULL,'SO',1,12,NULL,6,'HETHONG',0,NULL,N'HT_CAUHINH_CHUNG TRUYTHU_CUOINAM.ChuyenCanSoThangToiThieu',71),
 -- biến đầu vào (không có giá trị cấu hình — bộ tính lấy từ số liệu)
 ('DAUVAO.QUY','DAUVAO',N'Quỹ (đồng)','Quy','TIEN',NULL,NULL,NULL,NULL,'',1,N'Quỹ đang chia',NULL,1),
 ('DAUVAO.COSO','DAUVAO',N'Cơ sở quỹ (thực thu / lãi)','CoSo','TIEN',NULL,NULL,NULL,NULL,'',1,NULL,NULL,2),
 ('DAUVAO.SOGIO','DAUVAO',N'Giờ công trong dự án','SoGio','SO',NULL,NULL,NULL,NULL,'',1,N'fn_DUAN_GioCong_ThongKe',NULL,3),
 ('DAUVAO.GIOQD','DAUVAO',N'Giờ quy đổi KPI (EarnedHours)','GioQD','SO',NULL,NULL,NULL,NULL,'',1,N'HR_DIEMTHANG.ChiTietJson.GioQD',NULL,4),
 ('DAUVAO.DIEMTICHLUY','DAUVAO',N'Điểm tích luỹ','DiemTichLuy','SO',NULL,NULL,NULL,NULL,'',1,N'HR_DIEMTHANG_DUAN',NULL,5),
 ('DAUVAO.DIEMKPI','DAUVAO',N'Điểm KPI bình quân','DiemKPI','SO',NULL,NULL,NULL,NULL,'',1,NULL,NULL,6),
 ('DAUVAO.HESOVAITRO','DAUVAO',N'Hệ số vai trò của người (RoleWeight)','HeSoVaiTro','SO',NULL,NULL,NULL,NULL,'',1,NULL,NULL,7),
 ('DAUVAO.MUCPHUCTAP','DAUVAO',N'Mức phức tạp của người','MucPhucTap','SO',NULL,NULL,NULL,NULL,'',1,NULL,NULL,8),
 ('DAUVAO.TYLEQUANLY','DAUVAO',N'% quản lý của người','TyLeQuanLy','PHANTRAM',NULL,NULL,NULL,NULL,'',1,NULL,NULL,9),
 ('DAUVAO.TYLETRE','DAUVAO',N'% trễ hạn của người','TyLeTre','PHANTRAM',NULL,NULL,NULL,NULL,'',1,NULL,NULL,10),
 ('DAUVAO.SONGAYTRE','DAUVAO',N'Số ngày trễ hạn','SoNgayTre','SO',NULL,NULL,NULL,NULL,'',1,NULL,NULL,11)
) s (Khoa, Nhom, Ten, TenBien, KieuGiaTri, GiaTriMin, GiaTriMax, GiaTriChon, MacDinhAnToan, ChoPhepPhamVi, LaBien, MoTa, NguonCu, ThuTu)
ON d.Khoa = s.Khoa
WHEN MATCHED THEN UPDATE SET Nhom = s.Nhom, Ten = s.Ten, TenBien = s.TenBien, KieuGiaTri = s.KieuGiaTri, GiaTriMin = s.GiaTriMin, GiaTriMax = s.GiaTriMax,
     GiaTriChon = s.GiaTriChon, MacDinhAnToan = s.MacDinhAnToan, ChoPhepPhamVi = s.ChoPhepPhamVi, LaBien = s.LaBien, MoTa = s.MoTa, NguonCu = s.NguonCu, ThuTu = s.ThuTu
WHEN NOT MATCHED THEN INSERT (Khoa, Nhom, Ten, TenBien, KieuGiaTri, GiaTriMin, GiaTriMax, GiaTriChon, MacDinhAnToan, ChoPhepPhamVi, LaBien, MoTa, NguonCu, ThuTu)
     VALUES (s.Khoa, s.Nhom, s.Ten, s.TenBien, s.KieuGiaTri, s.GiaTriMin, s.GiaTriMax, s.GiaTriChon, s.MacDinhAnToan, s.ChoPhepPhamVi, s.LaBien, s.MoTa, s.NguonCu, s.ThuTu);
GO
-- Hệ số vai trò theo danh mục DM_DUAN_VAITRO (một khoá / vai trò; vai trò mới sau này dùng VAITRO.HESO.MACDINH)
INSERT dbo.THUONG_KHOA (Khoa, Nhom, Ten, TenBien, KieuGiaTri, GiaTriMin, GiaTriMax, MacDinhAnToan, ChoPhepPhamVi, LaBien, MoTa, NguonCu, ThuTu)
SELECT 'VAITRO.HESO.' + v.Ma, 'VAITRO', N'Hệ số vai trò: ' + v.Ten, NULL, 'SO', 0, 10, 1, 'HETHONG,LOAIDUAN,PHONGBAN,DUAN', 0,
       N'Danh mục vai trò dự án (Vị trí việc làm › Vai trò dự án)', N'DM_DUAN_VAITRO', 51
FROM dbo.DM_DUAN_VAITRO v
WHERE v.Ma IS NOT NULL AND LEN('VAITRO.HESO.' + v.Ma) <= 60 AND NOT EXISTS (SELECT 1 FROM dbo.THUONG_KHOA k WHERE k.Khoa = 'VAITRO.HESO.' + v.Ma);
GO
/* ---------------- 8. Giá trị khởi tạo = số đang chạy (chỉ khi khoá chưa có dòng nào) ---------------- */
DECLARE @nguoi varchar(256) = 'claude:thuong-dot1-1212', @lan uniqueidentifier = NEWID(), @tu date = '2020-01-01';
DECLARE @dt nvarchar(max) = (SELECT ThamSoJson FROM dbo.fn_DIEMTHANG_CauHinh(CAST(GETDATE() AS date)));
DECLARE @tc nvarchar(max) = (SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TRUYTHU_CUOINAM' AND ISJSON(GiaTri) = 1);
DECLARE @ids TABLE (Id uniqueidentifier);
DECLARE @khoi TABLE (Khoa varchar(60), PhamVi varchar(10), PhamViId uniqueidentifier, GiaTri decimal(19,4), GiaTriChuoi nvarchar(400), HieuLucTu date, LyDo nvarchar(500));
INSERT @khoi (Khoa, PhamVi, PhamViId, GiaTri, GiaTriChuoi, HieuLucTu, LyDo) VALUES
 ('QUY.TRICH_DUAN_PCT','HETHONG','00000000-0000-0000-0000-000000000000', ISNULL(TRY_CAST(JSON_VALUE(@dt,'$.quy.tyLeTrichMacDinh') AS decimal(19,4)), 10), NULL, @tu, N'Khởi tạo từ thang điểm DIEMTHANG $.quy.tyLeTrichMacDinh'),
 ('QUY.CO_SO_DUAN','HETHONG','00000000-0000-0000-0000-000000000000', NULL, N'THUCTHU', @tu, N'Khởi tạo = cách đang chạy (thực thu)'),
 ('QUY.CO_SO_NAM','HETHONG','00000000-0000-0000-0000-000000000000', NULL, N'LAILO', @tu, N'Khởi tạo = cách đang chạy (lãi dự án)'),
 ('QUY.CACH_CHIA_NAM','HETHONG','00000000-0000-0000-0000-000000000000', NULL, ISNULL(JSON_VALUE(@dt,'$.quy.cachChia'), N'DUAN'), @tu, N'Khởi tạo từ thang điểm DIEMTHANG $.quy.cachChia'),
 ('QUY.GIULAI_PCT','HETHONG','00000000-0000-0000-0000-000000000000', 0, NULL, @tu, N'Tắt — quyết định 12/12 (Q5)'),
 ('QUY.GIULAI_NGAY','HETHONG','00000000-0000-0000-0000-000000000000', 90, NULL, @tu, N'Khởi tạo theo đặc tả'),
 ('QUY.DOT1_PCT','HETHONG','00000000-0000-0000-0000-000000000000', 100, NULL, @tu, N'Khởi tạo — chưa giữ lại'),
 ('CONGTY.DUPHONG_THUE_PCT','HETHONG','00000000-0000-0000-0000-000000000000', ISNULL((SELECT TyLe FROM dbo.DUAN_KHOAN_TYLE WHERE LoaiDuAnId = '00000000-0000-0000-0000-000000000000'), 17), NULL, @tu, N'Khởi tạo từ DUAN_KHOAN_TYLE'),
 ('CONGTY.QUY.DTPT_PCT','HETHONG','00000000-0000-0000-0000-000000000000', 9, NULL, @tu, N'Khởi tạo = mặc định sp_TC_TongQuan'),
 ('CONGTY.QUY.KT_PCT','HETHONG','00000000-0000-0000-0000-000000000000', 9, NULL, @tu, N'Khởi tạo = mặc định sp_TC_TongQuan'),
 ('CONGTY.QUY.PL_PCT','HETHONG','00000000-0000-0000-0000-000000000000', 12, NULL, @tu, N'Khởi tạo = mặc định sp_TC_TongQuan'),
 ('CONGTY.QUY.BGD_PCT','HETHONG','00000000-0000-0000-0000-000000000000', 50, NULL, @tu, N'Khởi tạo = mặc định sp_TC_TongQuan'),
 ('CONGTY.QUY.CT_PCT','HETHONG','00000000-0000-0000-0000-000000000000', 20, NULL, @tu, N'Khởi tạo = mặc định sp_TC_TongQuan'),
 ('VAITRO.QL.GD_PCT','HETHONG','00000000-0000-0000-0000-000000000000', 12, NULL, @tu, N'Khởi tạo = số viết cứng sp_DUAN_ChiThuong_ChiTiet'),
 ('VAITRO.QL.CHUTRI_PCT','HETHONG','00000000-0000-0000-0000-000000000000', 10, NULL, @tu, N'Khởi tạo = số viết cứng sp_DUAN_ChiThuong_ChiTiet'),
 ('VAITRO.PHUCTAP.LAPTRINH','HETHONG','00000000-0000-0000-0000-000000000000', 4, NULL, @tu, N'Khởi tạo = fn_DUAN_MucPhucTapMacDinh'),
 ('VAITRO.PHUCTAP.KYTHUAT','HETHONG','00000000-0000-0000-0000-000000000000', 4, NULL, @tu, N'Khởi tạo = fn_DUAN_MucPhucTapMacDinh'),
 ('VAITRO.PHUCTAP.KIEMTHU','HETHONG','00000000-0000-0000-0000-000000000000', 3, NULL, @tu, N'Khởi tạo = fn_DUAN_MucPhucTapMacDinh'),
 ('VAITRO.PHUCTAP.TRIENKHAI','HETHONG','00000000-0000-0000-0000-000000000000', 2, NULL, @tu, N'Khởi tạo = fn_DUAN_MucPhucTapMacDinh'),
 ('VAITRO.PHUCTAP.KHAC','HETHONG','00000000-0000-0000-0000-000000000000', 3, NULL, @tu, N'Khởi tạo = fn_DUAN_MucPhucTapMacDinh'),
 ('VAITRO.HESO.MACDINH','HETHONG','00000000-0000-0000-0000-000000000000', 1, NULL, @tu, N'Khởi tạo — không đổi số'),
 ('NANGSUAT.TRONGSO_GIO_PCT','HETHONG','00000000-0000-0000-0000-000000000000', 100, NULL, @tu, N'Khởi tạo — không đổi số'),
 ('NANGSUAT.TRONGSO_DIEM_PCT','HETHONG','00000000-0000-0000-0000-000000000000', 0, NULL, @tu, N'Khởi tạo — không đổi số'),
 ('NANGSUAT.DONGIA_GIO','HETHONG','00000000-0000-0000-0000-000000000000', 0, NULL, @tu, N'Khởi tạo — tắt'),
 ('CHUYENCAN.THUONG','HETHONG','00000000-0000-0000-0000-000000000000', ISNULL(TRY_CAST(JSON_VALUE(@tc,'$.ThuongChuyenCan') AS decimal(19,4)), 0), NULL, @tu, N'Khởi tạo từ HT_CAUHINH_CHUNG TRUYTHU_CUOINAM'),
 ('CHUYENCAN.SOTHANG_TOITHIEU','HETHONG','00000000-0000-0000-0000-000000000000', ISNULL(TRY_CAST(JSON_VALUE(@tc,'$.ChuyenCanSoThangToiThieu') AS decimal(19,4)), 6), NULL, @tu, N'Khởi tạo từ HT_CAUHINH_CHUNG TRUYTHU_CUOINAM');
-- khoán theo loại dự án
INSERT @khoi (Khoa, PhamVi, PhamViId, GiaTri, GiaTriChuoi, HieuLucTu, LyDo)
SELECT 'LOAIDUAN.KHOAN_PCT', 'LOAIDUAN', k.LoaiDuAnId, k.TyLe, NULL, @tu, N'Khởi tạo từ DUAN_KHOAN_TYLE'
FROM dbo.DUAN_KHOAN_TYLE k WHERE k.LoaiDuAnId <> '00000000-0000-0000-0000-000000000000' AND k.TyLe IS NOT NULL;
-- hệ số từng vai trò = 1
INSERT @khoi (Khoa, PhamVi, PhamViId, GiaTri, GiaTriChuoi, HieuLucTu, LyDo)
SELECT k.Khoa, 'HETHONG', '00000000-0000-0000-0000-000000000000', 1, NULL, @tu, N'Khởi tạo — không đổi số'
FROM dbo.THUONG_KHOA k WHERE k.Khoa LIKE 'VAITRO.HESO.%' AND k.Khoa <> 'VAITRO.HESO.MACDINH';
-- tỷ lệ trích riêng từng dự án (DUAN_QUYTHUONG_CAUHINH) — theo chuỗi HieuLucTu
INSERT @khoi (Khoa, PhamVi, PhamViId, GiaTri, GiaTriChuoi, HieuLucTu, LyDo)
SELECT 'QUY.TRICH_DUAN_PCT', 'DUAN', q.DuAnId, q.TyLeTrichRieng, NULL, q.HieuLucTu, N'Khởi tạo từ DUAN_QUYTHUONG_CAUHINH'
FROM (SELECT DuAnId, TyLeTrichRieng, CAST(HieuLucTu AS date) HieuLucTu, ROW_NUMBER() OVER (PARTITION BY DuAnId, CAST(HieuLucTu AS date) ORDER BY NgayTao DESC) rn
      FROM dbo.DUAN_QUYTHUONG_CAUHINH WHERE ISNULL(IsDeleted, 0) = 0 AND TyLeTrichRieng IS NOT NULL AND DuAnId IS NOT NULL) q
WHERE q.rn = 1;

-- chỉ nạp khoá × phạm vi chưa có dòng nào; HieuLucDen = ngày trước dòng kế tiếp cùng khoá/phạm vi
;WITH x AS (
    SELECT k.*, DATEADD(day, -1, LEAD(k.HieuLucTu) OVER (PARTITION BY k.Khoa, k.PhamVi, k.PhamViId ORDER BY k.HieuLucTu)) Den
    FROM @khoi k
    WHERE NOT EXISTS (SELECT 1 FROM dbo.THUONG_THAMSO t WHERE t.Khoa = k.Khoa AND t.PhamVi = k.PhamVi AND t.PhamViId = k.PhamViId))
INSERT dbo.THUONG_THAMSO (Khoa, PhamVi, PhamViId, GiaTri, GiaTriChuoi, HieuLucTu, HieuLucDen, LyDo, NguoiTao)
OUTPUT inserted.Id INTO @ids (Id)
SELECT Khoa, PhamVi, PhamViId, GiaTri, GiaTriChuoi, HieuLucTu, Den, LyDo, @nguoi FROM x;
INSERT dbo.THUONG_THAMSO_LS (ThamSoId, Lan, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
SELECT t.Id, @lan, 'KHOITAO', NULL, (SELECT t.GiaTri, t.GiaTriChuoi, t.HieuLucTu, t.HieuLucDen, 1 TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), t.LyDo, @nguoi
FROM dbo.THUONG_THAMSO t JOIN @ids i ON i.Id = t.Id;
GO
/* ---------------- 9. Công thức mặc định = đúng cách đang chạy ---------------- */
DECLARE @nguoi varchar(256) = 'claude:thuong-dot1-1212';
;WITH s AS (SELECT * FROM (VALUES
 ('QUY_DUAN',            N'Quỹ thưởng dự án',                      N'CoSo * TyLeTrich / 100',          'TRUCTIEP', 0, 0, NULL, N'["CoSo","TyLeTrich"]',
     N'[{"Bien":{"CoSo":1000000000,"TyLeTrich":10},"KetQua":100000000},{"Bien":{"CoSo":12345678,"TyLeTrich":10},"KetQua":1234568}]'),
 ('CHIA_THUONGNAM',      N'Chia quỹ thưởng cuối năm cho người',   N'DiemTichLuy',                     'TRONGSO',  0, 0, 6, N'["DiemTichLuy"]',
     N'[{"Quy":1000000,"Nguoi":[{"DiemTichLuy":60},{"DiemTichLuy":40}],"KetQua":[600000,400000]},{"Quy":100,"Nguoi":[{"DiemTichLuy":1},{"DiemTichLuy":2}],"KetQua":[33,67]}]'),
 ('CHIA_DUAN_QUANLY',    N'Chi thưởng dự án — phần quản lý (% × A)', N'Quy * TyLeQuanLy / 100',         'TRUCTIEP', 0, 0, NULL, N'["Quy","TyLeQuanLy"]',
     N'[{"Bien":{"Quy":50000000,"TyLeQuanLy":12},"KetQua":6000000}]'),
 ('CHIA_DUAN_THUCHIEN',  N'Chi thưởng dự án — phần thực hiện (giờ × mức phức tạp)', N'SoGio * MucPhucTap', 'TRONGSO', 0, 0, NULL, N'["SoGio","MucPhucTap"]',
     N'[{"Quy":39000000,"Nguoi":[{"SoGio":100,"MucPhucTap":4},{"SoGio":50,"MucPhucTap":2}],"KetQua":[31200000,7800000]}]')
) v (Ma, Ten, BieuThuc, CachChia, LamTron, DonLe, LamTronTyLe, Bien, CaThu))
INSERT dbo.THUONG_CONGTHUC (Ma, Ten, PhamVi, PhamViId, PhienBan, BieuThuc, CachChia, LamTron, DonLe, LamTronTyLe, BienDungJson, CaThuJson, HieuLucTu, TrangThai, LyDo, NguoiTao, NguoiDuyet, NgayDuyet)
SELECT s.Ma, s.Ten, 'HETHONG', '00000000-0000-0000-0000-000000000000', 1, s.BieuThuc, s.CachChia, s.LamTron, s.DonLe, s.LamTronTyLe, s.Bien, s.CaThu, '2020-01-01', 1,
       N'Khởi tạo = công thức đang chạy (đợt 1, 12/12/2026)', @nguoi, @nguoi, GETDATE()
FROM s WHERE NOT EXISTS (SELECT 1 FROM dbo.THUONG_CONGTHUC c WHERE c.Ma = s.Ma AND c.PhamVi = 'HETHONG');
INSERT dbo.THUONG_CONGTHUC_LS (CongThucId, HanhDong, SauJson, LyDo, Nguoi)
SELECT c.Id, 'KHOITAO', (SELECT c.Ma, c.PhienBan, c.BieuThuc, c.CachChia FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), c.LyDo, @nguoi
FROM dbo.THUONG_CONGTHUC c WHERE c.NguoiTao = @nguoi AND NOT EXISTS (SELECT 1 FROM dbo.THUONG_CONGTHUC_LS l WHERE l.CongThucId = c.Id);
GO
/* ---------------- Kiểm nhanh ---------------- */
SELECT (SELECT COUNT(*) FROM dbo.THUONG_KHOA) SoKhoa, (SELECT COUNT(*) FROM dbo.THUONG_THAMSO WHERE TrangThai = 1) SoGiaTri,
       (SELECT COUNT(*) FROM dbo.THUONG_CONGTHUC WHERE TrangThai = 1) SoCongThuc, (SELECT COUNT(*) FROM dbo.THUONG_CHOT) SoChot;
GO
/* ================== PHỤC HỒI (gỡ hẳn đợt 1 — chỉ khi chưa dùng thật; KHÔNG chạy khi THUONG_CHOT có dòng) ==================
IF NOT EXISTS (SELECT 1 FROM dbo.THUONG_CHOT)
BEGIN
    DROP PROCEDURE IF EXISTS dbo.sp_THUONG_Chot, dbo.sp_THUONG_CongThuc, dbo.sp_THUONG_ThamSo;
    DROP FUNCTION IF EXISTS dbo.fn_THUONG_Quyen, dbo.fn_THUONG_CongThuc, dbo.fn_THUONG_ThamSo_Bo, dbo.fn_THUONG_ThamSo;
    DROP TABLE IF EXISTS dbo.THUONG_CHOT, dbo.THUONG_CONGTHUC_LS, dbo.THUONG_CONGTHUC, dbo.THUONG_THAMSO_LS, dbo.THUONG_THAMSO, dbo.THUONG_KHOA;
END
============================================================================================================================ */
