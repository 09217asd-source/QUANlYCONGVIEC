/* =====================================================================
   SmartBee QLDA 360 - Phase 4: TIẾN ĐỘ / GANTT (công tác + phụ thuộc)
   Nguyên tắc: nâng cấp tại chỗ + LIÊN KẾT thực thể sẵn có.
   - Mọi bảng FK DuAnId -> DUAN_QUANLYDUAN(Id).
   - Nối: GoiThauId -> ..._GOITHAU; DuToanHangMucId -> ..._DUTOAN_HANGMUC;
     NguoiThucHienId -> THONGTINNHANSU/TAIKHOAN (khóa mềm, không FK cứng).
   - Cây công tác (WBS) qua ParentId; baseline/kế hoạch/thực tế để so tiến độ.
   Chạy DEV trước. PROD: CHỈ chạy sau khi được duyệt. Idempotent IF NOT EXISTS.
   ===================================================================== */

/* 1) Công tác tiến độ (dòng Gantt, cây WBS) */
IF OBJECT_ID('dbo.DUAN_QUANLYDUAN_TIENDO','U') IS NULL
CREATE TABLE dbo.DUAN_QUANLYDUAN_TIENDO(
    Id               uniqueidentifier NOT NULL DEFAULT NEWID() PRIMARY KEY,
    DuAnId           uniqueidentifier NOT NULL,          -- FK DUAN_QUANLYDUAN
    GoiThauId        uniqueidentifier NULL,              -- FK ..._GOITHAU (tùy chọn)
    ParentId         uniqueidentifier NULL,              -- cây WBS (tự tham chiếu)
    DuToanHangMucId  uniqueidentifier NULL,              -- nối hạng mục dự toán (tùy chọn)
    STT              nvarchar(50)     NULL,
    MaWBS            nvarchar(100)    NULL,
    TenCongViec      nvarchar(max)    NOT NULL,
    IsNhom           bit              NOT NULL DEFAULT 0, -- dòng nhóm/tổng
    IsMoc            bit              NOT NULL DEFAULT 0, -- milestone (mốc, 0 ngày)
    KeHoach_TuNgay   datetime         NULL,
    KeHoach_DenNgay  datetime         NULL,
    ThucTe_TuNgay    datetime         NULL,
    ThucTe_DenNgay   datetime         NULL,
    Baseline_TuNgay  datetime         NULL,
    Baseline_DenNgay datetime         NULL,
    SoNgay           float            NULL,              -- thời lượng (duration)
    PhanTramHoanThanh float           NULL,              -- 0..100
    TrongSo          float            NULL,              -- % đóng góp tiến độ dự án
    NguoiThucHienId  uniqueidentifier NULL,              -- khóa mềm -> nhân sự/tài khoản
    TrangThai        int              NULL,              -- 1=Chưa bắt đầu,2=Đang làm,3=Hoàn thành,4=Trễ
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
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_TIENDO_DUAN')
ALTER TABLE dbo.DUAN_QUANLYDUAN_TIENDO WITH NOCHECK
    ADD CONSTRAINT FK_TIENDO_DUAN FOREIGN KEY(DuAnId) REFERENCES dbo.DUAN_QUANLYDUAN(Id);
GO
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE name='IX_TIENDO_DuAnId')
CREATE INDEX IX_TIENDO_DuAnId ON dbo.DUAN_QUANLYDUAN_TIENDO(DuAnId) WHERE IsDeleted=0;
GO

/* 2) Phụ thuộc giữa các công tác (dependencies: FS/SS/FF/SF + độ trễ) */
IF OBJECT_ID('dbo.DUAN_QUANLYDUAN_TIENDO_PHUTHUOC','U') IS NULL
CREATE TABLE dbo.DUAN_QUANLYDUAN_TIENDO_PHUTHUOC(
    Id            uniqueidentifier NOT NULL DEFAULT NEWID() PRIMARY KEY,
    DuAnId        uniqueidentifier NOT NULL,             -- FK DUAN_QUANLYDUAN (lọc nhanh)
    TienDoId      uniqueidentifier NOT NULL,             -- công tác SAU (successor) -> TIENDO
    TienDoTruocId uniqueidentifier NOT NULL,             -- công tác TRƯỚC (predecessor) -> TIENDO
    LoaiPhuThuoc  int              NOT NULL DEFAULT 1,   -- 1=FS,2=SS,3=FF,4=SF
    DoTreNgay     float            NULL,                 -- lag (+) / lead (-)
    NgayTao       datetime         NOT NULL DEFAULT GETDATE(),
    NguoiTao      varchar(256)     NULL,
    IsDeleted     bit              NOT NULL DEFAULT 0
);
GO
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_TDPT_DUAN')
ALTER TABLE dbo.DUAN_QUANLYDUAN_TIENDO_PHUTHUOC WITH NOCHECK
    ADD CONSTRAINT FK_TDPT_DUAN FOREIGN KEY(DuAnId) REFERENCES dbo.DUAN_QUANLYDUAN(Id);
GO
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_TDPT_SAU')
ALTER TABLE dbo.DUAN_QUANLYDUAN_TIENDO_PHUTHUOC WITH NOCHECK
    ADD CONSTRAINT FK_TDPT_SAU FOREIGN KEY(TienDoId) REFERENCES dbo.DUAN_QUANLYDUAN_TIENDO(Id);
GO
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_TDPT_TRUOC')
ALTER TABLE dbo.DUAN_QUANLYDUAN_TIENDO_PHUTHUOC WITH NOCHECK
    ADD CONSTRAINT FK_TDPT_TRUOC FOREIGN KEY(TienDoTruocId) REFERENCES dbo.DUAN_QUANLYDUAN_TIENDO(Id);
GO
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE name='IX_TDPT_TienDoId')
CREATE INDEX IX_TDPT_TienDoId ON dbo.DUAN_QUANLYDUAN_TIENDO_PHUTHUOC(TienDoId) WHERE IsDeleted=0;
GO
