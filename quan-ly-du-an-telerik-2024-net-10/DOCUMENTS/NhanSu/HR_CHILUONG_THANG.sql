/* =====================================================================================
   CHI LƯƠNG THÁNG (30/11/2026) — nhập file chuyển khoản lương của ngân hàng → danh sách người được trả lương.
   Màn: /Luong/ChiLuongThang (Quản lý lương › ① Đầu vào). BE: api/chiluong/… (ChiLuongService, khớp người ở C#).
   - HR_TRALUONG_NHAP : từng dòng của file chuyển khoản (lô nhập), kết quả khớp, trạng thái KHOP/CHUA/BOQUA.
   - HR_TRALUONG_KHOA : khoá tháng (đã chốt thì không nhập/gán/xoá được, mở khoá phải có quyền).
   - HR_TRALUONG_THANG: danh sách chuẩn người được trả lương (dùng cho thống kê giờ công). Dòng do màn này tạo có
     NguoiTao = 'nhap-ck'; dòng đồng bộ Drive 2026 ('dongbo-drive-2026') giữ nguyên, không trùng người.
   - HR_NHANSU_DONGBO_LOG: nhật ký khi áp dụng gợi ý sửa hồ sơ nhân sự (nghỉ việc / đổi loại) — phục hồi được.
   Chạy được nhiều lần. Tạo y hệt trên DEV và PROD. Cần HR_TRALUONG_THANG.sql chạy trước.
   ===================================================================================== */
IF OBJECT_ID('dbo.HR_TRALUONG_NHAP') IS NULL
BEGIN
    CREATE TABLE dbo.HR_TRALUONG_NHAP (
        Id          uniqueidentifier NOT NULL CONSTRAINT PK_HR_TRALUONG_NHAP PRIMARY KEY DEFAULT NEWID(),
        Nam         int NOT NULL,
        Thang       int NOT NULL,
        LoNhap      uniqueidentifier NOT NULL,
        TenFile     nvarchar(300) NULL,
        Dong        int NULL,
        HoTen       nvarchar(200) NULL,
        SoTaiKhoan  varchar(50) NULL,
        SoTien      decimal(18, 0) NULL,
        NoiDung     nvarchar(500) NULL,
        NhanSuId    uniqueidentifier NULL,
        CachKhop    varchar(20) NULL,          -- stk / user / ten / tay
        TrangThai   varchar(10) NOT NULL DEFAULT 'CHUA',   -- KHOP / CHUA / BOQUA
        GhiChu      nvarchar(300) NULL,
        NgayTao     datetime NOT NULL DEFAULT GETDATE(),
        NguoiTao    varchar(256) NULL,
        NgaySua     datetime NULL,
        NguoiSua    varchar(256) NULL,
        IsDeleted   bit NOT NULL DEFAULT 0
    );
    CREATE INDEX IX_HR_TRALUONG_NHAP_KY ON dbo.HR_TRALUONG_NHAP (Nam, Thang) WHERE IsDeleted = 0;
END
GO
IF OBJECT_ID('dbo.HR_TRALUONG_KHOA') IS NULL
    CREATE TABLE dbo.HR_TRALUONG_KHOA (
        Nam int NOT NULL, Thang int NOT NULL, NgayKhoa datetime NOT NULL DEFAULT GETDATE(), NguoiKhoa varchar(256) NULL,
        CONSTRAINT PK_HR_TRALUONG_KHOA PRIMARY KEY (Nam, Thang));
GO
IF OBJECT_ID('dbo.HR_NHANSU_DONGBO_LOG') IS NULL
    CREATE TABLE dbo.HR_NHANSU_DONGBO_LOG (Id uniqueidentifier NOT NULL PRIMARY KEY DEFAULT NEWID(), NhanSuId uniqueidentifier NOT NULL, Truong varchar(64) NOT NULL,
        GiaTriCu nvarchar(200) NULL, GiaTriMoi nvarchar(200) NULL, Nguon nvarchar(500) NULL, NgayTao datetime NOT NULL DEFAULT GETDATE(), NguoiTao varchar(256) NULL, DaPhucHoi bit NOT NULL DEFAULT 0);
GO

