/* =====================================================================================================================
   06/12/2026 — TÍCH HỢP ZALO OA (Kiến trúc 2 trong «Tich hop zalo.docx»): tin nhắn 2 chiều Zalo OA ↔ SmartBee + gửi thông báo.
   Thiết kế + GAP: DOCUMENTS/HeThong/TichHop_Zalo_06-12.md. Code: CORE/REPONSITORY/HETHONG/ZaloService.cs,
   BE/Controllers/HETHONG/CauHinhHeThongController.Zalo.cs, FE/Controllers/HETHONG/CauHinhHeThongController.Zalo.cs, FE/wwwroot/js/sb-zalo.js.

   - Khoá/token KHÔNG nằm trong code: HT_CAUHINH_CHUNG khoá 'ZALO_OA' (AppId, OaId, SecretKey, OaSecretKey, tuỳ chọn — CEO nhập ở
     Hệ thống › Cấu hình › Cấu hình chung) và 'ZALO_OA_TOKEN' (AccessToken 25 giờ / RefreshToken 3 tháng, dùng 1 lần — máy chủ tự làm mới).
     Hai khoá này KHÔNG đọc/ghi được qua API chung chung-doc/chung-luu (BE chặn), chỉ qua api/cauhinhhethong/zalo-*.
   - 4 bảng theo tài liệu (đổi tên theo quy ước HT_*):
       ZaloConversations → HT_ZALO_HOITHOAI   ZaloMessages → HT_ZALO_TINNHAN (đồng thời là NHẬT KÝ GỬI)
       ZaloWebhookLogs   → HT_ZALO_WEBHOOK_LOG ZaloConfigs  → HT_CAUHINH_CHUNG (ZALO_OA, ZALO_OA_TOKEN)
     + HT_ZALO_LIENKET: tài khoản SmartBee ↔ Zalo user id của nhân viên (để gửi thông báo nội bộ qua Zalo).
   Idempotent (IF NOT EXISTS). Đã chạy: DEV 06/12/2026 · PROD 06/12/2026 (chủ dự án «Chạy lên PROD»; cấu trúc + cấu hình khớp DEV, md5 4c611a9d…).
   Phục hồi (gỡ hẳn): xem khối cuối tệp (đang chú thích).
   ===================================================================================================================== */
