/* =====================================================================================================
   SAO CHÉP QUYỀN NGƯỜI NÀY SANG NGƯỜI KHÁC (06/12/2026) — Vai trò và phân quyền › Theo đơn vị · phòng · cá nhân
   Quyền SmartBee gắn theo VAI TRÒ (TAIKHOAN.VaiTroId → PHANQUYEN). «Chép quyền A → B, C…» = gán cho B, C… đúng vai trò của A
   (cùng quyền xem / thêm / sửa / xoá / duyệt / thống kê + cùng menu). Uỷ quyền cá nhân (HT_UYQUYEN) của A KHÔNG chép.
   Kiểm soát: mỗi lần chép là một «lô» trong HT_CHEPQUYEN_LS (vai trò cũ → mới, ai, khi nào) + PHỤC HỒI theo lô
   (chỉ trả lại người mà vai trò hiện vẫn là vai trò đã chép — đã bị đổi tiếp thì bỏ qua, báo lại).
   Chặn: không chép sang tài khoản ceo; tài khoản admin và chính mình chỉ ceo / admin được chép; nguồn phải đang hoạt động, có vai trò đang dùng.
   Quyền gọi: BE api/vaitro/tracuu-chepquyen* — Cập nhật trang Vai trò (lịch sử: Xem).
   Idempotent. Chạy DEV trước → kiểm → PROD (chỉ khi chủ dự án nói rõ).
   Đã chạy: DEV 06/12/2026 (thử chép + phục hồi 2 tài khoản, đã trả về như cũ)  ·  PROD 06/12/2026 (chủ dự án duyệt «Chạy lên PROD»; md5 3/3 SP khớp DEV; bảng LS 0 dòng, không ghi thử)
   ===================================================================================================== */
