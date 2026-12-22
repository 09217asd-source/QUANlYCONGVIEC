/* ===== 1. Cột bổ sung (chỉ THÊM cột cho phép trống — không đổi / xoá dữ liệu cũ) ===== */
IF COL_LENGTH('dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN', 'NgayNghiemThuDuKien') IS NULL ALTER TABLE dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN ADD NgayNghiemThuDuKien DATE NULL;
IF COL_LENGTH('dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN', 'TyLeToiThieu') IS NULL ALTER TABLE dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN ADD TyLeToiThieu DECIMAL(5, 2) NULL;   -- điều kiện: TỪNG hạng mục đạt tối thiểu % khối lượng
IF COL_LENGTH('dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN', 'TyLeThuHoi') IS NULL ALTER TABLE dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN ADD TyLeThuHoi DECIMAL(15, 10) NULL;       -- % tạm ứng thu hồi ở đợt này (cách thu hồi RIENG)
IF COL_LENGTH('dbo.DUAN_HOPDONG_GIATRI_LS', 'LyDo') IS NULL ALTER TABLE dbo.DUAN_HOPDONG_GIATRI_LS ADD LyDo NVARCHAR(1000) NULL;
IF COL_LENGTH('dbo.DUAN_HOPDONG_DIEUKHOAN', 'VATChung') IS NULL ALTER TABLE dbo.DUAN_HOPDONG_DIEUKHOAN ADD VATChung DECIMAL(5, 2) NULL;
GO
/* ===== 2. Bảng phụ ===== */
IF OBJECT_ID('dbo.DUAN_THONGTIN_BOSUNG', 'U') IS NULL
CREATE TABLE dbo.DUAN_THONGTIN_BOSUNG (
    DuAnId UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_THONGTIN_BOSUNG PRIMARY KEY,
    TenVietTat NVARCHAR(100) NULL, DonViThanhToan NVARCHAR(300) NULL, DieuKhoanThanhToan NVARCHAR(2000) NULL, PhongPhoiHop NVARCHAR(2000) NULL,   -- mảng JSON mã phòng ban
    BLTH_So NVARCHAR(100) NULL, BLTH_NganHang NVARCHAR(300) NULL, BLTH_GiaTri DECIMAL(18, 0) NULL, BLTH_HetHan DATE NULL,
    BLTU_So NVARCHAR(100) NULL, BLTU_NganHang NVARCHAR(300) NULL, BLTU_GiaTri DECIMAL(18, 0) NULL, BLTU_NgayPhatHanh DATE NULL, BLTU_HetHan DATE NULL,
    LaLienDanh BIT NOT NULL CONSTRAINT DF_DUAN_TTBS_LD DEFAULT 0,
    NguoiSua NVARCHAR(256) NULL, NgaySua DATETIME NOT NULL CONSTRAINT DF_DUAN_TTBS_Ngay DEFAULT GETDATE());
IF OBJECT_ID('dbo.DUAN_LIENDANH', 'U') IS NULL
CREATE TABLE dbo.DUAN_LIENDANH (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_LIENDANH PRIMARY KEY, DuAnId UNIQUEIDENTIFIER NOT NULL, ThuTu INT NOT NULL,
    ThanhVien NVARCHAR(300) NOT NULL, LaCongTy BIT NOT NULL CONSTRAINT DF_DUAN_LD_CTY DEFAULT 0,   -- 1 = phần của công ty (HINOVA)
    TyLe DECIMAL(7, 4) NULL, GiaTri DECIMAL(18, 0) NULL, PhamVi NVARCHAR(1000) NULL, TrachNhiem NVARCHAR(1000) NULL,
    IsDeleted BIT NOT NULL CONSTRAINT DF_DUAN_LD_Xoa DEFAULT 0, NguoiSua NVARCHAR(256) NULL, NgaySua DATETIME NOT NULL CONSTRAINT DF_DUAN_LD_Ngay DEFAULT GETDATE(),
    INDEX IX_DUAN_LIENDANH_DuAn (DuAnId, IsDeleted));
IF COL_LENGTH('dbo.DUAN_THONGTIN_BOSUNG', 'ViTriTrienKhai') IS NULL ALTER TABLE dbo.DUAN_THONGTIN_BOSUNG ADD ViTriTrienKhai NVARCHAR(500) NULL;
IF COL_LENGTH('dbo.DUAN_THONGTIN_BOSUNG', 'QuanLyDuAn') IS NULL ALTER TABLE dbo.DUAN_THONGTIN_BOSUNG ADD QuanLyDuAn NVARCHAR(4000) NULL;   -- mảng JSON TAIKHOAN.Id: nhân sự quản lý dự án (chỉ thông tin, không cấp quyền)
GO
IF OBJECT_ID('dbo.DUAN_THONGTIN_BOSUNG_LS', 'U') IS NULL
CREATE TABLE dbo.DUAN_THONGTIN_BOSUNG_LS (Id BIGINT IDENTITY NOT NULL CONSTRAINT PK_DUAN_TTBS_LS PRIMARY KEY, DuAnId UNIQUEIDENTIFIER NOT NULL, TruocKhi NVARCHAR(MAX) NULL, SauKhi NVARCHAR(MAX) NULL,
    Nguoi NVARCHAR(256) NULL, Ngay DATETIME NOT NULL CONSTRAINT DF_DUAN_TTBS_LS_Ngay DEFAULT GETDATE(), INDEX IX_DUAN_TTBS_LS (DuAnId, Id));

IF OBJECT_ID('dbo.DUAN_KHTH_NGUONLUC', 'U') IS NULL
CREATE TABLE dbo.DUAN_KHTH_NGUONLUC (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_KHTH_NGUONLUC PRIMARY KEY, DuAnId UNIQUEIDENTIFIER NOT NULL, Nhom CHAR(2) NOT NULL,   -- NS nhân sự · MM máy móc · CK chi phí khác
    ThuTu INT NOT NULL, MaDichVu NVARCHAR(20) NULL,                     -- Phân loại (DM_LOAIDUAN.Ma)
    HangMucHdId UNIQUEIDENTIFIER NULL, CongViecId UNIQUEIDENTIFIER NULL, KhthId UNIQUEIDENTIFIER NULL,   -- công việc của Kế hoạch thực hiện mà dòng này là chi phí
    NhomViec NVARCHAR(200) NULL, NoiDung NVARCHAR(500) NOT NULL, DVT NVARCHAR(50) NULL,
    KhoiLuong DECIMAL(18, 4) NULL, CachTinh VARCHAR(10) NOT NULL,       -- SANPHAM: KL × đơn giá · THOIGIAN: KL × thời gian × đơn giá / kỳ
    ThoiGian DECIMAL(18, 4) NULL, DvThoiGian VARCHAR(10) NULL, DonGia DECIMAL(18, 4) NULL, ThanhTien DECIMAL(18, 0) NOT NULL CONSTRAINT DF_KHTH_NL_TT DEFAULT 0,
    VAT DECIMAL(5, 2) NULL, VatKhauTru BIT NULL, TuNgay DATE NULL, DenNgay DATE NULL,
    NhomNS VARCHAR(10) NULL, CapBacId UNIQUEIDENTIFIER NULL, NhanSuId UNIQUEIDENTIFIER NULL,
    Thue BIT NOT NULL CONSTRAINT DF_KHTH_NL_Thue DEFAULT 0, LoaiTaiSanId UNIQUEIDENTIFIER NULL, NhaCungCapId UNIQUEIDENTIFIER NULL, BenChoThue NVARCHAR(300) NULL, ChungTuThue NVARCHAR(500) NULL,
    LoaiChiPhiId UNIQUEIDENTIFIER NULL, GhiChu NVARCHAR(1000) NULL, DongKeHoachId UNIQUEIDENTIFIER NULL,   -- dòng Kế hoạch chi phí đồng bộ
    NguoiSua NVARCHAR(256) NULL, NgaySua DATETIME NOT NULL CONSTRAINT DF_KHTH_NL_Ngay DEFAULT GETDATE(),
    CONSTRAINT CK_KHTH_NL_Nhom CHECK (Nhom IN ('NS', 'MM', 'CK')), CONSTRAINT CK_KHTH_NL_Cach CHECK (CachTinh IN ('SANPHAM', 'THOIGIAN')),
    INDEX IX_KHTH_NL_DuAn (DuAnId, Nhom, ThuTu), INDEX IX_KHTH_NL_TaiSan (LoaiTaiSanId, TuNgay, DenNgay));
IF OBJECT_ID('dbo.DUAN_KHTH_NGUONLUC_LS', 'U') IS NULL
CREATE TABLE dbo.DUAN_KHTH_NGUONLUC_LS (Id BIGINT IDENTITY NOT NULL CONSTRAINT PK_KHTH_NL_LS PRIMARY KEY, DuAnId UNIQUEIDENTIFIER NOT NULL, HanhDong VARCHAR(10) NOT NULL, TruocKhi NVARCHAR(MAX) NULL,
    TongCu DECIMAL(18, 0) NULL, TongMoi DECIMAL(18, 0) NULL, Nguoi NVARCHAR(256) NULL, Ngay DATETIME NOT NULL CONSTRAINT DF_KHTH_NL_LS_Ngay DEFAULT GETDATE(), INDEX IX_KHTH_NL_LS (DuAnId, Id));
IF OBJECT_ID('dbo.DUAN_KHTH_DUYET_LS', 'U') IS NULL
CREATE TABLE dbo.DUAN_KHTH_DUYET_LS (Id BIGINT IDENTITY NOT NULL CONSTRAINT PK_KHTH_DUYET_LS PRIMARY KEY, DuAnId UNIQUEIDENTIFIER NOT NULL, KeHoachId UNIQUEIDENTIFIER NULL, PhienBanId UNIQUEIDENTIFIER NULL,
    HanhDong VARCHAR(12) NOT NULL, LyDo NVARCHAR(1000) NULL, TongTruoc DECIMAL(18, 0) NULL, TongSau DECIMAL(18, 0) NULL, NguoiDeNghi NVARCHAR(256) NULL, Nguoi NVARCHAR(256) NULL,
    Ngay DATETIME NOT NULL CONSTRAINT DF_KHTH_DUYET_LS_Ngay DEFAULT GETDATE(), INDEX IX_KHTH_DUYET_LS (DuAnId, Id));
