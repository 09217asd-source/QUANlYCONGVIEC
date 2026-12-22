/* 02/12/2026 — CHI TRẢ THỜI VỤ (sheet «Thời vụ» của Sổ lương) GẮN CHI PHÍ DỰ ÁN.
   • HR_THOIVU_CHITRA: mỗi dòng = 1 người · 1 dự án · 1 tháng (giờ/khối lượng × đơn giá = thành tiền; đã tạm ứng; còn lại; tài khoản nhận).
     Liên kết: DuAnId (DUAN_QUANLYDUAN) · ChiPhiId (DUAN_CHIPHI_TUCHI — dòng chi phí tiền công CTV/thời vụ của dự án·tháng) ·
               KhoanId (HR_LUONGKHOAN_THANG — dòng lương khoán loại 9 đã có) · NhanSuId (THONGTINNHANSU nếu có hồ sơ).
   • KẾ THỪA dữ liệu thật đã có (KETHUA, xem trước rồi ghi): dòng lương khoán thời vụ (loại 9) T1–nay → dòng chi trả (Nguon 'ke-thua-lk', giữ KhoanId),
     dự án đoán theo ghi chú (Long Hải / Đồng Nai / Thống Nhất / Nhơn Trạch / ĐHDN / Thuận Giao / Lái Thiêu / BHH / Hòa Hội); dòng job tự chép
     (NguoiTao 'system', «Tự phát sinh theo mức khoán tháng …») KHÔNG kế thừa — đánh dấu nghi vấn. Không đổi tiền ở bảng nguồn.
   • ĐỐI CHIẾU theo dự án·tháng: tổng chi tiết ↔ chi phí dự án (DUAN_CHIPHI_TUCHI) ↔ lương khoán loại 9. DONGBO_CP (bấm, lưu vết) đưa chi phí dự án = tổng chi tiết
     (sửa dòng chi phí liên kết hoặc tạo dòng mới, GhiChu 'thoivu-chitra'); bản cũ lưu ở _LS, phục hồi được.
   • Nhập trực tiếp (LUU / XOA) và IMPORT {Dong:[…], Ghi 0 xem trước / 1 ghi}. Mọi thay đổi → HR_THOIVU_CHITRA_LS (bản trước/sau), PHUCHOI theo lần.
   • Tháng đã chi trả (fn_HR_LUONG_KhoaChiTra) hoặc đã duyệt: không sửa (ceo mở khoá theo quy trình).
   Cầu nối: tv-ds (đọc) · tv (ghi). PROD + DEV. Chạy lại được. */
IF OBJECT_ID('dbo.HR_THOIVU_CHITRA') IS NULL
CREATE TABLE dbo.HR_THOIVU_CHITRA (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_THOIVU_CHITRA PRIMARY KEY DEFAULT NEWID(),
    Nam INT NOT NULL, Thang INT NOT NULL,
    DuAnId UNIQUEIDENTIFIER NULL, ChiPhiId UNIQUEIDENTIFIER NULL, KhoanId UNIQUEIDENTIFIER NULL, NhanSuId UNIQUEIDENTIFIER NULL,
    HoTen NVARCHAR(200) NOT NULL, CCCD NVARCHAR(30) NULL, SoTaiKhoan NVARCHAR(50) NULL, NganHang NVARCHAR(150) NULL,
    NoiDung NVARCHAR(500) NULL, DonVi NVARCHAR(30) NULL, SoLuong DECIMAL(18,3) NULL, DonGia DECIMAL(18,2) NULL,
    ThanhTien DECIMAL(18,2) NOT NULL DEFAULT 0, DaTamUng DECIMAL(18,2) NOT NULL DEFAULT 0, ThueTncn DECIMAL(18,2) NOT NULL DEFAULT 0,
    ThucNhan AS (ThanhTien - DaTamUng - ThueTncn),
    NgayChi DATE NULL, Nguon NVARCHAR(200) NULL, GhiChu NVARCHAR(1000) NULL, ThuTu INT NULL,
    IsDeleted BIT NOT NULL DEFAULT 0, NguoiTao NVARCHAR(100) NULL, NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NguoiSua NVARCHAR(100) NULL, NgaySua DATETIME NULL);
GO
/* [02/12 c] Truong: các trường đổi ở lần SUA (đánh dấu ô sửa, lịch sử theo ô) */
IF COL_LENGTH('dbo.HR_THOIVU_CHITRA_LS', 'Truong') IS NULL ALTER TABLE dbo.HR_THOIVU_CHITRA_LS ADD Truong NVARCHAR(400) NULL;
GO
/* [02/12 b] TepId: tệp chứng từ minh chứng (HR_LUONG_TEPCHITRA) — dữ liệu chi trả quản lý theo dòng, tệp chỉ để đính kèm đối chứng */
IF COL_LENGTH('dbo.HR_THOIVU_CHITRA', 'TepId') IS NULL ALTER TABLE dbo.HR_THOIVU_CHITRA ADD TepId UNIQUEIDENTIFIER NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_THOIVU_CHITRA_Ky') CREATE INDEX IX_HR_THOIVU_CHITRA_Ky ON dbo.HR_THOIVU_CHITRA (Nam, Thang, DuAnId);
GO
IF OBJECT_ID('dbo.HR_THOIVU_CHITRA_LS') IS NULL
CREATE TABLE dbo.HR_THOIVU_CHITRA_LS (
    Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HR_THOIVU_CHITRA_LS PRIMARY KEY, LanId UNIQUEIDENTIFIER NOT NULL,
    Bang VARCHAR(10) NOT NULL,              -- TV (dòng chi trả) · CP (chi phí dự án)
    RefId UNIQUEIDENTIFIER NOT NULL, Nam INT NULL, Thang INT NULL, ThaoTac VARCHAR(10) NOT NULL,   -- THEM · SUA · XOA · PHUCHOI
    SnapCu NVARCHAR(MAX) NULL, SnapMoi NVARCHAR(MAX) NULL, LyDo NVARCHAR(500) NULL,
    Nguoi NVARCHAR(100) NULL, Ngay DATETIME NOT NULL DEFAULT GETDATE(), DaPhucHoi BIT NOT NULL DEFAULT 0, NguoiPhucHoi NVARCHAR(100) NULL, NgayPhucHoi DATETIME NULL);
GO
/* dự án đoán theo chữ (ghi chú / nơi làm việc / tên file) → DUAN_QUANLYDUAN.Id */
CREATE OR ALTER FUNCTION dbo.fn_HR_THOIVU_DoanDuAn (@t NVARCHAR(1000)) RETURNS UNIQUEIDENTIFIER
AS
BEGIN
    DECLARE @s NVARCHAR(1000) = LOWER(ISNULL(@t, N''));
    DECLARE @ma NVARCHAR(50) =
        /* [02/12 b] người dùng duyệt: TUDN = Tỉnh ủy Đồng Nai (26.shtudn); DULT = Đảng ủy Long Thành; SH AG = Số hóa SNV An Giang */
        CASE WHEN @s LIKE N'%long h_i%' OR @s LIKE N'%dulh%' THEN N'26.clshlonghai'
             WHEN @s LIKE N'%đhđn%' OR @s LIKE N'%dhdn%' OR @s LIKE N'%đh đồng nai%' OR @s LIKE N'%đại học đồng nai%' OR @s LIKE N'%dh dong nai%' THEN N'26.cly.dhdn'
             WHEN @s LIKE N'%tudn%' OR @s LIKE N'%tu đn%' OR @s LIKE N'%tỉnh ủy đồng nai%' OR @s LIKE N'%dong na%' OR @s LIKE N'%đồng nai%' THEN N'26.shtudn'
             WHEN @s LIKE N'%dult%' OR @s LIKE N'%long thanh%' OR @s LIKE N'%long thành%' THEN N'CL_DU_longthanh'
             WHEN @s LIKE N'%snv an giang%' OR @s LIKE N'%shag%' OR @s LIKE N'%sh ag%' OR @s LIKE N'%snv ag%' THEN N'SH-SNVAG-2025-2026'
             WHEN @s LIKE N'%thống nhất%' OR @s LIKE N'%thong nhat%' THEN N'26.cly.thongnhat'
             WHEN @s LIKE N'%nhơn trạch%' OR @s LIKE N'%nhon trach%' THEN N'26.clynhontrach'
             WHEN @s LIKE N'%thuận giao%' OR @s LIKE N'%thuan giao%' THEN N'26.clshdutg'
             WHEN @s LIKE N'%lái thiêu%' OR @s LIKE N'%lai thieu%' OR @s LIKE N'%laithieu%' THEN N'IB2600446273'
             WHEN @s LIKE N'%bình hưng hòa%' OR @s LIKE N'%binh hung hoa%' OR @s LIKE N'%bhh%' THEN N'26.clsh.bhh'
             WHEN @s LIKE N'%hòa hội%' OR @s LIKE N'%hoa hoi%' THEN N'26.clsh.hoahoi' END;
    RETURN (SELECT TOP 1 Id FROM dbo.DUAN_QUANLYDUAN WHERE MaDuAn = @ma AND ISNULL(IsDeleted, 0) = 0);