IF OBJECT_ID('dbo.HT_CHEPQUYEN_LS', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_CHEPQUYEN_LS (
        Id            UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HT_CHEPQUYEN_LS PRIMARY KEY DEFAULT NEWID(),
        Lo            UNIQUEIDENTIFIER NOT NULL,
        TuTaiKhoanId  UNIQUEIDENTIFIER NOT NULL,
        TaiKhoanId    UNIQUEIDENTIFIER NOT NULL,
        VaiTroCu      UNIQUEIDENTIFIER NULL,
        VaiTroMoi     UNIQUEIDENTIFIER NOT NULL,
        GhiChu        NVARCHAR(500) NULL,
        Nguoi         VARCHAR(256) NOT NULL,
        Luc           DATETIME NOT NULL CONSTRAINT DF_HT_CHEPQUYEN_LS_Luc DEFAULT GETDATE(),
        DaPhucHoi     BIT NOT NULL CONSTRAINT DF_HT_CHEPQUYEN_LS_PH DEFAULT 0,
        NguoiPhucHoi  VARCHAR(256) NULL,
        LucPhucHoi    DATETIME NULL
    );
    CREATE INDEX IX_HT_CHEPQUYEN_LS_Lo ON dbo.HT_CHEPQUYEN_LS (Lo);
    CREATE INDEX IX_HT_CHEPQUYEN_LS_TK ON dbo.HT_CHEPQUYEN_LS (TaiKhoanId, Luc DESC);
END
GO

/* Chép: @iDenJson = mảng JSON các TAIKHOAN.Id nhận quyền. Trả 1) kết quả từng người (KetQua: DA_CHEP / BO_QUA + LyDo), 2) Lo */
CREATE OR ALTER PROCEDURE dbo.sp_HT_ChepQuyen
    @iNguoi VARCHAR(256), @iTuTaiKhoanId UNIQUEIDENTIFIER, @iDenJson NVARCHAR(MAX), @iGhiChu NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @nguoi VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, '')))), @vt UNIQUEIDENTIFIER, @lo UNIQUEIDENTIFIER = NEWID();
    IF ISJSON(@iDenJson) = 0 THROW 52101, N'Danh sách người nhận không hợp lệ.', 1;
    SELECT @vt = TK.VaiTroId FROM dbo.TAIKHOAN TK JOIN dbo.VAITRO VT ON VT.Id = TK.VaiTroId AND VT.IsDeleted = 0 AND VT.IsActived = 1
    WHERE TK.Id = @iTuTaiKhoanId AND TK.IsDeleted = 0 AND TK.IsActived = 1;
    IF @vt IS NULL THROW 52102, N'Người được chép quyền phải đang hoạt động và có vai trò đang dùng.', 1;
    DECLARE @laQt BIT = CASE WHEN @nguoi IN ('ceo', 'admin') THEN 1 ELSE 0 END;

    DECLARE @den TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @den (Id) SELECT DISTINCT TRY_CAST([value] AS UNIQUEIDENTIFIER) FROM OPENJSON(@iDenJson) WHERE TRY_CAST([value] AS UNIQUEIDENTIFIER) IS NOT NULL;
    IF NOT EXISTS (SELECT 1 FROM @den) THROW 52103, N'Chưa chọn người nhận quyền.', 1;

    DECLARE @kq TABLE (TaiKhoanId UNIQUEIDENTIFIER, UserName VARCHAR(256), HoTen NVARCHAR(300), VaiTroCu UNIQUEIDENTIFIER, KetQua VARCHAR(20), LyDo NVARCHAR(200));
    INSERT @kq
    SELECT D.Id, TK.UserName, LTRIM(CONCAT(TK.HoLot, N' ', TK.Ten)), TK.VaiTroId,
           CASE WHEN TK.Id IS NULL OR TK.IsDeleted = 1 THEN 'BO_QUA'
                WHEN D.Id = @iTuTaiKhoanId THEN 'BO_QUA'
                WHEN LOWER(TK.UserName) = 'ceo' THEN 'BO_QUA'
                WHEN (LOWER(TK.UserName) = 'admin' OR LOWER(TK.UserName) = @nguoi) AND @laQt = 0 THEN 'BO_QUA'
                WHEN TK.VaiTroId = @vt THEN 'BO_QUA'
                ELSE 'DA_CHEP' END,
           CASE WHEN TK.Id IS NULL OR TK.IsDeleted = 1 THEN N'Không tìm thấy tài khoản'
                WHEN D.Id = @iTuTaiKhoanId THEN N'Là người nguồn'
                WHEN LOWER(TK.UserName) = 'ceo' THEN N'Không đổi quyền tài khoản ceo'
                WHEN LOWER(TK.UserName) = 'admin' AND @laQt = 0 THEN N'Chỉ ceo / admin được đổi quyền admin'
                WHEN LOWER(TK.UserName) = @nguoi AND @laQt = 0 THEN N'Không tự chép quyền cho chính mình'
                WHEN TK.VaiTroId = @vt THEN N'Đã cùng vai trò'
                ELSE NULL END
    FROM @den D LEFT JOIN dbo.TAIKHOAN TK ON TK.Id = D.Id;

    BEGIN TRAN;
        INSERT dbo.HT_CHEPQUYEN_LS (Lo, TuTaiKhoanId, TaiKhoanId, VaiTroCu, VaiTroMoi, GhiChu, Nguoi)
        SELECT @lo, @iTuTaiKhoanId, K.TaiKhoanId, K.VaiTroCu, @vt, LEFT(@iGhiChu, 500), @nguoi FROM @kq K WHERE K.KetQua = 'DA_CHEP';
        UPDATE TK SET VaiTroId = @vt, NgaySua = GETDATE(), NguoiSua = @nguoi
        FROM dbo.TAIKHOAN TK JOIN @kq K ON K.TaiKhoanId = TK.Id AND K.KetQua = 'DA_CHEP';
    COMMIT;

    SELECT CAST(K.TaiKhoanId AS VARCHAR(36)) TaiKhoanId, K.UserName, K.HoTen, VC.TenGoi VaiTroCu, VM.TenGoi VaiTroMoi, K.KetQua, K.LyDo
    FROM @kq K LEFT JOIN dbo.VAITRO VC ON VC.Id = K.VaiTroCu LEFT JOIN dbo.VAITRO VM ON VM.Id = @vt
    ORDER BY CASE K.KetQua WHEN 'DA_CHEP' THEN 0 ELSE 1 END, K.HoTen;
    SELECT CASE WHEN EXISTS (SELECT 1 FROM @kq WHERE KetQua = 'DA_CHEP') THEN CAST(@lo AS VARCHAR(36)) END Lo;
