/* =====================================================================
   SmartBee QLDA 360 - Phase 2: lớp dữ liệu ĐẤU THẦU -> HỢP ĐỒNG
   Nguyên tắc: nâng cấp tại chỗ + LIÊN KẾT thực thể sẵn có.
   - Mọi bảng FK DuAnId -> DUAN_QUANLYDUAN(Id).
   - Đính kèm/ghi chú TÁI DÙNG mẫu đa hình RefId/RefType sẵn có
     (MODELTepDinhKem) -> KHÔNG tạo bảng tệp mới. RefType gợi ý:
     'GoiThau' | 'HopDongDA' | 'PhuLucHD' | 'DotThanhToan'.
   - LoaiHopDongId -> DM_LOAIHOPDONG(Id); nhân sự -> THONGTINNHANSU(Id).
   Chạy DEV (QUANLYDUAN_2024_DEV) trước. PROD: CHỈ chạy sau khi được duyệt.
   Idempotent: IF NOT EXISTS. Audit cột theo chuẩn bảng hiện có.
   ===================================================================== */

/* 1) GÓI THẦU - gắn dự án */
IF OBJECT_ID('dbo.DUAN_QUANLYDUAN_GOITHAU','U') IS NULL
CREATE TABLE dbo.DUAN_QUANLYDUAN_GOITHAU(
    Id              uniqueidentifier NOT NULL DEFAULT NEWID() PRIMARY KEY,
    DuAnId          uniqueidentifier NOT NULL,          -- FK DUAN_QUANLYDUAN
    MaGoiThau       nvarchar(100)    NULL,
    TenGoiThau      nvarchar(1000)   NOT NULL,
    LoaiMuaSam      int              NULL,              -- 1=Mua sắm vật tư, 2=Giao thầu thi công
    HinhThucLuaChon int              NULL,              -- 1=Rộng rãi,2=Hạn chế,3=Chỉ định,4=Chào giá...
    GiaGoiThau      float            NULL,
    NguonVon        nvarchar(1000)   NULL,
    TrangThai       int              NULL,              -- 1=Chuẩn bị,2=Mời thầu,3=Chấm thầu,4=Đã giao,5=Hủy
    NgayMoiThau     datetime         NULL,
    NgayDongThau    datetime         NULL,
    NgayChonThau    datetime         NULL,
    NgayKyHD        datetime         NULL,
    SoNhaThauNop    int              NULL,
    GhiChu          nvarchar(max)    NULL,
    NgayTao         datetime         NOT NULL DEFAULT GETDATE(),
    NguoiTao        varchar(256)     NULL,
    NgaySua         datetime         NULL,
    NguoiSua        varchar(256)     NULL,
    NgayXoa         datetime         NULL,
    NguoiXoa        varchar(256)     NULL,
    IsActived       bit              NOT NULL DEFAULT 1,
    IsDeleted       bit              NOT NULL DEFAULT 0
);
GO
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_GOITHAU_DUAN')
ALTER TABLE dbo.DUAN_QUANLYDUAN_GOITHAU WITH NOCHECK
    ADD CONSTRAINT FK_GOITHAU_DUAN FOREIGN KEY(DuAnId) REFERENCES dbo.DUAN_QUANLYDUAN(Id);
GO
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE name='IX_GOITHAU_DuAnId')
CREATE INDEX IX_GOITHAU_DuAnId ON dbo.DUAN_QUANLYDUAN_GOITHAU(DuAnId) WHERE IsDeleted=0;
GO

/* 2) HỢP ĐỒNG - gắn dự án (và gói thầu nếu có) */
IF OBJECT_ID('dbo.DUAN_QUANLYDUAN_HOPDONG','U') IS NULL
CREATE TABLE dbo.DUAN_QUANLYDUAN_HOPDONG(
    Id              uniqueidentifier NOT NULL DEFAULT NEWID() PRIMARY KEY,
    DuAnId          uniqueidentifier NOT NULL,          -- FK DUAN_QUANLYDUAN
    GoiThauId       uniqueidentifier NULL,              -- FK GOITHAU (tùy chọn)
    SoHopDong       nvarchar(200)    NULL,
    TenHopDong      nvarchar(1000)   NULL,
    LoaiHopDongId   uniqueidentifier NULL,              -- FK DM_LOAIHOPDONG
    NhaThau         nvarchar(1000)   NULL,              -- tên (nhập tay) khi chưa chuẩn hóa đơn vị
    NhaThauId       uniqueidentifier NULL,              -- FK đơn vị (khi có danh mục)
    GiaTriHopDong   float            NULL,
    NgayKy          datetime         NULL,
    HieuLuc_TuNgay  datetime         NULL,
    HieuLuc_DenNgay datetime         NULL,
    BaoHanh_TuNgay  datetime         NULL,
    BaoHanh_DenNgay datetime         NULL,
    TrangThai       int              NULL,              -- 1=Dự thảo,2=Đã ký,3=Đang thực hiện,4=Hoàn thành,5=Thanh lý
    GhiChu          nvarchar(max)    NULL,
    NgayTao         datetime         NOT NULL DEFAULT GETDATE(),
    NguoiTao        varchar(256)     NULL,
    NgaySua         datetime         NULL,
    NguoiSua        varchar(256)     NULL,
    NgayXoa         datetime         NULL,
    NguoiXoa        varchar(256)     NULL,
    IsActived       bit              NOT NULL DEFAULT 1,
    IsDeleted       bit              NOT NULL DEFAULT 0
);
GO
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_HOPDONG_DUAN')
ALTER TABLE dbo.DUAN_QUANLYDUAN_HOPDONG WITH NOCHECK
    ADD CONSTRAINT FK_HOPDONG_DUAN FOREIGN KEY(DuAnId) REFERENCES dbo.DUAN_QUANLYDUAN(Id);