IF OBJECT_ID('dbo.HT_ZALO_HOITHOAI') IS NULL
CREATE TABLE dbo.HT_ZALO_HOITHOAI (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HT_ZALO_HOITHOAI PRIMARY KEY DEFAULT NEWID(),
    ZaloUserId VARCHAR(64) NOT NULL,                 -- id người dùng theo OA (sender.id trong webhook)
    TenHienThi NVARCHAR(256) NULL, AnhDaiDien NVARCHAR(1000) NULL, SoDienThoai VARCHAR(32) NULL,
    NguoiPhuTrachId UNIQUEIDENTIFIER NULL,          -- TAIKHOAN.Id nhân viên phụ trách
    DangTraLoiId UNIQUEIDENTIFIER NULL, DangTraLoiLuc DATETIME NULL,   -- «A đang trả lời» (hết hiệu lực sau 2 phút)
    TinCuoi NVARCHAR(500) NULL, TinCuoiLuc DATETIME NULL,
    TinKhachCuoiLuc DATETIME NULL,                   -- mốc tính cửa sổ 48 giờ tư vấn miễn phí
    SoChuaDoc INT NOT NULL CONSTRAINT DF_HT_ZALO_HOITHOAI_SoChuaDoc DEFAULT 0,
    TrangThai TINYINT NOT NULL CONSTRAINT DF_HT_ZALO_HOITHOAI_TrangThai DEFAULT 0,   -- 0 Mới · 1 Đang xử lý · 2 Đã đóng
    DangQuanTam BIT NOT NULL CONSTRAINT DF_HT_ZALO_HOITHOAI_DangQuanTam DEFAULT 1,  -- follow / unfollow
    NgayTao DATETIME NOT NULL CONSTRAINT DF_HT_ZALO_HOITHOAI_NgayTao DEFAULT GETDATE(),
    NgaySua DATETIME NULL
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_HT_ZALO_HOITHOAI_ZaloUserId')
    CREATE UNIQUE INDEX UX_HT_ZALO_HOITHOAI_ZaloUserId ON dbo.HT_ZALO_HOITHOAI (ZaloUserId);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HT_ZALO_HOITHOAI_TinCuoiLuc')
    CREATE INDEX IX_HT_ZALO_HOITHOAI_TinCuoiLuc ON dbo.HT_ZALO_HOITHOAI (TinCuoiLuc DESC);
GO

IF OBJECT_ID('dbo.HT_ZALO_TINNHAN') IS NULL
CREATE TABLE dbo.HT_ZALO_TINNHAN (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HT_ZALO_TINNHAN PRIMARY KEY DEFAULT NEWID(),
    HoiThoaiId UNIQUEIDENTIFIER NOT NULL CONSTRAINT FK_HT_ZALO_TINNHAN_HoiThoai REFERENCES dbo.HT_ZALO_HOITHOAI (Id),
    ZaloMsgId VARCHAR(128) NULL,                     -- chống lưu trùng khi Zalo gửi lại webhook
    Huong CHAR(3) NOT NULL,                          -- IN (khách gửi) / OUT (gửi đi)
    Loai VARCHAR(20) NOT NULL,                       -- text · image · file · sticker · location · link · zns
    NoiDung NVARCHAR(MAX) NULL,
    TepUrl NVARCHAR(1000) NULL,                      -- tệp đã tải về máy chủ (BE «Files/Zalo/…»)
    TepGoc NVARCHAR(2000) NULL, TepTen NVARCHAR(500) NULL,
    NguoiGuiId UNIQUEIDENTIFIER NULL,                -- TAIKHOAN.Id nhân viên trả lời
    Nguon VARCHAR(20) NOT NULL CONSTRAINT DF_HT_ZALO_TINNHAN_Nguon DEFAULT 'KHACH',   -- KHACH · TRALOI · THONGBAO · LIENKET · ZNS
    NguonId UNIQUEIDENTIFIER NULL,                   -- DUAN_THONGBAO_NHACVIEC.Id khi Nguon = THONGBAO / ZNS (chống gửi trùng)
    TrangThai VARCHAR(12) NOT NULL CONSTRAINT DF_HT_ZALO_TINNHAN_TrangThai DEFAULT 'DAGUI',   -- CHO · DAGUI · DAXEM · LOI · BOQUA
    Loi NVARCHAR(1000) NULL,
    NgayTao DATETIME NOT NULL CONSTRAINT DF_HT_ZALO_TINNHAN_NgayTao DEFAULT GETDATE(),
    NgayCapNhat DATETIME NULL
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_HT_ZALO_TINNHAN_ZaloMsgId')
    CREATE UNIQUE INDEX UX_HT_ZALO_TINNHAN_ZaloMsgId ON dbo.HT_ZALO_TINNHAN (ZaloMsgId) WHERE ZaloMsgId IS NOT NULL;
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HT_ZALO_TINNHAN_HoiThoai')
    CREATE INDEX IX_HT_ZALO_TINNHAN_HoiThoai ON dbo.HT_ZALO_TINNHAN (HoiThoaiId, NgayTao DESC);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HT_ZALO_TINNHAN_NguonId')
    CREATE INDEX IX_HT_ZALO_TINNHAN_NguonId ON dbo.HT_ZALO_TINNHAN (NguonId) WHERE NguonId IS NOT NULL;
GO

IF OBJECT_ID('dbo.HT_ZALO_WEBHOOK_LOG') IS NULL
CREATE TABLE dbo.HT_ZALO_WEBHOOK_LOG (
    Id BIGINT IDENTITY(1, 1) NOT NULL CONSTRAINT PK_HT_ZALO_WEBHOOK_LOG PRIMARY KEY,
    SuKien VARCHAR(64) NULL, DuLieu NVARCHAR(MAX) NULL,
    ChuKyHopLe BIT NOT NULL CONSTRAINT DF_HT_ZALO_WEBHOOK_LOG_ChuKy DEFAULT 0,
    DaXuLy BIT NOT NULL CONSTRAINT DF_HT_ZALO_WEBHOOK_LOG_DaXuLy DEFAULT 0,
    Loi NVARCHAR(1000) NULL,
    NhanLuc DATETIME NOT NULL CONSTRAINT DF_HT_ZALO_WEBHOOK_LOG_NhanLuc DEFAULT GETDATE(),
    XuLyLuc DATETIME NULL
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HT_ZALO_WEBHOOK_LOG_ChoXuLy')
    CREATE INDEX IX_HT_ZALO_WEBHOOK_LOG_ChoXuLy ON dbo.HT_ZALO_WEBHOOK_LOG (Id) WHERE DaXuLy = 0;
GO

IF OBJECT_ID('dbo.HT_ZALO_LIENKET') IS NULL
CREATE TABLE dbo.HT_ZALO_LIENKET (
    TaiKhoanId UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HT_ZALO_LIENKET PRIMARY KEY,
    MaXacNhan VARCHAR(16) NULL, MaHetHan DATETIME NULL,    -- nhân viên nhắn «SB-xxxxxx» cho OA để liên kết
    ZaloUserId VARCHAR(64) NULL, LienKetLuc DATETIME NULL,
    NhanThongBao BIT NOT NULL CONSTRAINT DF_HT_ZALO_LIENKET_NhanThongBao DEFAULT 1,
    NgaySua DATETIME NOT NULL CONSTRAINT DF_HT_ZALO_LIENKET_NgaySua DEFAULT GETDATE()
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HT_ZALO_LIENKET_ZaloUserId')
    CREATE INDEX IX_HT_ZALO_LIENKET_ZaloUserId ON dbo.HT_ZALO_LIENKET (ZaloUserId) WHERE ZaloUserId IS NOT NULL;
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HT_ZALO_LIENKET_Ma')
    CREATE INDEX IX_HT_ZALO_LIENKET_Ma ON dbo.HT_ZALO_LIENKET (MaXacNhan) WHERE MaXacNhan IS NOT NULL;
GO

/* ---------- cấu hình mặc định: TẮT, chưa có khoá (CEO tự nhập) ---------- */
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'ZALO_OA')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua)
    VALUES ('ZALO_OA', N'{"Bat":false,"OaId":"","AppId":"","SecretKey":"","OaSecretKey":"","KiemChuKy":true,"NguoiXuLy":[],"GuiThongBao":false,"LoaiNhac":["NHAC","TAICHINH","NHACNGAY"],"ZnsTemplateId":"","ZnsThamSo":{},"DiaChiWeb":""}',
            N'Tích hợp Zalo OA (06/12/2026). Chỉ CEO sửa qua api/cauhinhhethong/zalo-cauhinh-luu; khoá bí mật không trả về trình duyệt.', 'he-thong');
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'ZALO_OA_TOKEN')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua)
    VALUES ('ZALO_OA_TOKEN', N'{}', N'Access/Refresh token Zalo OA — máy chủ tự làm mới (ZaloScheduler), refresh token chỉ dùng 1 lần.', 'he-thong');
GO

/* ---------- KHỐI PHỤC HỒI (gỡ hẳn tích hợp Zalo) — chỉ chạy khi cần ----------
DROP TABLE IF EXISTS dbo.HT_ZALO_TINNHAN; DROP TABLE IF EXISTS dbo.HT_ZALO_HOITHOAI;
DROP TABLE IF EXISTS dbo.HT_ZALO_WEBHOOK_LOG; DROP TABLE IF EXISTS dbo.HT_ZALO_LIENKET;
DELETE dbo.HT_CAUHINH_CHUNG WHERE Khoa IN ('ZALO_OA', 'ZALO_OA_TOKEN');
------------------------------------------------------------------------------- */
