/* ĐÃ CHẠY PROD + DEV 01/12/2026. Phase 28 (01/12/2026). Nâng cấp theo Base Wework, MISA AMIS, 1Office, ClickUp, Jira (DOCUMENTS/RaSoat_Base_AMIS_1Office_ClickUp_Jira_01-12.md).
   Script chỉ THÊM bảng mới, chạy lại nhiều lần được. Tạo y hệt trên PROD và DEV.
   1) DUAN_CONGVIEC_CHECKLIST: danh sách mục cần làm trong một công việc.
   2) DUAN_CONGVIEC_THEODOI: người theo dõi công việc (watcher).
   3) HT_NHAN + HT_NHAN_GAN: nhãn (tag) dùng chung, gắn theo RefType/RefId (CONGVIEC, DUAN…).
   4) HT_OKR_MUCTIEU + HT_OKR_KETQUA: OKR. Mục tiêu theo cây công ty → phòng ban → cá nhân; kết quả then chốt đo bằng số, hoặc tự tính theo công việc gắn kèm. */
IF OBJECT_ID('dbo.DUAN_CONGVIEC_CHECKLIST','U') IS NULL
BEGIN
    CREATE TABLE dbo.DUAN_CONGVIEC_CHECKLIST (
        Id         uniqueidentifier NOT NULL CONSTRAINT PK_DUAN_CONGVIEC_CHECKLIST PRIMARY KEY DEFAULT NEWID(),
        CongViecId uniqueidentifier NOT NULL CONSTRAINT FK_DUAN_CONGVIEC_CHECKLIST_CV REFERENCES dbo.DUAN_QUANLYCONGVIEC(Id),
        NoiDung    nvarchar(500)    NOT NULL,
        ThuTu      int              NOT NULL DEFAULT 0,
        IsXong     bit              NOT NULL DEFAULT 0,
        NguoiXong  varchar(256)     NULL,
        NgayXong   datetime         NULL,
        NgayTao    datetime         NOT NULL DEFAULT GETDATE(),
        NguoiTao   varchar(256)     NULL,
        IsDeleted  bit              NOT NULL DEFAULT 0
    );
    CREATE INDEX IX_DUAN_CONGVIEC_CHECKLIST_CV ON dbo.DUAN_CONGVIEC_CHECKLIST (CongViecId) WHERE IsDeleted = 0;
END
GO
IF OBJECT_ID('dbo.DUAN_CONGVIEC_THEODOI','U') IS NULL
BEGIN
    CREATE TABLE dbo.DUAN_CONGVIEC_THEODOI (
        CongViecId uniqueidentifier NOT NULL CONSTRAINT FK_DUAN_CONGVIEC_THEODOI_CV REFERENCES dbo.DUAN_QUANLYCONGVIEC(Id),
        TaiKhoanId uniqueidentifier NOT NULL CONSTRAINT FK_DUAN_CONGVIEC_THEODOI_TK REFERENCES dbo.TAIKHOAN(Id),
        NgayTao    datetime         NOT NULL DEFAULT GETDATE(),
        NguoiTao   varchar(256)     NULL,
        CONSTRAINT PK_DUAN_CONGVIEC_THEODOI PRIMARY KEY (CongViecId, TaiKhoanId)
    );
    CREATE INDEX IX_DUAN_CONGVIEC_THEODOI_TK ON dbo.DUAN_CONGVIEC_THEODOI (TaiKhoanId);
END
GO
IF OBJECT_ID('dbo.HT_NHAN','U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_NHAN (
        Id        uniqueidentifier NOT NULL CONSTRAINT PK_HT_NHAN PRIMARY KEY DEFAULT NEWID(),
        Ten       nvarchar(60)     NOT NULL,
        Mau       varchar(10)      NULL,
        NgayTao   datetime         NOT NULL DEFAULT GETDATE(),
        NguoiTao  varchar(256)     NULL,
        IsDeleted bit              NOT NULL DEFAULT 0
    );
    CREATE UNIQUE INDEX UX_HT_NHAN_Ten ON dbo.HT_NHAN (Ten) WHERE IsDeleted = 0;
