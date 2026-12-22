/* ============================================================================
   ĐỒNG BỘ THÔNG BÁO CÁ NHÂN SANG TELEGRAM 1-1 (13/12/2026) — đặc tả chủ dự án «ĐẶC TẢ BỔ SUNG: ĐỒNG BỘ THÔNG BÁO CÁ NHÂN … TELEGRAM 1-1»
   Ghi chú: DOCUMENTS/ClaudeMemory/telegram-thongbao-1312.md

   Điểm hook DUY NHẤT (không trigger, không sửa nơi tạo thông báo): BE `TelegramMessageQueueService` (BackgroundService) mỗi ~20 giây gọi
   sp_HT_Telegram_LayViec → chép bản sao mọi thông báo cá nhân MỚI vào hàng đợi HT_TELEGRAM_HANGDOI rồi gửi 1-1 qua WTelegramClient.
   Nguồn được phủ (mọi nơi ghi, kể cả 62 SP / job ghi thẳng bằng SQL và C#):
     1. DUAN_THONGBAO_NHACVIEC (chuông / #sbNhac) — LoaiNhac theo SYS_TELEGRAM_CONFIG.LoaiNhac
        (mặc định NHAC, NHACNGAY, TAICHINH, GIAOVIEC, TBNHANH — thông báo nhanh đã thu hồi thì bỏ).
        KHÔNG gửi: GHICHU (ghi chú dán riêng), CHAT / PHONGCHAT (chat có kênh riêng), XEMTEP (nhật ký xem tệp), TOADOTS / TOADOCDT (vị trí).
     2. HETHONG_THONGBAO + THONGBAO_NGUOIDUNG (thông báo hệ cũ: «Có một công việc mới cần thực hiện», bản tin việc 8h, thông báo chung) — mã HETHONG.
        «Công việc mới» trùng lời nhắc GIAOVIEC cùng người trong 2 phút → bỏ (BOQUA), tránh nhắn hai lần.
   Chống trùng: (Nguon, NguonId, người nhận) duy nhất; cùng người + cùng JSON «Khoa» trong một ngày → BOQUA.
   Chưa có ApiHash hoặc phiên đăng nhập (SessionData) hoặc IsEnabled = 0 → không đưa gì vào hàng đợi (không gửi gì).
   Bí mật: ApiHash (chuỗi «tg1:» AES-GCM) và SessionData (AES-GCM) do BE mã hoá — script này KHÔNG chứa giá trị bí mật nào.
   Không ALTER bảng EF (TAIKHOAN, DUAN_THONGBAO_NHACVIEC…): liên kết tài khoản ở bảng phụ HT_TAIKHOAN_TELEGRAM.
   Quyền màn cấu hình: dòng SYS_MENU «cauhinhhethong_telegramcontroller» (admin bật / tắt ở Phân quyền; BE cho thêm admin / ceo).

   Idempotent. ĐÃ CHẠY: DEV ✓ 13/12 (chạy 2 lần; md5 sp_HT_Telegram_LayViec C92BFCD7, sp_HT_Telegram_NhanViec B73CB891, sp_HT_Telegram_KhoaNghiViec 00ACC4EF — bản 6 (cột ngoại lệ + xoá tin; SP như bản 4): mặc định người đang đi làm có số là tự nhắn, người nghỉ khoá sẵn (PROD ✓ bản 7 13/12, md5 3/3 khớp DEV)) · PROD ✓ 13/12 (chủ dự án «Chạy PROD»; md5 3/3 khớp DEV, chỉ tạo mới — không sửa dữ liệu cũ) (chờ chủ dự án «chạy PROD»)
   Bản 10 (14/12, chủ dự án «mỗi lần nhắn 5 tin, còn thì «còn tiếp…», đọc thì nhắn tiếp, không đọc sau 5 phút nhắn tiếp, đến khi hết; rồi tuần tự»):
   SYS_TELEGRAM_CONFIG.SoMucMoiTin / ChoDocPhut (mặc định 5 / 5), HT_TAIKHOAN_TELEGRAM.NhipMsgId / NhipLuc / NhipDaDoc; NhanViec chọn mỗi người một tin
   (≤ 5 thông báo gộp hoặc một tin gửi bù) khi tin trước đã đọc hoặc quá 5 phút + ConLai; GuiBu gộp 5 mục / tin. DEV ✓ 14/12 (chạy 2 lần, thử 4 ca trong giao dịch rồi
   hoàn tác; md5 NhanViec 9A7E46C2, GuiBu 2A214601). PROD ✓ 14/12 (chủ dự án «Chạy PROD + đóng gói»; md5 4/4 = DEV, SoMucMoiTin/ChoDocPhut = 5/5); SQL phải chạy TRƯỚC khi cài BE bản 10 (BE đọc cột mới).
   Bản 10 sửa 14/12: gộp lại phần «tên Telegram ở hồ sơ nhân sự» (telegram_hoso_nhansu_14-12.sql) vào NhanViec — bản 10 lúc đầu đã đè mất; DEV + PROD ✓ (md5 500EBC9B).
   Bản 11 (14/12, chủ dự án «admin cấu hình chọn gửi những ai trong phân quyền và trong thông tin nhân sự; mặc định không gửi»): SYS_MENU thongbao_telegramnhancontroller,
   fn_HT_Telegram_DuocGui, sp_HT_Telegram_ChonGui; LayViec / GuiBu / NhanViec chỉ người được chọn. DEV ✓ 14/12 (thử trong giao dịch rồi hoàn tác; md5 NhanViec 5F3D5AB8,
   GuiBu 964817CC, LayViec E092B820, ChonGui EE8D873A, fn C8F7C1DD). PROD ✓ 14/12 (chủ dự án «Chạy PROD»; md5 7/7 = DEV kể cả sp_HR_NhanSu_Telegram; 0 người được chọn gửi) — từ đây MỌI tin đang chờ thành «bỏ qua» tới khi admin chọn người nhận;
   chạy kèm telegram_hoso_nhansu_14-12.sql (sp_HR_NhanSu_Telegram 7E98F1CF) và TRƯỚC khi cài BE bản 11.
   ============================================================================ */
SET NOCOUNT ON;

