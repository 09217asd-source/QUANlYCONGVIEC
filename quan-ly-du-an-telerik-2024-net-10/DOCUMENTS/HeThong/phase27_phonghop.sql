/* ĐÃ CHẠY PROD + DEV 01/12/2026. Phase 27 (01/12/2026). Đặt phòng họp / thiết bị dùng chung (Base, MISA AMIS, 1Office), tài nguyên: phòng, máy chiếu, xe…
   Script chỉ THÊM bảng mới, chạy lại nhiều lần được. Tạo y hệt trên PROD và DEV.
   Phần chặn trùng giờ nằm ở service (REPONSITORY/HETHONG/PhongHopService.cs). */
IF OBJECT_ID('dbo.HT_PHONGHOP','U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_PHONGHOP (
        Id        uniqueidentifier NOT NULL CONSTRAINT PK_HT_PHONGHOP PRIMARY KEY DEFAULT NEWID(),
        Ten       nvarchar(200)    NOT NULL,
        Loai      nvarchar(50)     NOT NULL DEFAULT N'Phòng họp',   -- Phòng họp · Thiết bị · Xe
        ViTri     nvarchar(300)    NULL,
        SucChua   int              NULL,
        ThietBi   nvarchar(500)    NULL,
        Mau       varchar(10)      NULL,
        IsActived bit              NOT NULL DEFAULT 1,
        ThuTu     int              NOT NULL DEFAULT 100,
        NgayTao   datetime         NOT NULL DEFAULT GETDATE(),
        NguoiTao  varchar(256)     NULL,
        IsDeleted bit              NOT NULL DEFAULT 0
    );
END
GO
IF OBJECT_ID('dbo.HT_PHONGHOP_DAT','U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_PHONGHOP_DAT (
        Id        uniqueidentifier NOT NULL CONSTRAINT PK_HT_PHONGHOP_DAT PRIMARY KEY DEFAULT NEWID(),
        PhongId   uniqueidentifier NOT NULL CONSTRAINT FK_HT_PHONGHOP_DAT_P REFERENCES dbo.HT_PHONGHOP(Id),
        TieuDe    nvarchar(300)    NOT NULL,
        TuLuc     datetime         NOT NULL,
        DenLuc    datetime         NOT NULL,
        NguoiDatId uniqueidentifier NOT NULL CONSTRAINT FK_HT_PHONGHOP_DAT_TK REFERENCES dbo.TAIKHOAN(Id),
        ThanhPhan nvarchar(1000)   NULL,
        DuAnId    uniqueidentifier NULL CONSTRAINT FK_HT_PHONGHOP_DAT_DA REFERENCES dbo.DUAN_QUANLYDUAN(Id),
        GhiChu    nvarchar(1000)   NULL,
        TrangThai tinyint          NOT NULL DEFAULT 1,   -- 1 đã đặt, 2 đã huỷ
        NgayTao   datetime         NOT NULL DEFAULT GETDATE(),
        NguoiTao  varchar(256)     NULL,
        NgaySua   datetime         NULL,
        NguoiSua  varchar(256)     NULL,
        CONSTRAINT CK_HT_PHONGHOP_DAT_TG CHECK (DenLuc > TuLuc)
    );
    CREATE INDEX IX_HT_PHONGHOP_DAT_TG ON dbo.HT_PHONGHOP_DAT (PhongId, TuLuc, DenLuc) WHERE TrangThai = 1;
END
GO