END
GO
IF OBJECT_ID('dbo.HT_NHAN_GAN','U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_NHAN_GAN (
        NhanId   uniqueidentifier NOT NULL CONSTRAINT FK_HT_NHAN_GAN_N REFERENCES dbo.HT_NHAN(Id),
        RefType  varchar(30)      NOT NULL,
        RefId    uniqueidentifier NOT NULL,
        NgayTao  datetime         NOT NULL DEFAULT GETDATE(),
        NguoiTao varchar(256)     NULL,
        CONSTRAINT PK_HT_NHAN_GAN PRIMARY KEY (NhanId, RefType, RefId)
    );
    CREATE INDEX IX_HT_NHAN_GAN_Ref ON dbo.HT_NHAN_GAN (RefType, RefId);
END
GO
IF OBJECT_ID('dbo.HT_OKR_MUCTIEU','U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_OKR_MUCTIEU (
        Id              uniqueidentifier NOT NULL CONSTRAINT PK_HT_OKR_MUCTIEU PRIMARY KEY DEFAULT NEWID(),
        Ky              varchar(10)      NOT NULL,          -- 2026, 2026-Q4, 2026-12
        CapDo           varchar(10)      NOT NULL,          -- CONGTY, PHONGBAN, CANHAN
        ChaId           uniqueidentifier NULL CONSTRAINT FK_HT_OKR_MUCTIEU_CHA REFERENCES dbo.HT_OKR_MUCTIEU(Id),
        TieuDe          nvarchar(500)    NOT NULL,
        MoTa            nvarchar(2000)   NULL,
        NguoiPhuTrachId uniqueidentifier NULL CONSTRAINT FK_HT_OKR_MUCTIEU_TK REFERENCES dbo.TAIKHOAN(Id),
        PhongBanId      uniqueidentifier NULL,
        TrangThai       tinyint          NOT NULL DEFAULT 1, -- 1 đang chạy, 2 đã đóng
        NgayTao         datetime         NOT NULL DEFAULT GETDATE(),
        NguoiTao        varchar(256)     NULL,
        NgaySua         datetime         NULL,
        NguoiSua        varchar(256)     NULL,
        IsDeleted       bit              NOT NULL DEFAULT 0
    );
    CREATE INDEX IX_HT_OKR_MUCTIEU_Ky ON dbo.HT_OKR_MUCTIEU (Ky, CapDo) WHERE IsDeleted = 0;
END
GO
IF OBJECT_ID('dbo.HT_OKR_KETQUA','U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_OKR_KETQUA (
        Id              uniqueidentifier NOT NULL CONSTRAINT PK_HT_OKR_KETQUA PRIMARY KEY DEFAULT NEWID(),
        MucTieuId       uniqueidentifier NOT NULL CONSTRAINT FK_HT_OKR_KETQUA_MT REFERENCES dbo.HT_OKR_MUCTIEU(Id),
        TieuDe          nvarchar(500)    NOT NULL,
        CachDo          varchar(10)      NOT NULL DEFAULT 'SO',  -- SO (nhập số) · CONGVIEC (tỷ lệ việc gắn nhãn OKR đã hoàn thành)
        GiaTriDau       decimal(18,2)    NOT NULL DEFAULT 0,
        GiaTriDich      decimal(18,2)    NOT NULL DEFAULT 100,
        GiaTriHienTai   decimal(18,2)    NOT NULL DEFAULT 0,
        DonVi           nvarchar(30)     NULL,
        NhanId          uniqueidentifier NULL CONSTRAINT FK_HT_OKR_KETQUA_NHAN REFERENCES dbo.HT_NHAN(Id), -- CachDo CONGVIEC: đếm việc có nhãn này
        TrongSo         decimal(9,2)     NOT NULL DEFAULT 1,
        NguoiPhuTrachId uniqueidentifier NULL CONSTRAINT FK_HT_OKR_KETQUA_TK REFERENCES dbo.TAIKHOAN(Id),
        NgayCapNhat     datetime         NULL,
        NgayTao         datetime         NOT NULL DEFAULT GETDATE(),
        NguoiTao        varchar(256)     NULL,
        IsDeleted       bit              NOT NULL DEFAULT 0
    );
    CREATE INDEX IX_HT_OKR_KETQUA_MT ON dbo.HT_OKR_KETQUA (MucTieuId) WHERE IsDeleted = 0;
END
GO
