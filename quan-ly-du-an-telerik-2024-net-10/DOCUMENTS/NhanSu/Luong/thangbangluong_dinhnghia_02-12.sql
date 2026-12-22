/* 02/12/2026 — ĐỊNH NGHĨA THANG BẢNG LƯƠNG ngay trên sheet: thêm vị trí việc làm (dòng thang) mới / cập nhật trực tiếp, lưu lịch sử, phục hồi.
   sp_HR_ThangBangLuong_DinhNghia {HanhDong: GOIY | DS | LUU | XOA | PHUCHOI}
   • GOIY → vị trí việc làm (HR_DM_THANGBANG_LUONG_VTVL + phiên bản tại ngày), danh mục CHỨC DANH (DM_CHUCDANH — gợi ý tên vị trí),
            danh mục CHỨC VỤ (DM_CHUCVU — chức danh áp dụng, đang thuộc thang nào, số nhân sự).
   • LUU {VTVLId (trống = thêm mới), MaVTVL, TenVTVL, ThuTu, SoBacLuong, SoNamXetNangBac, GhiChu, MucTangTuBac3,
          Bac1, MucTangMoiBac = % TĂNG TỪ BẬC 2 (bậc 2 = Bậc 1 × (1 + %); chỉ khi THÊM MỚI — dòng đã có sửa Bậc 1 / % tăng bằng ô trên sheet: lan đổi sang bảng lương),
          TuNgay (phiên bản: ngày áp dụng — thêm mới), ChucVuIds [] (bỏ trống = không đổi), LyDo}
       Thêm mới: VTVL + phiên bản thang từ «TuNgay» + gắn chức vụ. Cập nhật: từng trường (cũ → mới); số bậc / % tăng từ bậc 3 ghi vào phiên bản hiệu lực tại «TuNgay».
   • CV {ChucVuId?, TenChucVu, VTVLId, LyDo} → [02/12] thêm chức danh (DM_CHUCVU) gắn vị trí / đổi tên / chuyển thang.
   • XOA {VTVLId, LyDo} → ẩn vị trí (chặn nếu còn chức vụ gắn / dòng quá trình đang dùng).
   • PHUCHOI {LanId} → trả mọi trường / gắn chức vụ / thêm / ẩn của lần đó về như cũ.
   • DS {VTVLId?} → các lần (người, giờ, lý do, số thay đổi, chi tiết).
   Lịch sử HR_TBL_DINHNGHIA_LS. Cầu nối tbl-dn-goiy (đọc: GOIY, DS — qua _Doc) / tbl-dn (ghi). PROD + DEV. */