IF OBJECT_ID('dbo.SYS_TELEGRAM_CONFIG') IS NULL
CREATE TABLE dbo.SYS_TELEGRAM_CONFIG (
    Id int NOT NULL CONSTRAINT PK_SYS_TELEGRAM_CONFIG PRIMARY KEY CONSTRAINT DF_SYS_TELEGRAM_CONFIG_Id DEFAULT 1,
    IsEnabled bit NOT NULL CONSTRAINT DF_SYS_TELEGRAM_CONFIG_IsEnabled DEFAULT 1,
    ApiId int NOT NULL CONSTRAINT DF_SYS_TELEGRAM_CONFIG_ApiId DEFAULT 38158743,
    ApiHash nvarchar(255) NULL,                     -- «tg1:…» đã mã hoá (admin nhập trên web)
    AppTitle nvarchar(100) NOT NULL CONSTRAINT DF_SYS_TELEGRAM_CONFIG_AppTitle DEFAULT N'HinovaTaskNotifier',
    ShortName nvarchar(50) NOT NULL CONSTRAINT DF_SYS_TELEGRAM_CONFIG_ShortName DEFAULT N'Hinova',
    AppUrl nvarchar(255) NOT NULL CONSTRAINT DF_SYS_TELEGRAM_CONFIG_AppUrl DEFAULT N'https://smart.sjob.vn',
    PhoneNumber nvarchar(20) NOT NULL CONSTRAINT DF_SYS_TELEGRAM_CONFIG_PhoneNumber DEFAULT N'+84867496886',
    DefaultGroupId bigint NULL,
    SessionData varbinary(max) NULL,                -- phiên WTelegram đã mã hoá AES-GCM
    ConnectionStatus nvarchar(50) NOT NULL CONSTRAINT DF_SYS_TELEGRAM_CONFIG_ConnectionStatus DEFAULT N'Disconnected',
    LastConnectedAt datetime NULL,
    CONSTRAINT CK_SYS_TELEGRAM_CONFIG_MotDong CHECK (Id = 1)
);
GO
-- cột bổ sung (ngoài đặc tả, phục vụ vận hành)
IF COL_LENGTH('dbo.SYS_TELEGRAM_CONFIG', 'LoaiNhac') IS NULL ALTER TABLE dbo.SYS_TELEGRAM_CONFIG ADD LoaiNhac nvarchar(500) NOT NULL CONSTRAINT DF_SYS_TELEGRAM_CONFIG_LoaiNhac DEFAULT N'NHAC,NHACNGAY,TAICHINH,GIAOVIEC,TBNHANH,HETHONG';
IF COL_LENGTH('dbo.SYS_TELEGRAM_CONFIG', 'GuiTu') IS NULL ALTER TABLE dbo.SYS_TELEGRAM_CONFIG ADD GuiTu datetime NULL;          -- chỉ gửi thông báo phát sinh từ lúc này (không gửi dồn)
IF COL_LENGTH('dbo.SYS_TELEGRAM_CONFIG', 'SoTinPhut') IS NULL ALTER TABLE dbo.SYS_TELEGRAM_CONFIG ADD SoTinPhut int NOT NULL CONSTRAINT DF_SYS_TELEGRAM_CONFIG_SoTinPhut DEFAULT 20;   -- giới hạn tốc độ
IF COL_LENGTH('dbo.SYS_TELEGRAM_CONFIG', 'LoiCuoi') IS NULL ALTER TABLE dbo.SYS_TELEGRAM_CONFIG ADD LoiCuoi nvarchar(1000) NULL;
IF COL_LENGTH('dbo.SYS_TELEGRAM_CONFIG', 'TamDungDen') IS NULL ALTER TABLE dbo.SYS_TELEGRAM_CONFIG ADD TamDungDen datetime NULL;  -- FLOOD_WAIT dài → tạm dừng cả hàng đợi
IF COL_LENGTH('dbo.SYS_TELEGRAM_CONFIG', 'NguoiSua') IS NULL ALTER TABLE dbo.SYS_TELEGRAM_CONFIG ADD NguoiSua varchar(256) NULL;
IF COL_LENGTH('dbo.SYS_TELEGRAM_CONFIG', 'NgaySua') IS NULL ALTER TABLE dbo.SYS_TELEGRAM_CONFIG ADD NgaySua datetime NULL;
-- bản 2 (13/12 tối, chủ dự án «tự quản trị, không phải nhân viên»): dịch vụ nền tự tra Telegram cho mọi tài khoản (SĐT hồ sơ / tên quản trị nhập), 1 người / 2 phút
IF COL_LENGTH('dbo.SYS_TELEGRAM_CONFIG', 'TuDongBo') IS NULL ALTER TABLE dbo.SYS_TELEGRAM_CONFIG ADD TuDongBo bit NOT NULL CONSTRAINT DF_SYS_TELEGRAM_CONFIG_TuDongBo DEFAULT 1;
-- bản 7 (13/12 khuya, chủ dự án «mặc định số ngày tự động xoá tin nhắn 1-1, mặc định 5 ngày»): tin đã gửi quá N ngày tự xoá hai bên; 0 = không tự xoá
IF COL_LENGTH('dbo.SYS_TELEGRAM_CONFIG', 'TuXoaSauNgay') IS NULL ALTER TABLE dbo.SYS_TELEGRAM_CONFIG ADD TuXoaSauNgay int NOT NULL CONSTRAINT DF_SYS_TELEGRAM_CONFIG_TuXoaSauNgay DEFAULT 5;
-- bản 8 (13/12 khuya, chủ dự án «gửi tất cả thông báo nhắc nhở, tin nhắn người dùng đang có trên hệ thống»): gửi bù theo yêu cầu, gộp mỗi người thành vài tin
IF COL_LENGTH('dbo.SYS_TELEGRAM_CONFIG', 'GuiBuNgay') IS NULL ALTER TABLE dbo.SYS_TELEGRAM_CONFIG ADD GuiBuNgay int NOT NULL CONSTRAINT DF_SYS_TELEGRAM_CONFIG_GuiBuNgay DEFAULT 30;   -- lấy thông báo chưa đọc trong N ngày
IF COL_LENGTH('dbo.SYS_TELEGRAM_CONFIG', 'GuiBuYeuCau') IS NULL ALTER TABLE dbo.SYS_TELEGRAM_CONFIG ADD GuiBuYeuCau datetime NULL;   -- có giá trị → dịch vụ BE chạy sp_HT_Telegram_GuiBu một lần
IF COL_LENGTH('dbo.SYS_TELEGRAM_CONFIG', 'GuiBuNguoi') IS NULL ALTER TABLE dbo.SYS_TELEGRAM_CONFIG ADD GuiBuNguoi varchar(256) NULL;
IF COL_LENGTH('dbo.SYS_TELEGRAM_CONFIG', 'GuiBuLuc') IS NULL ALTER TABLE dbo.SYS_TELEGRAM_CONFIG ADD GuiBuLuc datetime NULL;
IF COL_LENGTH('dbo.SYS_TELEGRAM_CONFIG', 'GuiBuKetQua') IS NULL ALTER TABLE dbo.SYS_TELEGRAM_CONFIG ADD GuiBuKetQua nvarchar(300) NULL;
-- bản 10 (14/12, chủ dự án «mỗi lần nhắn 5 tin, nếu còn thì «còn tiếp…», người nhận đọc thì nhắn tiếp, không đọc thì sau 5 phút nhắn tiếp, đến khi hết; rồi tuần tự nhắn lại»)
IF COL_LENGTH('dbo.SYS_TELEGRAM_CONFIG', 'SoMucMoiTin') IS NULL ALTER TABLE dbo.SYS_TELEGRAM_CONFIG ADD SoMucMoiTin int NOT NULL CONSTRAINT DF_SYS_TELEGRAM_CONFIG_SoMucMoiTin DEFAULT 5;   -- mỗi tin gộp tối đa N thông báo
IF COL_LENGTH('dbo.SYS_TELEGRAM_CONFIG', 'ChoDocPhut') IS NULL ALTER TABLE dbo.SYS_TELEGRAM_CONFIG ADD ChoDocPhut int NOT NULL CONSTRAINT DF_SYS_TELEGRAM_CONFIG_ChoDocPhut DEFAULT 5;     -- chưa đọc tin trước thì chờ N phút mới nhắn tin tiếp
GO
-- bản 8: tin nhắn nội bộ (CHAT) cũng nhắn qua Telegram — thêm vào loại đang bật một lần (quản trị bỏ tick được)
IF COL_LENGTH('dbo.SYS_TELEGRAM_CONFIG', 'GuiBuLuc') IS NOT NULL
   AND EXISTS (SELECT 1 FROM dbo.SYS_TELEGRAM_CONFIG WHERE Id = 1 AND GuiBuLuc IS NULL AND GuiBuYeuCau IS NULL AND CHARINDEX(N',CHAT,', N',' + LoaiNhac + N',') = 0)
    UPDATE dbo.SYS_TELEGRAM_CONFIG SET LoaiNhac = LoaiNhac + N',CHAT' WHERE Id = 1;
-- lần chạy đầu bản 8: yêu cầu gửi bù ngay (chủ dự án yêu cầu); lần sau quản trị bấm «Gửi bù» trên màn
IF EXISTS (SELECT 1 FROM dbo.SYS_TELEGRAM_CONFIG WHERE Id = 1 AND GuiBuLuc IS NULL AND GuiBuYeuCau IS NULL)
    UPDATE dbo.SYS_TELEGRAM_CONFIG SET GuiBuYeuCau = GETDATE(), GuiBuNguoi = 'he-thong:ban8' WHERE Id = 1;
GO
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_TELEGRAM_CONFIG WHERE Id = 1) INSERT dbo.SYS_TELEGRAM_CONFIG (Id) VALUES (1);
GO