GO
/* khoản mục chi phí khác: danh mục dùng chung DM_LOAICHIPHI đang trống → thêm 12 khoản của thiết kế (chỉ khi chưa có tên đó) */
INSERT dbo.DM_LOAICHIPHI (Id, MaChiPhi, TenGoi, DonViTinh, DonGia, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted)
SELECT NEWID(), v.Ma, v.Ten, v.Dvt, 0, GETDATE(), 'claude:duan-4tab', GETDATE(), 'claude:duan-4tab', 1, 0
FROM (VALUES (N'CP-VPP', N'Văn phòng phẩm', N'Gói'), (N'CP-VTTH', N'Vật tư tiêu hao', N'Gói'), (N'CP-BIAHOP', N'Bìa, hộp hồ sơ', N'Cái'), (N'CP-VC', N'Vận chuyển', N'Chuyến'),
             (N'CP-BX', N'Bốc xếp', N'Chuyến'), (N'CP-DD', N'Thuê địa điểm', N'Tháng'), (N'CP-DN', N'Điện, nước phục vụ dự án', N'Tháng'), (N'CP-CTP', N'Công tác phí', N'Chuyến'),
             (N'CP-LT', N'Lưu trú', N'Đêm'), (N'CP-DVN', N'Thuê dịch vụ ngoài', N'Gói'), (N'CP-NT', N'Chi phí nghiệm thu, bàn giao', N'Gói'), (N'CP-KHAC', N'Chi phí khác', N'Gói')) v(Ma, Ten, Dvt)
WHERE NOT EXISTS (SELECT 1 FROM dbo.DM_LOAICHIPHI x WHERE ISNULL(x.IsDeleted, 0) = 0 AND (x.TenGoi = v.Ten OR x.MaChiPhi = v.Ma));
GO
/* ===== 3. Thông tin bổ sung tab 01 (viết tắt, đơn vị thanh toán, bảo lãnh, phòng phối hợp, liên danh) ===== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_ThongTinBoSung
    @iLenh VARCHAR(20), @iDuAnId UNIQUEIDENTIFIER, @iDanhSach NVARCHAR(MAX) = NULL, @iNguoi NVARCHAR(256) = NULL, @iXemHD BIT = 0
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @lenh VARCHAR(20) = UPPER(ISNULL(@iLenh, 'DOC'));
    IF @lenh = 'MA'   -- mã dự án đã dùng ở dự án khác?
    BEGIN
        SELECT (SELECT TOP 1 x.TenDuAn FROM dbo.DUAN_QUANLYDUAN x WHERE ISNULL(x.IsDeleted, 0) = 0 AND x.Id <> ISNULL(@iDuAnId, '00000000-0000-0000-0000-000000000000')
                AND LTRIM(RTRIM(x.MaDuAn)) = LTRIM(RTRIM(JSON_VALUE(@iDanhSach, '$.Ma'))) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @lenh = 'KHACH'   -- MST, địa chỉ, người liên hệ lấy từ danh mục khách hàng (chỉ xem)
    BEGIN
        SELECT (SELECT c.MaSoThue, c.DiaChi, c.NguoiLienHe, c.SoLienHe, c.TinhThanhId, COALESCE(NULLIF(c.TenDayDu, N''), c.TenToChuc) Ten FROM dbo.DM_CHUDAUTU c
                WHERE c.Id = TRY_CAST(JSON_VALUE(@iDanhSach, '$.Id') AS UNIQUEIDENTIFIER) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
        RETURN;
    END
    IF @iDuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND ISNULL(IsDeleted, 0) = 0) THROW 51951, N'Không tìm thấy dự án — lưu Thông tin chung trước.', 1;
    DECLARE @doc NVARCHAR(MAX) = (SELECT
        JSON_QUERY((SELECT b.TenVietTat, b.DonViThanhToan, b.DieuKhoanThanhToan, JSON_QUERY(ISNULL(NULLIF(b.PhongPhoiHop, N''), N'[]')) PhongPhoiHop, JSON_QUERY(ISNULL(NULLIF(b.QuanLyDuAn, N''), N'[]')) QuanLyDuAn, b.ViTriTrienKhai, b.BLTH_So, b.BLTH_NganHang, CAST(b.BLTH_GiaTri AS float) BLTH_GiaTri,
                CONVERT(varchar(10), b.BLTH_HetHan, 23) BLTH_HetHan, b.BLTU_So, b.BLTU_NganHang, CAST(b.BLTU_GiaTri AS float) BLTU_GiaTri, CONVERT(varchar(10), b.BLTU_NgayPhatHanh, 23) BLTU_NgayPhatHanh,
                CONVERT(varchar(10), b.BLTU_HetHan, 23) BLTU_HetHan, b.LaLienDanh FROM dbo.DUAN_THONGTIN_BOSUNG b WHERE b.DuAnId = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) AS Tt,
        JSON_QUERY(ISNULL((SELECT l.Id, l.ThanhVien, l.LaCongTy, CAST(l.TyLe AS float) TyLe, CAST(l.GiaTri AS float) GiaTri, l.PhamVi, l.TrachNhiem FROM dbo.DUAN_LIENDANH l
                WHERE l.DuAnId = @iDuAnId AND l.IsDeleted = 0 ORDER BY l.ThuTu FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS LienDanh,
        (SELECT CAST(GiaTriHD AS float) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId) AS GiaTriHD
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
    IF @lenh = 'LUU'
    BEGIN
        IF ISJSON(@iDanhSach) <> 1 THROW 51954, N'Dữ liệu lưu không hợp lệ.', 1;
        SELECT ISNULL(TRY_CAST(j.Id AS UNIQUEIDENTIFIER), NEWID()) Id, ROW_NUMBER() OVER (ORDER BY TRY_CAST(o.[key] AS INT)) ThuTu, LEFT(LTRIM(RTRIM(j.ThanhVien)), 300) ThanhVien, ISNULL(j.LaCongTy, 0) LaCongTy,
               j.TyLe, j.GiaTri, LEFT(j.PhamVi, 1000) PhamVi, LEFT(j.TrachNhiem, 1000) TrachNhiem
        INTO #ld FROM OPENJSON(@iDanhSach, '$.LienDanh') o CROSS APPLY OPENJSON(o.[value]) WITH (Id NVARCHAR(50), ThanhVien NVARCHAR(300), LaCongTy BIT, TyLe DECIMAL(7, 4), GiaTri DECIMAL(18, 0), PhamVi NVARCHAR(1000), TrachNhiem NVARCHAR(1000)) j
        WHERE ISNULL(LTRIM(RTRIM(j.ThanhVien)), N'') <> N'';
        IF EXISTS (SELECT 1 FROM #ld WHERE TyLe < 0 OR TyLe > 100 OR GiaTri < 0) THROW 52300, N'Tỷ lệ liên danh trong khoảng 0–100, giá trị không âm.', 1;
        IF (SELECT SUM(TyLe) FROM #ld) > 100.001 THROW 52301, N'Tổng tỷ lệ tham gia liên danh vượt 100 %.', 1;
        IF EXISTS (SELECT 1 FROM #ld t JOIN dbo.DUAN_LIENDANH l ON l.Id = t.Id WHERE l.DuAnId <> @iDuAnId) THROW 52302, N'Thành viên liên danh không thuộc dự án này.', 1;
        BEGIN TRAN;
            MERGE dbo.DUAN_THONGTIN_BOSUNG WITH (HOLDLOCK) d
            USING (SELECT @iDuAnId DuAnId, j.* FROM OPENJSON(@iDanhSach, '$.Tt') WITH (TenVietTat NVARCHAR(100), DonViThanhToan NVARCHAR(300), DieuKhoanThanhToan NVARCHAR(2000), PhongPhoiHop NVARCHAR(MAX) AS JSON, QuanLyDuAn NVARCHAR(MAX) AS JSON, ViTriTrienKhai NVARCHAR(500),
                    BLTH_So NVARCHAR(100), BLTH_NganHang NVARCHAR(300), BLTH_GiaTri DECIMAL(18, 0), BLTH_HetHan NVARCHAR(30), BLTU_So NVARCHAR(100), BLTU_NganHang NVARCHAR(300), BLTU_GiaTri DECIMAL(18, 0),
                    BLTU_NgayPhatHanh NVARCHAR(30), BLTU_HetHan NVARCHAR(30), LaLienDanh BIT) j) s ON d.DuAnId = s.DuAnId
            WHEN MATCHED THEN UPDATE SET TenVietTat = NULLIF(LTRIM(s.TenVietTat), N''), DonViThanhToan = NULLIF(LTRIM(s.DonViThanhToan), N''), DieuKhoanThanhToan = NULLIF(LTRIM(s.DieuKhoanThanhToan), N''), PhongPhoiHop = LEFT(s.PhongPhoiHop, 2000), QuanLyDuAn = CASE WHEN LEN(s.QuanLyDuAn) <= 4000 THEN s.QuanLyDuAn ELSE d.QuanLyDuAn END, ViTriTrienKhai = NULLIF(LTRIM(s.ViTriTrienKhai), N''),
                    BLTH_So = s.BLTH_So, BLTH_NganHang = s.BLTH_NganHang, BLTH_GiaTri = CASE WHEN @iXemHD = 1 THEN s.BLTH_GiaTri ELSE d.BLTH_GiaTri END, BLTH_HetHan = TRY_CAST(NULLIF(s.BLTH_HetHan, N'') AS DATE),
                    -- người sửa không được xem số hợp đồng → giữ nguyên giá trị bảo lãnh
                    BLTU_So = s.BLTU_So, BLTU_NganHang = s.BLTU_NganHang, BLTU_GiaTri = CASE WHEN @iXemHD = 1 THEN s.BLTU_GiaTri ELSE d.BLTU_GiaTri END, BLTU_NgayPhatHanh = TRY_CAST(NULLIF(s.BLTU_NgayPhatHanh, N'') AS DATE), BLTU_HetHan = TRY_CAST(NULLIF(s.BLTU_HetHan, N'') AS DATE),
                    LaLienDanh = ISNULL(s.LaLienDanh, 0), NguoiSua = @iNguoi, NgaySua = GETDATE()
            WHEN NOT MATCHED THEN INSERT (DuAnId, TenVietTat, DonViThanhToan, DieuKhoanThanhToan, PhongPhoiHop, BLTH_So, BLTH_NganHang, BLTH_GiaTri, BLTH_HetHan, BLTU_So, BLTU_NganHang, BLTU_GiaTri, BLTU_NgayPhatHanh, BLTU_HetHan, LaLienDanh, NguoiSua, QuanLyDuAn, ViTriTrienKhai)
                VALUES (s.DuAnId, NULLIF(LTRIM(s.TenVietTat), N''), NULLIF(LTRIM(s.DonViThanhToan), N''), NULLIF(LTRIM(s.DieuKhoanThanhToan), N''), LEFT(s.PhongPhoiHop, 2000), s.BLTH_So, s.BLTH_NganHang, s.BLTH_GiaTri, TRY_CAST(NULLIF(s.BLTH_HetHan, N'') AS DATE),
                        s.BLTU_So, s.BLTU_NganHang, s.BLTU_GiaTri, TRY_CAST(NULLIF(s.BLTU_NgayPhatHanh, N'') AS DATE), TRY_CAST(NULLIF(s.BLTU_HetHan, N'') AS DATE), ISNULL(s.LaLienDanh, 0), @iNguoi, CASE WHEN LEN(s.QuanLyDuAn) <= 4000 THEN s.QuanLyDuAn END, NULLIF(LTRIM(s.ViTriTrienKhai), N''));
            IF @iXemHD = 1   -- người không xem được hợp đồng không thấy giá trị liên danh → không cho ghi đè
            BEGIN
                UPDATE l SET IsDeleted = 1, NguoiSua = @iNguoi, NgaySua = GETDATE() FROM dbo.DUAN_LIENDANH l WHERE l.DuAnId = @iDuAnId AND l.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM #ld t WHERE t.Id = l.Id);
                UPDATE l SET ThuTu = t.ThuTu, ThanhVien = t.ThanhVien, LaCongTy = t.LaCongTy, TyLe = t.TyLe, GiaTri = t.GiaTri, PhamVi = t.PhamVi, TrachNhiem = t.TrachNhiem, IsDeleted = 0, NguoiSua = @iNguoi, NgaySua = GETDATE()
                FROM dbo.DUAN_LIENDANH l JOIN #ld t ON t.Id = l.Id;
                INSERT dbo.DUAN_LIENDANH (Id, DuAnId, ThuTu, ThanhVien, LaCongTy, TyLe, GiaTri, PhamVi, TrachNhiem, NguoiSua)
                SELECT t.Id, @iDuAnId, t.ThuTu, t.ThanhVien, t.LaCongTy, t.TyLe, t.GiaTri, t.PhamVi, t.TrachNhiem, @iNguoi FROM #ld t WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_LIENDANH l WHERE l.Id = t.Id);
            END
            INSERT dbo.DUAN_THONGTIN_BOSUNG_LS (DuAnId, TruocKhi, SauKhi, Nguoi) VALUES (@iDuAnId, @doc, @iDanhSach, @iNguoi);
        COMMIT;
        EXEC dbo.sp_DUAN_ThongTinBoSung @iLenh = 'DOC', @iDuAnId = @iDuAnId, @iXemHD = @iXemHD; RETURN;
    END
    IF @lenh <> 'DOC' THROW 51953, N'Lệnh không hợp lệ.', 1;
    IF ISNULL(@iXemHD, 0) = 0   -- ẩn mọi số tiền với người không xem được hợp đồng
        SET @doc = JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(@doc, '$.GiaTriHD', NULL), '$.LienDanh', JSON_QUERY(N'[]')), '$.Tt.BLTH_GiaTri', NULL), '$.Tt.BLTU_GiaTri', NULL);
    SELECT @doc AS Json;
END
GO
/* ===== 3b. Bản điều chỉnh đang mở của kế hoạch ĐÃ DUYỆT (chủ dự án 16/12: bản cũ vẫn hiệu lực tới khi bản điều chỉnh được duyệt).
     NULL = không có · NHAP = đang sửa · CHO = chờ duyệt · TRALAI = bị yêu cầu sửa. Khi có bản điều chỉnh, Kế hoạch chi phí giữ TrangThai = 2 và số đã duyệt. ===== */
