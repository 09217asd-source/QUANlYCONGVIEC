/* ĐÃ CHẠY PROD + DEV 01/12/2026. Phase 29 (01/12/2026). Kho tài liệu chung (Odoo Documents, 1Office Tài liệu, Base Drive): thư mục nhiều cấp, tệp có phiên bản.
   Phạm vi kế thừa theo thư mục gốc: CONGTY (mọi người xem) · PHONGBAN (người cùng TAIKHOAN.PhongBanId xem) · RIENG (chỉ người tạo).
   Script chỉ THÊM bảng mới, chạy lại nhiều lần được. Tạo y hệt trên PROD và DEV. Dùng bởi REPONSITORY/HETHONG/KhoTaiLieuService.cs. */
IF OBJECT_ID('dbo.HT_TAILIEU_THUMUC','U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_TAILIEU_THUMUC (
        Id         uniqueidentifier NOT NULL CONSTRAINT PK_HT_TAILIEU_THUMUC PRIMARY KEY DEFAULT NEWID(),
        ChaId      uniqueidentifier NULL CONSTRAINT FK_HT_TAILIEU_THUMUC_CHA REFERENCES dbo.HT_TAILIEU_THUMUC(Id),
        Ten        nvarchar(200)    NOT NULL,
        PhamVi     varchar(10)      NOT NULL,          -- CONGTY · PHONGBAN · RIENG
        PhongBanId uniqueidentifier NULL,
        NgayTao    datetime         NOT NULL DEFAULT GETDATE(),
        NguoiTao   varchar(256)     NULL,
        IsDeleted  bit              NOT NULL DEFAULT 0
    );
    CREATE INDEX IX_HT_TAILIEU_THUMUC_Cha ON dbo.HT_TAILIEU_THUMUC (ChaId) WHERE IsDeleted = 0;
END
GO
IF OBJECT_ID('dbo.HT_TAILIEU','U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_TAILIEU (
        Id        uniqueidentifier NOT NULL CONSTRAINT PK_HT_TAILIEU PRIMARY KEY DEFAULT NEWID(),
        ThuMucId  uniqueidentifier NOT NULL CONSTRAINT FK_HT_TAILIEU_TM REFERENCES dbo.HT_TAILIEU_THUMUC(Id),
        TenFile   nvarchar(500)    NOT NULL,
        LoaiFile  nvarchar(200)    NULL,
        KichThuoc bigint           NOT NULL DEFAULT 0,
        NoiDung   varbinary(max)   NOT NULL,
        MoTa      nvarchar(1000)   NULL,
        PhienBan  int              NOT NULL DEFAULT 1,
        BanCuId   uniqueidentifier NULL,              -- bản trước (khi tải lên đè tệp cùng tên)
        LaBanMoi  bit              NOT NULL DEFAULT 1,
        NgayTao   datetime         NOT NULL DEFAULT GETDATE(),
        NguoiTao  varchar(256)     NULL,
        IsDeleted bit              NOT NULL DEFAULT 0,
        NgayXoa   datetime         NULL,
        NguoiXoa  varchar(256)     NULL
    );
    CREATE INDEX IX_HT_TAILIEU_TM ON dbo.HT_TAILIEU (ThuMucId, LaBanMoi) INCLUDE (TenFile, KichThuoc, NgayTao) WHERE IsDeleted = 0;
END
GO