IF OBJECT_ID('dbo.HT_TAIKHOAN_TELEGRAM') IS NULL
CREATE TABLE dbo.HT_TAIKHOAN_TELEGRAM (
    TaiKhoanId uniqueidentifier NOT NULL CONSTRAINT PK_HT_TAIKHOAN_TELEGRAM PRIMARY KEY,
    TelegramUsername nvarchar(100) NULL,            -- không kèm @
    TelegramPhone nvarchar(20) NULL,                -- +84…; trống = lấy SĐT hồ sơ nhân viên
    TelegramUserId bigint NULL,
    TelegramAccessHash bigint NULL,
    IsTelegramContactSynced bit NOT NULL CONSTRAINT DF_HT_TAIKHOAN_TELEGRAM_Synced DEFAULT 0,
    NhanThongBao bit NOT NULL CONSTRAINT DF_HT_TAIKHOAN_TELEGRAM_Nhan DEFAULT 1,
    LoiDongBo nvarchar(500) NULL,
    DongBoLuc datetime NULL,
    NgayTao datetime NOT NULL CONSTRAINT DF_HT_TAIKHOAN_TELEGRAM_NgayTao DEFAULT GETDATE(),
    NgaySua datetime NULL,
    NguoiSua varchar(256) NULL
);
GO
-- bản 3 (13/12 tối, chủ dự án): nhân viên nghỉ → tự khoá, không nhắn nữa + xoá toàn bộ lịch sử tin nhắn hai bên; đi làm lại → tự mở
IF COL_LENGTH('dbo.HT_TAIKHOAN_TELEGRAM', 'DaKhoa') IS NULL ALTER TABLE dbo.HT_TAIKHOAN_TELEGRAM ADD DaKhoa bit NOT NULL CONSTRAINT DF_HT_TAIKHOAN_TELEGRAM_DaKhoa DEFAULT 0;
IF COL_LENGTH('dbo.HT_TAIKHOAN_TELEGRAM', 'KhoaLyDo') IS NULL ALTER TABLE dbo.HT_TAIKHOAN_TELEGRAM ADD KhoaLyDo nvarchar(50) NULL;       -- NGHIVIEC (tự động)
IF COL_LENGTH('dbo.HT_TAIKHOAN_TELEGRAM', 'KhoaLuc') IS NULL ALTER TABLE dbo.HT_TAIKHOAN_TELEGRAM ADD KhoaLuc datetime NULL;
IF COL_LENGTH('dbo.HT_TAIKHOAN_TELEGRAM', 'XoaLichSuLuc') IS NULL ALTER TABLE dbo.HT_TAIKHOAN_TELEGRAM ADD XoaLichSuLuc datetime NULL; -- đã xoá lịch sử tin nhắn hai bên
IF COL_LENGTH('dbo.HT_TAIKHOAN_TELEGRAM', 'XoaLichSuLoi') IS NULL ALTER TABLE dbo.HT_TAIKHOAN_TELEGRAM ADD XoaLichSuLoi nvarchar(500) NULL;
-- bản 5 (13/12 khuya, chủ dự án «admin cấu hình ngoại lệ không nhắn cho bất cứ ai»): NhanThongBao = 0 là NGOẠI LỆ — không bao giờ nhắn người đó
IF COL_LENGTH('dbo.HT_TAIKHOAN_TELEGRAM', 'NgoaiLeLyDo') IS NULL ALTER TABLE dbo.HT_TAIKHOAN_TELEGRAM ADD NgoaiLeLyDo nvarchar(300) NULL;
IF COL_LENGTH('dbo.HT_TAIKHOAN_TELEGRAM', 'NgoaiLeNguoi') IS NULL ALTER TABLE dbo.HT_TAIKHOAN_TELEGRAM ADD NgoaiLeNguoi varchar(256) NULL;
IF COL_LENGTH('dbo.HT_TAIKHOAN_TELEGRAM', 'NgoaiLeLuc') IS NULL ALTER TABLE dbo.HT_TAIKHOAN_TELEGRAM ADD NgoaiLeLuc datetime NULL;
-- bản 6 (13/12 khuya, chủ dự án «admin có quyền xoá bất cứ khi nào tin nhắn 1-1 tự động»): yêu cầu xoá toàn bộ lịch sử với một người (hai bên)
IF COL_LENGTH('dbo.HT_TAIKHOAN_TELEGRAM', 'XoaLichSuYeuCau') IS NULL ALTER TABLE dbo.HT_TAIKHOAN_TELEGRAM ADD XoaLichSuYeuCau datetime NULL;
IF COL_LENGTH('dbo.HT_TAIKHOAN_TELEGRAM', 'XoaLichSuNguoi') IS NULL ALTER TABLE dbo.HT_TAIKHOAN_TELEGRAM ADD XoaLichSuNguoi varchar(256) NULL;
-- bản 7b: số ngày tự xoá RIÊNG từng người (NULL = theo SYS_TELEGRAM_CONFIG.TuXoaSauNgay; 0 = không tự xoá người này)
IF COL_LENGTH('dbo.HT_TAIKHOAN_TELEGRAM', 'TuXoaSauNgay') IS NULL ALTER TABLE dbo.HT_TAIKHOAN_TELEGRAM ADD TuXoaSauNgay int NULL;
-- bản 8: tên Telegram (@username) đọc được từ Telegram — dùng hiện «người gửi» (chủ dự án: chỉ hiện UserName, không hiện biệt danh)
IF COL_LENGTH('dbo.HT_TAIKHOAN_TELEGRAM', 'TelegramTen') IS NULL ALTER TABLE dbo.HT_TAIKHOAN_TELEGRAM ADD TelegramTen nvarchar(100) NULL;
IF COL_LENGTH('dbo.HT_TAIKHOAN_TELEGRAM', 'TelegramTenLuc') IS NULL ALTER TABLE dbo.HT_TAIKHOAN_TELEGRAM ADD TelegramTenLuc datetime NULL;
-- bản 10: nhịp gửi từng người — tin cuối đã gửi (id Telegram, lúc gửi) + đã đọc chưa (dịch vụ BE đọc read_outbox_max_id)
IF COL_LENGTH('dbo.HT_TAIKHOAN_TELEGRAM', 'NhipMsgId') IS NULL ALTER TABLE dbo.HT_TAIKHOAN_TELEGRAM ADD NhipMsgId bigint NULL;
IF COL_LENGTH('dbo.HT_TAIKHOAN_TELEGRAM', 'NhipLuc') IS NULL ALTER TABLE dbo.HT_TAIKHOAN_TELEGRAM ADD NhipLuc datetime NULL;
IF COL_LENGTH('dbo.HT_TAIKHOAN_TELEGRAM', 'NhipDaDoc') IS NULL ALTER TABLE dbo.HT_TAIKHOAN_TELEGRAM ADD NhipDaDoc bit NOT NULL CONSTRAINT DF_HT_TAIKHOAN_TELEGRAM_NhipDaDoc DEFAULT 1;
GO

IF OBJECT_ID('dbo.HT_TELEGRAM_HANGDOI') IS NULL
CREATE TABLE dbo.HT_TELEGRAM_HANGDOI (
    Id bigint IDENTITY(1,1) NOT NULL CONSTRAINT PK_HT_TELEGRAM_HANGDOI PRIMARY KEY,
    Nguon varchar(20) NOT NULL,                     -- NHAC (DUAN_THONGBAO_NHACVIEC) · HETHONG (THONGBAO_NGUOIDUNG) · THU (Gửi thử)
    NguonId uniqueidentifier NULL,
    LoaiNhac nvarchar(100) NULL,
    RecipientUserId uniqueidentifier NULL,          -- TAIKHOAN.Id
    Title nvarchar(1000) NOT NULL,
    Body nvarchar(max) NULL,
    ActionUrl nvarchar(2000) NULL,
    Khoa nvarchar(400) NULL,
    TrangThai varchar(20) NOT NULL CONSTRAINT DF_HT_TELEGRAM_HANGDOI_TT DEFAULT 'CHO',   -- CHO · DANGGUI · DAGUI · LOI · BOQUA
    GuiToi varchar(10) NULL,                        -- USER · NHOM
    SoLanThu int NOT NULL CONSTRAINT DF_HT_TELEGRAM_HANGDOI_Thu DEFAULT 0,
    ThuLaiLuc datetime NULL,
    KhoaMay nvarchar(100) NULL,
    NhanLuc datetime NULL,
    TelegramMsgId bigint NULL,
    Loi nvarchar(1000) NULL,
    NgayTao datetime NOT NULL CONSTRAINT DF_HT_TELEGRAM_HANGDOI_NgayTao DEFAULT GETDATE(),
    GuiLuc datetime NULL
);
GO
-- bản 6: xoá từng tin đã gửi (hai bên) theo yêu cầu quản trị — dịch vụ BE xoá bằng Messages_DeleteMessages(revoke)
IF COL_LENGTH('dbo.HT_TELEGRAM_HANGDOI', 'XoaYeuCauLuc') IS NULL ALTER TABLE dbo.HT_TELEGRAM_HANGDOI ADD XoaYeuCauLuc datetime NULL;
IF COL_LENGTH('dbo.HT_TELEGRAM_HANGDOI', 'XoaNguoi') IS NULL ALTER TABLE dbo.HT_TELEGRAM_HANGDOI ADD XoaNguoi varchar(256) NULL;
IF COL_LENGTH('dbo.HT_TELEGRAM_HANGDOI', 'XoaLuc') IS NULL ALTER TABLE dbo.HT_TELEGRAM_HANGDOI ADD XoaLuc datetime NULL;
IF COL_LENGTH('dbo.HT_TELEGRAM_HANGDOI', 'XoaLoi') IS NULL ALTER TABLE dbo.HT_TELEGRAM_HANGDOI ADD XoaLoi nvarchar(500) NULL;
-- bản 8: người gửi (TAIKHOAN.Id) + dòng đã gộp vào tin gửi bù (TrangThai GOP)
IF COL_LENGTH('dbo.HT_TELEGRAM_HANGDOI', 'NguoiGuiId') IS NULL ALTER TABLE dbo.HT_TELEGRAM_HANGDOI ADD NguoiGuiId uniqueidentifier NULL;
IF COL_LENGTH('dbo.HT_TELEGRAM_HANGDOI', 'GopVaoId') IS NULL ALTER TABLE dbo.HT_TELEGRAM_HANGDOI ADD GopVaoId bigint NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_HT_TELEGRAM_HANGDOI_Nguon' AND object_id = OBJECT_ID('dbo.HT_TELEGRAM_HANGDOI'))
    CREATE UNIQUE INDEX UX_HT_TELEGRAM_HANGDOI_Nguon ON dbo.HT_TELEGRAM_HANGDOI (Nguon, NguonId, RecipientUserId) WHERE NguonId IS NOT NULL;
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HT_TELEGRAM_HANGDOI_Cho' AND object_id = OBJECT_ID('dbo.HT_TELEGRAM_HANGDOI'))
    CREATE INDEX IX_HT_TELEGRAM_HANGDOI_Cho ON dbo.HT_TELEGRAM_HANGDOI (TrangThai, ThuLaiLuc) INCLUDE (RecipientUserId);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HT_TELEGRAM_HANGDOI_Khoa' AND object_id = OBJECT_ID('dbo.HT_TELEGRAM_HANGDOI'))
    CREATE INDEX IX_HT_TELEGRAM_HANGDOI_Khoa ON dbo.HT_TELEGRAM_HANGDOI (RecipientUserId, Khoa, NgayTao) WHERE Khoa IS NOT NULL;
GO