GO
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_HOPDONG_GOITHAU')
ALTER TABLE dbo.DUAN_QUANLYDUAN_HOPDONG WITH NOCHECK
    ADD CONSTRAINT FK_HOPDONG_GOITHAU FOREIGN KEY(GoiThauId) REFERENCES dbo.DUAN_QUANLYDUAN_GOITHAU(Id);
GO
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE name='IX_HOPDONG_DuAnId')
CREATE INDEX IX_HOPDONG_DuAnId ON dbo.DUAN_QUANLYDUAN_HOPDONG(DuAnId) WHERE IsDeleted=0;
GO

/* 3) PHỤ LỤC HỢP ĐỒNG - gắn hợp đồng (+ dự án để tiện lọc) */
IF OBJECT_ID('dbo.DUAN_QUANLYDUAN_PHULUCHD','U') IS NULL
CREATE TABLE dbo.DUAN_QUANLYDUAN_PHULUCHD(
    Id              uniqueidentifier NOT NULL DEFAULT NEWID() PRIMARY KEY,
    HopDongId       uniqueidentifier NOT NULL,          -- FK HOPDONG
    DuAnId          uniqueidentifier NOT NULL,          -- FK DUAN_QUANLYDUAN (lọc nhanh)
    SoPhuLuc        nvarchar(200)    NULL,
    NgayKy          datetime         NULL,
    NoiDung         nvarchar(max)    NULL,
    GiaTriThayDoi   float            NULL,              -- +/- điều chỉnh giá trị HĐ
    SoNgayThayDoi   int              NULL,              -- +/- điều chỉnh thời gian (ngày)
    GhiChu          nvarchar(max)    NULL,
    NgayTao         datetime         NOT NULL DEFAULT GETDATE(),
    NguoiTao        varchar(256)     NULL,
    NgaySua         datetime         NULL,
    NguoiSua        varchar(256)     NULL,
    NgayXoa         datetime         NULL,
    NguoiXoa        varchar(256)     NULL,
    IsActived       bit              NOT NULL DEFAULT 1,
    IsDeleted       bit              NOT NULL DEFAULT 0
);
GO
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_PHULUC_HOPDONG')
ALTER TABLE dbo.DUAN_QUANLYDUAN_PHULUCHD WITH NOCHECK
    ADD CONSTRAINT FK_PHULUC_HOPDONG FOREIGN KEY(HopDongId) REFERENCES dbo.DUAN_QUANLYDUAN_HOPDONG(Id);
GO
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE name='IX_PHULUC_HopDongId')
CREATE INDEX IX_PHULUC_HopDongId ON dbo.DUAN_QUANLYDUAN_PHULUCHD(HopDongId) WHERE IsDeleted=0;
GO

/* 4) ĐỢT THANH TOÁN (tiến độ thanh toán theo HĐ) - gắn hợp đồng (+ dự án);
      liên kết đề nghị thanh toán sẵn có qua DeNghiThanhToanId */
IF OBJECT_ID('dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN','U') IS NULL
CREATE TABLE dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN(
    Id                 uniqueidentifier NOT NULL DEFAULT NEWID() PRIMARY KEY,
    HopDongId          uniqueidentifier NOT NULL,       -- FK HOPDONG
    DuAnId             uniqueidentifier NOT NULL,       -- FK DUAN_QUANLYDUAN
    SoDot              int              NULL,
    TenDot             nvarchar(500)    NULL,
    MocDieuKien        nvarchar(1000)   NULL,           -- điều kiện/mốc nghiệm thu để thanh toán
    TyLePhanTram       float            NULL,
    SoTien             float            NULL,
    NgayDuKien         datetime         NULL,
    NgayThucTe         datetime         NULL,
    DaThanhToan        bit              NOT NULL DEFAULT 0,
    DeNghiThanhToanId  uniqueidentifier NULL,           -- FK DM_QUANLYDENGHITHANHTOAN (liên kết đề nghị TT sẵn có)
    GhiChu             nvarchar(max)    NULL,
    NgayTao            datetime         NOT NULL DEFAULT GETDATE(),
    NguoiTao           varchar(256)     NULL,
    NgaySua            datetime         NULL,
    NguoiSua           varchar(256)     NULL,
    NgayXoa            datetime         NULL,
    NguoiXoa           varchar(256)     NULL,
    IsActived          bit              NOT NULL DEFAULT 1,
    IsDeleted          bit              NOT NULL DEFAULT 0
);
GO
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_DOTTT_HOPDONG')
ALTER TABLE dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WITH NOCHECK
    ADD CONSTRAINT FK_DOTTT_HOPDONG FOREIGN KEY(HopDongId) REFERENCES dbo.DUAN_QUANLYDUAN_HOPDONG(Id);
GO
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_DOTTT_DUAN')
ALTER TABLE dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WITH NOCHECK
    ADD CONSTRAINT FK_DOTTT_DUAN FOREIGN KEY(DuAnId) REFERENCES dbo.DUAN_QUANLYDUAN(Id);
GO
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE name='IX_DOTTT_HopDongId')
CREATE INDEX IX_DOTTT_HopDongId ON dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN(HopDongId) WHERE IsDeleted=0;
GO
