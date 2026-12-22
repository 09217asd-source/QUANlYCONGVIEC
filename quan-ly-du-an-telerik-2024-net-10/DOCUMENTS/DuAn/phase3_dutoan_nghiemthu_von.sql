/* =====================================================================
   SmartBee QLDA 360 - Phase 3: DỰ TOÁN/BOQ + KHỐI LƯỢNG-NGHIỆM THU + VỐN/GIẢI NGÂN
   Nguyên tắc: nâng cấp tại chỗ + LIÊN KẾT thực thể sẵn có.
   - Mọi bảng FK DuAnId -> DUAN_QUANLYDUAN(Id).
   - Nối Phase 2: GoiThauId -> ..._GOITHAU, HopDongId -> ..._HOPDONG,
     DotThanhToanId -> ..._DOTTHANHTOAN.
   - Đính kèm/ghi chú TÁI DÙNG RefId/RefType (MODELTepDinhKem), KHÔNG tạo bảng tệp.
   Chạy DEV (QUANLYDUAN_2024_DEV) trước. PROD: CHỈ chạy sau khi được duyệt.
   Idempotent IF NOT EXISTS. Audit cột chuẩn IsActived/IsDeleted.
   ===================================================================== */

/* ============ 1) DỰ TOÁN / BOQ ============ */
/* 1a) Dự toán (header) - gắn dự án (và gói thầu nếu có) */
IF OBJECT_ID('dbo.DUAN_QUANLYDUAN_DUTOAN','U') IS NULL
CREATE TABLE dbo.DUAN_QUANLYDUAN_DUTOAN(
    Id            uniqueidentifier NOT NULL DEFAULT NEWID() PRIMARY KEY,
    DuAnId        uniqueidentifier NOT NULL,            -- FK DUAN_QUANLYDUAN
    GoiThauId     uniqueidentifier NULL,                -- FK ..._GOITHAU (tùy chọn)
    SoHieu        nvarchar(100)    NULL,
    TenDuToan     nvarchar(1000)   NOT NULL,
    LoaiDuToan    int              NULL,                -- 1=Dự toán, 2=Dự thầu, 3=Dự toán điều chỉnh
    TongGiaTri    float            NULL,                -- tổng cộng (sum chi tiết)
    TrangThai     int              NULL,                -- 1=Lập,2=Trình duyệt,3=Đã duyệt,4=Điều chỉnh
    NgayLap       datetime         NULL,
    GhiChu        nvarchar(max)    NULL,
    NgayTao       datetime         NOT NULL DEFAULT GETDATE(),
    NguoiTao      varchar(256)     NULL,
    NgaySua       datetime         NULL,
    NguoiSua      varchar(256)     NULL,
    NgayXoa       datetime         NULL,
    NguoiXoa      varchar(256)     NULL,
    IsActived     bit              NOT NULL DEFAULT 1,
    IsDeleted     bit              NOT NULL DEFAULT 0
);
GO
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_DUTOAN_DUAN')
ALTER TABLE dbo.DUAN_QUANLYDUAN_DUTOAN WITH NOCHECK
    ADD CONSTRAINT FK_DUTOAN_DUAN FOREIGN KEY(DuAnId) REFERENCES dbo.DUAN_QUANLYDUAN(Id);
GO
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE name='IX_DUTOAN_DuAnId')
CREATE INDEX IX_DUTOAN_DuAnId ON dbo.DUAN_QUANLYDUAN_DUTOAN(DuAnId) WHERE IsDeleted=0;
GO

