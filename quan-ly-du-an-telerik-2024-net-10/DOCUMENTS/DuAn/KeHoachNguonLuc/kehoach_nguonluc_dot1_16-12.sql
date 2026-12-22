/* 16/12/2026 — Màn «Kế hoạch thực hiện dự án» (/KeHoachChiPhi/ThucHien) — Đợt 1: bản nháp, 3 tab, tính tiền, lưu.
   Đặc tả DOCUMENTS/DuAn/DacTa_KeHoachThucHien_DuAn_16-12.md · phương án DeXuat_KeHoachThucHien_DuAn_16-12.md.
   CHỈ THÊM bảng / hàm / thủ tục mới; KHÔNG sửa đối tượng cũ. Tệp này KHÔNG ghi vào kế hoạch chi phí đang dùng (việc đó ở kehoach_nguonluc_dot2_16-12.sql, chỉ khi DUYỆT).
   Idempotent. Phục hồi: kehoach_nguonluc_dot1_phuchoi_16-12.sql. Trạng thái: DEV ✓ 16/12 (cài → phục hồi → cài lại đều được) · PROD CHƯA chạy. */
SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON;
GO
IF OBJECT_ID('dbo.DUAN_KHNL_BAN') IS NULL
CREATE TABLE dbo.DUAN_KHNL_BAN (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_KHNL_BAN PRIMARY KEY,
    DuAnId UNIQUEIDENTIFIER NOT NULL,
    PhienBan INT NOT NULL,
    TrangThai TINYINT NOT NULL CONSTRAINT CK_DUAN_KHNL_BAN_TT CHECK (TrangThai BETWEEN 0 AND 4),  -- 0 Nháp · 1 Chờ duyệt · 2 Yêu cầu điều chỉnh · 3 Đã duyệt · 4 Điều chỉnh kế hoạch
    TuNgay DATE NULL, DenNgay DATE NULL,
    KeHoachId UNIQUEIDENTIFIER NULL,          -- kế hoạch chi phí đang dùng mà bản này chép từ đó
    NguonNgaySua DATETIME NULL,               -- NgaySua của kế hoạch nguồn lúc chép → biết màn cũ có sửa sau đó không
    LyDo NVARCHAR(1000) NULL,
    NguoiTao NVARCHAR(256) NOT NULL, NgayTao DATETIME NOT NULL CONSTRAINT DF_DUAN_KHNL_BAN_NT DEFAULT GETDATE(),
    NguoiSua NVARCHAR(256) NULL, NgaySua DATETIME NULL,
    NguoiTrinh NVARCHAR(256) NULL, NgayTrinh DATETIME NULL, NguoiDuyet NVARCHAR(256) NULL, NgayDuyet DATETIME NULL,
    IsDeleted BIT NOT NULL CONSTRAINT DF_DUAN_KHNL_BAN_XOA DEFAULT 0, NguoiXoa NVARCHAR(256) NULL, NgayXoa DATETIME NULL,
    RowVer ROWVERSION NOT NULL);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_DUAN_KHNL_BAN_PB') CREATE UNIQUE INDEX UX_DUAN_KHNL_BAN_PB ON dbo.DUAN_KHNL_BAN (DuAnId, PhienBan) WHERE IsDeleted = 0;
GO
IF OBJECT_ID('dbo.DUAN_KHNL_DONG') IS NULL
CREATE TABLE dbo.DUAN_KHNL_DONG (
    BanId UNIQUEIDENTIFIER NOT NULL, DongId UNIQUEIDENTIFIER NOT NULL,     -- DongId giữ nguyên qua các phiên bản = Id dòng DUAN_KEHOACH_CHIPHI_CHITIET
    CONSTRAINT PK_DUAN_KHNL_DONG PRIMARY KEY (BanId, DongId),
    ThuTu INT NOT NULL, Tab TINYINT NOT NULL CONSTRAINT CK_DUAN_KHNL_DONG_TAB CHECK (Tab BETWEEN 1 AND 3),   -- 1 Nhân sự · 2 Máy móc · 3 Chi phí khác
    CongViecId UNIQUEIDENTIFIER NULL, Nhom NVARCHAR(200) NULL, NoiDung NVARCHAR(1000) NOT NULL, NhomNS VARCHAR(4) NULL,
    DVT NVARCHAR(100) NULL, KhoiLuong DECIMAL(14,3) NULL, ThoiGian DECIMAL(8,2) NULL, DonViTG NVARCHAR(20) NULL, DonGia DECIMAL(14,2) NULL,
    VAT DECIMAL(5,2) NULL,                    -- chỉ ghi nhận: đơn giá đã gồm VAT, không cộng thêm; tab Nhân sự luôn NULL
    ThanhTien DECIMAL(18,2) NOT NULL, GiuTien BIT NOT NULL CONSTRAINT DF_DUAN_KHNL_DONG_GT DEFAULT 0,   -- 1 = số tiền chép nguyên từ kế hoạch cũ, chưa khớp công thức
    Thue BIT NOT NULL CONSTRAINT DF_DUAN_KHNL_DONG_THUE DEFAULT 0, BenChoThue NVARCHAR(300) NULL, TuNgay DATE NULL, DenNgay DATE NULL, TaiSanId UNIQUEIDENTIFIER NULL,
    GhiChu NVARCHAR(2000) NULL, CanXepLai BIT NOT NULL CONSTRAINT DF_DUAN_KHNL_DONG_CXL DEFAULT 0,
    NguoiSua NVARCHAR(256) NULL, NgaySua DATETIME NULL);
GO
IF COL_LENGTH('dbo.DUAN_KHNL_DONG', 'TaiSanDs') IS NULL   -- người / cấp bậc dự kiến (tab Nhân sự) · JSON [Id tài sản công ty] dự kiến dùng (tab Máy móc)
    ALTER TABLE dbo.DUAN_KHNL_DONG ADD NhanSuId UNIQUEIDENTIFIER NULL, ChucVuId UNIQUEIDENTIFIER NULL, TaiSanDs NVARCHAR(MAX) NULL;
