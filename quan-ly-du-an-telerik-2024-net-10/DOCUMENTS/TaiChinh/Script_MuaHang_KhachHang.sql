/* =====================================================================
   24/11/2026 – Đề xuất mua hàng, cơ hội bán hàng, chăm sóc khách hàng
   - Chọn đúng CSDL ở ô Available Databases rồi chạy cả file. Sao lưu CSDL trước khi chạy.
   - Chỉ thêm bảng mới và một dòng SYS_LOAIPHIEUTAICHINH; không sửa, không xoá bảng đang có.
   - Chạy lại nhiều lần được; lỗi giữa chừng thì trả về nguyên trạng.
   - Chưa thêm SYS_MENU và PHANQUYEN: chờ có màn hình, tránh menu bấm vào bị lỗi.
   - Cần SQL Server 2016 trở lên.
   ===================================================================== */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    IF OBJECT_ID(N'dbo.DM_CHUDAUTU', N'U') IS NULL OR OBJECT_ID(N'dbo.SYS_LOAIPHIEUTAICHINH', N'U') IS NULL
        THROW 50000, N'Không thấy bảng của SmartBee. Hãy chọn đúng cơ sở dữ liệu.', 1;

    /* ========== 1. ĐỀ XUẤT MUA HÀNG ========== */

    -- Phiếu đề xuất. DoUuTien: 1 gấp, 2 thường, 3 không gấp.
    -- TrangThaiId: 0 nháp, 1 chờ duyệt, 2 đã duyệt, 3 trả về, 4 đã đặt hàng, 5 đã nhận hàng, 6 huỷ.
    -- Level, NguoiXacNhanId, TruongPhongId, KeToanId, TongGiamDocId: cùng quy trình duyệt với đề nghị thanh toán
    IF OBJECT_ID(N'dbo.DM_DEXUATMUAHANG', N'U') IS NULL
    CREATE TABLE dbo.DM_DEXUATMUAHANG
    (
        Id UNIQUEIDENTIFIER NOT NULL,
        SoDeXuat NVARCHAR(50) NOT NULL,
        NgayDeXuat DATETIME NOT NULL,
        DuAnId UNIQUEIDENTIFIER NULL,
        NguoiDeNghiId UNIQUEIDENTIFIER NOT NULL,
        PhongBanId UNIQUEIDENTIFIER NULL,
        TieuDe NVARCHAR(500) NOT NULL,
        LyDo NVARCHAR(MAX) NULL,
        NgayCanHang DATE NULL,
        DoUuTien TINYINT NOT NULL CONSTRAINT DF_DM_DEXUATMUAHANG_DoUuTien DEFAULT (2),
        HangMucChiPhiId UNIQUEIDENTIFIER NULL,
        NhaCungCapId UNIQUEIDENTIFIER NULL,
        TongTien DECIMAL(18, 0) NOT NULL CONSTRAINT DF_DM_DEXUATMUAHANG_TongTien DEFAULT (0),
        TrangThaiId TINYINT NOT NULL CONSTRAINT DF_DM_DEXUATMUAHANG_TrangThaiId DEFAULT (0),
        Level INT NOT NULL CONSTRAINT DF_DM_DEXUATMUAHANG_Level DEFAULT (0),
        NguoiXacNhanId UNIQUEIDENTIFIER NULL,
        TruongPhongId UNIQUEIDENTIFIER NULL,
        KeToanId UNIQUEIDENTIFIER NULL,
        TongGiamDocId UNIQUEIDENTIFIER NULL,
        IsDuyet BIT NOT NULL CONSTRAINT DF_DM_DEXUATMUAHANG_IsDuyet DEFAULT (0),
        NguoiDuyetId UNIQUEIDENTIFIER NULL,
        NgayDuyet DATETIME NULL,
        PhieuChiId UNIQUEIDENTIFIER NULL,
        GhiChu NVARCHAR(1000) NULL,
        NgayTao     DATETIME      NOT NULL CONSTRAINT DF_DM_DEXUATMUAHANG_NgayTao DEFAULT (GETDATE()),
        NguoiTao    VARCHAR(256)  NOT NULL,
        NgaySua     DATETIME      NULL,
        NguoiSua    VARCHAR(256)  NULL,
        NgayXoa     DATETIME      NULL,
        NguoiXoa    VARCHAR(256)  NULL,
        IsActived   BIT           NOT NULL CONSTRAINT DF_DM_DEXUATMUAHANG_IsActived DEFAULT (1),
        IsDeleted   BIT           NOT NULL CONSTRAINT DF_DM_DEXUATMUAHANG_IsDeleted DEFAULT (0),
        CONSTRAINT PK_DM_DEXUATMUAHANG PRIMARY KEY (Id),
        CONSTRAINT CK_DM_DEXUATMUAHANG_DoUuTien CHECK (DoUuTien BETWEEN 1 AND 3),
        CONSTRAINT CK_DM_DEXUATMUAHANG_TrangThaiId CHECK (TrangThaiId BETWEEN 0 AND 6),
        CONSTRAINT CK_DM_DEXUATMUAHANG_TongTien CHECK (TongTien >= 0)
    );

    -- Từng mặt hàng, kèm số lượng thực nhận để đối chiếu
    IF OBJECT_ID(N'dbo.DM_DEXUATMUAHANG_CHITIET', N'U') IS NULL
    CREATE TABLE dbo.DM_DEXUATMUAHANG_CHITIET
    (
        Id UNIQUEIDENTIFIER NOT NULL,
        DeXuatId UNIQUEIDENTIFIER NOT NULL,
        STT INT NOT NULL,
        HangHoaId UNIQUEIDENTIFIER NULL,
        TenHang NVARCHAR(500) NOT NULL,
        QuyCach NVARCHAR(1000) NULL,
        DonViTinh NVARCHAR(100) NULL,
        SoLuong DECIMAL(18, 2) NOT NULL,
        DonGia DECIMAL(18, 2) NOT NULL,
        ThueVAT DECIMAL(5, 2) NOT NULL CONSTRAINT DF_DM_DEXUATMUAHANG_CHITIET_ThueVAT DEFAULT (0),
        ThanhTien AS CONVERT(DECIMAL(18, 0), ROUND(SoLuong * DonGia * (1 + ThueVAT / 100), 0)) PERSISTED,
        SoLuongNhan DECIMAL(18, 2) NOT NULL CONSTRAINT DF_DM_DEXUATMUAHANG_CHITIET_SoLuongNhan DEFAULT (0),
        GhiChu NVARCHAR(500) NULL,
        NgayTao     DATETIME      NOT NULL CONSTRAINT DF_DM_DEXUATMUAHANG_CHITIET_NgayTao DEFAULT (GETDATE()),
        NguoiTao    VARCHAR(256)  NOT NULL,
        NgaySua     DATETIME      NULL,
        NguoiSua    VARCHAR(256)  NULL,
        NgayXoa     DATETIME      NULL,
        NguoiXoa    VARCHAR(256)  NULL,
        IsActived   BIT           NOT NULL CONSTRAINT DF_DM_DEXUATMUAHANG_CHITIET_IsActived DEFAULT (1),
        IsDeleted   BIT           NOT NULL CONSTRAINT DF_DM_DEXUATMUAHANG_CHITIET_IsDeleted DEFAULT (0),
        CONSTRAINT PK_DM_DEXUATMUAHANG_CHITIET PRIMARY KEY (Id),
        CONSTRAINT FK_DM_DEXUATMUAHANG_CHITIET_DM_DEXUATMUAHANG FOREIGN KEY (DeXuatId) REFERENCES dbo.DM_DEXUATMUAHANG (Id),
        CONSTRAINT CK_DM_DEXUATMUAHANG_CHITIET_So CHECK (SoLuong > 0 AND DonGia >= 0 AND ThueVAT BETWEEN 0 AND 100 AND SoLuongNhan >= 0)
    );

    -- Báo giá của các nhà cung cấp để so sánh; mỗi phiếu chọn một báo giá
    IF OBJECT_ID(N'dbo.DM_DEXUATMUAHANG_BAOGIA', N'U') IS NULL
    CREATE TABLE dbo.DM_DEXUATMUAHANG_BAOGIA
    (
        Id UNIQUEIDENTIFIER NOT NULL,
        DeXuatId UNIQUEIDENTIFIER NOT NULL,
        NhaCungCapId UNIQUEIDENTIFIER NULL,
        TenNhaCungCap NVARCHAR(500) NOT NULL,
        TongTien DECIMAL(18, 0) NOT NULL,
        SoNgayGiao INT NULL,
        BaoHanh NVARCHAR(200) NULL,
        HieuLucDen DATE NULL,
        IsChon BIT NOT NULL CONSTRAINT DF_DM_DEXUATMUAHANG_BAOGIA_IsChon DEFAULT (0),
        LyDoChon NVARCHAR(500) NULL,
        GhiChu NVARCHAR(500) NULL,
        NgayTao     DATETIME      NOT NULL CONSTRAINT DF_DM_DEXUATMUAHANG_BAOGIA_NgayTao DEFAULT (GETDATE()),
        NguoiTao    VARCHAR(256)  NOT NULL,
        NgaySua     DATETIME      NULL,
        NguoiSua    VARCHAR(256)  NULL,
        NgayXoa     DATETIME      NULL,
        NguoiXoa    VARCHAR(256)  NULL,
        IsActived   BIT           NOT NULL CONSTRAINT DF_DM_DEXUATMUAHANG_BAOGIA_IsActived DEFAULT (1),
        IsDeleted   BIT           NOT NULL CONSTRAINT DF_DM_DEXUATMUAHANG_BAOGIA_IsDeleted DEFAULT (0),
        CONSTRAINT PK_DM_DEXUATMUAHANG_BAOGIA PRIMARY KEY (Id),
        CONSTRAINT FK_DM_DEXUATMUAHANG_BAOGIA_DM_DEXUATMUAHANG FOREIGN KEY (DeXuatId) REFERENCES dbo.DM_DEXUATMUAHANG (Id),
        CONSTRAINT CK_DM_DEXUATMUAHANG_BAOGIA_TongTien CHECK (TongTien >= 0)
    );

    -- Nhật ký gửi, duyệt, trả về
    IF OBJECT_ID(N'dbo.DM_DEXUATMUAHANG_LICHSU', N'U') IS NULL
    CREATE TABLE dbo.DM_DEXUATMUAHANG_LICHSU
    (
        Id UNIQUEIDENTIFIER NOT NULL,
        DeXuatId UNIQUEIDENTIFIER NOT NULL,
        NgayTao DATETIME NOT NULL CONSTRAINT DF_DM_DEXUATMUAHANG_LICHSU_NgayTao DEFAULT (GETDATE()),
        [Action] NVARCHAR(50) NOT NULL,
        IsTrangThai BIT NULL,
        NguoiThaoTacId UNIQUEIDENTIFIER NULL,
        NguoiNhanId UNIQUEIDENTIFIER NULL,
        LyDoTraVe NVARCHAR(500) NULL,
        CONSTRAINT PK_DM_DEXUATMUAHANG_LICHSU PRIMARY KEY (Id),
        CONSTRAINT FK_DM_DEXUATMUAHANG_LICHSU_DM_DEXUATMUAHANG FOREIGN KEY (DeXuatId) REFERENCES dbo.DM_DEXUATMUAHANG (Id)
    );

    -- Tệp đính kèm của phiếu hoặc của một báo giá
    IF OBJECT_ID(N'dbo.DM_DEXUATMUAHANG_DINHKEM', N'U') IS NULL
    CREATE TABLE dbo.DM_DEXUATMUAHANG_DINHKEM
    (
        Id UNIQUEIDENTIFIER NOT NULL,
        DeXuatId UNIQUEIDENTIFIER NOT NULL,
        BaoGiaId UNIQUEIDENTIFIER NULL,
        TenTapTin NVARCHAR(500) NOT NULL,
        MoRong NVARCHAR(250) NULL,
        DoLon FLOAT NULL,
        URL NVARCHAR(MAX) NOT NULL,
        CONSTRAINT PK_DM_DEXUATMUAHANG_DINHKEM PRIMARY KEY (Id),
        CONSTRAINT FK_DM_DEXUATMUAHANG_DINHKEM_DM_DEXUATMUAHANG FOREIGN KEY (DeXuatId) REFERENCES dbo.DM_DEXUATMUAHANG (Id),
        CONSTRAINT FK_DM_DEXUATMUAHANG_DINHKEM_DM_DEXUATMUAHANG_BAOGIA FOREIGN KEY (BaoGiaId) REFERENCES dbo.DM_DEXUATMUAHANG_BAOGIA (Id)
    );

    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UX_DM_DEXUATMUAHANG_SoDeXuat' AND object_id = OBJECT_ID(N'dbo.DM_DEXUATMUAHANG'))
        CREATE UNIQUE INDEX UX_DM_DEXUATMUAHANG_SoDeXuat ON dbo.DM_DEXUATMUAHANG (SoDeXuat) WHERE IsDeleted = 0;
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_DM_DEXUATMUAHANG_ChoDuyet' AND object_id = OBJECT_ID(N'dbo.DM_DEXUATMUAHANG'))
        CREATE INDEX IX_DM_DEXUATMUAHANG_ChoDuyet ON dbo.DM_DEXUATMUAHANG (NguoiXacNhanId, TrangThaiId) WHERE IsDeleted = 0;
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_DM_DEXUATMUAHANG_DuAn' AND object_id = OBJECT_ID(N'dbo.DM_DEXUATMUAHANG'))
        CREATE INDEX IX_DM_DEXUATMUAHANG_DuAn ON dbo.DM_DEXUATMUAHANG (DuAnId, NgayDeXuat) WHERE IsDeleted = 0;
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_DM_DEXUATMUAHANG_CHITIET_DeXuat' AND object_id = OBJECT_ID(N'dbo.DM_DEXUATMUAHANG_CHITIET'))
        CREATE INDEX IX_DM_DEXUATMUAHANG_CHITIET_DeXuat ON dbo.DM_DEXUATMUAHANG_CHITIET (DeXuatId, STT) WHERE IsDeleted = 0;
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_DM_DEXUATMUAHANG_BAOGIA_DeXuat' AND object_id = OBJECT_ID(N'dbo.DM_DEXUATMUAHANG_BAOGIA'))
        CREATE INDEX IX_DM_DEXUATMUAHANG_BAOGIA_DeXuat ON dbo.DM_DEXUATMUAHANG_BAOGIA (DeXuatId) WHERE IsDeleted = 0;
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UX_DM_DEXUATMUAHANG_BAOGIA_Chon' AND object_id = OBJECT_ID(N'dbo.DM_DEXUATMUAHANG_BAOGIA'))
        CREATE UNIQUE INDEX UX_DM_DEXUATMUAHANG_BAOGIA_Chon ON dbo.DM_DEXUATMUAHANG_BAOGIA (DeXuatId) WHERE IsChon = 1 AND IsDeleted = 0;
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_DM_DEXUATMUAHANG_LICHSU_DeXuat' AND object_id = OBJECT_ID(N'dbo.DM_DEXUATMUAHANG_LICHSU'))
        CREATE INDEX IX_DM_DEXUATMUAHANG_LICHSU_DeXuat ON dbo.DM_DEXUATMUAHANG_LICHSU (DeXuatId, NgayTao);
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_DM_DEXUATMUAHANG_DINHKEM_DeXuat' AND object_id = OBJECT_ID(N'dbo.DM_DEXUATMUAHANG_DINHKEM'))
        CREATE INDEX IX_DM_DEXUATMUAHANG_DINHKEM_DeXuat ON dbo.DM_DEXUATMUAHANG_DINHKEM (DeXuatId);

    -- Loại phiếu mới để cấu hình quy trình duyệt ở màn hình Quy trình xử lý phiếu tài chính
    IF EXISTS (SELECT 1 FROM dbo.SYS_LOAIPHIEUTAICHINH WHERE Id = 4 AND TenGoi <> N'Đề xuất mua hàng')
        THROW 50001, N'SYS_LOAIPHIEUTAICHINH đã có Id = 4 với tên khác. Hãy chọn Id khác rồi chạy lại.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.SYS_LOAIPHIEUTAICHINH WHERE Id = 4)
        INSERT INTO dbo.SYS_LOAIPHIEUTAICHINH (Id, TenGoi) VALUES (4, N'Đề xuất mua hàng');

    /* ========== 2. CƠ HỘI BÁN HÀNG, CHĂM SÓC KHÁCH ========== */

    -- Các bước bán hàng. KetQua: 0 đang theo, 1 thắng, 2 thua. XacSuat: % dùng để ước doanh thu sắp ký
    IF OBJECT_ID(N'dbo.SYS_GIAIDOANCOHOI', N'U') IS NULL
    CREATE TABLE dbo.SYS_GIAIDOANCOHOI
    (
        Id INT NOT NULL,
        TenGoi NVARCHAR(200) NOT NULL,
        XacSuat TINYINT NOT NULL,
        KetQua TINYINT NOT NULL,
        ThuTu INT NOT NULL,
        CONSTRAINT PK_SYS_GIAIDOANCOHOI PRIMARY KEY (Id),
        CONSTRAINT CK_SYS_GIAIDOANCOHOI CHECK (XacSuat <= 100 AND KetQua <= 2)
    );

    INSERT INTO dbo.SYS_GIAIDOANCOHOI (Id, TenGoi, XacSuat, KetQua, ThuTu)
    SELECT v.Id, v.TenGoi, v.XacSuat, v.KetQua, v.Id
    FROM (VALUES (1, N'Tiếp cận', 10, 0), (2, N'Khảo sát nhu cầu', 25, 0), (3, N'Lập dự toán, báo giá', 40, 0), (4, N'Trình duyệt, đấu thầu', 60, 0),
                 (5, N'Thương thảo hợp đồng', 80, 0), (6, N'Đã ký hợp đồng', 100, 1), (7, N'Không thành', 0, 2)) v (Id, TenGoi, XacSuat, KetQua)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.SYS_GIAIDOANCOHOI g WHERE g.Id = v.Id);

    -- Một khách hàng (DM_CHUDAUTU) có nhiều người liên hệ, một người là chính
    IF OBJECT_ID(N'dbo.KH_NGUOILIENHE', N'U') IS NULL
    CREATE TABLE dbo.KH_NGUOILIENHE
    (
        Id UNIQUEIDENTIFIER NOT NULL,
        ChuDauTuId UNIQUEIDENTIFIER NOT NULL,
        HoTen NVARCHAR(256) NOT NULL,
        ChucVu NVARCHAR(256) NULL,
        DienThoai NVARCHAR(50) NULL,
        Email NVARCHAR(200) NULL,
        NgaySinh DATE NULL,
        IsChinh BIT NOT NULL CONSTRAINT DF_KH_NGUOILIENHE_IsChinh DEFAULT (0),
        GhiChu NVARCHAR(500) NULL,
        NgayTao     DATETIME      NOT NULL CONSTRAINT DF_KH_NGUOILIENHE_NgayTao DEFAULT (GETDATE()),
        NguoiTao    VARCHAR(256)  NOT NULL,
        NgaySua     DATETIME      NULL,
        NguoiSua    VARCHAR(256)  NULL,
        NgayXoa     DATETIME      NULL,
        NguoiXoa    VARCHAR(256)  NULL,
        IsActived   BIT           NOT NULL CONSTRAINT DF_KH_NGUOILIENHE_IsActived DEFAULT (1),
        IsDeleted   BIT           NOT NULL CONSTRAINT DF_KH_NGUOILIENHE_IsDeleted DEFAULT (0),
        CONSTRAINT PK_KH_NGUOILIENHE PRIMARY KEY (Id)
    );

    -- Cơ hội bán hàng. XacSuat để trống thì lấy theo giai đoạn; DuAnId điền khi đã ký và lập dự án
    IF OBJECT_ID(N'dbo.KH_COHOI', N'U') IS NULL
    CREATE TABLE dbo.KH_COHOI
    (
        Id UNIQUEIDENTIFIER NOT NULL,
        MaCoHoi NVARCHAR(50) NOT NULL,
        TenCoHoi NVARCHAR(500) NOT NULL,
        ChuDauTuId UNIQUEIDENTIFIER NOT NULL,
        NguoiLienHeId UNIQUEIDENTIFIER NULL,
        LoaiDuAnId UNIQUEIDENTIFIER NULL,
        GiaTriDuKien DECIMAL(18, 0) NOT NULL CONSTRAINT DF_KH_COHOI_GiaTriDuKien DEFAULT (0),
        ChiPhiDuKien DECIMAL(18, 0) NOT NULL CONSTRAINT DF_KH_COHOI_ChiPhiDuKien DEFAULT (0),
        GiaiDoanId INT NOT NULL CONSTRAINT DF_KH_COHOI_GiaiDoanId DEFAULT (1),
        XacSuat TINYINT NULL,
        NguonKhach NVARCHAR(200) NULL,
        DoiThu NVARCHAR(500) NULL,
        NgayDuKienKy DATE NULL,
        NguoiPhuTrachId UNIQUEIDENTIFIER NOT NULL,
        NoiDung NVARCHAR(MAX) NULL,
        NgayDong DATETIME NULL,
        LyDoThua NVARCHAR(500) NULL,
        DuAnId UNIQUEIDENTIFIER NULL,
        NgayTao     DATETIME      NOT NULL CONSTRAINT DF_KH_COHOI_NgayTao DEFAULT (GETDATE()),
        NguoiTao    VARCHAR(256)  NOT NULL,
        NgaySua     DATETIME      NULL,
        NguoiSua    VARCHAR(256)  NULL,
        NgayXoa     DATETIME      NULL,
        NguoiXoa    VARCHAR(256)  NULL,
        IsActived   BIT           NOT NULL CONSTRAINT DF_KH_COHOI_IsActived DEFAULT (1),
        IsDeleted   BIT           NOT NULL CONSTRAINT DF_KH_COHOI_IsDeleted DEFAULT (0),
        CONSTRAINT PK_KH_COHOI PRIMARY KEY (Id),
        CONSTRAINT FK_KH_COHOI_SYS_GIAIDOANCOHOI FOREIGN KEY (GiaiDoanId) REFERENCES dbo.SYS_GIAIDOANCOHOI (Id),
        CONSTRAINT FK_KH_COHOI_KH_NGUOILIENHE FOREIGN KEY (NguoiLienHeId) REFERENCES dbo.KH_NGUOILIENHE (Id),
        CONSTRAINT CK_KH_COHOI_So CHECK (GiaTriDuKien >= 0 AND ChiPhiDuKien >= 0 AND (XacSuat IS NULL OR XacSuat <= 100))
    );

    -- Mỗi lần đổi giai đoạn, để tính thời gian nằm ở từng bước và tỷ lệ thắng
    IF OBJECT_ID(N'dbo.KH_COHOI_LICHSU', N'U') IS NULL
    CREATE TABLE dbo.KH_COHOI_LICHSU
    (
        Id UNIQUEIDENTIFIER NOT NULL,
        CoHoiId UNIQUEIDENTIFIER NOT NULL,
        TuGiaiDoanId INT NULL,
        DenGiaiDoanId INT NOT NULL,
        GiaTriDuKien DECIMAL(18, 0) NULL,
        NgayTao DATETIME NOT NULL CONSTRAINT DF_KH_COHOI_LICHSU_NgayTao DEFAULT (GETDATE()),
        NguoiTao VARCHAR(256) NOT NULL,
        GhiChu NVARCHAR(500) NULL,
        CONSTRAINT PK_KH_COHOI_LICHSU PRIMARY KEY (Id),
        CONSTRAINT FK_KH_COHOI_LICHSU_KH_COHOI FOREIGN KEY (CoHoiId) REFERENCES dbo.KH_COHOI (Id)
    );

    -- Nhật ký chăm sóc. LoaiId: 1 gọi điện, 2 gặp mặt, 3 email, 4 trình diễn, 5 khiếu nại, 6 khác.
    -- NgayHenTiep có giá trị và IsHoanThanh = 0 là việc cần nhắc
    IF OBJECT_ID(N'dbo.KH_CHAMSOC', N'U') IS NULL
    CREATE TABLE dbo.KH_CHAMSOC
    (
        Id UNIQUEIDENTIFIER NOT NULL,
        ChuDauTuId UNIQUEIDENTIFIER NOT NULL,
        CoHoiId UNIQUEIDENTIFIER NULL,
        DuAnId UNIQUEIDENTIFIER NULL,
        NguoiLienHeId UNIQUEIDENTIFIER NULL,
        LoaiId TINYINT NOT NULL,
        ThoiGian DATETIME NOT NULL,
        TieuDe NVARCHAR(500) NOT NULL,
        NoiDung NVARCHAR(MAX) NULL,
        KetQua NVARCHAR(1000) NULL,
        MucHaiLong TINYINT NULL,
        NgayHenTiep DATETIME NULL,
        NguoiPhuTrachId UNIQUEIDENTIFIER NOT NULL,
        IsHoanThanh BIT NOT NULL CONSTRAINT DF_KH_CHAMSOC_IsHoanThanh DEFAULT (0),
        NgayTao     DATETIME      NOT NULL CONSTRAINT DF_KH_CHAMSOC_NgayTao DEFAULT (GETDATE()),
        NguoiTao    VARCHAR(256)  NOT NULL,
        NgaySua     DATETIME      NULL,
        NguoiSua    VARCHAR(256)  NULL,
        NgayXoa     DATETIME      NULL,
        NguoiXoa    VARCHAR(256)  NULL,
        IsActived   BIT           NOT NULL CONSTRAINT DF_KH_CHAMSOC_IsActived DEFAULT (1),
        IsDeleted   BIT           NOT NULL CONSTRAINT DF_KH_CHAMSOC_IsDeleted DEFAULT (0),
        CONSTRAINT PK_KH_CHAMSOC PRIMARY KEY (Id),
        CONSTRAINT FK_KH_CHAMSOC_KH_COHOI FOREIGN KEY (CoHoiId) REFERENCES dbo.KH_COHOI (Id),
        CONSTRAINT FK_KH_CHAMSOC_KH_NGUOILIENHE FOREIGN KEY (NguoiLienHeId) REFERENCES dbo.KH_NGUOILIENHE (Id),
        CONSTRAINT CK_KH_CHAMSOC_So CHECK (LoaiId BETWEEN 1 AND 6 AND (MucHaiLong IS NULL OR MucHaiLong BETWEEN 1 AND 5))
    );

    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_KH_NGUOILIENHE_ChuDauTu' AND object_id = OBJECT_ID(N'dbo.KH_NGUOILIENHE'))
        CREATE INDEX IX_KH_NGUOILIENHE_ChuDauTu ON dbo.KH_NGUOILIENHE (ChuDauTuId) WHERE IsDeleted = 0;
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UX_KH_NGUOILIENHE_Chinh' AND object_id = OBJECT_ID(N'dbo.KH_NGUOILIENHE'))
        CREATE UNIQUE INDEX UX_KH_NGUOILIENHE_Chinh ON dbo.KH_NGUOILIENHE (ChuDauTuId) WHERE IsChinh = 1 AND IsDeleted = 0;
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UX_KH_COHOI_Ma' AND object_id = OBJECT_ID(N'dbo.KH_COHOI'))
        CREATE UNIQUE INDEX UX_KH_COHOI_Ma ON dbo.KH_COHOI (MaCoHoi) WHERE IsDeleted = 0;
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_KH_COHOI_ChuDauTu' AND object_id = OBJECT_ID(N'dbo.KH_COHOI'))
        CREATE INDEX IX_KH_COHOI_ChuDauTu ON dbo.KH_COHOI (ChuDauTuId) WHERE IsDeleted = 0;
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_KH_COHOI_PhuTrach' AND object_id = OBJECT_ID(N'dbo.KH_COHOI'))
        CREATE INDEX IX_KH_COHOI_PhuTrach ON dbo.KH_COHOI (NguoiPhuTrachId, GiaiDoanId) WHERE IsDeleted = 0;
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_KH_COHOI_LICHSU_CoHoi' AND object_id = OBJECT_ID(N'dbo.KH_COHOI_LICHSU'))
        CREATE INDEX IX_KH_COHOI_LICHSU_CoHoi ON dbo.KH_COHOI_LICHSU (CoHoiId, NgayTao);
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_KH_CHAMSOC_ChuDauTu' AND object_id = OBJECT_ID(N'dbo.KH_CHAMSOC'))
        CREATE INDEX IX_KH_CHAMSOC_ChuDauTu ON dbo.KH_CHAMSOC (ChuDauTuId, ThoiGian) WHERE IsDeleted = 0;
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_KH_CHAMSOC_CoHoi' AND object_id = OBJECT_ID(N'dbo.KH_CHAMSOC'))
        CREATE INDEX IX_KH_CHAMSOC_CoHoi ON dbo.KH_CHAMSOC (CoHoiId) WHERE CoHoiId IS NOT NULL AND IsDeleted = 0;
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_KH_CHAMSOC_Nhac' AND object_id = OBJECT_ID(N'dbo.KH_CHAMSOC'))
        CREATE INDEX IX_KH_CHAMSOC_Nhac ON dbo.KH_CHAMSOC (NguoiPhuTrachId, NgayHenTiep) WHERE NgayHenTiep IS NOT NULL AND IsHoanThanh = 0 AND IsDeleted = 0;

    COMMIT TRANSACTION;
    PRINT N'Đã tạo xong.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- Kiểm tra: phải đủ 10 bảng
