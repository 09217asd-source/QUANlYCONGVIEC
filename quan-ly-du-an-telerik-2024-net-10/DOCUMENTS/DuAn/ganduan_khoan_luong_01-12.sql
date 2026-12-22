/* 01/12/2026 — GẮN DỰ ÁN cho các khoản lương chưa có dự án, để thống kê chi phí dự án (P&L).
   HR_CHIPHI_DUAN_NHANSU: người × tháng × khoản × dự án × số tiền
     Khoan = 'TAMUNG_DA' : Tạm ứng dự án (N, PhuCapKhac trong bảng lương) — chi phí dự án, không phải lương
     Khoan = 'TIENCONG'  : tiền công khoán / thời vụ (lương khoán tháng) làm cho dự án
   Phân bổ (sp_DUAN_PhanBoChiPhiNhanSu_Tinh):
     - TIENCONG đã gắn → vào thẳng dự án (như chỉnh lý); phần còn lại chia theo giờ công QLCV, dư → BENCH.
     - TAMUNG_DA: phần đã gắn → dự án; phần chưa gắn chia theo giờ công của người đó trên các dự án; không có giờ → BENCH.
       Nguồn chi phí 'TAMUNG_DA' (tách riêng với lương trong báo cáo).
   Nhập: khung ⓘ «Thông tin nhân sự & chế độ lương» trên Sổ lương (mục Gắn dự án).
   Giống nhau PROD + DEV. */
IF OBJECT_ID('dbo.HR_CHIPHI_DUAN_NHANSU', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HR_CHIPHI_DUAN_NHANSU
    (
        Id        UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_CHIPHI_DUAN_NHANSU PRIMARY KEY DEFAULT NEWID(),
        NhanSuId  UNIQUEIDENTIFIER NOT NULL,
        Nam       INT NOT NULL,
        Thang     INT NOT NULL,
        Khoan     VARCHAR(20) NOT NULL,          -- TAMUNG_DA | TIENCONG
        DuAnId    UNIQUEIDENTIFIER NOT NULL,
        SoTien    DECIMAL(18,2) NOT NULL,
        GhiChu    NVARCHAR(500) NULL,
        Nguon     NVARCHAR(50) NULL,
        NguoiTao  NVARCHAR(256) NULL,
        NgayTao   DATETIME NOT NULL DEFAULT GETDATE(),
        IsDeleted BIT NOT NULL DEFAULT 0
    );
    CREATE INDEX IX_HR_CHIPHI_DUAN_NHANSU ON dbo.HR_CHIPHI_DUAN_NHANSU (Nam, Thang, NhanSuId) WHERE IsDeleted = 0;
END
GO
