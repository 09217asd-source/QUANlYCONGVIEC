/* =====================================================================================================================
   BỘ QUYỀN MẶC ĐỊNH CỦA VAI TRÒ / NHÓM QUYỀN + «Về mặc định» — 11/12/2026 khuya (phiên Mô tả smartbee)
   Chủ dự án: «Hãy tạo bộ quyền Ban Giám đốc thấy các chức năng mặc định, có thể cập nhật lại (nhưng cho reset lại mặc định)».
   · HT_VAITRO_MACDINH: ảnh chụp bộ quyền mặc định theo vai trò (mỗi dòng = một chức năng + 6 thao tác). Vai trò có dòng ở đây thì
     màn /VaiTro hiện nút «Về mặc định». Bộ quyền đang dùng vẫn sửa bình thường ở /VaiTro (PHANQUYEN) — mặc định không đổi theo.
   · Hạt giống: «Nhóm · Ban Giám đốc» = đúng bộ quyền nhóm đang có (171 chức năng, cùng danh sách tệp nhom_bangiamdoc_11-12.sql → DEV = PROD).
     Chỉ chụp khi vai trò CHƯA có mặc định (chạy lại không đè mặc định đã có).
   · sp_HT_VaiTro_MacDinh @iNguoi, @iLenh, @iVaiTroId, @iLo:
       DOC     : 0) tóm tắt (CoMacDinh, SoMacDinh, SoHienTai, SoKhac) · 1) các lần đặt lại gần nhất (phục hồi được) · 2) danh sách khác biệt (tối đa 300)
       DATLAI  : CHỈ admin — lưu bộ quyền hiện tại vào HT_VAITRO_MACDINH_LS (một lô) rồi ghi PHANQUYEN = mặc định. Trả 0) SoKhac/Lo · 1) tài khoản bị ảnh hưởng
       PHUCHOI : CHỈ admin — trả lại bộ quyền trước lần đặt lại @iLo (một lần). Trả 0) DaPhucHoi · 1) tài khoản bị ảnh hưởng
       LUUMACDINH : CHỈ admin — lấy bộ quyền ĐANG DÙNG làm mặc định mới (bản mặc định cũ lưu vào _LS loại MACDINH, phục hồi được)
   Tài khoản bị ảnh hưởng = có vai trò chính này hoặc được gán nhóm này (HT_TAIKHOAN_NHOMQUYEN) → BE/FE xoá bộ nhớ quyền.
   Idempotent (CREATE IF NOT EXISTS / CREATE OR ALTER). Chỉ CỘNG bảng mới, không sửa PHANQUYEN khi chạy tệp.
   Đã chạy: DEV ✓ 11/12 · PROD ✓ 11/12 (chủ dự án «chạy PROD»; md5 SP 787AFCE9 khớp; mặc định BGĐ 171 = hiện tại, khác 0)
   Phục hồi (gỡ hẳn):
     DROP PROCEDURE IF EXISTS dbo.sp_HT_VaiTro_MacDinh; DROP TABLE IF EXISTS dbo.HT_VAITRO_MACDINH_LS; DROP TABLE IF EXISTS dbo.HT_VAITRO_MACDINH;
   ===================================================================================================================== */
SET NOCOUNT ON;
IF OBJECT_ID('dbo.HT_VAITRO_MACDINH') IS NULL
CREATE TABLE dbo.HT_VAITRO_MACDINH (
    VaiTroId UNIQUEIDENTIFIER NOT NULL, ControllerName VARCHAR(256) NOT NULL,
    IsXem BIT NOT NULL DEFAULT 0, IsThem BIT NOT NULL DEFAULT 0, IsCapNhat BIT NOT NULL DEFAULT 0, IsXoa BIT NOT NULL DEFAULT 0, IsDuyet BIT NOT NULL DEFAULT 0, IsThongKe BIT NOT NULL DEFAULT 0,
    NguoiLuu VARCHAR(256) NULL, NgayLuu DATETIME NOT NULL DEFAULT GETDATE(),
    CONSTRAINT PK_HT_VAITRO_MACDINH PRIMARY KEY (VaiTroId, ControllerName));