END
GO

/* Phục hồi một lô: chỉ người có vai trò hiện = vai trò đã chép */
CREATE OR ALTER PROCEDURE dbo.sp_HT_ChepQuyen_PhucHoi
    @iNguoi VARCHAR(256), @iLo UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @nguoi VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, ''))));
    IF NOT EXISTS (SELECT 1 FROM dbo.HT_CHEPQUYEN_LS WHERE Lo = @iLo AND DaPhucHoi = 0) THROW 52111, N'Lần chép này không còn gì để phục hồi.', 1;
    DECLARE @tra TABLE (LsId UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, VaiTroCu UNIQUEIDENTIFIER, Duoc BIT);
    INSERT @tra SELECT L.Id, L.TaiKhoanId, L.VaiTroCu, CASE WHEN TK.VaiTroId = L.VaiTroMoi THEN 1 ELSE 0 END
    FROM dbo.HT_CHEPQUYEN_LS L JOIN dbo.TAIKHOAN TK ON TK.Id = L.TaiKhoanId WHERE L.Lo = @iLo AND L.DaPhucHoi = 0;
    BEGIN TRAN;
        UPDATE TK SET VaiTroId = T.VaiTroCu, NgaySua = GETDATE(), NguoiSua = @nguoi FROM dbo.TAIKHOAN TK JOIN @tra T ON T.TaiKhoanId = TK.Id AND T.Duoc = 1;
        UPDATE L SET DaPhucHoi = 1, NguoiPhucHoi = @nguoi, LucPhucHoi = GETDATE() FROM dbo.HT_CHEPQUYEN_LS L JOIN @tra T ON T.LsId = L.Id AND T.Duoc = 1;
    COMMIT;
    SELECT SUM(CASE WHEN Duoc = 1 THEN 1 ELSE 0 END) DaPhucHoi, SUM(CASE WHEN Duoc = 0 THEN 1 ELSE 0 END) BoQua FROM @tra;
END
GO

/* Lịch sử: 30 lô gần nhất (lọc theo người nhận / người nguồn nếu có) */
CREATE OR ALTER PROCEDURE dbo.sp_HT_ChepQuyen_LichSu
    @iTaiKhoanId UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON;
    ;WITH L AS (
        SELECT Lo, MIN(Luc) Luc, MIN(Nguoi) Nguoi, MIN(CAST(TuTaiKhoanId AS VARCHAR(36))) TuTaiKhoanId, MIN(CAST(VaiTroMoi AS VARCHAR(36))) VaiTroMoi,
               COUNT(*) SoNguoi, SUM(CASE WHEN DaPhucHoi = 1 THEN 1 ELSE 0 END) SoPhucHoi, MAX(GhiChu) GhiChu
        FROM dbo.HT_CHEPQUYEN_LS
        WHERE @iTaiKhoanId IS NULL OR TaiKhoanId = @iTaiKhoanId OR TuTaiKhoanId = @iTaiKhoanId
        GROUP BY Lo)
    SELECT TOP 30 CAST(L.Lo AS VARCHAR(36)) Lo, L.Luc, L.Nguoi, L.SoNguoi, L.SoPhucHoi, L.GhiChu,
           LTRIM(CONCAT(T.HoLot, N' ', T.Ten)) TuHoTen, T.UserName TuUserName, V.TenGoi VaiTro,
           STUFF((SELECT N', ' + LTRIM(CONCAT(K.HoLot, N' ', K.Ten)) FROM dbo.HT_CHEPQUYEN_LS X JOIN dbo.TAIKHOAN K ON K.Id = X.TaiKhoanId WHERE X.Lo = L.Lo FOR XML PATH(''), TYPE).value('.', 'nvarchar(max)'), 1, 2, N'') DenHoTen
    FROM L LEFT JOIN dbo.TAIKHOAN T ON T.Id = L.TuTaiKhoanId LEFT JOIN dbo.VAITRO V ON V.Id = L.VaiTroMoi
    ORDER BY L.Luc DESC;
END
GO
