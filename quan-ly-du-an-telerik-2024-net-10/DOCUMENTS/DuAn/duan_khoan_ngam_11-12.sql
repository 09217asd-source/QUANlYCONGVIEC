/* =====================================================================================================
   KHOÁN NGẦM theo loại dự án + luồng «Thêm dự án 3 bước» (11/12/2026 — «Mô tả smartbee» DA-3)
   ĐÃ CHẠY: DEV 11/12/2026 ✓ · PROD 11/12/2026 ✓ (md5 DEV = PROD)

   Mô tả gốc: «Khoán ngầm: Chỉnh lý 35%; Số hóa 20%; Phần mềm 17%; Tư vấn 15%, sau khi trừ 17% dự phòng thuế.
               Không hiển thị giá trị hợp đồng và tỷ lệ khoán trên màn hình lập kế hoạch.» Chủ dự án 11/12: bảng riêng, ceo + Kế toán.

   NGÂN SÁCH KHOÁN = Giá trị HĐ (DUAN_QUANLYDUAN.GiaTriHD) × (1 − dự phòng thuế %) × tỷ lệ khoán %
     - tỷ lệ khoán: riêng dự án (DUAN_KHOAN.TyLeKhoan) nếu có, ngược lại theo loại dự án (DUAN_KHOAN_TYLE)
     - dự phòng thuế: riêng dự án nếu có, ngược lại DUAN_KHOAN_TYLE dòng LoaiDuAnId = GUID rỗng (mặc định 17)
     - VAT % chỉ để hiện giá trị trước VAT (không vào công thức)
   So với KẾ HOẠCH CHI = kế hoạch chi phí mới nhất (DUAN_KEHOACH_CHIPHI.TongChiPhiKeHoach) hoặc tổng đang sửa gửi lên.

   Bảng: DUAN_KHOAN_TYLE (theo loại) · DUAN_KHOAN (riêng dự án) · DUAN_KHOAN_LS (lịch sử + phục hồi). Không ALTER bảng EF.
   SP dbo.sp_DUAN_KHOAN @iLenh:
     DUAN / LUU / PHUCHOI / CAUHINH / CAUHINH_LUU — chỉ khi @iXemKhoan = 1 (BE: CEO / toàn quyền QLDA / Kế toán = người xem giá trị HĐ)
     CANHBAO — ai xem kế hoạch chi phí (@iMucXem ≥ 1): chỉ trả MỨC (CHUA_CO / TRONG / SAP / VUOT), KHÔNG số tiền, KHÔNG tỷ lệ
   Idempotent. Phục hồi: DROP PROCEDURE dbo.sp_DUAN_KHOAN; DROP TABLE dbo.DUAN_KHOAN_LS, dbo.DUAN_KHOAN, dbo.DUAN_KHOAN_TYLE;
   ===================================================================================================== */
