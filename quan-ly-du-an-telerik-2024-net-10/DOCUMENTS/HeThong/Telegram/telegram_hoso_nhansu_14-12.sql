/* 14/12/2026 — Tài khoản Telegram trong hồ sơ nhân sự (ThongTinNhanSu › popup Thêm / Sửa)
   Chủ dự án: «trong ThongTinNhanSu thêm thông tin tài khoản telegram. Có tài khoản telegram thì nhắn qua tài khoản này,
   không có thì nhắn qua tài khoản có sđt được lưu.»
   - Bảng phụ HR_NHANSU_TELEGRAM (theo hồ sơ, KHÔNG thêm cột vào THONGTINNHANSU — bảng EF) + nhật ký _LS (phục hồi theo dòng).
   - sp_HR_NhanSu_Telegram: DOC / LUU. LUU ghi hồ sơ + đồng bộ sang HT_TAIKHOAN_TELEGRAM của mọi tài khoản gắn hồ sơ
     (TAIKHOAN.NhanSuId, thiếu thì MaNV / UserName = MaNhanSu — cùng cách bộ gửi tìm SĐT hồ sơ); đổi tên thì xoá liên kết
     Telegram cũ (UserId / AccessHash / lỗi tra) để bộ gửi tra lại theo tên mới; liên kết gắn từ danh bạ (NguonLienKet DANHBA) giữ nguyên.
   - sp_HT_Telegram_NhanViec: tên Telegram = cấu hình tài khoản, thiếu thì lấy hồ sơ (tài khoản tạo sau khi đã nhập hồ sơ).
     Thứ tự gửi giữ như cũ: liên kết đã tra → tên Telegram → SĐT (cấu hình riêng, thiếu thì SĐT hồ sơ).
   14/12 bản 11 (phiên Telegram, chủ dự án «admin chọn gửi những ai trong phân quyền và trong thông tin nhân sự, mặc định không gửi»): DOC thêm DuocGui / CoTheChon,
   LUU thêm @iGui → sp_HT_Telegram_ChonGui (cần telegram_thongbao_13-12.sql bản 11 chạy trước). DEV + PROD ✓ 14/12 (md5 7E98F1CF).
   Idempotent. DEV ✓ 14/12 (md5 sp_HR_NhanSu_Telegram 617CCB1D · sp_HT_Telegram_NhanViec DE29EA3B; thử DOC/LUU trong giao dịch rồi hoàn tác) · PROD ✓ 14/12 (chủ dự án «Chạy PROD»; NhanViec trước = 4F30A5FA = bản 9 DEV; sau chạy md5 2/2 = DEV, bảng 4/7 cột khớp).
*/
IF OBJECT_ID('dbo.HR_NHANSU_TELEGRAM') IS NULL
CREATE TABLE dbo.HR_NHANSU_TELEGRAM (
    NhanSuId uniqueidentifier NOT NULL CONSTRAINT PK_HR_NHANSU_TELEGRAM PRIMARY KEY,
    TelegramUsername nvarchar(64) NULL,
    NgaySua datetime NOT NULL CONSTRAINT DF_HR_NHANSU_TELEGRAM_NgaySua DEFAULT GETDATE(),
    NguoiSua varchar(100) NULL
);
GO
IF OBJECT_ID('dbo.HR_NHANSU_TELEGRAM_LS') IS NULL
CREATE TABLE dbo.HR_NHANSU_TELEGRAM_LS (
    Id bigint IDENTITY(1,1) NOT NULL CONSTRAINT PK_HR_NHANSU_TELEGRAM_LS PRIMARY KEY,
    NhanSuId uniqueidentifier NOT NULL,
    GiaTriCu nvarchar(64) NULL,
    GiaTriMoi nvarchar(64) NULL,
    SoTaiKhoan int NOT NULL CONSTRAINT DF_HR_NHANSU_TELEGRAM_LS_So DEFAULT 0,
    NguoiSua varchar(100) NULL,
    NgaySua datetime NOT NULL CONSTRAINT DF_HR_NHANSU_TELEGRAM_LS_Ngay DEFAULT GETDATE()
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_NHANSU_TELEGRAM_LS_NS' AND object_id = OBJECT_ID('dbo.HR_NHANSU_TELEGRAM_LS'))
    CREATE INDEX IX_HR_NHANSU_TELEGRAM_LS_NS ON dbo.HR_NHANSU_TELEGRAM_LS (NhanSuId, Id DESC);
GO

/* @iLenh: DOC | LUU. @iTen đã chuẩn hoá ở C# (chữ, số, gạch dưới 5–32 ký tự, không @); rỗng = bỏ tên Telegram (nhắn theo SĐT).
   Hồ sơ mới chưa có Id ở trình duyệt → truyền @iMaNhanSu. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NhanSu_Telegram
    @iLenh varchar(10), @iNhanSuId uniqueidentifier = NULL, @iMaNhanSu nvarchar(100) = NULL,
    @iTen nvarchar(64) = NULL, @iUserName varchar(100) = NULL,
    @iGui bit = NULL   -- 14/12 bản 11 Telegram: 1 chọn gửi / 0 bỏ gửi Telegram cho mọi tài khoản của hồ sơ (chỉ admin; NULL = không đổi)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF @iNhanSuId IS NULL AND NULLIF(LTRIM(RTRIM(@iMaNhanSu)), N'') IS NOT NULL
        SELECT TOP 1 @iNhanSuId = n.Id FROM dbo.THONGTINNHANSU n WHERE ISNULL(n.IsDeleted, 0) = 0 AND n.MaNhanSu = LTRIM(RTRIM(@iMaNhanSu)) ORDER BY n.NgayTao DESC;
    IF @iNhanSuId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @iNhanSuId)
    BEGIN
        IF @iLenh = 'DOC' BEGIN SELECT CAST(NULL AS nvarchar(64)) TelegramUsername, CAST(NULL AS nvarchar(50)) SoDienThoai, 0 SoTaiKhoan, CAST(NULL AS nvarchar(64)) TenTaiKhoan, CAST(NULL AS nvarchar(20)) TrangThai, CAST(0 AS bit) DuocGui, CAST(dbo.fn_HT_LaQuanTriHeThong(@iUserName) AS bit) CoTheChon; RETURN; END;
        THROW 51460, N'Không tìm thấy hồ sơ nhân sự.', 1;
    END;

    DECLARE @tk TABLE (Id uniqueidentifier PRIMARY KEY);
    INSERT @tk SELECT t.Id FROM dbo.TAIKHOAN t JOIN dbo.THONGTINNHANSU n ON n.Id = @iNhanSuId
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND (t.NhanSuId = n.Id OR (t.NhanSuId IS NULL AND n.MaNhanSu IN (t.MaNV, t.UserName)));

    IF @iLenh = 'DOC'
    BEGIN
        SELECT COALESCE(NULLIF(h.TelegramUsername, N''), x.TelegramUsername) TelegramUsername, n.SoDienThoai,
               (SELECT COUNT(*) FROM @tk) SoTaiKhoan, x.TelegramUsername TenTaiKhoan,
               CASE WHEN x.DaKhoa = 1 THEN N'KHOA' WHEN x.NhanThongBao = 0 THEN N'NGOAILE' WHEN x.TelegramUserId IS NOT NULL THEN N'DALIENKET'
                    WHEN x.LoiDongBo IS NOT NULL THEN N'KHONGTIMTHAY' ELSE NULL END TrangThai,
               CAST(CASE WHEN EXISTS (SELECT 1 FROM @tk k JOIN dbo.fn_HT_Telegram_DuocGui() g ON g.TaiKhoanId = k.Id) THEN 1 ELSE 0 END AS bit) DuocGui,   -- bản 11: admin đã chọn gửi
               CAST(dbo.fn_HT_LaQuanTriHeThong(@iUserName) AS bit) CoTheChon
        FROM dbo.THONGTINNHANSU n
        LEFT JOIN dbo.HR_NHANSU_TELEGRAM h ON h.NhanSuId = n.Id
        OUTER APPLY (SELECT TOP 1 l.TelegramUsername, l.DaKhoa, l.NhanThongBao, l.TelegramUserId, l.LoiDongBo
                     FROM @tk k JOIN dbo.HT_TAIKHOAN_TELEGRAM l ON l.TaiKhoanId = k.Id
                     ORDER BY CASE WHEN NULLIF(l.TelegramUsername, N'') IS NOT NULL THEN 0 ELSE 1 END) x
        WHERE n.Id = @iNhanSuId;
        RETURN;
    END;

    IF @iLenh <> 'LUU' THROW 51461, N'Lệnh không hợp lệ.', 1;
    -- bản 11 Telegram: chọn / bỏ gửi (quyền riêng qua sp_HT_Telegram_ChonGui — chỉ admin, sp_HT_QuyenRieng_Luu tự chặn người khác)
    IF @iGui IS NOT NULL AND EXISTS (SELECT 1 FROM @tk)
       AND @iGui <> CASE WHEN EXISTS (SELECT 1 FROM @tk k JOIN dbo.fn_HT_Telegram_DuocGui() g ON g.TaiKhoanId = k.Id) THEN 1 ELSE 0 END
    BEGIN
        DECLARE @ds nvarchar(max) = (SELECT STRING_AGG(CONVERT(nvarchar(36), Id), N',') FROM @tk);
        EXEC dbo.sp_HT_Telegram_ChonGui @iNguoi = @iUserName, @iDs = @ds, @iGui = @iGui, @iIm = 1;
    END;
    SET @iTen = NULLIF(LTRIM(RTRIM(@iTen)), N'');
    DECLARE @cu nvarchar(64) = (SELECT TelegramUsername FROM dbo.HR_NHANSU_TELEGRAM WHERE NhanSuId = @iNhanSuId);
    DECLARE @tkCu nvarchar(64) = (SELECT TOP 1 l.TelegramUsername FROM @tk k JOIN dbo.HT_TAIKHOAN_TELEGRAM l ON l.TaiKhoanId = k.Id WHERE NULLIF(l.TelegramUsername, N'') IS NOT NULL);
    -- không đổi gì (cả hồ sơ lẫn tài khoản) → không ghi
    IF ISNULL(@cu, N'') = ISNULL(@iTen, N'') AND NOT EXISTS (SELECT 1 FROM @tk k LEFT JOIN dbo.HT_TAIKHOAN_TELEGRAM l ON l.TaiKhoanId = k.Id WHERE ISNULL(l.TelegramUsername, N'') <> ISNULL(@iTen, N''))
    BEGIN SELECT CAST(0 AS bit) DaDoi, (SELECT COUNT(*) FROM @tk) SoTaiKhoan; RETURN; END;

    BEGIN TRAN;
    IF EXISTS (SELECT 1 FROM dbo.HR_NHANSU_TELEGRAM WHERE NhanSuId = @iNhanSuId)
        UPDATE dbo.HR_NHANSU_TELEGRAM SET TelegramUsername = @iTen, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE NhanSuId = @iNhanSuId;
    ELSE
        INSERT dbo.HR_NHANSU_TELEGRAM (NhanSuId, TelegramUsername, NguoiSua) VALUES (@iNhanSuId, @iTen, @iUserName);

    INSERT dbo.HT_TAIKHOAN_TELEGRAM (TaiKhoanId) SELECT k.Id FROM @tk k WHERE @iTen IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_TELEGRAM l WHERE l.TaiKhoanId = k.Id);
    UPDATE l SET
        TelegramUserId     = CASE WHEN ISNULL(l.NguonLienKet, N'') = N'DANHBA' THEN l.TelegramUserId ELSE NULL END,
        TelegramAccessHash = CASE WHEN ISNULL(l.NguonLienKet, N'') = N'DANHBA' THEN l.TelegramAccessHash ELSE NULL END,
        IsTelegramContactSynced = CASE WHEN ISNULL(l.NguonLienKet, N'') = N'DANHBA' THEN l.IsTelegramContactSynced ELSE 0 END,
        LoiDongBo = NULL, DongBoLuc = NULL,
        TelegramUsername = @iTen, NgaySua = GETDATE(), NguoiSua = @iUserName
    FROM dbo.HT_TAIKHOAN_TELEGRAM l JOIN @tk k ON k.Id = l.TaiKhoanId
    WHERE ISNULL(l.TelegramUsername, N'') <> ISNULL(@iTen, N'');

    INSERT dbo.HR_NHANSU_TELEGRAM_LS (NhanSuId, GiaTriCu, GiaTriMoi, SoTaiKhoan, NguoiSua)
    VALUES (@iNhanSuId, COALESCE(@cu, @tkCu), @iTen, (SELECT COUNT(*) FROM @tk), @iUserName);
    COMMIT;
    SELECT CAST(1 AS bit) DaDoi, (SELECT COUNT(*) FROM @tk) SoTaiKhoan;
END
GO

/* Bộ gửi: tên Telegram = cấu hình tài khoản, thiếu thì hồ sơ nhân sự (bản 14/12; còn lại giữ nguyên bản 8).
   14/12 (phiên Telegram bản 10): phần lấy tên hồ sơ ĐÃ GỘP vào sp_HT_Telegram_NhanViec bản 10+ trong telegram_thongbao_13-12.sql (nguồn chính).
   Chỉ tạo khi thủ tục CHƯA có — chạy lại tệp này không đè bản mới hơn. */
IF OBJECT_ID('dbo.sp_HT_Telegram_NhanViec') IS NULL EXEC('CREATE PROCEDURE dbo.sp_HT_Telegram_NhanViec AS RETURN;');
GO
/* bản cũ 14/12 giữ để tham khảo (không chạy):
CREATE OR ALTER PROCEDURE dbo.sp_HT_Telegram_NhanViec
    @May nvarchar(100), @SoLuong int = 10
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @now datetime = GETDATE(), @dung datetime = (SELECT TamDungDen FROM dbo.SYS_TELEGRAM_CONFIG WHERE Id = 1);
    IF @dung IS NOT NULL AND @dung > @now RETURN;
    DECLARE @ids TABLE (Id bigint PRIMARY KEY);
    UPDATE TOP (@SoLuong) q SET TrangThai = 'DANGGUI', KhoaMay = @May, NhanLuc = @now, SoLanThu = q.SoLanThu + 1
    OUTPUT inserted.Id INTO @ids
    FROM dbo.HT_TELEGRAM_HANGDOI q WITH (UPDLOCK, READPAST, ROWLOCK)
    WHERE (q.TrangThai = 'CHO' AND (q.ThuLaiLuc IS NULL OR q.ThuLaiLuc <= @now))
       OR (q.TrangThai = 'DANGGUI' AND q.NhanLuc < DATEADD(MINUTE, -10, @now));
    SELECT q.Id, q.Nguon, q.RecipientUserId, q.Title, q.Body, q.ActionUrl, q.SoLanThu,
           t.UserName, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen,
           COALESCE(NULLIF(lk.TelegramUsername, N''), NULLIF(ht.TelegramUsername, N'')) TelegramUsername,   -- 14/12: thiếu thì tên Telegram ở hồ sơ nhân sự
           lk.TelegramUserId, lk.TelegramAccessHash, ISNULL(lk.NhanThongBao, 1) NhanThongBao, ISNULL(lk.DaKhoa, 0) DaKhoa, lk.TaiKhoanId LienKetId,
           lk.LoiDongBo, lk.DongBoLuc,
           COALESCE(NULLIF(lk.TelegramPhone, N''), NULLIF(ns.SoDienThoai, N'')) Phone,
           q.LoaiNhac, q.NgayTao, COALESCE(N'@' + NULLIF(gl.TelegramTen, N''), N'@' + NULLIF(gl.TelegramUsername, N''), g.UserName) NguoiGui   -- bản 8: chỉ tên Telegram / tên đăng nhập, không họ tên / biệt danh
    FROM @ids i JOIN dbo.HT_TELEGRAM_HANGDOI q ON q.Id = i.Id
    LEFT JOIN dbo.TAIKHOAN t ON t.Id = q.RecipientUserId
    LEFT JOIN dbo.HT_TAIKHOAN_TELEGRAM lk ON lk.TaiKhoanId = q.RecipientUserId
    LEFT JOIN dbo.TAIKHOAN g ON g.Id = q.NguoiGuiId
    LEFT JOIN dbo.HT_TAIKHOAN_TELEGRAM gl ON gl.TaiKhoanId = q.NguoiGuiId
    OUTER APPLY (SELECT TOP 1 n.Id, n.SoDienThoai FROM dbo.THONGTINNHANSU n WHERE ISNULL(n.IsDeleted, 0) = 0 AND (n.Id = t.NhanSuId OR (t.NhanSuId IS NULL AND n.MaNhanSu IN (t.MaNV, t.UserName))) ORDER BY CASE WHEN n.Id = t.NhanSuId THEN 0 ELSE 1 END) ns   -- số mặc định = SĐT hồ sơ ThongTinNhanSu (NhanSuId, thiếu thì mã NV), KHÔNG lấy TAIKHOAN.SoDienThoai
    LEFT JOIN dbo.HR_NHANSU_TELEGRAM ht ON ht.NhanSuId = ns.Id
    ORDER BY q.Id;
END
*/
GO

/* PHỤC HỒI: tên Telegram hồ sơ của một người về giá trị trước một lần sửa
   EXEC dbo.sp_HR_NhanSu_Telegram 'LUU', @iNhanSuId = '<NhanSuId>', @iTen = (SELECT GiaTriCu FROM dbo.HR_NHANSU_TELEGRAM_LS WHERE Id = <Id>), @iUserName = 'phuchoi';
   Gỡ hẳn: chạy lại sp_HT_Telegram_NhanViec bản 13/12 (DOCUMENTS/HeThong/Telegram/telegram_thongbao_13-12.sql), DROP PROCEDURE dbo.sp_HR_NhanSu_Telegram,
   DROP TABLE dbo.HR_NHANSU_TELEGRAM_LS, dbo.HR_NHANSU_TELEGRAM. */