IF OBJECT_ID('dbo.HR_TBL_DINHNGHIA_LS') IS NULL
CREATE TABLE dbo.HR_TBL_DINHNGHIA_LS (
    Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HR_TBL_DINHNGHIA_LS PRIMARY KEY,
    LanId UNIQUEIDENTIFIER NOT NULL, VTVLId UNIQUEIDENTIFIER NOT NULL, Bang VARCHAR(40) NOT NULL, RefId UNIQUEIDENTIFIER NOT NULL,
    ThaoTac VARCHAR(10) NOT NULL, Truong VARCHAR(40) NULL, GiaTriCu NVARCHAR(500) NULL, GiaTriMoi NVARCHAR(500) NULL,
    LyDo NVARCHAR(500) NULL, Nguoi NVARCHAR(100) NULL, Ngay DATETIME NOT NULL DEFAULT GETDATE(), DaPhucHoi BIT NOT NULL DEFAULT 0,
    NguoiPhucHoi NVARCHAR(100) NULL, NgayPhucHoi DATETIME NULL);
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_ThangBangLuong_DinhNghia
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @HD VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'GOIY')),
            @V UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.VTVLId') AS UNIQUEIDENTIFIER),
            @Ngay DATE = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.TuNgay') AS DATE), CAST(GETDATE() AS DATE)),
            @LyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.LyDo'))), N''),
            @Lan UNIQUEIDENTIFIER = NEWID();

    IF @HD = 'GOIY'
    BEGIN
        SELECT (SELECT
            VTVL = JSON_QUERY(ISNULL((SELECT VTVLId = v.Id, v.MaVTVL, v.TenVTVL, v.ThuTu, v.SoNamXetNangBac, v.GhiChu,
                                             Bac1 = COALESCE(p.Bac1, v.Bac1), MucTangMoiBac = COALESCE(p.MucTangMoiBac, v.MucTangMoiBac), p.MucTangTuBac3,
                                             SoBacLuong = COALESCE(NULLIF(p.SoBacLuong, 0), v.SoBacLuong), PhienBanTu = CONVERT(VARCHAR(10), p.TuNgay, 23),
                                             SoQuaTrinh = (SELECT COUNT(*) FROM dbo.HR_QUATRINH_BACLUONG q WHERE q.ThangBangLuongVTVLId = v.Id AND ISNULL(q.IsDeleted, 0) = 0),
                                             SoLanSua = (SELECT COUNT(DISTINCT l.LanId) FROM dbo.HR_TBL_DINHNGHIA_LS l WHERE l.VTVLId = v.Id)
                                      FROM dbo.HR_DM_THANGBANG_LUONG_VTVL v
                                      OUTER APPLY (SELECT TOP 1 x.* FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN x WHERE x.VTVLId = v.Id AND x.IsDeleted = 0 AND x.TuNgay <= @Ngay ORDER BY x.TuNgay DESC) p
                                      WHERE ISNULL(v.IsDeleted, 0) = 0 ORDER BY v.ThuTu, v.MaVTVL FOR JSON PATH), '[]')),
            ChucDanh = JSON_QUERY(ISNULL((SELECT d.Ma, d.TenGoi FROM dbo.DM_CHUCDANH d WHERE ISNULL(d.IsDeleted, 0) = 0 ORDER BY d.TenGoi FOR JSON PATH), '[]')),
            ChucVu = JSON_QUERY(ISNULL((SELECT ChucVuId = c.Id, c.TenChucVu, VTVLId = c.ThangBangLuongVTVLId, v.TenVTVL,
                                               SoNhanSu = (SELECT COUNT(*) FROM dbo.THONGTINNHANSU n WHERE n.ChucVuId = c.Id AND ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(n.IsActived, 1) = 1)
                                        FROM dbo.DM_CHUCVU c LEFT JOIN dbo.HR_DM_THANGBANG_LUONG_VTVL v ON v.Id = c.ThangBangLuongVTVLId
                                        WHERE ISNULL(c.IsDeleted, 0) = 0 ORDER BY c.TenChucVu FOR JSON PATH), '[]'))
          FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @HD = 'DS'
    BEGIN
        SELECT (SELECT Lan = JSON_QUERY(ISNULL((
            SELECT TOP 60 l.LanId, VTVLId = MAX(CAST(l.VTVLId AS CHAR(36))), MaVTVL = MAX(v.MaVTVL), TenVTVL = MAX(v.TenVTVL), Nguoi = MAX(l.Nguoi), Ngay = CONVERT(VARCHAR(16), MAX(l.Ngay), 120),
                   LyDo = MAX(l.LyDo), SoThayDoi = COUNT(*), DaPhucHoi = CAST(MAX(CAST(l.DaPhucHoi AS INT)) AS BIT),
                   ChiTiet = STRING_AGG(CAST(CONCAT(l.ThaoTac, ' ', CASE l.Bang WHEN 'PHIENBAN' THEN N'phiên bản.' WHEN 'DM_CHUCVU' THEN N'chức danh ' ELSE N'' END, l.Truong, ': ', ISNULL(l.GiaTriCu, N'∅'), N' → ', ISNULL(l.GiaTriMoi, N'∅')) AS NVARCHAR(MAX)), N' · ')
            FROM dbo.HR_TBL_DINHNGHIA_LS l LEFT JOIN dbo.HR_DM_THANGBANG_LUONG_VTVL v ON v.Id = l.VTVLId
            WHERE @V IS NULL OR l.VTVLId = @V GROUP BY l.LanId ORDER BY MAX(l.Ngay) DESC FOR JSON PATH), '[]')) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @HD = 'PHUCHOI'
    BEGIN
        DECLARE @PH UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.LanId') AS UNIQUEIDENTIFIER);
        IF NOT EXISTS (SELECT 1 FROM dbo.HR_TBL_DINHNGHIA_LS WHERE LanId = @PH AND DaPhucHoi = 0) THROW 51601, N'Không có lần này (hoặc đã phục hồi).', 1;
        IF EXISTS (SELECT 1 FROM dbo.HR_TBL_DINHNGHIA_LS l JOIN dbo.THONGTINNHANSU n ON n.ChucVuId = l.RefId AND ISNULL(n.IsDeleted, 0) = 0 WHERE l.LanId = @PH AND l.ThaoTac = 'THEMCV')
            THROW 51617, N'Chức danh mới đã được gán cho nhân sự — đổi chức vụ các nhân sự đó trước khi phục hồi.', 1;
        BEGIN TRAN;
        -- thêm mới → ẩn; ẩn → hiện lại
        UPDATE v SET IsDeleted = CASE WHEN l.ThaoTac = 'THEM' THEN 1 ELSE 0 END, NgaySua = GETDATE(), NguoiSua = @Nguoi
        FROM dbo.HR_DM_THANGBANG_LUONG_VTVL v JOIN dbo.HR_TBL_DINHNGHIA_LS l ON l.RefId = v.Id
        WHERE l.LanId = @PH AND l.Bang = 'VTVL' AND l.ThaoTac IN ('THEM', 'XOA');
        UPDATE p SET IsDeleted = 1 FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN p JOIN dbo.HR_TBL_DINHNGHIA_LS l ON l.RefId = p.Id WHERE l.LanId = @PH AND l.Bang = 'PHIENBAN' AND l.ThaoTac = 'THEM';
        -- trường VTVL / phiên bản: từng trường một (một lần có thể đổi nhiều trường cùng dòng)
        DECLARE @Cu TABLE (Bang VARCHAR(40), RefId UNIQUEIDENTIFIER, Truong VARCHAR(40), GiaTriCu NVARCHAR(500));
        INSERT @Cu SELECT l.Bang, l.RefId, l.Truong, l.GiaTriCu FROM dbo.HR_TBL_DINHNGHIA_LS l WHERE l.LanId = @PH AND l.Bang IN ('VTVL', 'PHIENBAN') AND l.ThaoTac = 'SUA';
        UPDATE v SET MaVTVL = ISNULL((SELECT c.GiaTriCu FROM @Cu c WHERE c.Bang = 'VTVL' AND c.RefId = v.Id AND c.Truong = 'MaVTVL'), v.MaVTVL),
                     TenVTVL = ISNULL((SELECT c.GiaTriCu FROM @Cu c WHERE c.Bang = 'VTVL' AND c.RefId = v.Id AND c.Truong = 'TenVTVL'), v.TenVTVL),
                     ThuTu = CASE WHEN EXISTS (SELECT 1 FROM @Cu c WHERE c.Bang = 'VTVL' AND c.RefId = v.Id AND c.Truong = 'ThuTu') THEN (SELECT TRY_CAST(c.GiaTriCu AS INT) FROM @Cu c WHERE c.Bang = 'VTVL' AND c.RefId = v.Id AND c.Truong = 'ThuTu') ELSE v.ThuTu END,
                     SoBacLuong = ISNULL((SELECT TRY_CAST(c.GiaTriCu AS INT) FROM @Cu c WHERE c.Bang = 'VTVL' AND c.RefId = v.Id AND c.Truong = 'SoBacLuong'), v.SoBacLuong),
                     SoNamXetNangBac = ISNULL((SELECT TRY_CAST(c.GiaTriCu AS INT) FROM @Cu c WHERE c.Bang = 'VTVL' AND c.RefId = v.Id AND c.Truong = 'SoNamXetNangBac'), v.SoNamXetNangBac),
                     GhiChu = CASE WHEN EXISTS (SELECT 1 FROM @Cu c WHERE c.Bang = 'VTVL' AND c.RefId = v.Id AND c.Truong = 'GhiChu') THEN (SELECT c.GiaTriCu FROM @Cu c WHERE c.Bang = 'VTVL' AND c.RefId = v.Id AND c.Truong = 'GhiChu') ELSE v.GhiChu END,
                     NgaySua = GETDATE(), NguoiSua = @Nguoi
        FROM dbo.HR_DM_THANGBANG_LUONG_VTVL v WHERE EXISTS (SELECT 1 FROM @Cu c WHERE c.Bang = 'VTVL' AND c.RefId = v.Id);
        UPDATE p SET SoBacLuong = ISNULL((SELECT TRY_CAST(c.GiaTriCu AS INT) FROM @Cu c WHERE c.Bang = 'PHIENBAN' AND c.RefId = p.Id AND c.Truong = 'SoBacLuong'), p.SoBacLuong),
                     MucTangTuBac3 = CASE WHEN EXISTS (SELECT 1 FROM @Cu c WHERE c.Bang = 'PHIENBAN' AND c.RefId = p.Id AND c.Truong = 'MucTangTuBac3')
                                          THEN (SELECT TRY_CAST(c.GiaTriCu AS DECIMAL(18,4)) FROM @Cu c WHERE c.Bang = 'PHIENBAN' AND c.RefId = p.Id AND c.Truong = 'MucTangTuBac3') ELSE p.MucTangTuBac3 END
        FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN p WHERE EXISTS (SELECT 1 FROM @Cu c WHERE c.Bang = 'PHIENBAN' AND c.RefId = p.Id);
        -- gắn chức vụ / chức danh mới / đổi tên
        UPDATE c SET ThangBangLuongVTVLId = TRY_CAST(l.GiaTriCu AS UNIQUEIDENTIFIER), NgaySua = GETDATE(), NguoiSua = @Nguoi
        FROM dbo.DM_CHUCVU c JOIN dbo.HR_TBL_DINHNGHIA_LS l ON l.RefId = c.Id WHERE l.LanId = @PH AND l.Bang = 'DM_CHUCVU' AND l.ThaoTac = 'SUA';
        UPDATE c SET TenChucVu = l.GiaTriCu, NgaySua = GETDATE(), NguoiSua = @Nguoi
        FROM dbo.DM_CHUCVU c JOIN dbo.HR_TBL_DINHNGHIA_LS l ON l.RefId = c.Id WHERE l.LanId = @PH AND l.Bang = 'DM_CHUCVU' AND l.ThaoTac = 'DOITEN';
        UPDATE c SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = LEFT(ISNULL(@Nguoi, 'tbl-dn'), 50)
        FROM dbo.DM_CHUCVU c JOIN dbo.HR_TBL_DINHNGHIA_LS l ON l.RefId = c.Id WHERE l.LanId = @PH AND l.Bang = 'DM_CHUCVU' AND l.ThaoTac = 'THEMCV';
        UPDATE dbo.HR_TBL_DINHNGHIA_LS SET DaPhucHoi = 1, NguoiPhucHoi = @Nguoi, NgayPhucHoi = GETDATE() WHERE LanId = @PH;
        COMMIT;
        SELECT (SELECT PhucHoi = @PH FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    -- [02/12] CHỨC DANH (DM_CHUCVU): thêm mới gắn vào vị trí thang / đổi tên — {ChucVuId?, TenChucVu, VTVLId, LyDo}
    IF @HD = 'CV'
    BEGIN
        DECLARE @CvId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.ChucVuId') AS UNIQUEIDENTIFIER),
                @CvTen NVARCHAR(300) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.TenChucVu'))), N''), @CvTenCu NVARCHAR(300), @CvVtCu UNIQUEIDENTIFIER;
        IF @CvTen IS NULL THROW 51613, N'Nhập tên chức danh.', 1;
        IF @V IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.HR_DM_THANGBANG_LUONG_VTVL WHERE Id = @V AND ISNULL(IsDeleted, 0) = 0) THROW 51614, N'Chọn vị trí việc làm (thang) cho chức danh.', 1;
        IF EXISTS (SELECT 1 FROM dbo.DM_CHUCVU WHERE ISNULL(IsDeleted, 0) = 0 AND TenChucVu COLLATE Latin1_General_CI_AI = @CvTen COLLATE Latin1_General_CI_AI AND Id <> ISNULL(@CvId, '00000000-0000-0000-0000-000000000000'))
            THROW 51615, N'Đã có chức danh cùng tên — chọn trong danh sách.', 1;
        BEGIN TRAN;
        IF @CvId IS NULL
        BEGIN
            SET @CvId = NEWID();
            INSERT dbo.DM_CHUCVU (Id, MaChucVu, TenChucVu, NgayTao, NguoiTao, IsActived, IsDeleted, CapDo, ThangBangLuongVTVLId)
            VALUES (@CvId, LEFT(CONCAT('CV', FORMAT(GETDATE(), 'yyMMddHHmmss')), 50), @CvTen, GETDATE(), LEFT(ISNULL(@Nguoi, 'tbl-dn'), 50), 1, 0, 0, @V);
            INSERT dbo.HR_TBL_DINHNGHIA_LS (LanId, VTVLId, Bang, RefId, ThaoTac, Truong, GiaTriMoi, LyDo, Nguoi) VALUES (@Lan, @V, 'DM_CHUCVU', @CvId, 'THEMCV', 'TenChucVu', @CvTen, @LyDo, @Nguoi);
        END
        ELSE
        BEGIN
            SELECT @CvTenCu = TenChucVu, @CvVtCu = ThangBangLuongVTVLId FROM dbo.DM_CHUCVU WHERE Id = @CvId AND ISNULL(IsDeleted, 0) = 0;
            IF @CvTenCu IS NULL THROW 51616, N'Không tìm thấy chức danh.', 1;
            IF @CvTenCu <> @CvTen INSERT dbo.HR_TBL_DINHNGHIA_LS (LanId, VTVLId, Bang, RefId, ThaoTac, Truong, GiaTriCu, GiaTriMoi, LyDo, Nguoi) VALUES (@Lan, @V, 'DM_CHUCVU', @CvId, 'DOITEN', 'TenChucVu', @CvTenCu, @CvTen, @LyDo, @Nguoi);
            IF ISNULL(@CvVtCu, '00000000-0000-0000-0000-000000000000') <> @V INSERT dbo.HR_TBL_DINHNGHIA_LS (LanId, VTVLId, Bang, RefId, ThaoTac, Truong, GiaTriCu, GiaTriMoi, LyDo, Nguoi) VALUES (@Lan, @V, 'DM_CHUCVU', @CvId, 'SUA', @CvTen, CAST(@CvVtCu AS NVARCHAR(40)), CAST(@V AS NVARCHAR(40)), @LyDo, @Nguoi);
            UPDATE dbo.DM_CHUCVU SET TenChucVu = @CvTen, ThangBangLuongVTVLId = @V, NgaySua = GETDATE(), NguoiSua = LEFT(ISNULL(@Nguoi, 'tbl-dn'), 50) WHERE Id = @CvId;
        END
        IF NOT EXISTS (SELECT 1 FROM dbo.HR_TBL_DINHNGHIA_LS WHERE LanId = @Lan) BEGIN ROLLBACK; THROW 51612, N'Không có thay đổi.', 1; END
        COMMIT;
        SELECT (SELECT LanId = @Lan, ChucVuId = @CvId, TenChucVu = @CvTen, VTVLId = @V FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @HD = 'XOA'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.HR_DM_THANGBANG_LUONG_VTVL WHERE Id = @V AND ISNULL(IsDeleted, 0) = 0) THROW 51602, N'Không tìm thấy vị trí việc làm.', 1;
        IF EXISTS (SELECT 1 FROM dbo.DM_CHUCVU WHERE ThangBangLuongVTVLId = @V AND ISNULL(IsDeleted, 0) = 0) THROW 51603, N'Còn chức danh gắn vào vị trí này — bỏ gắn / chuyển chức danh sang thang khác trước.', 1;
        IF EXISTS (SELECT 1 FROM dbo.HR_QUATRINH_BACLUONG WHERE ThangBangLuongVTVLId = @V AND ISNULL(IsDeleted, 0) = 0) THROW 51604, N'Quá trình thâm niên đang dùng vị trí này — không ẩn được (giữ lịch sử lương).', 1;
        BEGIN TRAN;
        INSERT dbo.HR_TBL_DINHNGHIA_LS (LanId, VTVLId, Bang, RefId, ThaoTac, Truong, LyDo, Nguoi) VALUES (@Lan, @V, 'VTVL', @V, 'XOA', 'IsDeleted', @LyDo, @Nguoi);
        UPDATE dbo.HR_DM_THANGBANG_LUONG_VTVL SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @V;
        COMMIT;
        SELECT (SELECT LanId = @Lan, VTVLId = @V FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @HD <> 'LUU' THROW 51605, N'Thao tác không hợp lệ.', 1;
    DECLARE @Ma NVARCHAR(50) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.MaVTVL'))), N''),
            @Ten NVARCHAR(300) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.TenVTVL'))), N''),
            @ThuTu INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.ThuTu') AS INT),
            @SoBac INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.SoBacLuong') AS INT),
            @SoNam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.SoNamXetNangBac') AS INT),
            @GhiChu NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.GhiChu'))), N''),
            @T3 DECIMAL(18,4) = TRY_CAST(JSON_VALUE(@ThamSo, '$.MucTangTuBac3') AS DECIMAL(18,4)),
            @B1 DECIMAL(18,4) = TRY_CAST(JSON_VALUE(@ThamSo, '$.Bac1') AS DECIMAL(18,4)),
            @Tang DECIMAL(18,4) = TRY_CAST(JSON_VALUE(@ThamSo, '$.MucTangMoiBac') AS DECIMAL(18,4)),
            @CoCv BIT = CASE WHEN JSON_QUERY(@ThamSo, '$.ChucVuIds') IS NOT NULL THEN 1 ELSE 0 END, @Moi BIT = 0;
    IF @Ma IS NULL OR @Ten IS NULL THROW 51606, N'Nhập mã và tên vị trí việc làm.', 1;
    IF EXISTS (SELECT 1 FROM dbo.HR_DM_THANGBANG_LUONG_VTVL WHERE ISNULL(IsDeleted, 0) = 0 AND MaVTVL = @Ma AND Id <> ISNULL(@V, '00000000-0000-0000-0000-000000000000')) THROW 51607, N'Mã vị trí đã dùng.', 1;
    IF @SoBac IS NOT NULL AND @SoBac NOT BETWEEN 1 AND 20 THROW 51608, N'Số bậc 1–20.', 1;
    IF @T3 IS NOT NULL AND (@T3 < 0 OR @T3 > 1) THROW 51609, N'% tăng từ bậc 3 nhập dạng 0,05 (5%).', 1;
    IF @V IS NULL
    BEGIN
        IF @B1 IS NULL OR @B1 <= 0 THROW 51610, N'Nhập hệ số Bậc 1 cho vị trí mới.', 1;
        IF @Tang IS NULL OR @Tang < 0 OR @Tang > 1 THROW 51611, N'Nhập % tăng mỗi bậc (0,05 = 5%).', 1;
        SELECT @V = NEWID(), @Moi = 1;
    END
    ELSE IF NOT EXISTS (SELECT 1 FROM dbo.HR_DM_THANGBANG_LUONG_VTVL WHERE Id = @V AND ISNULL(IsDeleted, 0) = 0) THROW 51602, N'Không tìm thấy vị trí việc làm.', 1;
    DECLARE @Cv TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    IF @CoCv = 1 INSERT @Cv SELECT DISTINCT TRY_CAST(value AS UNIQUEIDENTIFIER) FROM OPENJSON(@ThamSo, '$.ChucVuIds') WHERE TRY_CAST(value AS UNIQUEIDENTIFIER) IS NOT NULL;

    BEGIN TRAN;
    IF @Moi = 1
    BEGIN
        DECLARE @Pb UNIQUEIDENTIFIER = NEWID();
        INSERT dbo.HR_DM_THANGBANG_LUONG_VTVL (Id, MaVTVL, TenVTVL, ThuTu, MucTangMoiBac, GhiChu, NgayTao, NguoiTao, IsActived, IsDeleted, Bac1, SoBacLuong, SoNamXetNangBac)
        VALUES (@V, @Ma, @Ten, ISNULL(@ThuTu, (SELECT ISNULL(MAX(ThuTu), 0) + 1 FROM dbo.HR_DM_THANGBANG_LUONG_VTVL WHERE ISNULL(IsDeleted, 0) = 0)), @Tang, @GhiChu, GETDATE(), @Nguoi, 1, 0, @B1, ISNULL(@SoBac, 9), ISNULL(@SoNam, 3));
        INSERT dbo.HR_DM_THANGBANG_LUONG_PHIENBAN (Id, VTVLId, TuNgay, Bac1, MucTangMoiBac, SoBacLuong, MucTangTuBac3, GhiChu, NguoiTao, NgayTao, IsDeleted)
        VALUES (@Pb, @V, @Ngay, @B1, @Tang, ISNULL(@SoBac, 9), @T3, LEFT(N'Vị trí mới định nghĩa trên sheet' + ISNULL(N': ' + @LyDo, N''), 500), @Nguoi, GETDATE(), 0);
        INSERT dbo.HR_TBL_DINHNGHIA_LS (LanId, VTVLId, Bang, RefId, ThaoTac, Truong, GiaTriMoi, LyDo, Nguoi) VALUES
            (@Lan, @V, 'VTVL', @V, 'THEM', 'VTVL', CONCAT(@Ma, N' — ', @Ten), @LyDo, @Nguoi),
            (@Lan, @V, 'PHIENBAN', @Pb, 'THEM', 'PhienBan', CONCAT(N'từ ', CONVERT(VARCHAR(10), @Ngay, 103), N' · Bậc 1 ', @B1, N' · tăng ', @Tang, ISNULL(N' · từ bậc 3 ' + CAST(@T3 AS NVARCHAR(20)), N''), N' · ', ISNULL(@SoBac, 9), N' bậc'), @LyDo, @Nguoi);
    END
    ELSE
    BEGIN
        DECLARE @F TABLE (Truong VARCHAR(40), Cu NVARCHAR(500), Moi NVARCHAR(500));
        INSERT @F SELECT x.Truong, x.Cu, x.Moi FROM dbo.HR_DM_THANGBANG_LUONG_VTVL v
        CROSS APPLY (VALUES ('MaVTVL', v.MaVTVL, @Ma), ('TenVTVL', v.TenVTVL, @Ten),
                            ('ThuTu', CAST(v.ThuTu AS NVARCHAR(20)), COALESCE(CAST(@ThuTu AS NVARCHAR(20)), CAST(v.ThuTu AS NVARCHAR(20)))),
                            ('SoBacLuong', CAST(v.SoBacLuong AS NVARCHAR(20)), COALESCE(CAST(@SoBac AS NVARCHAR(20)), CAST(v.SoBacLuong AS NVARCHAR(20)))),
                            ('SoNamXetNangBac', CAST(v.SoNamXetNangBac AS NVARCHAR(20)), COALESCE(CAST(@SoNam AS NVARCHAR(20)), CAST(v.SoNamXetNangBac AS NVARCHAR(20)))),
                            ('GhiChu', v.GhiChu, @GhiChu)) x (Truong, Cu, Moi)
        WHERE v.Id = @V AND ISNULL(x.Cu, N'') <> ISNULL(x.Moi, N'');
        INSERT dbo.HR_TBL_DINHNGHIA_LS (LanId, VTVLId, Bang, RefId, ThaoTac, Truong, GiaTriCu, GiaTriMoi, LyDo, Nguoi)
        SELECT @Lan, @V, 'VTVL', @V, 'SUA', f.Truong, f.Cu, f.Moi, @LyDo, @Nguoi FROM @F f;
        UPDATE v SET MaVTVL = @Ma, TenVTVL = @Ten, ThuTu = ISNULL(@ThuTu, v.ThuTu), SoBacLuong = ISNULL(@SoBac, v.SoBacLuong), SoNamXetNangBac = ISNULL(@SoNam, v.SoNamXetNangBac), GhiChu = @GhiChu,
                     NgaySua = GETDATE(), NguoiSua = @Nguoi
        FROM dbo.HR_DM_THANGBANG_LUONG_VTVL v WHERE v.Id = @V AND EXISTS (SELECT 1 FROM @F);
        -- phiên bản hiệu lực tại ngày: số bậc, % tăng từ bậc 3
        DECLARE @PbId UNIQUEIDENTIFIER, @PbSoBac INT, @PbT3 DECIMAL(18,4);
        SELECT TOP 1 @PbId = p.Id, @PbSoBac = p.SoBacLuong, @PbT3 = p.MucTangTuBac3 FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN p
        WHERE p.VTVLId = @V AND p.IsDeleted = 0 AND p.TuNgay <= @Ngay ORDER BY p.TuNgay DESC;
        IF @PbId IS NOT NULL
        BEGIN
            INSERT dbo.HR_TBL_DINHNGHIA_LS (LanId, VTVLId, Bang, RefId, ThaoTac, Truong, GiaTriCu, GiaTriMoi, LyDo, Nguoi)
            SELECT @Lan, @V, 'PHIENBAN', @PbId, 'SUA', x.Truong, x.Cu, x.Moi, @LyDo, @Nguoi
            FROM (VALUES ('SoBacLuong', CAST(@PbSoBac AS NVARCHAR(20)), CAST(@SoBac AS NVARCHAR(20))),
                         ('MucTangTuBac3', CAST(@PbT3 AS NVARCHAR(20)), CAST(@T3 AS NVARCHAR(20)))) x (Truong, Cu, Moi)
            WHERE (x.Truong = 'SoBacLuong' AND @SoBac IS NOT NULL OR x.Truong = 'MucTangTuBac3') AND ISNULL(x.Cu, N'') <> ISNULL(x.Moi, N'');
            UPDATE dbo.HR_DM_THANGBANG_LUONG_PHIENBAN SET SoBacLuong = ISNULL(@SoBac, SoBacLuong), MucTangTuBac3 = @T3 WHERE Id = @PbId;
        END
    END
    IF @CoCv = 1
    BEGIN
        -- bỏ gắn chức vụ không còn chọn; gắn chức vụ mới chọn (chuyển từ thang khác)
        INSERT dbo.HR_TBL_DINHNGHIA_LS (LanId, VTVLId, Bang, RefId, ThaoTac, Truong, GiaTriCu, GiaTriMoi, LyDo, Nguoi)
        SELECT @Lan, @V, 'DM_CHUCVU', c.Id, 'SUA', c.TenChucVu, CAST(c.ThangBangLuongVTVLId AS NVARCHAR(40)), NULL, @LyDo, @Nguoi
        FROM dbo.DM_CHUCVU c WHERE c.ThangBangLuongVTVLId = @V AND NOT EXISTS (SELECT 1 FROM @Cv x WHERE x.Id = c.Id);
        INSERT dbo.HR_TBL_DINHNGHIA_LS (LanId, VTVLId, Bang, RefId, ThaoTac, Truong, GiaTriCu, GiaTriMoi, LyDo, Nguoi)
        SELECT @Lan, @V, 'DM_CHUCVU', c.Id, 'SUA', c.TenChucVu, CAST(c.ThangBangLuongVTVLId AS NVARCHAR(40)), CAST(@V AS NVARCHAR(40)), @LyDo, @Nguoi
        FROM dbo.DM_CHUCVU c JOIN @Cv x ON x.Id = c.Id WHERE ISNULL(c.ThangBangLuongVTVLId, '00000000-0000-0000-0000-000000000000') <> @V;
        UPDATE c SET ThangBangLuongVTVLId = NULL, NgaySua = GETDATE(), NguoiSua = @Nguoi FROM dbo.DM_CHUCVU c WHERE c.ThangBangLuongVTVLId = @V AND NOT EXISTS (SELECT 1 FROM @Cv x WHERE x.Id = c.Id);
        UPDATE c SET ThangBangLuongVTVLId = @V, NgaySua = GETDATE(), NguoiSua = @Nguoi FROM dbo.DM_CHUCVU c JOIN @Cv x ON x.Id = c.Id;
    END
    IF NOT EXISTS (SELECT 1 FROM dbo.HR_TBL_DINHNGHIA_LS WHERE LanId = @Lan) BEGIN ROLLBACK; THROW 51612, N'Không có thay đổi.', 1; END
    COMMIT;
    SELECT (SELECT LanId = @Lan, VTVLId = @V, ThemMoi = @Moi, SoThayDoi = (SELECT COUNT(*) FROM dbo.HR_TBL_DINHNGHIA_LS WHERE LanId = @Lan) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
-- cầu nối ĐỌC (tbl-dn-goiy): chỉ GOIY / DS
CREATE OR ALTER PROCEDURE dbo.sp_HR_ThangBangLuong_DinhNghia_Doc
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'GOIY')) NOT IN ('GOIY', 'DS') THROW 51620, N'Thao tác ghi phải qua quyền sửa.', 1;
    EXEC dbo.sp_HR_ThangBangLuong_DinhNghia @ThamSo, @Nguoi;
END
GO