IF OBJECT_ID('dbo.DUAN_KHOAN_TYLE') IS NULL
CREATE TABLE dbo.DUAN_KHOAN_TYLE (
    LoaiDuAnId UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_KHOAN_TYLE PRIMARY KEY,   -- GUID rỗng = dự phòng thuế mặc định
    TyLe       FLOAT NOT NULL,
    NguoiSua   NVARCHAR(256) NULL,
    NgaySua    DATETIME NOT NULL CONSTRAINT DF_DUAN_KHOAN_TYLE_NgaySua DEFAULT (GETDATE())
);
GO
IF OBJECT_ID('dbo.DUAN_KHOAN') IS NULL
CREATE TABLE dbo.DUAN_KHOAN (
    DuAnId          UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_KHOAN PRIMARY KEY,
    TyLeKhoan       FLOAT NULL,          -- NULL = theo loại dự án
    TyLeDuPhongThue FLOAT NULL,          -- NULL = mặc định
    TyLeVAT         FLOAT NULL,          -- chỉ để hiện giá trị trước VAT
    GhiChu          NVARCHAR(500) NULL,
    NguoiSua        NVARCHAR(256) NULL,
    NgaySua         DATETIME NOT NULL CONSTRAINT DF_DUAN_KHOAN_NgaySua DEFAULT (GETDATE())
);
GO
IF OBJECT_ID('dbo.DUAN_KHOAN_LS') IS NULL
CREATE TABLE dbo.DUAN_KHOAN_LS (
    Id       UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_KHOAN_LS PRIMARY KEY CONSTRAINT DF_DUAN_KHOAN_LS_Id DEFAULT (NEWID()),
    LanId    UNIQUEIDENTIFIER NOT NULL,
    DuAnId   UNIQUEIDENTIFIER NULL,      -- NULL = cấu hình theo loại
    Khoa     NVARCHAR(60) NOT NULL,      -- TyLeKhoan / TyLeDuPhongThue / TyLeVAT / GhiChu / LOAI:<Id>
    Cu       NVARCHAR(500) NULL,
    Moi      NVARCHAR(500) NULL,
    LyDo     NVARCHAR(500) NULL,
    Nguoi    NVARCHAR(256) NULL,
    Ngay     DATETIME NOT NULL CONSTRAINT DF_DUAN_KHOAN_LS_Ngay DEFAULT (GETDATE())
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_KHOAN_LS_DuAn')
    CREATE INDEX IX_DUAN_KHOAN_LS_DuAn ON dbo.DUAN_KHOAN_LS (DuAnId, Ngay DESC);
GO
/* mặc định theo mô tả: dự phòng thuế 17 · Chỉnh lý 35 · Số hoá 20 · Phần mềm 17 · Tư vấn 15 (theo Ma, Id DEV ≠ PROD) — chỉ thêm khi chưa có */
INSERT dbo.DUAN_KHOAN_TYLE (LoaiDuAnId, TyLe, NguoiSua)
SELECT x.Id, x.TyLe, N'claude:khoan-1112' FROM (
    SELECT CAST('00000000-0000-0000-0000-000000000000' AS UNIQUEIDENTIFIER) Id, 17.0 TyLe
    UNION ALL SELECT l.Id, v.TyLe FROM dbo.DM_LOAIDUAN l
    JOIN (VALUES ('CL', 35.0), ('SH', 20.0), ('PM', 17.0), ('TV', 15.0)) v(Ma, TyLe) ON UPPER(l.Ma) = v.Ma
    WHERE ISNULL(l.IsDeleted, 0) = 0) x
WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHOAN_TYLE t WHERE t.LoaiDuAnId = x.Id);
GO

CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHOAN
    @iLenh       VARCHAR(20),
    @iDuAnId     UNIQUEIDENTIFIER = NULL,
    @iXemKhoan   BIT = 0,
    @iMucXem     INT = 0,
    @iUserName   NVARCHAR(256) = NULL,
    @iDanhSach   NVARCHAR(MAX) = NULL     -- LUU {TyLeKhoan, TyLeDuPhongThue, TyLeVAT, GhiChu, LyDo} · CAUHINH_LUU {DuPhongThue, Loai:[{LoaiDuAnId, TyLe}], LyDo} · PHUCHOI {LanId} · CANHBAO {Tong}
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @lenh VARCHAR(20) = UPPER(LTRIM(RTRIM(ISNULL(@iLenh, '')))), @j NVARCHAR(MAX) = ISNULL(@iDanhSach, N'{}'),
            @rong UNIQUEIDENTIFIER = '00000000-0000-0000-0000-000000000000';
    IF ISJSON(@j) <> 1 THROW 51960, N'Dữ liệu gửi lên không hợp lệ.', 1;
    IF @lenh <> 'CANHBAO' AND ISNULL(@iXemKhoan, 0) = 0 THROW 51961, N'Chỉ CEO / Kế toán xem và sửa khoán dự án.', 1;
    IF @lenh = 'CANHBAO' AND ISNULL(@iMucXem, 0) < 1 AND ISNULL(@iXemKhoan, 0) = 0 THROW 51962, N'Cần quyền xem chi phí dự án.', 1;
    IF @lenh IN ('DUAN', 'LUU', 'PHUCHOI', 'CANHBAO') AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND ISNULL(IsDeleted, 0) = 0)
        THROW 51963, N'Không tìm thấy dự án.', 1;
    IF @lenh IN ('LUU', 'PHUCHOI', 'CAUHINH_LUU') AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0)
        THROW 51964, N'Không xác định được người sửa.', 1;
    DECLARE @lan UNIQUEIDENTIFIER = NEWID();

    /* ---------- CAUHINH: tỷ lệ theo loại ---------- */
    IF @lenh = 'CAUHINH'
    BEGIN
        SELECT (SELECT ISNULL((SELECT TyLe FROM dbo.DUAN_KHOAN_TYLE WHERE LoaiDuAnId = @rong), 17) AS DuPhongThue,
            (SELECT CAST(l.Id AS VARCHAR(36)) LoaiDuAnId, l.Ma, l.TenGoi, t.TyLe,
                    (SELECT COUNT(*) FROM dbo.DUAN_QUANLYDUAN d WHERE d.LoaiDuAnId = l.Id AND ISNULL(d.IsDeleted, 0) = 0) SoDuAn
             FROM dbo.DM_LOAIDUAN l LEFT JOIN dbo.DUAN_KHOAN_TYLE t ON t.LoaiDuAnId = l.Id
             WHERE ISNULL(l.IsDeleted, 0) = 0 ORDER BY l.TenGoi FOR JSON PATH, INCLUDE_NULL_VALUES) AS Loai
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @lenh = 'CAUHINH_LUU'
    BEGIN
        DECLARE @c TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, TyLe FLOAT NULL);
        IF JSON_VALUE(@j, '$.DuPhongThue') IS NOT NULL INSERT @c VALUES (@rong, TRY_CAST(JSON_VALUE(@j, '$.DuPhongThue') AS FLOAT));
        INSERT @c SELECT TRY_CAST(JSON_VALUE(x.value, '$.LoaiDuAnId') AS UNIQUEIDENTIFIER), TRY_CAST(JSON_VALUE(x.value, '$.TyLe') AS FLOAT)
        FROM OPENJSON(@j, '$.Loai') x WHERE TRY_CAST(JSON_VALUE(x.value, '$.LoaiDuAnId') AS UNIQUEIDENTIFIER) IS NOT NULL;
        IF EXISTS (SELECT 1 FROM @c WHERE TyLe < 0 OR TyLe > 100) THROW 51965, N'Tỷ lệ phải từ 0 đến 100%.', 1;
        IF EXISTS (SELECT 1 FROM @c WHERE Id = @rong AND TyLe IS NULL) THROW 51965, N'Nhập tỷ lệ dự phòng thuế.', 1;
        BEGIN TRAN;
        INSERT dbo.DUAN_KHOAN_LS (LanId, DuAnId, Khoa, Cu, Moi, LyDo, Nguoi)
        SELECT @lan, NULL, 'LOAI:' + CAST(c.Id AS VARCHAR(36)), CONVERT(NVARCHAR(50), t.TyLe), CONVERT(NVARCHAR(50), c.TyLe), JSON_VALUE(@j, '$.LyDo'), @iUserName
        FROM @c c LEFT JOIN dbo.DUAN_KHOAN_TYLE t ON t.LoaiDuAnId = c.Id
        WHERE ISNULL(t.TyLe, -1) <> ISNULL(c.TyLe, -1);
        DELETE t FROM dbo.DUAN_KHOAN_TYLE t JOIN @c c ON c.Id = t.LoaiDuAnId WHERE c.TyLe IS NULL;
        UPDATE t SET TyLe = c.TyLe, NguoiSua = @iUserName, NgaySua = GETDATE() FROM dbo.DUAN_KHOAN_TYLE t JOIN @c c ON c.Id = t.LoaiDuAnId WHERE c.TyLe IS NOT NULL AND t.TyLe <> c.TyLe;
        INSERT dbo.DUAN_KHOAN_TYLE (LoaiDuAnId, TyLe, NguoiSua) SELECT c.Id, c.TyLe, @iUserName FROM @c c
        WHERE c.TyLe IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHOAN_TYLE t WHERE t.LoaiDuAnId = c.Id);
        COMMIT;
        EXEC dbo.sp_DUAN_KHOAN @iLenh = 'CAUHINH', @iXemKhoan = 1;
        RETURN;
    END

    /* ---------- LUU / PHUCHOI (riêng dự án) ---------- */
    IF @lenh IN ('LUU', 'PHUCHOI')
    BEGIN
        DECLARE @moi TABLE (Khoa NVARCHAR(60), Moi NVARCHAR(500));
        IF @lenh = 'LUU'
            INSERT @moi SELECT k.[key], NULLIF(LTRIM(RTRIM(k.value)), N'') FROM OPENJSON(@j) k
            WHERE k.[key] IN ('TyLeKhoan', 'TyLeDuPhongThue', 'TyLeVAT', 'GhiChu');
        ELSE
        BEGIN
            DECLARE @lanPh UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@j, '$.LanId') AS UNIQUEIDENTIFIER);
            IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHOAN_LS WHERE LanId = @lanPh AND DuAnId = @iDuAnId) THROW 51966, N'Không tìm thấy lần sửa cần phục hồi.', 1;
            INSERT @moi SELECT Khoa, Cu FROM dbo.DUAN_KHOAN_LS WHERE LanId = @lanPh AND DuAnId = @iDuAnId;
        END
        IF EXISTS (SELECT 1 FROM @moi WHERE Khoa <> 'GhiChu' AND Moi IS NOT NULL AND (TRY_CAST(Moi AS FLOAT) IS NULL OR TRY_CAST(Moi AS FLOAT) < 0 OR TRY_CAST(Moi AS FLOAT) > 100))
            THROW 51965, N'Tỷ lệ phải từ 0 đến 100%.', 1;
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHOAN WHERE DuAnId = @iDuAnId) INSERT dbo.DUAN_KHOAN (DuAnId, NguoiSua) VALUES (@iDuAnId, @iUserName);
        INSERT dbo.DUAN_KHOAN_LS (LanId, DuAnId, Khoa, Cu, Moi, LyDo, Nguoi)
        SELECT @lan, @iDuAnId, m.Khoa, c.Cu, m.Moi,
               CASE WHEN @lenh = 'PHUCHOI' THEN N'Phục hồi lần sửa ' + JSON_VALUE(@j, '$.LanId') ELSE JSON_VALUE(@j, '$.LyDo') END, @iUserName
        FROM @moi m
        CROSS APPLY (SELECT CASE m.Khoa WHEN 'TyLeKhoan' THEN CONVERT(NVARCHAR(50), k.TyLeKhoan) WHEN 'TyLeDuPhongThue' THEN CONVERT(NVARCHAR(50), k.TyLeDuPhongThue)
                                        WHEN 'TyLeVAT' THEN CONVERT(NVARCHAR(50), k.TyLeVAT) ELSE k.GhiChu END Cu
                     FROM dbo.DUAN_KHOAN k WHERE k.DuAnId = @iDuAnId) c
        WHERE ISNULL(c.Cu, N'¤') <> ISNULL(CASE WHEN m.Khoa = 'GhiChu' THEN m.Moi ELSE CONVERT(NVARCHAR(50), TRY_CAST(m.Moi AS FLOAT)) END, N'¤');
        UPDATE k SET
            TyLeKhoan       = CASE WHEN EXISTS (SELECT 1 FROM @moi WHERE Khoa = 'TyLeKhoan') THEN TRY_CAST((SELECT Moi FROM @moi WHERE Khoa = 'TyLeKhoan') AS FLOAT) ELSE k.TyLeKhoan END,
            TyLeDuPhongThue = CASE WHEN EXISTS (SELECT 1 FROM @moi WHERE Khoa = 'TyLeDuPhongThue') THEN TRY_CAST((SELECT Moi FROM @moi WHERE Khoa = 'TyLeDuPhongThue') AS FLOAT) ELSE k.TyLeDuPhongThue END,
            TyLeVAT         = CASE WHEN EXISTS (SELECT 1 FROM @moi WHERE Khoa = 'TyLeVAT') THEN TRY_CAST((SELECT Moi FROM @moi WHERE Khoa = 'TyLeVAT') AS FLOAT) ELSE k.TyLeVAT END,
            GhiChu          = CASE WHEN EXISTS (SELECT 1 FROM @moi WHERE Khoa = 'GhiChu') THEN (SELECT Moi FROM @moi WHERE Khoa = 'GhiChu') ELSE k.GhiChu END,
            NguoiSua = @iUserName, NgaySua = GETDATE()
        FROM dbo.DUAN_KHOAN k WHERE k.DuAnId = @iDuAnId;
        COMMIT;
        SET @lenh = 'DUAN';
    END

    /* ---------- số liệu chung ---------- */
    DECLARE @gt FLOAT, @loai UNIQUEIDENTIFIER, @tlLoai FLOAT, @tlRieng FLOAT, @thueMd FLOAT, @thueRieng FLOAT, @vat FLOAT, @gc NVARCHAR(500), @kh FLOAT, @khId UNIQUEIDENTIFIER, @khPb INT;
    SELECT @gt = d.GiaTriHD, @loai = d.LoaiDuAnId FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @iDuAnId;
    SELECT @tlLoai = TyLe FROM dbo.DUAN_KHOAN_TYLE WHERE LoaiDuAnId = @loai;
    SELECT @thueMd = ISNULL((SELECT TyLe FROM dbo.DUAN_KHOAN_TYLE WHERE LoaiDuAnId = @rong), 17);
    SELECT @tlRieng = TyLeKhoan, @thueRieng = TyLeDuPhongThue, @vat = TyLeVAT, @gc = GhiChu FROM dbo.DUAN_KHOAN WHERE DuAnId = @iDuAnId;
    SELECT TOP 1 @kh = h.TongChiPhiKeHoach, @khId = h.Id, @khPb = h.PhienBan FROM dbo.DUAN_KEHOACH_CHIPHI h
    WHERE h.DuAnId = @iDuAnId AND ISNULL(h.IsDeleted, 0) = 0 ORDER BY h.PhienBan DESC, h.NgayTao DESC;
    IF @lenh = 'CANHBAO' AND JSON_VALUE(@j, '$.Tong') IS NOT NULL SET @kh = TRY_CAST(JSON_VALUE(@j, '$.Tong') AS FLOAT);
    DECLARE @tl FLOAT = COALESCE(@tlRieng, @tlLoai), @thue FLOAT = COALESCE(@thueRieng, @thueMd);
    DECLARE @ns FLOAT = CASE WHEN ISNULL(@gt, 0) > 0 AND @tl IS NOT NULL THEN ROUND(@gt * (1 - @thue / 100.0) * @tl / 100.0, 0) END;
    DECLARE @muc VARCHAR(10) = CASE WHEN @ns IS NULL THEN 'CHUA_CO' WHEN ISNULL(@kh, 0) > @ns THEN 'VUOT' WHEN ISNULL(@kh, 0) >= @ns * 0.9 THEN 'SAP' ELSE 'TRONG' END;

    IF @lenh = 'CANHBAO'
    BEGIN
        /* người lập kế hoạch: chỉ mức, không số tiền / tỷ lệ */
        SELECT (SELECT @muc AS Muc,
                CASE @muc WHEN 'VUOT' THEN N'Kế hoạch vượt ngân sách khoán của dự án — trình CEO / Kế toán xem lại'
                          WHEN 'SAP' THEN N'Kế hoạch sắp chạm ngân sách khoán (≥ 90%)'
                          WHEN 'TRONG' THEN N'Kế hoạch trong ngân sách khoán'
                          ELSE N'Dự án chưa có ngân sách khoán (chưa nhập giá trị HĐ hoặc loại dự án chưa có tỷ lệ)' END AS ThongBao
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @lenh = 'DUAN'
    BEGIN
        SELECT (SELECT CAST(@iDuAnId AS VARCHAR(36)) DuAnId, @gt GiaTriHD,
                @vat TyLeVAT, CASE WHEN @vat > 0 AND @gt > 0 THEN ROUND(@gt / (1 + @vat / 100.0), 0) END GiaTriTruocVAT,
                (SELECT l.TenGoi FROM dbo.DM_LOAIDUAN l WHERE l.Id = @loai) LoaiDuAn,
                @tlLoai TyLeTheoLoai, @tlRieng TyLeRieng, @tl TyLeKhoan,
                @thueMd DuPhongThueMacDinh, @thueRieng DuPhongThueRieng, @thue DuPhongThue,
                CASE WHEN ISNULL(@gt, 0) > 0 THEN ROUND(@gt * (1 - @thue / 100.0), 0) END SauDuPhongThue,
                @ns NganSachKhoan, @kh KeHoachChi, @khPb KeHoachPhienBan,
                CASE WHEN @ns IS NOT NULL THEN @ns - ISNULL(@kh, 0) END ConLai,
                CASE WHEN @ns > 0 THEN CAST(ROUND(ISNULL(@kh, 0) * 100.0 / @ns, 1) AS DECIMAL(9, 1)) END PhanTram,
                @muc Muc, @gc GhiChu,
                (SELECT TOP 30 CAST(s.LanId AS VARCHAR(36)) LanId, s.Khoa, s.Cu, s.Moi, s.LyDo, s.Nguoi, CONVERT(VARCHAR(16), s.Ngay, 120) Ngay
                 FROM dbo.DUAN_KHOAN_LS s WHERE s.DuAnId = @iDuAnId ORDER BY s.Ngay DESC FOR JSON PATH) LichSu
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
        RETURN;
    END;
    THROW 51969, N'Lệnh không hợp lệ.', 1;
END
GO