-- Dựng lại các dòng 'nhap-ck' của tháng trong HR_TRALUONG_THANG từ các dòng đã khớp
CREATE OR ALTER PROCEDURE dbo.sp_CL_CapNhatThang @iNam int, @iThang int
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM dbo.HR_TRALUONG_THANG WHERE Nam = @iNam AND Thang = @iThang AND NguoiTao = 'nhap-ck';
    ;WITH k AS (
        SELECT n.NhanSuId, SUM(n.SoTien) SoTien,
               STUFF((SELECT DISTINCT '; ' + x.TenFile FROM dbo.HR_TRALUONG_NHAP x
                      WHERE x.IsDeleted = 0 AND x.Nam = @iNam AND x.Thang = @iThang AND x.NhanSuId = n.NhanSuId AND x.TrangThai = 'KHOP'
                      FOR XML PATH(''), TYPE).value('.', 'nvarchar(max)'), 1, 2, '') Nguon
        FROM dbo.HR_TRALUONG_NHAP n
        WHERE n.IsDeleted = 0 AND n.Nam = @iNam AND n.Thang = @iThang AND n.TrangThai = 'KHOP' AND n.NhanSuId IS NOT NULL
        GROUP BY n.NhanSuId)
    INSERT INTO dbo.HR_TRALUONG_THANG (NhanSuId, Nam, Thang, Loai, SoTien, Nguon, GhiChu, NguoiTao)
    SELECT k.NhanSuId, @iNam, @iThang, CASE WHEN ns.LoaiNhanVienId IN (1, 2, 4) THEN 'NV' ELSE 'CTV' END, k.SoTien, LEFT(k.Nguon, 1000),
           N'Nhập file chuyển khoản (màn Chi lương tháng)', 'nhap-ck'
    FROM k JOIN dbo.THONGTINNHANSU ns ON ns.Id = k.NhanSuId
    WHERE NOT EXISTS (SELECT 1 FROM dbo.HR_TRALUONG_THANG t WHERE t.NhanSuId = k.NhanSuId AND t.Nam = @iNam AND t.Thang = @iThang AND t.IsDeleted = 0);
END
GO

-- Nhập một lô (một file): @iJson = [{HoTen, SoTaiKhoan, SoTien, NoiDung, Dong, NhanSuId, CachKhop}] — khớp sẵn ở C#.
-- Nhập lại cùng tên file trong tháng thì lô cũ bị thay (xoá mềm).
CREATE OR ALTER PROCEDURE dbo.sp_CL_Nhap @iNam int, @iThang int, @iTenFile nvarchar(300), @iJson nvarchar(max), @iNguoi varchar(256)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF @iThang NOT BETWEEN 1 AND 12 OR @iNam NOT BETWEEN 2000 AND 2100 THROW 54001, N'Kỳ không hợp lệ.', 1;
    IF EXISTS (SELECT 1 FROM dbo.HR_TRALUONG_KHOA WHERE Nam = @iNam AND Thang = @iThang) THROW 54002, N'Tháng đã khoá, mở khoá trước khi nhập.', 1;
    IF ISJSON(@iJson) <> 1 THROW 54003, N'Dữ liệu không hợp lệ.', 1;
    DECLARE @lo uniqueidentifier = NEWID();
    BEGIN TRAN;
    UPDATE dbo.HR_TRALUONG_NHAP SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @iNguoi
    WHERE Nam = @iNam AND Thang = @iThang AND IsDeleted = 0 AND TenFile = @iTenFile;
    INSERT INTO dbo.HR_TRALUONG_NHAP (Nam, Thang, LoNhap, TenFile, Dong, HoTen, SoTaiKhoan, SoTien, NoiDung, NhanSuId, CachKhop, TrangThai, NguoiTao)
    SELECT @iNam, @iThang, @lo, @iTenFile, j.Dong, LEFT(j.HoTen, 200), LEFT(j.SoTaiKhoan, 50), j.SoTien, LEFT(j.NoiDung, 500),
           ns.Id, CASE WHEN ns.Id IS NULL THEN NULL ELSE j.CachKhop END, CASE WHEN ns.Id IS NULL THEN 'CHUA' ELSE 'KHOP' END, @iNguoi
    FROM OPENJSON(@iJson) WITH (Dong int, HoTen nvarchar(200), SoTaiKhoan varchar(50), SoTien decimal(18, 0), NoiDung nvarchar(500), NhanSuId uniqueidentifier, CachKhop varchar(20)) j
    LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = j.NhanSuId AND ISNULL(ns.IsDeleted, 0) = 0;
    EXEC dbo.sp_CL_CapNhatThang @iNam, @iThang;
    COMMIT;
    SELECT @lo LoNhap, COUNT(*) SoDong, SUM(CASE WHEN TrangThai = 'KHOP' THEN 1 ELSE 0 END) SoKhop
    FROM dbo.HR_TRALUONG_NHAP WHERE LoNhap = @lo;