/* 1b) Hạng mục / BOQ (chi tiết dự toán) - cây hạng mục (ParentId) */
IF OBJECT_ID('dbo.DUAN_QUANLYDUAN_DUTOAN_HANGMUC','U') IS NULL
CREATE TABLE dbo.DUAN_QUANLYDUAN_DUTOAN_HANGMUC(
    Id              uniqueidentifier NOT NULL DEFAULT NEWID() PRIMARY KEY,
    DuToanId        uniqueidentifier NOT NULL,          -- FK DUTOAN
    DuAnId          uniqueidentifier NOT NULL,          -- FK DUAN_QUANLYDUAN (lọc nhanh)
    ParentId        uniqueidentifier NULL,              -- cây hạng mục (tự tham chiếu)
    STT             nvarchar(50)     NULL,
    MaHieu          nvarchar(100)    NULL,              -- mã hiệu định mức/đơn giá
    NoiDungCongViec nvarchar(max)    NOT NULL,
    DVT             nvarchar(50)     NULL,
    KhoiLuong       float            NULL,
    DonGiaVatLieu   float            NULL,
    DonGiaNhanCong  float            NULL,
    DonGiaMay       float            NULL,
    DonGia          float            NULL,              -- tổng đơn giá
    ThanhTien       float            NULL,              -- = KhoiLuong * DonGia
    IsNhom          bit              NOT NULL DEFAULT 0,-- dòng nhóm/chương (không có khối lượng)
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
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_DTHM_DUTOAN')
ALTER TABLE dbo.DUAN_QUANLYDUAN_DUTOAN_HANGMUC WITH NOCHECK
    ADD CONSTRAINT FK_DTHM_DUTOAN FOREIGN KEY(DuToanId) REFERENCES dbo.DUAN_QUANLYDUAN_DUTOAN(Id);
GO
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_DTHM_DUAN')
ALTER TABLE dbo.DUAN_QUANLYDUAN_DUTOAN_HANGMUC WITH NOCHECK
    ADD CONSTRAINT FK_DTHM_DUAN FOREIGN KEY(DuAnId) REFERENCES dbo.DUAN_QUANLYDUAN(Id);
GO
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE name='IX_DTHM_DuToanId')
CREATE INDEX IX_DTHM_DuToanId ON dbo.DUAN_QUANLYDUAN_DUTOAN_HANGMUC(DuToanId) WHERE IsDeleted=0;
GO

/* ============ 2) KHỐI LƯỢNG - NGHIỆM THU theo đợt ============ */
/* 2a) Phiếu nghiệm thu khối lượng/giá trị hoàn thành (nối đợt thanh toán HĐ) */
IF OBJECT_ID('dbo.DUAN_QUANLYDUAN_NGHIEMTHU_KL','U') IS NULL
CREATE TABLE dbo.DUAN_QUANLYDUAN_NGHIEMTHU_KL(
    Id              uniqueidentifier NOT NULL DEFAULT NEWID() PRIMARY KEY,
    DuAnId          uniqueidentifier NOT NULL,          -- FK DUAN_QUANLYDUAN
    HopDongId       uniqueidentifier NULL,              -- FK ..._HOPDONG
    DotThanhToanId  uniqueidentifier NULL,              -- FK ..._DOTTHANHTOAN (căn cứ thanh toán)
    SoBienBan       nvarchar(200)    NULL,
    TenDot          nvarchar(500)    NULL,
    NgayNghiemThu   datetime         NULL,
    TongGiaTri      float            NULL,              -- tổng giá trị KL hoàn thành kỳ này
    TrangThai       int              NULL,              -- 1=Lập,2=Đã nghiệm thu,3=Đã thanh toán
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
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_NTKL_DUAN')
ALTER TABLE dbo.DUAN_QUANLYDUAN_NGHIEMTHU_KL WITH NOCHECK
    ADD CONSTRAINT FK_NTKL_DUAN FOREIGN KEY(DuAnId) REFERENCES dbo.DUAN_QUANLYDUAN(Id);
GO
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE name='IX_NTKL_DuAnId')
CREATE INDEX IX_NTKL_DuAnId ON dbo.DUAN_QUANLYDUAN_NGHIEMTHU_KL(DuAnId) WHERE IsDeleted=0;
GO

/* 2b) Chi tiết khối lượng nghiệm thu theo hạng mục (nối hạng mục dự toán) */
IF OBJECT_ID('dbo.DUAN_QUANLYDUAN_NGHIEMTHU_KL_CHITIET','U') IS NULL
CREATE TABLE dbo.DUAN_QUANLYDUAN_NGHIEMTHU_KL_CHITIET(
    Id                 uniqueidentifier NOT NULL DEFAULT NEWID() PRIMARY KEY,
    NghiemThuId        uniqueidentifier NOT NULL,       -- FK NGHIEMTHU_KL
    DuAnId             uniqueidentifier NOT NULL,       -- FK DUAN_QUANLYDUAN
    DuToanHangMucId    uniqueidentifier NULL,           -- FK DUTOAN_HANGMUC (căn cứ khối lượng HĐ)
    NoiDungCongViec    nvarchar(max)    NULL,
    DVT                nvarchar(50)     NULL,
    KhoiLuongHopDong   float            NULL,           -- KL theo HĐ/dự toán
    KhoiLuongLuyKeTruoc float           NULL,           -- lũy kế đến kỳ trước
    KhoiLuongKyNay     float            NULL,
    DonGia             float            NULL,
    ThanhTienKyNay     float            NULL,            -- = KhoiLuongKyNay * DonGia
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
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_NTKLCT_NT')
ALTER TABLE dbo.DUAN_QUANLYDUAN_NGHIEMTHU_KL_CHITIET WITH NOCHECK
    ADD CONSTRAINT FK_NTKLCT_NT FOREIGN KEY(NghiemThuId) REFERENCES dbo.DUAN_QUANLYDUAN_NGHIEMTHU_KL(Id);
GO
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE name='IX_NTKLCT_NghiemThuId')
CREATE INDEX IX_NTKLCT_NghiemThuId ON dbo.DUAN_QUANLYDUAN_NGHIEMTHU_KL_CHITIET(NghiemThuId) WHERE IsDeleted=0;
GO