GO
IF OBJECT_ID('dbo.DUAN_KHNL_LS') IS NULL
CREATE TABLE dbo.DUAN_KHNL_LS (
    Id BIGINT IDENTITY NOT NULL CONSTRAINT PK_DUAN_KHNL_LS PRIMARY KEY, DuAnId UNIQUEIDENTIFIER NOT NULL, BanId UNIQUEIDENTIFIER NOT NULL,
    HanhDong VARCHAR(20) NOT NULL, SoDong INT NULL, TongCu DECIMAL(18,2) NULL, TongMoi DECIMAL(18,2) NULL,
    Nguoi NVARCHAR(256) NOT NULL, Ngay DATETIME NOT NULL CONSTRAINT DF_DUAN_KHNL_LS_NGAY DEFAULT GETDATE(), TruocKhi NVARCHAR(MAX) NULL);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_KHNL_LS_DA') CREATE INDEX IX_DUAN_KHNL_LS_DA ON dbo.DUAN_KHNL_LS (DuAnId, Id DESC);
GO
/* Công việc của danh mục chung thuộc tab nào. Không có dòng = tab Nhân sự. KhoaTab = 0: được xếp sang tab khác. */
IF OBJECT_ID('dbo.DM_CONGVIEC_TABKEHOACH') IS NULL
CREATE TABLE dbo.DM_CONGVIEC_TABKEHOACH (CongViecId UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DM_CONGVIEC_TABKEHOACH PRIMARY KEY, Tab TINYINT NOT NULL, KhoaTab BIT NOT NULL, CanXepLai BIT NOT NULL);
GO
INSERT dbo.DM_CONGVIEC_TABKEHOACH (CongViecId, Tab, KhoaTab, CanXepLai)
SELECT cv.Id, CASE WHEN cv.Ma = 'cp-thuethietbi' THEN 2 ELSE 3 END, CASE WHEN cv.Ma IN ('cp-thuenhancong', 'cp-khac', 'cp-quanly') THEN 0 ELSE 1 END, CASE WHEN cv.Ma = 'cp-thuenhancong' THEN 1 ELSE 0 END
FROM dbo.DM_CONGVIEC cv WHERE cv.Ma LIKE 'cp-%' AND NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC_TABKEHOACH t WHERE t.CongViecId = cv.Id);
GO
/* Đơn vị thời gian THAM GIA phép tính (NULL = đơn giá theo sản phẩm / khoán, không nhân thời gian). Bản JS cùng quy tắc: sb-kh-nguonluc.js donViTG() */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_KHNL_DonViTG (@Tab TINYINT, @DVT NVARCHAR(100), @DonViTG NVARCHAR(20)) RETURNS NVARCHAR(20) AS
BEGIN
    DECLARE @d NVARCHAR(100) = LOWER(REPLACE(ISNULL(@DVT, N''), N' ', N''));
    RETURN CASE WHEN @d LIKE N'%/tháng' THEN N'tháng' WHEN @d LIKE N'%/tuần' THEN N'tuần' WHEN @d LIKE N'%/ngày' THEN N'ngày' WHEN @d LIKE N'%/giờ' THEN N'giờ'
                WHEN @Tab IN (2, 3) AND LOWER(@DonViTG) IN (N'tháng', N'tuần', N'ngày', N'giờ') THEN LOWER(@DonViTG) END;
END
GO
/* Thành tiền: khối lượng × (thời gian, chỉ khi đơn giá theo thời gian) × đơn giá; làm tròn đồng. Kiểu chọn để tích không mất số lẻ. */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_KHNL_ThanhTien (@KL DECIMAL(14,3), @TG DECIMAL(8,2), @DG DECIMAL(14,2), @TheoTG BIT) RETURNS DECIMAL(18,2) AS
BEGIN
    RETURN TRY_CAST(ROUND(CAST(ISNULL(@KL, 0) * (CASE WHEN @TheoTG = 1 THEN ISNULL(@TG, 0) ELSE CAST(1 AS DECIMAL(8,2)) END) AS DECIMAL(23,5)) * ISNULL(@DG, 0), 0) AS DECIMAL(18,2));
END
GO
/* Kế hoạch chi phí đang dùng của dự án, đọc sang dạng 3 tab. Chỉ đọc; tiền giữ nguyên. */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_KHNL_TuKeHoachCu (@DuAnId UNIQUEIDENTIFIER) RETURNS TABLE AS RETURN
    WITH kh AS (SELECT TOP 1 Id FROM dbo.DUAN_KEHOACH_CHIPHI WHERE DuAnId = @DuAnId AND ISNULL(IsDeleted, 0) = 0 ORDER BY PhienBan DESC, NgaySua DESC),
    a AS (
        SELECT c.Id DongId, cv.Id CongViecId, cv.Ma, ISNULL(t.Tab, CASE WHEN cv.Id IS NULL THEN 3 ELSE 1 END) Tab,
               CAST(CASE WHEN cv.Id IS NULL OR t.CanXepLai = 1 THEN 1 ELSE 0 END AS BIT) CanXepLai,
               LEFT(COALESCE(CASE WHEN t.Tab = 3 THEN cv.TenGoi END, lo.TenGoi, g.TenGoi, N'Khác'), 200) Nhom,
               LEFT(COALESCE(NULLIF(LTRIM(RTRIM(c.NoiDungChi)), N''), cv.TenGoi, N'(chưa có nội dung)'), 1000) NoiDung,
               LEFT(NULLIF(LTRIM(RTRIM(c.DVT)), N''), 100) DVT, TRY_CAST(COALESCE(c.SoLuong, c.KhoiLuong, c.SoNhanSu) AS DECIMAL(14,3)) KhoiLuong, TRY_CAST(c.ThoiGian AS DECIMAL(8,2)) ThoiGian,
               LOWER(LEFT(NULLIF(LTRIM(RTRIM(c.DonViThoiGian)), N''), 20)) DonViTG, TRY_CAST(c.DonGia AS DECIMAL(14,2)) DonGia,
               CAST(ISNULL(c.ThanhTien, 0) AS DECIMAL(18,2)) ThanhTien, LEFT(c.GhiChu, 2000) GhiChu, c.NgayTao
        FROM kh JOIN dbo.DUAN_KEHOACH_CHIPHI_CHITIET c ON c.KeHoachId = kh.Id AND ISNULL(c.IsDeleted, 0) = 0
        OUTER APPLY (SELECT TOP 1 v.Id, v.Ma, v.TenGoi FROM dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC l JOIN dbo.DM_CONGVIEC v ON v.Id = l.CongViecId WHERE l.DongKeHoachId = c.Id ORDER BY v.Ma) cv
        LEFT JOIN dbo.DM_CONGVIEC_TABKEHOACH t ON t.CongViecId = cv.Id
        OUTER APPLY (SELECT TOP 1 ld.TenGoi FROM dbo.DM_LOAIDUAN_CONGVIEC x JOIN dbo.DM_LOAIDUAN ld ON ld.Id = x.LoaiDuAnId WHERE x.CongViecId = cv.Id
                     ORDER BY CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_LOAIDUAN q WHERE q.DuAnId = @DuAnId AND q.LoaiDuAnId = x.LoaiDuAnId) THEN 0 ELSE 1 END, ld.TenGoi) lo
        LEFT JOIN dbo.DM_CONGVIECTRONGGIAIDOAN g ON g.Id = c.NhomViecId)
    SELECT a.DongId, CAST(ROW_NUMBER() OVER (ORDER BY a.Tab, a.Nhom, a.NgayTao, a.NoiDung, a.DongId) AS INT) ThuTu, CAST(a.Tab AS TINYINT) Tab, a.CongViecId, a.Nhom, a.NoiDung, a.DVT, a.KhoiLuong, a.ThoiGian, tg.V DonViTG, a.DonGia, a.ThanhTien,
           CAST(CASE WHEN dbo.fn_DUAN_KHNL_ThanhTien(a.KhoiLuong, a.ThoiGian, a.DonGia, CASE WHEN tg.V IS NULL THEN 0 ELSE 1 END) = a.ThanhTien THEN 0 ELSE 1 END AS BIT) GiuTien,
           CAST(CASE WHEN a.Ma = 'cp-thuethietbi' THEN 1 ELSE 0 END AS BIT) Thue, a.GhiChu, a.CanXepLai
    FROM a CROSS APPLY (SELECT dbo.fn_DUAN_KHNL_DonViTG(a.Tab, a.DVT, a.DonViTG) V) tg;
