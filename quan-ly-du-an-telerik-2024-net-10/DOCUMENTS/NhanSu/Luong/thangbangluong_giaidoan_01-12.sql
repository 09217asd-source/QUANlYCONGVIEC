/* 01/12/2026 — QUẢN LÝ THANG BẢNG LƯƠNG THEO GIAI ĐOẠN.
   Mỗi giai đoạn = các phiên bản thang (HR_DM_THANGBANG_LUONG_PHIENBAN) cùng ngày áp dụng (TuNgay) cho mọi vị trí việc làm.
   Khi phát sinh thang mới áp dụng thời điểm khác: SAO CHÉP giai đoạn đang áp dụng tại «ngày nguồn» sang «ngày áp dụng mới»
   (mọi VTVL: Bậc 1, % tăng mỗi bậc, % tăng từ bậc 3, số bậc), giai đoạn liền trước tự khép (DenNgay = ngày mới − 1),
   rồi sửa Bậc 1 / % tăng trên sheet «Thang bảng lương» tại tháng thuộc giai đoạn mới (sửa = cập nhật đúng phiên bản của giai đoạn, có lần đổi + phục hồi).
   XOA: gỡ giai đoạn đã sao chép (chỉ khi chưa có lần sửa thang nào trên giai đoạn đó) — trả DenNgay giai đoạn trước như cũ.
   Mức lương tối thiểu của giai đoạn lấy theo sheet «Mức lương cơ sở» tại ngày (HR_DM_MUCLUONG_COSO).
   sp_HR_ThangBangLuong_GiaiDoan {HanhDong: DS | SAOCHEP | XOA, TuNguon, TuNgayMoi, GhiChu} · cầu nối tbl-gd (đọc) / tbl-gd-luu (ghi). PROD + DEV. */