IF COL_LENGTH('dbo.DUAN_KHTH_DUYET_LS', 'AnhKhth') IS NULL ALTER TABLE dbo.DUAN_KHTH_DUYET_LS ADD AnhKhth NVARCHAR(MAX) NULL, AnhNl NVARCHAR(MAX) NULL;   -- ảnh bản đã duyệt lúc mở điều chỉnh, để «Bỏ điều chỉnh»
GO
CREATE OR ALTER FUNCTION dbo.fn_DUAN_KHTH_DieuChinh (@iDuAnId UNIQUEIDENTIFIER) RETURNS VARCHAR(10)
AS
BEGIN
    DECLARE @kh UNIQUEIDENTIFIER, @tt INT, @mo BIGINT, @cuoi VARCHAR(12);
    SELECT TOP 1 @kh = Id, @tt = TrangThai FROM dbo.DUAN_KEHOACH_CHIPHI WHERE DuAnId = @iDuAnId AND IsDeleted = 0 ORDER BY PhienBan DESC, NgaySua DESC;
    IF ISNULL(@tt, 0) <> 2 RETURN NULL;
    SELECT @mo = MAX(Id) FROM dbo.DUAN_KHTH_DUYET_LS WHERE DuAnId = @iDuAnId AND KeHoachId = @kh AND HanhDong = 'DIEUCHINH' AND AnhKhth IS NOT NULL;
    IF @mo IS NULL OR EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_DUYET_LS WHERE DuAnId = @iDuAnId AND Id > @mo AND HanhDong IN ('DUYET', 'HUYDC')) RETURN NULL;
    SELECT TOP 1 @cuoi = HanhDong FROM dbo.DUAN_KHTH_DUYET_LS WHERE DuAnId = @iDuAnId AND Id >= @mo ORDER BY Id DESC;
    RETURN CASE @cuoi WHEN 'TRINH' THEN 'CHO' WHEN 'TRALAI' THEN 'TRALAI' ELSE 'NHAP' END;