/* Bản 11 (14/12, chủ dự án «admin cấu hình chọn gửi những ai trong phân quyền, và trong thông tin nhân sự. Mặc định không gửi»):
   chức năng SYS_MENU «Thông báo · Nhận qua Telegram» (không hiện menu) — CHỈ người có quyền Xem chức năng này mới được nhắn Telegram.
   Admin bật / tắt ở /VaiTro (vai trò · nhóm · từng người) hoặc ô «Gửi thông báo qua Telegram» trong hồ sơ nhân sự / bảng Người nhận
   (cả hai ghi quyền riêng HT_QUYEN_RIENG qua sp_HT_QuyenRieng_Luu — cùng một nguồn). Không cấp sẵn cho ai = mặc định không gửi.
   «Ngoại lệ — không nhắn» (NhanThongBao = 0) và khoá nghỉ việc vẫn thắng. «Gửi thử» không xét. */
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'thongbao_telegramnhancontroller')
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    SELECT 'thongbao_telegramnhancontroller', 'chucnang', 'thongbao_telegramnhan', N'Thông báo · Nhận qua Telegram',
           (SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'cauhinhhethongcontroller'), 1001, 1, 0, 0, 0, 0, 0, 1, 0;
GO
CREATE OR ALTER FUNCTION dbo.fn_HT_Telegram_DuocGui()
RETURNS TABLE
AS RETURN
    SELECT q.TaiKhoanId FROM dbo.fn_HT_QuyenHieuLuc_Bang(NULL) q WHERE q.ControllerName = 'thongbao_telegramnhancontroller' AND q.Ma & 1 = 1;
GO

/* Chọn / bỏ gửi Telegram cho nhiều tài khoản (@iDs: TaiKhoanId cách nhau dấu phẩy) — ghi quyền riêng qua sp_HT_QuyenRieng_Luu
   (chỉ admin, có lịch sử + phục hồi theo lần ở /VaiTro). Gửi = cấp thêm Xem; bỏ = xoá cấp thêm, vai trò / nhóm đang cấp thì chặn riêng. */
CREATE OR ALTER PROCEDURE dbo.sp_HT_Telegram_ChonGui
    @iNguoi varchar(256), @iDs nvarchar(max), @iGui bit, @iIm bit = 0   -- @iIm = 1: không trả kết quả (gọi từ SP khác, tránh INSERT EXEC lồng)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @c varchar(256) = 'thongbao_telegramnhancontroller', @id uniqueidentifier, @json nvarchar(200), @so int = 0;
    DECLARE @lyDo nvarchar(500) = CASE WHEN @iGui = 1 THEN N'Chọn gửi thông báo qua Telegram' ELSE N'Bỏ gửi thông báo qua Telegram' END;
    DECLARE @kq TABLE (SoThayDoi int, Lo uniqueidentifier, UserName varchar(256));
    DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
        SELECT DISTINCT TRY_CAST(LTRIM(RTRIM(value)) AS uniqueidentifier) FROM STRING_SPLIT(ISNULL(@iDs, N''), N',') WHERE TRY_CAST(LTRIM(RTRIM(value)) AS uniqueidentifier) IS NOT NULL;
    OPEN cur; FETCH NEXT FROM cur INTO @id;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        DECLARE @vt int = ISNULL((SELECT MaChinh | MaNhom FROM dbo.fn_HT_QuyenRieng_MaVaiTro(@id) WHERE ControllerName = @c), 0);
        SET @json = CASE WHEN @iGui = 1 THEN N'[{"c":"' + @c + N'","b":0,"t":1}]'
                         WHEN @vt & 1 = 1 THEN N'[{"c":"' + @c + N'","b":63,"t":0}]'
                         ELSE N'[{"c":"' + @c + N'","b":0,"t":0}]' END;
        IF NOT (dbo.fn_HT_QuyenRieng_MienTru((SELECT LOWER(UserName) FROM dbo.TAIKHOAN WHERE Id = @id)) = 1)
        BEGIN
            DELETE @kq;
            INSERT @kq EXEC dbo.sp_HT_QuyenRieng_Luu @iNguoi = @iNguoi, @iTaiKhoanId = @id, @iJson = @json, @iLyDo = @lyDo;
            SET @so += ISNULL((SELECT SUM(SoThayDoi) FROM @kq), 0);
        END;
        FETCH NEXT FROM cur INTO @id;
    END;
    CLOSE cur; DEALLOCATE cur;
    IF ISNULL(@iIm, 0) = 0 SELECT @so SoThayDoi;
END
GO

