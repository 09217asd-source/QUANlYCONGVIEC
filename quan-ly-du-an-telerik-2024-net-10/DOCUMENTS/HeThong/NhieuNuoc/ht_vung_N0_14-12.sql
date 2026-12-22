/* =====================================================================================================
   Nhiều nước — Đợt N0 (14/12/2026): cài đặt vùng (múi giờ + ngôn ngữ) theo ĐƠN VỊ và TÀI KHOẢN — CHỈ CHUẨN BỊ.
   Thiết kế: DOCUMENTS/CongViec/ThietKe_NhieuNuoc_MuiGio_NgonNgu_14-12.md (chủ dự án 14/12: «Chưa, chỉ chuẩn bị» → N0 + N2).
   - Bảng phụ HT_CAIDAT_VUNG (không ALTER bảng EF TAIKHOAN / DM_DONVI). Chưa có dòng nào → mọi người = giờ Việt Nam, tiếng Việt.
   - dbo.fn_HT_MuiGio(@TaiKhoanId)  : tài khoản → đơn vị đang chọn → 'SE Asia Standard Time'.
   - dbo.fn_HT_BayGio(@TaiKhoanId)  : giờ hiện tại theo múi giờ hiệu lực (DATETIME, cùng kiểu GETDATE()); mặc định = GETDATE() (máy chủ UTC+7).
   - dbo.fn_HT_NgonNgu(@TaiKhoanId) : 'vi' / 'en' (mặc định 'vi').
   - dbo.sp_HT_CaiDatVung @iLenh doc | luu | xoa — luu/xoa đơn vị: chỉ quản trị (dbo.fn_HT_LaQuanTriHeThong) — tài khoản tự đặt cho mình.
   CHƯA có chỗ nào gọi các hàm này → không đổi kết quả nào. Idempotent.
   Đã chạy: DEV 14/12/2026 (md5 fn_HT_MuiGio C5EDE492 · fn_HT_BayGio ED7216A4 · fn_HT_NgonNgu 012398A3 · sp_HT_CaiDatVung B8CE3A51; thử: mặc định = GETDATE() lệch 6 ms, TK Tokyo +120 phút / en, DV UTC −420 phút, múi giờ sai / nhân viên đặt đơn vị bị chặn, dọn 0 dòng) · PROD 14/12/2026 («Chạy PROD + làm N2»): md5 khớp 4/4, bảng rỗng, fn_HT_BayGio = GETDATE()
   PHỤC HỒI: DROP PROCEDURE dbo.sp_HT_CaiDatVung; DROP FUNCTION dbo.fn_HT_BayGio, dbo.fn_HT_MuiGio, dbo.fn_HT_NgonNgu; DROP TABLE dbo.HT_CAIDAT_VUNG;
   ===================================================================================================== */
IF OBJECT_ID('dbo.HT_CAIDAT_VUNG') IS NULL
BEGIN
    CREATE TABLE dbo.HT_CAIDAT_VUNG (
        Loai      CHAR(2)          NOT NULL,          -- 'DV' đơn vị · 'TK' tài khoản
        DoiTuongId UNIQUEIDENTIFIER NOT NULL,
        MuiGio    NVARCHAR(64)     NULL,              -- tên trong sys.time_zone_info, NULL = theo cấp trên
        NgonNgu   VARCHAR(10)      NULL,              -- 'vi' | 'en', NULL = theo cấp trên
        NguoiSua  VARCHAR(256)     NULL,
        NgaySua   DATETIME         NOT NULL CONSTRAINT DF_HT_CAIDAT_VUNG_NgaySua DEFAULT (GETDATE()),
        CONSTRAINT PK_HT_CAIDAT_VUNG PRIMARY KEY (Loai, DoiTuongId),
        CONSTRAINT CK_HT_CAIDAT_VUNG_Loai CHECK (Loai IN ('DV', 'TK')),
        CONSTRAINT CK_HT_CAIDAT_VUNG_NgonNgu CHECK (NgonNgu IS NULL OR NgonNgu IN ('vi', 'en'))
    );
END
GO
CREATE OR ALTER FUNCTION dbo.fn_HT_MuiGio(@TaiKhoanId UNIQUEIDENTIFIER)
RETURNS NVARCHAR(64)
AS
BEGIN
    DECLARE @mg NVARCHAR(64) = (SELECT MuiGio FROM dbo.HT_CAIDAT_VUNG WHERE Loai = 'TK' AND DoiTuongId = @TaiKhoanId);
    IF @mg IS NULL
        SELECT TOP (1) @mg = V.MuiGio
        FROM dbo.TAIKHOAN_DONVI M JOIN dbo.HT_CAIDAT_VUNG V ON V.Loai = 'DV' AND V.DoiTuongId = M.DonViId
        WHERE M.TaiKhoanId = @TaiKhoanId AND M.IsActived = 1 AND V.MuiGio IS NOT NULL
        ORDER BY M.IsDangChon DESC;
    RETURN ISNULL(@mg, N'SE Asia Standard Time');