SELECT name AS TenBang, create_date AS NgayTao
FROM sys.tables
WHERE name IN (N'DM_DEXUATMUAHANG', N'DM_DEXUATMUAHANG_CHITIET', N'DM_DEXUATMUAHANG_BAOGIA', N'DM_DEXUATMUAHANG_LICHSU', N'DM_DEXUATMUAHANG_DINHKEM', N'SYS_GIAIDOANCOHOI', N'KH_NGUOILIENHE', N'KH_COHOI', N'KH_COHOI_LICHSU', N'KH_CHAMSOC')
ORDER BY name;
GO

/* ===== GỠ BỎ – xoá mất dữ liệu trong các bảng này, chỉ bôi đen và chạy khi thật sự cần =====
DROP TABLE IF EXISTS dbo.KH_CHAMSOC;
DROP TABLE IF EXISTS dbo.KH_COHOI_LICHSU;
DROP TABLE IF EXISTS dbo.KH_COHOI;
DROP TABLE IF EXISTS dbo.KH_NGUOILIENHE;
DROP TABLE IF EXISTS dbo.SYS_GIAIDOANCOHOI;
DROP TABLE IF EXISTS dbo.DM_DEXUATMUAHANG_DINHKEM;
DROP TABLE IF EXISTS dbo.DM_DEXUATMUAHANG_LICHSU;
DROP TABLE IF EXISTS dbo.DM_DEXUATMUAHANG_BAOGIA;
DROP TABLE IF EXISTS dbo.DM_DEXUATMUAHANG_CHITIET;
DROP TABLE IF EXISTS dbo.DM_DEXUATMUAHANG;
DELETE FROM dbo.SYS_LOAIPHIEUTAICHINH WHERE Id = 4 AND TenGoi = N'Đề xuất mua hàng';
*/
