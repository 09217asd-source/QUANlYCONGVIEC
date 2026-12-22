/* =====================================================================
   SmartBee QLDA 360 - Phase 5: HỒ SƠ PHÁP LÝ & ĐẦU TƯ + NHẬT KÝ + RỦI RO/VẤN ĐỀ
   Nguyên tắc: nâng cấp tại chỗ + LIÊN KẾT thực thể sẵn có.
   - Mọi bảng FK DuAnId -> DUAN_QUANLYDUAN(Id). Đính kèm tái dùng RefId/RefType.
   - Nhật ký nối hạng mục dự toán (DuToanHangMucId) tùy chọn; người -> khóa mềm.
   Chạy DEV trước. PROD: CHỈ chạy sau khi được duyệt. Idempotent IF NOT EXISTS.
   ===================================================================== */

/* 1) HỒ SƠ PHÁP LÝ & ĐẦU TƯ (danh mục hồ sơ theo loại, theo dõi trạng thái) */
IF OBJECT_ID('dbo.DUAN_QUANLYDUAN_HOSOPHAPLY','U') IS NULL
CREATE TABLE dbo.DUAN_QUANLYDUAN_HOSOPHAPLY(
    Id            uniqueidentifier NOT NULL DEFAULT NEWID() PRIMARY KEY,
    DuAnId        uniqueidentifier NOT NULL,            -- FK DUAN_QUANLYDUAN
    LoaiHoSo      int              NULL,                -- 1=Chủ trương ĐT,2=QĐ đầu tư,3=Phê duyệt dự án,4=Phê duyệt KHLCNT,5=Giấy phép XD,6=ĐTM,7=Thiết kế-dự toán,8=Khác
    TenHoSo       nvarchar(1000)   NOT NULL,
    SoVanBan      nvarchar(200)    NULL,
    NgayBanHanh   datetime         NULL,
    CoQuanBanHanh nvarchar(1000)   NULL,
    NgayHieuLuc   datetime         NULL,
    NgayHetHan    datetime         NULL,
    TrangThai     int              NULL,                -- 1=Chưa có,2=Đang làm,3=Đã có/Hợp lệ,4=Hết hạn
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
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_HSPL_DUAN')
ALTER TABLE dbo.DUAN_QUANLYDUAN_HOSOPHAPLY WITH NOCHECK
    ADD CONSTRAINT FK_HSPL_DUAN FOREIGN KEY(DuAnId) REFERENCES dbo.DUAN_QUANLYDUAN(Id);
GO
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE name='IX_HSPL_DuAnId')
CREATE INDEX IX_HSPL_DuAnId ON dbo.DUAN_QUANLYDUAN_HOSOPHAPLY(DuAnId) WHERE IsDeleted=0;
GO

/* 2) NHẬT KÝ thi công/thực hiện (theo ngày) */
IF OBJECT_ID('dbo.DUAN_QUANLYDUAN_NHATKY','U') IS NULL
CREATE TABLE dbo.DUAN_QUANLYDUAN_NHATKY(
    Id                uniqueidentifier NOT NULL DEFAULT NEWID() PRIMARY KEY,
    DuAnId            uniqueidentifier NOT NULL,         -- FK DUAN_QUANLYDUAN
    DuToanHangMucId   uniqueidentifier NULL,             -- hạng mục liên quan (tùy chọn)
    Ngay              datetime         NULL,
    ThoiTiet          nvarchar(200)    NULL,
    SoNhanLuc         int              NULL,
    ThietBi           nvarchar(max)    NULL,
    NoiDungThucHien   nvarchar(max)    NULL,
    KhoiLuongThucHien float            NULL,
    VanDe             nvarchar(max)    NULL,             -- vướng mắc trong ngày
    NguoiGhi          varchar(256)     NULL,
    TrangThai         int              NULL,             -- 1=Nháp,2=Đã ghi,3=Đã duyệt
    GhiChu            nvarchar(max)    NULL,
    NgayTao           datetime         NOT NULL DEFAULT GETDATE(),
    NguoiTao          varchar(256)     NULL,
    NgaySua           datetime         NULL,
    NguoiSua          varchar(256)     NULL,
    NgayXoa           datetime         NULL,
    NguoiXoa          varchar(256)     NULL,
    IsActived         bit              NOT NULL DEFAULT 1,
    IsDeleted         bit              NOT NULL DEFAULT 0
);
GO
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_NHATKY_DUAN')
ALTER TABLE dbo.DUAN_QUANLYDUAN_NHATKY WITH NOCHECK
    ADD CONSTRAINT FK_NHATKY_DUAN FOREIGN KEY(DuAnId) REFERENCES dbo.DUAN_QUANLYDUAN(Id);
GO
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE name='IX_NHATKY_DuAnId')
CREATE INDEX IX_NHATKY_DuAnId ON dbo.DUAN_QUANLYDUAN_NHATKY(DuAnId) WHERE IsDeleted=0;
GO

/* 3) RỦI RO / VẤN ĐỀ dự án (risk & issue register) */
IF OBJECT_ID('dbo.DUAN_QUANLYDUAN_RUIRO','U') IS NULL
CREATE TABLE dbo.DUAN_QUANLYDUAN_RUIRO(
    Id               uniqueidentifier NOT NULL DEFAULT NEWID() PRIMARY KEY,
    DuAnId           uniqueidentifier NOT NULL,          -- FK DUAN_QUANLYDUAN
    Loai             int              NULL,              -- 1=Rủi ro,2=Vấn đề/Issue
    MoTa             nvarchar(max)    NOT NULL,
    KhaNang          int              NULL,              -- 1=Thấp,2=TB,3=Cao
    MucDoAnhHuong    int              NULL,              -- 1=Thấp,2=TB,3=Cao
    MucDoUuTien      int              NULL,              -- = KhaNang*AnhHuong (tính ở app)
    BienPhap         nvarchar(max)    NULL,
    NguoiPhuTrachId  uniqueidentifier NULL,              -- khóa mềm -> nhân sự/tài khoản
    NgayPhatHien     datetime         NULL,
    HanXuLy          datetime         NULL,
    TrangThai        int              NULL,              -- 1=Mới,2=Đang xử lý,3=Đã đóng
    GhiChu           nvarchar(max)    NULL,
    NgayTao          datetime         NOT NULL DEFAULT GETDATE(),
    NguoiTao         varchar(256)     NULL,
    NgaySua          datetime         NULL,
    NguoiSua         varchar(256)     NULL,
    NgayXoa          datetime         NULL,
    NguoiXoa         varchar(256)     NULL,
    IsActived        bit              NOT NULL DEFAULT 1,
    IsDeleted        bit              NOT NULL DEFAULT 0
);
GO
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_RUIRO_DUAN')
ALTER TABLE dbo.DUAN_QUANLYDUAN_RUIRO WITH NOCHECK
    ADD CONSTRAINT FK_RUIRO_DUAN FOREIGN KEY(DuAnId) REFERENCES dbo.DUAN_QUANLYDUAN(Id);
GO
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE name='IX_RUIRO_DuAnId')
CREATE INDEX IX_RUIRO_DuAnId ON dbo.DUAN_QUANLYDUAN_RUIRO(DuAnId) WHERE IsDeleted=0;
GO
