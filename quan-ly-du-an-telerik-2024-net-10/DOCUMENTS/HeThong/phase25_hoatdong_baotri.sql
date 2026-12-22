/* ĐÃ CHẠY PROD + DEV 01/12/2026. Phase 25 (01/12/2026) — Đợt 1 nâng cấp theo Odoo (DOCUMENTS/RaSoat_Odoo_GAP_01-12.md). Chỉ THÊM bảng mới, chạy nhiều lần được. Tạo y hệt PROD + DEV.
   1) HT_HOATDONG: hoạt động và ghi chú dùng chung, gắn vào mọi bản ghi theo cặp RefType/RefId (tương đương Activities + Chatter của Odoo).
   2) TS_BAOTRI_KEHOACH + TS_BAOTRI_PHIEU: bảo trì định kỳ và phiếu sửa chữa tài sản, xe là một loại tài sản (tương đương Maintenance của Odoo).
   Dùng bởi REPONSITORY/HETHONG/HoatDongService.cs và REPONSITORY/QUANLYTAISAN/BaoTriTaiSanService.cs. */
IF OBJECT_ID('dbo.HT_HOATDONG','U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_HOATDONG (
        Id              uniqueidentifier NOT NULL CONSTRAINT PK_HT_HOATDONG PRIMARY KEY DEFAULT NEWID(),
        RefType         varchar(30)      NOT NULL,          -- DUAN, KHACHHANG, HOPDONG, TAISAN, HOADON, NHANSU, CONGVIEC...
        RefId           uniqueidentifier NOT NULL,
        RefTen          nvarchar(500)    NULL,              -- tên bản ghi tại thời điểm tạo (để hiện ở «Hoạt động của tôi» không cần join)
        RefUrl          nvarchar(500)    NULL,              -- đường dẫn mở lại bản ghi gốc
        Loai            varchar(20)      NOT NULL,          -- GHICHU, GOIDIEN, HOP, EMAIL, VIEC
        TieuDe          nvarchar(300)    NULL,
        NoiDung         nvarchar(max)    NULL,
        HanXuLy         datetime         NULL,
        NguoiDuocGiaoId uniqueidentifier NULL CONSTRAINT FK_HT_HOATDONG_TAIKHOAN REFERENCES dbo.TAIKHOAN(Id),
        TrangThai       tinyint          NOT NULL DEFAULT 0, -- 0 ghi chú (không cần xử lý), 1 chờ, 2 xong, 3 huỷ
        KetQua          nvarchar(2000)   NULL,
        NgayXong        datetime         NULL,
        NguoiXong       varchar(256)     NULL,
        NgayTao         datetime         NOT NULL DEFAULT GETDATE(),
        NguoiTao        varchar(256)     NULL,
        NgaySua         datetime         NULL,
        NguoiSua        varchar(256)     NULL,
        IsDeleted       bit              NOT NULL DEFAULT 0
    );
    CREATE INDEX IX_HT_HOATDONG_Ref ON dbo.HT_HOATDONG (RefType, RefId) WHERE IsDeleted = 0;
    CREATE INDEX IX_HT_HOATDONG_Giao ON dbo.HT_HOATDONG (NguoiDuocGiaoId, TrangThai, HanXuLy) WHERE IsDeleted = 0;
END
GO
IF OBJECT_ID('dbo.TS_BAOTRI_KEHOACH','U') IS NULL
BEGIN
    CREATE TABLE dbo.TS_BAOTRI_KEHOACH (
        Id              uniqueidentifier NOT NULL CONSTRAINT PK_TS_BAOTRI_KEHOACH PRIMARY KEY DEFAULT NEWID(),
        TaiSanId        uniqueidentifier NOT NULL CONSTRAINT FK_TS_BAOTRI_KEHOACH_TS REFERENCES dbo.THONGTINTAISAN(Id),
        NoiDung         nvarchar(500)    NOT NULL,          -- VD: Bảo dưỡng định kỳ, thay dầu, vệ sinh máy, đăng kiểm xe
        ChuKy           int              NOT NULL,          -- số đơn vị
        DonViChuKy      char(1)          NOT NULL DEFAULT 'T', -- N ngày, T tháng
        NgayKeTiep      date             NOT NULL,
        NguoiPhuTrachId uniqueidentifier NULL CONSTRAINT FK_TS_BAOTRI_KEHOACH_TK REFERENCES dbo.TAIKHOAN(Id),
        ChiPhiDuKien    decimal(18,0)    NULL,
        GhiChu          nvarchar(1000)   NULL,
        IsActived       bit              NOT NULL DEFAULT 1,
        NgayTao         datetime         NOT NULL DEFAULT GETDATE(),
        NguoiTao        varchar(256)     NULL,
        NgaySua         datetime         NULL,
        NguoiSua        varchar(256)     NULL,
        IsDeleted       bit              NOT NULL DEFAULT 0
    );
    CREATE INDEX IX_TS_BAOTRI_KEHOACH_Han ON dbo.TS_BAOTRI_KEHOACH (NgayKeTiep) INCLUDE (TaiSanId) WHERE IsDeleted = 0 AND IsActived = 1;
END
GO
IF OBJECT_ID('dbo.TS_BAOTRI_PHIEU','U') IS NULL
BEGIN
    CREATE TABLE dbo.TS_BAOTRI_PHIEU (
        Id              uniqueidentifier NOT NULL CONSTRAINT PK_TS_BAOTRI_PHIEU PRIMARY KEY DEFAULT NEWID(),
        SoPhieu         varchar(30)      NOT NULL,
        TaiSanId        uniqueidentifier NOT NULL CONSTRAINT FK_TS_BAOTRI_PHIEU_TS REFERENCES dbo.THONGTINTAISAN(Id),
        KeHoachId       uniqueidentifier NULL CONSTRAINT FK_TS_BAOTRI_PHIEU_KH REFERENCES dbo.TS_BAOTRI_KEHOACH(Id),
        Loai            varchar(10)      NOT NULL,          -- DINHKY, SUACHUA
        TieuDe          nvarchar(500)    NOT NULL,
        MoTa            nvarchar(max)    NULL,
        MucUuTien       tinyint          NOT NULL DEFAULT 2, -- 1 thấp, 2 bình thường, 3 cao, 4 khẩn
        TrangThai       tinyint          NOT NULL DEFAULT 0, -- 0 mới, 1 đang xử lý, 2 xong, 3 huỷ
        NgayYeuCau      datetime         NOT NULL DEFAULT GETDATE(),
        NgayBatDau      datetime         NULL,
        NgayHoanThanh   datetime         NULL,
        SoGioNgung      decimal(9,2)     NULL,              -- thời gian tài sản ngừng hoạt động
        NguoiXuLyId     uniqueidentifier NULL CONSTRAINT FK_TS_BAOTRI_PHIEU_TK REFERENCES dbo.TAIKHOAN(Id),
        DonViSuaChua    nvarchar(300)    NULL,
        ChiPhi          decimal(18,0)    NULL,
        KetQua          nvarchar(2000)   NULL,
        NgayTao         datetime         NOT NULL DEFAULT GETDATE(),
        NguoiTao        varchar(256)     NULL,
        NgaySua         datetime         NULL,
        NguoiSua        varchar(256)     NULL,
        IsDeleted       bit              NOT NULL DEFAULT 0
    );
    CREATE INDEX IX_TS_BAOTRI_PHIEU_TS ON dbo.TS_BAOTRI_PHIEU (TaiSanId, TrangThai) WHERE IsDeleted = 0;
END
GO