/* Chép thông báo cá nhân mới vào hàng đợi. Trả số dòng CHO mới. */
CREATE OR ALTER PROCEDURE dbo.sp_HT_Telegram_LayViec
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @bat bit, @hash nvarchar(255), @phien int, @tu datetime, @loai nvarchar(500), @now datetime = GETDATE();
    SELECT @bat = IsEnabled, @hash = ApiHash, @phien = CASE WHEN SessionData IS NULL THEN 0 ELSE 1 END, @tu = GuiTu, @loai = LoaiNhac
    FROM dbo.SYS_TELEGRAM_CONFIG WHERE Id = 1;
    IF ISNULL(@bat, 0) = 0 OR NULLIF(@hash, N'') IS NULL OR ISNULL(@phien, 0) = 0 BEGIN SELECT 0 SoMoi; RETURN; END;
    IF @tu IS NULL BEGIN UPDATE dbo.SYS_TELEGRAM_CONFIG SET GuiTu = @now WHERE Id = 1; SELECT 0 SoMoi; RETURN; END;
    DECLARE @hai datetime = DATEADD(DAY, -2, @now);
    DECLARE @dsLoai TABLE (Loai nvarchar(100) PRIMARY KEY);
    INSERT @dsLoai SELECT DISTINCT LTRIM(RTRIM(value)) FROM STRING_SPLIT(ISNULL(@loai, N''), N',') WHERE LTRIM(RTRIM(value)) <> N'';

    DECLARE @moi TABLE (Nguon varchar(20), NguonId uniqueidentifier, LoaiNhac nvarchar(100), UserId uniqueidentifier, Title nvarchar(1000),
                        Body nvarchar(max), Url nvarchar(2000), Khoa nvarchar(400), Luc datetime, TrungGiaoViec bit, NguoiGuiId uniqueidentifier);

    -- 1. Lời nhắc / chuông (mọi SP, job, C# ghi vào DUAN_THONGBAO_NHACVIEC)
    INSERT @moi
    SELECT 'NHAC', n.Id, n.LoaiNhac, n.UserId, LEFT(n.TieuDe, 1000),
           LEFT(CASE WHEN n.LoaiNhac = N'TBNHANH' THEN COALESCE(h.NoiDung, CASE WHEN ISJSON(n.NoiDung) = 1 THEN JSON_VALUE(n.NoiDung, '$.Nd') END)
                     WHEN ISJSON(n.NoiDung) = 1 THEN COALESCE(JSON_VALUE(n.NoiDung, '$.Nd'), JSON_VALUE(n.NoiDung, '$.NoiDung'), JSON_VALUE(n.NoiDung, '$.MoTa'))
                     ELSE n.NoiDung END, 3000),
           n.Url, CASE WHEN ISJSON(n.NoiDung) = 1 THEN LEFT(JSON_VALUE(n.NoiDung, '$.Khoa'), 400) END, n.NgayNhac, 0, g.Id
    FROM dbo.DUAN_THONGBAO_NHACVIEC n
    JOIN @dsLoai l ON l.Loai = n.LoaiNhac
    JOIN dbo.TAIKHOAN t ON t.Id = n.UserId AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1
    OUTER APPLY (SELECT TOP 1 x.Id FROM dbo.TAIKHOAN x WHERE x.UserName = n.NguoiTao AND ISNULL(x.IsDeleted, 0) = 0) g   -- người gửi (NguoiTao là tên đăng nhập; «he-thong…» → không có)
    LEFT JOIN dbo.HT_TBNHANH h ON n.LoaiNhac = N'TBNHANH' AND h.Id = TRY_CAST(CASE WHEN ISJSON(n.NoiDung) = 1 THEN JSON_VALUE(n.NoiDung, '$.TbId') END AS uniqueidentifier)
    WHERE n.NgayNhac <= @now
      AND (n.NgayNhac >= @tu OR n.NgayTao >= @tu)
      AND (n.NgayNhac >= @hai OR n.NgayTao >= @hai)
      AND (n.LoaiNhac <> N'TBNHANH' OR ISNULL(h.IsDeleted, 1) = 0)
      AND NOT EXISTS (SELECT 1 FROM dbo.HT_TELEGRAM_HANGDOI q WHERE q.Nguon = 'NHAC' AND q.NguonId = n.Id AND q.RecipientUserId = n.UserId);

    -- 2. Thông báo hệ cũ (HETHONG_THONGBAO + THONGBAO_NGUOIDUNG)
    IF EXISTS (SELECT 1 FROM @dsLoai WHERE Loai = N'HETHONG')
        INSERT @moi
        SELECT 'HETHONG', u.Id, N'HETHONG', u.TaiKhoanId, LEFT(b.TieuDe, 1000), LEFT(b.NoiDung, 3000),
               CASE WHEN b.Type IN (1, 3) THEN N'/XuLyCongViec/Index' ELSE N'/Home/Index' END, NULL, b.NgayTao,
               CASE WHEN b.Type = 1 AND EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC g WHERE g.UserId = u.TaiKhoanId AND g.LoaiNhac = N'GIAOVIEC'
                                                 AND g.NgayTao BETWEEN DATEADD(MINUTE, -2, b.NgayTao) AND DATEADD(MINUTE, 2, b.NgayTao)) THEN 1 ELSE 0 END, gg.Id
        FROM dbo.THONGBAO_NGUOIDUNG u
        JOIN dbo.HETHONG_THONGBAO b ON b.Id = u.ThongBaoId AND ISNULL(b.IsDeleted, 0) = 0
        JOIN dbo.TAIKHOAN t ON t.Id = u.TaiKhoanId AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1
        OUTER APPLY (SELECT TOP 1 x.Id FROM dbo.TAIKHOAN x WHERE x.UserName = b.NguoiTao AND ISNULL(x.IsDeleted, 0) = 0) gg
        WHERE b.NgayTao >= @tu AND b.NgayTao >= @hai AND b.NgayTao <= @now AND ISNULL(u.Is_Read, 0) = 0
          AND NOT EXISTS (SELECT 1 FROM dbo.HT_TELEGRAM_HANGDOI q WHERE q.Nguon = 'HETHONG' AND q.NguonId = u.Id AND q.RecipientUserId = u.TaiKhoanId);

    -- 3. Tin nhắn nội bộ (bản 8): tin CHAT (dòng DUAN_THONGBAO_NHACVIEC của người gửi, CongViecId = phòng) → mọi thành viên phòng (PHONGCHAT) trừ người gửi
    IF EXISTS (SELECT 1 FROM @dsLoai WHERE Loai = N'CHAT')
        INSERT @moi
        SELECT 'CHAT', m.Id, N'CHAT', tv.UserId, CASE WHEN ISJSON(tv.NoiDung) = 1 AND JSON_VALUE(tv.NoiDung, '$.Nhom') = 'true' THEN LEFT(N'Nhóm ' + ISNULL(tv.TieuDe, N''), 1000) ELSE N'Tin nhắn riêng' END,   -- 1-1: TieuDe là họ tên người kia → không dùng (chỉ hiện tên đăng nhập)
               LEFT(COALESCE(CASE WHEN ISJSON(m.NoiDung) = 1 THEN JSON_VALUE(m.NoiDung, '$.Chu') END, m.TieuDe), 3000),
               N'/Home/Index?sbchat=' + CONVERT(nvarchar(36), m.CongViecId), NULL, m.NgayTao, 0, m.UserId
        FROM dbo.DUAN_THONGBAO_NHACVIEC m
        JOIN dbo.DUAN_THONGBAO_NHACVIEC tv ON tv.LoaiNhac = N'PHONGCHAT' AND tv.CongViecId = m.CongViecId AND tv.UserId <> m.UserId
        JOIN dbo.TAIKHOAN t ON t.Id = tv.UserId AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1
        WHERE m.LoaiNhac = N'CHAT' AND m.NgayTao >= @tu AND m.NgayTao >= @hai AND m.NgayTao <= @now
          AND (ISJSON(m.NoiDung) = 0 OR (ISNULL(JSON_VALUE(m.NoiDung, '$.HeThong'), 'false') = 'false' AND ISNULL(JSON_VALUE(m.NoiDung, '$.ThuHoi'), 'false') = 'false'))
          AND NOT EXISTS (SELECT 1 FROM dbo.HT_TELEGRAM_HANGDOI q WHERE q.Nguon = 'CHAT' AND q.NguonId = m.Id AND q.RecipientUserId = tv.UserId);

    -- bản 11: chỉ người admin chọn gửi (quyền «Thông báo · Nhận qua Telegram») — mặc định không gửi
    DELETE @moi WHERE UserId NOT IN (SELECT TaiKhoanId FROM dbo.fn_HT_Telegram_DuocGui());
    ;WITH x AS (
        SELECT m.*, ROW_NUMBER() OVER (PARTITION BY m.UserId, ISNULL(m.Khoa, CONVERT(nvarchar(36), m.NguonId)), CAST(m.Luc AS date) ORDER BY m.Luc) Stt
        FROM @moi m)
    INSERT dbo.HT_TELEGRAM_HANGDOI (Nguon, NguonId, LoaiNhac, RecipientUserId, Title, Body, ActionUrl, Khoa, NguoiGuiId, TrangThai, Loi)
    SELECT x.Nguon, x.NguonId, x.LoaiNhac, x.UserId, ISNULL(NULLIF(x.Title, N''), N'Thông báo SmartBee'), x.Body, x.Url, x.Khoa, x.NguoiGuiId,
           CASE WHEN x.TrungGiaoViec = 1 OR x.Stt > 1
                  OR (x.Khoa IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.HT_TELEGRAM_HANGDOI q WHERE q.RecipientUserId = x.UserId AND q.Khoa = x.Khoa
                                                     AND q.NgayTao >= CAST(@now AS date) AND q.TrangThai IN ('CHO', 'DANGGUI', 'DAGUI')))
                THEN 'BOQUA' ELSE 'CHO' END,
           CASE WHEN x.TrungGiaoViec = 1 THEN N'Trùng lời nhắc giao việc' WHEN x.Stt > 1 OR x.Khoa IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.HT_TELEGRAM_HANGDOI q WHERE q.RecipientUserId = x.UserId AND q.Khoa = x.Khoa
                                                     AND q.NgayTao >= CAST(@now AS date) AND q.TrangThai IN ('CHO', 'DANGGUI', 'DAGUI')) THEN N'Trùng khoá thông báo trong ngày' END
    FROM x
    WHERE NOT EXISTS (SELECT 1 FROM dbo.HT_TELEGRAM_HANGDOI q WHERE q.Nguon = x.Nguon AND q.NguonId = x.NguonId AND q.RecipientUserId = x.UserId);

    SELECT @@ROWCOUNT SoMoi;
END
GO

/* Nhận một lô việc để gửi (một máy giữ khoá sp_getapplock; vẫn UPDLOCK + READPAST). Việc «DANGGUI» kẹt quá 10 phút trả về CHO.
   Bản 10 — nhịp gửi từng người: @SoLuong = số NGƯỜI mỗi lô; mỗi người một tin = tối đa SoMucMoiTin thông báo (BE gộp) hoặc một tin gửi bù;
   người còn tin trước CHƯA ĐỌC và chưa quá ChoDocPhut phút thì chưa nhận tin tiếp. «Gửi thử» (THU) không chờ. ConLai = số thông báo còn lại sau lô này. */
