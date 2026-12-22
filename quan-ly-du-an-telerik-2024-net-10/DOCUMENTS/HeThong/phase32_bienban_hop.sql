/* ĐÃ CHẠY PROD + DEV 01/12/2026. Phase 32 (01/12/2026). Biên bản cuộc họp (Base Meeting, 1Office Biên bản họp): chương trình, thành phần, kết luận và việc cần làm.
   Mỗi việc cần làm có thể được tạo thành công việc trong QLCV (DUAN_QUANLYCONGVIEC). Cuộc họp nối được với lượt đặt phòng (HT_PHONGHOP_DAT).
   Script chỉ THÊM bảng mới, chạy lại nhiều lần được. Tạo y hệt trên PROD và DEV. */
IF OBJECT_ID('dbo.HT_CUOCHOP','U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_CUOCHOP (
        Id         uniqueidentifier NOT NULL CONSTRAINT PK_HT_CUOCHOP PRIMARY KEY DEFAULT NEWID(),
        TieuDe     nvarchar(300)    NOT NULL,
        ThoiGian   datetime         NOT NULL,
        DiaDiem    nvarchar(300)    NULL,
        DatPhongId uniqueidentifier NULL CONSTRAINT FK_HT_CUOCHOP_DAT REFERENCES dbo.HT_PHONGHOP_DAT(Id),
        DuAnId     uniqueidentifier NULL CONSTRAINT FK_HT_CUOCHOP_DA REFERENCES dbo.DUAN_QUANLYDUAN(Id),
        ChuTriId   uniqueidentifier NULL CONSTRAINT FK_HT_CUOCHOP_CT REFERENCES dbo.TAIKHOAN(Id),
        ThuKyId    uniqueidentifier NULL CONSTRAINT FK_HT_CUOCHOP_TK REFERENCES dbo.TAIKHOAN(Id),
        ThanhPhan  nvarchar(2000)   NULL,
        ChuongTrinh nvarchar(max)   NULL,
        NoiDung    nvarchar(max)    NULL,
        KetLuan    nvarchar(max)    NULL,
        TrangThai  tinyint          NOT NULL DEFAULT 0,   -- 0 nháp, 1 đã chốt
        NgayTao    datetime         NOT NULL DEFAULT GETDATE(),
        NguoiTao   varchar(256)     NULL,
        NgaySua    datetime         NULL,
        NguoiSua   varchar(256)     NULL,
        IsDeleted  bit              NOT NULL DEFAULT 0
    );
    CREATE INDEX IX_HT_CUOCHOP_TG ON dbo.HT_CUOCHOP (ThoiGian DESC) WHERE IsDeleted = 0;
END
GO
IF OBJECT_ID('dbo.HT_CUOCHOP_VIEC','U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_CUOCHOP_VIEC (
        Id              uniqueidentifier NOT NULL CONSTRAINT PK_HT_CUOCHOP_VIEC PRIMARY KEY DEFAULT NEWID(),
        CuocHopId       uniqueidentifier NOT NULL CONSTRAINT FK_HT_CUOCHOP_VIEC_CH REFERENCES dbo.HT_CUOCHOP(Id),
        NoiDung         nvarchar(500)    NOT NULL,
        NguoiThucHienId uniqueidentifier NULL CONSTRAINT FK_HT_CUOCHOP_VIEC_TK REFERENCES dbo.TAIKHOAN(Id),
        HanXuLy         date             NULL,
        CongViecId      uniqueidentifier NULL,      -- công việc QLCV đã tạo từ mục này
        ThuTu           int              NOT NULL DEFAULT 0,
        IsDeleted       bit              NOT NULL DEFAULT 0
    );
    CREATE INDEX IX_HT_CUOCHOP_VIEC_CH ON dbo.HT_CUOCHOP_VIEC (CuocHopId) WHERE IsDeleted = 0;
END
GO
