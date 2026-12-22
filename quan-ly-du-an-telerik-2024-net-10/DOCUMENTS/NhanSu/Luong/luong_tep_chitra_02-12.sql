/* 02/12/2026 — TỆP CHỨNG TỪ LƯƠNG ĐÃ CHI TRẢ (đối chứng): bảng lương, danh sách chuyển khoản, chi CTV / thời vụ theo dự án, BHXH, sao kê, chi phí…
   • HR_LUONG_TEPCHITRA: mỗi dòng = 1 tệp, gắn Nam/Thang (kỳ lương), Loai (LUONG_NV · CK_CTV · THOIVU · BHXH · SAOKE · CHIPHI · CHAMCONG · THANGLUONG · KHAC),
     DuAnId (dự án nếu là chứng từ dự án). Nguồn: DriveId (liên kết Google Drive — tải bản gốc) hoặc NoiDung (tệp tải lên, ≤ 10 MB).
   • Danh mục ban đầu: kiểm kê thư mục Drive «3. Chi lương - CTV - năm 2026» (02/12, bỏ thư mục CCCD / thông tin cá nhân, tệp khoá ~$) — NAP theo DriveId (không trùng).
   • LUU (thêm liên kết / tải lên / sửa phân loại) · XOA (mềm) · PHUCHOI theo lần · TAI (trả nội dung tệp tải lên, base64) · DS / LS.
   Cầu nối: tep-ds (đọc: DS · LS · TAI) · tep (ghi). PROD + DEV. Chạy lại được. */
IF OBJECT_ID('dbo.HR_LUONG_TEPCHITRA') IS NULL
CREATE TABLE dbo.HR_LUONG_TEPCHITRA (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_LUONG_TEPCHITRA PRIMARY KEY DEFAULT NEWID(),
    Nam INT NULL, Thang INT NULL, Loai VARCHAR(20) NOT NULL DEFAULT 'KHAC', DuAnId UNIQUEIDENTIFIER NULL,
    TenFile NVARCHAR(400) NOT NULL, KieuTep VARCHAR(20) NULL, DriveId NVARCHAR(100) NULL, ThuMuc NVARCHAR(600) NULL, ThuMucId NVARCHAR(100) NULL,
    NoiDung VARBINARY(MAX) NULL, KichThuoc BIGINT NULL, GhiChu NVARCHAR(1000) NULL, Nguon NVARCHAR(100) NULL,
    IsDeleted BIT NOT NULL DEFAULT 0, NguoiTao NVARCHAR(100) NULL, NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NguoiSua NVARCHAR(100) NULL, NgaySua DATETIME NULL);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_LUONG_TEPCHITRA_Ky') CREATE INDEX IX_HR_LUONG_TEPCHITRA_Ky ON dbo.HR_LUONG_TEPCHITRA (Nam, Thang, Loai);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_HR_LUONG_TEPCHITRA_Drive') CREATE UNIQUE INDEX UX_HR_LUONG_TEPCHITRA_Drive ON dbo.HR_LUONG_TEPCHITRA (DriveId) WHERE DriveId IS NOT NULL AND IsDeleted = 0;
GO
IF OBJECT_ID('dbo.HR_LUONG_TEPCHITRA_LS') IS NULL
CREATE TABLE dbo.HR_LUONG_TEPCHITRA_LS (
    Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HR_LUONG_TEPCHITRA_LS PRIMARY KEY, LanId UNIQUEIDENTIFIER NOT NULL, TepId UNIQUEIDENTIFIER NOT NULL,
    ThaoTac VARCHAR(10) NOT NULL, SnapCu NVARCHAR(MAX) NULL, SnapMoi NVARCHAR(MAX) NULL, LyDo NVARCHAR(500) NULL,
    Nguoi NVARCHAR(100) NULL, Ngay DATETIME NOT NULL DEFAULT GETDATE(), DaPhucHoi BIT NOT NULL DEFAULT 0, NguoiPhucHoi NVARCHAR(100) NULL, NgayPhucHoi DATETIME NULL);
