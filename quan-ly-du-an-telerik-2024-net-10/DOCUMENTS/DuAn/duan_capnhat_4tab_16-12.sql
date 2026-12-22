/* =====================================================================================================
   duan_capnhat_4tab_16-12.sql — «Cập nhật dự án» 4 tab theo thiết kế 16/12/2026 (DOCUMENTS/DuAn/DacTa_CapNhatDuAn_4Tab_16-12.md)
     · Chỉ THÊM cột trống + bảng phụ; không xoá / đổi dữ liệu cũ. Idempotent (CREATE OR ALTER, IF … IS NULL).
     · sp_DUAN_HopDongGiaTri / sp_DUAN_KeHoachThucHien sinh từ định nghĩa đang chạy (DEV = PROD md5 EC646253 / 2497C3EF).
     · Phục hồi 3 thủ tục cũ: duan_capnhat_4tab_phuchoi_16-12.sql (bảng / cột thêm để nguyên, không ảnh hưởng bản cũ).
   TÌNH TRẠNG: xem cuối tệp.
   ===================================================================================================== */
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
/* sp_DUAN_HopDongGiaTri: sinh từ định nghĩa đang chạy (DEV = PROD md5 A308B10C), thanh toán theo tỷ lệ: dòng có % riêng giữ khối lượng FE gửi (bảng giá bao nhiêu dòng thanh toán bấy nhiêu dòng) */
/* 14/12/2026 — Đợt A2 (sau thử kỹ luồng): đợt đã thu / đã đề nghị thanh toán giữ nguyên tỷ lệ, khối lượng, số tiền khi lưu lại bảng giá
   (trước: tỷ lệ mới vẫn được dùng để kiểm 100% → tổng các đợt lưu xuống lệch; đợt đã đề nghị vẫn bị ghi đè số tiền).
   Sinh từ định nghĩa đang chạy (bản trước md5 19BF2D12). Idempotent. ĐỪNG sửa chú thích này; tình trạng ghi cuối tệp. */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_HopDongGiaTri
    @iLenh     VARCHAR(20),
    @iDuAnId   UNIQUEIDENTIFIER,
    @iDanhSach NVARCHAR(MAX) = NULL,
    @iNguoi    NVARCHAR(256) = NULL,
    @iXemHD    BIT = 0
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF ISNULL(@iXemHD, 0) = 0 THROW 51950, N'Chỉ CEO / người toàn quyền Quản lý dự án / Kế toán xem và sửa giá trị hợp đồng.', 1;
    IF @iDuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND ISNULL(IsDeleted, 0) = 0)
        THROW 51951, N'Không tìm thấy dự án — lưu Thông tin chung trước.', 1;
    DECLARE @lenh VARCHAR(20) = UPPER(ISNULL(@iLenh, 'DOC')), @u NVARCHAR(256) = LEFT(ISNULL(NULLIF(@iNguoi, N''), N'system'), 256);
    /* 14/12 thanh toán theo từng hợp đồng: đợt / điều khoản kiểu cũ (chung dự án) thuộc hợp đồng đầu tiên */
    DECLARE @hd1 UNIQUEIDENTIFIER = (SELECT TOP 1 h.Id FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = @iDuAnId AND ISNULL(h.IsDeleted, 0) = 0 ORDER BY h.NgayTao, h.Id);

    IF @lenh = 'LICHSU'
    BEGIN
        SELECT (SELECT TOP 30 Id, HanhDong, LyDo, TongCu, TongMoi, Nguoi, CONVERT(varchar(16), Ngay, 120) Ngay
                FROM dbo.DUAN_HOPDONG_GIATRI_LS WHERE DuAnId = @iDuAnId ORDER BY Id DESC FOR JSON PATH) AS Json;
        RETURN;
    END

    DECLARE @json NVARCHAR(MAX) = @iDanhSach;
    IF @lenh = 'PHUCHOI'
    BEGIN
        DECLARE @lsId BIGINT = TRY_CAST(JSON_VALUE(@iDanhSach, '$.LsId') AS BIGINT);
        SELECT @json = TruocKhi FROM dbo.DUAN_HOPDONG_GIATRI_LS WHERE Id = @lsId AND DuAnId = @iDuAnId;
        IF @json IS NULL THROW 51952, N'Không tìm thấy lần lưu cần phục hồi.', 1;
        SET @lenh = 'LUU';
    END

    /* bản đọc hiện tại (dùng cho DOC và làm bản chụp trước khi LUU) */
    DECLARE @phien BIGINT = (SELECT ISNULL(MAX(Id), 0) FROM dbo.DUAN_HOPDONG_GIATRI_LS WHERE DuAnId = @iDuAnId);
    DECLARE @doc NVARCHAR(MAX) = (SELECT @phien AS PhienLuu, (SELECT TOP 1 k.TrangThai FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.DuAnId = @iDuAnId AND k.IsDeleted = 0 ORDER BY k.PhienBan DESC, k.NgaySua DESC) AS TrangThaiKh,
        JSON_QUERY((SELECT CAST(da.GiaTriHD AS float) GiaTriHD, da.TenDuAn, da.MaDuAn FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) AS DuAn,
        JSON_QUERY((SELECT dk.SoDot, dk.TyLeTamUng, dk.DonGiaGomVAT, dk.PhuongThuc, CAST(dk.VATChung AS float) VATChung FROM dbo.DUAN_HOPDONG_DIEUKHOAN dk WHERE dk.DuAnId = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) AS DieuKhoan,
        JSON_QUERY(ISNULL((SELECT g.Id HopDongId,
                CASE WHEN k.HopDongId IS NOT NULL THEN k.SoDot WHEN g.Id = @hd1 THEN dk.SoDot END SoDot,
                CASE WHEN k.HopDongId IS NOT NULL THEN k.TyLeTamUng WHEN g.Id = @hd1 THEN dk.TyLeTamUng END TyLeTamUng,
                CASE WHEN k.HopDongId IS NOT NULL THEN k.PhuongThuc WHEN g.Id = @hd1 THEN dk.PhuongThuc END PhuongThuc, k.TyLeGiuLai, ISNULL(k.ThuHoiTU, 'DON') ThuHoiTU
            FROM dbo.DUAN_QUANLYDUAN_HOPDONG g LEFT JOIN dbo.DUAN_HOPDONG_DIEUKHOAN_HD k ON k.HopDongId = g.Id
            LEFT JOIN dbo.DUAN_HOPDONG_DIEUKHOAN dk ON dk.DuAnId = @iDuAnId
            WHERE g.DuAnId = @iDuAnId AND ISNULL(g.IsDeleted, 0) = 0 ORDER BY g.NgayTao, g.Id FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS DieuKhoanHd,
        (SELECT h.Id, h.ThuTu, h.NoiDung, h.DVT, h.SoLuong, h.DonGia, h.VAT, h.CongViecId, h.HopDongId, h.MaDichVu, h.LaConLai FROM dbo.DUAN_HOPDONG_HANGMUC h
         WHERE h.DuAnId = @iDuAnId AND h.IsDeleted = 0 ORDER BY h.ThuTu FOR JSON PATH, INCLUDE_NULL_VALUES) AS HangMuc,
        JSON_QUERY(ISNULL((SELECT g.Id, g.SoHopDong, g.TenHopDong, g.GiaTriHopDong,
                JSON_QUERY((SELECT N'[' + STRING_AGG(N'"' + STRING_ESCAPE(v.MaDichVu, 'json') + N'"', N',') WITHIN GROUP (ORDER BY v.ThuTu, v.MaDichVu) + N']'
                            FROM dbo.DUAN_HOPDONG_DICHVU v WHERE v.HopDongId = g.Id)) DichVu
            FROM dbo.DUAN_QUANLYDUAN_HOPDONG g
         WHERE g.DuAnId = @iDuAnId AND ISNULL(g.IsDeleted, 0) = 0 ORDER BY g.NgayTao, g.Id FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS HopDong,
        /* 14/12: công việc đã dự trù («Dự trù công việc» Kế hoạch chi phí) theo hạng mục chính — loại của dự án (tầng 2) trước, nhóm chuẩn danh mục (tầng 1) sau */
        JSON_QUERY(ISNULL((SELECT t.CongViecId, MAX(cv.TenGoi) TenGoi, CAST(NULL AS nvarchar(50)) DVT, CAST(SUM(ISNULL(t.KhoiLuong, 0)) AS float) KhoiLuong,
                CAST(SUM(ISNULL(t.ChiPhi, 0)) AS float) ThanhTien,
                UPPER(COALESCE(MAX(p.MaDichVu),
                    (SELECT TOP 1 l.Ma FROM dbo.DUAN_KHOAN_LOAI_CV x JOIN dbo.DUAN_KHOAN_LOAI k ON k.Id = x.KhoanLoaiId AND k.DuAnId = @iDuAnId AND k.IsDeleted = 0
                       JOIN dbo.DM_LOAIDUAN l ON l.Id = k.LoaiDuAnId WHERE x.CongViecId = t.CongViecId ORDER BY k.ThuTu),
                    (SELECT TOP 1 l.Ma FROM dbo.DM_LOAIDUAN_CONGVIEC m JOIN dbo.DM_LOAIDUAN l ON l.Id = m.LoaiDuAnId WHERE m.CongViecId = t.CongViecId ORDER BY m.ThuTu, l.Ma))) MaDichVu
         FROM dbo.DUAN_KEHOACH_THUCHIEN t JOIN dbo.DM_CONGVIEC cv ON cv.Id = t.CongViecId LEFT JOIN dbo.DUAN_KEHOACH_THUCHIEN p ON p.Id = t.ChaId   /* 14/12: nguồn = Kế hoạch thực hiện tab 03 (tách rời Kế hoạch chi phí) */
         WHERE t.DuAnId = @iDuAnId GROUP BY t.CongViecId FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS DuTru,
        (SELECT d.Id, CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG g WHERE g.Id = d.HopDongId AND g.DuAnId = @iDuAnId AND ISNULL(g.IsDeleted, 0) = 0) THEN d.HopDongId
                     WHEN NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG g WHERE g.Id = d.HopDongId AND g.DuAnId = @iDuAnId) THEN @hd1 END HopDongId, ISNULL(d.SoDot, 0) SoDot, d.LoaiDot, d.TenDot, d.MocDieuKien, d.TyLePhanTram TyLe, d.SoTien, d.DaThanhToan,
                CASE WHEN d.DeNghiThanhToanId IS NOT NULL OR ISNULL(d.DaThanhToan, 0) = 1 THEN 1 ELSE 0 END DaThu, CONVERT(varchar(10), d.NgayDuKien, 23) NgayDuKien, CAST(1 AS bit) CoNgay,
                CAST(CASE WHEN d.DeNghiThanhToanId IS NOT NULL THEN 1 ELSE 0 END AS bit) CoDeNghi, CONVERT(varchar(10), d.NgayThucTe, 23) NgayThucTe,
                CONVERT(varchar(10), d.NgayNghiemThuDuKien, 23) NgayNghiemThuDuKien, CAST(d.TyLeToiThieu AS float) TyLeToiThieu, CAST(d.TyLeThuHoi AS float) TyLeThuHoi, CAST(1 AS bit) CoNt,   /* 16/12 tab 03 */
                /* 16/12 đã thu = phiếu thu phân hệ Tài chính (cùng cách sp_TC_Thu): cấn trừ KT_HOPDONG_THUTRUOC, không có thì đợt đánh dấu đã thu */
                CAST(ISNULL((SELECT SUM(t.SoTien) FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.DotThanhToanId = d.Id AND t.Loai = 'CANTRU' AND ISNULL(t.IsDeleted, 0) = 0), CASE WHEN d.DaThanhToan = 1 OR d.NgayThucTe IS NOT NULL THEN d.SoTien ELSE 0 END) AS float) SoDaThu,   /* 14/12 Đợt A: tình trạng đợt */   /* 14/12 đối chiếu kế hoạch ↔ mốc đợt */
                (SELECT k.HangMucId, k.KhoiLuong FROM dbo.DUAN_HOPDONG_DOT_KL k WHERE k.DotId = d.Id FOR JSON PATH) AS KL
         FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d
         WHERE d.DuAnId = @iDuAnId AND ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.LoaiDot, 2) IN (1, 2)
         ORDER BY CASE WHEN d.LoaiDot = 1 THEN 0 ELSE 1 END, d.SoDot FOR JSON PATH, INCLUDE_NULL_VALUES) AS Dot
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);

    IF @lenh = 'DOC' BEGIN SELECT @doc AS Json; RETURN; END
    IF @lenh <> 'LUU' THROW 51953, N'Lệnh không hợp lệ.', 1;
    IF ISJSON(@json) <> 1 THROW 51954, N'Dữ liệu lưu không hợp lệ.', 1;
    /* 16/12 chống lưu đè: giao diện gửi lại PhienLuu đã đọc; người khác lưu xen vào → từ chối (phục hồi không xét) */
    DECLARE @phucHoi BIT = CASE WHEN UPPER(@iLenh) = 'PHUCHOI' THEN 1 ELSE 0 END, @lyDo NVARCHAR(1000) = NULLIF(LEFT(LTRIM(RTRIM(JSON_VALUE(@json, '$.LyDo'))), 1000), N'');
    DECLARE @phienGoc BIGINT = TRY_CAST(JSON_VALUE(@json, '$.PhienLuu') AS BIGINT);
    IF @phucHoi = 0 AND @phienGoc IS NOT NULL AND @phienGoc <> @phien
    BEGIN
        DECLARE @msgPh NVARCHAR(600) = (SELECT TOP 1 N'Giá trị hợp đồng vừa được ' + ISNULL(Nguoi, N'người khác') + N' lưu lúc ' + CONVERT(varchar(5), Ngay, 108) + N' — tải lại rồi nhập tiếp để không ghi đè.' FROM dbo.DUAN_HOPDONG_GIATRI_LS WHERE Id = @phien);
        THROW 51968, @msgPh, 1;
    END

    DECLARE @gomVat BIT = ISNULL(TRY_CAST(JSON_VALUE(@json, '$.DieuKhoan.DonGiaGomVAT') AS BIT), ISNULL(TRY_CAST(JSON_VALUE(@json, '$.DonGiaGomVAT') AS BIT), 1)),
            @soDot INT = TRY_CAST(ISNULL(JSON_VALUE(@json, '$.DieuKhoan.SoDot'), JSON_VALUE(@json, '$.SoDot')) AS INT),
            @tamUng FLOAT = TRY_CAST(ISNULL(JSON_VALUE(@json, '$.DieuKhoan.TyLeTamUng'), JSON_VALUE(@json, '$.TyLeTamUng')) AS FLOAT),
            @pt VARCHAR(20) = UPPER(ISNULL(ISNULL(JSON_VALUE(@json, '$.DieuKhoan.PhuongThuc'), JSON_VALUE(@json, '$.PhuongThuc')), 'TYLE'));
    DECLARE @vatChung DECIMAL(5, 2) = TRY_CAST(TRY_CAST(JSON_VALUE(@json, '$.DieuKhoan.VATChung') AS FLOAT) AS DECIMAL(5, 2));   /* 16/12 bản lịch sử ghi số kiểu 8.0e+000: đọc thẳng DECIMAL ra NULL */
    IF @pt NOT IN ('TYLE', 'KHOILUONG') SET @pt = 'TYLE';
    IF @soDot IS NOT NULL AND (@soDot < 0 OR @soDot > 24) THROW 51955, N'Số đợt thanh toán từ 0 đến 24.', 1;
    IF @tamUng IS NOT NULL AND (@tamUng < 0 OR @tamUng > 100) THROW 51956, N'Tỷ lệ tạm ứng từ 0 đến 100%.', 1;

    CREATE TABLE #hm (Id UNIQUEIDENTIFIER PRIMARY KEY, ThuTu INT, NoiDung NVARCHAR(500), DVT NVARCHAR(50), SoLuong FLOAT, DonGia FLOAT, VAT FLOAT, Truoc FLOAT, Sau FLOAT, CongViecId UNIQUEIDENTIFIER, CoCv BIT, HopDongId UNIQUEIDENTIFIER, MaDichVu NVARCHAR(20), CoHd BIT, LaConLai BIT);
    INSERT #hm (Id, ThuTu, NoiDung, DVT, SoLuong, DonGia, VAT, CongViecId, CoCv, HopDongId, MaDichVu, CoHd, LaConLai)
    SELECT ISNULL(TRY_CAST(j.Id AS UNIQUEIDENTIFIER), NEWID()), ROW_NUMBER() OVER (ORDER BY TRY_CAST(j.[key] AS INT)),
           LEFT(LTRIM(RTRIM(j.NoiDung)), 500), LEFT(LTRIM(RTRIM(j.DVT)), 50), j.SoLuong, j.DonGia, j.VAT, (SELECT c.Id FROM dbo.DM_CONGVIEC c WHERE c.Id = TRY_CAST(j.CongViecId AS UNIQUEIDENTIFIER)), j.CoCv,
           TRY_CAST(j.HopDongId AS UNIQUEIDENTIFIER), (SELECT TOP 1 UPPER(l.Ma) FROM dbo.DM_LOAIDUAN l WHERE UPPER(l.Ma) = UPPER(LTRIM(RTRIM(j.MaDichVu)))), j.CoHd, CASE WHEN j.LaConLai = 1 THEN 1 END
    FROM (SELECT o.[key], x.*, q.CoCv, q.CoHd FROM OPENJSON(@json, '$.HangMuc') o
          CROSS APPLY OPENJSON(o.[value]) WITH (Id NVARCHAR(50), NoiDung NVARCHAR(500), DVT NVARCHAR(50), SoLuong FLOAT, DonGia FLOAT, VAT FLOAT, CongViecId NVARCHAR(50), HopDongId NVARCHAR(50), MaDichVu NVARCHAR(20), LaConLai BIT) x
          CROSS APPLY (SELECT CASE WHEN EXISTS (SELECT 1 FROM OPENJSON(o.[value]) z WHERE z.[key] = 'CongViecId') THEN 1 ELSE 0 END CoCv,
                                     CASE WHEN EXISTS (SELECT 1 FROM OPENJSON(o.[value]) z WHERE z.[key] = 'HopDongId') THEN 1 ELSE 0 END CoHd) q) j
    WHERE ISNULL(LTRIM(RTRIM(j.NoiDung)), N'') <> N'';
    IF EXISTS (SELECT 1 FROM #hm WHERE ISNULL(SoLuong, 0) < 0 OR ISNULL(DonGia, 0) < 0 OR ISNULL(VAT, 0) < 0 OR ISNULL(VAT, 0) > 100)
        THROW 51957, N'Số lượng / đơn giá không âm, VAT từ 0 đến 100%.', 1;
    IF EXISTS (SELECT 1 FROM #hm WHERE ISNULL(DVT, N'') = N'' OR SoLuong IS NULL)
        THROW 51958, N'Mỗi hạng mục cần ĐVT và số lượng.', 1;
    /* 16/12 hạng mục đã phát sinh không xoá tuỳ tiện: đã có trong đợt đã thu / đã đề nghị → chặn; đang dùng ở kế hoạch → phải xác nhận */
    DECLARE @hmPs NVARCHAR(500) = (SELECT TOP 1 h.NoiDung FROM dbo.DUAN_HOPDONG_HANGMUC h WHERE h.DuAnId = @iDuAnId AND h.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM #hm t WHERE t.Id = h.Id)
        AND EXISTS (SELECT 1 FROM dbo.DUAN_HOPDONG_DOT_KL k JOIN dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d ON d.Id = k.DotId AND ISNULL(d.IsDeleted, 0) = 0 WHERE k.HangMucId = h.Id AND k.KhoiLuong > 0 AND (d.DaThanhToan = 1 OR d.DeNghiThanhToanId IS NOT NULL)));
    IF @hmPs IS NOT NULL
    BEGIN DECLARE @msgPs NVARCHAR(700) = N'«' + @hmPs + N'» đã nghiệm thu / thanh toán ở đợt trước — không xoá được (giảm khối lượng hoặc lập phụ lục).'; THROW 51969, @msgPs, 1; END
    SELECT @hmPs = STRING_AGG(CAST(h.NoiDung AS NVARCHAR(400)), N'; ') FROM dbo.DUAN_HOPDONG_HANGMUC h WHERE h.DuAnId = @iDuAnId AND h.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM #hm t WHERE t.Id = h.Id)
        AND (EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_THUCHIEN k WHERE k.HangMucHdId = h.Id) OR EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_NGUONLUC k WHERE k.HangMucHdId = h.Id));
    IF @phucHoi = 0 AND @hmPs IS NOT NULL AND ISNULL(JSON_VALUE(@json, '$.XacNhanXoa'), '0') NOT IN ('1', 'true')
    BEGIN SET @msgPs = LEFT(N'[XACNHANXOA] Kế hoạch thực hiện đang dùng hạng mục: ' + @hmPs, 700); THROW 51969, @msgPs, 1; END
    -- hạng mục đang có ở dự án khác thì không nhận (chống sửa nhầm Id)
    IF EXISTS (SELECT 1 FROM #hm t JOIN dbo.DUAN_HOPDONG_HANGMUC h ON h.Id = t.Id WHERE h.DuAnId <> @iDuAnId)
        THROW 51959, N'Dữ liệu hạng mục không thuộc dự án này.', 1;
    /* 14/12 Bảng giá 3 cấp: Hợp đồng (DUAN_QUANLYDUAN_HOPDONG — dùng chung màn Quản lý hợp đồng) → Hạng mục chính (MaDichVu = ô «Dịch vụ / Hạng mục chính» tab 01) → Công việc con (dòng).
       Có khoá $.HopDong → đồng bộ danh sách hợp đồng của dự án; không có (dữ liệu / lịch sử cũ) → giữ nguyên. */
    DECLARE @coHd BIT = CASE WHEN EXISTS (SELECT 1 FROM OPENJSON(@json) z WHERE z.[key] = 'HopDong') THEN 1 ELSE 0 END;
    CREATE TABLE #hd (Id UNIQUEIDENTIFIER PRIMARY KEY, ThuTu INT, SoHopDong NVARCHAR(200), TenHopDong NVARCHAR(500), Moi BIT, GiaTri FLOAT);
    IF @coHd = 1
    BEGIN
        INSERT #hd (Id, ThuTu, SoHopDong, TenHopDong, Moi, GiaTri)
        SELECT x.Id, MIN(x.ThuTu), MAX(x.SoHopDong), MAX(x.TenHopDong), 0, MAX(CASE WHEN x.GiaTri > 0 THEN ROUND(x.GiaTri, 0) END)
        FROM (SELECT ISNULL(TRY_CAST(j.Id AS UNIQUEIDENTIFIER), NEWID()) Id, TRY_CAST(o.[key] AS INT) ThuTu,
                     LEFT(NULLIF(LTRIM(RTRIM(j.SoHopDong)), N''), 200) SoHopDong, LEFT(NULLIF(LTRIM(RTRIM(j.TenHopDong)), N''), 500) TenHopDong, ISNULL(j.GiaTri, CASE WHEN @phucHoi = 1 THEN j.GiaTriHopDong END) GiaTri   /* 16/12 phục hồi: đúng giá trị hợp đồng lúc đó, không tính lại theo bảng giá */
              FROM OPENJSON(@json, '$.HopDong') o CROSS APPLY OPENJSON(o.[value]) WITH (Id NVARCHAR(50), SoHopDong NVARCHAR(200), TenHopDong NVARCHAR(500), GiaTri FLOAT, GiaTriHopDong FLOAT) j) x
        GROUP BY x.Id;
        IF EXISTS (SELECT 1 FROM #hd t JOIN dbo.DUAN_QUANLYDUAN_HOPDONG g ON g.Id = t.Id WHERE g.DuAnId <> @iDuAnId)
            THROW 51963, N'Hợp đồng không thuộc dự án này.', 1;
        UPDATE t SET Moi = 1 FROM #hd t WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG g WHERE g.Id = t.Id);
        -- hợp đồng mới chưa có dòng nào thì không tạo (tránh hợp đồng rỗng)
        DELETE t FROM #hd t WHERE t.Moi = 1 AND NOT EXISTS (SELECT 1 FROM #hm h WHERE h.HopDongId = t.Id);
        -- dòng gắn hợp đồng không có trong danh sách → hợp đồng đầu tiên
        UPDATE h SET HopDongId = (SELECT TOP 1 Id FROM #hd ORDER BY ThuTu) FROM #hm h WHERE h.CoHd = 1 AND (h.HopDongId IS NULL OR NOT EXISTS (SELECT 1 FROM #hd t WHERE t.Id = h.HopDongId));
        -- bỏ hợp đồng đã có phụ lục / nghiệm thu / giải ngân / đợt đã thu → không xoá được
        DECLARE @bo NVARCHAR(600) = (SELECT TOP 1 ISNULL(g.SoHopDong, g.TenHopDong) FROM dbo.DUAN_QUANLYDUAN_HOPDONG g
            WHERE g.DuAnId = @iDuAnId AND ISNULL(g.IsDeleted, 0) = 0 AND NOT EXISTS (SELECT 1 FROM #hd t WHERE t.Id = g.Id)
              AND (EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHULUCHD p WHERE p.HopDongId = g.Id AND ISNULL(p.IsDeleted, 0) = 0)
                OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_NGHIEMTHU_KL p WHERE p.HopDongId = g.Id AND ISNULL(p.IsDeleted, 0) = 0)
                OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_GIAINGAN p WHERE p.HopDongId = g.Id AND ISNULL(p.IsDeleted, 0) = 0)
                OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN p WHERE p.HopDongId = g.Id AND ISNULL(p.IsDeleted, 0) = 0 AND (ISNULL(p.DaThanhToan, 0) = 1 OR p.DeNghiThanhToanId IS NOT NULL))
                OR EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC p WHERE p.HopDongId = g.Id)
                OR EXISTS (SELECT 1 FROM dbo.KT_SAOKE_GIAODICH p WHERE p.HopDongId = g.Id)));
        IF @bo IS NOT NULL
        BEGIN
            DECLARE @msgBo NVARCHAR(800) = N'Hợp đồng «' + @bo + N'» đã có phụ lục / nghiệm thu / thanh toán — không bỏ khỏi bảng giá được (sửa ở Quản lý hợp đồng).';
            THROW 51964, @msgBo, 1;
        END
    END
    UPDATE #hm SET Sau = CASE WHEN @gomVat = 1 THEN ISNULL(SoLuong, 0) * ISNULL(DonGia, 0) ELSE ISNULL(SoLuong, 0) * ISNULL(DonGia, 0) * (1 + ISNULL(VAT, 0) / 100.0) END;
    UPDATE #hm SET Truoc = CASE WHEN @gomVat = 1 THEN Sau / (1 + ISNULL(VAT, 0) / 100.0) ELSE ISNULL(SoLuong, 0) * ISNULL(DonGia, 0) END;
    DECLARE @tongSau FLOAT = (SELECT ROUND(SUM(Sau), 0) FROM #hm), @tongTruoc FLOAT = (SELECT SUM(Truoc) FROM #hm),
            @tongCu FLOAT = (SELECT GiaTriHD FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId);

    /* 16/12 kế hoạch đã duyệt mà giá trị hợp đồng đổi → bắt buộc lý do điều chỉnh (ghi lịch sử) */
    IF @phucHoi = 0 AND @lyDo IS NULL AND ISNULL(@tongCu, 0) > 0 AND ABS(ISNULL(@tongSau, 0) - @tongCu) > 1 AND EXISTS (SELECT 1 FROM dbo.DUAN_HOPDONG_HANGMUC WHERE DuAnId = @iDuAnId AND IsDeleted = 0) AND (SELECT TOP 1 k.TrangThai FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.DuAnId = @iDuAnId AND k.IsDeleted = 0 ORDER BY k.PhienBan DESC, k.NgaySua DESC) = 2 AND dbo.fn_DUAN_KHTH_DieuChinh(@iDuAnId) IS NULL
        THROW 51967, N'[CANLYDO] Kế hoạch của dự án đã duyệt — đổi giá trị hợp đồng cần ghi lý do điều chỉnh (số phụ lục nếu có).', 1;
    /* 14/12 điều khoản + đợt thanh toán RIÊNG TỪNG HỢP ĐỒNG ($.DieuKhoanHd, Dot[].HopDongId); dữ liệu / lịch sử kiểu cũ (chỉ $.DieuKhoan) → một bộ cho hợp đồng đầu tiên */
    DECLARE @coDkh BIT = CASE WHEN EXISTS (SELECT 1 FROM OPENJSON(@json) z WHERE z.[key] = 'DieuKhoanHd') THEN 1 ELSE 0 END,
            @hdDau UNIQUEIDENTIFIER = CASE WHEN @coHd = 1 THEN (SELECT TOP 1 Id FROM #hd ORDER BY ThuTu) ELSE @hd1 END, @hdTao UNIQUEIDENTIFIER;
    IF @hdDau IS NULL SELECT @hdDau = NEWID(), @hdTao = NULL;
    IF @hdDau IS NOT NULL AND @coHd = 0 AND @hd1 IS NULL SET @hdTao = @hdDau;
    IF @coHd = 1 AND NOT EXISTS (SELECT 1 FROM #hd) SET @hdTao = @hdDau;
    CREATE TABLE #dkh (HopDongId UNIQUEIDENTIFIER PRIMARY KEY, SoDot INT, TamUng FLOAT, PT VARCHAR(20), GiuLai FLOAT, Tong FLOAT, Ten NVARCHAR(600), ThuHoi VARCHAR(10));
    IF @coDkh = 1
        INSERT #dkh (HopDongId, SoDot, TamUng, PT, GiuLai, ThuHoi)
        SELECT x.HopDongId, MAX(x.SoDot), MAX(x.TyLeTamUng), MAX(x.PhuongThuc), MAX(x.TyLeGiuLai), MAX(x.ThuHoiTU)
        FROM (SELECT TRY_CAST(j.HopDongId AS UNIQUEIDENTIFIER) HopDongId, j.SoDot, j.TyLeTamUng, UPPER(j.PhuongThuc) PhuongThuc, j.TyLeGiuLai, UPPER(j.ThuHoiTU) ThuHoiTU
              FROM OPENJSON(@json, '$.DieuKhoanHd') WITH (HopDongId NVARCHAR(50), SoDot INT, TyLeTamUng FLOAT, PhuongThuc VARCHAR(20), TyLeGiuLai FLOAT, ThuHoiTU VARCHAR(10)) j) x
        WHERE x.HopDongId IS NOT NULL
          AND (EXISTS (SELECT 1 FROM #hd t WHERE t.Id = x.HopDongId)
               OR (@coHd = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG g WHERE g.Id = x.HopDongId AND g.DuAnId = @iDuAnId AND ISNULL(g.IsDeleted, 0) = 0)))
        GROUP BY x.HopDongId;
    ELSE IF @soDot IS NOT NULL OR @tamUng IS NOT NULL OR EXISTS (SELECT 1 FROM OPENJSON(@json, '$.Dot'))
        INSERT #dkh (HopDongId, SoDot, TamUng, PT, GiuLai) VALUES (@hdDau, @soDot, @tamUng, @pt, 0);
    UPDATE #dkh SET PT = CASE WHEN PT IN ('TYLE', 'KHOILUONG') THEN PT ELSE 'TYLE' END;
    /* 14/12 Đợt A: thu hồi tạm ứng DON = dồn vào các đợt đầu (như cũ) · TYLE = mỗi đợt thu hồi theo tỷ lệ giá trị đợt, đợt cuối thu phần còn lại; bản giao diện cũ không gửi → giữ cách đang lưu */
    UPDATE k SET ThuHoi = CASE WHEN ISNULL(k.ThuHoi, ISNULL((SELECT d.ThuHoiTU FROM dbo.DUAN_HOPDONG_DIEUKHOAN_HD d WHERE d.HopDongId = k.HopDongId), 'DON')) = 'TYLE' THEN 'TYLE' WHEN k.ThuHoi = 'RIENG' THEN 'RIENG' ELSE 'DON' END FROM #dkh k;   /* 16/12 RIENG = % thu hồi nhập từng đợt, đợt cuối thu phần còn lại */
    IF EXISTS (SELECT 1 FROM #dkh WHERE SoDot < 0 OR SoDot > 24) THROW 51955, N'Số đợt thanh toán từ 0 đến 24.', 1;
    IF EXISTS (SELECT 1 FROM #dkh WHERE TamUng < 0 OR TamUng > 100) THROW 51956, N'Tỷ lệ tạm ứng từ 0 đến 100%.', 1;
    IF EXISTS (SELECT 1 FROM #dkh WHERE GiuLai < 0 OR GiuLai > 100) THROW 51966, N'Tỷ lệ giữ lại bảo hành từ 0 đến 100%.', 1;
    -- giá trị (sau thuế) từng hợp đồng: số nhập ở dòng hợp đồng → tổng công việc con → số đang lưu; kiểu cũ = tổng bảng giá
    UPDATE k SET Tong = CASE WHEN @coDkh = 0 THEN ISNULL(@tongSau, 0)
                             ELSE COALESCE((SELECT t.GiaTri FROM #hd t WHERE t.Id = k.HopDongId),
                                           (SELECT ROUND(SUM(h.Sau), 0) FROM #hm h WHERE h.HopDongId = k.HopDongId),
                                           (SELECT g.GiaTriHopDong FROM dbo.DUAN_QUANLYDUAN_HOPDONG g WHERE g.Id = k.HopDongId), 0) END,
                 Ten = COALESCE((SELECT ISNULL(t.TenHopDong, t.SoHopDong) FROM #hd t WHERE t.Id = k.HopDongId),
                                (SELECT ISNULL(g.TenHopDong, g.SoHopDong) FROM dbo.DUAN_QUANLYDUAN_HOPDONG g WHERE g.Id = k.HopDongId), N'Hợp đồng')
    FROM #dkh k;

    /* đợt: 0 = tạm ứng; 1..n theo nghiệm thu — theo từng hợp đồng */
    CREATE TABLE #dot (HopDongId UNIQUEIDENTIFIER NOT NULL, SoDot INT NOT NULL, LoaiDot TINYINT, TenDot NVARCHAR(500), MocDieuKien NVARCHAR(MAX), TyLe FLOAT, SoTien FLOAT, GiuLai FLOAT, KL NVARCHAR(MAX), DotId UNIQUEIDENTIFIER, NgayDuKien DATE, CoNgay BIT, NgayNt DATE, ToiThieu DECIMAL(5, 2), TlThuHoi DECIMAL(15, 10), CoNt BIT, PRIMARY KEY (HopDongId, SoDot));
    INSERT #dot (HopDongId, SoDot, LoaiDot, TenDot, MocDieuKien, TyLe, KL, NgayDuKien, CoNgay, NgayNt, ToiThieu, TlThuHoi, CoNt)
    SELECT x.HopDongId, x.SoDot, CASE WHEN x.SoDot = 0 THEN 1 ELSE 2 END,
           LEFT(ISNULL(NULLIF(LTRIM(RTRIM(x.TenDot)), N''), CASE WHEN x.SoDot = 0 THEN N'Tạm ứng hợp đồng' ELSE N'Đợt ' + CAST(x.SoDot AS nvarchar(5)) END), 500),
           x.MocDieuKien, x.TyLe, x.KL, TRY_CAST(NULLIF(x.NgayDuKien, N'') AS DATE), ISNULL(x.CoNgay, 0), TRY_CAST(NULLIF(x.NgayNghiemThuDuKien, N'') AS DATE), x.TyLeToiThieu, x.TyLeThuHoi, ISNULL(x.CoNt, 0)
    FROM (SELECT CASE WHEN @coDkh = 1 THEN TRY_CAST(j.HopDongId AS UNIQUEIDENTIFIER) ELSE @hdDau END HopDongId, j.SoDot, j.TenDot, j.MocDieuKien, j.TyLe, j.KL, j.NgayDuKien, j.CoNgay, j.NgayNghiemThuDuKien, j.TyLeToiThieu, j.TyLeThuHoi, j.CoNt,
                 ROW_NUMBER() OVER (PARTITION BY CASE WHEN @coDkh = 1 THEN j.HopDongId END, j.SoDot ORDER BY (SELECT 1)) n
          FROM OPENJSON(@json, '$.Dot') WITH (HopDongId NVARCHAR(50), SoDot INT, TenDot NVARCHAR(500), MocDieuKien NVARCHAR(MAX), TyLe FLOAT, KL NVARCHAR(MAX) AS JSON, NgayDuKien NVARCHAR(30), CoNgay BIT, NgayNghiemThuDuKien NVARCHAR(30), TyLeToiThieu FLOAT, TyLeThuHoi FLOAT /* 16/12 đọc DECIMAL thì phục hồi lịch sử lỗi «nvarchar to decimal» */, CoNt BIT) j) x
    JOIN #dkh k ON k.HopDongId = x.HopDongId
    WHERE x.n = 1 AND x.SoDot IS NOT NULL AND x.SoDot BETWEEN 0 AND ISNULL(k.SoDot, 24);
    INSERT #dot (HopDongId, SoDot, LoaiDot, TenDot, TyLe)
    SELECT k.HopDongId, 0, 1, N'Tạm ứng hợp đồng', k.TamUng FROM #dkh k
    WHERE ISNULL(k.TamUng, 0) > 0 AND NOT EXISTS (SELECT 1 FROM #dot t WHERE t.HopDongId = k.HopDongId AND t.SoDot = 0);
    UPDATE t SET TyLe = ISNULL(k.TamUng, 0) FROM #dot t JOIN #dkh k ON k.HopDongId = t.HopDongId WHERE t.SoDot = 0;
    DELETE #dot WHERE SoDot = 0 AND ISNULL(TyLe, 0) <= 0;
    -- 14/12 Đợt A2: đợt ĐÃ THU / ĐÃ ĐỀ NGHỊ THANH TOÁN giữ nguyên tỷ lệ + khối lượng đang lưu (giao diện khoá; máy chủ cũng giữ để tổng 100% và số tiền khớp)
    UPDATE t SET TyLe = x.TyLePhanTram, KL = (SELECT k.HangMucId, k.KhoiLuong FROM dbo.DUAN_HOPDONG_DOT_KL k WHERE k.DotId = x.Id FOR JSON PATH)
    FROM #dot t CROSS APPLY (SELECT TOP 1 x.Id, x.TyLePhanTram FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x
                             WHERE x.DuAnId = @iDuAnId AND ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.SoDot, 0) = t.SoDot AND x.HopDongId = t.HopDongId
                               AND ISNULL(x.LoaiDot, CASE WHEN ISNULL(x.SoDot, 0) = 0 THEN 1 ELSE 2 END) = t.LoaiDot
                               AND (ISNULL(x.DaThanhToan, 0) = 1 OR x.DeNghiThanhToanId IS NOT NULL) ORDER BY x.NgayTao) x
    WHERE t.SoDot > 0;
    IF EXISTS (SELECT 1 FROM #dot WHERE ISNULL(TyLe, 0) < 0 OR ISNULL(TyLe, 0) > 100) THROW 51960, N'Tỷ lệ mỗi đợt từ 0 đến 100%.', 1;
    IF EXISTS (SELECT 1 FROM #dot WHERE ToiThieu < 0 OR ToiThieu > 100 OR TlThuHoi < 0 OR TlThuHoi > 100) THROW 51960, N'Tỷ lệ tối thiểu và tỷ lệ thu hồi từ 0 đến 100%.', 1;
    DECLARE @lechTl NVARCHAR(600) = (SELECT TOP 1 k.Ten FROM #dkh k
        WHERE EXISTS (SELECT 1 FROM #dot t WHERE t.HopDongId = k.HopDongId AND t.SoDot > 0)
          AND ABS((SELECT SUM(ISNULL(t.TyLe, 0)) FROM #dot t WHERE t.HopDongId = k.HopDongId AND t.SoDot > 0) - 100) > 0.01);
    IF @lechTl IS NOT NULL
    BEGIN
        DECLARE @msgTl NVARCHAR(800) = N'Hợp đồng «' + @lechTl + N'»: tổng tỷ lệ các đợt thanh toán (không gồm tạm ứng) phải bằng 100%.';
        THROW 51961, @msgTl, 1;
    END
    -- 14/12 Đợt A: theo khối lượng — tổng khối lượng các đợt của một dòng không vượt khối lượng hợp đồng của dòng đó
    DECLARE @vuotKl NVARCHAR(600) = (SELECT TOP 1 h.NoiDung FROM #hm h JOIN #dkh k ON k.HopDongId = ISNULL(h.HopDongId, @hdDau) AND k.PT = 'KHOILUONG'
        WHERE ISNULL((SELECT SUM(TRY_CAST(JSON_VALUE(v.[value], '$.KhoiLuong') AS FLOAT)) FROM #dot t CROSS APPLY OPENJSON(ISNULL(t.KL, N'[]')) v
                      WHERE t.HopDongId = k.HopDongId AND t.SoDot > 0 AND TRY_CAST(JSON_VALUE(v.[value], '$.HangMucId') AS UNIQUEIDENTIFIER) = h.Id), 0) > ISNULL(h.SoLuong, 0) + 0.005);
    IF @vuotKl IS NOT NULL
    BEGIN
        DECLARE @msgKl NVARCHAR(800) = N'«' + @vuotKl + N'»: tổng khối lượng các đợt thanh toán vượt khối lượng hợp đồng.';
        THROW 51967, @msgKl, 1;
    END
    -- thực thu từng hợp đồng: tạm ứng = HĐ × %TU; đợt k = nghiệm thu − giữ lại bảo hành − thu hồi tạm ứng (dồn từ đợt đầu cho tới hết)
    UPDATE t SET SoTien = ROUND(k.Tong * ISNULL(k.TamUng, 0) / 100.0, 0) FROM #dot t JOIN #dkh k ON k.HopDongId = t.HopDongId WHERE t.SoDot = 0;
    DECLARE @hdC UNIQUEIDENTIFIER, @hdTr UNIQUEIDENTIFIER, @k INT, @con FLOAT = 0, @tong1 FLOAT, @gl1 FLOAT, @nt FLOAT, @gl FLOAT, @th FLOAT, @thu VARCHAR(10), @tu FLOAT, @kMax INT, @tl FLOAT;
    DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT t.HopDongId, t.SoDot FROM #dot t WHERE t.SoDot > 0 ORDER BY t.HopDongId, t.SoDot;
    OPEN c; FETCH NEXT FROM c INTO @hdC, @k;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        IF @hdTr IS NULL OR @hdTr <> @hdC
            SELECT @hdTr = @hdC, @tong1 = ISNULL(k.Tong, 0), @gl1 = ISNULL(k.GiuLai, 0), @con = ROUND(ISNULL(k.Tong, 0) * ISNULL(k.TamUng, 0) / 100.0, 0), @tu = ROUND(ISNULL(k.Tong, 0) * ISNULL(k.TamUng, 0) / 100.0, 0),
                   @thu = k.ThuHoi, @kMax = (SELECT MAX(t.SoDot) FROM #dot t WHERE t.HopDongId = @hdC) FROM #dkh k WHERE k.HopDongId = @hdC;
        SET @tl = (SELECT ISNULL(TyLe, 0) FROM #dot WHERE HopDongId = @hdC AND SoDot = @k);
        SET @nt = ROUND(@tong1 * @tl / 100.0, 0);
        SET @gl = ROUND(@nt * @gl1 / 100.0, 0);
        SET @th = CASE WHEN @thu = 'TYLE' AND @k < @kMax THEN ROUND(@tu * @tl / 100.0, 0)
                       WHEN @thu = 'RIENG' AND @k < @kMax THEN ROUND(@tu * ISNULL((SELECT TlThuHoi FROM #dot WHERE HopDongId = @hdC AND SoDot = @k), 0) / 100.0, 0) ELSE @con END;   -- 14/12 Đợt A: theo tỷ lệ đợt (đợt cuối thu phần còn lại)
        IF @th > @con SET @th = @con;
        IF @th > @nt - @gl SET @th = @nt - @gl;
        IF @th < 0 SET @th = 0;
        UPDATE #dot SET GiuLai = @gl, SoTien = @nt - @gl - @th WHERE HopDongId = @hdC AND SoDot = @k;
        SET @con = @con - @th;
        FETCH NEXT FROM c INTO @hdC, @k;
    END
    CLOSE c; DEALLOCATE c;

    BEGIN TRAN;
        INSERT dbo.DUAN_HOPDONG_GIATRI_LS (DuAnId, TruocKhi, TongCu, TongMoi, HanhDong, Nguoi, LyDo)
        VALUES (@iDuAnId, @doc, @tongCu, @tongSau, CASE WHEN UPPER(@iLenh) = 'PHUCHOI' THEN 'PHUCHOI' ELSE 'LUU' END, @u, @lyDo);

        UPDATE h SET IsDeleted = 1, NguoiSua = @u, NgaySua = GETDATE()
        FROM dbo.DUAN_HOPDONG_HANGMUC h WHERE h.DuAnId = @iDuAnId AND h.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM #hm t WHERE t.Id = h.Id);
        UPDATE h SET ThuTu = t.ThuTu, NoiDung = t.NoiDung, DVT = t.DVT, SoLuong = t.SoLuong, DonGia = t.DonGia, VAT = t.VAT, CongViecId = CASE WHEN t.CoCv = 1 THEN t.CongViecId ELSE h.CongViecId END, HopDongId = CASE WHEN t.CoHd = 1 THEN t.HopDongId ELSE h.HopDongId END, MaDichVu = CASE WHEN t.CoHd = 1 THEN t.MaDichVu ELSE h.MaDichVu END, LaConLai = CASE WHEN t.CoHd = 1 THEN t.LaConLai ELSE h.LaConLai END, IsDeleted = 0, NguoiSua = @u, NgaySua = GETDATE()
        FROM dbo.DUAN_HOPDONG_HANGMUC h JOIN #hm t ON t.Id = h.Id;
        INSERT dbo.DUAN_HOPDONG_HANGMUC (Id, DuAnId, ThuTu, NoiDung, DVT, SoLuong, DonGia, VAT, CongViecId, HopDongId, MaDichVu, LaConLai, NguoiSua)
        SELECT t.Id, @iDuAnId, t.ThuTu, t.NoiDung, t.DVT, t.SoLuong, t.DonGia, t.VAT, t.CongViecId, t.HopDongId, t.MaDichVu, t.LaConLai, @u FROM #hm t
        WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_HOPDONG_HANGMUC h WHERE h.Id = t.Id);

        MERGE dbo.DUAN_HOPDONG_DIEUKHOAN AS d
        USING (SELECT @iDuAnId DuAnId) s ON d.DuAnId = s.DuAnId
        WHEN MATCHED THEN UPDATE SET SoDot = @soDot, TyLeTamUng = @tamUng, DonGiaGomVAT = @gomVat, PhuongThuc = @pt, VATChung = ISNULL(@vatChung, VATChung), NguoiSua = @u, NgaySua = GETDATE()
        WHEN NOT MATCHED THEN INSERT (DuAnId, SoDot, TyLeTamUng, DonGiaGomVAT, PhuongThuc, VATChung, NguoiSua) VALUES (@iDuAnId, @soDot, @tamUng, @gomVat, @pt, @vatChung, @u);

        IF @coHd = 1
        BEGIN
            UPDATE g SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = LEFT(@u, 256)
            FROM dbo.DUAN_QUANLYDUAN_HOPDONG g WHERE g.DuAnId = @iDuAnId AND ISNULL(g.IsDeleted, 0) = 0 AND NOT EXISTS (SELECT 1 FROM #hd t WHERE t.Id = g.Id);
            UPDATE g SET SoHopDong = ISNULL(t.SoHopDong, g.SoHopDong), TenHopDong = ISNULL(t.TenHopDong, g.TenHopDong), IsDeleted = 0, NgayXoa = NULL, NguoiXoa = NULL, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256)
            FROM dbo.DUAN_QUANLYDUAN_HOPDONG g JOIN #hd t ON t.Id = g.Id;
            INSERT dbo.DUAN_QUANLYDUAN_HOPDONG (Id, DuAnId, SoHopDong, TenHopDong, GiaTriHopDong, NgayKy, TrangThai, GhiChu, NgayTao, NguoiTao, IsActived, IsDeleted)
            SELECT t.Id, @iDuAnId, t.SoHopDong, ISNULL(t.TenHopDong, N'Hợp đồng ' + CAST(t.ThuTu + 1 AS NVARCHAR(5))), 0, NULL, 1, N'Tạo ở Bảng giá hợp đồng (Cập nhật dự án)', DATEADD(MILLISECOND, 10 * ISNULL(t.ThuTu, 0), GETDATE()), LEFT(@u, 256), 1, 0
            FROM #hd t WHERE t.Moi = 1;
            -- hạng mục chính của từng hợp đồng (chỉ hợp đồng gửi kèm khoá DichVu; không gửi = giữ nguyên)
            SELECT TRY_CAST(j.Id AS UNIQUEIDENTIFIER) HopDongId, j.DichVu INTO #hdv
            FROM OPENJSON(@json, '$.HopDong') o CROSS APPLY OPENJSON(o.[value]) WITH (Id NVARCHAR(50), DichVu NVARCHAR(MAX) AS JSON) j
            WHERE EXISTS (SELECT 1 FROM OPENJSON(o.[value]) z WHERE z.[key] = 'DichVu');
            DELETE v FROM dbo.DUAN_HOPDONG_DICHVU v WHERE v.HopDongId IN (SELECT HopDongId FROM #hdv)
               OR v.HopDongId IN (SELECT g.Id FROM dbo.DUAN_QUANLYDUAN_HOPDONG g WHERE g.DuAnId = @iDuAnId AND g.IsDeleted = 1);
            INSERT dbo.DUAN_HOPDONG_DICHVU (HopDongId, MaDichVu, ThuTu)
            SELECT x.HopDongId, x.Ma, MIN(x.n) FROM (
                SELECT h.HopDongId, (SELECT TOP 1 UPPER(l.Ma) FROM dbo.DM_LOAIDUAN l WHERE UPPER(l.Ma) = UPPER(LTRIM(RTRIM(d.[value])))) Ma, TRY_CAST(d.[key] AS INT) n
                FROM #hdv h CROSS APPLY OPENJSON(ISNULL(h.DichVu, N'[]')) d
                WHERE EXISTS (SELECT 1 FROM #hd t WHERE t.Id = h.HopDongId)) x
            WHERE x.Ma IS NOT NULL GROUP BY x.HopDongId, x.Ma;
        END

        IF EXISTS (SELECT 1 FROM #hm)
        BEGIN
            UPDATE dbo.DUAN_QUANLYDUAN SET GiaTriHD = @tongSau, NguoiSua = @u, NgaySua = GETDATE() WHERE Id = @iDuAnId;
            IF @tongTruoc > 0
            BEGIN
                DECLARE @vat FLOAT = ROUND((@tongSau - @tongTruoc) / @tongTruoc * 100.0, 2);
                IF EXISTS (SELECT 1 FROM dbo.DUAN_KHOAN WHERE DuAnId = @iDuAnId)
                BEGIN
                    IF EXISTS (SELECT 1 FROM dbo.DUAN_KHOAN WHERE DuAnId = @iDuAnId AND ISNULL(TyLeVAT, -1) <> @vat)
                    BEGIN
                        INSERT dbo.DUAN_KHOAN_LS (Id, LanId, DuAnId, Khoa, Cu, Moi, LyDo, Nguoi, Ngay)
                        SELECT NEWID(), NEWID(), @iDuAnId, N'TyLeVAT', CONVERT(nvarchar(50), TyLeVAT), CONVERT(nvarchar(50), @vat), N'Tự tính từ bảng giá hợp đồng', @u, GETDATE()
                        FROM dbo.DUAN_KHOAN WHERE DuAnId = @iDuAnId;
                        UPDATE dbo.DUAN_KHOAN SET TyLeVAT = @vat, NguoiSua = @u, NgaySua = GETDATE() WHERE DuAnId = @iDuAnId;
                    END
                END
                ELSE INSERT dbo.DUAN_KHOAN (DuAnId, TyLeVAT, GhiChu, NguoiSua, NgaySua) VALUES (@iDuAnId, @vat, N'VAT tự tính từ bảng giá hợp đồng', @u, GETDATE());
            END
        END

        -- đợt thanh toán (một nguồn DUAN_QUANLYDUAN_DOTTHANHTOAN)
        UPDATE t SET DotId = d.Id
        FROM #dot t CROSS APPLY (SELECT TOP 1 x.Id FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x
                                 WHERE x.DuAnId = @iDuAnId AND ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.SoDot, 0) = t.SoDot
                                   AND (x.HopDongId = t.HopDongId OR (t.HopDongId = @hd1 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG g WHERE g.Id = x.HopDongId AND g.DuAnId = @iDuAnId)))
                                   AND ISNULL(x.LoaiDot, CASE WHEN ISNULL(x.SoDot, 0) = 0 THEN 1 ELSE 2 END) = t.LoaiDot ORDER BY x.NgayTao) d;
        UPDATE x SET HopDongId = t.HopDongId, TenDot = t.TenDot, MocDieuKien = t.MocDieuKien, TyLePhanTram = t.TyLe, SoTien = t.SoTien, LoaiDot = t.LoaiDot,
               NgayDuKien = CASE WHEN t.CoNgay = 1 THEN t.NgayDuKien ELSE x.NgayDuKien END,
               NgayNghiemThuDuKien = CASE WHEN t.CoNt = 1 THEN t.NgayNt ELSE x.NgayNghiemThuDuKien END, TyLeToiThieu = CASE WHEN t.CoNt = 1 THEN t.ToiThieu ELSE x.TyLeToiThieu END, TyLeThuHoi = CASE WHEN t.CoNt = 1 THEN t.TlThuHoi ELSE x.TyLeThuHoi END,   -- 14/12 Đợt A: ngày dự kiến thu (bản cũ không gửi → giữ)
               NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256)
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #dot t ON t.DotId = x.Id
        WHERE ISNULL(x.DaThanhToan, 0) = 0 AND x.DeNghiThanhToanId IS NULL;   -- đợt đã thu / đã đề nghị thanh toán giữ nguyên số (14/12 Đợt A2: thêm đã đề nghị)
        UPDATE #dot SET DotId = NEWID() WHERE DotId IS NULL;
        /* dự án chưa có hợp đồng → tạo «hợp đồng chính» (cùng cách sp_DUAN_KHCP_Thu) */
        IF @hdTao IS NOT NULL AND EXISTS (SELECT 1 FROM #dot t WHERE t.HopDongId = @hdTao)
           AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.Id = @hdTao)
            INSERT dbo.DUAN_QUANLYDUAN_HOPDONG (Id, DuAnId, SoHopDong, TenHopDong, GiaTriHopDong, NgayKy, TrangThai, GhiChu, NgayTao, NguoiTao, IsActived, IsDeleted)
            SELECT @hdTao, da.Id, COALESCE(NULLIF(da.HopDongSo, N''), NULLIF(da.SoHopDong, N''), N'HĐ ' + ISNULL(da.MaDuAn, N'')), N'Khối lượng chính — ' + ISNULL(da.TenDuAn, N''),
                   ISNULL(da.GiaTriHD, 0), da.KyNgay, 1, N'Tự tạo khi lập giá trị hợp đồng (Cập nhật dự án)', GETDATE(), LEFT(@u, 256), 1, 0
            FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @iDuAnId;
        INSERT dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN (Id, HopDongId, DuAnId, SoDot, TenDot, MocDieuKien, TyLePhanTram, SoTien, DaThanhToan, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted, LoaiDot, NgayDuKien, NgayNghiemThuDuKien, TyLeToiThieu, TyLeThuHoi)
        SELECT t.DotId, t.HopDongId, @iDuAnId, t.SoDot, t.TenDot, t.MocDieuKien, t.TyLe, t.SoTien, 0, GETDATE(), LEFT(@u, 256), GETDATE(), LEFT(@u, 256), 1, 0, t.LoaiDot, t.NgayDuKien, t.NgayNt, t.ToiThieu, t.TlThuHoi
        FROM #dot t WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.Id = t.DotId);
        -- đợt thừa (chưa thu, chưa đề nghị thanh toán) → xoá mềm
        UPDATE x SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = LEFT(@u, 256)
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x
        WHERE x.DuAnId = @iDuAnId AND ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.LoaiDot, 2) IN (1, 2)
          AND ISNULL(x.DaThanhToan, 0) = 0 AND x.DeNghiThanhToanId IS NULL
          AND NOT EXISTS (SELECT 1 FROM #dot t WHERE t.DotId = x.Id);

        -- khối lượng theo đợt × hạng mục (theo tỷ lệ: SL × % đợt; theo khối lượng: số nhập)
        DELETE k FROM dbo.DUAN_HOPDONG_DOT_KL k WHERE k.DotId IN (SELECT DotId FROM #dot) OR k.HangMucId IN (SELECT Id FROM dbo.DUAN_HOPDONG_HANGMUC WHERE DuAnId = @iDuAnId);
        INSERT dbo.DUAN_HOPDONG_DOT_KL (DotId, HangMucId, KhoiLuong)
        SELECT t.DotId, h.Id,
               CASE WHEN k.PT = 'KHOILUONG' THEN TRY_CAST((SELECT TOP 1 JSON_VALUE(v.[value], '$.KhoiLuong') FROM OPENJSON(t.KL) v
                                                       WHERE TRY_CAST(JSON_VALUE(v.[value], '$.HangMucId') AS UNIQUEIDENTIFIER) = h.Id
                                                          OR TRY_CAST(JSON_VALUE(v.[value], '$.ThuTu') AS INT) = h.ThuTu) AS FLOAT)
                    ELSE COALESCE(TRY_CAST((SELECT TOP 1 JSON_VALUE(v.[value], '$.KhoiLuong') FROM OPENJSON(t.KL) v   /* 14/12: % riêng của dòng (thanh toán theo từng dòng bảng giá) */
                                            WHERE TRY_CAST(JSON_VALUE(v.[value], '$.HangMucId') AS UNIQUEIDENTIFIER) = h.Id AND JSON_VALUE(v.[value], '$.KhoiLuong') IS NOT NULL) AS FLOAT),
                                  ROUND(ISNULL(h.SoLuong, 0) * ISNULL(t.TyLe, 0) / 100.0, 2)) END
        FROM #dot t JOIN #dkh k ON k.HopDongId = t.HopDongId CROSS JOIN #hm h
        WHERE t.SoDot > 0 AND (@coDkh = 0 OR ISNULL(h.HopDongId, @hdDau) = t.HopDongId);   -- 14/12: chỉ công việc con của chính hợp đồng đó
        MERGE dbo.DUAN_HOPDONG_DIEUKHOAN_HD AS d
        USING (SELECT HopDongId, SoDot, TamUng, PT, GiuLai, ThuHoi FROM #dkh) s ON d.HopDongId = s.HopDongId
        WHEN MATCHED THEN UPDATE SET DuAnId = @iDuAnId, SoDot = s.SoDot, TyLeTamUng = s.TamUng, PhuongThuc = s.PT, TyLeGiuLai = s.GiuLai, ThuHoiTU = s.ThuHoi, NguoiSua = @u, NgaySua = GETDATE()
        WHEN NOT MATCHED THEN INSERT (HopDongId, DuAnId, SoDot, TyLeTamUng, PhuongThuc, TyLeGiuLai, ThuHoiTU, NguoiSua, NgaySua) VALUES (s.HopDongId, @iDuAnId, s.SoDot, s.TamUng, s.PT, s.GiuLai, s.ThuHoi, @u, GETDATE());
        -- giá trị từng hợp đồng = số người dùng nhập ở dòng hợp đồng (số tổng); không nhập → tổng sau thuế các công việc con.
        -- Lệch (công việc con vượt số tổng) vẫn lưu — giao diện cảnh báo đỏ ở dòng tổng; còn thiếu thì dồn vào dòng «Phần còn lại (chung)».
        UPDATE g SET GiaTriHopDong = COALESCE(t.GiaTri, s.Sau), NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256)
        FROM dbo.DUAN_QUANLYDUAN_HOPDONG g LEFT JOIN (SELECT h.HopDongId, ROUND(SUM(h.Sau), 0) Sau FROM #hm h WHERE h.HopDongId IS NOT NULL GROUP BY h.HopDongId) s ON s.HopDongId = g.Id
             LEFT JOIN #hd t ON t.Id = g.Id
        WHERE g.DuAnId = @iDuAnId AND ISNULL(g.IsDeleted, 0) = 0 AND (s.HopDongId IS NOT NULL OR t.GiaTri IS NOT NULL)   -- 14/12: hợp đồng chỉ có số tổng (chưa có công việc) cũng lưu
          AND ISNULL(g.GiaTriHopDong, -1) <> COALESCE(t.GiaTri, s.Sau);
        -- 14/12 nguyên tắc chung: Giá trị HĐ dự án = Σ các hợp đồng (duan_giatrihd_tong_hopdong_14-12.sql)
        EXEC dbo.sp_DUAN_GiaTriHD_DongBo @iDuAnId = @iDuAnId;
    COMMIT;
    SET @hd1 = (SELECT TOP 1 h.Id FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = @iDuAnId AND ISNULL(h.IsDeleted, 0) = 0 ORDER BY h.NgayTao, h.Id);

    SELECT (SELECT (SELECT ISNULL(MAX(Id), 0) FROM dbo.DUAN_HOPDONG_GIATRI_LS WHERE DuAnId = @iDuAnId) AS PhienLuu, (SELECT TOP 1 k.TrangThai FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.DuAnId = @iDuAnId AND k.IsDeleted = 0 ORDER BY k.PhienBan DESC, k.NgaySua DESC) AS TrangThaiKh,
        JSON_QUERY((SELECT CAST(da.GiaTriHD AS float) GiaTriHD, da.TenDuAn, da.MaDuAn FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) AS DuAn,
        JSON_QUERY((SELECT dk.SoDot, dk.TyLeTamUng, dk.DonGiaGomVAT, dk.PhuongThuc, CAST(dk.VATChung AS float) VATChung FROM dbo.DUAN_HOPDONG_DIEUKHOAN dk WHERE dk.DuAnId = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) AS DieuKhoan,
        JSON_QUERY(ISNULL((SELECT g.Id HopDongId,
                CASE WHEN k.HopDongId IS NOT NULL THEN k.SoDot WHEN g.Id = @hd1 THEN dk.SoDot END SoDot,
                CASE WHEN k.HopDongId IS NOT NULL THEN k.TyLeTamUng WHEN g.Id = @hd1 THEN dk.TyLeTamUng END TyLeTamUng,
                CASE WHEN k.HopDongId IS NOT NULL THEN k.PhuongThuc WHEN g.Id = @hd1 THEN dk.PhuongThuc END PhuongThuc, k.TyLeGiuLai, ISNULL(k.ThuHoiTU, 'DON') ThuHoiTU
            FROM dbo.DUAN_QUANLYDUAN_HOPDONG g LEFT JOIN dbo.DUAN_HOPDONG_DIEUKHOAN_HD k ON k.HopDongId = g.Id
            LEFT JOIN dbo.DUAN_HOPDONG_DIEUKHOAN dk ON dk.DuAnId = @iDuAnId
            WHERE g.DuAnId = @iDuAnId AND ISNULL(g.IsDeleted, 0) = 0 ORDER BY g.NgayTao, g.Id FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS DieuKhoanHd,
        (SELECT h.Id, h.ThuTu, h.NoiDung, h.DVT, h.SoLuong, h.DonGia, h.VAT, h.CongViecId, h.HopDongId, h.MaDichVu, h.LaConLai FROM dbo.DUAN_HOPDONG_HANGMUC h
         WHERE h.DuAnId = @iDuAnId AND h.IsDeleted = 0 ORDER BY h.ThuTu FOR JSON PATH, INCLUDE_NULL_VALUES) AS HangMuc,
        JSON_QUERY(ISNULL((SELECT g.Id, g.SoHopDong, g.TenHopDong, g.GiaTriHopDong,
                JSON_QUERY((SELECT N'[' + STRING_AGG(N'"' + STRING_ESCAPE(v.MaDichVu, 'json') + N'"', N',') WITHIN GROUP (ORDER BY v.ThuTu, v.MaDichVu) + N']'
                            FROM dbo.DUAN_HOPDONG_DICHVU v WHERE v.HopDongId = g.Id)) DichVu
            FROM dbo.DUAN_QUANLYDUAN_HOPDONG g
         WHERE g.DuAnId = @iDuAnId AND ISNULL(g.IsDeleted, 0) = 0 ORDER BY g.NgayTao, g.Id FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS HopDong,
        /* 14/12: công việc đã dự trù («Dự trù công việc» Kế hoạch chi phí) theo hạng mục chính — loại của dự án (tầng 2) trước, nhóm chuẩn danh mục (tầng 1) sau */
        JSON_QUERY(ISNULL((SELECT t.CongViecId, MAX(cv.TenGoi) TenGoi, CAST(NULL AS nvarchar(50)) DVT, CAST(SUM(ISNULL(t.KhoiLuong, 0)) AS float) KhoiLuong,
                CAST(SUM(ISNULL(t.ChiPhi, 0)) AS float) ThanhTien,
                UPPER(COALESCE(MAX(p.MaDichVu),
                    (SELECT TOP 1 l.Ma FROM dbo.DUAN_KHOAN_LOAI_CV x JOIN dbo.DUAN_KHOAN_LOAI k ON k.Id = x.KhoanLoaiId AND k.DuAnId = @iDuAnId AND k.IsDeleted = 0
                       JOIN dbo.DM_LOAIDUAN l ON l.Id = k.LoaiDuAnId WHERE x.CongViecId = t.CongViecId ORDER BY k.ThuTu),
                    (SELECT TOP 1 l.Ma FROM dbo.DM_LOAIDUAN_CONGVIEC m JOIN dbo.DM_LOAIDUAN l ON l.Id = m.LoaiDuAnId WHERE m.CongViecId = t.CongViecId ORDER BY m.ThuTu, l.Ma))) MaDichVu
         FROM dbo.DUAN_KEHOACH_THUCHIEN t JOIN dbo.DM_CONGVIEC cv ON cv.Id = t.CongViecId LEFT JOIN dbo.DUAN_KEHOACH_THUCHIEN p ON p.Id = t.ChaId   /* 14/12: nguồn = Kế hoạch thực hiện tab 03 (tách rời Kế hoạch chi phí) */
         WHERE t.DuAnId = @iDuAnId GROUP BY t.CongViecId FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS DuTru,
        (SELECT d.Id, CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG g WHERE g.Id = d.HopDongId AND g.DuAnId = @iDuAnId AND ISNULL(g.IsDeleted, 0) = 0) THEN d.HopDongId
                     WHEN NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG g WHERE g.Id = d.HopDongId AND g.DuAnId = @iDuAnId) THEN @hd1 END HopDongId, ISNULL(d.SoDot, 0) SoDot, d.LoaiDot, d.TenDot, d.MocDieuKien, d.TyLePhanTram TyLe, d.SoTien, d.DaThanhToan,
                CASE WHEN d.DeNghiThanhToanId IS NOT NULL OR ISNULL(d.DaThanhToan, 0) = 1 THEN 1 ELSE 0 END DaThu, CONVERT(varchar(10), d.NgayDuKien, 23) NgayDuKien, CAST(1 AS bit) CoNgay,
                CAST(CASE WHEN d.DeNghiThanhToanId IS NOT NULL THEN 1 ELSE 0 END AS bit) CoDeNghi, CONVERT(varchar(10), d.NgayThucTe, 23) NgayThucTe,
                CONVERT(varchar(10), d.NgayNghiemThuDuKien, 23) NgayNghiemThuDuKien, CAST(d.TyLeToiThieu AS float) TyLeToiThieu, CAST(d.TyLeThuHoi AS float) TyLeThuHoi, CAST(1 AS bit) CoNt,   /* 16/12 tab 03 */
                /* 16/12 đã thu = phiếu thu phân hệ Tài chính (cùng cách sp_TC_Thu): cấn trừ KT_HOPDONG_THUTRUOC, không có thì đợt đánh dấu đã thu */
                CAST(ISNULL((SELECT SUM(t.SoTien) FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.DotThanhToanId = d.Id AND t.Loai = 'CANTRU' AND ISNULL(t.IsDeleted, 0) = 0), CASE WHEN d.DaThanhToan = 1 OR d.NgayThucTe IS NOT NULL THEN d.SoTien ELSE 0 END) AS float) SoDaThu,   /* 14/12 Đợt A: tình trạng đợt */   /* 14/12 đối chiếu kế hoạch ↔ mốc đợt */
                (SELECT k.HangMucId, k.KhoiLuong FROM dbo.DUAN_HOPDONG_DOT_KL k WHERE k.DotId = d.Id FOR JSON PATH) AS KL
         FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d
         WHERE d.DuAnId = @iDuAnId AND ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.LoaiDot, 2) IN (1, 2)
         ORDER BY CASE WHEN d.LoaiDot = 1 THEN 0 ELSE 1 END, d.SoDot FOR JSON PATH, INCLUDE_NULL_VALUES) AS Dot
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KeHoachThucHien
    @iLenh                VARCHAR(20),
    @iDuAnId              UNIQUEIDENTIFIER,
    @iDanhSach            NVARCHAR(MAX) = NULL,
    @iNguoi               NVARCHAR(256) = NULL,
    @iTaiKhoanId          UNIQUEIDENTIFIER = NULL,
    @iChiDuAnDuocPhanCong BIT = 0,
    @iIm                  BIT = 0   -- 16/12 thủ tục khác gọi: không trả kết quả
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF @iDuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @iDuAnId AND ISNULL(da.IsDeleted, 0) = 0
           AND (ISNULL(@iChiDuAnDuocPhanCong, 0) = 0 OR da.NguoiChuTriId = @iTaiKhoanId
                OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = da.Id AND p.IsDeleted = 0 AND p.NhanSuId = @iTaiKhoanId)))
        THROW 51970, N'Không tìm thấy dự án hoặc bạn không được phân công dự án này.', 1;
    DECLARE @lenh VARCHAR(20) = UPPER(ISNULL(@iLenh, 'DOC')), @u NVARCHAR(256) = LEFT(ISNULL(NULLIF(@iNguoi, N''), N'system'), 256),
            @NhomMacDinh UNIQUEIDENTIFIER = '48D213E5-3F01-44A8-B96C-334E5AAECDD4';   -- «Nhân sự - Giai đoạn thi công» (như sp_DUAN_KHCP_TuThemCongViec)

    IF @lenh = 'LICHSU'
    BEGIN
        -- 14/12 chủ dự án «lưu đè, không bản sao, nhưng lưu lịch sử ai điều chỉnh gì»: trả kèm ảnh chụp trước khi lưu (TruocKhi) để giao diện so ra từng dòng đã đổi
        SELECT (SELECT TOP 30 Id, HanhDong, SoDong, TongCu, TongMoi, Nguoi, CONVERT(varchar(16), Ngay, 120) Ngay, JSON_QUERY(ISNULL(TruocKhi, N'[]')) TruocKhi
                FROM dbo.DUAN_KEHOACH_THUCHIEN_LS WHERE DuAnId = @iDuAnId ORDER BY Id DESC FOR JSON PATH) AS Json;
        RETURN;
    END

    DECLARE @kh UNIQUEIDENTIFIER, @khTT INT, @khPB INT;
    SELECT TOP 1 @kh = Id, @khTT = TrangThai, @khPB = PhienBan FROM dbo.DUAN_KEHOACH_CHIPHI
    WHERE DuAnId = @iDuAnId AND IsDeleted = 0 ORDER BY PhienBan DESC, NgaySua DESC;

    DECLARE @json NVARCHAR(MAX) = @iDanhSach, @laPhucHoi BIT = 0;

    /* ===== 14/12: GHI NHẬN CHI PHÍ THỰC TẾ ngay trong tab Kế hoạch — ghi thẳng bảng của «Ghi nhận chi phí» (DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI), không qua duyệt.
       CHI_LUU {Chi:[{Id?, DongKeHoachId|null (= phát sinh), NgayChi, NoiDungChi, SoLuong, DVT, KhoiLuongDat, DonGiaChi, ThanhTienThucTe, TrangThaiId, GhiChu}], Xoa:[Id]}
       CHI_LICHSU · CHI_PHUCHOI {LsId}. Khoản tự sinh từ chấm công sản lượng ([chamnhanh:…]) chỉ xem; khoản có tệp đính kèm xoá ở màn Ghi nhận chi phí. ===== */
    IF @lenh = 'CHI_LICHSU'
    BEGIN
        SELECT (SELECT TOP 50 l.Id, l.HanhDong, l.KhoanChiId, JSON_VALUE(ISNULL(l.SauKhi, l.TruocKhi), '$.NoiDungChi') NoiDungChi,
                       TRY_CAST(JSON_VALUE(l.TruocKhi, '$.ThanhTienThucTe') AS float) TienCu, TRY_CAST(JSON_VALUE(l.SauKhi, '$.ThanhTienThucTe') AS float) TienMoi,
                       l.Nguoi, CONVERT(varchar(16), l.Ngay, 120) Ngay, JSON_QUERY(l.TruocKhi) TruocKhi, JSON_QUERY(l.SauKhi) SauKhi
                FROM dbo.DUAN_KHTH_KHOANCHI_LS l WHERE l.DuAnId = @iDuAnId ORDER BY l.Id DESC FOR JSON PATH) AS Json;
        RETURN;
    END
    IF @lenh = 'CHI_PHUCHOI'
    BEGIN
        DECLARE @chiLs BIGINT = TRY_CAST(JSON_VALUE(@iDanhSach, '$.LsId') AS BIGINT), @chiId UNIQUEIDENTIFIER, @chiTruoc NVARCHAR(MAX);
        SELECT @chiId = KhoanChiId, @chiTruoc = TruocKhi FROM dbo.DUAN_KHTH_KHOANCHI_LS WHERE Id = @chiLs AND DuAnId = @iDuAnId;
        IF @chiId IS NULL THROW 51987, N'Không tìm thấy lần ghi nhận cần phục hồi.', 1;
        SET @json = CASE WHEN @chiTruoc IS NULL THEN N'{"Xoa":["' + CAST(@chiId AS nvarchar(36)) + N'"]}' ELSE N'{"Chi":[' + @chiTruoc + N']}' END;
        SET @lenh = 'CHI_LUU'; SET @laPhucHoi = 1;
    END
    IF @lenh = 'CHI_LUU'
    BEGIN
        IF ISJSON(@json) <> 1 THROW 51972, N'Dữ liệu lưu không hợp lệ.', 1;
        IF @kh IS NULL THROW 51980, N'Lưu kế hoạch trước rồi mới ghi nhận chi phí.', 1;
        DECLARE @rong UNIQUEIDENTIFIER = '00000000-0000-0000-0000-000000000000';
        CREATE TABLE #c (Id UNIQUEIDENTIFIER PRIMARY KEY, Moi BIT, KeHoachId UNIQUEIDENTIFIER, DongKeHoachId UNIQUEIDENTIFIER, NgayChi DATETIME, NoiDungChi NVARCHAR(500), SoLuong FLOAT, DVT NVARCHAR(100),
                         KhoiLuongDat FLOAT, DonGiaChi FLOAT, ThanhTien FLOAT, TrangThaiId INT, GhiChu NVARCHAR(1000), NhomViecId UNIQUEIDENTIFIER, TenNhomViec NVARCHAR(500));
        INSERT #c (Id, Moi, KeHoachId, DongKeHoachId, NgayChi, NoiDungChi, SoLuong, DVT, KhoiLuongDat, DonGiaChi, ThanhTien, TrangThaiId, GhiChu)
        SELECT ISNULL(TRY_CAST(x.Id AS UNIQUEIDENTIFIER), NEWID()), 0, TRY_CAST(x.KeHoachId AS UNIQUEIDENTIFIER), NULLIF(TRY_CAST(x.DongKeHoachId AS UNIQUEIDENTIFIER), @rong),
               ISNULL(TRY_CAST(x.NgayChi AS DATETIME), CAST(CAST(GETDATE() AS date) AS datetime)), LEFT(LTRIM(RTRIM(x.NoiDungChi)), 500), x.SoLuong, LEFT(LTRIM(RTRIM(x.DVT)), 100),
               x.KhoiLuongDat, x.DonGiaChi, COALESCE(x.ThanhTienThucTe, ROUND(ISNULL(x.KhoiLuongDat, x.SoLuong) * x.DonGiaChi, 0)),
               CASE WHEN x.TrangThaiId = 0 THEN 0 ELSE 1 END, LEFT(LTRIM(RTRIM(x.GhiChu)), 1000)
        FROM OPENJSON(@json, '$.Chi') WITH (Id NVARCHAR(50), KeHoachId NVARCHAR(50), DongKeHoachId NVARCHAR(50), NgayChi NVARCHAR(30), NoiDungChi NVARCHAR(500), SoLuong FLOAT, DVT NVARCHAR(100),
                                            KhoiLuongDat FLOAT, DonGiaChi FLOAT, ThanhTienThucTe FLOAT, TrangThaiId INT, GhiChu NVARCHAR(1000)) x;
        SELECT DISTINCT TRY_CAST(o.[value] AS UNIQUEIDENTIFIER) Id INTO #x FROM OPENJSON(@json, '$.Xoa') o WHERE TRY_CAST(o.[value] AS UNIQUEIDENTIFIER) IS NOT NULL;
        IF EXISTS (SELECT 1 FROM #c WHERE ISNULL(NoiDungChi, N'') = N'') THROW 51982, N'Mỗi khoản chi cần nội dung chi.', 1;
        IF EXISTS (SELECT 1 FROM #c WHERE ThanhTien IS NULL OR ThanhTien < 0 OR ISNULL(KhoiLuongDat, 0) < 0 OR ISNULL(SoLuong, 0) < 0 OR ISNULL(DonGiaChi, 0) < 0)
            THROW 51981, N'Khoản chi cần số tiền; số tiền, khối lượng, đơn giá không âm.', 1;
        -- khoản đang có: phải thuộc dự án này, không phải khoản tự sinh từ chấm công
        UPDATE c SET Moi = CASE WHEN k.Id IS NULL THEN 1 ELSE 0 END, KeHoachId = ISNULL(k.KeHoachId, c.KeHoachId) FROM #c c LEFT JOIN dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k ON k.Id = c.Id;
        IF EXISTS (SELECT 1 FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN (SELECT Id FROM #c UNION SELECT Id FROM #x) t ON t.Id = k.Id
                   WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI kh WHERE kh.Id = k.KeHoachId AND kh.DuAnId = @iDuAnId))
            THROW 51983, N'Khoản chi không thuộc dự án này.', 1;
        IF EXISTS (SELECT 1 FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN (SELECT Id FROM #c UNION SELECT Id FROM #x) t ON t.Id = k.Id WHERE k.GhiChu LIKE N'[[]chamnhanh:%')
            THROW 51984, N'Khoản chi tự sinh từ chấm công sản lượng — sửa ở Chấm công sản lượng.', 1;
        IF EXISTS (SELECT 1 FROM #x x JOIN dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_DINHKEM t ON t.LienKetId = x.Id)
            THROW 51986, N'Khoản chi có tệp đính kèm — xoá ở màn Ghi nhận chi phí.', 1;
        -- dòng kế hoạch: phải là dòng (chưa xoá) của kế hoạch kinh phí dự án này; khoản mới gắn vào kế hoạch của dòng, phát sinh gắn vào kế hoạch hiện hành
        IF EXISTS (SELECT 1 FROM #c c WHERE c.DongKeHoachId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = d.KeHoachId
                                                                                       WHERE d.Id = c.DongKeHoachId AND kh.DuAnId = @iDuAnId AND (d.IsDeleted = 0 OR c.Moi = 0)))
            THROW 51985, N'Công việc của khoản chi không còn trong kế hoạch — tải lại rồi chọn công việc khác.', 1;
        UPDATE c SET KeHoachId = CASE WHEN c.Moi = 1 OR c.KeHoachId IS NULL THEN ISNULL(d.KeHoachId, @kh) ELSE c.KeHoachId END,
                     NhomViecId = CASE WHEN c.DongKeHoachId IS NULL THEN @rong ELSE d.NhomViecId END,
                     TenNhomViec = CASE WHEN c.DongKeHoachId IS NULL THEN N'Phát sinh khác'
                                        ELSE COALESCE((SELECT TOP 1 g.TenGoi FROM dbo.DM_CONGVIECTRONGGIAIDOAN g WHERE g.Id = d.NhomViecId),
                                                      (SELECT TOP 1 g.TenGoi FROM dbo.DM_LOAICONGVIEC g WHERE g.Id = d.NhomViecId),
                                                      (SELECT TOP 1 x.TenNhomViec FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI x WHERE x.NhomViecId = d.NhomViecId AND x.TenNhomViec IS NOT NULL), N'Chưa phân nhóm') END
        FROM #c c LEFT JOIN dbo.DUAN_KEHOACH_CHIPHI_CHITIET d ON d.Id = c.DongKeHoachId;

        BEGIN TRAN;
            INSERT dbo.DUAN_KHTH_KHOANCHI_LS (DuAnId, KhoanChiId, HanhDong, TruocKhi, SauKhi, Nguoi)
            SELECT @iDuAnId, t.Id, CASE WHEN @laPhucHoi = 1 THEN 'PHUCHOI' WHEN t.Xoa = 1 THEN 'XOA' WHEN k.Id IS NULL THEN 'THEM' ELSE 'SUA' END,
                   (SELECT k2.Id, k2.KeHoachId, k2.DongKeHoachId, CONVERT(varchar(10), k2.NgayChi, 23) NgayChi, k2.NoiDungChi, k2.SoLuong, k2.DVT, k2.KhoiLuongDat, k2.DonGiaChi,
                           k2.ThanhTienThucTe, k2.TrangThaiId, k2.GhiChu FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k2 WHERE k2.Id = t.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES),
                   CASE WHEN t.Xoa = 0 THEN (SELECT c.Id, c.KeHoachId, c.DongKeHoachId, CONVERT(varchar(10), c.NgayChi, 23) NgayChi, c.NoiDungChi, c.SoLuong, c.DVT, c.KhoiLuongDat, c.DonGiaChi,
                                                    c.ThanhTien ThanhTienThucTe, c.TrangThaiId, c.GhiChu FROM #c c WHERE c.Id = t.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) END, @u
            FROM (SELECT Id, 0 Xoa FROM #c UNION ALL SELECT Id, 1 FROM #x x WHERE NOT EXISTS (SELECT 1 FROM #c c WHERE c.Id = x.Id)) t
            LEFT JOIN dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k ON k.Id = t.Id
            WHERE t.Xoa = 0 OR k.Id IS NOT NULL;
            UPDATE k SET KeHoachId = c.KeHoachId, DongKeHoachId = ISNULL(c.DongKeHoachId, @rong), NhomViecId = c.NhomViecId, TenNhomViec = c.TenNhomViec, NoiDungChi = c.NoiDungChi,
                         NgayChi = c.NgayChi, SoLuong = c.SoLuong, DVT = c.DVT, KhoiLuongDat = c.KhoiLuongDat, DonGiaChi = c.DonGiaChi, ThanhTienThucTe = c.ThanhTien,
                         NguonId = CASE WHEN c.DongKeHoachId IS NULL THEN 2 ELSE 1 END, TenNguon = CASE WHEN c.DongKeHoachId IS NULL THEN N'Phát sinh' ELSE N'Theo kế hoạch' END,
                         TrangThaiId = c.TrangThaiId, GhiChu = c.GhiChu
            FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN #c c ON c.Id = k.Id;
            INSERT dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI (Id, KeHoachId, DongKeHoachId, NhomViecId, TenNhomViec, NoiDungChi, NgayChi, SoNhanSu, KhoiLuongDat, DonGiaChi, ThanhTienThucTe,
                                                             NguonId, TenNguon, GhiChu, TrangThaiId, SoLuong, DVT, ThoiGian)
            SELECT c.Id, c.KeHoachId, ISNULL(c.DongKeHoachId, @rong), c.NhomViecId, c.TenNhomViec, c.NoiDungChi, c.NgayChi, NULL, c.KhoiLuongDat, c.DonGiaChi, c.ThanhTien,
                   CASE WHEN c.DongKeHoachId IS NULL THEN 2 ELSE 1 END, CASE WHEN c.DongKeHoachId IS NULL THEN N'Phát sinh' ELSE N'Theo kế hoạch' END, c.GhiChu, c.TrangThaiId, c.SoLuong, c.DVT, NULL
            FROM #c c WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k WHERE k.Id = c.Id);
            DELETE k FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN #x x ON x.Id = k.Id WHERE NOT EXISTS (SELECT 1 FROM #c c WHERE c.Id = x.Id);
        COMMIT;
        SET @lenh = 'DOC';
    END
    IF @lenh = 'DONGBO'   -- 16/12 bản điều chỉnh được duyệt: ghi lại chính bảng công việc hiện có sang Kế hoạch chi phí
    BEGIN
        SET @json = N'{"Dong":' + ISNULL((SELECT Id, ChaId, HangMucHdId, CongViecId, TenGoi, DVT, KhoiLuong, NangSuat, NhanSu, MayMoc, CONVERT(varchar(10), TuNgay, 23) TuNgay, CONVERT(varchar(10), DenNgay, 23) DenNgay, ChiPhi, GhiChu, DongKeHoachId, HopDongId, MaDichVu
            FROM dbo.DUAN_KEHOACH_THUCHIEN WHERE DuAnId = @iDuAnId ORDER BY ThuTu FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]') + N'}';
        SELECT @lenh = 'LUU', @laPhucHoi = 1;
    END
    IF @lenh = 'PHUCHOI'
    BEGIN
        DECLARE @lsId BIGINT = TRY_CAST(JSON_VALUE(@iDanhSach, '$.LsId') AS BIGINT);
        SELECT @json = TruocKhi FROM dbo.DUAN_KEHOACH_THUCHIEN_LS WHERE Id = @lsId AND DuAnId = @iDuAnId;
        IF @json IS NULL THROW 51971, N'Không tìm thấy lần lưu cần phục hồi.', 1;
        SET @json = N'{"Dong":' + @json + N'}'; SET @lenh = 'LUU'; SET @laPhucHoi = 1;
    END

    IF @lenh = 'LUU'
    BEGIN
        IF ISJSON(@json) <> 1 THROW 51972, N'Dữ liệu lưu không hợp lệ.', 1;
        /* 16/12 thiết kế mới có phê duyệt: chờ duyệt / đã duyệt thì khoá (rút lại / «Điều chỉnh kế hoạch» trước); chống lưu đè bằng PhienLuu */
        DECLARE @dc VARCHAR(10) = dbo.fn_DUAN_KHTH_DieuChinh(@iDuAnId);   -- bản điều chỉnh đang mở: lưu bảng công việc, KHÔNG ghi sang Kế hoạch chi phí (bản đã duyệt còn hiệu lực)
        IF @iIm = 0 AND (@khTT = 1 OR @dc = 'CHO') THROW 52320, N'Kế hoạch đang chờ duyệt — rút lại trước khi sửa.', 1;
        IF @khTT = 2 AND @dc IS NULL THROW 52321, N'Kế hoạch đã duyệt — bấm «Điều chỉnh kế hoạch» (có lý do) trước khi sửa.', 1;
        DECLARE @phienGoc BIGINT = TRY_CAST(JSON_VALUE(@json, '$.PhienLuu') AS BIGINT), @phienNay BIGINT = (SELECT ISNULL(MAX(Id), 0) FROM dbo.DUAN_KEHOACH_THUCHIEN_LS WHERE DuAnId = @iDuAnId);
        IF @laPhucHoi = 0 AND @phienGoc IS NOT NULL AND @phienGoc <> @phienNay
        BEGIN
            DECLARE @msgPh NVARCHAR(600) = (SELECT TOP 1 N'Kế hoạch vừa được ' + ISNULL(Nguoi, N'người khác') + N' lưu lúc ' + CONVERT(varchar(5), Ngay, 108) + N' — tải lại rồi nhập tiếp để không ghi đè.' FROM dbo.DUAN_KEHOACH_THUCHIEN_LS WHERE Id = @phienNay);
            THROW 52325, @msgPh, 1;
        END
        -- 14/12 (trước 16/12): Cập nhật dự án không có bước duyệt — ghi thẳng vào kế hoạch kinh phí kể cả khi kế hoạch đang chờ duyệt / đã duyệt (lịch sử + phục hồi giữ ở _LS)
        CREATE TABLE #r (Id UNIQUEIDENTIFIER PRIMARY KEY, ChaId UNIQUEIDENTIFIER, HangMucHdId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, TenGoi NVARCHAR(500),
                         DVT NVARCHAR(50), KhoiLuong FLOAT, NangSuat FLOAT, NhanSu INT, MayMoc INT, TuNgay DATE, DenNgay DATE, ChiPhi FLOAT, GhiChu NVARCHAR(500),
                         ThuTu INT, DongKeHoachId UNIQUEIDENTIFIER, La BIT, TenCha NVARCHAR(500), HopDongId UNIQUEIDENTIFIER, MaDichVu NVARCHAR(20));
        INSERT #r (Id, ChaId, HangMucHdId, CongViecId, TenGoi, DVT, KhoiLuong, NangSuat, NhanSu, MayMoc, TuNgay, DenNgay, ChiPhi, GhiChu, ThuTu, DongKeHoachId, HopDongId, MaDichVu)
        SELECT ISNULL(TRY_CAST(x.Id AS UNIQUEIDENTIFIER), NEWID()), TRY_CAST(x.ChaId AS UNIQUEIDENTIFIER), TRY_CAST(x.HangMucHdId AS UNIQUEIDENTIFIER),
               TRY_CAST(x.CongViecId AS UNIQUEIDENTIFIER), LEFT(LTRIM(RTRIM(x.TenGoi)), 500), LEFT(LTRIM(RTRIM(x.DVT)), 50),
               x.KhoiLuong, x.NangSuat, x.NhanSu, x.MayMoc, TRY_CAST(x.TuNgay AS DATE), TRY_CAST(x.DenNgay AS DATE), x.ChiPhi, LEFT(x.GhiChu, 500),
               ROW_NUMBER() OVER (ORDER BY TRY_CAST(o.[key] AS INT)), TRY_CAST(x.DongKeHoachId AS UNIQUEIDENTIFIER),
               TRY_CAST(x.HopDongId AS UNIQUEIDENTIFIER), LEFT(UPPER(NULLIF(LTRIM(RTRIM(x.MaDichVu)), N'')), 20)
        FROM OPENJSON(@json, '$.Dong') o
        CROSS APPLY OPENJSON(o.[value]) WITH (Id NVARCHAR(50), ChaId NVARCHAR(50), HangMucHdId NVARCHAR(50), CongViecId NVARCHAR(50), TenGoi NVARCHAR(500), DVT NVARCHAR(50),
                    KhoiLuong FLOAT, NangSuat FLOAT, NhanSu INT, MayMoc INT, TuNgay NVARCHAR(30), DenNgay NVARCHAR(30), ChiPhi FLOAT, GhiChu NVARCHAR(500), DongKeHoachId NVARCHAR(50), HopDongId NVARCHAR(50), MaDichVu NVARCHAR(20)) x
        WHERE ISNULL(LTRIM(RTRIM(x.TenGoi)), N'') <> N'';
        -- cha phải là dòng hạng mục có trong bản lưu
        UPDATE r SET ChaId = NULL FROM #r r WHERE r.ChaId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM #r c WHERE c.Id = r.ChaId AND c.ChaId IS NULL);
        IF EXISTS (SELECT 1 FROM #r WHERE ISNULL(KhoiLuong, 0) < 0 OR ISNULL(NangSuat, 0) < 0 OR ISNULL(NhanSu, 0) < 0 OR ISNULL(MayMoc, 0) < 0 OR ISNULL(ChiPhi, 0) < 0)
            THROW 51974, N'Khối lượng, năng suất, nhân sự, máy móc, chi phí không được âm.', 1;
        IF EXISTS (SELECT 1 FROM #r WHERE TuNgay IS NOT NULL AND DenNgay IS NOT NULL AND DenNgay < TuNgay)
            THROW 51975, N'Có dòng «Đến ngày» trước «Từ ngày».', 1;
        IF EXISTS (SELECT 1 FROM #r r JOIN dbo.DUAN_KEHOACH_THUCHIEN t ON t.Id = r.Id WHERE t.DuAnId <> @iDuAnId)
            THROW 51976, N'Dữ liệu kế hoạch không thuộc dự án này.', 1;
        UPDATE r SET CongViecId = NULL FROM #r r WHERE r.CongViecId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC d WHERE d.Id = r.CongViecId);
        -- dòng lá = công việc, hoặc hạng mục không có công việc con → mỗi dòng lá một dòng kế hoạch chi phí
        UPDATE r SET La = CASE WHEN r.ChaId IS NOT NULL OR NOT EXISTS (SELECT 1 FROM #r c WHERE c.ChaId = r.Id) THEN 1 ELSE 0 END,
                     TenCha = (SELECT c.TenGoi FROM #r c WHERE c.Id = r.ChaId)
        FROM #r r;

        /* 16/12 dự án có dòng nguồn lực (tab 04): chi phí công việc = Σ dòng gắn công việc đó, không nhận số gõ ở bảng công việc (tránh cộng hai lần) */
        IF EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_NGUONLUC WHERE DuAnId = @iDuAnId)
            UPDATE r SET ChiPhi = CASE WHEN r.La = 1 THEN ISNULL((SELECT SUM(n.ThanhTien) FROM dbo.DUAN_KHTH_NGUONLUC n WHERE n.KhthId = r.Id), 0) END FROM #r r;
        DECLARE @truoc NVARCHAR(MAX) = (SELECT Id, ChaId, HangMucHdId, CongViecId, TenGoi, DVT, KhoiLuong, NangSuat, NhanSu, MayMoc,
                                               CONVERT(varchar(10), TuNgay, 23) TuNgay, CONVERT(varchar(10), DenNgay, 23) DenNgay, ChiPhi, GhiChu, DongKeHoachId, HopDongId, MaDichVu
                                        FROM dbo.DUAN_KEHOACH_THUCHIEN WHERE DuAnId = @iDuAnId ORDER BY ThuTu FOR JSON PATH, INCLUDE_NULL_VALUES);
        DECLARE @tongCu FLOAT = (SELECT SUM(ISNULL(ChiPhi, 0)) FROM dbo.DUAN_KEHOACH_THUCHIEN t WHERE t.DuAnId = @iDuAnId
                                 AND (t.ChaId IS NOT NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_THUCHIEN c WHERE c.ChaId = t.Id))),
                @tongMoi FLOAT = (SELECT SUM(ISNULL(ChiPhi, 0)) FROM #r WHERE La = 1);

        BEGIN TRAN;
            INSERT dbo.DUAN_KEHOACH_THUCHIEN_LS (DuAnId, TruocKhi, SoDong, TongCu, TongMoi, HanhDong, Nguoi)
            VALUES (@iDuAnId, ISNULL(@truoc, N'[]'), (SELECT COUNT(*) FROM #r), @tongCu, @tongMoi, CASE WHEN @laPhucHoi = 1 THEN 'PHUCHOI' ELSE 'LUU' END, @u);

            -- kế hoạch chi phí: chưa có thì lập phiên bản 1 (nháp)
            IF @kh IS NULL
            BEGIN
                SET @kh = NEWID();
                INSERT dbo.DUAN_KEHOACH_CHIPHI (Id, DuAnId, NgayKeHoach, TongChiPhiKeHoach, SoNhomViec, TrangThai, PhienBan, NgayTao, NguoiTao, NgaySua, NguoiSua,
                                                IsActived, IsDeleted, ChiPhiTrienKhai, PhanTramThuong, ChiPhiThuong, DonViId)
                SELECT @kh, @iDuAnId, CAST(GETDATE() AS date), 0, 0, 0, 1, GETDATE(), LEFT(@u, 256), GETDATE(), LEFT(@u, 256), 1, 0, 0, 0, 0, da.DonViId
                FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @iDuAnId;
            END
            ELSE SELECT @kh = Id FROM dbo.DUAN_KEHOACH_CHIPHI WITH (UPDLOCK, HOLDLOCK) WHERE Id = @kh;

            -- ghép dòng kế hoạch chi phí: (1) dòng đã đồng bộ còn trong kế hoạch này; (2) dòng [KHTT] cùng nội dung (sau «Đề nghị điều chỉnh» chép sang bản mới)
            UPDATE r SET DongKeHoachId = NULL FROM #r r
            WHERE r.DongKeHoachId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d WHERE d.Id = r.DongKeHoachId AND d.KeHoachId = @kh AND d.IsDeleted = 0);
            UPDATE r SET DongKeHoachId = NULL FROM #r r WHERE r.La = 0;
            ;WITH trung AS (SELECT DongKeHoachId, ROW_NUMBER() OVER (PARTITION BY DongKeHoachId ORDER BY ThuTu) rn FROM #r WHERE DongKeHoachId IS NOT NULL)
            UPDATE trung SET DongKeHoachId = NULL WHERE rn > 1;
            UPDATE r SET DongKeHoachId = m.Id
            FROM #r r CROSS APPLY (SELECT TOP 1 d.Id FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d
                                   WHERE d.KeHoachId = @kh AND d.IsDeleted = 0 AND d.GhiChu LIKE N'[[]KHTT]%' AND LTRIM(RTRIM(d.NoiDungChi)) = r.TenGoi
                                     AND NOT EXISTS (SELECT 1 FROM #r x WHERE x.DongKeHoachId = d.Id) ORDER BY d.NgayTao) m
            WHERE r.La = 1 AND r.DongKeHoachId IS NULL;

            DECLARE @nhom UNIQUEIDENTIFIER = (SELECT TOP 1 d.NhomViecId FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d WHERE d.KeHoachId = @kh AND d.IsDeleted = 0
                                              GROUP BY d.NhomViecId ORDER BY COUNT(*) DESC);
            SET @nhom = ISNULL(@nhom, @NhomMacDinh);

            -- 14/12 toàn vẹn: dòng sắp bỏ (xoá / thành hạng mục cha) mà đã có chi phí thực tế ghi nhận → không cho bỏ
            DECLARE @dongCoChi NVARCHAR(500) = (SELECT TOP 1 LTRIM(RTRIM(d.NoiDungChi)) FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d
                WHERE d.KeHoachId = @kh AND d.IsDeleted = 0 AND d.GhiChu LIKE N'[[]KHTT]%' AND NOT EXISTS (SELECT 1 FROM #r r WHERE r.DongKeHoachId = d.Id)
                  AND EXISTS (SELECT 1 FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k WHERE k.DongKeHoachId = d.Id));
            IF @dongCoChi IS NOT NULL
            BEGIN
                DECLARE @tbChi NVARCHAR(700) = N'Công việc «' + @dongCoChi + N'» đã có chi phí thực tế ghi nhận — không xoá được. Chuyển / xoá các khoản chi của công việc này trước.';
                THROW 51979, @tbChi, 1;
            END
            IF @dc IS NULL
            BEGIN   -- 16/12 chỉ ghi sang Kế hoạch chi phí khi không phải bản điều chỉnh đang mở
            -- dòng [KHTT] không còn trong kế hoạch thực hiện → xoá mềm (dòng khác của kế hoạch giữ nguyên)
            UPDATE d SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = LEFT(@u, 256)
            FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d
            WHERE d.KeHoachId = @kh AND d.IsDeleted = 0 AND d.GhiChu LIKE N'[[]KHTT]%' AND NOT EXISTS (SELECT 1 FROM #r r WHERE r.DongKeHoachId = d.Id);

            UPDATE d SET NoiDungChi = r.TenGoi, DVT = r.DVT, SoLuong = r.KhoiLuong, KhoiLuong = r.KhoiLuong, SoNhanSu = r.NhanSu,
                         ThoiGian = CASE WHEN r.TuNgay IS NOT NULL AND r.DenNgay IS NOT NULL THEN DATEDIFF(day, r.TuNgay, r.DenNgay) + 1 END,
                         DonGia = CASE WHEN ISNULL(r.KhoiLuong, 0) > 0 THEN ROUND(ISNULL(r.ChiPhi, 0) / r.KhoiLuong, 2) ELSE ISNULL(r.ChiPhi, 0) END,
                         ThanhTien = ISNULL(r.ChiPhi, 0),
                         GhiChu = LEFT(N'[KHTT] ' + ISNULL(r.TenCha + N' · ', N'') + ISNULL(r.GhiChu, N'') +
                                       CASE WHEN d.GhiChu IS NOT NULL AND d.GhiChu NOT LIKE N'[[]KHTT]%' THEN N' | ' + d.GhiChu ELSE N'' END, 4000),
                         NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256)
            FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d JOIN #r r ON r.DongKeHoachId = d.Id;

            UPDATE #r SET DongKeHoachId = NEWID() WHERE La = 1 AND DongKeHoachId IS NULL;
            INSERT dbo.DUAN_KEHOACH_CHIPHI_CHITIET (Id, KeHoachId, NhomViecId, NoiDungChi, CachTinhId, SoNhanSu, KhoiLuong, DonGia, ThanhTien, GhiChu,
                                                    NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted, DVT, SoLuong, ThoiGian, IsDauRa, HeSoQuyDoi)
            SELECT r.DongKeHoachId, @kh, @nhom, r.TenGoi, 0, r.NhanSu, r.KhoiLuong,
                   CASE WHEN ISNULL(r.KhoiLuong, 0) > 0 THEN ROUND(ISNULL(r.ChiPhi, 0) / r.KhoiLuong, 2) ELSE ISNULL(r.ChiPhi, 0) END, ISNULL(r.ChiPhi, 0),
                   LEFT(N'[KHTT] ' + ISNULL(r.TenCha + N' · ', N'') + ISNULL(r.GhiChu, N''), 4000),
                   GETDATE(), LEFT(@u, 256), GETDATE(), LEFT(@u, 256), 1, 0, r.DVT, r.KhoiLuong,
                   CASE WHEN r.TuNgay IS NOT NULL AND r.DenNgay IS NOT NULL THEN DATEDIFF(day, r.TuNgay, r.DenNgay) + 1 END, 0, 1
            FROM #r r WHERE r.La = 1 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d WHERE d.Id = r.DongKeHoachId);

            -- liên kết công việc (một nguồn cho giao việc / chấm công)
            DECLARE @lan UNIQUEIDENTIFIER = NEWID();
            INSERT dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC_LS (Id, LanId, DongKeHoachId, KeHoachId, CongViecCu, CongViecMoi, HeSoCu, HeSoMoi, NguoiSua)
            SELECT NEWID(), @lan, r.DongKeHoachId, @kh, l.CongViecId, r.CongViecId, l.HeSo, CASE WHEN r.CongViecId IS NULL THEN NULL ELSE ISNULL(l.HeSo, 1) END, LEFT(@u, 256)
            FROM #r r LEFT JOIN dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC l ON l.DongKeHoachId = r.DongKeHoachId
            WHERE r.La = 1 AND ISNULL(l.CongViecId, '00000000-0000-0000-0000-000000000000') <> ISNULL(r.CongViecId, '00000000-0000-0000-0000-000000000000');
            DELETE l FROM dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC l JOIN #r r ON r.DongKeHoachId = l.DongKeHoachId
            WHERE r.La = 1 AND ISNULL(r.CongViecId, '00000000-0000-0000-0000-000000000000') <> l.CongViecId;
            INSERT dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC (DongKeHoachId, KeHoachId, CongViecId, HeSo, NguoiSua, NgaySua)
            SELECT r.DongKeHoachId, @kh, r.CongViecId, 1, LEFT(@u, 256), GETDATE() FROM #r r
            WHERE r.La = 1 AND r.CongViecId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC l WHERE l.DongKeHoachId = r.DongKeHoachId);

            -- tổng kế hoạch (cùng cách KeHoachChiPhiService.Update)
            UPDATE k SET ChiPhiTrienKhai = s.Tong, ChiPhiThuong = ROUND(s.Tong * ISNULL(k.PhanTramThuong, 0) / 100.0, 2),
                         TongChiPhiKeHoach = s.Tong + ROUND(s.Tong * ISNULL(k.PhanTramThuong, 0) / 100.0, 2), SoNhomViec = s.Nhom,
                         NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256)
            FROM dbo.DUAN_KEHOACH_CHIPHI k
            CROSS APPLY (SELECT ISNULL(SUM(d.ThanhTien), 0) Tong, COUNT(DISTINCT d.NhomViecId) Nhom FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d WHERE d.KeHoachId = k.Id AND d.IsDeleted = 0) s
            WHERE k.Id = @kh;

            -- 12/12/2026 khuya (chủ dự án: nguồn chung = Kế hoạch thực hiện): tổng mỗi công việc ở «Dự trù công việc» (Kế hoạch chi phí) theo bảng này.
            -- Chỉ dòng CHUNG (NhanSuId NULL, GhiChu '[KHTT]'); công việc đã phân người cụ thể ở Dự trù công việc thì giữ nguyên phần phân người.
            ;WITH kt AS (SELECT CongViecId, SUM(ISNULL(KhoiLuong, 0)) KL, SUM(ISNULL(ChiPhi, 0)) TT, MAX(NhanSu) SoNguoi
                         FROM #r WHERE La = 1 AND CongViecId IS NOT NULL GROUP BY CongViecId)
            SELECT * INTO #kt FROM kt;
            UPDATE d SET KhoiLuong = t.KL, ThanhTien = t.TT, DonGia = CASE WHEN t.KL > 0 THEN t.TT / t.KL END, SoNguoi = t.SoNguoi, GhiChu = N'[KHTT]', NguoiSua = LEFT(@u, 256), NgaySua = GETDATE()
            FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU d JOIN #kt t ON t.CongViecId = d.CongViecId
            WHERE d.DuAnId = @iDuAnId AND d.NhanSuId IS NULL
              AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU x WHERE x.DuAnId = @iDuAnId AND x.CongViecId = d.CongViecId AND x.NhanSuId IS NOT NULL);
            INSERT dbo.DUAN_KEHOACH_CHIPHI_DUTRU (Id, DuAnId, NhanSuId, CongViecId, KhoiLuong, DonGia, ThanhTien, GhiChu, NguoiSua, NgaySua, SoNguoi)
            SELECT NEWID(), @iDuAnId, NULL, t.CongViecId, t.KL, CASE WHEN t.KL > 0 THEN t.TT / t.KL END, t.TT, N'[KHTT]', LEFT(@u, 256), GETDATE(), t.SoNguoi
            FROM #kt t WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU x WHERE x.DuAnId = @iDuAnId AND x.CongViecId = t.CongViecId);
            -- công việc đã bỏ khỏi Kế hoạch thực hiện → gỡ dòng chung do bảng này tạo
            DELETE d FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU d
            WHERE d.DuAnId = @iDuAnId AND d.NhanSuId IS NULL AND d.GhiChu = N'[KHTT]' AND NOT EXISTS (SELECT 1 FROM #kt t WHERE t.CongViecId = d.CongViecId);

            END
            DELETE dbo.DUAN_KEHOACH_THUCHIEN WHERE DuAnId = @iDuAnId;
            INSERT dbo.DUAN_KEHOACH_THUCHIEN (Id, DuAnId, ChaId, HangMucHdId, CongViecId, TenGoi, DVT, KhoiLuong, NangSuat, NhanSu, MayMoc, TuNgay, DenNgay, ChiPhi, GhiChu, ThuTu, DongKeHoachId, NguoiSua, HopDongId, MaDichVu)
            SELECT Id, @iDuAnId, ChaId, HangMucHdId, CongViecId, TenGoi, DVT, KhoiLuong, NangSuat, NhanSu, MayMoc, TuNgay, DenNgay, ChiPhi, GhiChu, ThuTu, DongKeHoachId, @u,
                   CASE WHEN ChaId IS NULL THEN HopDongId END, CASE WHEN ChaId IS NULL THEN MaDichVu END FROM #r;
            EXEC dbo.sp_DUAN_KHTH_NguonLuc_DongBo @iDuAnId = @iDuAnId, @iNguoi = @u;   -- 16/12 dòng nguồn lực mất công việc gắn → thành dòng chi phí riêng   -- 14/12: hạng mục (dòng cha) thuộc hợp đồng + hạng mục chính của Bảng giá
        COMMIT;
        IF @iIm = 1 RETURN;
        SET @lenh = 'DOC';
        SELECT TOP 1 @kh = Id, @khTT = TrangThai, @khPB = PhienBan FROM dbo.DUAN_KEHOACH_CHIPHI WHERE DuAnId = @iDuAnId AND IsDeleted = 0 ORDER BY PhienBan DESC, NgaySua DESC;
    END

    IF @lenh <> 'DOC' THROW 51977, N'Lệnh không hợp lệ.', 1;

    /* khối lượng đã thực hiện theo công việc (chấm công sản lượng dự án) → tiến độ */
    SELECT v.CongViecId, SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) DaLam
    INTO #dl
    FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
    WHERE c.DuAnId = @iDuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND v.CongViecId IS NOT NULL
    GROUP BY v.CongViecId;

    SELECT (SELECT (SELECT ISNULL(MAX(Id), 0) FROM dbo.DUAN_KEHOACH_THUCHIEN_LS WHERE DuAnId = @iDuAnId) AS PhienLuu,
        CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_NGUONLUC WHERE DuAnId = @iDuAnId) THEN 1 ELSE 0 END AS bit) AS CoNguonLuc,
        JSON_QUERY((SELECT da.MaDuAn, da.TenDuAn, CONVERT(varchar(10), CAST(COALESCE(da.ThoiGianBatDau, da.NgayBatDau) AS date), 23) BatDau,
                CONVERT(varchar(10), CAST(COALESCE(da.ThoiGianKetThuc, da.NgayBanGiao) AS date), 23) KetThuc
         FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) AS DuAn,
        JSON_QUERY((SELECT k.Id, k.PhienBan, k.TrangThai, k.LyDoKhongDuyet, CONVERT(varchar(10), k.NgayDuyet, 23) NgayDuyet, k.NguoiDuyet,
                CAST(k.TongChiPhiKeHoach AS float) TongKeHoach,
                (SELECT CAST(ISNULL(SUM(d.ThanhTien), 0) AS float) FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d WHERE d.KeHoachId = k.Id AND d.IsDeleted = 0
                   AND ISNULL(d.GhiChu, N'') NOT LIKE N'[[]KHTT]%') DongKhac,
                (SELECT COUNT(*) FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d WHERE d.KeHoachId = k.Id AND d.IsDeleted = 0
                   AND ISNULL(d.GhiChu, N'') NOT LIKE N'[[]KHTT]%') SoDongKhac
         FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.Id = @kh FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) AS KeHoach,
        (SELECT h.Id, h.NoiDung, h.DVT, h.SoLuong, h.HopDongId, h.MaDichVu, h.LaConLai FROM dbo.DUAN_HOPDONG_HANGMUC h WHERE h.DuAnId = @iDuAnId AND h.IsDeleted = 0 ORDER BY h.ThuTu FOR JSON PATH) AS HangMucHd,
        /* 14/12 chủ dự án «Tab Kế hoạch cũng phân hạng mục như bên hợp đồng»: danh sách hợp đồng + hạng mục chính của từng hợp đồng (cùng Bảng giá) */
        JSON_QUERY(ISNULL((SELECT g.Id, g.SoHopDong, g.TenHopDong, CAST(g.GiaTriHopDong AS float) GiaTriHopDong,
                JSON_QUERY((SELECT N'[' + STRING_AGG(N'"' + STRING_ESCAPE(v.MaDichVu, 'json') + N'"', N',') WITHIN GROUP (ORDER BY v.ThuTu, v.MaDichVu) + N']'
                            FROM dbo.DUAN_HOPDONG_DICHVU v WHERE v.HopDongId = g.Id)) DichVu
            FROM dbo.DUAN_QUANLYDUAN_HOPDONG g WHERE g.DuAnId = @iDuAnId AND ISNULL(g.IsDeleted, 0) = 0 ORDER BY g.NgayTao, g.Id FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS HopDong,
        (SELECT t.Id, t.ChaId, t.HangMucHdId, t.CongViecId, dm.Ma MaCongViec, t.TenGoi, t.DVT, t.KhoiLuong, t.NangSuat, t.NhanSu, t.MayMoc,
                CONVERT(varchar(10), t.TuNgay, 23) TuNgay, CONVERT(varchar(10), t.DenNgay, 23) DenNgay, t.ChiPhi, t.GhiChu, t.DongKeHoachId, dl.DaLam, t.HopDongId, t.MaDichVu,
                tt.ThucTe, tt.ChoChi, tt.SoKhoan
         FROM dbo.DUAN_KEHOACH_THUCHIEN t
         OUTER APPLY (SELECT CAST(SUM(CASE WHEN k.TrangThaiId = 1 THEN ISNULL(k.ThanhTienThucTe, 0) ELSE 0 END) AS float) ThucTe,
                             CAST(SUM(CASE WHEN k.TrangThaiId = 1 THEN 0 ELSE ISNULL(k.ThanhTienThucTe, 0) END) AS float) ChoChi, COUNT(k.Id) SoKhoan
                      FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k WHERE t.DongKeHoachId IS NOT NULL AND k.DongKeHoachId = t.DongKeHoachId) tt LEFT JOIN dbo.DM_CONGVIEC dm ON dm.Id = t.CongViecId LEFT JOIN #dl dl ON dl.CongViecId = t.CongViecId
         WHERE t.DuAnId = @iDuAnId ORDER BY t.ThuTu FOR JSON PATH, INCLUDE_NULL_VALUES) AS Dong,
        /* chưa lập kế hoạch thực hiện → gợi ý từ dòng kế hoạch chi phí sẵn có (giữ Id dòng để lưu là cập nhật tại chỗ, không nhân đôi) */
        (SELECT d.Id DongKeHoachId, l.CongViecId, LTRIM(RTRIM(d.NoiDungChi)) TenGoi, d.DVT, COALESCE(d.SoLuong, d.KhoiLuong) KhoiLuong, d.SoNhanSu NhanSu,
                CAST(d.ThanhTien AS float) ChiPhi, dl.DaLam
         FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d LEFT JOIN dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC l ON l.DongKeHoachId = d.Id LEFT JOIN #dl dl ON dl.CongViecId = l.CongViecId
         WHERE d.KeHoachId = @kh AND d.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_THUCHIEN t WHERE t.DuAnId = @iDuAnId)
         ORDER BY d.NgayTao FOR JSON PATH, INCLUDE_NULL_VALUES) AS GoiY,
        /* 14/12: mọi khoản chi thực tế của dự án (bảng «Ghi nhận chi phí») — khoản chấm công sản lượng chỉ xem */
        (SELECT k.Id, k.KeHoachId, NULLIF(k.DongKeHoachId, '00000000-0000-0000-0000-000000000000') DongKeHoachId, CONVERT(varchar(10), k.NgayChi, 23) NgayChi, k.NoiDungChi,
                k.SoLuong, k.DVT, k.KhoiLuongDat, k.DonGiaChi, CAST(k.ThanhTienThucTe AS float) ThanhTienThucTe, k.TrangThaiId, k.NguonId, k.TenNguon, k.TenNhomViec, k.GhiChu,
                CAST(CASE WHEN k.GhiChu LIKE N'[[]chamnhanh:%' THEN 1 ELSE 0 END AS bit) LaChamCong,
                CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_DINHKEM f WHERE f.LienKetId = k.Id) THEN 1 ELSE 0 END AS bit) CoTep
         FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = k.KeHoachId AND kh.DuAnId = @iDuAnId
         ORDER BY k.NgayChi DESC, k.NoiDungChi FOR JSON PATH, INCLUDE_NULL_VALUES) AS KhoanChi,
        (SELECT CAST(COUNT(*) AS int) FROM dbo.DUAN_KHTH_KHOANCHI_LS WHERE DuAnId = @iDuAnId) AS SoLanChi,
        (SELECT CAST(COUNT(*) AS int) FROM dbo.DUAN_KEHOACH_THUCHIEN_LS WHERE DuAnId = @iDuAnId) AS SoLanLuu,
        CONVERT(varchar(10), GETDATE(), 23) AS HomNay
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_QLDA_ThongTinThem
    @iUserName varchar(256), @iLenh varchar(10), @iDuAnId uniqueidentifier, @iDichVu nvarchar(400) = NULL, @iPhongBanId uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF @iLenh = 'luu'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND ISNULL(IsDeleted, 0) = 0) THROW 50621, N'Không tìm thấy dự án.', 1;
        IF dbo.fn_HT_LaCeoDonVi(@iUserName) = 0 AND dbo.fn_HT_CoChucNang(@iUserName, 'duan_moiduancontroller') = 0 AND dbo.fn_DUAN_TrongPhamVi(@iUserName, @iDuAnId) = 0
            /* 16/12 cùng quyền nút Lưu của form: có Cập nhật «Quản lý dự án» và là người tạo dự án / kế toán (thấy mọi dự án) — trước đó hai trường này không lưu được */
            AND NOT (dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'quanlyduancontroller') & 4 = 4
                     AND (dbo.fn_HT_CoChucNang(@iUserName, 'ketoancontroller') = 1 OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND NguoiTao = @iUserName))) THROW 50622, N'Bạn không có quyền cập nhật dự án này.', 1;
        SET @iDichVu = NULLIF(LTRIM(RTRIM(@iDichVu)), N'');
        BEGIN TRAN;
        INSERT dbo.DUAN_QUANLYDUAN_THONGTINTHEM_LS (DuAnId, DichVuCu, PhongBanIdCu, DichVuMoi, PhongBanIdMoi, Nguoi)
        SELECT @iDuAnId, t.DichVu, t.PhongBanId, @iDichVu, @iPhongBanId, @iUserName
        FROM (SELECT 1 x) a LEFT JOIN dbo.DUAN_QUANLYDUAN_THONGTINTHEM t ON t.DuAnId = @iDuAnId
        WHERE ISNULL(t.DichVu, N'') <> ISNULL(@iDichVu, N'') OR ISNULL(t.PhongBanId, '00000000-0000-0000-0000-000000000000') <> ISNULL(@iPhongBanId, '00000000-0000-0000-0000-000000000000');
        MERGE dbo.DUAN_QUANLYDUAN_THONGTINTHEM AS d USING (SELECT @iDuAnId DuAnId) s ON d.DuAnId = s.DuAnId
        WHEN MATCHED THEN UPDATE SET DichVu = @iDichVu, PhongBanId = @iPhongBanId, NguoiCapNhat = @iUserName, NgayCapNhat = GETDATE()
        WHEN NOT MATCHED THEN INSERT (DuAnId, DichVu, PhongBanId, NguoiCapNhat) VALUES (@iDuAnId, @iDichVu, @iPhongBanId, @iUserName);
        EXEC dbo.sp_DUAN_DichVu_DongBoLoai @DuAnId = @iDuAnId, @NguoiTao = @iUserName;   -- 14/12: dịch vụ = phân loại dự án (một nguồn)
        COMMIT;
    END
    SELECT CAST(@iDuAnId AS varchar(36)) DuAnId, dbo.fn_DUAN_DichVuMa(@iDuAnId) DichVu, CAST(t.PhongBanId AS varchar(36)) PhongBanId, t.NguoiCapNhat, t.NgayCapNhat,
           (SELECT STRING_AGG(c.TenGoi, ', ') WITHIN GROUP (ORDER BY c.LaChinh DESC, c.TenGoi) FROM dbo.fn_DUAN_CacLoaiDuAn(@iDuAnId) c) TenDichVu
    FROM (SELECT 1 x) a LEFT JOIN dbo.DUAN_QUANLYDUAN_THONGTINTHEM t ON t.DuAnId = @iDuAnId;
END
GO
/* TÌNH TRẠNG: DEV ✓ 16/12/2026 · PROD ✓ 16/12/2026 09:50 (chủ dự án «Chạy PROD»; md5 9/9 khớp DEV). Về bản cũ: _saoluu_PROD_truoc_capnhat_4tab_16-12.sql */