CREATE OR ALTER PROCEDURE dbo.sp_HT_Telegram_NhanViec
    @May nvarchar(100), @SoLuong int = 10
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @now datetime = GETDATE(), @dung datetime, @muc int, @cho int;
    SELECT @dung = TamDungDen, @muc = SoMucMoiTin, @cho = ChoDocPhut FROM dbo.SYS_TELEGRAM_CONFIG WHERE Id = 1;
    IF @dung IS NOT NULL AND @dung > @now RETURN;
    SET @muc = CASE WHEN @muc IS NULL OR @muc < 1 THEN 5 WHEN @muc > 20 THEN 20 ELSE @muc END;
    SET @cho = CASE WHEN @cho IS NULL OR @cho < 0 THEN 5 WHEN @cho > 120 THEN 120 ELSE @cho END;
    UPDATE dbo.HT_TELEGRAM_HANGDOI SET TrangThai = 'CHO' WHERE TrangThai = 'DANGGUI' AND NhanLuc < DATEADD(MINUTE, -10, @now);
    -- bản 11: người không được chọn gửi → bỏ qua (gồm tin đã vào hàng đợi trước khi admin bỏ chọn)
    UPDATE q SET TrangThai = 'BOQUA', Loi = N'Chưa chọn gửi Telegram (Phân quyền / hồ sơ nhân sự)', GuiLuc = @now
    FROM dbo.HT_TELEGRAM_HANGDOI q
    WHERE q.TrangThai = 'CHO' AND q.Nguon <> 'THU' AND q.RecipientUserId IS NOT NULL
      AND q.RecipientUserId NOT IN (SELECT TaiKhoanId FROM dbo.fn_HT_Telegram_DuocGui());

    CREATE TABLE #u (Id bigint PRIMARY KEY, Nguoi uniqueidentifier, Rieng bit, r1 int, rl int);
    INSERT #u (Id, Nguoi, Rieng, r1, rl)
    SELECT q.Id, q.RecipientUserId, x.Rieng,
           ROW_NUMBER() OVER (PARTITION BY q.RecipientUserId ORDER BY q.Id),
           ROW_NUMBER() OVER (PARTITION BY q.RecipientUserId, x.Rieng ORDER BY q.Id)
    FROM dbo.HT_TELEGRAM_HANGDOI q WITH (READPAST)
    LEFT JOIN dbo.HT_TAIKHOAN_TELEGRAM lk ON lk.TaiKhoanId = q.RecipientUserId
    CROSS APPLY (SELECT CAST(CASE WHEN q.Nguon IN ('GUIBU', 'THU') OR q.RecipientUserId IS NULL THEN 1 ELSE 0 END AS bit) Rieng) x
    WHERE q.TrangThai = 'CHO' AND (q.ThuLaiLuc IS NULL OR q.ThuLaiLuc <= @now)
      AND (q.Nguon = 'THU' OR lk.TaiKhoanId IS NULL OR lk.NhipLuc IS NULL OR lk.NhipDaDoc = 1 OR lk.NhipLuc <= DATEADD(MINUTE, -@cho, @now));
    -- mỗi người: dòng đầu là gửi bù / gửi thử → chỉ dòng đó; không thì tối đa @muc thông báo thường (gộp một tin)
    DELETE u FROM #u u JOIN #u f ON f.Nguoi = u.Nguoi AND f.r1 = 1
    WHERE NOT ((f.Rieng = 1 AND u.r1 = 1) OR (f.Rieng = 0 AND u.Rieng = 0 AND u.rl <= @muc));
    DELETE #u WHERE Nguoi IS NULL AND r1 > 1;
    DELETE u FROM #u u WHERE u.Nguoi IN (SELECT Nguoi FROM (SELECT Nguoi, MIN(Id) m FROM #u GROUP BY Nguoi) n
                                         WHERE n.m NOT IN (SELECT TOP (@SoLuong) MIN(Id) FROM #u GROUP BY Nguoi ORDER BY MIN(Id)));

    DECLARE @ids TABLE (Id bigint PRIMARY KEY);
    UPDATE q SET TrangThai = 'DANGGUI', KhoaMay = @May, NhanLuc = @now, SoLanThu = q.SoLanThu + 1
    OUTPUT inserted.Id INTO @ids
    FROM dbo.HT_TELEGRAM_HANGDOI q WITH (UPDLOCK, READPAST, ROWLOCK) JOIN #u u ON u.Id = q.Id
    WHERE q.TrangThai = 'CHO';
    SELECT q.Id, q.Nguon, q.RecipientUserId, q.Title, q.Body, q.ActionUrl, q.SoLanThu, cl.ConLai,
           t.UserName, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen,
           COALESCE(NULLIF(lk.TelegramUsername, N''), NULLIF(ht.TelegramUsername, N'')) TelegramUsername,   -- 14/12 (telegram_hoso_nhansu_14-12.sql): thiếu thì tên Telegram ở hồ sơ nhân sự
           lk.TelegramUserId, lk.TelegramAccessHash, ISNULL(lk.NhanThongBao, 1) NhanThongBao, ISNULL(lk.DaKhoa, 0) DaKhoa, lk.TaiKhoanId LienKetId,
           lk.LoiDongBo, lk.DongBoLuc,
           COALESCE(NULLIF(lk.TelegramPhone, N''), NULLIF(ns.SoDienThoai, N'')) Phone,
           q.LoaiNhac, q.NgayTao, COALESCE(N'@' + NULLIF(gl.TelegramTen, N''), N'@' + NULLIF(gl.TelegramUsername, N''), g.UserName) NguoiGui   -- bản 8: chỉ tên Telegram / tên đăng nhập, không họ tên / biệt danh
    FROM @ids i JOIN dbo.HT_TELEGRAM_HANGDOI q ON q.Id = i.Id
    LEFT JOIN dbo.TAIKHOAN t ON t.Id = q.RecipientUserId
    LEFT JOIN dbo.HT_TAIKHOAN_TELEGRAM lk ON lk.TaiKhoanId = q.RecipientUserId
    LEFT JOIN dbo.TAIKHOAN g ON g.Id = q.NguoiGuiId
    LEFT JOIN dbo.HT_TAIKHOAN_TELEGRAM gl ON gl.TaiKhoanId = q.NguoiGuiId
    OUTER APPLY (SELECT SUM(ISNULL(gc.So, 1)) ConLai
                 FROM dbo.HT_TELEGRAM_HANGDOI c
                 OUTER APPLY (SELECT COUNT(*) So FROM dbo.HT_TELEGRAM_HANGDOI g WHERE c.Nguon = 'GUIBU' AND g.GopVaoId = c.Id HAVING c.Nguon = 'GUIBU') gc
                 WHERE c.RecipientUserId = q.RecipientUserId AND c.TrangThai = 'CHO' AND c.Nguon <> 'THU') cl
    OUTER APPLY (SELECT TOP 1 n.Id, n.SoDienThoai FROM dbo.THONGTINNHANSU n WHERE ISNULL(n.IsDeleted, 0) = 0 AND (n.Id = t.NhanSuId OR (t.NhanSuId IS NULL AND n.MaNhanSu IN (t.MaNV, t.UserName))) ORDER BY CASE WHEN n.Id = t.NhanSuId THEN 0 ELSE 1 END) ns   -- số mặc định = SĐT hồ sơ ThongTinNhanSu (NhanSuId, thiếu thì mã NV), KHÔNG lấy TAIKHOAN.SoDienThoai
    LEFT JOIN dbo.HR_NHANSU_TELEGRAM ht ON ht.NhanSuId = ns.Id
    ORDER BY q.Id;
END
GO

/* Nhân viên nghỉ việc → khoá Telegram (bản 3). «Nghỉ» = tài khoản bị xoá / khoá, hoặc hồ sơ không còn làm hôm nay theo nguồn duy nhất
   fn_HR_NhanSu_LamTrongKy. Khoá: ngừng nhắn + bỏ tin đang chờ; trả về danh sách cần xoá lịch sử hai bên (dịch vụ BE xoá bằng Telegram, revoke).
   Đi làm lại (khoá do NGHIVIEC) → tự mở, quản trị không phải làm gì. */
CREATE OR ALTER PROCEDURE dbo.sp_HT_Telegram_KhoaNghiViec
    @SoLuong int = 5
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @hom date = CAST(GETDATE() AS date);
    -- bản 4 (chủ dự án «mặc định nhân viên đi làm, có số là tự nhắn»): người đã nghỉ chưa từng có dòng Telegram cũng ghi dòng khoá ngay,
    -- để không bị tra theo SĐT hồ sơ và nhắn nhầm; người đang đi làm không cần dòng (mặc định nhận).
    INSERT dbo.HT_TAIKHOAN_TELEGRAM (TaiKhoanId, NhanThongBao, DaKhoa, KhoaLyDo, KhoaLuc, XoaLichSuLuc)
    SELECT t.Id, 1, 1, N'NGHIVIEC', GETDATE(), GETDATE()          -- chưa nhắn lần nào → không có lịch sử cần xoá
    FROM dbo.TAIKHOAN t
    WHERE NOT EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_TELEGRAM lk WHERE lk.TaiKhoanId = t.Id)
      AND (ISNULL(t.IsDeleted, 0) = 1 OR ISNULL(t.IsActived, 1) = 0
           OR (t.NhanSuId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.fn_HR_NhanSu_LamTrongKy(t.NhanSuId, @hom, @hom) f WHERE f.CoLam = 0)));
    DECLARE @tt TABLE (TaiKhoanId uniqueidentifier PRIMARY KEY, Nghi bit);
    INSERT @tt (TaiKhoanId, Nghi)
    SELECT lk.TaiKhoanId,
           CASE WHEN t.Id IS NULL OR ISNULL(t.IsDeleted, 0) = 1 OR ISNULL(t.IsActived, 1) = 0 THEN 1
                WHEN t.NhanSuId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.fn_HR_NhanSu_LamTrongKy(t.NhanSuId, @hom, @hom) f WHERE f.CoLam = 0) THEN 1
                ELSE 0 END
    FROM dbo.HT_TAIKHOAN_TELEGRAM lk LEFT JOIN dbo.TAIKHOAN t ON t.Id = lk.TaiKhoanId;

    UPDATE lk SET DaKhoa = 1, KhoaLyDo = N'NGHIVIEC', KhoaLuc = GETDATE(), XoaLichSuLuc = NULL, XoaLichSuLoi = NULL
    FROM dbo.HT_TAIKHOAN_TELEGRAM lk JOIN @tt x ON x.TaiKhoanId = lk.TaiKhoanId
    WHERE x.Nghi = 1 AND lk.DaKhoa = 0;

    UPDATE lk SET DaKhoa = 0, KhoaLyDo = NULL, KhoaLuc = NULL, LoiDongBo = NULL, DongBoLuc = NULL   -- đi làm lại: tự mở, tự tra lại Telegram
    FROM dbo.HT_TAIKHOAN_TELEGRAM lk JOIN @tt x ON x.TaiKhoanId = lk.TaiKhoanId
    WHERE x.Nghi = 0 AND lk.DaKhoa = 1 AND lk.KhoaLyDo = N'NGHIVIEC';

    UPDATE q SET TrangThai = 'BOQUA', Loi = N'Nhân viên đã nghỉ — khoá Telegram', GuiLuc = GETDATE()
    FROM dbo.HT_TELEGRAM_HANGDOI q JOIN dbo.HT_TAIKHOAN_TELEGRAM lk ON lk.TaiKhoanId = q.RecipientUserId
    WHERE lk.DaKhoa = 1 AND q.TrangThai = 'CHO';

    SELECT TOP (@SoLuong) lk.TaiKhoanId, lk.TelegramUserId, lk.TelegramAccessHash
    FROM dbo.HT_TAIKHOAN_TELEGRAM lk
    WHERE lk.DaKhoa = 1 AND lk.XoaLichSuLuc IS NULL AND lk.TelegramUserId IS NOT NULL AND lk.TelegramAccessHash IS NOT NULL
    ORDER BY lk.KhoaLuc;
END
GO