IF OBJECT_ID('dbo.HR_TBL_GIAIDOAN_LS') IS NULL
CREATE TABLE dbo.HR_TBL_GIAIDOAN_LS (
    Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HR_TBL_GIAIDOAN_LS PRIMARY KEY,
    LanId UNIQUEIDENTIFIER NOT NULL, HanhDong VARCHAR(10) NOT NULL, TuNguon DATE NULL, TuNgayMoi DATE NOT NULL,
    PhienBanId UNIQUEIDENTIFIER NULL, VTVLId UNIQUEIDENTIFIER NULL, TruocId UNIQUEIDENTIFIER NULL, TruocDenNgayCu DATE NULL,
    GhiChu NVARCHAR(500) NULL, Nguoi NVARCHAR(100) NULL, Ngay DATETIME NOT NULL DEFAULT GETDATE());
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_ThangBangLuong_GiaiDoan
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @HD VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')),
            @Nguon DATE = TRY_CAST(JSON_VALUE(@ThamSo, '$.TuNguon') AS DATE), @Moi DATE = TRY_CAST(JSON_VALUE(@ThamSo, '$.TuNgayMoi') AS DATE),
            @GC NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.GhiChu'))), N''), @Lan UNIQUEIDENTIFIER = NEWID();
    /* [02/12] chỉ ceo được sao chép sang giai đoạn mới */
    IF @HD = 'SAOCHEP' AND LOWER(ISNULL(@Nguoi, N'')) <> N'ceo' THROW 51990, N'Chỉ tài khoản ceo được sao chép sang giai đoạn mới.', 1;
    IF @HD = 'SAOCHEP'
    BEGIN
        IF @Moi IS NULL THROW 51201, N'Chọn ngày áp dụng của thang mới.', 1;
        IF @Nguon IS NULL SET @Nguon = DATEADD(DAY, -1, @Moi);
        IF EXISTS (SELECT 1 FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN WHERE IsDeleted = 0 AND TuNgay = @Moi) THROW 51202, N'Đã có giai đoạn thang áp dụng từ ngày này — chọn giai đoạn đó để sửa.', 1;
        IF @GC IS NULL THROW 51203, N'Ghi căn cứ / lý do của thang mới (vd quyết định số …, Nghị định …).', 1;
        CREATE TABLE #N (VTVLId UNIQUEIDENTIFIER, NguonId UNIQUEIDENTIFIER NULL, Bac1 DECIMAL(18,4), Tang DECIMAL(18,4), Tang3 DECIMAL(18,4), SoBac INT, DenNgay DATE, TruocId UNIQUEIDENTIFIER, TruocDen DATE, MoiId UNIQUEIDENTIFIER DEFAULT NEWID());
        INSERT #N (VTVLId, NguonId, Bac1, Tang, Tang3, SoBac, DenNgay, TruocId, TruocDen)
        SELECT v.Id, s.Id, COALESCE(s.Bac1, v.Bac1, 1), COALESCE(s.MucTangMoiBac, v.MucTangMoiBac, 0), s.MucTangTuBac3, COALESCE(NULLIF(s.SoBacLuong, 0), NULLIF(v.SoBacLuong, 0), 9),
               (SELECT MIN(DATEADD(DAY, -1, x.TuNgay)) FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN x WHERE x.VTVLId = v.Id AND x.IsDeleted = 0 AND x.TuNgay > @Moi),
               t.Id, t.DenNgay
        FROM dbo.HR_DM_THANGBANG_LUONG_VTVL v
        OUTER APPLY (SELECT TOP 1 * FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN x WHERE x.VTVLId = v.Id AND x.IsDeleted = 0 AND x.TuNgay <= @Nguon ORDER BY x.TuNgay DESC) s
        OUTER APPLY (SELECT TOP 1 x.Id, x.DenNgay FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN x WHERE x.VTVLId = v.Id AND x.IsDeleted = 0 AND x.TuNgay < @Moi ORDER BY x.TuNgay DESC) t
        WHERE ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.IsActived, 1) = 1;
        BEGIN TRAN;
        INSERT dbo.HR_DM_THANGBANG_LUONG_PHIENBAN (Id, VTVLId, TuNgay, DenNgay, Bac1, MucTangMoiBac, SoBacLuong, MucTangTuBac3, GhiChu, NguoiTao)
        SELECT MoiId, VTVLId, @Moi, DenNgay, Bac1, Tang, SoBac, Tang3, LEFT(N'Sao chép từ giai đoạn ' + CONVERT(VARCHAR(10), @Nguon, 103) + N' — ' + @GC, 500), @Nguoi FROM #N;
        UPDATE p SET p.DenNgay = DATEADD(DAY, -1, @Moi) FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN p JOIN #N n ON n.TruocId = p.Id;
        INSERT dbo.HR_TBL_GIAIDOAN_LS (LanId, HanhDong, TuNguon, TuNgayMoi, PhienBanId, VTVLId, TruocId, TruocDenNgayCu, GhiChu, Nguoi)
        SELECT @Lan, 'SAOCHEP', @Nguon, @Moi, MoiId, VTVLId, TruocId, TruocDen, @GC, @Nguoi FROM #N;
        COMMIT;
    END
    ELSE IF @HD = 'XOA'
    BEGIN
        IF @Moi IS NULL THROW 51211, N'Chọn giai đoạn cần gỡ.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.HR_TBL_GIAIDOAN_LS WHERE HanhDong = 'SAOCHEP' AND TuNgayMoi = @Moi
                       AND PhienBanId IN (SELECT Id FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN WHERE IsDeleted = 0))
            THROW 51212, N'Chỉ gỡ được giai đoạn tạo bằng «Sao chép giai đoạn».', 1;
        IF EXISTS (SELECT 1 FROM dbo.HR_TBL_LANDOI WHERE TuNgay = @Moi AND DaPhucHoi = 0)
            THROW 51213, N'Giai đoạn đã có lần sửa thang — phục hồi các lần sửa đó trước khi gỡ.', 1;
        BEGIN TRAN;
        UPDATE p SET p.DenNgay = l.TruocDenNgayCu FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN p
        JOIN dbo.HR_TBL_GIAIDOAN_LS l ON l.TruocId = p.Id AND l.HanhDong = 'SAOCHEP' AND l.TuNgayMoi = @Moi
        WHERE l.PhienBanId IN (SELECT Id FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN WHERE IsDeleted = 0);
        UPDATE p SET p.IsDeleted = 1 FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN p
        JOIN dbo.HR_TBL_GIAIDOAN_LS l ON l.PhienBanId = p.Id AND l.HanhDong = 'SAOCHEP' AND l.TuNgayMoi = @Moi;
        INSERT dbo.HR_TBL_GIAIDOAN_LS (LanId, HanhDong, TuNgayMoi, GhiChu, Nguoi) VALUES (@Lan, 'XOA', @Moi, @GC, @Nguoi);
        COMMIT;
    END
    -- danh sách giai đoạn: mỗi ngày áp dụng một dòng + các VTVL của giai đoạn
    SELECT (SELECT
        GiaiDoan = JSON_QUERY(ISNULL((
            SELECT TuNgay = CONVERT(VARCHAR(10), g.TuNgay, 23), DenNgay = CONVERT(VARCHAR(10), g.DenNgay, 23), g.SoVTVL,
                   Lmin = dbo.fn_HR_MucLuongCoSo_TaiNgay(g.TuNgay), g.GhiChu, g.NguoiTao, NgayTao = CONVERT(VARCHAR(16), g.NgayTao, 120),
                   SaoChep = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_TBL_GIAIDOAN_LS l WHERE l.HanhDong = 'SAOCHEP' AND l.TuNgayMoi = g.TuNgay) THEN 1 ELSE 0 END AS BIT),
                   SoLanSua = (SELECT COUNT(*) FROM dbo.HR_TBL_LANDOI d WHERE d.TuNgay = g.TuNgay AND d.DaPhucHoi = 0),
                   Thang = JSON_QUERY(ISNULL((SELECT v.MaVTVL, v.TenVTVL, p.Bac1, p.MucTangMoiBac, p.MucTangTuBac3, p.SoBacLuong
                                              FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN p JOIN dbo.HR_DM_THANGBANG_LUONG_VTVL v ON v.Id = p.VTVLId
                                              WHERE p.IsDeleted = 0 AND p.TuNgay = g.TuNgay ORDER BY v.ThuTu, v.TenVTVL FOR JSON PATH), '[]'))
            FROM (SELECT p.TuNgay, DenNgay = MAX(p.DenNgay), SoVTVL = COUNT(*), GhiChu = MAX(p.GhiChu), NguoiTao = MAX(p.NguoiTao), NgayTao = MAX(p.NgayTao)
                  FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN p WHERE p.IsDeleted = 0 GROUP BY p.TuNgay) g
            ORDER BY g.TuNgay FOR JSON PATH), '[]')),
        LichSu = JSON_QUERY(ISNULL((SELECT TOP 30 l.HanhDong, TuNguon = CONVERT(VARCHAR(10), MIN(l.TuNguon), 23), TuNgayMoi = CONVERT(VARCHAR(10), l.TuNgayMoi, 23),
                                           SoVTVL = COUNT(l.PhienBanId), GhiChu = MIN(l.GhiChu), Nguoi = MIN(l.Nguoi), Ngay = CONVERT(VARCHAR(16), MIN(l.Ngay), 120)
                                    FROM dbo.HR_TBL_GIAIDOAN_LS l GROUP BY l.LanId, l.HanhDong, l.TuNgayMoi ORDER BY MIN(l.Ngay) DESC FOR JSON PATH), '[]'))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
