/* ĐÃ CHẠY PROD + DEV 01/12/2026. Phase 31 (01/12/2026). Tự động hoá công việc theo luật thời gian (ClickUp/Jira Automation, AMIS quy trình tự động).
   Luật: SAPHAN (còn ≤ N ngày đến hạn) · QUAHAN (quá hạn ≥ N ngày) · KHONGCAPNHAT (N ngày không ai sửa). Áp cho việc chưa hoàn thành.
   Hành động: gửi thông báo chuông header (HETHONG_THONGBAO + THONGBAO_NGUOIDUNG) tới người thực hiện / kiểm tra / theo dõi / người chỉ định.
   Job BE chạy mỗi giờ. HT_TUDONG_NHATKY bảo đảm mỗi việc chỉ được báo 1 lần cho mỗi luật.
   Script chỉ THÊM bảng mới, chạy lại nhiều lần được. Tạo y hệt trên PROD và DEV. */
IF OBJECT_ID('dbo.HT_TUDONG_QUYTAC','U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_TUDONG_QUYTAC (
        Id            uniqueidentifier NOT NULL CONSTRAINT PK_HT_TUDONG_QUYTAC PRIMARY KEY DEFAULT NEWID(),
        Ten           nvarchar(200)    NOT NULL,
        SuKien        varchar(20)      NOT NULL,          -- SAPHAN, QUAHAN, KHONGCAPNHAT
        SoNgay        int              NOT NULL DEFAULT 1,
        DuAnId        uniqueidentifier NULL CONSTRAINT FK_HT_TUDONG_QUYTAC_DA REFERENCES dbo.DUAN_QUANLYDUAN(Id), -- NULL = mọi dự án
        GuiThucHien   bit              NOT NULL DEFAULT 1,
        GuiKiemTra    bit              NOT NULL DEFAULT 0,
        GuiTheoDoi    bit              NOT NULL DEFAULT 0,
        GuiTaiKhoanId uniqueidentifier NULL CONSTRAINT FK_HT_TUDONG_QUYTAC_TK REFERENCES dbo.TAIKHOAN(Id),
        IsActived     bit              NOT NULL DEFAULT 1,
        LanChayCuoi   datetime         NULL,
        NgayTao       datetime         NOT NULL DEFAULT GETDATE(),
        NguoiTao      varchar(256)     NULL,
        IsDeleted     bit              NOT NULL DEFAULT 0
    );
END
GO
IF OBJECT_ID('dbo.HT_TUDONG_NHATKY','U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_TUDONG_NHATKY (
        QuyTacId   uniqueidentifier NOT NULL CONSTRAINT FK_HT_TUDONG_NHATKY_QT REFERENCES dbo.HT_TUDONG_QUYTAC(Id),
        CongViecId uniqueidentifier NOT NULL,
        ThongBaoId uniqueidentifier NULL,
        SoNguoi    int              NOT NULL DEFAULT 0,
        NgayChay   datetime         NOT NULL DEFAULT GETDATE(),
        CONSTRAINT PK_HT_TUDONG_NHATKY PRIMARY KEY (QuyTacId, CongViecId)
    );
    CREATE INDEX IX_HT_TUDONG_NHATKY_Ngay ON dbo.HT_TUDONG_NHATKY (NgayChay DESC);
END
GO