GO
/* [02/12 b] ThangDen: tệp phủ nhiều tháng (sao kê quý, tổng hợp cả năm…) — hiện ở mọi tháng Thang..ThangDen */
IF COL_LENGTH('dbo.HR_LUONG_TEPCHITRA', 'ThangDen') IS NULL ALTER TABLE dbo.HR_LUONG_TEPCHITRA ADD ThangDen INT NULL;
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_LUONG_TepChiTra
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @HD VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')),
            @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT), @ThangDen INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.ThangDen') AS INT),
            @Loai VARCHAR(20) = NULLIF(JSON_VALUE(@ThamSo, '$.Loai'), ''), @DuAn UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.DuAnId') AS UNIQUEIDENTIFIER),
            @Id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.Id') AS UNIQUEIDENTIFIER), @LyDo NVARCHAR(500) = NULLIF(JSON_VALUE(@ThamSo, '$.LyDo'), N''), @Lan UNIQUEIDENTIFIER = NEWID();
    DECLARE @Snap NVARCHAR(MAX);

    IF @HD = 'TAI'
    BEGIN
        SELECT (SELECT t.TenFile, t.KieuTep, t.DriveId, NoiDung = CAST(N'' AS XML).value('xs:base64Binary(sql:column("t.NoiDung"))', 'VARCHAR(MAX)')
                FROM dbo.HR_LUONG_TEPCHITRA t WHERE t.Id = @Id AND t.IsDeleted = 0 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* NAP {Dong:[{DriveId, TenFile, KieuTep, Nam, Thang, Loai, MaDuAn, ThuMuc, ThuMucId}]} — danh mục từ kiểm kê Drive (thêm mới / cập nhật tên-thư mục; giữ phân loại đã sửa tay) */
    IF @HD = 'NAP'
    BEGIN
        DECLARE @N TABLE (DriveId NVARCHAR(100), TenFile NVARCHAR(400), KieuTep VARCHAR(20), Nam INT, Thang INT, Loai VARCHAR(20), MaDuAn NVARCHAR(50), ThuMuc NVARCHAR(600), ThuMucId NVARCHAR(100));
        INSERT @N SELECT DriveId, TenFile, KieuTep, Nam, Thang, Loai, MaDuAn, ThuMuc, ThuMucId
        FROM OPENJSON(@ThamSo, '$.Dong') WITH (DriveId NVARCHAR(100), TenFile NVARCHAR(400), KieuTep VARCHAR(20), Nam INT, Thang INT, Loai VARCHAR(20), MaDuAn NVARCHAR(50), ThuMuc NVARCHAR(600), ThuMucId NVARCHAR(100));
        DECLARE @Moi TABLE (Id UNIQUEIDENTIFIER);
        BEGIN TRAN;
        INSERT dbo.HR_LUONG_TEPCHITRA (Nam, Thang, Loai, DuAnId, TenFile, KieuTep, DriveId, ThuMuc, ThuMucId, Nguon, NguoiTao)
        OUTPUT inserted.Id INTO @Moi
        SELECT n.Nam, n.Thang, ISNULL(n.Loai, 'KHAC'), (SELECT TOP 1 d.Id FROM dbo.DUAN_QUANLYDUAN d WHERE d.MaDuAn = n.MaDuAn AND ISNULL(d.IsDeleted, 0) = 0),
               n.TenFile, n.KieuTep, n.DriveId, n.ThuMuc, n.ThuMucId, N'drive-kiemke', @Nguoi
        FROM @N n WHERE n.DriveId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_TEPCHITRA t WHERE t.DriveId = n.DriveId AND t.IsDeleted = 0);
        UPDATE t SET TenFile = n.TenFile, ThuMuc = n.ThuMuc, ThuMucId = n.ThuMucId, NgaySua = GETDATE(), NguoiSua = @Nguoi
        FROM dbo.HR_LUONG_TEPCHITRA t JOIN @N n ON n.DriveId = t.DriveId WHERE t.IsDeleted = 0 AND (t.TenFile <> n.TenFile OR ISNULL(t.ThuMuc, N'') <> ISNULL(n.ThuMuc, N''));
        INSERT dbo.HR_LUONG_TEPCHITRA_LS (LanId, TepId, ThaoTac, SnapMoi, LyDo, Nguoi)
        SELECT @Lan, m.Id, 'THEM', (SELECT t.Id, t.Nam, t.Thang, t.ThangDen, t.Loai, t.DuAnId, t.TenFile, t.DriveId FROM dbo.HR_LUONG_TEPCHITRA t WHERE t.Id = m.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), ISNULL(@LyDo, N'Nạp danh mục kiểm kê Drive'), @Nguoi FROM @Moi m;
        COMMIT;
        SELECT (SELECT SoMoi = (SELECT COUNT(*) FROM @Moi), SoDong = (SELECT COUNT(*) FROM @N), LanId = @Lan FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* LUU: thêm (liên kết Drive / tải lên) hoặc sửa phân loại */
    IF @HD = 'LUU'
    BEGIN
        DECLARE @Url NVARCHAR(1000) = NULLIF(JSON_VALUE(@ThamSo, '$.Url'), N''), @Drive NVARCHAR(100) = NULLIF(JSON_VALUE(@ThamSo, '$.DriveId'), N''),
                @B64 VARCHAR(MAX) = NULLIF(JSON_VALUE(@ThamSo, '$.NoiDung'), ''), @Ten NVARCHAR(400) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.TenFile'))), N'');
        IF @Drive IS NULL AND @Url IS NOT NULL   -- …/d/<id>/… · ?id=<id> · /folders/<id>
            SET @Drive = CASE WHEN CHARINDEX(N'/d/', @Url) > 0 THEN LEFT(SUBSTRING(@Url, CHARINDEX(N'/d/', @Url) + 3, 200), PATINDEX(N'%[/?#]%', SUBSTRING(@Url, CHARINDEX(N'/d/', @Url) + 3, 200) + N'/') - 1)
                              WHEN CHARINDEX(N'id=', @Url) > 0 THEN LEFT(SUBSTRING(@Url, CHARINDEX(N'id=', @Url) + 3, 200), PATINDEX(N'%[&#]%', SUBSTRING(@Url, CHARINDEX(N'id=', @Url) + 3, 200) + N'&') - 1) END;
        DECLARE @Bin VARBINARY(MAX) = CASE WHEN @B64 IS NOT NULL THEN CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@B64"))', 'VARBINARY(MAX)') END;
        IF DATALENGTH(@Bin) > 10485760 THROW 51501, N'Tệp lớn hơn 10 MB — lưu lên Drive rồi gắn liên kết.', 1;
        IF @Id IS NULL
        BEGIN
            IF @Drive IS NULL AND @Bin IS NULL THROW 51502, N'Dán liên kết Google Drive hoặc chọn tệp để tải lên.', 1;
            IF @Drive IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.HR_LUONG_TEPCHITRA WHERE DriveId = @Drive AND IsDeleted = 0) THROW 51503, N'Tệp Drive này đã có trong danh mục.', 1;
            SET @Id = NEWID();
            BEGIN TRAN;
            INSERT dbo.HR_LUONG_TEPCHITRA (Id, Nam, Thang, ThangDen, Loai, DuAnId, TenFile, KieuTep, DriveId, NoiDung, KichThuoc, GhiChu, Nguon, NguoiTao)
            VALUES (@Id, @Nam, @Thang, CASE WHEN @ThangDen > @Thang THEN @ThangDen END, ISNULL(@Loai, 'KHAC'), @DuAn, ISNULL(@Ten, ISNULL(@Drive, N'tệp')), NULLIF(JSON_VALUE(@ThamSo, '$.KieuTep'), ''), @Drive, @Bin, DATALENGTH(@Bin),
                    NULLIF(JSON_VALUE(@ThamSo, '$.GhiChu'), N''), CASE WHEN @Bin IS NOT NULL THEN N'tai-len' ELSE N'lien-ket' END, @Nguoi);
            INSERT dbo.HR_LUONG_TEPCHITRA_LS (LanId, TepId, ThaoTac, SnapMoi, LyDo, Nguoi)
            SELECT @Lan, @Id, 'THEM', (SELECT t.Id, t.Nam, t.Thang, t.ThangDen, t.Loai, t.DuAnId, t.TenFile, t.DriveId FROM dbo.HR_LUONG_TEPCHITRA t WHERE t.Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @Nguoi;
            COMMIT;
        END
        ELSE
        BEGIN
            SELECT @Snap = (SELECT t.Id, t.Nam, t.Thang, t.ThangDen, t.Loai, t.DuAnId, t.TenFile, t.GhiChu FROM dbo.HR_LUONG_TEPCHITRA t WHERE t.Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            IF @Snap IS NULL THROW 51504, N'Không thấy tệp.', 1;
            BEGIN TRAN;
            UPDATE dbo.HR_LUONG_TEPCHITRA SET Nam = ISNULL(@Nam, Nam), Thang = CASE WHEN JSON_VALUE(@ThamSo, '$.Thang') IS NOT NULL THEN @Thang ELSE Thang END,
                   ThangDen = CASE WHEN JSON_VALUE(@ThamSo, '$.Thang') IS NOT NULL OR JSON_VALUE(@ThamSo, '$.ThangDen') IS NOT NULL THEN CASE WHEN @ThangDen > ISNULL(@Thang, Thang) THEN @ThangDen END ELSE ThangDen END, Loai = ISNULL(@Loai, Loai),
                   DuAnId = CASE WHEN JSON_VALUE(@ThamSo, '$.DuAnId') IS NOT NULL THEN @DuAn ELSE DuAnId END, TenFile = ISNULL(@Ten, TenFile),
                   GhiChu = CASE WHEN JSON_VALUE(@ThamSo, '$.GhiChu') IS NOT NULL THEN NULLIF(JSON_VALUE(@ThamSo, '$.GhiChu'), N'') ELSE GhiChu END, NguoiSua = @Nguoi, NgaySua = GETDATE()
            WHERE Id = @Id;
            INSERT dbo.HR_LUONG_TEPCHITRA_LS (LanId, TepId, ThaoTac, SnapCu, SnapMoi, LyDo, Nguoi)
            SELECT @Lan, @Id, 'SUA', @Snap, (SELECT t.Id, t.Nam, t.Thang, t.ThangDen, t.Loai, t.DuAnId, t.TenFile, t.GhiChu FROM dbo.HR_LUONG_TEPCHITRA t WHERE t.Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @Nguoi;
            COMMIT;
        END
        SET @HD = 'DS';
    END
    IF @HD = 'XOA'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_TEPCHITRA WHERE Id = @Id AND IsDeleted = 0) THROW 51504, N'Không thấy tệp.', 1;
        BEGIN TRAN;
        INSERT dbo.HR_LUONG_TEPCHITRA_LS (LanId, TepId, ThaoTac, SnapCu, LyDo, Nguoi)
        SELECT @Lan, @Id, 'XOA', (SELECT t.Id, t.Nam, t.Thang, t.ThangDen, t.Loai, t.DuAnId, t.TenFile, t.DriveId FROM dbo.HR_LUONG_TEPCHITRA t WHERE t.Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @Nguoi;
        UPDATE dbo.HR_LUONG_TEPCHITRA SET IsDeleted = 1, NguoiSua = @Nguoi, NgaySua = GETDATE() WHERE Id = @Id;
        COMMIT;
        SET @HD = 'DS';
    END
    IF @HD = 'PHUCHOI'
    BEGIN
        DECLARE @PL UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.LanId') AS UNIQUEIDENTIFIER);
        IF NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_TEPCHITRA_LS WHERE LanId = @PL AND DaPhucHoi = 0) THROW 51505, N'Lần thay đổi không có hoặc đã phục hồi.', 1;
        BEGIN TRAN;
        UPDATE t SET IsDeleted = 1, NguoiSua = @Nguoi, NgaySua = GETDATE() FROM dbo.HR_LUONG_TEPCHITRA t JOIN dbo.HR_LUONG_TEPCHITRA_LS l ON l.TepId = t.Id WHERE l.LanId = @PL AND l.ThaoTac = 'THEM';
        UPDATE t SET IsDeleted = 0, NguoiSua = @Nguoi, NgaySua = GETDATE() FROM dbo.HR_LUONG_TEPCHITRA t JOIN dbo.HR_LUONG_TEPCHITRA_LS l ON l.TepId = t.Id WHERE l.LanId = @PL AND l.ThaoTac = 'XOA';
        UPDATE t SET Nam = TRY_CAST(JSON_VALUE(l.SnapCu, '$.Nam') AS INT), Thang = TRY_CAST(JSON_VALUE(l.SnapCu, '$.Thang') AS INT), ThangDen = TRY_CAST(JSON_VALUE(l.SnapCu, '$.ThangDen') AS INT), Loai = JSON_VALUE(l.SnapCu, '$.Loai'),
                     DuAnId = TRY_CAST(JSON_VALUE(l.SnapCu, '$.DuAnId') AS UNIQUEIDENTIFIER), TenFile = JSON_VALUE(l.SnapCu, '$.TenFile'), GhiChu = JSON_VALUE(l.SnapCu, '$.GhiChu'), NguoiSua = @Nguoi, NgaySua = GETDATE()
        FROM dbo.HR_LUONG_TEPCHITRA t JOIN dbo.HR_LUONG_TEPCHITRA_LS l ON l.TepId = t.Id WHERE l.LanId = @PL AND l.ThaoTac = 'SUA';
        UPDATE dbo.HR_LUONG_TEPCHITRA_LS SET DaPhucHoi = 1, NguoiPhucHoi = @Nguoi, NgayPhucHoi = GETDATE() WHERE LanId = @PL;
        COMMIT;
        SET @HD = 'DS';
    END
    IF @HD NOT IN ('DS', 'LS') THROW 51506, N'Thao tác không hợp lệ.', 1;
    /* DS {Nam, Thang?, Loai?, DuAnId?, TatCa}: tệp của kỳ (Thang NULL = cả năm / chưa rõ tháng) */
    DECLARE @TatCa BIT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.TatCa') AS BIT), 0);
    SELECT (SELECT Nam = @Nam, Thang = @Thang,
        Dong = JSON_QUERY(ISNULL((SELECT t.Id, t.Nam, t.Thang, t.ThangDen, t.Loai, t.DuAnId, MaDuAn = d.MaDuAn, TenDuAn = d.TenDuAn, t.TenFile, t.KieuTep, t.DriveId, t.ThuMuc, t.KichThuoc, t.GhiChu, t.Nguon,
                                         CoNoiDung = CAST(CASE WHEN t.NoiDung IS NULL THEN 0 ELSE 1 END AS BIT), NgayTao = CONVERT(VARCHAR(16), t.NgayTao, 120), t.NguoiTao
                                  FROM dbo.HR_LUONG_TEPCHITRA t LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = t.DuAnId
                                  WHERE t.IsDeleted = 0 AND (@TatCa = 1 OR ((t.Nam = @Nam OR t.Nam IS NULL) AND (@Thang IS NULL OR t.Thang = @Thang OR @Thang BETWEEN t.Thang AND t.ThangDen OR t.Thang IS NULL)))
                                    AND (@Loai IS NULL OR t.Loai = @Loai) AND (@DuAn IS NULL OR t.DuAnId = @DuAn)
                                  ORDER BY CASE WHEN t.Thang = @Thang THEN 0 WHEN @Thang BETWEEN t.Thang AND t.ThangDen THEN 1 ELSE 2 END, t.Loai, d.MaDuAn, t.TenFile FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')),
        DemThang = JSON_QUERY(ISNULL((SELECT Thang = m.v, SoTep = COUNT(t.Id)
                                       FROM (VALUES (1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12)) m(v)
                                       LEFT JOIN dbo.HR_LUONG_TEPCHITRA t ON t.IsDeleted = 0 AND t.Nam = @Nam AND (t.Thang = m.v OR m.v BETWEEN t.Thang AND t.ThangDen)
                                       GROUP BY m.v ORDER BY m.v FOR JSON PATH), '[]')),
        ChuaRoThang = (SELECT COUNT(*) FROM dbo.HR_LUONG_TEPCHITRA t WHERE t.IsDeleted = 0 AND t.Nam = @Nam AND t.Thang IS NULL),
        /* ma trận tháng × loại (quản lý chứng từ theo tháng); Thang 0 = chưa rõ tháng */
        MaTran = JSON_QUERY(ISNULL((SELECT Thang = ISNULL(m.v, 0), t.Loai, SoTep = COUNT(*), SoThieuDuAn = SUM(CASE WHEN t.DuAnId IS NULL AND t.Loai IN ('THOIVU', 'CHIPHI', 'CHAMCONG') THEN 1 ELSE 0 END)
                                     FROM dbo.HR_LUONG_TEPCHITRA t
                                     OUTER APPLY (SELECT v FROM (VALUES (1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12)) x(v) WHERE x.v = t.Thang OR x.v BETWEEN t.Thang AND t.ThangDen) m
                                     WHERE t.IsDeleted = 0 AND t.Nam = @Nam GROUP BY ISNULL(m.v, 0), t.Loai ORDER BY 1, 2 FOR JSON PATH), '[]')),
        LichSu = JSON_QUERY(ISNULL((SELECT TOP 200 l.LanId, l.ThaoTac, l.LyDo, l.Nguoi, Ngay = CONVERT(VARCHAR(16), l.Ngay, 120), l.DaPhucHoi,
                                           TenFile = COALESCE(JSON_VALUE(l.SnapMoi, '$.TenFile'), JSON_VALUE(l.SnapCu, '$.TenFile'))
                                    FROM dbo.HR_LUONG_TEPCHITRA_LS l WHERE @HD = 'LS' ORDER BY l.Id DESC FOR JSON PATH), '[]'))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_LUONG_TepChiTra_Doc @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')) NOT IN ('DS', 'LS', 'TAI') THROW 51507, N'Thao tác ghi phải qua quyền sửa.', 1;
    EXEC dbo.sp_HR_LUONG_TepChiTra @ThamSo, @Nguoi;
END
GO