GO
IF OBJECT_ID('dbo.HT_VAITRO_MACDINH_LS') IS NULL
CREATE TABLE dbo.HT_VAITRO_MACDINH_LS (
    Id UNIQUEIDENTIFIER NOT NULL DEFAULT NEWID() PRIMARY KEY, Lo UNIQUEIDENTIFIER NOT NULL, Loai VARCHAR(20) NOT NULL,   -- DATLAI (bộ quyền trước khi đặt lại) | MACDINH (mặc định cũ trước khi lưu mới)
    VaiTroId UNIQUEIDENTIFIER NOT NULL, ControllerName VARCHAR(256) NOT NULL,
    IsXem BIT, IsThem BIT, IsCapNhat BIT, IsXoa BIT, IsDuyet BIT, IsThongKe BIT,
    Nguoi VARCHAR(256) NULL, Ngay DATETIME NOT NULL DEFAULT GETDATE(), DaPhucHoi BIT NOT NULL DEFAULT 0);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HT_VAITRO_MACDINH_LS_VaiTro')
    CREATE INDEX IX_HT_VAITRO_MACDINH_LS_VaiTro ON dbo.HT_VAITRO_MACDINH_LS (VaiTroId, Ngay DESC) INCLUDE (Lo, Loai, DaPhucHoi);