END
GO

-- Gán tay / bỏ qua / bỏ gán một dòng
CREATE OR ALTER PROCEDURE dbo.sp_CL_Gan @iId uniqueidentifier, @iNhanSuId uniqueidentifier = NULL, @iBoQua bit = 0, @iNguoi varchar(256)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @n int, @t int;
    SELECT @n = Nam, @t = Thang FROM dbo.HR_TRALUONG_NHAP WHERE Id = @iId AND IsDeleted = 0;
    IF @n IS NULL THROW 54004, N'Không tìm thấy dòng.', 1;
    IF EXISTS (SELECT 1 FROM dbo.HR_TRALUONG_KHOA WHERE Nam = @n AND Thang = @t) THROW 54002, N'Tháng đã khoá, mở khoá trước khi sửa.', 1;
    IF @iNhanSuId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @iNhanSuId AND ISNULL(IsDeleted, 0) = 0) THROW 54005, N'Nhân sự không tồn tại.', 1;
    BEGIN TRAN;
    UPDATE dbo.HR_TRALUONG_NHAP
    SET NhanSuId = CASE WHEN @iBoQua = 1 THEN NULL ELSE @iNhanSuId END,
        CachKhop = CASE WHEN @iBoQua = 0 AND @iNhanSuId IS NOT NULL THEN 'tay' END,
        TrangThai = CASE WHEN @iBoQua = 1 THEN 'BOQUA' WHEN @iNhanSuId IS NULL THEN 'CHUA' ELSE 'KHOP' END,
        NgaySua = GETDATE(), NguoiSua = @iNguoi
    WHERE Id = @iId;
    EXEC dbo.sp_CL_CapNhatThang @n, @t;
    COMMIT;
END
GO

-- Xoá (mềm) một lô nhập theo tên file
CREATE OR ALTER PROCEDURE dbo.sp_CL_XoaLo @iNam int, @iThang int, @iTenFile nvarchar(300), @iNguoi varchar(256)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF EXISTS (SELECT 1 FROM dbo.HR_TRALUONG_KHOA WHERE Nam = @iNam AND Thang = @iThang) THROW 54002, N'Tháng đã khoá, mở khoá trước khi xoá.', 1;
    BEGIN TRAN;
    UPDATE dbo.HR_TRALUONG_NHAP SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @iNguoi
    WHERE Nam = @iNam AND Thang = @iThang AND IsDeleted = 0 AND TenFile = @iTenFile;
    EXEC dbo.sp_CL_CapNhatThang @iNam, @iThang;
    COMMIT;
END
GO

-- Khoá / mở khoá tháng
CREATE OR ALTER PROCEDURE dbo.sp_CL_Khoa @iNam int, @iThang int, @iKhoa bit, @iNguoi varchar(256)
AS
BEGIN
    SET NOCOUNT ON;
    IF @iKhoa = 1 AND NOT EXISTS (SELECT 1 FROM dbo.HR_TRALUONG_KHOA WHERE Nam = @iNam AND Thang = @iThang)
        INSERT INTO dbo.HR_TRALUONG_KHOA (Nam, Thang, NguoiKhoa) VALUES (@iNam, @iThang, @iNguoi);
    IF @iKhoa = 0 DELETE FROM dbo.HR_TRALUONG_KHOA WHERE Nam = @iNam AND Thang = @iThang;
END
GO