/* ============ 3) KẾ HOẠCH VỐN / GIẢI NGÂN ============ */
/* 3a) Kế hoạch vốn theo năm/nguồn */
IF OBJECT_ID('dbo.DUAN_QUANLYDUAN_KEHOACHVON','U') IS NULL
CREATE TABLE dbo.DUAN_QUANLYDUAN_KEHOACHVON(
    Id             uniqueidentifier NOT NULL DEFAULT NEWID() PRIMARY KEY,
    DuAnId         uniqueidentifier NOT NULL,           -- FK DUAN_QUANLYDUAN
    Nam            int              NULL,
    NguonVon       nvarchar(500)    NULL,               -- NSNN, vốn tự có, vay...
    SoVonKeHoach   float            NULL,
    SoVonDaBoTri   float            NULL,
    GhiChu         nvarchar(max)    NULL,
    NgayTao        datetime         NOT NULL DEFAULT GETDATE(),
    NguoiTao       varchar(256)     NULL,
    NgaySua        datetime         NULL,
    NguoiSua       varchar(256)     NULL,
    NgayXoa        datetime         NULL,
    NguoiXoa       varchar(256)     NULL,
    IsActived      bit              NOT NULL DEFAULT 1,
    IsDeleted      bit              NOT NULL DEFAULT 0
);
GO
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_KHVON_DUAN')
ALTER TABLE dbo.DUAN_QUANLYDUAN_KEHOACHVON WITH NOCHECK
    ADD CONSTRAINT FK_KHVON_DUAN FOREIGN KEY(DuAnId) REFERENCES dbo.DUAN_QUANLYDUAN(Id);
GO
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE name='IX_KHVON_DuAnId')
CREATE INDEX IX_KHVON_DuAnId ON dbo.DUAN_QUANLYDUAN_KEHOACHVON(DuAnId) WHERE IsDeleted=0;
GO

/* 3b) Giải ngân thực tế (nối kế hoạch vốn + hợp đồng + đợt thanh toán) */
IF OBJECT_ID('dbo.DUAN_QUANLYDUAN_GIAINGAN','U') IS NULL
CREATE TABLE dbo.DUAN_QUANLYDUAN_GIAINGAN(
    Id              uniqueidentifier NOT NULL DEFAULT NEWID() PRIMARY KEY,
    DuAnId          uniqueidentifier NOT NULL,          -- FK DUAN_QUANLYDUAN
    KeHoachVonId    uniqueidentifier NULL,              -- FK KEHOACHVON
    HopDongId       uniqueidentifier NULL,              -- FK ..._HOPDONG
    DotThanhToanId  uniqueidentifier NULL,              -- FK ..._DOTTHANHTOAN
    NgayGiaiNgan    datetime         NULL,
    SoTien          float            NULL,
    NguonVon        nvarchar(500)    NULL,
    ChungTu         nvarchar(500)    NULL,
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
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_GN_DUAN')
ALTER TABLE dbo.DUAN_QUANLYDUAN_GIAINGAN WITH NOCHECK
    ADD CONSTRAINT FK_GN_DUAN FOREIGN KEY(DuAnId) REFERENCES dbo.DUAN_QUANLYDUAN(Id);
GO
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_GN_KHVON')
ALTER TABLE dbo.DUAN_QUANLYDUAN_GIAINGAN WITH NOCHECK
    ADD CONSTRAINT FK_GN_KHVON FOREIGN KEY(KeHoachVonId) REFERENCES dbo.DUAN_QUANLYDUAN_KEHOACHVON(Id);
GO
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE name='IX_GN_DuAnId')
CREATE INDEX IX_GN_DuAnId ON dbo.DUAN_QUANLYDUAN_GIAINGAN(DuAnId) WHERE IsDeleted=0;
GO