END
GO
CREATE OR ALTER FUNCTION dbo.fn_HT_BayGio(@TaiKhoanId UNIQUEIDENTIFIER)
RETURNS DATETIME
AS
BEGIN
    DECLARE @mg NVARCHAR(64) = dbo.fn_HT_MuiGio(@TaiKhoanId);
    IF @mg = N'SE Asia Standard Time' RETURN GETDATE();   -- máy chủ UTC+7: giữ y hệt GETDATE()
    RETURN CAST(SYSDATETIMEOFFSET() AT TIME ZONE @mg AS DATETIME);
END
GO
CREATE OR ALTER FUNCTION dbo.fn_HT_NgonNgu(@TaiKhoanId UNIQUEIDENTIFIER)
RETURNS VARCHAR(10)
AS
BEGIN
    DECLARE @nn VARCHAR(10) = (SELECT NgonNgu FROM dbo.HT_CAIDAT_VUNG WHERE Loai = 'TK' AND DoiTuongId = @TaiKhoanId);
    IF @nn IS NULL
        SELECT TOP (1) @nn = V.NgonNgu
        FROM dbo.TAIKHOAN_DONVI M JOIN dbo.HT_CAIDAT_VUNG V ON V.Loai = 'DV' AND V.DoiTuongId = M.DonViId
        WHERE M.TaiKhoanId = @TaiKhoanId AND M.IsActived = 1 AND V.NgonNgu IS NOT NULL
        ORDER BY M.IsDangChon DESC;
    RETURN ISNULL(@nn, 'vi');
END
GO
/* @iLenh: 'doc' (của tôi + đơn vị đang chọn + danh sách múi giờ) · 'luu' {Loai, DoiTuongId?, MuiGio, NgonNgu} · 'xoa' {Loai, DoiTuongId?}
   TK: chỉ chính mình (DoiTuongId bỏ qua). DV: chỉ quản trị (fn_HT_LaQuanTriHeThong). */
CREATE OR ALTER PROCEDURE dbo.sp_HT_CaiDatVung
    @iUserName VARCHAR(256), @iLenh VARCHAR(10), @iDuLieu NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @uid UNIQUEIDENTIFIER = (SELECT TOP (1) Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    IF @uid IS NULL THROW 51801, N'Không tìm thấy tài khoản.', 1;
    IF @iLenh = 'doc'
    BEGIN
        SELECT dbo.fn_HT_MuiGio(@uid) AS MuiGio, dbo.fn_HT_NgonNgu(@uid) AS NgonNgu, dbo.fn_HT_BayGio(@uid) AS BayGio,
               (SELECT MuiGio FROM dbo.HT_CAIDAT_VUNG WHERE Loai = 'TK' AND DoiTuongId = @uid) AS MuiGioRieng,
               (SELECT NgonNgu FROM dbo.HT_CAIDAT_VUNG WHERE Loai = 'TK' AND DoiTuongId = @uid) AS NgonNguRieng;
        SELECT name AS MuiGio, current_utc_offset AS Lech FROM sys.time_zone_info ORDER BY current_utc_offset, name;
        RETURN;
    END
    DECLARE @Loai CHAR(2) = JSON_VALUE(@iDuLieu, '$.Loai'), @dt UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@iDuLieu, '$.DoiTuongId')),
            @mg NVARCHAR(64) = NULLIF(JSON_VALUE(@iDuLieu, '$.MuiGio'), N''), @nn VARCHAR(10) = NULLIF(JSON_VALUE(@iDuLieu, '$.NgonNgu'), '');
    IF @Loai = 'TK' SET @dt = @uid;
    ELSE IF @Loai = 'DV'
    BEGIN
        IF @dt IS NULL THROW 51802, N'Thiếu đơn vị.', 1;
        IF ISNULL(dbo.fn_HT_LaQuanTriHeThong(@iUserName), 0) = 0
            THROW 51803, N'Chỉ quản trị được đặt múi giờ / ngôn ngữ cho đơn vị.', 1;
    END
    ELSE THROW 51804, N'Loại không hợp lệ.', 1;
    IF @mg IS NOT NULL AND NOT EXISTS (SELECT 1 FROM sys.time_zone_info WHERE name = @mg) THROW 51805, N'Múi giờ không hợp lệ.', 1;
    IF @nn IS NOT NULL AND @nn NOT IN ('vi', 'en') THROW 51806, N'Ngôn ngữ không hợp lệ.', 1;
    IF @iLenh = 'xoa' OR (@iLenh = 'luu' AND @mg IS NULL AND @nn IS NULL)
        DELETE dbo.HT_CAIDAT_VUNG WHERE Loai = @Loai AND DoiTuongId = @dt;
    ELSE IF @iLenh = 'luu'
        MERGE dbo.HT_CAIDAT_VUNG AS T USING (SELECT @Loai Loai, @dt DoiTuongId) S ON T.Loai = S.Loai AND T.DoiTuongId = S.DoiTuongId
        WHEN MATCHED THEN UPDATE SET MuiGio = @mg, NgonNgu = @nn, NguoiSua = @iUserName, NgaySua = GETDATE()
        WHEN NOT MATCHED THEN INSERT (Loai, DoiTuongId, MuiGio, NgonNgu, NguoiSua) VALUES (@Loai, @dt, @mg, @nn, @iUserName);
    ELSE THROW 51807, N'Lệnh không hợp lệ.', 1;
    EXEC dbo.sp_HT_CaiDatVung @iUserName = @iUserName, @iLenh = 'doc';
END
GO