GO
CREATE OR ALTER PROCEDURE dbo.sp_HT_VaiTro_MacDinh
    @iNguoi VARCHAR(256), @iLenh VARCHAR(20), @iVaiTroId UNIQUEIDENTIFIER = NULL, @iLo UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @nguoi VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, '')))), @lenh VARCHAR(20) = UPPER(ISNULL(@iLenh, 'DOC'));
    IF @lenh = 'PHUCHOI' AND @iVaiTroId IS NULL SELECT TOP 1 @iVaiTroId = VaiTroId FROM dbo.HT_VAITRO_MACDINH_LS WHERE Lo = @iLo;
    IF @iVaiTroId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.VAITRO WHERE Id = @iVaiTroId AND ISNULL(IsDeleted, 0) = 0) THROW 52401, N'Không tìm thấy vai trò.', 1;
    IF @lenh <> 'DOC' AND @nguoi <> 'admin' THROW 52402, N'Chỉ tài khoản admin được đặt lại / lưu bộ quyền mặc định.', 1;

    -- bộ quyền hiện tại (PHANQUYEN có thể có dòng trùng chức năng → gộp OR)
    SELECT ControllerName = LOWER(p.ControllerName), IsXem = CAST(MAX(CAST(ISNULL(p.IsXem, 0) AS INT)) AS BIT), IsThem = CAST(MAX(CAST(ISNULL(p.IsThem, 0) AS INT)) AS BIT),
           IsCapNhat = CAST(MAX(CAST(ISNULL(p.IsCapNhat, 0) AS INT)) AS BIT), IsXoa = CAST(MAX(CAST(ISNULL(p.IsXoa, 0) AS INT)) AS BIT),
           IsDuyet = CAST(MAX(CAST(ISNULL(p.IsDuyet, 0) AS INT)) AS BIT), IsThongKe = CAST(MAX(CAST(ISNULL(p.IsThongKe, 0) AS INT)) AS BIT)
    INTO #ht FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @iVaiTroId AND p.ControllerName IS NOT NULL GROUP BY LOWER(p.ControllerName);
    -- dòng toàn 0 coi như không có quyền
    DELETE #ht WHERE IsXem = 0 AND IsThem = 0 AND IsCapNhat = 0 AND IsXoa = 0 AND IsDuyet = 0 AND IsThongKe = 0;
    SELECT ControllerName = LOWER(ControllerName), IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe INTO #md FROM dbo.HT_VAITRO_MACDINH WHERE VaiTroId = @iVaiTroId
      AND (IsXem = 1 OR IsThem = 1 OR IsCapNhat = 1 OR IsXoa = 1 OR IsDuyet = 1 OR IsThongKe = 1);
    DECLARE @coMd BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.HT_VAITRO_MACDINH WHERE VaiTroId = @iVaiTroId) THEN 1 ELSE 0 END;

    SELECT ControllerName = ISNULL(m.ControllerName, h.ControllerName),
           Loai = CASE WHEN h.ControllerName IS NULL THEN 'THIEU' WHEN m.ControllerName IS NULL THEN 'THUA' ELSE 'KHAC' END,
           MdXem = m.IsXem, MdThem = m.IsThem, MdSua = m.IsCapNhat, MdXoa = m.IsXoa, MdDuyet = m.IsDuyet, MdTk = m.IsThongKe,
           HtXem = h.IsXem, HtThem = h.IsThem, HtSua = h.IsCapNhat, HtXoa = h.IsXoa, HtDuyet = h.IsDuyet, HtTk = h.IsThongKe
    INTO #khac
    FROM #md m FULL JOIN #ht h ON h.ControllerName = m.ControllerName
    WHERE @coMd = 1 AND (m.ControllerName IS NULL OR h.ControllerName IS NULL OR m.IsXem <> h.IsXem OR m.IsThem <> h.IsThem OR m.IsCapNhat <> h.IsCapNhat
                         OR m.IsXoa <> h.IsXoa OR m.IsDuyet <> h.IsDuyet OR m.IsThongKe <> h.IsThongKe);

    -- tài khoản bị ảnh hưởng (vai trò chính hoặc nhóm cộng dồn)
    SELECT Id = CAST(a.Id AS VARCHAR(36)), a.UserName INTO #tk FROM dbo.TAIKHOAN a
    WHERE ISNULL(a.IsDeleted, 0) = 0 AND (a.VaiTroId = @iVaiTroId OR EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_NHOMQUYEN n WHERE n.TaiKhoanId = a.Id AND n.VaiTroId = @iVaiTroId));

    IF @lenh = 'DOC'
    BEGIN
        SELECT CoMacDinh = @coMd, SoMacDinh = (SELECT COUNT(*) FROM #md), SoHienTai = (SELECT COUNT(*) FROM #ht), SoKhac = (SELECT COUNT(*) FROM #khac),
               SoNguoi = (SELECT COUNT(*) FROM #tk),
               NgayMacDinh = (SELECT MAX(NgayLuu) FROM dbo.HT_VAITRO_MACDINH WHERE VaiTroId = @iVaiTroId),
               NguoiMacDinh = (SELECT TOP 1 NguoiLuu FROM dbo.HT_VAITRO_MACDINH WHERE VaiTroId = @iVaiTroId ORDER BY NgayLuu DESC);
        SELECT TOP 10 Lo = CAST(Lo AS VARCHAR(36)), Loai, Nguoi = MAX(Nguoi), Ngay = MAX(Ngay), SoDong = COUNT(*), DaPhucHoi = CAST(MAX(CAST(DaPhucHoi AS INT)) AS BIT)
        FROM dbo.HT_VAITRO_MACDINH_LS WHERE VaiTroId = @iVaiTroId GROUP BY Lo, Loai ORDER BY MAX(Ngay) DESC;
        SELECT TOP 300 k.*, TenChucNang = (SELECT TOP 1 m.TenGoi FROM dbo.SYS_MENU m WHERE LOWER(m.ControllerName) = k.ControllerName)
        FROM #khac k ORDER BY k.Loai, k.ControllerName;
        RETURN;
    END

    DECLARE @lo UNIQUEIDENTIFIER = NEWID();
    IF @lenh = 'DATLAI'
    BEGIN
        IF @coMd = 0 THROW 52403, N'Vai trò này chưa có bộ quyền mặc định.', 1;
        DECLARE @soKhac INT = (SELECT COUNT(*) FROM #khac);
        IF @soKhac > 0
        BEGIN
            BEGIN TRAN;
                INSERT dbo.HT_VAITRO_MACDINH_LS (Lo, Loai, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe, Nguoi)
                SELECT @lo, 'DATLAI', @iVaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe, @nguoi FROM #ht;
                IF NOT EXISTS (SELECT 1 FROM #ht)   -- bộ quyền trống: vẫn ghi một dòng đánh dấu để phục hồi được
                    INSERT dbo.HT_VAITRO_MACDINH_LS (Lo, Loai, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe, Nguoi) VALUES (@lo, 'DATLAI', @iVaiTroId, '', 0, 0, 0, 0, 0, 0, @nguoi);
                DELETE dbo.PHANQUYEN WHERE VaiTroId = @iVaiTroId;
                INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
                SELECT NEWID(), @iVaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe FROM #md;
            COMMIT;
        END
        SELECT SoKhac = @soKhac, Lo = CASE WHEN @soKhac > 0 THEN CAST(@lo AS VARCHAR(36)) END;
        SELECT * FROM #tk;
        RETURN;
    END
    IF @lenh = 'PHUCHOI'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.HT_VAITRO_MACDINH_LS WHERE Lo = @iLo AND VaiTroId = @iVaiTroId AND DaPhucHoi = 0) THROW 52404, N'Lần này không tồn tại hoặc đã phục hồi.', 1;
        DECLARE @loai VARCHAR(20) = (SELECT TOP 1 Loai FROM dbo.HT_VAITRO_MACDINH_LS WHERE Lo = @iLo);
        BEGIN TRAN;
            IF @loai = 'DATLAI'
            BEGIN
                DELETE dbo.PHANQUYEN WHERE VaiTroId = @iVaiTroId;
                INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
                SELECT NEWID(), @iVaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe FROM dbo.HT_VAITRO_MACDINH_LS WHERE Lo = @iLo AND ControllerName <> '';
            END
            ELSE
            BEGIN
                DELETE dbo.HT_VAITRO_MACDINH WHERE VaiTroId = @iVaiTroId;
                INSERT dbo.HT_VAITRO_MACDINH (VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe, NguoiLuu)
                SELECT @iVaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe, @nguoi FROM dbo.HT_VAITRO_MACDINH_LS WHERE Lo = @iLo AND ControllerName <> '';
            END
            UPDATE dbo.HT_VAITRO_MACDINH_LS SET DaPhucHoi = 1 WHERE Lo = @iLo;
        COMMIT;
        SELECT DaPhucHoi = 1, Loai = @loai;
        SELECT * FROM #tk;
        RETURN;
    END
    IF @lenh = 'LUUMACDINH'
    BEGIN
        BEGIN TRAN;
            IF @coMd = 1
                INSERT dbo.HT_VAITRO_MACDINH_LS (Lo, Loai, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe, Nguoi)
                SELECT @lo, 'MACDINH', @iVaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe, @nguoi FROM dbo.HT_VAITRO_MACDINH WHERE VaiTroId = @iVaiTroId;
            DELETE dbo.HT_VAITRO_MACDINH WHERE VaiTroId = @iVaiTroId;
            INSERT dbo.HT_VAITRO_MACDINH (VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe, NguoiLuu)
            SELECT @iVaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe, @nguoi FROM #ht;
        COMMIT;
        SELECT SoMacDinh = (SELECT COUNT(*) FROM #ht), Lo = CASE WHEN @coMd = 1 THEN CAST(@lo AS VARCHAR(36)) END;
        SELECT * FROM #tk WHERE 1 = 0;   -- lưu mặc định không đổi quyền ai
        RETURN;
    END;
    THROW 52405, N'Lệnh không hợp lệ.', 1;
END
GO
-- Hạt giống: «Nhóm · Ban Giám đốc» = bộ quyền nhóm hiện có (chỉ khi chưa có mặc định)
DECLARE @bgd UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = N'Nhóm · Ban Giám đốc' AND ISNULL(IsDeleted, 0) = 0);
IF @bgd IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.HT_VAITRO_MACDINH WHERE VaiTroId = @bgd)
    INSERT dbo.HT_VAITRO_MACDINH (VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe, NguoiLuu)
    SELECT @bgd, LOWER(p.ControllerName), MAX(CAST(ISNULL(p.IsXem, 0) AS INT)), MAX(CAST(ISNULL(p.IsThem, 0) AS INT)), MAX(CAST(ISNULL(p.IsCapNhat, 0) AS INT)),
           MAX(CAST(ISNULL(p.IsXoa, 0) AS INT)), MAX(CAST(ISNULL(p.IsDuyet, 0) AS INT)), MAX(CAST(ISNULL(p.IsThongKe, 0) AS INT)), 'claude:macdinh-bgd-1112'
    FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @bgd AND p.ControllerName IS NOT NULL GROUP BY LOWER(p.ControllerName);
SELECT VaiTro = N'Nhóm · Ban Giám đốc', SoMacDinh = (SELECT COUNT(*) FROM dbo.HT_VAITRO_MACDINH WHERE VaiTroId = @bgd);
GO