END
GO
/* tên so khớp: bỏ dấu (collation AI) + đ→d + gộp khoảng trắng — danh sách chuyển khoản ghi IN HOA KHÔNG DẤU */
CREATE OR ALTER FUNCTION dbo.fn_HR_THOIVU_TenKhop (@t NVARCHAR(200)) RETURNS NVARCHAR(200)
AS
BEGIN
    DECLARE @s NVARCHAR(200) = LOWER(LTRIM(RTRIM(REPLACE(REPLACE(ISNULL(@t, N''), N'đ', N'd'), N'Đ', N'd'))));
    WHILE CHARINDEX(N'  ', @s) > 0 SET @s = REPLACE(@s, N'  ', N' ');
    RETURN @s COLLATE Latin1_General_CI_AI;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_THOIVU_ChiTra
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @HD VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')),
            @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @Ghi BIT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.Ghi') AS BIT), 0),
            @LyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.LyDo'))), N''), @Lan UNIQUEIDENTIFIER = NEWID();
    /* [02/12 c] LSDONG {Id}: lịch sử 1 dòng (từng lần: trường đổi, bản trước / sau) — chỉ đọc */
    IF @HD = 'LSDONG'
    BEGIN
        SELECT (SELECT LichSu = JSON_QUERY(ISNULL((SELECT l.Id, l.LanId, l.ThaoTac, l.Truong, l.LyDo, l.Nguoi, Ngay = CONVERT(VARCHAR(16), l.Ngay, 120), l.DaPhucHoi, l.SnapCu, l.SnapMoi
                       FROM dbo.HR_THOIVU_CHITRA_LS l WHERE l.Bang = 'TV' AND l.RefId = TRY_CAST(JSON_VALUE(@ThamSo, '$.Id') AS UNIQUEIDENTIFIER) ORDER BY l.Id DESC FOR JSON PATH), '[]'))
               FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    /* [02/12 c] PHUCHOI_O {Id, Truong, LsId, Lay: cu|moi|goc}: phục hồi MỘT ô về giá trị của lần lịch sử đã chọn (cu = trước lần đó, moi = sau lần đó, goc = lúc tạo dòng)
       → ghi như một lần sửa (lưu vết, hoàn tác được); tháng đã khoá thì bị chặn như sửa thường */
    IF @HD = 'PHUCHOI_O'
    BEGIN
        DECLARE @OId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.Id') AS UNIQUEIDENTIFIER), @OTr NVARCHAR(50) = JSON_VALUE(@ThamSo, '$.Truong'),
                @OLs BIGINT = TRY_CAST(JSON_VALUE(@ThamSo, '$.LsId') AS BIGINT), @OLay VARCHAR(5) = ISNULL(JSON_VALUE(@ThamSo, '$.Lay'), 'cu'), @OSnap NVARCHAR(MAX);
        IF @OTr IS NULL OR @OTr NOT IN (N'HoTen', N'DuAnId', N'CCCD', N'SoTaiKhoan', N'NganHang', N'NoiDung', N'DonVi', N'SoLuong', N'DonGia', N'ThanhTien', N'DaTamUng', N'ThueTncn', N'NgayChi', N'GhiChu', N'TepId')
            THROW 51409, N'Trường này không phục hồi được.', 1;
        IF @OLay = 'goc'
            SELECT TOP 1 @OSnap = CASE WHEN ThaoTac = 'THEM' THEN SnapMoi ELSE SnapCu END FROM dbo.HR_THOIVU_CHITRA_LS WHERE Bang = 'TV' AND RefId = @OId AND ThaoTac IN ('THEM', 'SUA') ORDER BY Id;
        ELSE
            SELECT @OSnap = CASE WHEN @OLay = 'moi' THEN SnapMoi ELSE SnapCu END FROM dbo.HR_THOIVU_CHITRA_LS WHERE Id = @OLs AND RefId = @OId AND Bang = 'TV';
        IF @OSnap IS NULL THROW 51410, N'Không thấy bản lịch sử để phục hồi.', 1;
        DECLARE @OVal NVARCHAR(MAX) = JSON_VALUE(@OSnap, '$.' + @OTr);
        SET @LyDo = ISNULL(@LyDo, CASE @OLay WHEN 'goc' THEN N'Trả ô về giá trị gốc' ELSE N'Phục hồi ô theo lần lịch sử' END);
        SET @ThamSo = N'{"HanhDong":"LUU","Id":"' + CAST(@OId AS NVARCHAR(36)) + N'","' + @OTr + N'":' + CASE WHEN @OVal IS NULL THEN N'null' ELSE N'"' + STRING_ESCAPE(@OVal, 'json') + N'"' END + N'}';
        SET @HD = 'LUU';
    END
    /* [02/12 d] DIDOI {Dong:[{Id, DuAnId}], LyDo}: di dời dòng chi trả sang dự án (từng dòng / cả nhóm / theo gợi ý).
       Chỉ đổi PHÂN LOẠI dự án, không đổi tiền → làm được cả tháng đã chi (giống KẾ THỪA), mỗi dòng ghi lịch sử SUA (Truong DuAnId), phục hồi theo lần / theo ô. */
    IF @HD = 'DIDOI'
    BEGIN
        DECLARE @Dd TABLE (Id UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, Cu NVARCHAR(MAX));
        INSERT @Dd (Id, DuAnId) SELECT TRY_CAST(JSON_VALUE(j.value, '$.Id') AS UNIQUEIDENTIFIER), TRY_CAST(JSON_VALUE(j.value, '$.DuAnId') AS UNIQUEIDENTIFIER) FROM OPENJSON(@ThamSo, '$.Dong') j;
        DELETE d FROM @Dd d WHERE d.Id IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA t WHERE t.Id = d.Id AND t.IsDeleted = 0 AND ISNULL(t.DuAnId, '00000000-0000-0000-0000-000000000000') <> ISNULL(d.DuAnId, '00000000-0000-0000-0000-000000000000'));
        IF EXISTS (SELECT 1 FROM @Dd d WHERE d.DuAnId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN a WHERE a.Id = d.DuAnId AND ISNULL(a.IsDeleted, 0) = 0)) THROW 51411, N'Dự án đích không tồn tại.', 1;
        UPDATE d SET Cu = (SELECT t.* FROM dbo.HR_THOIVU_CHITRA t WHERE t.Id = d.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) FROM @Dd d;
        BEGIN TRAN;
        UPDATE t SET DuAnId = d.DuAnId, ChiPhiId = NULL, NguoiSua = @Nguoi, NgaySua = GETDATE() FROM dbo.HR_THOIVU_CHITRA t JOIN @Dd d ON d.Id = t.Id;
        UPDATE t SET ChiPhiId = (SELECT TOP 1 c.Id FROM dbo.DUAN_CHIPHI_TUCHI c WHERE c.DuAnId = t.DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND YEAR(c.NgayChi) = t.Nam AND MONTH(c.NgayChi) = t.Thang
                                         AND (c.GhiChu IN (N'import-drive', N'thoivu-chitra') OR c.NoiDungChi LIKE N'%CTV%' OR c.NoiDungChi LIKE N'%thời vụ%') ORDER BY c.NgayTao)
        FROM dbo.HR_THOIVU_CHITRA t JOIN @Dd d ON d.Id = t.Id;
        INSERT dbo.HR_THOIVU_CHITRA_LS (LanId, Bang, RefId, Nam, Thang, ThaoTac, SnapCu, SnapMoi, LyDo, Nguoi, Truong)
        SELECT @Lan, 'TV', t.Id, t.Nam, t.Thang, 'SUA', d.Cu, (SELECT t2.* FROM dbo.HR_THOIVU_CHITRA t2 WHERE t2.Id = t.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), ISNULL(@LyDo, N'Di dời sang dự án'), @Nguoi, N'DuAnId'
        FROM dbo.HR_THOIVU_CHITRA t JOIN @Dd d ON d.Id = t.Id;
        COMMIT;
        SET @HD = 'DS';
    END
    DECLARE @Khoa BIT = CASE WHEN @Nam IS NOT NULL AND @Thang IS NOT NULL AND (dbo.fn_HR_LUONG_KhoaChiTra(@Nam, @Thang) = 1 OR dbo.fn_HR_LUONG_DaDuyet(@Nam, @Thang) = 1) THEN 1 ELSE 0 END;
    -- tháng đã duyệt / đã chi: khoá sửa / xoá / đồng bộ chi phí; KẾ THỪA vẫn được (chỉ liên kết, không đổi tiền); IMPORT chi tiết lịch sử chỉ ceo
    /* [02/12 f] DONGBO_CP chỉ đổi chi phí dự án (không đổi tiền lương đã chi) → ceo làm được cả tháng đã chi (người dùng duyệt «Ghi luôn T1–T10») */
    IF @Khoa = 1 AND (@HD IN ('LUU', 'XOA') OR (@HD = 'DONGBO_CP' AND LOWER(ISNULL(@Nguoi, N'')) <> N'ceo') OR (@HD = 'IMPORT' AND @Ghi = 1 AND LOWER(ISNULL(@Nguoi, N'')) <> N'ceo'))
        THROW 51401, N'Tháng đã duyệt / đã chi trả — số liệu thời vụ đã khoá (gửi đề nghị mở khoá để sửa; ceo được import chi tiết lịch sử).', 1;

    /* ---------- LUU: thêm / sửa 1 dòng (nhập trực tiếp trên sheet) ---------- */
    IF @HD = 'LUU'
    BEGIN
        DECLARE @Id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.Id') AS UNIQUEIDENTIFIER), @Cu NVARCHAR(MAX);
        DECLARE @Ten NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.HoTen'))), N'');
        DECLARE @Keys TABLE (k NVARCHAR(100)); INSERT @Keys SELECT [key] FROM OPENJSON(@ThamSo);   -- trường có trong tham số (SQL Server < 2022: không có JSON_PATH_EXISTS)
        IF @Id IS NULL AND @Ten IS NULL THROW 51402, N'Nhập họ tên người nhận.', 1;
        IF @Id IS NOT NULL SELECT @Cu = (SELECT t.* FROM dbo.HR_THOIVU_CHITRA t WHERE t.Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        IF @Id IS NOT NULL AND @Cu IS NULL THROW 51403, N'Không thấy dòng.', 1;
        BEGIN TRAN;
        IF @Id IS NULL
        BEGIN
            SET @Id = NEWID();
            INSERT dbo.HR_THOIVU_CHITRA (Id, Nam, Thang, HoTen, Nguon, NguoiTao) VALUES (@Id, @Nam, @Thang, @Ten, ISNULL(JSON_VALUE(@ThamSo, '$.Nguon'), N'nhap'), @Nguoi);
        END
        -- chỉ cập nhật trường có trong tham số (ô sửa trên sheet)
        UPDATE t SET
            HoTen = CASE WHEN JSON_VALUE(@ThamSo, '$.HoTen') IS NOT NULL THEN JSON_VALUE(@ThamSo, '$.HoTen') ELSE t.HoTen END,
            DuAnId = CASE WHEN EXISTS (SELECT 1 FROM @Keys WHERE k = N'DuAnId') THEN TRY_CAST(JSON_VALUE(@ThamSo, '$.DuAnId') AS UNIQUEIDENTIFIER) ELSE t.DuAnId END,
            NhanSuId = CASE WHEN EXISTS (SELECT 1 FROM @Keys WHERE k = N'NhanSuId') THEN TRY_CAST(JSON_VALUE(@ThamSo, '$.NhanSuId') AS UNIQUEIDENTIFIER) ELSE t.NhanSuId END,
            CCCD = CASE WHEN EXISTS (SELECT 1 FROM @Keys WHERE k = N'CCCD') THEN NULLIF(JSON_VALUE(@ThamSo, '$.CCCD'), N'') ELSE t.CCCD END,
            SoTaiKhoan = CASE WHEN EXISTS (SELECT 1 FROM @Keys WHERE k = N'SoTaiKhoan') THEN NULLIF(JSON_VALUE(@ThamSo, '$.SoTaiKhoan'), N'') ELSE t.SoTaiKhoan END,
            NganHang = CASE WHEN EXISTS (SELECT 1 FROM @Keys WHERE k = N'NganHang') THEN NULLIF(JSON_VALUE(@ThamSo, '$.NganHang'), N'') ELSE t.NganHang END,
            NoiDung = CASE WHEN EXISTS (SELECT 1 FROM @Keys WHERE k = N'NoiDung') THEN NULLIF(JSON_VALUE(@ThamSo, '$.NoiDung'), N'') ELSE t.NoiDung END,
            DonVi = CASE WHEN EXISTS (SELECT 1 FROM @Keys WHERE k = N'DonVi') THEN NULLIF(JSON_VALUE(@ThamSo, '$.DonVi'), N'') ELSE t.DonVi END,
            SoLuong = CASE WHEN EXISTS (SELECT 1 FROM @Keys WHERE k = N'SoLuong') THEN TRY_CAST(JSON_VALUE(@ThamSo, '$.SoLuong') AS DECIMAL(18,3)) ELSE t.SoLuong END,
            DonGia = CASE WHEN EXISTS (SELECT 1 FROM @Keys WHERE k = N'DonGia') THEN TRY_CAST(JSON_VALUE(@ThamSo, '$.DonGia') AS DECIMAL(18,2)) ELSE t.DonGia END,
            ThanhTien = CASE WHEN EXISTS (SELECT 1 FROM @Keys WHERE k = N'ThanhTien') THEN ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.ThanhTien') AS DECIMAL(18,2)), 0) ELSE t.ThanhTien END,
            DaTamUng = CASE WHEN EXISTS (SELECT 1 FROM @Keys WHERE k = N'DaTamUng') THEN ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.DaTamUng') AS DECIMAL(18,2)), 0) ELSE t.DaTamUng END,
            ThueTncn = CASE WHEN EXISTS (SELECT 1 FROM @Keys WHERE k = N'ThueTncn') THEN ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.ThueTncn') AS DECIMAL(18,2)), 0) ELSE t.ThueTncn END,
            NgayChi = CASE WHEN EXISTS (SELECT 1 FROM @Keys WHERE k = N'NgayChi') THEN TRY_CAST(JSON_VALUE(@ThamSo, '$.NgayChi') AS DATE) ELSE t.NgayChi END,
            GhiChu = CASE WHEN EXISTS (SELECT 1 FROM @Keys WHERE k = N'GhiChu') THEN NULLIF(JSON_VALUE(@ThamSo, '$.GhiChu'), N'') ELSE t.GhiChu END,
            TepId = CASE WHEN EXISTS (SELECT 1 FROM @Keys WHERE k = N'TepId') THEN TRY_CAST(JSON_VALUE(@ThamSo, '$.TepId') AS UNIQUEIDENTIFIER) ELSE t.TepId END,
            NguoiSua = @Nguoi, NgaySua = GETDATE()
        FROM dbo.HR_THOIVU_CHITRA t WHERE t.Id = @Id;
        -- thành tiền tự tính khi có SL × ĐG và không nhập thành tiền
        UPDATE dbo.HR_THOIVU_CHITRA SET ThanhTien = ROUND(SoLuong * DonGia, 0)
        WHERE Id = @Id AND SoLuong IS NOT NULL AND DonGia IS NOT NULL AND NOT EXISTS (SELECT 1 FROM @Keys WHERE k = N'ThanhTien') AND (EXISTS (SELECT 1 FROM @Keys WHERE k = N'SoLuong') OR EXISTS (SELECT 1 FROM @Keys WHERE k = N'DonGia'));
        -- liên kết chi phí dự án của dự án·tháng (nếu có)
        UPDATE t SET ChiPhiId = (SELECT TOP 1 c.Id FROM dbo.DUAN_CHIPHI_TUCHI c WHERE c.DuAnId = t.DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND YEAR(c.NgayChi) = t.Nam AND MONTH(c.NgayChi) = t.Thang
                                         AND (c.GhiChu IN (N'import-drive', N'thoivu-chitra') OR c.NoiDungChi LIKE N'%CTV%' OR c.NoiDungChi LIKE N'%thời vụ%') ORDER BY c.NgayTao)
        FROM dbo.HR_THOIVU_CHITRA t WHERE t.Id = @Id;
        INSERT dbo.HR_THOIVU_CHITRA_LS (LanId, Bang, RefId, Nam, Thang, ThaoTac, SnapCu, SnapMoi, LyDo, Nguoi, Truong)
        SELECT @Lan, 'TV', @Id, t.Nam, t.Thang, CASE WHEN @Cu IS NULL THEN 'THEM' ELSE 'SUA' END, @Cu, (SELECT t2.* FROM dbo.HR_THOIVU_CHITRA t2 WHERE t2.Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @Nguoi,
               (SELECT STRING_AGG(k, N',') FROM @Keys WHERE k NOT IN (N'HanhDong', N'Id', N'Nam', N'Thang', N'LyDo', N'Nguon'))
        FROM dbo.HR_THOIVU_CHITRA t WHERE t.Id = @Id;
        COMMIT;
        SELECT @Nam = Nam, @Thang = Thang FROM dbo.HR_THOIVU_CHITRA WHERE Id = @Id;
        SET @HD = 'DS';
    END

    /* ---------- XOA (mềm) ---------- */
    IF @HD = 'XOA'
    BEGIN
        DECLARE @Xid UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.Id') AS UNIQUEIDENTIFIER);
        IF NOT EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA WHERE Id = @Xid AND IsDeleted = 0) THROW 51403, N'Không thấy dòng.', 1;
        BEGIN TRAN;
        INSERT dbo.HR_THOIVU_CHITRA_LS (LanId, Bang, RefId, Nam, Thang, ThaoTac, SnapCu, LyDo, Nguoi)
        SELECT @Lan, 'TV', t.Id, t.Nam, t.Thang, 'XOA', (SELECT t2.* FROM dbo.HR_THOIVU_CHITRA t2 WHERE t2.Id = t.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @Nguoi FROM dbo.HR_THOIVU_CHITRA t WHERE t.Id = @Xid;
        UPDATE dbo.HR_THOIVU_CHITRA SET IsDeleted = 1, NguoiSua = @Nguoi, NgaySua = GETDATE() WHERE Id = @Xid;
        COMMIT;
        SET @HD = 'DS';
    END

    /* ---------- PHUCHOI theo lần (dòng chi trả + chi phí dự án) ---------- */
    IF @HD = 'PHUCHOI'
    BEGIN
        DECLARE @PL UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.LanId') AS UNIQUEIDENTIFIER);
        IF NOT EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA_LS WHERE LanId = @PL AND DaPhucHoi = 0) THROW 51404, N'Lần thay đổi không có hoặc đã phục hồi.', 1;
        IF EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA_LS l WHERE l.LanId = @PL AND (dbo.fn_HR_LUONG_KhoaChiTra(l.Nam, l.Thang) = 1 OR dbo.fn_HR_LUONG_DaDuyet(l.Nam, l.Thang) = 1))
           AND NOT (LOWER(ISNULL(@Nguoi, N'')) = N'ceo' AND NOT EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA_LS l2 WHERE l2.LanId = @PL AND l2.Bang <> 'CP'))   -- ceo phục hồi lần chỉ đổi chi phí dự án
            THROW 51401, N'Tháng đã duyệt / đã chi trả — không phục hồi được.', 1;
        BEGIN TRAN;
        -- dòng chi trả: THEM → xoá mềm; SUA/XOA → trả bản cũ
        UPDATE t SET IsDeleted = 1, NguoiSua = @Nguoi, NgaySua = GETDATE()
        FROM dbo.HR_THOIVU_CHITRA t JOIN dbo.HR_THOIVU_CHITRA_LS l ON l.RefId = t.Id AND l.Bang = 'TV' WHERE l.LanId = @PL AND l.ThaoTac = 'THEM';
        UPDATE t SET DuAnId = TRY_CAST(JSON_VALUE(l.SnapCu, '$.DuAnId') AS UNIQUEIDENTIFIER), ChiPhiId = TRY_CAST(JSON_VALUE(l.SnapCu, '$.ChiPhiId') AS UNIQUEIDENTIFIER),
                     NhanSuId = TRY_CAST(JSON_VALUE(l.SnapCu, '$.NhanSuId') AS UNIQUEIDENTIFIER), HoTen = JSON_VALUE(l.SnapCu, '$.HoTen'), CCCD = JSON_VALUE(l.SnapCu, '$.CCCD'),
                     SoTaiKhoan = JSON_VALUE(l.SnapCu, '$.SoTaiKhoan'), NganHang = JSON_VALUE(l.SnapCu, '$.NganHang'), TepId = TRY_CAST(JSON_VALUE(l.SnapCu, '$.TepId') AS UNIQUEIDENTIFIER), NoiDung = JSON_VALUE(l.SnapCu, '$.NoiDung'), DonVi = JSON_VALUE(l.SnapCu, '$.DonVi'),
                     SoLuong = TRY_CAST(JSON_VALUE(l.SnapCu, '$.SoLuong') AS DECIMAL(18,3)), DonGia = TRY_CAST(JSON_VALUE(l.SnapCu, '$.DonGia') AS DECIMAL(18,2)),
                     ThanhTien = ISNULL(TRY_CAST(JSON_VALUE(l.SnapCu, '$.ThanhTien') AS DECIMAL(18,2)), 0), DaTamUng = ISNULL(TRY_CAST(JSON_VALUE(l.SnapCu, '$.DaTamUng') AS DECIMAL(18,2)), 0),
                     ThueTncn = ISNULL(TRY_CAST(JSON_VALUE(l.SnapCu, '$.ThueTncn') AS DECIMAL(18,2)), 0), NgayChi = TRY_CAST(JSON_VALUE(l.SnapCu, '$.NgayChi') AS DATE),
                     GhiChu = JSON_VALUE(l.SnapCu, '$.GhiChu'), IsDeleted = 0, NguoiSua = @Nguoi, NgaySua = GETDATE()
        FROM dbo.HR_THOIVU_CHITRA t JOIN dbo.HR_THOIVU_CHITRA_LS l ON l.RefId = t.Id AND l.Bang = 'TV' WHERE l.LanId = @PL AND l.ThaoTac IN ('SUA', 'XOA');
        -- chi phí dự án: THEM → xoá mềm; SUA → trả số tiền / nội dung cũ
        UPDATE c SET IsDeleted = 1, NguoiXoa = @Nguoi, NgayXoa = GETDATE(), NguoiSua = ISNULL(@Nguoi, c.NguoiSua), NgaySua = GETDATE()
        FROM dbo.DUAN_CHIPHI_TUCHI c JOIN dbo.HR_THOIVU_CHITRA_LS l ON l.RefId = c.Id AND l.Bang = 'CP' WHERE l.LanId = @PL AND l.ThaoTac = 'THEM';
        UPDATE c SET SoTien = TRY_CAST(JSON_VALUE(l.SnapCu, '$.SoTien') AS FLOAT), NoiDungChi = JSON_VALUE(l.SnapCu, '$.NoiDungChi'), GhiChu = JSON_VALUE(l.SnapCu, '$.GhiChu'), NguoiSua = @Nguoi, NgaySua = GETDATE()
        FROM dbo.DUAN_CHIPHI_TUCHI c JOIN dbo.HR_THOIVU_CHITRA_LS l ON l.RefId = c.Id AND l.Bang = 'CP' WHERE l.LanId = @PL AND l.ThaoTac = 'SUA';
        UPDATE c SET IsDeleted = 0, NguoiSua = @Nguoi, NgaySua = GETDATE()   -- [02/12 f] chi phí bị gộp (xoá mềm) → trả lại
        FROM dbo.DUAN_CHIPHI_TUCHI c JOIN dbo.HR_THOIVU_CHITRA_LS l ON l.RefId = c.Id AND l.Bang = 'CP' WHERE l.LanId = @PL AND l.ThaoTac = 'XOA';
        UPDATE n SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @Nguoi
        FROM dbo.THONGTINNHANSU n JOIN dbo.HR_THOIVU_CHITRA_LS l ON l.RefId = n.Id AND l.Bang = 'NS' WHERE l.LanId = @PL AND l.ThaoTac = 'THEM'
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA t WHERE t.NhanSuId = n.Id AND t.IsDeleted = 0);
        UPDATE d SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @Nguoi
        FROM dbo.HR_NHANSU_DOTLAMVIEC d JOIN dbo.HR_THOIVU_CHITRA_LS l ON l.RefId = d.NhanSuId AND l.Bang = 'NS' WHERE l.LanId = @PL AND l.ThaoTac = 'THEM' AND d.Nguon = N'thoivu'
          AND EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n WHERE n.Id = d.NhanSuId AND n.IsDeleted = 1);
        UPDATE dbo.HR_THOIVU_CHITRA_LS SET DaPhucHoi = 1, NguoiPhucHoi = @Nguoi, NgayPhucHoi = GETDATE() WHERE LanId = @PL;
        COMMIT;
        SELECT TOP 1 @Nam = ISNULL(@Nam, Nam), @Thang = ISNULL(@Thang, Thang) FROM dbo.HR_THOIVU_CHITRA_LS WHERE LanId = @PL;
        SET @HD = 'DS';
    END

    /* ---------- IMPORT {Dong:[{HoTen, MaDuAn|DuAn, NoiDung, DonVi, SoLuong, DonGia, ThanhTien, DaTamUng, ThueTncn, SoTaiKhoan, NganHang, CCCD, NgayChi, GhiChu}], Nguon, Ghi} ---------- */
    IF @HD = 'IMPORT'
    BEGIN
        DECLARE @Nguon NVARCHAR(200) = ISNULL(NULLIF(JSON_VALUE(@ThamSo, '$.Nguon'), N''), N'import');
        /* tệp minh chứng chung của lần nhập: TepId hoặc DriveId (đã có trong danh mục chứng từ) */
        DECLARE @TepMd UNIQUEIDENTIFIER = COALESCE(TRY_CAST(JSON_VALUE(@ThamSo, '$.TepId') AS UNIQUEIDENTIFIER),
                (SELECT TOP 1 Id FROM dbo.HR_LUONG_TEPCHITRA WHERE IsDeleted = 0 AND DriveId = NULLIF(JSON_VALUE(@ThamSo, '$.DriveId'), N'')));
        DECLARE @I TABLE (Stt INT, HoTen NVARCHAR(200), DuAnTxt NVARCHAR(300), NoiDung NVARCHAR(500), DonVi NVARCHAR(30), SoLuong DECIMAL(18,3), DonGia DECIMAL(18,2), ThanhTien DECIMAL(18,2),
                          DaTamUng DECIMAL(18,2), ThueTncn DECIMAL(18,2), SoTaiKhoan NVARCHAR(50), NganHang NVARCHAR(150), CCCD NVARCHAR(30), NgayChi DATE, GhiChu NVARCHAR(1000),
                          DuAnId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, TrangThai NVARCHAR(30), TepId UNIQUEIDENTIFIER, DriveId NVARCHAR(100));
        INSERT @I (Stt, HoTen, DuAnTxt, NoiDung, DonVi, SoLuong, DonGia, ThanhTien, DaTamUng, ThueTncn, SoTaiKhoan, NganHang, CCCD, NgayChi, GhiChu, TepId, DriveId)
        SELECT CAST(j.[key] AS INT) + 1, LTRIM(RTRIM(JSON_VALUE(j.value, '$.HoTen'))), COALESCE(JSON_VALUE(j.value, '$.MaDuAn'), JSON_VALUE(j.value, '$.DuAn')), JSON_VALUE(j.value, '$.NoiDung'), JSON_VALUE(j.value, '$.DonVi'),
               TRY_CAST(JSON_VALUE(j.value, '$.SoLuong') AS DECIMAL(18,3)), TRY_CAST(JSON_VALUE(j.value, '$.DonGia') AS DECIMAL(18,2)), TRY_CAST(JSON_VALUE(j.value, '$.ThanhTien') AS DECIMAL(18,2)),
               ISNULL(TRY_CAST(JSON_VALUE(j.value, '$.DaTamUng') AS DECIMAL(18,2)), 0), ISNULL(TRY_CAST(JSON_VALUE(j.value, '$.ThueTncn') AS DECIMAL(18,2)), 0),
               NULLIF(JSON_VALUE(j.value, '$.SoTaiKhoan'), N''), NULLIF(JSON_VALUE(j.value, '$.NganHang'), N''), NULLIF(JSON_VALUE(j.value, '$.CCCD'), N''), TRY_CAST(JSON_VALUE(j.value, '$.NgayChi') AS DATE), JSON_VALUE(j.value, '$.GhiChu'),
               TRY_CAST(JSON_VALUE(j.value, '$.TepId') AS UNIQUEIDENTIFIER), NULLIF(JSON_VALUE(j.value, '$.DriveId'), N'')
        FROM OPENJSON(@ThamSo, '$.Dong') j;
        UPDATE i SET TepId = COALESCE(i.TepId, (SELECT TOP 1 f.Id FROM dbo.HR_LUONG_TEPCHITRA f WHERE f.IsDeleted = 0 AND f.DriveId = i.DriveId), @TepMd) FROM @I i;
        UPDATE @I SET SoTaiKhoan = REPLACE(REPLACE(SoTaiKhoan, N' ', N''), N'.', N'') WHERE SoTaiKhoan IS NOT NULL;
        UPDATE @I SET ThanhTien = ROUND(SoLuong * DonGia, 0) WHERE ThanhTien IS NULL AND SoLuong IS NOT NULL AND DonGia IS NOT NULL;
        UPDATE i SET DuAnId = COALESCE((SELECT TOP 1 d.Id FROM dbo.DUAN_QUANLYDUAN d WHERE ISNULL(d.IsDeleted, 0) = 0 AND (d.MaDuAn = i.DuAnTxt OR d.TenDuAn = i.DuAnTxt)), dbo.fn_HR_THOIVU_DoanDuAn(CONCAT(i.DuAnTxt, N' ', i.NoiDung, N' ', i.GhiChu))) FROM @I i;
        UPDATE i SET NhanSuId = COALESCE((SELECT TOP 1 n.Id FROM dbo.THONGTINNHANSU n WHERE ISNULL(n.IsDeleted, 0) = 0 AND i.CCCD IS NOT NULL AND n.CCCD = i.CCCD),
                                         (SELECT TOP 1 n.Id FROM dbo.THONGTINNHANSU n WHERE ISNULL(n.IsDeleted, 0) = 0 AND i.SoTaiKhoan IS NOT NULL AND LEN(i.SoTaiKhoan) >= 6 AND REPLACE(n.SoTaiKhoan, N' ', N'') = i.SoTaiKhoan
                                          ORDER BY CASE WHEN n.LoaiNhanVienId = 9 THEN 0 ELSE 1 END),
                                         (SELECT TOP 1 n.Id FROM dbo.THONGTINNHANSU n WHERE ISNULL(n.IsDeleted, 0) = 0 AND dbo.fn_HR_THOIVU_TenKhop(n.HoTen) COLLATE Latin1_General_CI_AI = dbo.fn_HR_THOIVU_TenKhop(i.HoTen) COLLATE Latin1_General_CI_AI
                                          ORDER BY CASE WHEN n.LoaiNhanVienId = 9 THEN 0 ELSE 1 END)) FROM @I i;
        UPDATE i SET TrangThai = CASE WHEN ISNULL(i.HoTen, N'') = N'' THEN N'LỖI: thiếu họ tên' WHEN ISNULL(i.ThanhTien, 0) = 0 THEN N'LỖI: thiếu thành tiền'
                                      WHEN EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA t WHERE t.IsDeleted = 0 AND t.Nam = @Nam AND t.Thang = @Thang AND dbo.fn_HR_THOIVU_TenKhop(t.HoTen) COLLATE Latin1_General_CI_AI = dbo.fn_HR_THOIVU_TenKhop(i.HoTen) COLLATE Latin1_General_CI_AI AND ISNULL(t.DuAnId, '00000000-0000-0000-0000-000000000000') = ISNULL(i.DuAnId, '00000000-0000-0000-0000-000000000000') AND t.ThanhTien = i.ThanhTien) THEN N'TRÙNG (bỏ qua)'
                                      WHEN i.SoTaiKhoan IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA t WHERE t.IsDeleted = 0 AND t.Nam = @Nam AND t.Thang = @Thang AND t.SoTaiKhoan = i.SoTaiKhoan AND t.ThanhTien = i.ThanhTien) THEN N'TRÙNG (bỏ qua)'
                                      WHEN i.DuAnId IS NULL THEN N'MỚI (chưa rõ dự án)' ELSE N'MỚI' END FROM @I i;
        IF @Ghi = 1
        BEGIN
            DECLARE @Moi TABLE (Id UNIQUEIDENTIFIER);
            BEGIN TRAN;
            /* [02/12] người chưa có hồ sơ → TẠO hồ sơ nhân sự loại THỜI VỤ (9), mã TV-xxx, nguồn ghi ở NguoiTao «thoivu:<nguồn>», đợt làm việc trong tháng */
            DECLARE @NsMoi TABLE (Ten NVARCHAR(200), CCCD NVARCHAR(30), SoTaiKhoan NVARCHAR(50), NganHang NVARCHAR(150), DonViId UNIQUEIDENTIFIER, Id UNIQUEIDENTIFIER, Stt INT);
            INSERT @NsMoi (Ten, CCCD, SoTaiKhoan, NganHang, DonViId, Id, Stt)
            SELECT x.HoTen, x.CCCD, x.SoTaiKhoan, x.NganHang, x.DonViId, NEWID(), ROW_NUMBER() OVER (ORDER BY x.HoTen)
            FROM (SELECT HoTen = MIN(i.HoTen), CCCD = MAX(i.CCCD), SoTaiKhoan = MAX(i.SoTaiKhoan), NganHang = MAX(i.NganHang),
                         DonViId = MAX(CAST(d.DonViId AS NVARCHAR(36)))
                  FROM @I i LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = i.DuAnId WHERE i.TrangThai LIKE N'MỚI%' AND i.NhanSuId IS NULL GROUP BY dbo.fn_HR_THOIVU_TenKhop(i.HoTen)) x;
            DECLARE @SoTV INT = ISNULL((SELECT MAX(TRY_CAST(SUBSTRING(MaNhanSu, 4, 10) AS INT)) FROM dbo.THONGTINNHANSU WHERE MaNhanSu LIKE N'TV-%'), 0);
            DECLARE @DvMd UNIQUEIDENTIFIER = (SELECT TOP 1 DonViId FROM dbo.THONGTINNHANSU WHERE LoaiNhanVienId = 9 AND DonViId IS NOT NULL GROUP BY DonViId ORDER BY COUNT(*) DESC);
            INSERT dbo.THONGTINNHANSU (Id, MaNhanSu, HoTen, CCCD, SoTaiKhoan, NganHang, ChuTaiKhoan, LoaiNhanVienId, IsChamCong, DonViId, NgayVaoCty, NgayTao, NguoiTao, IsActived, IsDeleted)
            SELECT m.Id, N'TV-' + RIGHT('000' + CAST(@SoTV + m.Stt AS VARCHAR(6)), 3), m.Ten, m.CCCD, m.SoTaiKhoan, m.NganHang, CASE WHEN m.SoTaiKhoan IS NOT NULL THEN m.Ten END, 9, 0,
                   COALESCE(TRY_CAST(m.DonViId AS UNIQUEIDENTIFIER), @DvMd), DATEFROMPARTS(@Nam, @Thang, 1), GETDATE(), LEFT(N'thoivu:' + @Nguon, 100), 1, 0
            FROM @NsMoi m;
            INSERT dbo.HR_NHANSU_DOTLAMVIEC (Id, NhanSuId, TuNgay, DenNgay, LoaiNhanVienId, GhiChu, Nguon, IsDeleted, NgayTao, NguoiTao, DonViId)
            SELECT NEWID(), m.Id, DATEFROMPARTS(@Nam, @Thang, 1), EOMONTH(DATEFROMPARTS(@Nam, @Thang, 1)), 9, N'Thời vụ tháng ' + CAST(@Thang AS VARCHAR(2)) + N'/' + CAST(@Nam AS VARCHAR(4)), N'thoivu', 0, GETDATE(), @Nguoi,
                   COALESCE(TRY_CAST(m.DonViId AS UNIQUEIDENTIFIER), @DvMd)
            FROM @NsMoi m;
            INSERT dbo.HR_THOIVU_CHITRA_LS (LanId, Bang, RefId, Nam, Thang, ThaoTac, SnapMoi, LyDo, Nguoi)
            SELECT @Lan, 'NS', m.Id, @Nam, @Thang, 'THEM', (SELECT n.Id, n.MaNhanSu, n.HoTen, n.LoaiNhanVienId, n.NguoiTao FROM dbo.THONGTINNHANSU n WHERE n.Id = m.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   N'Tạo hồ sơ thời vụ từ ' + @Nguon, @Nguoi FROM @NsMoi m;
            UPDATE i SET NhanSuId = m.Id FROM @I i JOIN @NsMoi m ON dbo.fn_HR_THOIVU_TenKhop(m.Ten) = dbo.fn_HR_THOIVU_TenKhop(i.HoTen) WHERE i.NhanSuId IS NULL AND i.TrangThai LIKE N'MỚI%';
            INSERT dbo.HR_THOIVU_CHITRA (Nam, Thang, DuAnId, NhanSuId, HoTen, CCCD, SoTaiKhoan, NganHang, NoiDung, DonVi, SoLuong, DonGia, ThanhTien, DaTamUng, ThueTncn, NgayChi, Nguon, GhiChu, ThuTu, NguoiTao, TepId)
            OUTPUT inserted.Id INTO @Moi
            SELECT @Nam, @Thang, i.DuAnId, i.NhanSuId, i.HoTen, i.CCCD, i.SoTaiKhoan, i.NganHang, i.NoiDung, i.DonVi, i.SoLuong, i.DonGia, i.ThanhTien, i.DaTamUng, i.ThueTncn, i.NgayChi, @Nguon, i.GhiChu, i.Stt, @Nguoi, i.TepId
            FROM @I i WHERE i.TrangThai LIKE N'MỚI%';
            UPDATE t SET ChiPhiId = (SELECT TOP 1 c.Id FROM dbo.DUAN_CHIPHI_TUCHI c WHERE c.DuAnId = t.DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND YEAR(c.NgayChi) = t.Nam AND MONTH(c.NgayChi) = t.Thang
                                             AND (c.GhiChu IN (N'import-drive', N'thoivu-chitra') OR c.NoiDungChi LIKE N'%CTV%' OR c.NoiDungChi LIKE N'%thời vụ%') ORDER BY c.NgayTao)
            FROM dbo.HR_THOIVU_CHITRA t JOIN @Moi m ON m.Id = t.Id;
            INSERT dbo.HR_THOIVU_CHITRA_LS (LanId, Bang, RefId, Nam, Thang, ThaoTac, SnapMoi, LyDo, Nguoi)
            SELECT @Lan, 'TV', t.Id, t.Nam, t.Thang, 'THEM', (SELECT t2.* FROM dbo.HR_THOIVU_CHITRA t2 WHERE t2.Id = t.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), ISNULL(@LyDo, N'Import ' + @Nguon), @Nguoi
            FROM dbo.HR_THOIVU_CHITRA t JOIN @Moi m ON m.Id = t.Id;
            COMMIT;
        END
        SELECT (SELECT Nam = @Nam, Thang = @Thang, Ghi = @Ghi, LanId = CASE WHEN @Ghi = 1 THEN @Lan END,
            SoMoi = (SELECT COUNT(*) FROM @I WHERE TrangThai LIKE N'MỚI%'),
            SoHoSoMoi = (SELECT COUNT(DISTINCT dbo.fn_HR_THOIVU_TenKhop(HoTen)) FROM @I WHERE TrangThai LIKE N'MỚI%' AND NhanSuId IS NULL), SoTrung = (SELECT COUNT(*) FROM @I WHERE TrangThai LIKE N'TRÙNG%'), SoLoi = (SELECT COUNT(*) FROM @I WHERE TrangThai LIKE N'LỖI%'),
            Dong = JSON_QUERY(ISNULL((SELECT i.Stt, i.HoTen, i.DuAnTxt, MaDuAn = d.MaDuAn, i.NoiDung, i.SoLuong, i.DonGia, i.ThanhTien, i.DaTamUng, CoHoSo = CAST(CASE WHEN i.NhanSuId IS NULL THEN 0 ELSE 1 END AS BIT), i.TrangThai, i.SoTaiKhoan, TenTep = f.TenFile
                                       FROM @I i LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = i.DuAnId LEFT JOIN dbo.HR_LUONG_TEPCHITRA f ON f.Id = i.TepId ORDER BY i.Stt FOR JSON PATH), '[]'))
          FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- KETHUA: dòng lương khoán thời vụ (loại 9) đã có → dòng chi trả (liên kết KhoanId, không đổi tiền nguồn) ---------- */
    IF @HD = 'KETHUA'
    BEGIN
        DECLARE @K TABLE (KhoanId UNIQUEIDENTIFIER, Nam INT, Thang INT, NhanSuId UNIQUEIDENTIFIER, HoTen NVARCHAR(200), ThanhTien DECIMAL(18,2), ThucNhan DECIMAL(18,2), GhiChu NVARCHAR(1000),
                          NguoiTao NVARCHAR(100), DuAnId UNIQUEIDENTIFIER, TrangThai NVARCHAR(60));
        INSERT @K (KhoanId, Nam, Thang, NhanSuId, HoTen, ThanhTien, ThucNhan, GhiChu, NguoiTao, DuAnId)
        SELECT k.Id, k.Nam, k.Thang, k.NhanSuId, n.HoTen, ISNULL(k.ThanhTien, 0) + ISNULL(k.NgayNghiTangThem, 0), k.TongThucLanh, k.GhiChu, k.NguoiTao, dbo.fn_HR_THOIVU_DoanDuAn(k.GhiChu)
        FROM dbo.HR_LUONGKHOAN_THANG k JOIN dbo.THONGTINNHANSU n ON n.Id = k.NhanSuId
        WHERE ISNULL(k.IsDeleted, 0) = 0 AND (@Nam IS NULL OR k.Nam = @Nam) AND (@Thang IS NULL OR k.Thang = @Thang)
          AND COALESCE(k.LoaiNhanVienId, n.LoaiNhanVienId) = 9 AND ISNULL(k.TongThucLanh, 0) <> 0;
        UPDATE k SET TrangThai = CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA t WHERE t.KhoanId = k.KhoanId AND t.IsDeleted = 0) THEN N'ĐÃ CÓ (bỏ qua)'
                                      WHEN k.NguoiTao = N'system' OR k.GhiChu LIKE N'Tự phát sinh theo mức khoán%' THEN N'NGHI VẤN: job tự chép tháng trước — không kế thừa'
                                      WHEN k.DuAnId IS NULL THEN N'KẾ THỪA (chưa rõ dự án)' ELSE N'KẾ THỪA' END FROM @K k;
        IF @Ghi = 1
        BEGIN
            DECLARE @KM TABLE (Id UNIQUEIDENTIFIER);
            BEGIN TRAN;
            INSERT dbo.HR_THOIVU_CHITRA (Nam, Thang, DuAnId, KhoanId, NhanSuId, HoTen, NoiDung, ThanhTien, DaTamUng, Nguon, GhiChu, NguoiTao)
            OUTPUT inserted.Id INTO @KM
            SELECT k.Nam, k.Thang, k.DuAnId, k.KhoanId, k.NhanSuId, k.HoTen, k.GhiChu, k.ThanhTien, k.ThanhTien - ISNULL(k.ThucNhan, k.ThanhTien), N'ke-thua-lk', N'Kế thừa lương khoán thời vụ đã lưu', @Nguoi
            FROM @K k WHERE k.TrangThai LIKE N'KẾ THỪA%';
            UPDATE t SET ChiPhiId = (SELECT TOP 1 c.Id FROM dbo.DUAN_CHIPHI_TUCHI c WHERE c.DuAnId = t.DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND YEAR(c.NgayChi) = t.Nam AND MONTH(c.NgayChi) = t.Thang
                                             AND (c.GhiChu IN (N'import-drive', N'thoivu-chitra') OR c.NoiDungChi LIKE N'%CTV%' OR c.NoiDungChi LIKE N'%thời vụ%') ORDER BY c.NgayTao)
            FROM dbo.HR_THOIVU_CHITRA t JOIN @KM m ON m.Id = t.Id;
            INSERT dbo.HR_THOIVU_CHITRA_LS (LanId, Bang, RefId, Nam, Thang, ThaoTac, SnapMoi, LyDo, Nguoi)
            SELECT @Lan, 'TV', t.Id, t.Nam, t.Thang, 'THEM', (SELECT t2.* FROM dbo.HR_THOIVU_CHITRA t2 WHERE t2.Id = t.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), ISNULL(@LyDo, N'Kế thừa lương khoán thời vụ'), @Nguoi
            FROM dbo.HR_THOIVU_CHITRA t JOIN @KM m ON m.Id = t.Id;
            COMMIT;
        END
        SELECT (SELECT Ghi = @Ghi, LanId = CASE WHEN @Ghi = 1 THEN @Lan END,
            TongHop = JSON_QUERY(ISNULL((SELECT k.Thang, k.TrangThai, SoDong = COUNT(*), Tien = SUM(k.ThanhTien) FROM @K k GROUP BY k.Thang, k.TrangThai ORDER BY k.Thang, k.TrangThai FOR JSON PATH), '[]')),
            Dong = JSON_QUERY(ISNULL((SELECT k.Thang, k.HoTen, MaDuAn = d.MaDuAn, k.ThanhTien, k.ThucNhan, GhiChu = LEFT(k.GhiChu, 120), k.TrangThai FROM @K k LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = k.DuAnId ORDER BY k.Thang, k.HoTen FOR JSON PATH), '[]'))
          FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- DONGBO_CP {DuAnId}: chi phí dự án của dự án·tháng = tổng chi tiết thời vụ (sửa dòng liên kết / tạo mới), lưu vết ---------- */
    IF @HD = 'DONGBO_CP'
    BEGIN
        DECLARE @Da UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.DuAnId') AS UNIQUEIDENTIFIER), @Tong DECIMAL(18,2), @Cp UNIQUEIDENTIFIER, @CpCu NVARCHAR(MAX);
        IF @Da IS NULL THROW 51405, N'Chọn dự án.', 1;
        /* [02/12 f] KHÔNG tính khoản chuyển gộp lớn (≥ 60 tr — trưởng nhóm / tạm ứng đợt) vào chi phí dự án */
        SELECT @Tong = SUM(ThanhTien) FROM dbo.HR_THOIVU_CHITRA WHERE IsDeleted = 0 AND Nam = @Nam AND Thang = @Thang AND DuAnId = @Da AND ThanhTien < 60000000;
        IF ISNULL(@Tong, 0) = 0 THROW 51406, N'Dự án chưa có dòng chi trả thời vụ trong tháng.', 1;
        SELECT TOP 1 @Cp = c.Id FROM dbo.DUAN_CHIPHI_TUCHI c WHERE c.DuAnId = @Da AND ISNULL(c.IsDeleted, 0) = 0 AND YEAR(c.NgayChi) = @Nam AND MONTH(c.NgayChi) = @Thang
            AND (c.Id IN (SELECT t.ChiPhiId FROM dbo.HR_THOIVU_CHITRA t WHERE t.IsDeleted = 0 AND t.DuAnId = @Da AND t.Nam = @Nam AND t.Thang = @Thang) OR c.GhiChu IN (N'import-drive', N'thoivu-chitra')) ORDER BY c.NgayTao;
        BEGIN TRAN;
        IF @Cp IS NULL
        BEGIN
            SET @Cp = NEWID();
            INSERT dbo.DUAN_CHIPHI_TUCHI (Id, DuAnId, NguoiChiId, HinhThucThanhToan, NgayChi, SoTien, NoiDungChi, GhiChu, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted, DonViId)
            SELECT @Cp, @Da, ISNULL((SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @Nguoi), '00000000-0000-0000-0000-000000000000'), 2, EOMONTH(DATEFROMPARTS(@Nam, @Thang, 1)), @Tong, N'Tiền công thời vụ T' + RIGHT('0' + CAST(@Thang AS VARCHAR(2)), 2) + N'/' + CAST(@Nam AS VARCHAR(4)) + N' (tổng hợp sheet Thời vụ)',
                   N'thoivu-chitra', GETDATE(), ISNULL(@Nguoi, N'thoivu'), GETDATE(), ISNULL(@Nguoi, N'thoivu'), 1, 0, d.DonViId FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @Da;
            INSERT dbo.HR_THOIVU_CHITRA_LS (LanId, Bang, RefId, Nam, Thang, ThaoTac, SnapMoi, LyDo, Nguoi)
            SELECT @Lan, 'CP', @Cp, @Nam, @Thang, 'THEM', (SELECT c.* FROM dbo.DUAN_CHIPHI_TUCHI c WHERE c.Id = @Cp FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), ISNULL(@LyDo, N'Tạo chi phí dự án theo tổng chi tiết thời vụ'), @Nguoi;
        END
        ELSE
        BEGIN
            SELECT @CpCu = (SELECT c.* FROM dbo.DUAN_CHIPHI_TUCHI c WHERE c.Id = @Cp FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            UPDATE dbo.DUAN_CHIPHI_TUCHI SET SoTien = @Tong, NguoiSua = @Nguoi, NgaySua = GETDATE() WHERE Id = @Cp;
            INSERT dbo.HR_THOIVU_CHITRA_LS (LanId, Bang, RefId, Nam, Thang, ThaoTac, SnapCu, SnapMoi, LyDo, Nguoi)
            SELECT @Lan, 'CP', @Cp, @Nam, @Thang, 'SUA', @CpCu, (SELECT c.* FROM dbo.DUAN_CHIPHI_TUCHI c WHERE c.Id = @Cp FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), ISNULL(@LyDo, N'Đồng bộ chi phí dự án = tổng chi tiết thời vụ'), @Nguoi;
        END
        /* dòng chi phí CTV khác của cùng dự án·tháng (import Drive / thời vụ) → xoá mềm, tránh cộng trùng (lịch sử, phục hồi được) */
        INSERT dbo.HR_THOIVU_CHITRA_LS (LanId, Bang, RefId, Nam, Thang, ThaoTac, SnapCu, LyDo, Nguoi)
        SELECT @Lan, 'CP', c.Id, @Nam, @Thang, 'XOA', (SELECT c2.* FROM dbo.DUAN_CHIPHI_TUCHI c2 WHERE c2.Id = c.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), N'Gộp vào dòng chi phí đồng bộ theo chi tiết thời vụ', @Nguoi
        FROM dbo.DUAN_CHIPHI_TUCHI c WHERE c.DuAnId = @Da AND c.Id <> @Cp AND ISNULL(c.IsDeleted, 0) = 0 AND YEAR(c.NgayChi) = @Nam AND MONTH(c.NgayChi) = @Thang AND c.GhiChu IN (N'import-drive', N'thoivu-chitra');
        UPDATE c SET IsDeleted = 1, NguoiSua = @Nguoi, NgaySua = GETDATE() FROM dbo.DUAN_CHIPHI_TUCHI c
        WHERE c.DuAnId = @Da AND c.Id <> @Cp AND ISNULL(c.IsDeleted, 0) = 0 AND YEAR(c.NgayChi) = @Nam AND MONTH(c.NgayChi) = @Thang AND c.GhiChu IN (N'import-drive', N'thoivu-chitra');
        UPDATE dbo.HR_THOIVU_CHITRA SET ChiPhiId = @Cp WHERE IsDeleted = 0 AND Nam = @Nam AND Thang = @Thang AND DuAnId = @Da;
        COMMIT;
        SET @HD = 'DS';
    END

    IF @HD NOT IN ('DS', 'LS') THROW 51407, N'Thao tác không hợp lệ.', 1;
    /* ---------- DS: dòng chi trả tháng + đối chiếu theo dự án + danh mục dự án ---------- */
    /* [02/12 e] CaNam=1: mọi tháng của năm (gom theo dự án, mỗi dòng có Thang); DemThang: số dòng · tổng tiền · số dự án từng tháng (dải lọc T1–T12) */
    DECLARE @CaNam BIT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.CaNam') AS BIT), 0);
    SELECT (SELECT Nam = @Nam, Thang = @Thang, Khoa = @Khoa, CaNam = @CaNam,
        DemThang = JSON_QUERY(ISNULL((SELECT t.Thang, SoDong = COUNT(*), Tien = SUM(t.ThanhTien), SoDuAn = COUNT(DISTINCT t.DuAnId), ChuaDuAn = SUM(CASE WHEN t.DuAnId IS NULL THEN 1 ELSE 0 END),
                                             DaChi = MAX(CASE WHEN dbo.fn_HR_LUONG_KhoaChiTra(t.Nam, t.Thang) = 1 THEN 1 ELSE 0 END)
                                      FROM dbo.HR_THOIVU_CHITRA t WHERE t.IsDeleted = 0 AND t.Nam = @Nam GROUP BY t.Nam, t.Thang ORDER BY t.Thang FOR JSON PATH), '[]')),
        Dong = JSON_QUERY(ISNULL((SELECT t.Id, t.Thang, t.DuAnId, MaDuAn = d.MaDuAn, TenDuAn = d.TenDuAn, t.ChiPhiId, t.KhoanId, t.NhanSuId, MaNhanSu = n.MaNhanSu, LoaiNS = n.LoaiNhanVienId, t.HoTen, t.CCCD, t.SoTaiKhoan, t.NganHang,
                                         t.NoiDung, t.DonVi, t.SoLuong, t.DonGia, t.ThanhTien, t.DaTamUng, t.ThueTncn, t.ThucNhan, NgayChi = CONVERT(VARCHAR(10), t.NgayChi, 23), t.Nguon, t.GhiChu,
                                         t.TepId, TenTep = f.TenFile, TepDriveId = f.DriveId, TepKieu = f.KieuTep,
                                         GoiYDuAnId = gy.DuAnId, GoiYMaDuAn = gy.MaDuAn, GoiYLyDo = gy.LyDo,
                                         Goc = CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA_LS l2 WHERE l2.RefId = t.Id AND l2.Bang = 'TV' AND l2.ThaoTac = 'SUA')
                                                    THEN (SELECT TOP 1 CASE WHEN l3.ThaoTac = 'THEM' THEN l3.SnapMoi ELSE l3.SnapCu END FROM dbo.HR_THOIVU_CHITRA_LS l3 WHERE l3.RefId = t.Id AND l3.Bang = 'TV' AND l3.ThaoTac IN ('THEM', 'SUA') ORDER BY l3.Id) END,
                                         SoLanSua = (SELECT COUNT(*) FROM dbo.HR_THOIVU_CHITRA_LS l WHERE l.RefId = t.Id AND l.Bang = 'TV' AND l.ThaoTac = 'SUA')
                                  FROM dbo.HR_THOIVU_CHITRA t LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = t.DuAnId LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
                                       LEFT JOIN dbo.HR_LUONG_TEPCHITRA f ON f.Id = t.TepId
                                       /* [02/12 d] GỢI Ý dự án cho dòng chưa gán: (1) theo chữ trong nội dung / ghi chú / tên tệp / thư mục; (2) cùng người (hồ sơ / số tài khoản) đã được chi ở dự án nào nhiều nhất trong năm */
                                       OUTER APPLY (SELECT TOP 1 x.DuAnId, a.MaDuAn, x.LyDo FROM (
                                                SELECT DuAnId = dbo.fn_HR_THOIVU_DoanDuAn(CONCAT(t.NoiDung, N' ', t.GhiChu, N' ', f.TenFile, N' ', f.ThuMuc)), LyDo = N'theo nội dung / ghi chú / tệp', Uu = 1, So = 0
                                                UNION ALL
                                                SELECT q.DuAnId, N'cùng người đã chi ở dự án này ' + CAST(COUNT(*) AS NVARCHAR(10)) + N' lần trong năm', 2, COUNT(*)
                                                FROM dbo.HR_THOIVU_CHITRA q WHERE q.IsDeleted = 0 AND q.Nam = t.Nam AND q.DuAnId IS NOT NULL AND q.Id <> t.Id
                                                  AND ((t.NhanSuId IS NOT NULL AND q.NhanSuId = t.NhanSuId) OR (t.SoTaiKhoan IS NOT NULL AND q.SoTaiKhoan = t.SoTaiKhoan))
                                                GROUP BY q.DuAnId) x JOIN dbo.DUAN_QUANLYDUAN a ON a.Id = x.DuAnId
                                              WHERE t.DuAnId IS NULL AND x.DuAnId IS NOT NULL ORDER BY x.Uu, x.So DESC) gy
                                  WHERE t.IsDeleted = 0 AND t.Nam = @Nam AND (t.Thang = @Thang OR @CaNam = 1) ORDER BY d.MaDuAn, t.Thang, ISNULL(t.ThuTu, 9999), t.HoTen FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')),
        DoiChieu = JSON_QUERY(ISNULL((
            SELECT x.DuAnId, MaDuAn = d.MaDuAn, TenDuAn = d.TenDuAn, x.ChiTiet, x.SoNguoi, ChiPhi = cp.Tien, ChiPhiSoDong = cp.SoDong, LuongKhoan9 = lk.Tien,
                   Lech = CAST(ISNULL(x.ChiTiet, 0) - ISNULL(cp.Tien, 0) AS DECIMAL(18,2))
            FROM (SELECT DuAnId = ISNULL(t.DuAnId, '00000000-0000-0000-0000-000000000000'), ChiTiet = SUM(CASE WHEN t.ThanhTien < 60000000 THEN t.ThanhTien ELSE 0 END), SoNguoi = COUNT(*) FROM dbo.HR_THOIVU_CHITRA t WHERE t.IsDeleted = 0 AND t.Nam = @Nam AND t.Thang = @Thang GROUP BY ISNULL(t.DuAnId, '00000000-0000-0000-0000-000000000000')
                  UNION
                  SELECT c.DuAnId, NULL, NULL FROM dbo.DUAN_CHIPHI_TUCHI c WHERE ISNULL(c.IsDeleted, 0) = 0 AND YEAR(c.NgayChi) = @Nam AND MONTH(c.NgayChi) = @Thang AND c.GhiChu IN (N'import-drive', N'thoivu-chitra')
                    AND NOT EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA t WHERE t.IsDeleted = 0 AND t.Nam = @Nam AND t.Thang = @Thang AND t.DuAnId = c.DuAnId)) x
            LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.DuAnId
            OUTER APPLY (SELECT Tien = SUM(c.SoTien), SoDong = COUNT(*) FROM dbo.DUAN_CHIPHI_TUCHI c WHERE c.DuAnId = x.DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND YEAR(c.NgayChi) = @Nam AND MONTH(c.NgayChi) = @Thang AND c.GhiChu IN (N'import-drive', N'thoivu-chitra')) cp
            OUTER APPLY (SELECT Tien = SUM(t.ThanhTien) FROM dbo.HR_THOIVU_CHITRA t WHERE t.IsDeleted = 0 AND t.Nam = @Nam AND t.Thang = @Thang AND ISNULL(t.DuAnId, '00000000-0000-0000-0000-000000000000') = x.DuAnId AND t.KhoanId IS NOT NULL) lk
            ORDER BY d.MaDuAn FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')),
        DuAn = JSON_QUERY(ISNULL((SELECT d.Id, d.MaDuAn, d.TenDuAn FROM dbo.DUAN_QUANLYDUAN d WHERE ISNULL(d.IsDeleted, 0) = 0 AND (d.MaDuAn LIKE N'26.%' OR d.MaDuAn LIKE N'IB26%' OR EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA t WHERE t.DuAnId = d.Id)) ORDER BY d.MaDuAn FOR JSON PATH), '[]')),
        LichSu = JSON_QUERY(ISNULL((SELECT TOP 200 l.LanId, l.Bang, l.RefId, l.ThaoTac, l.LyDo, l.Nguoi, Ngay = CONVERT(VARCHAR(16), l.Ngay, 120), l.DaPhucHoi,
                                           HoTen = COALESCE(JSON_VALUE(l.SnapMoi, '$.HoTen'), JSON_VALUE(l.SnapCu, '$.HoTen'), JSON_VALUE(l.SnapMoi, '$.NoiDungChi')),
                                           TienCu = COALESCE(JSON_VALUE(l.SnapCu, '$.ThanhTien'), JSON_VALUE(l.SnapCu, '$.SoTien')), TienMoi = COALESCE(JSON_VALUE(l.SnapMoi, '$.ThanhTien'), JSON_VALUE(l.SnapMoi, '$.SoTien'))
                                    FROM dbo.HR_THOIVU_CHITRA_LS l WHERE @HD = 'LS' AND l.Nam = @Nam AND l.Thang = @Thang ORDER BY l.Id DESC FOR JSON PATH), '[]'))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_THOIVU_ChiTra_Doc @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @HD VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS'));
    IF @HD NOT IN ('DS', 'LS', 'LSDONG') AND NOT (@HD IN ('IMPORT', 'KETHUA') AND ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.Ghi') AS BIT), 0) = 0)
        THROW 51408, N'Thao tác ghi phải qua quyền sửa.', 1;
    EXEC dbo.sp_HR_THOIVU_ChiTra @ThamSo, @Nguoi;
END
GO