-- Dữ liệu màn hình của một tháng: (1) dòng nhập, (2) tóm tắt, (3) các file đã nhập
CREATE OR ALTER PROCEDURE dbo.sp_CL_DanhSach @iNam int, @iThang int
AS
BEGIN
    SET NOCOUNT ON;
    SELECT n.Id, n.TenFile, n.Dong, n.HoTen, n.SoTaiKhoan, n.SoTien, n.NoiDung, n.NhanSuId, n.CachKhop, n.TrangThai,
           ns.HoTen HoTenHeThong, ns.MaNhanSu, ns.LoaiNhanVienId, ns.IsActived
    FROM dbo.HR_TRALUONG_NHAP n LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = n.NhanSuId
    WHERE n.IsDeleted = 0 AND n.Nam = @iNam AND n.Thang = @iThang
    ORDER BY CASE n.TrangThai WHEN 'CHUA' THEN 0 WHEN 'KHOP' THEN 1 ELSE 2 END, n.TenFile, n.Dong;

    SELECT (SELECT COUNT(*) FROM dbo.HR_TRALUONG_NHAP WHERE IsDeleted = 0 AND Nam = @iNam AND Thang = @iThang) SoDong,
           (SELECT COUNT(*) FROM dbo.HR_TRALUONG_NHAP WHERE IsDeleted = 0 AND Nam = @iNam AND Thang = @iThang AND TrangThai = 'KHOP') SoKhop,
           (SELECT COUNT(*) FROM dbo.HR_TRALUONG_NHAP WHERE IsDeleted = 0 AND Nam = @iNam AND Thang = @iThang AND TrangThai = 'CHUA') SoChua,
           (SELECT COUNT(*) FROM dbo.HR_TRALUONG_NHAP WHERE IsDeleted = 0 AND Nam = @iNam AND Thang = @iThang AND TrangThai = 'BOQUA') SoBoQua,
           (SELECT COUNT(*) FROM dbo.HR_TRALUONG_THANG WHERE IsDeleted = 0 AND Nam = @iNam AND Thang = @iThang) SoNguoi,
           (SELECT COUNT(*) FROM dbo.HR_TRALUONG_THANG WHERE IsDeleted = 0 AND Nam = @iNam AND Thang = @iThang AND Loai = 'NV') SoNV,
           (SELECT COUNT(*) FROM dbo.HR_TRALUONG_THANG WHERE IsDeleted = 0 AND Nam = @iNam AND Thang = @iThang AND NguoiTao <> 'nhap-ck') SoNguoiNguonKhac,
           k.NgayKhoa, k.NguoiKhoa
    FROM (SELECT 1 x) d LEFT JOIN dbo.HR_TRALUONG_KHOA k ON k.Nam = @iNam AND k.Thang = @iThang;

    SELECT TenFile, COUNT(*) SoDong, SUM(CASE WHEN TrangThai = 'KHOP' THEN 1 ELSE 0 END) SoKhop, SUM(SoTien) TongTien, MAX(NgayTao) NgayNhap, MAX(NguoiTao) NguoiNhap
    FROM dbo.HR_TRALUONG_NHAP WHERE IsDeleted = 0 AND Nam = @iNam AND Thang = @iThang
    GROUP BY TenFile ORDER BY MAX(NgayTao) DESC;
END
GO

-- Cảnh báo phần SQL: (1) đang làm mà 2 tháng liền không được chi (đã từng được chi), (2) chứng từ ghi tiền công CTV mà hồ sơ là NV
CREATE OR ALTER PROCEDURE dbo.sp_CL_CanhBao @iNam int, @iThang int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @k int = @iNam * 12 + @iThang;
    -- (1) chỉ xét khi tháng này và tháng trước đều đã có dữ liệu chi
    IF EXISTS (SELECT 1 FROM dbo.HR_TRALUONG_THANG WHERE IsDeleted = 0 AND Nam * 12 + Thang = @k)
       AND EXISTS (SELECT 1 FROM dbo.HR_TRALUONG_THANG WHERE IsDeleted = 0 AND Nam * 12 + Thang = @k - 1)
        SELECT 'NGHI' Loai, ns.Id NhanSuId, ns.HoTen, ns.MaNhanSu, ns.LoaiNhanVienId, ns.NgayKetThucHopDong,
               MAX(t.Nam * 12 + t.Thang) KyCuoi,
               EOMONTH(DATEFROMPARTS((MAX(t.Nam * 12 + t.Thang) - 1) / 12, (MAX(t.Nam * 12 + t.Thang) - 1) % 12 + 1, 1)) NgayCuoiDeXuat
        FROM dbo.THONGTINNHANSU ns JOIN dbo.HR_TRALUONG_THANG t ON t.NhanSuId = ns.Id AND t.IsDeleted = 0
        WHERE ISNULL(ns.IsDeleted, 0) = 0 AND ISNULL(ns.IsActived, 1) = 1
        GROUP BY ns.Id, ns.HoTen, ns.MaNhanSu, ns.LoaiNhanVienId, ns.NgayKetThucHopDong
        HAVING MAX(t.Nam * 12 + t.Thang) <= @k - 2
           AND MAX(t.Nam * 12 + t.Thang) >= @k - 6;   -- chỉ người mới ngừng gần đây (trong 6 tháng)
    ELSE SELECT TOP 0 'NGHI' Loai, CAST(NULL AS uniqueidentifier) NhanSuId, CAST(NULL AS nvarchar(200)) HoTen, CAST(NULL AS varchar(50)) MaNhanSu, CAST(NULL AS int) LoaiNhanVienId, CAST(NULL AS datetime) NgayKetThucHopDong, 0 KyCuoi, CAST(NULL AS date) NgayCuoiDeXuat;

    -- (2)
    SELECT DISTINCT 'LOAI' Loai, ns.Id NhanSuId, ns.HoTen, ns.MaNhanSu, ns.LoaiNhanVienId, n.NoiDung
    FROM dbo.HR_TRALUONG_NHAP n JOIN dbo.THONGTINNHANSU ns ON ns.Id = n.NhanSuId
    WHERE n.IsDeleted = 0 AND n.Nam = @iNam AND n.Thang = @iThang AND n.TrangThai = 'KHOP'
      AND ISNULL(ns.LoaiNhanVienId, 0) IN (0, 1, 2, 4)
      AND (n.NoiDung LIKE N'%tien cong%' OR n.NoiDung LIKE N'%tiền công%')
      AND NOT EXISTS (SELECT 1 FROM dbo.HR_TRALUONG_NHAP m WHERE m.IsDeleted = 0 AND m.Nam = @iNam AND m.Thang = @iThang AND m.NhanSuId = n.NhanSuId
                      AND m.TrangThai = 'KHOP' AND (m.NoiDung LIKE N'%luong%' OR m.NoiDung LIKE N'%lương%') AND m.NoiDung NOT LIKE N'%tam ung%');