END
GO
/* ===== 4. Đồng bộ dòng nguồn lực → chi phí công việc + Kế hoạch chi phí. Một nguồn, không cộng hai lần:
     · dòng gắn công việc (KhthId) → ChiPhi công việc = Σ các dòng (dòng [KHTT] sẵn có mang số này);
     · dòng không gắn → một dòng riêng [KHNL] ở DUAN_KEHOACH_CHIPHI_CHITIET. Dự án chưa có dòng nguồn lực thì không làm gì. ===== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHTH_NguonLuc_DongBo @iDuAnId UNIQUEIDENTIFIER, @iNguoi NVARCHAR(256) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @u VARCHAR(256) = LEFT(ISNULL(@iNguoi, 'system'), 256), @kh UNIQUEIDENTIFIER;
    SELECT TOP 1 @kh = Id FROM dbo.DUAN_KEHOACH_CHIPHI WHERE DuAnId = @iDuAnId AND IsDeleted = 0 ORDER BY PhienBan DESC, NgaySua DESC;
    IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_NGUONLUC WHERE DuAnId = @iDuAnId)
       AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d WHERE d.KeHoachId = @kh AND d.IsDeleted = 0 AND d.GhiChu LIKE N'[[]KHNL]%') RETURN;
    IF @kh IS NULL
    BEGIN
        SET @kh = NEWID();
        INSERT dbo.DUAN_KEHOACH_CHIPHI (Id, DuAnId, NgayKeHoach, TongChiPhiKeHoach, SoNhomViec, TrangThai, PhienBan, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted, ChiPhiTrienKhai, PhanTramThuong, ChiPhiThuong, DonViId)
        SELECT @kh, @iDuAnId, CAST(GETDATE() AS date), 0, 0, 0, 1, GETDATE(), @u, GETDATE(), @u, 1, 0, 0, 0, 0, da.DonViId FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @iDuAnId;
    END
    UPDATE n SET KhthId = NULL FROM dbo.DUAN_KHTH_NGUONLUC n WHERE n.DuAnId = @iDuAnId AND n.KhthId IS NOT NULL
        AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_THUCHIEN t WHERE t.Id = n.KhthId AND t.DuAnId = @iDuAnId AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_THUCHIEN c WHERE c.ChaId = t.Id));
    -- công việc (cấp lá): chi phí = Σ dòng gắn
    SELECT t.Id, t.DongKeHoachId, t.CongViecId, ISNULL((SELECT SUM(n.ThanhTien) FROM dbo.DUAN_KHTH_NGUONLUC n WHERE n.KhthId = t.Id), 0) Tien
    INTO #cv FROM dbo.DUAN_KEHOACH_THUCHIEN t WHERE t.DuAnId = @iDuAnId AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_THUCHIEN c WHERE c.ChaId = t.Id)
        AND EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_NGUONLUC n WHERE n.DuAnId = @iDuAnId);
    UPDATE t SET ChiPhi = c.Tien FROM dbo.DUAN_KEHOACH_THUCHIEN t JOIN #cv c ON c.Id = t.Id WHERE ISNULL(t.ChiPhi, 0) <> c.Tien;
    IF dbo.fn_DUAN_KHTH_DieuChinh(@iDuAnId) IS NOT NULL RETURN;   -- đang điều chỉnh bản đã duyệt: kế hoạch chi phí giữ số đã duyệt, ghi sang khi được duyệt
    UPDATE d SET ThanhTien = c.Tien, DonGia = CASE WHEN ISNULL(d.KhoiLuong, 0) > 0 THEN ROUND(c.Tien / d.KhoiLuong, 2) ELSE c.Tien END, NgaySua = GETDATE(), NguoiSua = @u
    FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d JOIN #cv c ON c.DongKeHoachId = d.Id WHERE d.IsDeleted = 0 AND ISNULL(d.ThanhTien, 0) <> c.Tien;
    UPDATE x SET ThanhTien = s.Tien, DonGia = CASE WHEN ISNULL(x.KhoiLuong, 0) > 0 THEN s.Tien / x.KhoiLuong END, NguoiSua = @u, NgaySua = GETDATE()
    FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU x JOIN (SELECT CongViecId, SUM(Tien) Tien FROM #cv WHERE CongViecId IS NOT NULL GROUP BY CongViecId) s ON s.CongViecId = x.CongViecId
    WHERE x.DuAnId = @iDuAnId AND x.NhanSuId IS NULL AND x.GhiChu = N'[KHTT]' AND ISNULL(x.ThanhTien, 0) <> s.Tien;
    -- dòng không gắn công việc → dòng [KHNL] của kế hoạch chi phí
    UPDATE n SET DongKeHoachId = NULL FROM dbo.DUAN_KHTH_NGUONLUC n WHERE n.DuAnId = @iDuAnId AND n.DongKeHoachId IS NOT NULL
        AND (n.KhthId IS NOT NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d WHERE d.Id = n.DongKeHoachId AND d.KeHoachId = @kh AND d.IsDeleted = 0));
    DECLARE @coChi NVARCHAR(500) = (SELECT TOP 1 d.NoiDungChi FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d WHERE d.KeHoachId = @kh AND d.IsDeleted = 0 AND d.GhiChu LIKE N'[[]KHNL]%'
        AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_NGUONLUC n WHERE n.DongKeHoachId = d.Id) AND EXISTS (SELECT 1 FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k WHERE k.DongKeHoachId = d.Id));
    IF @coChi IS NOT NULL
    BEGIN DECLARE @tb NVARCHAR(700) = N'«' + @coChi + N'» đã có chi phí thực tế ghi nhận — không xoá được.'; THROW 52310, @tb, 1; END
    UPDATE d SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = @u FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d
    WHERE d.KeHoachId = @kh AND d.IsDeleted = 0 AND d.GhiChu LIKE N'[[]KHNL]%' AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_NGUONLUC n WHERE n.DongKeHoachId = d.Id);
    UPDATE dbo.DUAN_KHTH_NGUONLUC SET DongKeHoachId = NEWID() WHERE DuAnId = @iDuAnId AND KhthId IS NULL AND DongKeHoachId IS NULL;
    DECLARE @nhom UNIQUEIDENTIFIER = ISNULL((SELECT TOP 1 d.NhomViecId FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d WHERE d.KeHoachId = @kh AND d.IsDeleted = 0 GROUP BY d.NhomViecId ORDER BY COUNT(*) DESC), '48D213E5-3F01-44A8-B96C-334E5AAECDD4');
    MERGE dbo.DUAN_KEHOACH_CHIPHI_CHITIET d
    USING (SELECT n.DongKeHoachId, n.NoiDung, n.DVT, CAST(n.KhoiLuong AS float) KL, CAST(CASE WHEN n.CachTinh = 'THOIGIAN' THEN n.ThoiGian END AS float) TG, CAST(n.DonGia AS float) DG, CAST(n.ThanhTien AS float) TT, n.DvThoiGian,
                  LEFT(N'[KHNL] ' + CASE n.Nhom WHEN 'NS' THEN N'Nhân sự' WHEN 'MM' THEN CASE WHEN n.Thue = 1 THEN N'Máy thuê' ELSE N'Máy công ty' END ELSE N'Chi phí khác' END + ISNULL(N' · ' + n.GhiChu, N''), 4000) Gc,
                  CASE WHEN n.Nhom = 'NS' THEN TRY_CAST(n.KhoiLuong AS INT) END NS
           FROM dbo.DUAN_KHTH_NGUONLUC n WHERE n.DuAnId = @iDuAnId AND n.KhthId IS NULL) s ON d.Id = s.DongKeHoachId
    WHEN MATCHED THEN UPDATE SET NoiDungChi = s.NoiDung, DVT = s.DVT, SoLuong = s.KL, KhoiLuong = s.KL, ThoiGian = s.TG, DonViThoiGian = s.DvThoiGian, DonGia = s.DG, ThanhTien = s.TT, GhiChu = s.Gc, NgaySua = GETDATE(), NguoiSua = @u
    WHEN NOT MATCHED THEN INSERT (Id, KeHoachId, NhomViecId, NoiDungChi, CachTinhId, SoNhanSu, KhoiLuong, DonGia, ThanhTien, GhiChu, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted, DVT, SoLuong, ThoiGian, IsDauRa, HeSoQuyDoi, DonViThoiGian)
        VALUES (s.DongKeHoachId, @kh, @nhom, s.NoiDung, 0, NULL, s.KL, s.DG, s.TT, s.Gc, GETDATE(), @u, GETDATE(), @u, 1, 0, s.DVT, s.KL, s.TG, 0, 1, s.DvThoiGian);
    UPDATE k SET ChiPhiTrienKhai = s.Tong, ChiPhiThuong = ROUND(s.Tong * ISNULL(k.PhanTramThuong, 0) / 100.0, 2), TongChiPhiKeHoach = s.Tong + ROUND(s.Tong * ISNULL(k.PhanTramThuong, 0) / 100.0, 2), SoNhomViec = s.Nhom, NgaySua = GETDATE(), NguoiSua = @u
    FROM dbo.DUAN_KEHOACH_CHIPHI k CROSS APPLY (SELECT ISNULL(SUM(d.ThanhTien), 0) Tong, COUNT(DISTINCT d.NhomViecId) Nhom FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d WHERE d.KeHoachId = k.Id AND d.IsDeleted = 0) s WHERE k.Id = @kh;
END
GO
/* ===== 5. Dòng nguồn lực: DOC · LUU · LICHSU · PHUCHOI ===== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHTH_NguonLuc
    @iLenh VARCHAR(20), @iDuAnId UNIQUEIDENTIFIER, @iDanhSach NVARCHAR(MAX) = NULL, @iNguoi NVARCHAR(256) = NULL, @iXemHD BIT = 0, @iIm BIT = 0   -- @iIm: thủ tục khác gọi, không trả kết quả
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @lenh VARCHAR(20) = UPPER(ISNULL(@iLenh, 'DOC')), @u NVARCHAR(256) = ISNULL(@iNguoi, N'system'), @json NVARCHAR(MAX) = @iDanhSach, @hd VARCHAR(10) = 'LUU';
    IF @iDuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND ISNULL(IsDeleted, 0) = 0) THROW 51951, N'Không tìm thấy dự án — lưu Thông tin chung trước.', 1;
    IF @lenh = 'LICHSU'
    BEGIN
        SELECT (SELECT TOP 30 Id, HanhDong, CAST(TongCu AS float) TongCu, CAST(TongMoi AS float) TongMoi, Nguoi, CONVERT(varchar(16), Ngay, 120) Ngay FROM dbo.DUAN_KHTH_NGUONLUC_LS WHERE DuAnId = @iDuAnId ORDER BY Id DESC FOR JSON PATH) AS Json;
        RETURN;
    END
    DECLARE @kh UNIQUEIDENTIFIER, @tt INT;
    SELECT TOP 1 @kh = Id, @tt = TrangThai FROM dbo.DUAN_KEHOACH_CHIPHI WHERE DuAnId = @iDuAnId AND IsDeleted = 0 ORDER BY PhienBan DESC, NgaySua DESC;
    IF @lenh = 'PHUCHOI'
    BEGIN
        SELECT @json = N'{"PhienLuu":' + CAST(ISNULL(TRY_CAST(JSON_VALUE(@iDanhSach, '$.PhienLuu') AS BIGINT), 0) AS NVARCHAR(20)) + N',"Dong":' + TruocKhi + N'}' FROM dbo.DUAN_KHTH_NGUONLUC_LS WHERE Id = TRY_CAST(JSON_VALUE(@iDanhSach, '$.LsId') AS BIGINT) AND DuAnId = @iDuAnId;
        IF @json IS NULL THROW 51971, N'Không tìm thấy lần lưu cần phục hồi.', 1;
        SELECT @lenh = 'LUU', @hd = 'PHUCHOI';
    END
    IF @lenh = 'LUU'
    BEGIN
        IF ISJSON(@json) <> 1 THROW 51972, N'Dữ liệu lưu không hợp lệ.', 1;
        DECLARE @dc VARCHAR(10) = dbo.fn_DUAN_KHTH_DieuChinh(@iDuAnId);
        IF @iIm = 0 AND (@tt = 1 OR @dc = 'CHO') THROW 52320, N'Kế hoạch đang chờ duyệt — rút lại trước khi sửa.', 1;
        IF @tt = 2 AND @dc IS NULL THROW 52321, N'Kế hoạch đã duyệt — bấm «Điều chỉnh kế hoạch» (có lý do) trước khi sửa.', 1;
        CREATE TABLE #n (Id UNIQUEIDENTIFIER PRIMARY KEY, Nhom CHAR(2) NOT NULL, ThuTu INT, MaDichVu NVARCHAR(20), HangMucHdId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, KhthId UNIQUEIDENTIFIER, NhomViec NVARCHAR(200), NoiDung NVARCHAR(500),
            DVT NVARCHAR(50), KhoiLuong DECIMAL(18, 4), CachTinh VARCHAR(10), ThoiGian DECIMAL(18, 4), DvThoiGian VARCHAR(10), DonGia DECIMAL(18, 4), VAT DECIMAL(5, 2), VatKhauTru BIT, TuNgay DATE, DenNgay DATE, NhomNS VARCHAR(10), CapBacId UNIQUEIDENTIFIER,
            NhanSuId UNIQUEIDENTIFIER, Thue BIT, LoaiTaiSanId UNIQUEIDENTIFIER, NhaCungCapId UNIQUEIDENTIFIER, BenChoThue NVARCHAR(300), ChungTuThue NVARCHAR(500), LoaiChiPhiId UNIQUEIDENTIFIER, GhiChu NVARCHAR(1000), ThanhTien DECIMAL(18, 0));
        INSERT #n SELECT ISNULL(TRY_CAST(x.Id AS UNIQUEIDENTIFIER), NEWID()), UPPER(x.Nhom), ROW_NUMBER() OVER (ORDER BY TRY_CAST(o.[key] AS INT)), LEFT(UPPER(NULLIF(LTRIM(x.MaDichVu), N'')), 20), TRY_CAST(x.HangMucHdId AS UNIQUEIDENTIFIER),
               TRY_CAST(x.CongViecId AS UNIQUEIDENTIFIER), TRY_CAST(x.KhthId AS UNIQUEIDENTIFIER), LEFT(x.NhomViec, 200), LEFT(LTRIM(RTRIM(x.NoiDung)), 500), LEFT(LTRIM(RTRIM(x.DVT)), 50), x.KhoiLuong,
               CASE WHEN UPPER(x.CachTinh) = 'THOIGIAN' THEN 'THOIGIAN' ELSE 'SANPHAM' END, x.ThoiGian, UPPER(LEFT(x.DvThoiGian, 10)), x.DonGia, x.VAT, x.VatKhauTru, TRY_CAST(NULLIF(x.TuNgay, N'') AS DATE), TRY_CAST(NULLIF(x.DenNgay, N'') AS DATE),
               LEFT(NULLIF(x.NhomNS, N''), 10), TRY_CAST(x.CapBacId AS UNIQUEIDENTIFIER), TRY_CAST(x.NhanSuId AS UNIQUEIDENTIFIER), CASE WHEN UPPER(x.Nhom) = 'MM' THEN ISNULL(x.Thue, 0) ELSE 0 END, TRY_CAST(x.LoaiTaiSanId AS UNIQUEIDENTIFIER),
               TRY_CAST(x.NhaCungCapId AS UNIQUEIDENTIFIER), LEFT(x.BenChoThue, 300), LEFT(x.ChungTuThue, 500), TRY_CAST(x.LoaiChiPhiId AS UNIQUEIDENTIFIER), LEFT(x.GhiChu, 1000), 0
        FROM OPENJSON(@json, '$.Dong') o CROSS APPLY OPENJSON(o.[value]) WITH (Id NVARCHAR(50), Nhom NVARCHAR(5), MaDichVu NVARCHAR(20), HangMucHdId NVARCHAR(50), CongViecId NVARCHAR(50), KhthId NVARCHAR(50), NhomViec NVARCHAR(200), NoiDung NVARCHAR(500),
               DVT NVARCHAR(50), KhoiLuong DECIMAL(18, 4), CachTinh NVARCHAR(10), ThoiGian DECIMAL(18, 4), DvThoiGian NVARCHAR(10), DonGia DECIMAL(18, 4), VAT DECIMAL(5, 2), VatKhauTru BIT, TuNgay NVARCHAR(30), DenNgay NVARCHAR(30), NhomNS NVARCHAR(10), CapBacId NVARCHAR(50),
               NhanSuId NVARCHAR(50), Thue BIT, LoaiTaiSanId NVARCHAR(50), NhaCungCapId NVARCHAR(50), BenChoThue NVARCHAR(300), ChungTuThue NVARCHAR(500), LoaiChiPhiId NVARCHAR(50), GhiChu NVARCHAR(1000)) x
        WHERE ISNULL(LTRIM(RTRIM(x.NoiDung)), N'') <> N'';
        IF EXISTS (SELECT 1 FROM #n WHERE Nhom NOT IN ('NS', 'MM', 'CK')) THROW 52322, N'Nhóm kế hoạch không hợp lệ.', 1;
        IF EXISTS (SELECT 1 FROM #n WHERE KhoiLuong < 0 OR ThoiGian < 0 OR DonGia < 0 OR VAT < 0 OR VAT > 100) THROW 52323, N'Khối lượng, thời gian, đơn giá không âm; VAT trong khoảng 0–100.', 1;
        IF EXISTS (SELECT 1 FROM #n WHERE DenNgay < TuNgay) THROW 51975, N'Có dòng «Đến ngày» trước «Từ ngày».', 1;
        DECLARE @thieuTg NVARCHAR(600) = (SELECT TOP 1 N'«' + NoiDung + N'»: đơn giá tính theo thời gian cần nhập thời gian.' FROM #n WHERE CachTinh = 'THOIGIAN' AND ISNULL(ThoiGian, 0) = 0 AND ISNULL(DonGia, 0) > 0);
        IF @thieuTg IS NOT NULL THROW 52324, @thieuTg, 1;
        IF EXISTS (SELECT 1 FROM #n t JOIN dbo.DUAN_KHTH_NGUONLUC n ON n.Id = t.Id WHERE n.DuAnId <> @iDuAnId) THROW 51976, N'Dữ liệu kế hoạch không thuộc dự án này.', 1;
        -- máy chủ tính lại, không nhận thành tiền từ máy khách
        UPDATE #n SET ThanhTien = ROUND(CAST(ISNULL(KhoiLuong, 0) AS DECIMAL(28, 4)) * CASE WHEN CachTinh = 'THOIGIAN' THEN ISNULL(ThoiGian, 0) ELSE 1 END * ISNULL(DonGia, 0), 0);
        UPDATE t SET HangMucHdId = NULL FROM #n t WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_HOPDONG_HANGMUC h WHERE h.Id = t.HangMucHdId AND h.DuAnId = @iDuAnId AND h.IsDeleted = 0);
        BEGIN TRAN;
            DECLARE @goc BIGINT = TRY_CAST(JSON_VALUE(@json, '$.PhienLuu') AS BIGINT), @nay BIGINT;
            SELECT @nay = ISNULL(MAX(Id), 0) FROM dbo.DUAN_KHTH_NGUONLUC_LS WITH (UPDLOCK, HOLDLOCK) WHERE DuAnId = @iDuAnId;
            IF @iIm = 0 AND ISNULL(@goc, 0) <> @nay
            BEGIN
                DECLARE @ai NVARCHAR(600) = (SELECT TOP 1 N'Kế hoạch vừa được ' + ISNULL(Nguoi, N'người khác') + N' lưu lúc ' + CONVERT(varchar(5), Ngay, 108) + N' — tải lại rồi nhập tiếp để không ghi đè.' FROM dbo.DUAN_KHTH_NGUONLUC_LS WHERE Id = @nay);
                SET @ai = ISNULL(@ai, N'Kế hoạch đã thay đổi — tải lại rồi nhập tiếp để không ghi đè.');
                THROW 52325, @ai, 1;
            END
            DECLARE @truoc NVARCHAR(MAX) = ISNULL((SELECT Id, Nhom, MaDichVu, HangMucHdId, CongViecId, KhthId, NhomViec, NoiDung, DVT, KhoiLuong, CachTinh, ThoiGian, DvThoiGian, DonGia, VAT, VatKhauTru, TuNgay, DenNgay, NhomNS, CapBacId, NhanSuId, Thue,
                LoaiTaiSanId, NhaCungCapId, BenChoThue, ChungTuThue, LoaiChiPhiId, GhiChu FROM dbo.DUAN_KHTH_NGUONLUC WHERE DuAnId = @iDuAnId ORDER BY ThuTu FOR JSON PATH), N'[]');
            INSERT dbo.DUAN_KHTH_NGUONLUC_LS (DuAnId, HanhDong, TruocKhi, TongCu, TongMoi, Nguoi)
            VALUES (@iDuAnId, @hd, @truoc, (SELECT SUM(ThanhTien) FROM dbo.DUAN_KHTH_NGUONLUC WHERE DuAnId = @iDuAnId), (SELECT SUM(ThanhTien) FROM #n), @u);
            DELETE n FROM dbo.DUAN_KHTH_NGUONLUC n WHERE n.DuAnId = @iDuAnId AND NOT EXISTS (SELECT 1 FROM #n t WHERE t.Id = n.Id);   -- bản trước giữ ở _LS
            UPDATE n SET Nhom = t.Nhom, ThuTu = t.ThuTu, MaDichVu = t.MaDichVu, HangMucHdId = t.HangMucHdId, CongViecId = t.CongViecId, KhthId = t.KhthId, NhomViec = t.NhomViec, NoiDung = t.NoiDung, DVT = t.DVT, KhoiLuong = t.KhoiLuong, CachTinh = t.CachTinh,
                ThoiGian = t.ThoiGian, DvThoiGian = t.DvThoiGian, DonGia = t.DonGia, ThanhTien = t.ThanhTien, VAT = t.VAT, VatKhauTru = t.VatKhauTru, TuNgay = t.TuNgay, DenNgay = t.DenNgay, NhomNS = t.NhomNS, CapBacId = t.CapBacId, NhanSuId = t.NhanSuId,
                Thue = t.Thue, LoaiTaiSanId = t.LoaiTaiSanId, NhaCungCapId = t.NhaCungCapId, BenChoThue = t.BenChoThue, ChungTuThue = t.ChungTuThue, LoaiChiPhiId = t.LoaiChiPhiId, GhiChu = t.GhiChu, NguoiSua = @u, NgaySua = GETDATE()
            FROM dbo.DUAN_KHTH_NGUONLUC n JOIN #n t ON t.Id = n.Id;
            INSERT dbo.DUAN_KHTH_NGUONLUC (Id, DuAnId, Nhom, ThuTu, MaDichVu, HangMucHdId, CongViecId, KhthId, NhomViec, NoiDung, DVT, KhoiLuong, CachTinh, ThoiGian, DvThoiGian, DonGia, ThanhTien, VAT, VatKhauTru, TuNgay, DenNgay, NhomNS, CapBacId, NhanSuId,
                Thue, LoaiTaiSanId, NhaCungCapId, BenChoThue, ChungTuThue, LoaiChiPhiId, GhiChu, NguoiSua)
            SELECT Id, @iDuAnId, Nhom, ThuTu, MaDichVu, HangMucHdId, CongViecId, KhthId, NhomViec, NoiDung, DVT, KhoiLuong, CachTinh, ThoiGian, DvThoiGian, DonGia, ThanhTien, VAT, VatKhauTru, TuNgay, DenNgay, NhomNS, CapBacId, NhanSuId,
                Thue, LoaiTaiSanId, NhaCungCapId, BenChoThue, ChungTuThue, LoaiChiPhiId, GhiChu, @u FROM #n t WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_NGUONLUC n WHERE n.Id = t.Id);
            EXEC dbo.sp_DUAN_KHTH_NguonLuc_DongBo @iDuAnId = @iDuAnId, @iNguoi = @u;
        COMMIT;
        IF @iIm = 1 RETURN;
        SET @lenh = 'DOC';
    END
    IF @lenh <> 'DOC' THROW 51977, N'Lệnh không hợp lệ.', 1;
    DECLARE @bd DATE, @kt DATE;
    SELECT @bd = CAST(COALESCE(ThoiGianBatDau, NgayBatDau) AS date), @kt = CAST(COALESCE(ThoiGianKetThuc, NgayBanGiao) AS date) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId;
    SELECT (SELECT
        CONVERT(varchar(10), @bd, 23) AS BatDau, CONVERT(varchar(10), @kt, 23) AS KetThuc,
        CASE WHEN @iXemHD = 1 THEN (SELECT CAST(GiaTriHD AS float) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId) END AS GiaTriHD,
        (SELECT ISNULL(MAX(Id), 0) FROM dbo.DUAN_KHTH_NGUONLUC_LS WHERE DuAnId = @iDuAnId) AS PhienLuu,
        -- định phí chung phân bổ: lấy từ kế hoạch tài chính (TC_KEHOACH_CHI_DUAN); chưa có → NULL = «Chưa xác định»
        (SELECT CAST(SUM(t.DinhPhi) AS float) FROM dbo.TC_KEHOACH_CHI_DUAN t WHERE t.DuAnId = @iDuAnId) AS DinhPhiChung,
        JSON_QUERY(ISNULL((SELECT h.Id, h.NoiDung, h.DVT, h.SoLuong, h.MaDichVu FROM dbo.DUAN_HOPDONG_HANGMUC h WHERE h.DuAnId = @iDuAnId AND h.IsDeleted = 0 AND ISNULL(h.LaConLai, 0) = 0 ORDER BY h.ThuTu FOR JSON PATH), N'[]')) AS HangMucHd,
        JSON_QUERY(ISNULL((SELECT n.Id, n.Nhom, n.MaDichVu, n.HangMucHdId, n.CongViecId, n.KhthId, n.NhomViec, n.NoiDung, n.DVT, CAST(n.KhoiLuong AS float) KhoiLuong, n.CachTinh, CAST(n.ThoiGian AS float) ThoiGian, n.DvThoiGian, CAST(n.DonGia AS float) DonGia,
                CAST(n.ThanhTien AS float) ThanhTien, CAST(n.VAT AS float) VAT, n.VatKhauTru, CONVERT(varchar(10), n.TuNgay, 23) TuNgay, CONVERT(varchar(10), n.DenNgay, 23) DenNgay, n.NhomNS, n.CapBacId, n.NhanSuId, n.Thue, n.LoaiTaiSanId, n.NhaCungCapId,
                n.BenChoThue, n.ChungTuThue, n.LoaiChiPhiId, n.GhiChu, CAST(tt.Chi AS float) ThucTe
            FROM dbo.DUAN_KHTH_NGUONLUC n OUTER APPLY (SELECT SUM(k.ThanhTienThucTe) Chi FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k WHERE k.DongKeHoachId = n.DongKeHoachId AND k.TrangThaiId = 1) tt
            WHERE n.DuAnId = @iDuAnId ORDER BY n.ThuTu FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS Dong,
        -- chưa có dòng nguồn lực: công việc đã có chi phí ở «Công việc & tiến độ» → gợi ý chuyển thành dòng (gắn công việc, tổng không đổi)
        JSON_QUERY(ISNULL((SELECT t.Id KhthId, t.CongViecId, t.TenGoi NoiDung, p.TenGoi NhomViec, ISNULL(p.MaDichVu, t.MaDichVu) MaDichVu, t.DVT, t.KhoiLuong, t.ChiPhi, CONVERT(varchar(10), t.TuNgay, 23) TuNgay, CONVERT(varchar(10), t.DenNgay, 23) DenNgay
            FROM dbo.DUAN_KEHOACH_THUCHIEN t LEFT JOIN dbo.DUAN_KEHOACH_THUCHIEN p ON p.Id = t.ChaId WHERE t.DuAnId = @iDuAnId AND ISNULL(t.ChiPhi, 0) > 0 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_THUCHIEN c WHERE c.ChaId = t.Id)
              AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_NGUONLUC n WHERE n.DuAnId = @iDuAnId) ORDER BY t.ThuTu FOR JSON PATH), N'[]')) AS GoiY,
        JSON_QUERY(ISNULL((SELECT t.Id, t.TenGoi, p.TenGoi Cha, ISNULL(p.MaDichVu, t.MaDichVu) MaDichVu FROM dbo.DUAN_KEHOACH_THUCHIEN t LEFT JOIN dbo.DUAN_KEHOACH_THUCHIEN p ON p.Id = t.ChaId WHERE t.DuAnId = @iDuAnId
              AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_THUCHIEN c WHERE c.ChaId = t.Id) ORDER BY t.ThuTu FOR JSON PATH), N'[]')) AS CongViecKh,
        JSON_QUERY(ISNULL((SELECT UPPER(l.Ma) Ma, l.TenGoi Ten FROM dbo.DM_LOAIDUAN l WHERE ISNULL(l.IsDeleted, 0) = 0 ORDER BY l.TenGoi FOR JSON PATH), N'[]')) AS PhanLoai,
        JSON_QUERY(ISNULL((SELECT l.Id, l.TenGoi Ten, l.DonViTinh DVT, l.DonGia FROM dbo.DM_LOAICHIPHI l WHERE ISNULL(l.IsDeleted, 0) = 0 ORDER BY l.MaChiPhi FOR JSON PATH), N'[]')) AS LoaiChiPhi,
        JSON_QUERY(ISNULL((SELECT c.CapBacId Id, c.Ten FROM dbo.fn_DUAN_DonGiaCapBac() c ORDER BY c.ThuTu FOR JSON PATH), N'[]')) AS CapBac,
        -- tài sản công ty theo loại: tổng, đang ở dự án khác, khấu hao tham khảo / tháng, nhu cầu trùng thời gian ở kế hoạch dự án khác
        JSON_QUERY(ISNULL((SELECT l.Id, l.TenGoi Ten, x.Tong, x.Ban, CAST(x.KhauHao AS float) KhauHaoThang FROM dbo.DM_LOAITAISAN l
            CROSS APPLY (SELECT SUM(ISNULL(NULLIF(s.SoLuong, 0), 1)) Tong, SUM(CASE WHEN s.DuAnHienTaiId IS NOT NULL AND s.DuAnHienTaiId <> @iDuAnId THEN ISNULL(NULLIF(s.SoLuong, 0), 1) ELSE 0 END) Ban,
                         ROUND(AVG(CASE WHEN s.NguyenGia > 0 AND s.TyLeKhauHao > 0 THEN s.NguyenGia * s.TyLeKhauHao / 100.0 / 12 END), 0) KhauHao
                         FROM dbo.THONGTINTAISAN s WHERE s.LoaiTaiSanId = l.Id AND ISNULL(s.IsDeleted, 0) = 0) x
            WHERE ISNULL(l.IsDeleted, 0) = 0 AND x.Tong > 0 ORDER BY x.Tong DESC FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS TaiSan,
        JSON_QUERY(ISNULL((SELECT n.LoaiTaiSanId, CAST(n.KhoiLuong AS float) SL, CONVERT(varchar(10), n.TuNgay, 23) TuNgay, CONVERT(varchar(10), n.DenNgay, 23) DenNgay, d.MaDuAn FROM dbo.DUAN_KHTH_NGUONLUC n JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = n.DuAnId AND ISNULL(d.IsDeleted, 0) = 0
            WHERE n.DuAnId <> @iDuAnId AND n.Nhom = 'MM' AND n.Thue = 0 AND n.LoaiTaiSanId IS NOT NULL AND n.DenNgay >= CAST(GETDATE() AS date) FOR JSON PATH), N'[]')) AS MayDuAnKhac
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
END
GO
/* ===== 6. Trạng thái kế hoạch = trạng thái Kế hoạch chi phí sẵn có (0 nháp · 1 chờ · 2 duyệt · 3/4 trả lại) — một nguồn với màn Kế hoạch chi phí.
     Người duyệt = fn_DUAN_KHCP_NguoiDuyet (quyền Duyệt màn Kế hoạch chi phí, admin phân công). ===== */