/* Bản 8 — GỬI BÙ: mọi thông báo nhắc nhở / tin nhắn nội bộ ĐANG CÓ (chưa đọc, trong N ngày) chưa từng đưa vào hàng đợi.
   Không nhắn từng cái (tránh dồn hàng trăm tin / Telegram khoá vì gửi dồn): mỗi người GỘP thành tin «Thông báo đang chờ bạn» 5 mục / tin (bản 10: SoMucMoiTin; tin sau đi khi đọc tin trước hoặc sau ChoDocPhut phút),
   mỗi mục có tiêu đề + người gửi (chỉ tên Telegram / tên đăng nhập) + link «Xem chi tiết trên SmartBee».
   Từng mục ghi vào hàng đợi trạng thái GOP (GopVaoId = tin gộp) → không gửi lại lần sau, LayViec cũng không nhắn trùng.
   Bỏ người đã khoá (nghỉ việc) / ngoại lệ không nhắn. Dịch vụ BE gọi khi SYS_TELEGRAM_CONFIG.GuiBuYeuCau có giá trị. */
CREATE OR ALTER PROCEDURE dbo.sp_HT_Telegram_GuiBu
    @Ngay int = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @now datetime = GETDATE(), @loai nvarchar(500), @n int;
    SELECT @loai = LoaiNhac, @n = ISNULL(@Ngay, GuiBuNgay) FROM dbo.SYS_TELEGRAM_CONFIG WHERE Id = 1;
    SET @n = CASE WHEN @n IS NULL OR @n < 1 THEN 30 WHEN @n > 365 THEN 365 ELSE @n END;
    DECLARE @tu datetime = DATEADD(DAY, -@n, @now);
    DECLARE @dsLoai TABLE (Loai nvarchar(100) PRIMARY KEY);
    INSERT @dsLoai SELECT DISTINCT LTRIM(RTRIM(value)) FROM STRING_SPLIT(ISNULL(@loai, N''), N',') WHERE LTRIM(RTRIM(value)) <> N'';

    CREATE TABLE #m (Nguon varchar(20), NguonId uniqueidentifier, LoaiNhac nvarchar(100), UserId uniqueidentifier, Title nvarchar(1000),
                     Body nvarchar(max), Url nvarchar(2000), Luc datetime, NguoiGuiId uniqueidentifier, Stt int NULL, Phan int NULL, Tong int NULL);

    -- 1. lời nhắc / chuông chưa đọc, chưa ẩn
    INSERT #m (Nguon, NguonId, LoaiNhac, UserId, Title, Body, Url, Luc, NguoiGuiId)
    SELECT 'NHAC', n.Id, n.LoaiNhac, n.UserId, LEFT(n.TieuDe, 1000),
           LEFT(CASE WHEN n.LoaiNhac = N'TBNHANH' THEN COALESCE(h.NoiDung, CASE WHEN ISJSON(n.NoiDung) = 1 THEN JSON_VALUE(n.NoiDung, '$.Nd') END)
                     WHEN ISJSON(n.NoiDung) = 1 THEN COALESCE(JSON_VALUE(n.NoiDung, '$.Nd'), JSON_VALUE(n.NoiDung, '$.NoiDung'), JSON_VALUE(n.NoiDung, '$.MoTa'))
                     ELSE n.NoiDung END, 300),
           n.Url, n.NgayNhac, g.Id
    FROM dbo.DUAN_THONGBAO_NHACVIEC n
    JOIN @dsLoai l ON l.Loai = n.LoaiNhac AND l.Loai <> N'CHAT'
    LEFT JOIN dbo.HT_TBNHANH h ON n.LoaiNhac = N'TBNHANH' AND h.Id = TRY_CAST(CASE WHEN ISJSON(n.NoiDung) = 1 THEN JSON_VALUE(n.NoiDung, '$.TbId') END AS uniqueidentifier)
    OUTER APPLY (SELECT TOP 1 x.Id FROM dbo.TAIKHOAN x WHERE x.UserName = n.NguoiTao AND ISNULL(x.IsDeleted, 0) = 0) g
    WHERE ISNULL(n.DaDoc, 0) = 0 AND ISNULL(n.DaAn, 0) = 0 AND n.NgayNhac <= @now AND n.NgayNhac >= @tu
      AND (n.LoaiNhac <> N'TBNHANH' OR ISNULL(h.IsDeleted, 1) = 0)
      AND NOT EXISTS (SELECT 1 FROM dbo.HT_TELEGRAM_HANGDOI q WHERE q.Nguon = 'NHAC' AND q.NguonId = n.Id AND q.RecipientUserId = n.UserId);

    -- 2. thông báo hệ cũ chưa đọc
    IF EXISTS (SELECT 1 FROM @dsLoai WHERE Loai = N'HETHONG')
        INSERT #m (Nguon, NguonId, LoaiNhac, UserId, Title, Body, Url, Luc, NguoiGuiId)
        SELECT 'HETHONG', u.Id, N'HETHONG', u.TaiKhoanId, LEFT(b.TieuDe, 1000), LEFT(b.NoiDung, 300),
               CASE WHEN b.Type IN (1, 3) THEN N'/XuLyCongViec/Index' ELSE N'/Home/Index' END, b.NgayTao, g.Id
        FROM dbo.THONGBAO_NGUOIDUNG u
        JOIN dbo.HETHONG_THONGBAO b ON b.Id = u.ThongBaoId AND ISNULL(b.IsDeleted, 0) = 0
        OUTER APPLY (SELECT TOP 1 x.Id FROM dbo.TAIKHOAN x WHERE x.UserName = b.NguoiTao AND ISNULL(x.IsDeleted, 0) = 0) g
        WHERE ISNULL(u.Is_Read, 0) = 0 AND b.NgayTao >= @tu AND b.NgayTao <= @now
          AND NOT EXISTS (SELECT 1 FROM dbo.HT_TELEGRAM_HANGDOI q WHERE q.Nguon = 'HETHONG' AND q.NguonId = u.Id AND q.RecipientUserId = u.TaiKhoanId);

    -- 3. tin nhắn nội bộ thành viên phòng chưa đọc (đọc phòng sau thời điểm tin → đã đọc)
    IF EXISTS (SELECT 1 FROM @dsLoai WHERE Loai = N'CHAT')
        INSERT #m (Nguon, NguonId, LoaiNhac, UserId, Title, Body, Url, Luc, NguoiGuiId)
        SELECT 'CHAT', m.Id, N'CHAT', tv.UserId, N'💬 ' + CASE WHEN ISJSON(tv.NoiDung) = 1 AND JSON_VALUE(tv.NoiDung, '$.Nhom') = 'true' THEN LEFT(N'Nhóm ' + ISNULL(tv.TieuDe, N''), 900) ELSE N'Tin nhắn riêng' END,
               LEFT(COALESCE(CASE WHEN ISJSON(m.NoiDung) = 1 THEN JSON_VALUE(m.NoiDung, '$.Chu') END, m.TieuDe), 300),
               N'/Home/Index?sbchat=' + CONVERT(nvarchar(36), m.CongViecId), m.NgayTao, m.UserId
        FROM dbo.DUAN_THONGBAO_NHACVIEC m
        JOIN dbo.DUAN_THONGBAO_NHACVIEC tv ON tv.LoaiNhac = N'PHONGCHAT' AND tv.CongViecId = m.CongViecId AND tv.UserId <> m.UserId
        WHERE m.LoaiNhac = N'CHAT' AND m.NgayTao >= @tu AND m.NgayTao <= @now AND m.NgayTao > ISNULL(tv.NgayDoc, tv.NgayTao)
          AND (ISJSON(m.NoiDung) = 0 OR (ISNULL(JSON_VALUE(m.NoiDung, '$.HeThong'), 'false') = 'false' AND ISNULL(JSON_VALUE(m.NoiDung, '$.ThuHoi'), 'false') = 'false'))
          AND NOT EXISTS (SELECT 1 FROM dbo.HT_TELEGRAM_HANGDOI q WHERE q.Nguon = 'CHAT' AND q.NguonId = m.Id AND q.RecipientUserId = tv.UserId);

    -- người nhận: tài khoản đang hoạt động, đang đi làm, không khoá, không ngoại lệ
    DELETE m FROM #m m
    LEFT JOIN dbo.TAIKHOAN t ON t.Id = m.UserId
    LEFT JOIN dbo.HT_TAIKHOAN_TELEGRAM lk ON lk.TaiKhoanId = m.UserId
    WHERE t.Id IS NULL OR ISNULL(t.IsDeleted, 0) = 1 OR ISNULL(t.IsActived, 1) = 0 OR ISNULL(lk.DaKhoa, 0) = 1 OR ISNULL(lk.NhanThongBao, 1) = 0
       OR (t.NhanSuId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.fn_HR_NhanSu_LamTrongKy(t.NhanSuId, CAST(@now AS date), CAST(@now AS date)) f WHERE f.CoLam = 0));
    DELETE #m WHERE UserId NOT IN (SELECT TaiKhoanId FROM dbo.fn_HT_Telegram_DuocGui());   -- bản 11: chỉ người được chọn gửi
    -- trùng nguồn (cùng tin → cùng người) chỉ giữ một
    ;WITH d AS (SELECT ROW_NUMBER() OVER (PARTITION BY Nguon, NguonId, UserId ORDER BY Luc) r FROM #m) DELETE d WHERE r > 1;

    DECLARE @muc int = ISNULL((SELECT CASE WHEN SoMucMoiTin BETWEEN 1 AND 20 THEN SoMucMoiTin END FROM dbo.SYS_TELEGRAM_CONFIG WHERE Id = 1), 5);   -- bản 10: 5 mục / tin
    ;WITH x AS (SELECT Stt, Phan, Tong, ROW_NUMBER() OVER (PARTITION BY UserId ORDER BY Luc DESC) r, COUNT(*) OVER (PARTITION BY UserId) c FROM #m)
    UPDATE x SET Stt = r, Phan = (r - 1) / @muc + 1, Tong = (c - 1) / @muc + 1;

    DECLARE @gop TABLE (Id bigint, UserId uniqueidentifier, Khoa nvarchar(400));
    INSERT dbo.HT_TELEGRAM_HANGDOI (Nguon, NguonId, LoaiNhac, RecipientUserId, Title, Body, ActionUrl, Khoa, TrangThai)
    OUTPUT inserted.Id, inserted.RecipientUserId, inserted.Khoa INTO @gop
    SELECT 'GUIBU', NULL, N'GUIBU', p.UserId,
           N'Thông báo đang chờ bạn trên SmartBee' + CASE WHEN p.Tong > 1 THEN N' (' + CAST(p.Phan AS nvarchar(5)) + N'/' + CAST(p.Tong AS nvarchar(5)) + N')' ELSE N'' END,
           (SELECT m.Title T, m.Body N, m.Url U, CONVERT(varchar(16), m.Luc, 120) L,
                   COALESCE(N'@' + NULLIF(gl.TelegramTen, N''), N'@' + NULLIF(gl.TelegramUsername, N''), g.UserName) G
            FROM #m m LEFT JOIN dbo.TAIKHOAN g ON g.Id = m.NguoiGuiId LEFT JOIN dbo.HT_TAIKHOAN_TELEGRAM gl ON gl.TaiKhoanId = m.NguoiGuiId
            WHERE m.UserId = p.UserId AND m.Phan = p.Phan ORDER BY m.Stt FOR JSON PATH, INCLUDE_NULL_VALUES),
           N'/Home/Index', N'guibu:' + CONVERT(varchar(16), @now, 120) + N':' + CAST(p.Phan AS nvarchar(5)), 'CHO'
    FROM (SELECT DISTINCT UserId, Phan, Tong FROM #m) p;

    INSERT dbo.HT_TELEGRAM_HANGDOI (Nguon, NguonId, LoaiNhac, RecipientUserId, Title, Body, ActionUrl, NguoiGuiId, TrangThai, Loi, GopVaoId, GuiLuc)
    SELECT m.Nguon, m.NguonId, m.LoaiNhac, m.UserId, ISNULL(NULLIF(m.Title, N''), N'Thông báo SmartBee'), m.Body, m.Url, m.NguoiGuiId, 'GOP', N'Gộp vào tin gửi bù', g.Id, @now
    FROM #m m JOIN @gop g ON g.UserId = m.UserId AND g.Khoa = N'guibu:' + CONVERT(varchar(16), @now, 120) + N':' + CAST(m.Phan AS nvarchar(5));

    DECLARE @kq nvarchar(300) = CAST((SELECT COUNT(*) FROM #m) AS nvarchar(10)) + N' thông báo / tin nhắn của ' + CAST((SELECT COUNT(DISTINCT UserId) FROM #m) AS nvarchar(10))
        + N' người → ' + CAST((SELECT COUNT(*) FROM @gop) AS nvarchar(10)) + N' tin gộp (trong ' + CAST(@n AS nvarchar(5)) + N' ngày)';
    UPDATE dbo.SYS_TELEGRAM_CONFIG SET GuiBuYeuCau = NULL, GuiBuLuc = @now, GuiBuKetQua = @kq WHERE Id = 1;
    SELECT (SELECT COUNT(*) FROM #m) SoMuc, (SELECT COUNT(*) FROM @gop) SoTin, @kq KetQua;
END
GO

/* Bản 9 (13/12 khuya, chủ dự án «đồng bộ tự động danh bạ từ tài khoản Telegram công ty về hệ thống, admin gắn vào nhân sự,
   nhắn thẳng tài khoản Telegram không cần qua số điện thoại»): dịch vụ BE đọc danh bạ (Contacts_GetContacts) mỗi 30 phút / khi bấm,
   ghi HT_TELEGRAM_DANHBA; quản trị gắn một liên hệ với tài khoản SmartBee → HT_TAIKHOAN_TELEGRAM nhận UserId + AccessHash (nhắn thẳng). */
IF OBJECT_ID('dbo.HT_TELEGRAM_DANHBA') IS NULL
CREATE TABLE dbo.HT_TELEGRAM_DANHBA (
    TelegramUserId bigint NOT NULL CONSTRAINT PK_HT_TELEGRAM_DANHBA PRIMARY KEY,
    TelegramAccessHash bigint NULL,
    TelegramTen nvarchar(100) NULL,                 -- @username (không kèm @)
    TenDanhBa nvarchar(200) NULL,                   -- tên lưu trong danh bạ tài khoản công ty
    SoDienThoai nvarchar(30) NULL,
    ConTrongDanhBa bit NOT NULL CONSTRAINT DF_HT_TELEGRAM_DANHBA_Con DEFAULT 1,
    TaiKhoanId uniqueidentifier NULL,               -- quản trị gắn (TAIKHOAN.Id)
    GanNguoi varchar(256) NULL,
    GanLuc datetime NULL,
    NgayTao datetime NOT NULL CONSTRAINT DF_HT_TELEGRAM_DANHBA_NgayTao DEFAULT GETDATE(),
    CapNhatLuc datetime NULL
);
GO
IF COL_LENGTH('dbo.SYS_TELEGRAM_CONFIG', 'DanhBaLuc') IS NULL ALTER TABLE dbo.SYS_TELEGRAM_CONFIG ADD DanhBaLuc datetime NULL;          -- lần đọc danh bạ gần nhất
IF COL_LENGTH('dbo.SYS_TELEGRAM_CONFIG', 'DanhBaYeuCau') IS NULL ALTER TABLE dbo.SYS_TELEGRAM_CONFIG ADD DanhBaYeuCau datetime NULL;    -- quản trị bấm «Đồng bộ danh bạ»
IF COL_LENGTH('dbo.SYS_TELEGRAM_CONFIG', 'DanhBaKetQua') IS NULL ALTER TABLE dbo.SYS_TELEGRAM_CONFIG ADD DanhBaKetQua nvarchar(300) NULL;
IF COL_LENGTH('dbo.HT_TAIKHOAN_TELEGRAM', 'NguonLienKet') IS NULL ALTER TABLE dbo.HT_TAIKHOAN_TELEGRAM ADD NguonLienKet nvarchar(20) NULL;   -- DANHBA = quản trị gắn từ danh bạ
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HT_TELEGRAM_DANHBA_TaiKhoan' AND object_id = OBJECT_ID('dbo.HT_TELEGRAM_DANHBA'))
    CREATE INDEX IX_HT_TELEGRAM_DANHBA_TaiKhoan ON dbo.HT_TELEGRAM_DANHBA (TaiKhoanId) WHERE TaiKhoanId IS NOT NULL;
GO

/* Quyền màn cấu hình Telegram = chức năng SYS_MENU (admin bật / tắt). Cấp sẵn vai trò «Điều hành (CEO)» lần đầu tạo dòng. */
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'cauhinhhethong_telegramcontroller')
BEGIN
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    SELECT 'cauhinhhethong_telegramcontroller', 'chucnang', 'cauhinhhethong_telegram', N'Cấu hình hệ thống · Telegram (thông báo 1-1)',
           (SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'cauhinhhethongcontroller'), 1000, 1, 0, 0, 0, 0, 0, 1, 0;
    DECLARE @Ceo uniqueidentifier = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = N'Điều hành (CEO)' AND ISNULL(IsDeleted, 0) = 0);
    IF @Ceo IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN WHERE VaiTroId = @Ceo AND ControllerName = 'cauhinhhethong_telegramcontroller')
        INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
        VALUES (NEWID(), @Ceo, 'cauhinhhethong_telegramcontroller', 1, 0, 0, 0, 0, 0);
END
GO

/* ===== PHỤC HỒI (gỡ hẳn — chỉ khi chủ dự án yêu cầu) =====
Bản 11 về «mọi người đang đi làm đều nhận»: chạy lại SP bản 10 (bỏ 3 dòng «bản 11»); hoặc cấp Xem «thongbao_telegramnhancontroller» cho vai trò nền. DELETE dbo.SYS_MENU WHERE ControllerName = 'thongbao_telegramnhancontroller'; DROP PROCEDURE dbo.sp_HT_Telegram_ChonGui; DROP FUNCTION dbo.fn_HT_Telegram_DuocGui;
DELETE dbo.PHANQUYEN WHERE ControllerName = 'cauhinhhethong_telegramcontroller';
DELETE dbo.SYS_MENU WHERE ControllerName = 'cauhinhhethong_telegramcontroller';
DROP PROCEDURE IF EXISTS dbo.sp_HT_Telegram_GuiBu, dbo.sp_HT_Telegram_NhanViec, dbo.sp_HT_Telegram_LayViec, dbo.sp_HT_Telegram_KhoaNghiViec;
DROP TABLE IF EXISTS dbo.HT_TELEGRAM_DANHBA, dbo.HT_TELEGRAM_HANGDOI, dbo.HT_TAIKHOAN_TELEGRAM, dbo.SYS_TELEGRAM_CONFIG;
*/