END
GO

-- Áp dụng gợi ý sửa hồ sơ (có nhật ký, phục hồi được): Truong = IsActived | LoaiNhanVienId | NgayKetThucHopDong
CREATE OR ALTER PROCEDURE dbo.sp_CL_ApDung @iNhanSuId uniqueidentifier, @iTruong varchar(64), @iGiaTri nvarchar(50), @iNguon nvarchar(500), @iNguoi varchar(256)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF @iTruong NOT IN ('IsActived', 'LoaiNhanVienId', 'NgayKetThucHopDong') THROW 54006, N'Trường không được phép.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @iNhanSuId AND ISNULL(IsDeleted, 0) = 0) THROW 54005, N'Nhân sự không tồn tại.', 1;
    IF @iTruong = 'LoaiNhanVienId' AND TRY_CONVERT(int, @iGiaTri) NOT BETWEEN 1 AND 8 THROW 54007, N'Loại nhân viên không hợp lệ.', 1;
    IF @iTruong = 'IsActived' AND @iGiaTri NOT IN ('0', '1') THROW 54007, N'Trạng thái không hợp lệ.', 1;
    IF @iTruong = 'NgayKetThucHopDong' AND TRY_CONVERT(date, @iGiaTri) IS NULL THROW 54007, N'Ngày không hợp lệ.', 1;
    BEGIN TRAN;
    INSERT INTO dbo.HR_NHANSU_DONGBO_LOG (NhanSuId, Truong, GiaTriCu, GiaTriMoi, Nguon, NguoiTao)
    SELECT Id, @iTruong,
           CASE @iTruong WHEN 'IsActived' THEN CONVERT(nvarchar(10), IsActived) WHEN 'LoaiNhanVienId' THEN CONVERT(nvarchar(10), LoaiNhanVienId) ELSE CONVERT(nvarchar(10), NgayKetThucHopDong, 23) END,
           @iGiaTri, @iNguon, @iNguoi
    FROM dbo.THONGTINNHANSU WHERE Id = @iNhanSuId;
    IF @iTruong = 'IsActived' UPDATE dbo.THONGTINNHANSU SET IsActived = CONVERT(bit, @iGiaTri), NgaySua = GETDATE(), NguoiSua = @iNguoi WHERE Id = @iNhanSuId;
    IF @iTruong = 'LoaiNhanVienId' UPDATE dbo.THONGTINNHANSU SET LoaiNhanVienId = CONVERT(int, @iGiaTri), NgaySua = GETDATE(), NguoiSua = @iNguoi WHERE Id = @iNhanSuId;
    IF @iTruong = 'NgayKetThucHopDong' UPDATE dbo.THONGTINNHANSU SET NgayKetThucHopDong = CONVERT(date, @iGiaTri), NgaySua = GETDATE(), NguoiSua = @iNguoi WHERE Id = @iNhanSuId;
    COMMIT;
END
GO
