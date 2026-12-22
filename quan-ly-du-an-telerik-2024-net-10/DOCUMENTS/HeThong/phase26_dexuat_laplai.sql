/* ĐÃ CHẠY PROD + DEV 01/12/2026. Phase 26 (01/12/2026). Nâng cấp theo Base Wework, MISA AMIS Công việc và 1Office (DOCUMENTS/RaSoat_Base_AMIS_1Office_01-12.md).
   Script chỉ THÊM bảng mới, chạy lại nhiều lần được. Tạo y hệt trên PROD và DEV.
   1) HT_DEXUAT + HT_DEXUAT_BUOC: đề xuất / phê duyệt nhiều cấp dùng chung (xin nghỉ ngoài quy định, mua sắm nhỏ, mượn xe, ngoại lệ…).
   2) DUAN_CONGVIEC_LAPLAI: mẫu công việc lặp lại. Job BE sinh công việc vào DUAN_QUANLYCONGVIEC khi đến kỳ. */
IF OBJECT_ID('dbo.HT_DEXUAT','U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_DEXUAT (
        Id          uniqueidentifier NOT NULL CONSTRAINT PK_HT_DEXUAT PRIMARY KEY DEFAULT NEWID(),
        SoDeXuat    varchar(30)      NOT NULL,
        Loai        nvarchar(100)    NOT NULL,          -- loại tự do có gợi ý: Mua sắm, Mượn xe/thiết bị, Công tác, Thanh toán nhỏ, Ngoại lệ chính sách, Khác
        TieuDe      nvarchar(500)    NOT NULL,
        NoiDung     nvarchar(max)    NULL,
        SoTien      decimal(18,0)    NULL,
        TuNgay      date             NULL,
        DenNgay     date             NULL,
        DuAnId      uniqueidentifier NULL CONSTRAINT FK_HT_DEXUAT_DUAN REFERENCES dbo.DUAN_QUANLYDUAN(Id),
        NguoiDeXuatId uniqueidentifier NOT NULL CONSTRAINT FK_HT_DEXUAT_TK REFERENCES dbo.TAIKHOAN(Id),
        TrangThai   tinyint          NOT NULL DEFAULT 1, -- 0 nháp, 1 chờ duyệt, 2 đã duyệt, 3 từ chối, 4 rút lại
        BuocHienTai int              NOT NULL DEFAULT 1,
        NgayGui     datetime         NULL,
        NgayKetThuc datetime         NULL,
        NgayTao     datetime         NOT NULL DEFAULT GETDATE(),
        NguoiTao    varchar(256)     NULL,
        NgaySua     datetime         NULL,
        NguoiSua    varchar(256)     NULL,
        IsDeleted   bit              NOT NULL DEFAULT 0
    );
    CREATE INDEX IX_HT_DEXUAT_Nguoi ON dbo.HT_DEXUAT (NguoiDeXuatId, TrangThai) WHERE IsDeleted = 0;
END
GO
IF OBJECT_ID('dbo.HT_DEXUAT_BUOC','U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_DEXUAT_BUOC (
        Id          uniqueidentifier NOT NULL CONSTRAINT PK_HT_DEXUAT_BUOC PRIMARY KEY DEFAULT NEWID(),
        DeXuatId    uniqueidentifier NOT NULL CONSTRAINT FK_HT_DEXUAT_BUOC_DX REFERENCES dbo.HT_DEXUAT(Id),
        Buoc        int              NOT NULL,          -- 1, 2, 3… duyệt lần lượt
        NguoiDuyetId uniqueidentifier NOT NULL CONSTRAINT FK_HT_DEXUAT_BUOC_TK REFERENCES dbo.TAIKHOAN(Id),
        KetQua      tinyint          NOT NULL DEFAULT 0, -- 0 chờ, 1 duyệt, 2 từ chối
        YKien       nvarchar(2000)   NULL,
        NgayDuyet   datetime         NULL
    );
    CREATE INDEX IX_HT_DEXUAT_BUOC_Duyet ON dbo.HT_DEXUAT_BUOC (NguoiDuyetId, KetQua) INCLUDE (DeXuatId, Buoc);
    CREATE INDEX IX_HT_DEXUAT_BUOC_DX ON dbo.HT_DEXUAT_BUOC (DeXuatId, Buoc);
END
GO
IF OBJECT_ID('dbo.DUAN_CONGVIEC_LAPLAI','U') IS NULL
BEGIN
    CREATE TABLE dbo.DUAN_CONGVIEC_LAPLAI (
        Id              uniqueidentifier NOT NULL CONSTRAINT PK_DUAN_CONGVIEC_LAPLAI PRIMARY KEY DEFAULT NEWID(),
        TenCongViec     nvarchar(500)    NOT NULL,
        GhiChu          nvarchar(max)    NULL,
        DuAnId          uniqueidentifier NOT NULL CONSTRAINT FK_DUAN_CONGVIEC_LAPLAI_DA REFERENCES dbo.DUAN_QUANLYDUAN(Id),
        NguoiThucHienId uniqueidentifier NULL CONSTRAINT FK_DUAN_CONGVIEC_LAPLAI_TH REFERENCES dbo.TAIKHOAN(Id),
        NguoiKiemTraId  uniqueidentifier NULL CONSTRAINT FK_DUAN_CONGVIEC_LAPLAI_KT REFERENCES dbo.TAIKHOAN(Id),
        GioCongDuKien   decimal(9,2)     NULL,
        SoNgayHan       int              NOT NULL DEFAULT 0, -- hạn = ngày sinh + số ngày
        ChuKy           char(1)          NOT NULL,          -- N ngày, T tuần, M tháng
        BuocLap         int              NOT NULL DEFAULT 1, -- mỗi bao nhiêu ngày/tuần/tháng
        NgayTrongTuan   varchar(20)      NULL,              -- tuần: danh sách 1..7 (1 = Thứ 2), VD '1,3,5'
        NgayTrongThang  int              NULL,              -- tháng: ngày 1..31 (lớn hơn số ngày của tháng → ngày cuối tháng)
        NgayBatDau      date             NOT NULL,
        NgayKetThuc     date             NULL,
        NgayKeTiep      date             NOT NULL,
        LanSinhCuoi     datetime         NULL,
        SoLanDaSinh     int              NOT NULL DEFAULT 0,
        IsActived       bit              NOT NULL DEFAULT 1,
        NgayTao         datetime         NOT NULL DEFAULT GETDATE(),
        NguoiTao        varchar(256)     NULL,
        NgaySua         datetime         NULL,
        NguoiSua        varchar(256)     NULL,
        IsDeleted       bit              NOT NULL DEFAULT 0
    );
    CREATE INDEX IX_DUAN_CONGVIEC_LAPLAI_KeTiep ON dbo.DUAN_CONGVIEC_LAPLAI (NgayKeTiep) WHERE IsDeleted = 0 AND IsActived = 1;
END
GO