-- tổng dự toán của bản điều chỉnh = dòng lập ở màn Kế hoạch chi phí (giữ nguyên) + công việc + nguồn lực không gắn công việc, cộng % thưởng
CREATE OR ALTER FUNCTION dbo.fn_DUAN_KHTH_TongDieuChinh (@iDuAnId UNIQUEIDENTIFIER, @iKeHoachId UNIQUEIDENTIFIER) RETURNS FLOAT
AS
BEGIN
    DECLARE @t FLOAT =
        ISNULL((SELECT SUM(d.ThanhTien) FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d WHERE d.KeHoachId = @iKeHoachId AND d.IsDeleted = 0 AND ISNULL(d.GhiChu, N'') NOT LIKE N'[[]KHTT]%' AND ISNULL(d.GhiChu, N'') NOT LIKE N'[[]KHNL]%'
                AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_THUCHIEN t WHERE t.DuAnId = @iDuAnId AND t.DongKeHoachId = d.Id)), 0)
        + ISNULL((SELECT SUM(t.ChiPhi) FROM dbo.DUAN_KEHOACH_THUCHIEN t WHERE t.DuAnId = @iDuAnId AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_THUCHIEN c WHERE c.ChaId = t.Id)), 0)
        + ISNULL((SELECT SUM(n.ThanhTien) FROM dbo.DUAN_KHTH_NGUONLUC n WHERE n.DuAnId = @iDuAnId AND n.KhthId IS NULL), 0);
    RETURN @t + ROUND(@t * ISNULL((SELECT PhanTramThuong FROM dbo.DUAN_KEHOACH_CHIPHI WHERE Id = @iKeHoachId), 0) / 100.0, 2);
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHTH_Duyet
    @iLenh VARCHAR(20), @iDuAnId UNIQUEIDENTIFIER, @iDanhSach NVARCHAR(MAX) = NULL, @iNguoi NVARCHAR(256) = NULL, @iLaAdmin BIT = 0, @iSuaDuoc BIT = 0
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @lenh VARCHAR(20) = UPPER(ISNULL(@iLenh, 'DOC')), @kh UNIQUEIDENTIFIER, @tt INT, @tong FLOAT, @u NVARCHAR(256) = ISNULL(@iNguoi, N'system'), @lyDo NVARCHAR(1000) = LEFT(LTRIM(RTRIM(ISNULL(JSON_VALUE(@iDanhSach, '$.LyDo'), N''))), 1000);
    SELECT TOP 1 @kh = Id, @tt = ISNULL(TrangThai, 0), @tong = TongChiPhiKeHoach FROM dbo.DUAN_KEHOACH_CHIPHI WHERE DuAnId = @iDuAnId AND IsDeleted = 0 ORDER BY PhienBan DESC, NgaySua DESC;
    DECLARE @duyetDuoc BIT = CASE WHEN @iLaAdmin = 1 OR EXISTS (SELECT 1 FROM dbo.fn_DUAN_KHCP_NguoiDuyet(@iDuAnId) WHERE UserName = @u) THEN 1 ELSE 0 END;
    DECLARE @deNghi NVARCHAR(256) = (SELECT TOP 1 Nguoi FROM dbo.DUAN_KHTH_DUYET_LS WHERE DuAnId = @iDuAnId AND HanhDong = 'TRINH' ORDER BY Id DESC), @pb UNIQUEIDENTIFIER, @bao VARCHAR(10);
    DECLARE @dc VARCHAR(10) = dbo.fn_DUAN_KHTH_DieuChinh(@iDuAnId), @tongHl FLOAT = @tong, @anhK NVARCHAR(MAX), @anhN NVARCHAR(MAX), @ghiPb BIT = 0;
    IF @lenh <> 'DOC'
    BEGIN
        IF @kh IS NULL THROW 52330, N'Dự án chưa có kế hoạch — lập và lưu kế hoạch trước.', 1;
        IF @lenh IN ('TRINH', 'RUT', 'DIEUCHINH', 'HUYDC') AND @iSuaDuoc = 0 THROW 52331, N'Chỉ người chủ trì / quản lý dự án được trình và điều chỉnh kế hoạch.', 1;
        IF @lenh IN ('DUYET', 'TRALAI') AND @duyetDuoc = 0 THROW 52332, N'Bạn không có quyền duyệt kế hoạch của dự án này.', 1;
        BEGIN TRAN;
        SELECT @tt = ISNULL(TrangThai, 0), @tong = TongChiPhiKeHoach FROM dbo.DUAN_KEHOACH_CHIPHI WITH (UPDLOCK, HOLDLOCK) WHERE Id = @kh;
        SET @dc = dbo.fn_DUAN_KHTH_DieuChinh(@iDuAnId);   -- đọc lại sau khi khoá
        IF @dc IS NOT NULL SET @tong = dbo.fn_DUAN_KHTH_TongDieuChinh(@iDuAnId, @kh);
        IF @lenh = 'TRINH'
        BEGIN
            IF @tt = 1 OR @dc = 'CHO' THROW 52333, N'Kế hoạch đang chờ duyệt.', 1;
            IF @tt = 2 AND @dc IS NULL THROW 52334, N'Kế hoạch đã duyệt — bấm «Điều chỉnh kế hoạch» trước.', 1;
            IF ISNULL(@tong, 0) <= 0 THROW 52335, N'Tổng dự toán bằng 0 — nhập kế hoạch nhân sự, máy móc hoặc chi phí khác trước khi trình.', 1;
            IF @dc IS NULL UPDATE dbo.DUAN_KEHOACH_CHIPHI SET TrangThai = 1, LyDoKhongDuyet = NULL, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256) WHERE Id = @kh;
            SELECT @bao = 'CHO', @deNghi = @u;
        END
        ELSE IF @lenh = 'RUT'
        BEGIN
            IF @tt <> 1 AND ISNULL(@dc, '') <> 'CHO' THROW 52336, N'Chỉ rút lại được kế hoạch đang chờ duyệt.', 1;
            IF @dc IS NULL UPDATE dbo.DUAN_KEHOACH_CHIPHI SET TrangThai = 0, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256) WHERE Id = @kh;
        END
        ELSE IF @lenh = 'TRALAI'
        BEGIN
            IF @tt <> 1 AND ISNULL(@dc, '') <> 'CHO' THROW 52337, N'Kế hoạch không ở trạng thái chờ duyệt.', 1;
            IF @lyDo = N'' THROW 52338, N'Ghi nội dung cần điều chỉnh.', 1;
            IF @dc IS NULL UPDATE dbo.DUAN_KEHOACH_CHIPHI SET TrangThai = 3, LyDoKhongDuyet = @lyDo, NgaySua = GETDATE() WHERE Id = @kh;
            SET @bao = 'TRALAI';
        END
        ELSE IF @lenh = 'DUYET'
        BEGIN
            IF @tt <> 1 AND ISNULL(@dc, '') <> 'CHO' THROW 52337, N'Kế hoạch không ở trạng thái chờ duyệt.', 1;
            IF @dc IS NOT NULL
            BEGIN   -- tới đây bản điều chỉnh mới thay bản đang hiệu lực: mở khoá trong cùng giao dịch rồi ghi sang Kế hoạch chi phí
                UPDATE dbo.DUAN_KEHOACH_CHIPHI SET TrangThai = 0 WHERE Id = @kh;
                IF EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_THUCHIEN WHERE DuAnId = @iDuAnId) OR EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET WHERE KeHoachId = @kh AND IsDeleted = 0 AND GhiChu LIKE N'[[]KHTT]%')
                    EXEC dbo.sp_DUAN_KeHoachThucHien @iLenh = 'DONGBO', @iDuAnId = @iDuAnId, @iNguoi = @u, @iIm = 1;
                EXEC dbo.sp_DUAN_KHTH_NguonLuc_DongBo @iDuAnId = @iDuAnId, @iNguoi = @u;
                SELECT @tong = TongChiPhiKeHoach FROM dbo.DUAN_KEHOACH_CHIPHI WHERE Id = @kh;
            END
            UPDATE dbo.DUAN_KEHOACH_CHIPHI SET TrangThai = 2, NguoiDuyet = LEFT(@u, 256), NgayDuyet = GETDATE(), LyDoKhongDuyet = NULL WHERE Id = @kh;
            SELECT @bao = 'DUYET', @ghiPb = 1;
        END
        ELSE IF @lenh = 'DIEUCHINH'
        BEGIN
            IF @tt <> 2 OR @dc IS NOT NULL THROW 52339, N'Chỉ điều chỉnh kế hoạch đã duyệt — kế hoạch này đang sửa được hoặc đang chờ duyệt.', 1;
            IF @lyDo = N'' THROW 52340, N'Điều chỉnh kế hoạch cần ghi lý do.', 1;
            -- Kế hoạch chi phí giữ nguyên «đã duyệt»; chụp bản đang hiệu lực để «Bỏ điều chỉnh» quay lại đúng bản này
            SET @anhK = ISNULL((SELECT Id, ChaId, HangMucHdId, CongViecId, TenGoi, DVT, KhoiLuong, NangSuat, NhanSu, MayMoc, CONVERT(varchar(10), TuNgay, 23) TuNgay, CONVERT(varchar(10), DenNgay, 23) DenNgay, ChiPhi, GhiChu, DongKeHoachId, HopDongId, MaDichVu
                FROM dbo.DUAN_KEHOACH_THUCHIEN WHERE DuAnId = @iDuAnId ORDER BY ThuTu FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]');
            SET @anhN = ISNULL((SELECT * FROM dbo.DUAN_KHTH_NGUONLUC WHERE DuAnId = @iDuAnId ORDER BY ThuTu FOR JSON PATH), N'[]');
            IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_PHIENBAN WHERE DuAnId = @iDuAnId AND Loai = 'GOC' AND IsDelete = 0) SET @ghiPb = 1;   -- duyệt ở màn khác, chưa có phiên bản gốc
        END
        ELSE IF @lenh = 'HUYDC'
        BEGIN
            IF @dc IS NULL THROW 52341, N'Không có bản điều chỉnh đang mở.', 1;
            IF @dc = 'CHO' THROW 52342, N'Bản điều chỉnh đang chờ duyệt — rút lại trước.', 1;
            SELECT TOP 1 @anhK = AnhKhth, @anhN = AnhNl FROM dbo.DUAN_KHTH_DUYET_LS WHERE DuAnId = @iDuAnId AND KeHoachId = @kh AND HanhDong = 'DIEUCHINH' AND AnhKhth IS NOT NULL ORDER BY Id DESC;
            DECLARE @jK NVARCHAR(MAX) = N'{"Dong":' + @anhK + N'}', @jN NVARCHAR(MAX) = N'{"Dong":' + @anhN + N'}';
            -- công việc trước (dòng nguồn lực gắn vào công việc), rồi nguồn lực; không có nguồn lực thì đặt lại chi phí gõ ở công việc
            EXEC dbo.sp_DUAN_KeHoachThucHien @iLenh = 'LUU', @iDuAnId = @iDuAnId, @iDanhSach = @jK, @iNguoi = @u, @iIm = 1;
            IF @anhN <> N'[]' OR EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_NGUONLUC WHERE DuAnId = @iDuAnId)
                EXEC dbo.sp_DUAN_KHTH_NguonLuc @iLenh = 'LUU', @iDuAnId = @iDuAnId, @iDanhSach = @jN, @iNguoi = @u, @iIm = 1;
            IF @anhN = N'[]' EXEC dbo.sp_DUAN_KeHoachThucHien @iLenh = 'LUU', @iDuAnId = @iDuAnId, @iDanhSach = @jK, @iNguoi = @u, @iIm = 1;
            UPDATE n SET DongKeHoachId = j.DongKeHoachId FROM dbo.DUAN_KHTH_NGUONLUC n JOIN OPENJSON(@anhN) WITH (Id UNIQUEIDENTIFIER, DongKeHoachId UNIQUEIDENTIFIER) j ON j.Id = n.Id WHERE n.DuAnId = @iDuAnId;   -- giữ liên kết khoản chi thực tế
            SELECT @anhK = NULL, @anhN = NULL, @tong = @tongHl;
        END
        ELSE THROW 51977, N'Lệnh không hợp lệ.', 1;
        IF @ghiPb = 1
        BEGIN   -- phiên bản bất biến (cùng bảng «Phiên bản & so sánh»): lần duyệt đầu = kế hoạch gốc, các lần sau = điều chỉnh
            DECLARE @loai VARCHAR(10) = CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_PHIENBAN WHERE DuAnId = @iDuAnId AND Loai = 'GOC' AND IsDelete = 0) THEN 'DIEUCHINH' ELSE 'GOC' END;
            DECLARE @stt INT = 1 + ISNULL((SELECT MAX(SoThuTu) FROM dbo.DUAN_KHTH_PHIENBAN WHERE DuAnId = @iDuAnId AND Loai = @loai), 0);
            DECLARE @ldDc NVARCHAR(1000) = CASE WHEN @loai = 'DIEUCHINH' THEN (SELECT TOP 1 LyDo FROM dbo.DUAN_KHTH_DUYET_LS WHERE DuAnId = @iDuAnId AND HanhDong = 'DIEUCHINH' ORDER BY Id DESC) END;
            SET @pb = NEWID();
            INSERT dbo.DUAN_KHTH_PHIENBAN (Id, DuAnId, Loai, SoThuTu, Ten, GhiChu, NoiDung, TongChiPhi, TongGiaTri, NguoiTao)
            SELECT @pb, @iDuAnId, @loai, @stt, CASE @loai WHEN 'GOC' THEN N'Kế hoạch gốc' ELSE N'Điều chỉnh ' + CAST(@stt AS NVARCHAR(10)) END, COALESCE(NULLIF(@ldDc, N''), N'Đã phê duyệt'),
                   (SELECT JSON_QUERY(ISNULL((SELECT Id, ChaId, TenGoi, CongViecId, MaDichVu, HangMucHdId, DVT, KhoiLuong, NhanSu, MayMoc, TuNgay, DenNgay, ChiPhi FROM dbo.DUAN_KEHOACH_THUCHIEN WHERE DuAnId = @iDuAnId ORDER BY ThuTu FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS Dong,
                           JSON_QUERY(ISNULL((SELECT * FROM dbo.DUAN_KHTH_NGUONLUC WHERE DuAnId = @iDuAnId ORDER BY ThuTu FOR JSON PATH), N'[]')) AS NguonLuc FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   @tong, (SELECT GiaTriHD FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId), LEFT(@u, 100);
        END
        INSERT dbo.DUAN_KHTH_DUYET_LS (DuAnId, KeHoachId, PhienBanId, HanhDong, LyDo, TongTruoc, TongSau, NguoiDeNghi, Nguoi, AnhKhth, AnhNl)
        VALUES (@iDuAnId, @kh, @pb, @lenh, NULLIF(@lyDo, N''), CASE WHEN @dc IS NOT NULL THEN @tongHl ELSE (SELECT TOP 1 TongChiPhi FROM dbo.DUAN_KHTH_PHIENBAN WHERE DuAnId = @iDuAnId AND IsDelete = 0 AND Loai <> 'DUTOAN' AND Id <> ISNULL(@pb, '00000000-0000-0000-0000-000000000000') ORDER BY NgayTao DESC) END, @tong, @deNghi, @u, @anhK, @anhN);
        COMMIT;
        IF @bao IS NOT NULL   -- chuông qua kênh sẵn có; lỗi chuông không làm hỏng việc duyệt
        BEGIN TRY
            IF @dc IS NULL OR @bao = 'DUYET'
            BEGIN DECLARE @bo TABLE (n INT); INSERT @bo EXEC dbo.sp_DUAN_KHCP_Duyet_ThongBao @iKeHoachId = @kh, @iLoai = @bao, @iNguoi = @u, @iNguoiNhan = @deNghi; END
            ELSE
            BEGIN   -- bản điều chỉnh: Kế hoạch chi phí còn giữ số đã duyệt nên báo riêng kèm tổng cũ → mới
                DECLARE @maDa NVARCHAR(255) = (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId), @ten NVARCHAR(300) = ISNULL((SELECT TOP 1 LTRIM(RTRIM(CONCAT(HoLot, N' ', Ten))) FROM dbo.TAIKHOAN WHERE UserName = @u), @u);
                DECLARE @soTien NVARCHAR(200) = N' (tổng ' + REPLACE(FORMAT(ISNULL(@tongHl, 0), N'#,0'), N',', N'.') + N' → ' + REPLACE(FORMAT(ISNULL(@tong, 0), N'#,0'), N',', N'.') + N' đ)';
                CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(3000), Url NVARCHAR(1000), MucDo VARCHAR(10), Khoa NVARCHAR(200));
                INSERT #NhacGui SELECT t.Id, CASE @bao WHEN 'CHO' THEN N'Điều chỉnh kế hoạch chờ bạn duyệt: ' ELSE N'Điều chỉnh kế hoạch cần sửa: ' END + ISNULL(@maDa, N''),
                       LEFT(@ten + CASE @bao WHEN 'CHO' THEN N' trình bản điều chỉnh kế hoạch' ELSE N' yêu cầu sửa bản điều chỉnh kế hoạch' END + @soTien + N'. Bản đã duyệt vẫn có hiệu lực.' + CASE WHEN @bao = 'TRALAI' THEN N' Nội dung: ' + @lyDo
                            ELSE ISNULL(N' Lý do: ' + (SELECT TOP 1 LyDo FROM dbo.DUAN_KHTH_DUYET_LS WHERE DuAnId = @iDuAnId AND HanhDong = 'DIEUCHINH' ORDER BY Id DESC), N'') END, 3000),
                       N'/QuanLyDuAn/Index?sua=' + CAST(@iDuAnId AS NVARCHAR(36)) + N'&kh=2', CASE @bao WHEN 'CHO' THEN 'warn' ELSE 'bad' END, N'KHTHDC_' + @bao + N'|' + CAST(@iDuAnId AS NVARCHAR(36)) + N'|' + CONVERT(VARCHAR(19), GETDATE(), 126)
                FROM dbo.TAIKHOAN t WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.UserName <> @u AND ((@bao = 'CHO' AND EXISTS (SELECT 1 FROM dbo.fn_DUAN_KHCP_NguoiDuyet(@iDuAnId) n WHERE n.UserId = t.Id)) OR (@bao = 'TRALAI' AND t.UserName = @deNghi));
                DECLARE @bo2 TABLE (n INT); INSERT @bo2 EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'khcp-duyet', @iLoaiNhac = N'NHAC';
            END
        END TRY BEGIN CATCH IF XACT_STATE() = -1 ROLLBACK; END CATCH
        SELECT @tt = TrangThai, @tongHl = TongChiPhiKeHoach FROM dbo.DUAN_KEHOACH_CHIPHI WHERE Id = @kh;
        SET @dc = dbo.fn_DUAN_KHTH_DieuChinh(@iDuAnId);
    END
    SET @tong = CASE WHEN @dc IS NOT NULL THEN dbo.fn_DUAN_KHTH_TongDieuChinh(@iDuAnId, @kh) ELSE @tongHl END;
    DECLARE @cuoi VARCHAR(12) = (SELECT TOP 1 HanhDong FROM dbo.DUAN_KHTH_DUYET_LS WHERE DuAnId = @iDuAnId AND HanhDong NOT IN ('TRINH', 'RUT') ORDER BY Id DESC);
    SELECT (SELECT CASE WHEN @kh IS NULL THEN 'CHUACO' WHEN @dc = 'CHO' THEN 'CHODUYET' WHEN @dc = 'TRALAI' THEN 'YEUCAUDC' WHEN @dc = 'NHAP' THEN 'DIEUCHINH' WHEN @tt = 1 THEN 'CHODUYET' WHEN @tt = 2 THEN 'DADUYET' WHEN @tt IN (3, 4) THEN 'YEUCAUDC' WHEN @cuoi = 'DIEUCHINH' THEN 'DIEUCHINH' ELSE 'NHAP' END AS TrangThai,
        @duyetDuoc AS DuyetDuoc, @iSuaDuoc AS SuaDuoc, @tong AS Tong, CAST(CASE WHEN @dc IS NULL THEN 0 ELSE 1 END AS bit) AS DangDieuChinh, @tongHl AS TongHieuLuc,
        (SELECT NguoiDuyet FROM dbo.DUAN_KEHOACH_CHIPHI WHERE Id = @kh) NguoiDuyet, (SELECT CONVERT(varchar(16), NgayDuyet, 120) FROM dbo.DUAN_KEHOACH_CHIPHI WHERE Id = @kh) NgayDuyet, CASE WHEN @dc = 'TRALAI' THEN (SELECT TOP 1 LyDo FROM dbo.DUAN_KHTH_DUYET_LS WHERE DuAnId = @iDuAnId AND HanhDong = 'TRALAI' ORDER BY Id DESC) ELSE (SELECT LyDoKhongDuyet FROM dbo.DUAN_KEHOACH_CHIPHI WHERE Id = @kh AND TrangThai IN (3, 4)) END LyDoTraLai,
        JSON_QUERY(ISNULL((SELECT TOP 30 HanhDong, LyDo, CAST(TongTruoc AS float) TongTruoc, CAST(TongSau AS float) TongSau, NguoiDeNghi, Nguoi, CONVERT(varchar(16), Ngay, 120) Ngay FROM dbo.DUAN_KHTH_DUYET_LS WHERE DuAnId = @iDuAnId ORDER BY Id DESC FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS LichSu
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
END
GO
