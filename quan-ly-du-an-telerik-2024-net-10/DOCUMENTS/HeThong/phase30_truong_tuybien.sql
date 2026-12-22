/* ĐÃ CHẠY PROD + DEV 01/12/2026. Phase 30 (01/12/2026). Trường tuỳ biến (custom fields: ClickUp, Jira, Base) cho công việc / dự án / bản ghi bất kỳ theo RefType.
   Script chỉ THÊM bảng mới, chạy lại nhiều lần được. Tạo y hệt trên PROD và DEV. Dùng bởi REPONSITORY/DUAN/CongViecMoRongService.cs (truong-*). */
IF OBJECT_ID('dbo.HT_TRUONG_TUYBIEN','U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_TRUONG_TUYBIEN (
        Id        uniqueidentifier NOT NULL CONSTRAINT PK_HT_TRUONG_TUYBIEN PRIMARY KEY DEFAULT NEWID(),
        RefType   varchar(30)      NOT NULL,          -- CONGVIEC, DUAN…
        Ten       nvarchar(100)    NOT NULL,
        Kieu      varchar(10)      NOT NULL,          -- TEXT, SO, NGAY, CHON, CO (có/không)
        LuaChon   nvarchar(1000)   NULL,              -- CHON: các lựa chọn cách nhau bởi dấu ;
        BatBuoc   bit              NOT NULL DEFAULT 0,
        ThuTu     int              NOT NULL DEFAULT 100,
        IsActived bit              NOT NULL DEFAULT 1,
        NgayTao   datetime         NOT NULL DEFAULT GETDATE(),
        NguoiTao  varchar(256)     NULL,
        IsDeleted bit              NOT NULL DEFAULT 0
    );
END
GO
IF OBJECT_ID('dbo.HT_TRUONG_GIATRI','U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_TRUONG_GIATRI (
        TruongId  uniqueidentifier NOT NULL CONSTRAINT FK_HT_TRUONG_GIATRI_T REFERENCES dbo.HT_TRUONG_TUYBIEN(Id),
        RefId     uniqueidentifier NOT NULL,
        GiaTri    nvarchar(1000)   NULL,
        NgaySua   datetime         NOT NULL DEFAULT GETDATE(),
        NguoiSua  varchar(256)     NULL,
        CONSTRAINT PK_HT_TRUONG_GIATRI PRIMARY KEY (TruongId, RefId)
    );
    CREATE INDEX IX_HT_TRUONG_GIATRI_Ref ON dbo.HT_TRUONG_GIATRI (RefId);
END
GO