GO
/* DOC · LICHSU (đọc) | LAP (lập bản điều chỉnh từ kế hoạch đã duyệt) · LUU · HUY (ghi).
   LUU @iDanhSach = {BanId, RowVer, TuNgay, DenNgay, Dong:[dòng thêm / sửa], Xoa:[DongId]}. Trả một cột Json. */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KeHoachNguonLuc
    @iLenh VARCHAR(20), @iDuAnId UNIQUEIDENTIFIER, @iDanhSach NVARCHAR(MAX) = NULL, @iNguoi NVARCHAR(256) = NULL,
    @iTaiKhoanId UNIQUEIDENTIFIER = NULL, @iChiDuAnDuocPhanCong BIT = 0, @iXemHD BIT = 0
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @lenh VARCHAR(20) = UPPER(ISNULL(@iLenh, 'DOC')), @u NVARCHAR(256) = LEFT(ISNULL(NULLIF(@iNguoi, N''), N'system'), 256);
    IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @iDuAnId AND ISNULL(da.IsDeleted, 0) = 0
           AND (ISNULL(@iChiDuAnDuocPhanCong, 0) = 0 OR da.NguoiChuTriId = @iTaiKhoanId
                OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = da.Id AND ISNULL(p.IsDeleted, 0) = 0 AND p.NhanSuId = @iTaiKhoanId)))
        THROW 52100, N'Không tìm thấy dự án hoặc bạn không được phân công dự án này.', 1;

    IF @lenh = 'LICHSU'
    BEGIN
        SELECT (SELECT TOP 50 l.Id, l.HanhDong, b.PhienBan, l.SoDong, l.TongCu, l.TongMoi, l.Nguoi, CONVERT(VARCHAR(16), l.Ngay, 120) Ngay, CASE WHEN l.HanhDong = 'TRALAI' THEN JSON_VALUE(l.TruocKhi, '$[0].LyDo') END LyDo
                FROM dbo.DUAN_KHNL_LS l LEFT JOIN dbo.DUAN_KHNL_BAN b ON b.Id = l.BanId WHERE l.DuAnId = @iDuAnId ORDER BY l.Id DESC FOR JSON PATH) AS Json;
        RETURN;
    END
    IF @lenh NOT IN ('DOC', 'LAP', 'LUU', 'HUY') THROW 52101, N'Lệnh không hợp lệ.', 1;

    DECLARE @ban UNIQUEIDENTIFIER, @tt TINYINT, @rv VARBINARY(8), @pb INT, @khId UNIQUEIDENTIFIER, @khTT INT, @khPB INT, @khNgay DATETIME, @tongCu DECIMAL(18,2), @soDong INT = 0, @truoc NVARCHAR(MAX), @khoa NVARCHAR(100) = N'KHNL_' + CAST(@iDuAnId AS NVARCHAR(36));

    IF @lenh <> 'DOC'
    BEGIN
        BEGIN TRAN;
        DECLARE @kq INT; EXEC @kq = sp_getapplock @Resource = @khoa, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 15000;
        IF @kq < 0 THROW 52102, N'Kế hoạch đang được người khác lưu, thử lại sau ít giây.', 1;
    END
    SELECT TOP 1 @ban = Id, @tt = TrangThai, @rv = RowVer, @pb = PhienBan FROM dbo.DUAN_KHNL_BAN WHERE DuAnId = @iDuAnId AND IsDeleted = 0 ORDER BY PhienBan DESC;
    SELECT TOP 1 @khId = Id, @khTT = TrangThai, @khPB = PhienBan, @khNgay = NgaySua FROM dbo.DUAN_KEHOACH_CHIPHI WHERE DuAnId = @iDuAnId AND ISNULL(IsDeleted, 0) = 0 ORDER BY PhienBan DESC, NgaySua DESC;

    IF @lenh IN ('LAP', 'LUU')
    BEGIN
        DECLARE @rvGui VARBINARY(8) = CASE WHEN @lenh = 'LUU' THEN TRY_CONVERT(VARBINARY(8), JSON_VALUE(@iDanhSach, '$.RowVer'), 1) END;
        IF @lenh = 'LUU' AND ISNULL(ISJSON(@iDanhSach), 0) <> 1 THROW 52103, N'Dữ liệu lưu không hợp lệ.', 1;
        IF @lenh = 'LUU' AND ((@ban IS NULL AND @rvGui IS NOT NULL) OR (@ban IS NOT NULL AND (@rvGui IS NULL OR @rvGui <> @rv)))
            THROW 52104, N'Kế hoạch vừa được người khác sửa. Phần bạn nhập vẫn còn trên màn; tải lại bản mới rồi nhập tiếp.', 1;
        IF @lenh = 'LUU' AND @ban IS NULL AND @khTT = 2 THROW 52105, N'Kế hoạch đã duyệt không sửa trực tiếp. Bấm «Lập kế hoạch điều chỉnh» trước.', 1;
        IF @lenh = 'LAP' AND @ban IS NOT NULL AND @tt <> 3 THROW 52106, N'Dự án đang có một bản chưa duyệt, sửa tiếp trên bản đó.', 1;
        IF @lenh = 'LUU' AND @tt IN (1, 3) THROW 52107, N'Bản kế hoạch này đang chờ duyệt hoặc đã duyệt, không sửa trực tiếp.', 1;
        IF @ban IS NULL OR @lenh = 'LAP'
        BEGIN
            DECLARE @moi UNIQUEIDENTIFIER = NEWID(), @banCu UNIQUEIDENTIFIER = @ban;
            INSERT dbo.DUAN_KHNL_BAN (Id, DuAnId, PhienBan, TrangThai, TuNgay, DenNgay, KeHoachId, NguonNgaySua, NguoiTao)
            SELECT @moi, @iDuAnId, CASE WHEN @banCu IS NOT NULL THEN @pb + 1 WHEN @khTT = 2 THEN ISNULL(@khPB, 1) + 1 ELSE ISNULL(@khPB, 1) END,
                   CASE WHEN @banCu IS NOT NULL OR @khTT = 2 THEN 4 ELSE 0 END, ISNULL(b.TuNgay, da.ThoiGianBatDau), ISNULL(b.DenNgay, da.ThoiGianKetThuc), @khId, @khNgay, @u
            FROM dbo.DUAN_QUANLYDUAN da LEFT JOIN dbo.DUAN_KHNL_BAN b ON b.Id = @banCu WHERE da.Id = @iDuAnId;
            IF @banCu IS NULL
                INSERT dbo.DUAN_KHNL_DONG (BanId, DongId, ThuTu, Tab, CongViecId, Nhom, NoiDung, DVT, KhoiLuong, ThoiGian, DonViTG, DonGia, ThanhTien, GiuTien, Thue, GhiChu, CanXepLai, NguoiSua, NgaySua)
                SELECT @moi, DongId, ThuTu, Tab, CongViecId, Nhom, NoiDung, DVT, KhoiLuong, ThoiGian, DonViTG, DonGia, ThanhTien, GiuTien, Thue, GhiChu, CanXepLai, @u, GETDATE() FROM dbo.fn_DUAN_KHNL_TuKeHoachCu(@iDuAnId);
            ELSE
                INSERT dbo.DUAN_KHNL_DONG (BanId, DongId, ThuTu, Tab, CongViecId, Nhom, NoiDung, NhomNS, DVT, KhoiLuong, ThoiGian, DonViTG, DonGia, VAT, ThanhTien, GiuTien, Thue, BenChoThue, TuNgay, DenNgay, NhanSuId, ChucVuId, TaiSanDs, GhiChu, CanXepLai, NguoiSua, NgaySua)
                SELECT @moi, DongId, ThuTu, Tab, CongViecId, Nhom, NoiDung, NhomNS, DVT, KhoiLuong, ThoiGian, DonViTG, DonGia, VAT, ThanhTien, GiuTien, Thue, BenChoThue, TuNgay, DenNgay, NhanSuId, ChucVuId, TaiSanDs, GhiChu, CanXepLai, NguoiSua, NgaySua FROM dbo.DUAN_KHNL_DONG WHERE BanId = @banCu;
            -- dòng có thêm trong kế hoạch đang dùng sau khi duyệt (vd chấm công tự thêm việc) cũng đưa vào bản điều chỉnh
            IF @banCu IS NOT NULL
                INSERT dbo.DUAN_KHNL_DONG (BanId, DongId, ThuTu, Tab, CongViecId, Nhom, NoiDung, DVT, KhoiLuong, ThoiGian, DonViTG, DonGia, ThanhTien, GiuTien, Thue, GhiChu, CanXepLai, NguoiSua, NgaySua)
                SELECT @moi, DongId, 5000 + ThuTu, Tab, CongViecId, Nhom, NoiDung, DVT, KhoiLuong, ThoiGian, DonViTG, DonGia, ThanhTien, GiuTien, Thue, GhiChu, CanXepLai, @u, GETDATE()
                FROM dbo.fn_DUAN_KHNL_TuKeHoachCu(@iDuAnId) f WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHNL_DONG o WHERE o.BanId = @moi AND o.DongId = f.DongId);
            SET @ban = @moi;
            INSERT dbo.DUAN_KHNL_LS (DuAnId, BanId, HanhDong, SoDong, TongCu, TongMoi, Nguoi) SELECT @iDuAnId, @ban, 'LAP', COUNT(*), NULL, ISNULL(SUM(ThanhTien), 0), @u FROM dbo.DUAN_KHNL_DONG WHERE BanId = @ban;
        END
    END

    IF @lenh = 'LUU'
    BEGIN
        SELECT @tongCu = ISNULL(SUM(ThanhTien), 0) FROM dbo.DUAN_KHNL_DONG WHERE BanId = @ban;
        SET @truoc = (SELECT * FROM dbo.DUAN_KHNL_DONG WHERE BanId = @ban ORDER BY ThuTu FOR JSON PATH);
        DECLARE @tu DATE = TRY_CONVERT(DATE, JSON_VALUE(@iDanhSach, '$.TuNgay'), 23), @den DATE = TRY_CONVERT(DATE, JSON_VALUE(@iDanhSach, '$.DenNgay'), 23);
        IF @den < @tu THROW 52108, N'Đến ngày phải từ ngày bắt đầu trở đi.', 1;

        SELECT TRY_CAST(x.DongId AS UNIQUEIDENTIFIER) DongId, x.ThuTu, x.Tab, TRY_CAST(NULLIF(x.CongViecId, N'') AS UNIQUEIDENTIFIER) CongViecId, NULLIF(LTRIM(RTRIM(x.Nhom)), N'') Nhom, LTRIM(RTRIM(x.NoiDung)) NoiDung,
               CASE WHEN x.Tab = 1 AND x.NhomNS IN ('NS01', 'NS02', 'NS03', 'NS04') THEN x.NhomNS END NhomNS, NULLIF(LTRIM(RTRIM(x.DVT)), N'') DVT,
               NULLIF(x.KhoiLuong, N'') KL0, NULLIF(x.ThoiGian, N'') TG0, NULLIF(x.DonGia, N'') DG0,
               TRY_CAST(NULLIF(x.KhoiLuong, N'') AS DECIMAL(14,3)) KhoiLuong, TRY_CAST(NULLIF(x.ThoiGian, N'') AS DECIMAL(8,2)) ThoiGian, TRY_CAST(NULLIF(x.DonGia, N'') AS DECIMAL(14,2)) DonGia,
               dbo.fn_DUAN_KHNL_DonViTG(x.Tab, x.DVT, x.DonViTG) DonViTG, CASE WHEN x.Tab > 1 THEN TRY_CAST(NULLIF(x.VAT, N'') AS DECIMAL(5,2)) END VAT,
               CASE WHEN x.Tab = 2 THEN ISNULL(x.Thue, 0) ELSE 0 END Thue, CASE WHEN x.Tab = 2 AND x.Thue = 1 THEN NULLIF(LTRIM(RTRIM(x.BenChoThue)), N'') END BenChoThue,
               TRY_CONVERT(DATE, NULLIF(x.TuNgay, ''), 23) TuNgay, TRY_CONVERT(DATE, NULLIF(x.DenNgay, ''), 23) DenNgay, NULLIF(LTRIM(RTRIM(x.GhiChu)), N'') GhiChu, ISNULL(x.CanXepLai, 0) CanXepLai,
               CASE WHEN x.Tab = 1 THEN TRY_CAST(NULLIF(x.NhanSuId, N'') AS UNIQUEIDENTIFIER) END NhanSuId, CASE WHEN x.Tab = 1 THEN TRY_CAST(NULLIF(x.ChucVuId, N'') AS UNIQUEIDENTIFIER) END ChucVuId,
               CASE WHEN x.Tab = 2 AND ISNULL(x.Thue, 0) = 0 AND ISJSON(x.TaiSanDs) = 1 AND x.TaiSanDs <> N'[]' THEN x.TaiSanDs END TaiSanDs,
               CAST(0 AS DECIMAL(18,2)) ThanhTien, CAST(0 AS BIT) GiuTien
        INTO #d
        FROM OPENJSON(@iDanhSach, '$.Dong') WITH (DongId NVARCHAR(50), ThuTu INT, Tab TINYINT, CongViecId NVARCHAR(50), Nhom NVARCHAR(200), NoiDung NVARCHAR(1000), NhomNS VARCHAR(4), DVT NVARCHAR(100),
             KhoiLuong NVARCHAR(40), ThoiGian NVARCHAR(40), DonGia NVARCHAR(40), DonViTG NVARCHAR(20), VAT NVARCHAR(20), Thue BIT, BenChoThue NVARCHAR(300), TuNgay VARCHAR(10), DenNgay VARCHAR(10), GhiChu NVARCHAR(2000), CanXepLai BIT, NhanSuId NVARCHAR(50), ChucVuId NVARCHAR(50), TaiSanDs NVARCHAR(MAX)) x;
        SELECT DISTINCT TRY_CAST([value] AS UNIQUEIDENTIFIER) DongId INTO #x FROM OPENJSON(@iDanhSach, '$.Xoa');

        DECLARE @loi NVARCHAR(400);
        IF EXISTS (SELECT 1 FROM #d WHERE DongId IS NULL OR Tab IS NULL OR Tab NOT IN (1, 2, 3)) OR EXISTS (SELECT DongId FROM #d GROUP BY DongId HAVING COUNT(*) > 1) OR EXISTS (SELECT 1 FROM #d d JOIN #x x ON x.DongId = d.DongId)
            THROW 52109, N'Danh sách dòng không hợp lệ, tải lại trang rồi thử lại.', 1;
        IF EXISTS (SELECT 1 FROM #d WHERE ISNULL(NoiDung, N'') = N'') THROW 52110, N'Mỗi dòng cần có nội dung.', 1;
        SELECT TOP 1 @loi = N'Dòng «' + LEFT(NoiDung, 80) + N'»: khối lượng, thời gian, đơn giá phải là số không âm và trong giới hạn cho phép.' FROM #d
        WHERE (KL0 IS NOT NULL AND KhoiLuong IS NULL) OR (TG0 IS NOT NULL AND ThoiGian IS NULL) OR (DG0 IS NOT NULL AND DonGia IS NULL) OR KhoiLuong < 0 OR ThoiGian < 0 OR DonGia < 0 OR VAT < 0 OR VAT > 100;
        IF @loi IS NOT NULL THROW 52111, @loi, 1;
        SELECT TOP 1 @loi = N'Dòng «' + LEFT(NoiDung, 80) + N'»: đến ngày phải từ ngày bắt đầu trở đi.' FROM #d WHERE DenNgay < TuNgay;
        IF @loi IS NOT NULL THROW 52112, @loi, 1;
        IF EXISTS (SELECT 1 FROM #d d WHERE d.CongViecId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC v WHERE v.Id = d.CongViecId)) THROW 52113, N'Công việc không còn trong danh mục, chọn lại.', 1;
        SELECT TOP 1 @loi = N'«' + LEFT(d.NoiDung, 80) + N'» thuộc tab ' + CASE ISNULL(t.Tab, 1) WHEN 1 THEN N'Nhân sự' WHEN 2 THEN N'Máy móc' ELSE N'Chi phí khác' END + N', không nhập ở tab khác để tránh tính trùng.'
        FROM #d d LEFT JOIN dbo.DM_CONGVIEC_TABKEHOACH t ON t.CongViecId = d.CongViecId WHERE d.CongViecId IS NOT NULL AND ISNULL(t.KhoaTab, 1) = 1 AND ISNULL(t.Tab, 1) <> d.Tab;
        IF @loi IS NOT NULL THROW 52114, @loi, 1;
        IF EXISTS (SELECT 1 FROM #d d WHERE d.NhanSuId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n WHERE n.Id = d.NhanSuId AND ISNULL(n.IsDeleted, 0) = 0)) THROW 52119, N'Nhân sự đã chọn không còn trong danh mục, chọn lại.', 1;
        IF EXISTS (SELECT 1 FROM #d d CROSS APPLY OPENJSON(d.TaiSanDs) j WHERE d.TaiSanDs IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINTAISAN s WHERE s.Id = TRY_CAST(j.[value] AS UNIQUEIDENTIFIER) AND ISNULL(s.IsDeleted, 0) = 0)
                   -- máy đã chọn ở bản trước mà nay không còn (thanh lý) thì vẫn lưu được, màn cảnh báo
                   AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHNL_DONG o WHERE o.BanId = @ban AND o.DongId = d.DongId AND o.TaiSanDs LIKE N'%' + j.[value] + N'%')) THROW 52120, N'Tài sản đã chọn không còn trong danh mục, chọn lại.', 1;
        -- dòng của dự án khác / phiên bản dự án khác: không nhận
        IF EXISTS (SELECT 1 FROM #d d JOIN dbo.DUAN_KHNL_DONG o ON o.DongId = d.DongId JOIN dbo.DUAN_KHNL_BAN b ON b.Id = o.BanId WHERE b.DuAnId <> @iDuAnId)
           OR EXISTS (SELECT 1 FROM #d d JOIN dbo.DUAN_KEHOACH_CHIPHI_CHITIET o ON o.Id = d.DongId WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.Id = o.KeHoachId AND k.DuAnId = @iDuAnId))
            THROW 52115, N'Có dòng không thuộc dự án này.', 1;

        UPDATE d SET ThanhTien = ISNULL(dbo.fn_DUAN_KHNL_ThanhTien(d.KhoiLuong, d.ThoiGian, d.DonGia, CASE WHEN d.DonViTG IS NULL THEN 0 ELSE 1 END), -1) FROM #d d;
        IF EXISTS (SELECT 1 FROM #d WHERE ThanhTien < 0) THROW 52116, N'Thành tiền vượt giới hạn, kiểm lại khối lượng và đơn giá.', 1;
        -- số chép từ kế hoạch cũ mà không đổi ô tính tiền nào → giữ nguyên số tiền
        UPDATE d SET ThanhTien = o.ThanhTien, GiuTien = 1 FROM #d d JOIN dbo.DUAN_KHNL_DONG o ON o.BanId = @ban AND o.DongId = d.DongId AND o.GiuTien = 1
        WHERE ISNULL(o.KhoiLuong, -1) = ISNULL(d.KhoiLuong, -1) AND ISNULL(o.ThoiGian, -1) = ISNULL(d.ThoiGian, -1) AND ISNULL(o.DonGia, -1) = ISNULL(d.DonGia, -1) AND ISNULL(o.DVT, N'') = ISNULL(d.DVT, N'') AND ISNULL(o.DonViTG, N'') = ISNULL(d.DonViTG, N'');

        DELETE o FROM dbo.DUAN_KHNL_DONG o JOIN #x x ON x.DongId = o.DongId WHERE o.BanId = @ban; SET @soDong += @@ROWCOUNT;
        UPDATE o SET ThuTu = ISNULL(d.ThuTu, o.ThuTu), Tab = d.Tab, CongViecId = d.CongViecId, Nhom = d.Nhom, NoiDung = d.NoiDung, NhomNS = d.NhomNS, DVT = d.DVT, KhoiLuong = d.KhoiLuong, ThoiGian = d.ThoiGian, DonViTG = d.DonViTG, DonGia = d.DonGia,
               VAT = d.VAT, ThanhTien = d.ThanhTien, GiuTien = d.GiuTien, Thue = d.Thue, BenChoThue = d.BenChoThue, TuNgay = d.TuNgay, DenNgay = d.DenNgay, NhanSuId = d.NhanSuId, ChucVuId = d.ChucVuId, TaiSanDs = d.TaiSanDs, GhiChu = d.GhiChu, CanXepLai = d.CanXepLai, NguoiSua = @u, NgaySua = GETDATE()
        FROM dbo.DUAN_KHNL_DONG o JOIN #d d ON d.DongId = o.DongId WHERE o.BanId = @ban; SET @soDong += @@ROWCOUNT;
        INSERT dbo.DUAN_KHNL_DONG (BanId, DongId, ThuTu, Tab, CongViecId, Nhom, NoiDung, NhomNS, DVT, KhoiLuong, ThoiGian, DonViTG, DonGia, VAT, ThanhTien, GiuTien, Thue, BenChoThue, TuNgay, DenNgay, NhanSuId, ChucVuId, TaiSanDs, GhiChu, CanXepLai, NguoiSua, NgaySua)
        SELECT @ban, DongId, ISNULL(ThuTu, 9999), Tab, CongViecId, Nhom, NoiDung, NhomNS, DVT, KhoiLuong, ThoiGian, DonViTG, DonGia, VAT, ThanhTien, 0, Thue, BenChoThue, TuNgay, DenNgay, NhanSuId, ChucVuId, TaiSanDs, GhiChu, CanXepLai, @u, GETDATE()
        FROM #d d WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHNL_DONG o WHERE o.BanId = @ban AND o.DongId = d.DongId); SET @soDong += @@ROWCOUNT;
        -- cùng công việc + cùng nội dung ở hai tab = nhập trùng
        SELECT TOP 1 @loi = N'«' + LEFT(a.NoiDung, 80) + N'» đã lập ở tab khác, không nhập trùng.' FROM dbo.DUAN_KHNL_DONG a JOIN dbo.DUAN_KHNL_DONG b ON b.BanId = a.BanId AND b.Tab < a.Tab AND b.CongViecId = a.CongViecId AND b.NoiDung = a.NoiDung WHERE a.BanId = @ban;
        IF @loi IS NOT NULL THROW 52117, @loi, 1;
        UPDATE dbo.DUAN_KHNL_BAN SET TuNgay = @tu, DenNgay = @den, NguoiSua = @u, NgaySua = GETDATE() WHERE Id = @ban;
        INSERT dbo.DUAN_KHNL_LS (DuAnId, BanId, HanhDong, SoDong, TongCu, TongMoi, Nguoi, TruocKhi) SELECT @iDuAnId, @ban, 'LUU', @soDong, @tongCu, ISNULL(SUM(ThanhTien), 0), @u, @truoc FROM dbo.DUAN_KHNL_DONG WHERE BanId = @ban;
    END
    IF @lenh = 'HUY'
    BEGIN
        IF @ban IS NULL OR @tt NOT IN (0, 2, 4) THROW 52118, N'Không có bản nháp để bỏ.', 1;
        IF ISNULL(TRY_CONVERT(VARBINARY(8), JSON_VALUE(@iDanhSach, '$.RowVer'), 1), 0x) <> @rv THROW 52104, N'Kế hoạch vừa được người khác sửa. Tải lại bản mới trước khi bỏ bản nháp.', 1;
        INSERT dbo.DUAN_KHNL_LS (DuAnId, BanId, HanhDong, SoDong, TongCu, Nguoi, TruocKhi) SELECT @iDuAnId, @ban, 'HUY', COUNT(*), ISNULL(SUM(ThanhTien), 0), @u, (SELECT * FROM dbo.DUAN_KHNL_DONG WHERE BanId = @ban FOR JSON PATH) FROM dbo.DUAN_KHNL_DONG WHERE BanId = @ban;
        UPDATE dbo.DUAN_KHNL_BAN SET IsDeleted = 1, NguoiXoa = @u, NgayXoa = GETDATE() WHERE Id = @ban;   -- dòng vẫn còn trong bảng
    END
    IF @lenh <> 'DOC'
    BEGIN
        COMMIT;
        SET @ban = NULL; SET @tt = NULL; SET @rv = NULL; SET @pb = NULL;
        SELECT TOP 1 @ban = Id, @tt = TrangThai, @rv = RowVer, @pb = PhienBan FROM dbo.DUAN_KHNL_BAN WHERE DuAnId = @iDuAnId AND IsDeleted = 0 ORDER BY PhienBan DESC;
    END

    /* ===== Trả dữ liệu màn ===== */
    SELECT d.DongId, d.ThuTu, d.Tab, d.CongViecId, d.Nhom, d.NoiDung, CAST(d.NhomNS AS VARCHAR(4)) NhomNS, d.DVT, d.KhoiLuong, d.ThoiGian, d.DonViTG, d.DonGia, d.VAT, d.ThanhTien, d.GiuTien, d.Thue, d.BenChoThue, d.TuNgay, d.DenNgay, d.NhanSuId, d.ChucVuId, d.TaiSanDs, d.GhiChu, d.CanXepLai
    INTO #r FROM dbo.DUAN_KHNL_DONG d WHERE d.BanId = @ban;
    IF @ban IS NULL
        INSERT #r (DongId, ThuTu, Tab, CongViecId, Nhom, NoiDung, DVT, KhoiLuong, ThoiGian, DonViTG, DonGia, ThanhTien, GiuTien, Thue, GhiChu, CanXepLai)
        SELECT DongId, ThuTu, Tab, CongViecId, Nhom, NoiDung, DVT, KhoiLuong, ThoiGian, DonViTG, DonGia, ThanhTien, GiuTien, Thue, GhiChu, CanXepLai FROM dbo.fn_DUAN_KHNL_TuKeHoachCu(@iDuAnId);
    DECLARE @tuB DATE, @denB DATE; SELECT @tuB = TuNgay, @denB = DenNgay FROM dbo.DUAN_KHNL_BAN WHERE Id = @ban;
    SELECT (SELECT
        JSON_QUERY((SELECT da.Id, da.MaDuAn Ma, da.TenDuAn Ten, CASE WHEN @iXemHD = 1 THEN CAST(da.GiaTriHD AS DECIMAL(18,0)) END GiaTriHD, CAST(@iXemHD AS BIT) XemHD, CONVERT(VARCHAR(10), da.ThoiGianBatDau, 23) TuNgay, CONVERT(VARCHAR(10), da.ThoiGianKetThuc, 23) DenNgay,
                (SELECT TOP 1 LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))) FROM dbo.TAIKHOAN t WHERE t.Id = da.NguoiChuTriId) ChuTri,
                JSON_QUERY(ISNULL((SELECT h.NoiDung, h.DVT, CAST(h.SoLuong AS DECIMAL(18,3)) SoLuong FROM dbo.DUAN_HOPDONG_HANGMUC h WHERE h.DuAnId = da.Id AND ISNULL(h.IsDeleted, 0) = 0 AND h.SoLuong > 0 ORDER BY h.ThuTu FOR JSON PATH), N'[]')) KhoiLuongHD
         FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) DuAn,
        @ban BanId, CONVERT(VARCHAR(20), @rv, 1) RowVer, ISNULL(@pb, ISNULL(@khPB, 1)) PhienBan,
        CAST(CASE WHEN @ban IS NOT NULL THEN @tt WHEN @khTT = 2 THEN 3 WHEN @khTT = 1 THEN 1 ELSE 0 END AS INT) TrangThai,
        CAST(CASE WHEN @ban IS NOT NULL THEN CASE WHEN @tt IN (0, 2, 4) THEN 1 ELSE 0 END WHEN @khTT IN (1, 2) THEN 0 ELSE 1 END AS BIT) DuocSua,
        CAST(CASE WHEN (@ban IS NULL AND @khTT = 2) OR @tt = 3 THEN 1 ELSE 0 END AS BIT) LapDieuChinh,
        CAST(CASE WHEN @ban IS NULL AND @khId IS NOT NULL THEN 1 ELSE 0 END AS BIT) TuManCu,
        CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_KHNL_BAN b WHERE b.Id = @ban AND b.TrangThai <> 3 AND (ISNULL(b.KeHoachId, 0x) <> ISNULL(@khId, 0x) OR ISNULL(b.NguonNgaySua, 0) <> ISNULL(@khNgay, 0))) THEN 1 ELSE 0 END AS BIT) NguonDaDoi,
        CONVERT(VARCHAR(10), CASE WHEN @ban IS NULL THEN (SELECT ThoiGianBatDau FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId) ELSE @tuB END, 23) TuNgay,
        CONVERT(VARCHAR(10), CASE WHEN @ban IS NULL THEN (SELECT ThoiGianKetThuc FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId) ELSE @denB END, 23) DenNgay,
        (SELECT TOP 1 ISNULL(NguoiSua, NguoiTao) + N' · ' + CONVERT(VARCHAR(16), ISNULL(NgaySua, NgayTao), 120) FROM dbo.DUAN_KHNL_BAN WHERE Id = @ban) SuaCuoi,
        (SELECT TOP 1 LyDo FROM dbo.DUAN_KHNL_BAN WHERE Id = @ban AND TrangThai = 2) LyDo,
        (SELECT TOP 1 NguoiTrinh + N' · ' + CONVERT(VARCHAR(16), NgayTrinh, 120) FROM dbo.DUAN_KHNL_BAN WHERE Id = @ban AND NgayTrinh IS NOT NULL) Trinh,
        (SELECT TOP 1 NguoiDuyet + N' · ' + CONVERT(VARCHAR(16), NgayDuyet, 120) FROM dbo.DUAN_KHNL_BAN WHERE Id = @ban AND NgayDuyet IS NOT NULL) Duyet,
        CASE WHEN @ban IS NOT NULL AND @khTT = 2 AND @tt <> 3 THEN (SELECT CAST(ISNULL(SUM(ThanhTien), 0) AS DECIMAL(18,0)) FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET WHERE KeHoachId = @khId AND ISNULL(IsDeleted, 0) = 0) END TongDangDung,
        (SELECT CAST(ChiPhiThuong AS DECIMAL(18,0)) FROM dbo.DUAN_KEHOACH_CHIPHI WHERE Id = @khId) Thuong,
        (SELECT CAST(PhanTramThuong AS DECIMAL(9,4)) FROM dbo.DUAN_KEHOACH_CHIPHI WHERE Id = @khId) ThuongPT,
        JSON_QUERY(ISNULL((SELECT p.Nam, p.DinhPhi FROM dbo.TC_KEHOACH_CHI_DUAN p WHERE p.DuAnId = @iDuAnId ORDER BY p.Nam FOR JSON PATH), N'[]')) PhanBoChung,
        JSON_QUERY(ISNULL((SELECT r.Tab, COUNT(*) SoDong, SUM(r.ThanhTien) Tong,
              SUM(CASE WHEN (r.Tab = 1 AND r.NhomNS IN ('NS01', 'NS02')) OR (r.Tab = 2 AND r.Thue = 0) THEN r.ThanhTien ELSE 0 END) DinhPhi, SUM(CASE WHEN r.Tab = 1 AND r.NhomNS IS NULL THEN r.ThanhTien ELSE 0 END) ChuaPhanNhom
            FROM #r r GROUP BY r.Tab ORDER BY r.Tab FOR JSON PATH), N'[]')) TongHop,
        JSON_QUERY(ISNULL((SELECT r.DongId, r.ThuTu, r.Tab, r.CongViecId, r.Nhom, r.NoiDung, r.NhomNS, r.DVT, r.KhoiLuong, r.ThoiGian, r.DonViTG, r.DonGia, r.VAT, r.ThanhTien, r.GiuTien, r.Thue, r.BenChoThue, CONVERT(VARCHAR(10), r.TuNgay, 23) TuNgay, CONVERT(VARCHAR(10), r.DenNgay, 23) DenNgay, r.GhiChu, r.CanXepLai,
              r.NhanSuId, (SELECT n.HoTen FROM dbo.THONGTINNHANSU n WHERE n.Id = r.NhanSuId) TenNhanSu, r.ChucVuId, (SELECT v.TenChucVu FROM dbo.DM_CHUCVU v WHERE v.Id = r.ChucVuId) TenViTri, r.TaiSanDs, tt.ThucTe,
              CASE WHEN r.TaiSanDs IS NOT NULL THEN (SELECT STRING_AGG(s.MaTaiSan + N' ' + s.TenTaiSan, N'; ') FROM OPENJSON(r.TaiSanDs) j JOIN dbo.THONGTINTAISAN s ON s.Id = TRY_CAST(j.[value] AS UNIQUEIDENTIFIER)) END TenTaiSan
            FROM #r r OUTER APPLY (SELECT CAST(SUM(k.ThanhTienThucTe) AS DECIMAL(18,0)) ThucTe FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k WHERE k.DongKeHoachId = r.DongId) tt   -- chi thực tế nối theo Id dòng
            ORDER BY r.Tab, r.ThuTu, r.DongId FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) Dong,
        -- danh mục: công việc theo loại dự án (hoặc mọi loại khi dự án chưa chọn loại) + danh mục chi phí + công việc đang có trong kế hoạch
        JSON_QUERY(ISNULL((SELECT v.Id, v.TenGoi Ten, ISNULL(t.Tab, 1) Tab, ISNULL(t.KhoaTab, 1) KhoaTab, MIN(q.Nhom) Nhom
            FROM (SELECT x.CongViecId, ld.TenGoi Nhom FROM dbo.DM_LOAIDUAN_CONGVIEC x JOIN dbo.DM_LOAIDUAN ld ON ld.Id = x.LoaiDuAnId
                  WHERE ISNULL(ld.IsDeleted, 0) = 0 AND (NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_LOAIDUAN l WHERE l.DuAnId = @iDuAnId) OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_LOAIDUAN l WHERE l.DuAnId = @iDuAnId AND l.LoaiDuAnId = x.LoaiDuAnId))
                  -- việc chưa thuộc nhóm nào vẫn phải chọn được
                  UNION ALL SELECT c.Id, NULL FROM dbo.DM_CONGVIEC c WHERE ISNULL(c.Ma, '') NOT LIKE 'cp-%' AND NOT EXISTS (SELECT 1 FROM dbo.DM_LOAIDUAN_CONGVIEC x JOIN dbo.DM_LOAIDUAN ld ON ld.Id = x.LoaiDuAnId AND ISNULL(ld.IsDeleted, 0) = 0 WHERE x.CongViecId = c.Id)
                  UNION ALL SELECT CongViecId, NULL FROM dbo.DM_CONGVIEC_TABKEHOACH UNION ALL SELECT CongViecId, Nhom FROM #r WHERE CongViecId IS NOT NULL) q
            JOIN dbo.DM_CONGVIEC v ON v.Id = q.CongViecId AND ISNULL(v.IsDeleted, 0) = 0 LEFT JOIN dbo.DM_CONGVIEC_TABKEHOACH t ON t.CongViecId = v.Id
            GROUP BY v.Id, v.TenGoi, t.Tab, t.KhoaTab ORDER BY CASE WHEN MIN(q.Nhom) IS NULL THEN 1 ELSE 0 END, MIN(q.Nhom), v.TenGoi FOR JSON PATH), N'[]')) CongViec,
        JSON_QUERY(ISNULL((SELECT ld.TenGoi Ten FROM dbo.DUAN_QUANLYDUAN_LOAIDUAN l JOIN dbo.DM_LOAIDUAN ld ON ld.Id = l.LoaiDuAnId WHERE l.DuAnId = @iDuAnId ORDER BY ld.TenGoi FOR JSON PATH), N'[]')) LoaiDuAn,
        JSON_QUERY(ISNULL((SELECT DISTINCT TenGoi Ten FROM dbo.DM_DONVITINH WHERE ISNULL(IsDeleted, 0) = 0 ORDER BY TenGoi FOR JSON PATH), N'[]')) DonViTinh
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
END
GO
