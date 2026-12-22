/* ma_nhansu_rangbuoc_11-12.sql — Ràng buộc chặt mã nhân sự ↔ nhóm NS ↔ chức danh ↔ mã máy chấm công theo thời gian (11/12/2026)
   Chủ dự án: «Nhóm NS là cố định. Mã NS của từng cá nhân sẽ thay đổi thì thay đổi chức danh theo thời gian, cho lịch sử theo dõi và mã
   cũng tự động thay đổi theo quy cách, khi đó dữ liệu máy chấm công cũng đồng bộ với mã nhân sự. Hãy ràng buộc cho chặt chẽ vấn đề này
   (có thể linh hoạt các tình huống thao tác khi đổi mã chấm công)».

   MÔ HÌNH — mã NS = TIỀN TỐ (theo nhóm + chức danh tại ngày) + ĐUÔI (cố định theo người):
     · Nhóm NS cố định theo người (HR_NHANSU_DINHDANH.Nhom): NS01 nhân sự công ty (NS01_ lãnh đạo — trưởng phòng / giám đốc,
       NS01_NS_ còn lại) · NS02 cộng tác viên thường xuyên (NS02_CTV_) · NS04 thời vụ (NS04_). Đổi nhóm chỉ khi: (a) quản trị
       (admin / ceo) đổi có lý do, hoặc (b) đã «Chuyển nhóm» có ngày (HR_NHANSU_CHUYENNHOM chưa hoàn tác). Sửa loại nhân viên /
       chức vụ ngoài 2 đường đó mà lệch nhóm → KHÔNG tự đổi mã, báo «Lệch nhóm» để quản trị xác nhận.
     · Đuôi cố định theo người (HR_NHANSU_DINHDANH.Duoi, duy nhất): đổi phần chữ chỉ quản trị (có lý do); mã trùng thì người có quyền
       Sửa «Thông tin nhân sự» được thêm / đổi SỐ sau đuôi (sontc → sontc2) qua luồng đổi mã / sửa nhanh / duoi-doi (chủ dự án 11/12).
     · Trong nhóm NS01, đổi chức danh lãnh đạo ↔ không lãnh đạo → mã TỰ đổi NS01_ ↔ NS01_NS_ (job 30 phút, sp_HR_NhanSu_MaDongBo),
       hiệu lực = ngày hiệu lực chức vụ trong lịch sử hồ sơ (HR_NHANSU_LICHSU; ngày tương lai thì chờ tới ngày).
     · Sổ sở hữu mã HR_NHANSU_MA_SOHUU (Ma PK): mỗi mã NS (kể cả mã cũ, hồ sơ đã xoá) chỉ thuộc MỘT người, không bao giờ cấp lại.
     · Dòng thời gian mã NS HR_NHANSU_MA_HIEULUC (từ ngày – đến ngày, lần đổi, ai): tra «mã của người X tại ngày D».
     · Mã máy chấm công theo thời gian CC_MAY_MA_HIEULUC (từ lúc – đến lúc): một mã máy tại một thời điểm chỉ thuộc một người
       (trigger chặn chồng khoảng), một người nhiều mã; sp_CC_May_GhiLuot tra người theo THỜI ĐIỂM lượt chấm → lượt cũ luôn về đúng
       người dù mã máy sau này cấp lại. CC_MAY_MA vẫn là «mã đang dùng» (mọi đường cũ ghi vào đó, trigger tự ghi dòng thời gian).
     · Đổi mã NS (luồng sẵn có sp_HR_NhanSu_MaChamCong 'ap' / sửa nhanh sp_HR_NSN_Luu) → trigger trên HR_NHANSU_MACU kiểm nhóm / đuôi /
       tiền tố / chủ mã rồi ghi dòng thời gian; mã cũ vẫn giữ trong CC_MAY_MA để máy chưa kịp cập nhật vẫn chấm đúng người;
       TAIKHOAN.MaNV đổi theo → máy đã cập nhật mã mới cũng đúng người. Khi máy đã cập nhật: «Đóng mã cũ» (may-dong).
     · Hoàn tác: phục hồi theo lần (sẵn có) → trigger huỷ dòng thời gian của lần đó, mở lại dòng trước, huỷ mã máy giữ ở lần đó,
       trả nhóm / đuôi nếu lần đó đổi; đặt «giữ mã» để job không tự đổi lại khi chức danh / loại chưa đổi.
     · Chỉ mục duy nhất: THONGTINNHANSU.MaNhanSu (hồ sơ chưa xoá), TAIKHOAN.MaNV (tài khoản chưa xoá) — DB tự chặn trùng.

   SP dbo.sp_HR_NhanSu_MaRangBuoc @Lenh:
     'kiem' (đọc: ràng buộc vi phạm) · 'ls-nguoi' {NhanSuId} (lịch sử mã NS + nhóm/đuôi + mã máy) · 'dongbo' (@ThuKhong=1 xem trước)
     · 'nhom-doi' {NhanSuId, Nhom, LyDo, TuNgay} · 'duoi-doi' {NhanSuId, Duoi, LyDo} (admin / ceo)
     · 'may-gan-hl' {MaMay, TaiKhoanId, TuLuc, DenLuc?, LyDo} · 'may-dong' {MaMay, DenLuc, LyDo} · 'may-huy' {Id, LyDo}
       (quyền Sửa / Duyệt «Quản lý chấm công» hoặc ceo) · 'khoitao' (dựng sổ từ dữ liệu hiện có — chạy trong tệp này).
   dbo.sp_HR_NhanSu_MaDongBo (không tham số) cho job NhacVanHanh.
   Đi kèm: ma_nhansu_rangbuoc_va_sp_11-12.py vá sp_CC_May_GhiLuot (tra theo thời điểm) + sp_HR_NhanSu_MaChamCong (cho job hệ thống).
   Idempotent. Đã chạy: DEV 11/12/2026 · PROD 11/12/2026 (md5 16/16 khớp; khoitao SoHuu 1057, DinhDanh 559, HieuLuc 1045, MayHieuLuc 95)
   Bản 2 (11/12 khuya, sửa lỗi demo PROD): may-gan-hl nhận giờ không giây (ô datetime-local); thông báo chồng khoảng «từ đầu» thay 1900-01-01;
     nhom-doi / duoi-doi ghi đúng người thao tác vào CC_MAY_MA.NguoiGan + Nguon dòng thời gian (trước ghi he-thong:quantri).
     DEV ✓ 11/12 · PROD ✓ 11/12 khuya (chủ dự án «Chạy PROD»; md5 15/15 DEV = PROD; sao lưu _saoluu_PROD_truoc_rangbuoc_b2_11-12.sql)
   Gỡ: DROP TRIGGER trg_HR_NHANSU_MACU_RangBuoc, trg_CC_MAY_MA_HieuLuc, trg_CC_MAY_MA_HIEULUC_KhongChong; DROP INDEX UX_THONGTINNHANSU_MaNhanSu
       ON THONGTINNHANSU; DROP INDEX UX_TAIKHOAN_MaNV ON TAIKHOAN; chạy lại bản cũ sp_CC_May_GhiLuot (_saoluu_*) — giữ bảng (lịch sử).
*/

/* ======================= 1. Bảng ======================= */
IF OBJECT_ID('dbo.HR_NHANSU_DINHDANH', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HR_NHANSU_DINHDANH (
        NhanSuId    UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_NHANSU_DINHDANH PRIMARY KEY,
        Nhom        VARCHAR(4) NOT NULL CONSTRAINT CK_HR_NHANSU_DINHDANH_Nhom CHECK (Nhom IN ('NS01', 'NS02', 'NS04')),
        Duoi        VARCHAR(60) NOT NULL,
        NgayNhom    DATETIME NOT NULL CONSTRAINT DF_HR_NHANSU_DINHDANH_NgayNhom DEFAULT (GETDATE()),
        GiuChucVuId UNIQUEIDENTIFIER NULL,     -- «giữ mã» sau khi hoàn tác: job không tự đổi khi chức vụ / loại vẫn như lúc hoàn tác
        GiuLoai     INT NULL,
        GiuLuc      DATETIME NULL,
        Nguoi       NVARCHAR(100) NULL,
        NgayTao     DATETIME NOT NULL CONSTRAINT DF_HR_NHANSU_DINHDANH_NgayTao DEFAULT (GETDATE())
    );
    CREATE UNIQUE INDEX UX_HR_NHANSU_DINHDANH_Duoi ON dbo.HR_NHANSU_DINHDANH (Duoi);
END
GO
IF OBJECT_ID('dbo.HR_NHANSU_DINHDANH_LS', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HR_NHANSU_DINHDANH_LS (
        Id           BIGINT IDENTITY(1, 1) NOT NULL CONSTRAINT PK_HR_NHANSU_DINHDANH_LS PRIMARY KEY,
        NhanSuId     UNIQUEIDENTIFIER NOT NULL,
        Truong       VARCHAR(10) NOT NULL,     -- Nhom / Duoi / KhoiTao
        GiaTriCu     NVARCHAR(60) NULL,
        GiaTriMoi    NVARCHAR(60) NULL,
        LyDo         NVARCHAR(500) NOT NULL,
        LanId        UNIQUEIDENTIFIER NULL,    -- lần đổi mã đi kèm (HR_NHANSU_MACU.LanId) — phục hồi lần đó thì trả lại
        Nguoi        NVARCHAR(100) NOT NULL,
        Ngay         DATETIME NOT NULL CONSTRAINT DF_HR_NHANSU_DINHDANH_LS_Ngay DEFAULT (GETDATE()),
        PhucHoiLuc   DATETIME NULL,
        PhucHoiNguoi NVARCHAR(100) NULL
    );
    CREATE INDEX IX_HR_NHANSU_DINHDANH_LS_NS ON dbo.HR_NHANSU_DINHDANH_LS (NhanSuId, Ngay);
END
GO
IF OBJECT_ID('dbo.HR_NHANSU_MA_SOHUU', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HR_NHANSU_MA_SOHUU (
        Ma       NVARCHAR(100) NOT NULL CONSTRAINT PK_HR_NHANSU_MA_SOHUU PRIMARY KEY,   -- một mã chỉ thuộc một người, mãi mãi
        NhanSuId UNIQUEIDENTIFIER NOT NULL,
        Nguon    NVARCHAR(30) NULL,
        Ngay     DATETIME NOT NULL CONSTRAINT DF_HR_NHANSU_MA_SOHUU_Ngay DEFAULT (GETDATE())
    );
    CREATE INDEX IX_HR_NHANSU_MA_SOHUU_NS ON dbo.HR_NHANSU_MA_SOHUU (NhanSuId);
END
GO
IF OBJECT_ID('dbo.HR_NHANSU_MA_HIEULUC', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HR_NHANSU_MA_HIEULUC (
        Id       BIGINT IDENTITY(1, 1) NOT NULL CONSTRAINT PK_HR_NHANSU_MA_HIEULUC PRIMARY KEY,
        NhanSuId UNIQUEIDENTIFIER NOT NULL,
        Ma       NVARCHAR(100) NOT NULL,
        TuNgay   DATE NOT NULL,
        DenNgay  DATE NULL,
        LanId    UNIQUEIDENTIFIER NULL,
        Nguon    NVARCHAR(200) NULL,
        NgayTao  DATETIME NOT NULL CONSTRAINT DF_HR_NHANSU_MA_HIEULUC_NgayTao DEFAULT (GETDATE()),
        HuyLuc   DATETIME NULL,
        CONSTRAINT CK_HR_NHANSU_MA_HIEULUC_Ngay CHECK (DenNgay IS NULL OR DenNgay >= TuNgay)
    );
    CREATE INDEX IX_HR_NHANSU_MA_HIEULUC_NS ON dbo.HR_NHANSU_MA_HIEULUC (NhanSuId, TuNgay);
    CREATE INDEX IX_HR_NHANSU_MA_HIEULUC_Ma ON dbo.HR_NHANSU_MA_HIEULUC (Ma);
    CREATE UNIQUE INDEX UX_HR_NHANSU_MA_HIEULUC_Mo ON dbo.HR_NHANSU_MA_HIEULUC (NhanSuId) WHERE DenNgay IS NULL AND HuyLuc IS NULL;
END
GO
IF OBJECT_ID('dbo.CC_MAY_MA_HIEULUC', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.CC_MAY_MA_HIEULUC (
        Id         BIGINT IDENTITY(1, 1) NOT NULL CONSTRAINT PK_CC_MAY_MA_HIEULUC PRIMARY KEY,
        MaMay      NVARCHAR(100) NOT NULL,
        TaiKhoanId UNIQUEIDENTIFIER NOT NULL,
        TuLuc      DATETIME NOT NULL,
        DenLuc     DATETIME NULL,              -- không tính DenLuc (nửa mở)
        Nguon      NVARCHAR(200) NULL,
        LyDo       NVARCHAR(500) NULL,
        NgayTao    DATETIME NOT NULL CONSTRAINT DF_CC_MAY_MA_HIEULUC_NgayTao DEFAULT (GETDATE()),
        HuyLuc     DATETIME NULL,
        HuyNguoi   NVARCHAR(100) NULL,
        CONSTRAINT CK_CC_MAY_MA_HIEULUC_Luc CHECK (DenLuc IS NULL OR DenLuc > TuLuc)
    );
    CREATE INDEX IX_CC_MAY_MA_HIEULUC_Ma ON dbo.CC_MAY_MA_HIEULUC (MaMay, TuLuc) INCLUDE (DenLuc, TaiKhoanId, HuyLuc);
    CREATE INDEX IX_CC_MAY_MA_HIEULUC_Tk ON dbo.CC_MAY_MA_HIEULUC (TaiKhoanId);
    CREATE UNIQUE INDEX UX_CC_MAY_MA_HIEULUC_Mo ON dbo.CC_MAY_MA_HIEULUC (MaMay) WHERE DenLuc IS NULL AND HuyLuc IS NULL;
END
GO

/* ======================= 2. Hàm ======================= */
CREATE OR ALTER FUNCTION dbo.fn_HR_LaLanhDao (@ChucVuId UNIQUEIDENTIFIER)
RETURNS BIT
AS
BEGIN
    RETURN CASE WHEN EXISTS (SELECT 1 FROM dbo.DM_CHUCVU WHERE Id = @ChucVuId
               AND (TenChucVu COLLATE Vietnamese_CI_AI LIKE N'%trưởng phòng%' OR TenChucVu COLLATE Vietnamese_CI_AI LIKE N'%giám đốc%'))
           THEN 1 ELSE 0 END;
END
GO
-- nhóm của một mã theo tiền tố (NULL = sai quy cách)
CREATE OR ALTER FUNCTION dbo.fn_HR_NhomNS_TheoMa (@Ma NVARCHAR(100))
RETURNS VARCHAR(4)
AS
BEGIN
    RETURN CASE WHEN @Ma LIKE N'%[^A-Za-z0-9_]%' THEN NULL
                WHEN @Ma LIKE N'NS01[_]NS[_]_%' OR @Ma LIKE N'NS01[_]_%' THEN 'NS01'
                WHEN @Ma LIKE N'NS02[_]CTV[_]_%' THEN 'NS02'
                WHEN @Ma LIKE N'NS04[_]_%' THEN 'NS04' END;
END
GO
CREATE OR ALTER FUNCTION dbo.fn_HR_MaNhanSu_DuoiCuaMa (@Ma NVARCHAR(100))
RETURNS VARCHAR(60)
AS
BEGIN
    RETURN CAST(CASE WHEN @Ma LIKE N'NS01[_]NS[_]_%' THEN SUBSTRING(@Ma, 9, 100)
                     WHEN @Ma LIKE N'NS02[_]CTV[_]_%' THEN SUBSTRING(@Ma, 10, 100)
                     WHEN @Ma LIKE N'NS01[_]_%' OR @Ma LIKE N'NS04[_]_%' THEN SUBSTRING(@Ma, 6, 100) END AS VARCHAR(60));
END
GO
-- đuôi gốc = bỏ số ở cuối (sontc2 → sontc). Chủ dự án 11/12: «mã nhân sự của một người nếu trùng, thì cho phép sửa lại thêm số đằng sau
-- tên nhân sự viết tắt» → đổi phần SỐ cuối đuôi không cần quản trị (vẫn duy nhất, có lịch sử); đổi phần chữ chỉ quản trị.
CREATE OR ALTER FUNCTION dbo.fn_HR_MaNhanSu_DuoiGoc (@Duoi VARCHAR(60))
RETURNS VARCHAR(60)
AS
BEGIN
    IF @Duoi IS NULL OR @Duoi NOT LIKE '%[^0-9]%' RETURN @Duoi;
    RETURN LEFT(@Duoi, LEN(@Duoi) - PATINDEX('%[^0-9]%', REVERSE(@Duoi)) + 1);
END
GO
-- nhóm theo hồ sơ hiện tại (lãnh đạo → NS01; loại 1, 2 → NS01; 3, 4, 5, 6, 8 → NS02; 7, 9 → NS04; trống → NULL)
CREATE OR ALTER FUNCTION dbo.fn_HR_NhomNS_HoSo (@Loai INT, @ChucVuId UNIQUEIDENTIFIER)
RETURNS VARCHAR(4)
AS
BEGIN
    IF dbo.fn_HR_LaLanhDao(@ChucVuId) = 1 RETURN 'NS01';
    RETURN CASE WHEN @Loai IN (1, 2) THEN 'NS01' WHEN @Loai IN (3, 4, 5, 6, 8) THEN 'NS02' WHEN @Loai IN (7, 9) THEN 'NS04' END;
END
GO
-- tiền tố đúng khi nhóm cố định: chức danh chỉ quyết NS01_ / NS01_NS_ trong nhóm NS01
CREATE OR ALTER FUNCTION dbo.fn_HR_MaNhanSu_TienToNhom (@Nhom VARCHAR(4), @ChucVuId UNIQUEIDENTIFIER)
RETURNS VARCHAR(10)
AS
BEGIN
    RETURN CASE @Nhom WHEN 'NS01' THEN CASE WHEN dbo.fn_HR_LaLanhDao(@ChucVuId) = 1 THEN 'NS01_' ELSE 'NS01_NS_' END
                      WHEN 'NS02' THEN 'NS02_CTV_' WHEN 'NS04' THEN 'NS04_' END;
END
GO
-- mã NS của một người tại một ngày (dòng thời gian; trước dòng đầu tiên → mã dòng đầu)
CREATE OR ALTER FUNCTION dbo.fn_HR_NhanSu_MaTaiNgay (@NhanSuId UNIQUEIDENTIFIER, @Ngay DATE)
RETURNS NVARCHAR(100)
AS
BEGIN
    DECLARE @Ma NVARCHAR(100) = (SELECT TOP 1 Ma FROM dbo.HR_NHANSU_MA_HIEULUC WHERE NhanSuId = @NhanSuId AND HuyLuc IS NULL
                                 AND TuNgay <= @Ngay AND (DenNgay IS NULL OR DenNgay >= @Ngay) ORDER BY TuNgay DESC, Id DESC);
    IF @Ma IS NULL SET @Ma = (SELECT TOP 1 Ma FROM dbo.HR_NHANSU_MA_HIEULUC WHERE NhanSuId = @NhanSuId AND HuyLuc IS NULL ORDER BY TuNgay, Id);
    RETURN ISNULL(@Ma, (SELECT MaNhanSu FROM dbo.THONGTINNHANSU WHERE Id = @NhanSuId));
END
GO
-- tài khoản sở hữu mã máy tại thời điểm (NULL = không có khoảng hiệu lực nào)
CREATE OR ALTER FUNCTION dbo.fn_CC_May_NguoiTaiLuc (@MaMay NVARCHAR(100), @Luc DATETIME)
RETURNS UNIQUEIDENTIFIER
AS
BEGIN
    RETURN (SELECT TOP 1 TaiKhoanId FROM dbo.CC_MAY_MA_HIEULUC WHERE MaMay = @MaMay AND HuyLuc IS NULL
            AND TuLuc <= @Luc AND (DenLuc IS NULL OR @Luc < DenLuc) ORDER BY TuLuc DESC);
END
GO
-- sinh mã mới: thêm kiểm sổ sở hữu + đuôi cố định (giữ chữ ký cũ — dùng ở sp_HR_THOIVU_ChiTra, sp_CL_CHAMNHANH, sp_CL_DUAN_CuaToi…)
CREATE OR ALTER FUNCTION dbo.fn_HR_MaNhanSu_Moi (@HoTen NVARCHAR(500), @Loai INT, @ChucVuId UNIQUEIDENTIFIER)
RETURNS NVARCHAR(50)
AS
BEGIN
    DECLARE @g VARCHAR(60) = dbo.fn_HR_MaNhanSu_Duoi(@HoTen), @d VARCHAR(60), @k INT = 1;
    SET @d = @g;
    WHILE (EXISTS (SELECT 1 FROM (VALUES ('NS01_' + @d), ('NS01_NS_' + @d), ('NS02_CTV_' + @d), ('NS04_' + @d)) v(Ma)
                  WHERE EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n WHERE n.MaNhanSu = v.Ma)
                     OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.MaNV = v.Ma AND ISNULL(a.IsDeleted, 0) = 0)
                     OR EXISTS (SELECT 1 FROM dbo.CC_MAY_MA m WHERE m.MaMay = v.Ma)
                     OR EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_SOHUU s WHERE s.Ma = v.Ma))
           OR EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DINHDANH x WHERE x.Duoi = @d))
          AND @k < 500
    BEGIN
        SET @k += 1; SET @d = @g + CAST(@k AS VARCHAR(5));
    END
    RETURN dbo.fn_HR_MaNhanSu_TienTo(@Loai, @ChucVuId) + @d;
END
GO

/* ======================= 3. Trigger mã máy theo thời gian ======================= */
-- một mã máy tại một thời điểm chỉ thuộc một người
CREATE OR ALTER TRIGGER dbo.trg_CC_MAY_MA_HIEULUC_KhongChong ON dbo.CC_MAY_MA_HIEULUC AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @e NVARCHAR(400) = (SELECT TOP 1 N'Mã máy «' + i.MaMay + N'» đã thuộc tài khoản ' + ISNULL(t.UserName, N'khác') + N' trong khoảng '
            + CASE WHEN h.TuLuc < '1901-01-01' THEN N'từ đầu' ELSE CONVERT(VARCHAR(16), h.TuLuc, 120) END + N' – ' + ISNULL(CONVERT(VARCHAR(16), h.DenLuc, 120), N'nay') + N' (chồng khoảng hiệu lực).'
        FROM inserted i JOIN dbo.CC_MAY_MA_HIEULUC h ON h.MaMay = i.MaMay AND h.Id <> i.Id AND h.HuyLuc IS NULL
        LEFT JOIN dbo.TAIKHOAN t ON t.Id = h.TaiKhoanId
        WHERE i.HuyLuc IS NULL AND h.TuLuc < ISNULL(i.DenLuc, '9999-12-31') AND i.TuLuc < ISNULL(h.DenLuc, '9999-12-31'));
    IF @e IS NOT NULL THROW 51940, @e, 1;
END
GO
-- CC_MAY_MA = mã đang dùng; mọi đường cũ (gán mã máy, đổi mã NS giữ mã cũ, bỏ gán, phục hồi) tự ghi dòng thời gian ở đây
CREATE OR ALTER TRIGGER dbo.trg_CC_MAY_MA_HieuLuc ON dbo.CC_MAY_MA AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Bay DATETIME = GETDATE();
    -- bỏ / đổi người: đóng khoảng đang mở của người cũ
    UPDATE h SET DenLuc = CASE WHEN h.TuLuc < @Bay THEN @Bay ELSE DATEADD(SECOND, 1, h.TuLuc) END
    FROM dbo.CC_MAY_MA_HIEULUC h JOIN deleted d ON d.MaMay = h.MaMay AND d.TaiKhoanId = h.TaiKhoanId
    WHERE h.DenLuc IS NULL AND h.HuyLuc IS NULL
      AND NOT EXISTS (SELECT 1 FROM inserted i WHERE i.MaMay = d.MaMay AND i.TaiKhoanId = d.TaiKhoanId);
    -- gán mới: mở khoảng (mã chưa từng có khoảng nào → từ đầu, để lượt cũ của mã cũng về người này; đã có chủ trước → từ lúc gán)
    UPDATE h SET DenLuc = CASE WHEN h.TuLuc < i.NgayGan THEN i.NgayGan ELSE DATEADD(SECOND, 1, h.TuLuc) END
    FROM dbo.CC_MAY_MA_HIEULUC h JOIN inserted i ON i.MaMay = h.MaMay AND i.TaiKhoanId <> h.TaiKhoanId
    WHERE h.DenLuc IS NULL AND h.HuyLuc IS NULL;
    INSERT dbo.CC_MAY_MA_HIEULUC (MaMay, TaiKhoanId, TuLuc, DenLuc, Nguon, NgayTao)
    SELECT i.MaMay, i.TaiKhoanId,
           CASE WHEN EXISTS (SELECT 1 FROM dbo.CC_MAY_MA_HIEULUC h WHERE h.MaMay = i.MaMay AND h.HuyLuc IS NULL) THEN i.NgayGan ELSE '1900-01-01' END,
           NULL, ISNULL(i.NguoiGan, N'') + N' (gán mã máy)', i.NgayGan
    FROM inserted i
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CC_MAY_MA_HIEULUC h WHERE h.MaMay = i.MaMay AND h.TaiKhoanId = i.TaiKhoanId AND h.DenLuc IS NULL AND h.HuyLuc IS NULL)
      AND NOT EXISTS (SELECT 1 FROM deleted d WHERE d.MaMay = i.MaMay AND d.TaiKhoanId = i.TaiKhoanId);
END
GO

/* ======================= 4. Trigger đổi mã NS (HR_NHANSU_MACU) ======================= */
CREATE OR ALTER TRIGGER dbo.trg_HR_NHANSU_MACU_RangBuoc ON dbo.HR_NHANSU_MACU AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) RETURN;
    DECLARE @e NVARCHAR(500), @Bay DATETIME = GETDATE(), @Nay DATE = CAST(GETDATE() AS DATE);

    IF NOT EXISTS (SELECT 1 FROM deleted)
    BEGIN
        /* ---- INSERT = một lần đổi mã: kiểm rồi ghi ---- */
        SET @e = (SELECT TOP 1 N'Mã «' + i.MaMoi + N'» đã thuộc hồ sơ ' + ISNULL(n.HoTen, N'khác') + ISNULL(N' (' + n.MaNhanSu + N')', N'')
                  + N' — mỗi mã nhân sự (kể cả mã cũ, hồ sơ đã xoá) chỉ của một người.'
                  FROM inserted i JOIN dbo.HR_NHANSU_MA_SOHUU s ON s.Ma = i.MaMoi AND s.NhanSuId <> i.NhanSuId
                  LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = s.NhanSuId WHERE ISNULL(i.MaMoi, N'') <> N'');
        IF @e IS NOT NULL THROW 51930, @e, 1;
        SET @e = (SELECT TOP 1 N'«' + n.HoTen + N'» thuộc nhóm ' + d.Nhom + N' cố định, mã «' + i.MaMoi + N'» là nhóm '
                  + ISNULL(dbo.fn_HR_NhomNS_TheoMa(i.MaMoi), N'sai quy cách') + N'. Đổi nhóm do quản trị làm (Đổi nhóm NS, có lý do) hoặc qua «Chuyển nhóm».'
                  FROM inserted i JOIN dbo.HR_NHANSU_DINHDANH d ON d.NhanSuId = i.NhanSuId JOIN dbo.THONGTINNHANSU n ON n.Id = i.NhanSuId
                  WHERE ISNULL(dbo.fn_HR_NhomNS_TheoMa(i.MaMoi), '') <> d.Nhom);
        IF @e IS NOT NULL THROW 51931, @e, 1;
        -- chỉ thêm / đổi SỐ sau đuôi (đuôi gốc giữ nguyên, chưa ai giữ) → cho phép, ghi lịch sử định danh theo lần (phục hồi lần đó thì trả)
        SET @e = (SELECT TOP 1 N'Đuôi mã «' + dbo.fn_HR_MaNhanSu_DuoiCuaMa(i.MaMoi) + N'» đã là đuôi cố định của người khác — chọn số khác.'
                  FROM inserted i JOIN dbo.HR_NHANSU_DINHDANH d ON d.NhanSuId = i.NhanSuId
                  JOIN dbo.HR_NHANSU_DINHDANH x ON x.Duoi = dbo.fn_HR_MaNhanSu_DuoiCuaMa(i.MaMoi) AND x.NhanSuId <> i.NhanSuId
                  WHERE dbo.fn_HR_MaNhanSu_DuoiCuaMa(i.MaMoi) <> d.Duoi AND dbo.fn_HR_MaNhanSu_DuoiGoc(dbo.fn_HR_MaNhanSu_DuoiCuaMa(i.MaMoi)) = dbo.fn_HR_MaNhanSu_DuoiGoc(d.Duoi));
        IF @e IS NOT NULL THROW 51933, @e, 1;
        INSERT dbo.HR_NHANSU_DINHDANH_LS (NhanSuId, Truong, GiaTriCu, GiaTriMoi, LyDo, LanId, Nguoi)
        SELECT i.NhanSuId, 'Duoi', d.Duoi, dbo.fn_HR_MaNhanSu_DuoiCuaMa(i.MaMoi), ISNULL(i.LyDo, N'Thêm / đổi số sau đuôi mã (trùng mã)'), i.LanId, i.Nguoi
        FROM inserted i JOIN dbo.HR_NHANSU_DINHDANH d ON d.NhanSuId = i.NhanSuId
        WHERE dbo.fn_HR_MaNhanSu_DuoiCuaMa(i.MaMoi) <> d.Duoi AND dbo.fn_HR_MaNhanSu_DuoiGoc(dbo.fn_HR_MaNhanSu_DuoiCuaMa(i.MaMoi)) = dbo.fn_HR_MaNhanSu_DuoiGoc(d.Duoi);
        UPDATE d SET Duoi = dbo.fn_HR_MaNhanSu_DuoiCuaMa(i.MaMoi)
        FROM dbo.HR_NHANSU_DINHDANH d JOIN inserted i ON i.NhanSuId = d.NhanSuId
        WHERE dbo.fn_HR_MaNhanSu_DuoiCuaMa(i.MaMoi) <> d.Duoi AND dbo.fn_HR_MaNhanSu_DuoiGoc(dbo.fn_HR_MaNhanSu_DuoiCuaMa(i.MaMoi)) = dbo.fn_HR_MaNhanSu_DuoiGoc(d.Duoi);
        SET @e = (SELECT TOP 1 N'«' + n.HoTen + N'» có đuôi mã cố định «' + d.Duoi + N'», mã «' + i.MaMoi + N'» khác đuôi. Chỉ được thêm / đổi số sau đuôi (vd «' + dbo.fn_HR_MaNhanSu_DuoiGoc(d.Duoi) + N'2»); đổi phần chữ do quản trị làm (có lý do).'
                  FROM inserted i JOIN dbo.HR_NHANSU_DINHDANH d ON d.NhanSuId = i.NhanSuId JOIN dbo.THONGTINNHANSU n ON n.Id = i.NhanSuId
                  WHERE ISNULL(dbo.fn_HR_MaNhanSu_DuoiCuaMa(i.MaMoi), '') <> d.Duoi);
        IF @e IS NOT NULL THROW 51932, @e, 1;
        SET @e = (SELECT TOP 1 N'Mã «' + i.MaMoi + N'» sai tiền tố theo chức danh: «' + n.HoTen + N'» ' + ISNULL(N'(' + cv.TenChucVu + N') ', N'')
                  + N'phải là ' + dbo.fn_HR_MaNhanSu_TienToNhom(d.Nhom, n.ChucVuId) + d.Duoi + N'.'
                  FROM inserted i JOIN dbo.HR_NHANSU_DINHDANH d ON d.NhanSuId = i.NhanSuId JOIN dbo.THONGTINNHANSU n ON n.Id = i.NhanSuId
                  LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = n.ChucVuId
                  WHERE i.MaMoi <> dbo.fn_HR_MaNhanSu_TienToNhom(d.Nhom, n.ChucVuId) + d.Duoi);
        IF @e IS NOT NULL THROW 51934, @e, 1;
        -- người chưa có định danh (hồ sơ mới): lấy nhóm + đuôi từ mã mới
        SET @e = (SELECT TOP 1 N'Đuôi mã «' + dbo.fn_HR_MaNhanSu_DuoiCuaMa(i.MaMoi) + N'» đã là đuôi cố định của người khác.'
                  FROM inserted i JOIN dbo.HR_NHANSU_DINHDANH x ON x.Duoi = dbo.fn_HR_MaNhanSu_DuoiCuaMa(i.MaMoi) AND x.NhanSuId <> i.NhanSuId
                  WHERE NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DINHDANH d WHERE d.NhanSuId = i.NhanSuId));
        IF @e IS NOT NULL THROW 51933, @e, 1;
        INSERT dbo.HR_NHANSU_DINHDANH (NhanSuId, Nhom, Duoi, Nguoi)
        SELECT i.NhanSuId, dbo.fn_HR_NhomNS_TheoMa(i.MaMoi), dbo.fn_HR_MaNhanSu_DuoiCuaMa(i.MaMoi), MIN(i.Nguoi)
        FROM inserted i
        WHERE dbo.fn_HR_NhomNS_TheoMa(i.MaMoi) IS NOT NULL
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DINHDANH d WHERE d.NhanSuId = i.NhanSuId)
        GROUP BY i.NhanSuId, dbo.fn_HR_NhomNS_TheoMa(i.MaMoi), dbo.fn_HR_MaNhanSu_DuoiCuaMa(i.MaMoi);
        -- sổ sở hữu (mã mới + mã cũ của chính người đó)
        INSERT dbo.HR_NHANSU_MA_SOHUU (Ma, NhanSuId, Nguon)
        SELECT x.Ma, MIN(CAST(x.NhanSuId AS VARCHAR(36))), 'doima'
        FROM (SELECT Ma = i.MaMoi, i.NhanSuId FROM inserted i UNION SELECT i.MaCu, i.NhanSuId FROM inserted i) x
        WHERE ISNULL(x.Ma, N'') <> N'' AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_SOHUU s WHERE s.Ma = x.Ma)
        GROUP BY x.Ma;
        -- lần đổi mới có chủ ý → bỏ «giữ mã»
        UPDATE d SET GiuChucVuId = NULL, GiuLoai = NULL, GiuLuc = NULL FROM dbo.HR_NHANSU_DINHDANH d JOIN inserted i ON i.NhanSuId = d.NhanSuId;
        -- dòng thời gian: ngày hiệu lực = SESSION_CONTEXT mans_tungay (job / quản trị) hoặc ngày đổi; không lùi trước dòng đang mở
        DECLARE @tu DATE = TRY_CONVERT(DATE, CAST(SESSION_CONTEXT(N'mans_tungay') AS NVARCHAR(20)));
        CREATE TABLE #tl (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, Ma NVARCHAR(100), MaCu NVARCHAR(100), LanId UNIQUEIDENTIFIER, Nguoi NVARCHAR(200), Tu DATE, MoId BIGINT, MoTu DATE);
        INSERT #tl (NhanSuId, Ma, MaCu, LanId, Nguoi, Tu)
        SELECT i.NhanSuId, i.MaMoi, i.MaCu, i.LanId, i.Nguoi + ISNULL(N' — ' + i.LyDo, N''), ISNULL(@tu, CAST(i.Ngay AS DATE))
        FROM inserted i WHERE ISNULL(i.MaMoi, N'') <> N'';
        UPDATE t SET MoId = h.Id, MoTu = h.TuNgay FROM #tl t
        JOIN dbo.HR_NHANSU_MA_HIEULUC h ON h.NhanSuId = t.NhanSuId AND h.DenNgay IS NULL AND h.HuyLuc IS NULL;
        -- chưa có dòng nào: dựng dòng mã cũ từ ngày vào công ty
        INSERT dbo.HR_NHANSU_MA_HIEULUC (NhanSuId, Ma, TuNgay, DenNgay, Nguon)
        SELECT t.NhanSuId, t.MaCu, x.Tu0, DATEADD(DAY, -1, t.Tu), N'khởi tạo (mã trước lần đổi)'
        FROM #tl t JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
        CROSS APPLY (SELECT Tu0 = CAST(ISNULL(n.NgayVaoCty, n.NgayTao) AS DATE)) x
        WHERE t.MoId IS NULL AND ISNULL(t.MaCu, N'') <> N'' AND x.Tu0 < t.Tu
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_HIEULUC h WHERE h.NhanSuId = t.NhanSuId AND h.HuyLuc IS NULL);
        UPDATE #tl SET Tu = CASE WHEN MoTu >= @Nay THEN MoTu ELSE @Nay END WHERE MoId IS NOT NULL AND Tu <= MoTu;
        UPDATE h SET HuyLuc = @Bay FROM dbo.HR_NHANSU_MA_HIEULUC h JOIN #tl t ON t.MoId = h.Id WHERE t.Tu <= h.TuNgay;
        UPDATE h SET DenNgay = DATEADD(DAY, -1, t.Tu) FROM dbo.HR_NHANSU_MA_HIEULUC h JOIN #tl t ON t.MoId = h.Id WHERE t.Tu > h.TuNgay;
        INSERT dbo.HR_NHANSU_MA_HIEULUC (NhanSuId, Ma, TuNgay, LanId, Nguon)
        SELECT t.NhanSuId, t.Ma, t.Tu, t.LanId, LEFT(t.Nguoi, 200) FROM #tl t;
        RETURN;
    END

    /* ---- UPDATE: phục hồi một lần (PhucHoiLuc NULL → có) ---- */
    CREATE TABLE #ph (Id BIGINT PRIMARY KEY, NhanSuId UNIQUEIDENTIFIER, LanId UNIQUEIDENTIFIER, MaCu NVARCHAR(100), MaMoi NVARCHAR(100), TkId UNIQUEIDENTIFIER,
                      MaMayThem NVARCHAR(MAX), Ngay DATETIME, Nguoi NVARCHAR(100));
    INSERT #ph SELECT i.Id, i.NhanSuId, i.LanId, i.MaCu, i.MaMoi, i.TaiKhoanId, i.MaMayThem, i.Ngay, i.PhucHoiNguoi
    FROM inserted i JOIN deleted d ON d.Id = i.Id WHERE i.PhucHoiLuc IS NOT NULL AND d.PhucHoiLuc IS NULL;
    IF NOT EXISTS (SELECT 1 FROM #ph) RETURN;
    -- huỷ dòng thời gian của lần này, mở lại dòng trước
    UPDATE h SET HuyLuc = @Bay FROM dbo.HR_NHANSU_MA_HIEULUC h JOIN #ph p ON p.NhanSuId = h.NhanSuId AND p.LanId = h.LanId WHERE h.HuyLuc IS NULL;
    -- dòng đang mở mang mã bị trả (kể cả dòng do lần phục hồi khác mở lại) cũng huỷ
    UPDATE h SET HuyLuc = @Bay FROM dbo.HR_NHANSU_MA_HIEULUC h JOIN #ph p ON p.NhanSuId = h.NhanSuId AND h.Ma = p.MaMoi
    WHERE h.HuyLuc IS NULL AND h.DenNgay IS NULL;
    UPDATE h SET DenNgay = NULL
    FROM dbo.HR_NHANSU_MA_HIEULUC h JOIN #ph p ON p.NhanSuId = h.NhanSuId
    WHERE h.Id = (SELECT TOP 1 h2.Id FROM dbo.HR_NHANSU_MA_HIEULUC h2 WHERE h2.NhanSuId = p.NhanSuId AND h2.HuyLuc IS NULL ORDER BY h2.TuNgay DESC, h2.Id DESC)
      AND h.Ma = p.MaCu
      AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_HIEULUC h3 WHERE h3.NhanSuId = p.NhanSuId AND h3.HuyLuc IS NULL AND h3.DenNgay IS NULL);
    INSERT dbo.HR_NHANSU_MA_HIEULUC (NhanSuId, Ma, TuNgay, Nguon)
    SELECT p.NhanSuId, p.MaCu, @Nay, ISNULL(p.Nguoi, N'') + N' (phục hồi)' FROM #ph p
    WHERE ISNULL(p.MaCu, N'') <> N''
      AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_HIEULUC h WHERE h.NhanSuId = p.NhanSuId AND h.HuyLuc IS NULL AND h.DenNgay IS NULL);
    -- huỷ khoảng mã máy đã giữ ở lần này
    UPDATE h SET HuyLuc = @Bay, HuyNguoi = p.Nguoi
    FROM dbo.CC_MAY_MA_HIEULUC h JOIN #ph p ON p.TkId = h.TaiKhoanId AND h.NgayTao = p.Ngay
    CROSS APPLY OPENJSON(ISNULL(p.MaMayThem, N'[]')) x
    WHERE h.MaMay = x.[value] AND h.HuyLuc IS NULL;
    -- trả nhóm / đuôi nếu lần này đổi
    UPDATE d SET Nhom = CASE WHEN l.Truong = 'Nhom' THEN CAST(l.GiaTriCu AS VARCHAR(4)) ELSE d.Nhom END,
                 Duoi = CASE WHEN l.Truong = 'Duoi' THEN CAST(l.GiaTriCu AS VARCHAR(60)) ELSE d.Duoi END
    FROM dbo.HR_NHANSU_DINHDANH d JOIN dbo.HR_NHANSU_DINHDANH_LS l ON l.NhanSuId = d.NhanSuId
    JOIN #ph p ON p.LanId = l.LanId AND p.NhanSuId = l.NhanSuId
    WHERE l.PhucHoiLuc IS NULL AND l.Truong IN ('Nhom', 'Duoi');
    UPDATE l SET PhucHoiLuc = @Bay, PhucHoiNguoi = p.Nguoi
    FROM dbo.HR_NHANSU_DINHDANH_LS l JOIN #ph p ON p.LanId = l.LanId AND p.NhanSuId = l.NhanSuId WHERE l.PhucHoiLuc IS NULL;
    -- giữ mã đã phục hồi tới khi chức vụ / loại thay đổi
    UPDATE d SET GiuChucVuId = n.ChucVuId, GiuLoai = n.LoaiNhanVienId, GiuLuc = @Bay
    FROM dbo.HR_NHANSU_DINHDANH d JOIN #ph p ON p.NhanSuId = d.NhanSuId JOIN dbo.THONGTINNHANSU n ON n.Id = d.NhanSuId;
END
GO

/* ======================= 5. SP ràng buộc ======================= */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NhanSu_MaRangBuoc
    @Lenh     VARCHAR(20),
    @Json     NVARCHAR(MAX) = NULL,
    @Nguoi    NVARCHAR(100) = NULL,
    @ThuKhong BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@Json, N''), N'{}'), @u NVARCHAR(100) = NULLIF(LTRIM(RTRIM(@Nguoi)), N'');
    IF @u IS NULL OR @u LIKE N'ns:%' THROW 51920, N'Cần đăng nhập tài khoản.', 1;
    DECLARE @HeThong BIT = CASE WHEN @u LIKE N'he-thong:%' THEN 1 ELSE 0 END;
    DECLARE @LaQT BIT = CASE WHEN @HeThong = 1 OR LOWER(@u) = N'admin' OR ISNULL(dbo.fn_HT_LaCeo(@u), 0) = 1 THEN 1 ELSE 0 END;
    DECLARE @Q INT = CASE WHEN @LaQT = 1 THEN 63 ELSE ISNULL(dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'thongtinnhansucontroller'), 0) END;
    DECLARE @QuyenMay BIT = CASE WHEN @LaQT = 1 OR ISNULL(dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller'), 0) & 20 <> 0 THEN 1 ELSE 0 END;
    DECLARE @Nay DATE = CAST(GETDATE() AS DATE), @Bay DATETIME = GETDATE(), @e NVARCHAR(500);
    DECLARE @Id UNIQUEIDENTIFIER, @LyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N'');

    /* ---------- khoitao: dựng sổ từ dữ liệu hiện có (chỉ thêm dòng còn thiếu; chạy lại không trùng) ---------- */
    IF @Lenh = 'khoitao'
    BEGIN
        IF @LaQT = 0 THROW 51921, N'Chỉ quản trị.', 1;
        -- 1. sổ sở hữu: hồ sơ chưa xoá > lịch sử đổi mã > hồ sơ đã xoá (mới nhất)
        ;WITH x AS (
            SELECT Ma = n.MaNhanSu, NhanSuId = n.Id, Uu = 1, Ngay = n.NgaySua FROM dbo.THONGTINNHANSU n WHERE n.IsDeleted = 0 AND ISNULL(n.MaNhanSu, N'') <> N''
            UNION ALL SELECT h.MaMoi, h.NhanSuId, 2, h.Ngay FROM dbo.HR_NHANSU_MACU h WHERE ISNULL(h.MaMoi, N'') <> N''
            UNION ALL SELECT h.MaCu, h.NhanSuId, 2, h.Ngay FROM dbo.HR_NHANSU_MACU h WHERE ISNULL(h.MaCu, N'') <> N''
            UNION ALL SELECT n.MaNhanSu, n.Id, 3, n.NgaySua FROM dbo.THONGTINNHANSU n WHERE n.IsDeleted = 1 AND ISNULL(n.MaNhanSu, N'') <> N''),
        y AS (SELECT *, r = ROW_NUMBER() OVER (PARTITION BY Ma ORDER BY Uu, Ngay DESC) FROM x)
        INSERT dbo.HR_NHANSU_MA_SOHUU (Ma, NhanSuId, Nguon)
        SELECT y.Ma, y.NhanSuId, 'khoitao' FROM y WHERE y.r = 1 AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_SOHUU s WHERE s.Ma = y.Ma);
        -- 2. định danh: hồ sơ chưa xoá có mã đúng quy cách (đuôi chưa ai giữ)
        ;WITH c AS (SELECT n.Id, Nhom = dbo.fn_HR_NhomNS_TheoMa(n.MaNhanSu), Duoi = dbo.fn_HR_MaNhanSu_DuoiCuaMa(n.MaNhanSu),
                           r = ROW_NUMBER() OVER (PARTITION BY dbo.fn_HR_MaNhanSu_DuoiCuaMa(n.MaNhanSu) ORDER BY n.NgayTao)
                    FROM dbo.THONGTINNHANSU n WHERE n.IsDeleted = 0 AND dbo.fn_HR_NhomNS_TheoMa(n.MaNhanSu) IS NOT NULL)
        INSERT dbo.HR_NHANSU_DINHDANH (NhanSuId, Nhom, Duoi, Nguoi)
        SELECT c.Id, c.Nhom, c.Duoi, @u FROM c
        WHERE c.r = 1 AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DINHDANH d WHERE d.NhanSuId = c.Id OR d.Duoi = c.Duoi);
        -- 3. dòng thời gian mã NS: theo lịch sử đổi mã (chưa phục hồi), mã đầu từ ngày vào công ty
        ;WITH ev AS (SELECT h.NhanSuId, h.MaCu, h.MaMoi, h.LanId, Ngay = CAST(h.Ngay AS DATE),
                            r = ROW_NUMBER() OVER (PARTITION BY h.NhanSuId ORDER BY h.Ngay, h.Id),
                            k = COUNT(*) OVER (PARTITION BY h.NhanSuId)
                     FROM dbo.HR_NHANSU_MACU h WHERE h.PhucHoiLuc IS NULL),
        seg AS (
            SELECT e.NhanSuId, Ma = e.MaCu, Tu = CAST(ISNULL(n.NgayVaoCty, n.NgayTao) AS DATE), Den = DATEADD(DAY, -1, e.Ngay), LanId = CAST(NULL AS UNIQUEIDENTIFIER)
            FROM ev e JOIN dbo.THONGTINNHANSU n ON n.Id = e.NhanSuId WHERE e.r = 1 AND ISNULL(e.MaCu, N'') <> N''
            UNION ALL
            SELECT e.NhanSuId, e.MaMoi, e.Ngay, (SELECT DATEADD(DAY, -1, e2.Ngay) FROM ev e2 WHERE e2.NhanSuId = e.NhanSuId AND e2.r = e.r + 1), e.LanId
            FROM ev e)
        INSERT dbo.HR_NHANSU_MA_HIEULUC (NhanSuId, Ma, TuNgay, DenNgay, LanId, Nguon)
        SELECT s.NhanSuId, s.Ma, s.Tu, s.Den, s.LanId, N'khởi tạo theo lịch sử đổi mã'
        FROM seg s
        WHERE (s.Den IS NULL OR s.Den >= s.Tu)
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_HIEULUC h WHERE h.NhanSuId = s.NhanSuId);
        -- hồ sơ chưa có dòng nào: mã hiện tại từ ngày vào công ty
        INSERT dbo.HR_NHANSU_MA_HIEULUC (NhanSuId, Ma, TuNgay, Nguon)
        SELECT n.Id, n.MaNhanSu, CAST(ISNULL(n.NgayVaoCty, n.NgayTao) AS DATE), N'khởi tạo (mã hiện tại)'
        FROM dbo.THONGTINNHANSU n
        WHERE n.IsDeleted = 0 AND ISNULL(n.MaNhanSu, N'') <> N''
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_HIEULUC h WHERE h.NhanSuId = n.Id AND h.HuyLuc IS NULL);
        -- 4. mã máy đang gán → khoảng từ đầu (chưa ai khác từng giữ mã đó)
        INSERT dbo.CC_MAY_MA_HIEULUC (MaMay, TaiKhoanId, TuLuc, Nguon, NgayTao)
        SELECT m.MaMay, m.TaiKhoanId, '1900-01-01', ISNULL(m.NguoiGan, N'') + N' (khởi tạo)', m.NgayGan
        FROM dbo.CC_MAY_MA m
        WHERE NOT EXISTS (SELECT 1 FROM dbo.CC_MAY_MA_HIEULUC h WHERE h.MaMay = m.MaMay AND h.HuyLuc IS NULL);
        SELECT (SELECT SoHuu = (SELECT COUNT(*) FROM dbo.HR_NHANSU_MA_SOHUU), DinhDanh = (SELECT COUNT(*) FROM dbo.HR_NHANSU_DINHDANH),
                       HieuLuc = (SELECT COUNT(*) FROM dbo.HR_NHANSU_MA_HIEULUC WHERE HuyLuc IS NULL),
                       MayHieuLuc = (SELECT COUNT(*) FROM dbo.CC_MAY_MA_HIEULUC WHERE HuyLuc IS NULL)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @Q & 1 = 0 AND @QuyenMay = 0 THROW 51922, N'Cần quyền Xem «Thông tin nhân sự».', 1;

    /* ---------- kiem: ràng buộc vi phạm (chỉ đọc) ---------- */
    IF @Lenh = 'kiem'
    BEGIN
        CREATE TABLE #k (Loai VARCHAR(30), NhanSuId UNIQUEIDENTIFIER NULL, HoTen NVARCHAR(300) NULL, Ma NVARCHAR(100) NULL, ChiTiet NVARCHAR(600) NULL);
        INSERT #k SELECT 'TRUNG_MA', n.Id, n.HoTen, n.MaNhanSu, N'Mã trùng hồ sơ khác' FROM dbo.THONGTINNHANSU n
            WHERE n.IsDeleted = 0 AND EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n2 WHERE n2.MaNhanSu = n.MaNhanSu AND n2.Id <> n.Id AND n2.IsDeleted = 0);
        INSERT #k SELECT 'MANV_LECH', n.Id, n.HoTen, n.MaNhanSu, N'Tài khoản ' + a.UserName + N' có MaNV «' + ISNULL(a.MaNV, N'') + N'»'
            FROM dbo.TAIKHOAN a JOIN dbo.THONGTINNHANSU n ON n.Id = a.NhanSuId
            WHERE ISNULL(a.IsDeleted, 0) = 0 AND n.IsDeleted = 0 AND ISNULL(a.MaNV, N'') <> ISNULL(n.MaNhanSu, N'');
        INSERT #k SELECT 'SAI_QUYCACH', n.Id, n.HoTen, n.MaNhanSu, N'Mã không theo quy cách NS01_ / NS01_NS_ / NS02_CTV_ / NS04_'
            FROM dbo.THONGTINNHANSU n WHERE n.IsDeleted = 0 AND dbo.fn_HR_NhomNS_TheoMa(n.MaNhanSu) IS NULL;
        INSERT #k SELECT 'CHUA_DINHDANH', n.Id, n.HoTen, n.MaNhanSu, N'Chưa ghi nhóm / đuôi cố định (job sẽ ghi nếu mã đúng quy cách và đuôi chưa ai giữ)'
            FROM dbo.THONGTINNHANSU n WHERE n.IsDeleted = 0 AND dbo.fn_HR_NhomNS_TheoMa(n.MaNhanSu) IS NOT NULL
              AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DINHDANH d WHERE d.NhanSuId = n.Id);
        INSERT #k SELECT 'LECH_NHOM', n.Id, n.HoTen, n.MaNhanSu,
                N'Nhóm cố định ' + d.Nhom + N' nhưng loại nhân viên / chức vụ hiện tại là nhóm ' + dbo.fn_HR_NhomNS_HoSo(n.LoaiNhanVienId, n.ChucVuId)
                + N' — quản trị xác nhận «Đổi nhóm» (có lý do) hoặc sửa lại hồ sơ'
            FROM dbo.THONGTINNHANSU n JOIN dbo.HR_NHANSU_DINHDANH d ON d.NhanSuId = n.Id
            WHERE n.IsDeleted = 0 AND dbo.fn_HR_NhomNS_HoSo(n.LoaiNhanVienId, n.ChucVuId) <> d.Nhom;
        INSERT #k SELECT CASE WHEN d.GiuLuc IS NOT NULL AND ISNULL(CAST(d.GiuChucVuId AS VARCHAR(36)), '') = ISNULL(CAST(n.ChucVuId AS VARCHAR(36)), '')
                               AND ISNULL(d.GiuLoai, -1) = ISNULL(n.LoaiNhanVienId, -1) THEN 'GIU_MA' ELSE 'CHO_DOI_MA' END,
                n.Id, n.HoTen, n.MaNhanSu, N'Theo chức danh / nhóm phải là ' + m.MaDung
            FROM dbo.THONGTINNHANSU n JOIN dbo.HR_NHANSU_DINHDANH d ON d.NhanSuId = n.Id
            CROSS APPLY (SELECT MaDung = dbo.fn_HR_MaNhanSu_TienToNhom(d.Nhom, n.ChucVuId) + d.Duoi) m
            WHERE n.IsDeleted = 0 AND n.MaNhanSu <> m.MaDung AND ISNULL(dbo.fn_HR_NhomNS_HoSo(n.LoaiNhanVienId, n.ChucVuId), d.Nhom) = d.Nhom;
        INSERT #k SELECT 'DOI_NGOAI_LUONG', n.Id, n.HoTen, n.MaNhanSu, N'Mã hồ sơ khác dòng thời gian (' + h.Ma + N') — đổi không qua luồng đổi mã'
            FROM dbo.THONGTINNHANSU n JOIN dbo.HR_NHANSU_MA_HIEULUC h ON h.NhanSuId = n.Id AND h.DenNgay IS NULL AND h.HuyLuc IS NULL
            WHERE n.IsDeleted = 0 AND h.Ma <> ISNULL(n.MaNhanSu, N'');
        INSERT #k SELECT 'MA_NGUOI_KHAC', n.Id, n.HoTen, n.MaNhanSu, N'Mã thuộc hồ sơ khác trong sổ sở hữu (' + ISNULL(o.HoTen, N'?') + N', ' + CASE WHEN o.IsDeleted = 1 THEN N'đã xoá' ELSE N'đang dùng' END + N')'
            FROM dbo.THONGTINNHANSU n JOIN dbo.HR_NHANSU_MA_SOHUU s ON s.Ma = n.MaNhanSu AND s.NhanSuId <> n.Id
            LEFT JOIN dbo.THONGTINNHANSU o ON o.Id = s.NhanSuId WHERE n.IsDeleted = 0;
        INSERT #k SELECT 'MAY_CHONG', NULL, NULL, a.MaMay, N'Hai khoảng hiệu lực chồng nhau' FROM dbo.CC_MAY_MA_HIEULUC a
            JOIN dbo.CC_MAY_MA_HIEULUC b ON b.MaMay = a.MaMay AND b.Id > a.Id AND b.HuyLuc IS NULL
            WHERE a.HuyLuc IS NULL AND a.TuLuc < ISNULL(b.DenLuc, '9999-12-31') AND b.TuLuc < ISNULL(a.DenLuc, '9999-12-31');
        INSERT #k SELECT 'MAY_KHONG_KHOP', NULL, NULL, m.MaMay, N'Mã máy đang dùng (CC_MAY_MA) không có khoảng hiệu lực mở cùng người'
            FROM dbo.CC_MAY_MA m WHERE NOT EXISTS (SELECT 1 FROM dbo.CC_MAY_MA_HIEULUC h WHERE h.MaMay = m.MaMay AND h.TaiKhoanId = m.TaiKhoanId AND h.DenLuc IS NULL AND h.HuyLuc IS NULL);
        INSERT #k SELECT 'LUOT_MOCOI', NULL, NULL, l.MaMay, CAST(COUNT(*) AS NVARCHAR(10)) + N' lượt «đã ghi» nhưng dòng chấm công đã mất / khác người'
            FROM dbo.CC_MAY_LUOTCHAM l LEFT JOIN dbo.CHAMCONG c ON c.Id = l.ChamCongId AND ISNULL(c.IsDeleted, 0) = 0
            WHERE l.TrangThai = 'GHI' AND (c.Id IS NULL OR c.NhanVienId <> l.TaiKhoanId) GROUP BY l.MaMay;
        INSERT #k SELECT 'LUOT_LECH_HIEULUC', NULL, NULL, l.MaMay, CAST(COUNT(*) AS NVARCHAR(10)) + N' lượt «đã ghi» cho người khác chủ mã máy tại thời điểm chấm'
            FROM dbo.CC_MAY_LUOTCHAM l CROSS APPLY (SELECT Tk = dbo.fn_CC_May_NguoiTaiLuc(l.MaMay, l.ThoiGian)) x
            WHERE l.TrangThai = 'GHI' AND x.Tk IS NOT NULL AND x.Tk <> l.TaiKhoanId GROUP BY l.MaMay;
        SELECT (SELECT
            Dem = JSON_QUERY(ISNULL((SELECT Loai, So = COUNT(*) FROM #k GROUP BY Loai FOR JSON PATH), N'[]')),
            Ds = JSON_QUERY(ISNULL((SELECT TOP 500 * FROM #k ORDER BY Loai, HoTen FOR JSON PATH), N'[]')),
            MayChuaGan = (SELECT COUNT(DISTINCT MaMay) FROM dbo.CC_MAY_LUOTCHAM WHERE TrangThai = 'CHUAGAN'),
            QuanTri = @LaQT, QuyenMay = @QuyenMay
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- ls-nguoi: lịch sử một người ---------- */
    IF @Lenh = 'ls-nguoi'
    BEGIN
        SET @Id = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
        IF @Id IS NULL THROW 51923, N'Thiếu người.', 1;
        SELECT (SELECT
            n.HoTen, Ma = n.MaNhanSu, d.Nhom, d.Duoi, ChucVu = cv.TenChucVu, Loai = n.LoaiNhanVienId,
            NhomHoSo = dbo.fn_HR_NhomNS_HoSo(n.LoaiNhanVienId, n.ChucVuId),
            MaDung = CASE WHEN d.NhanSuId IS NULL THEN NULL ELSE dbo.fn_HR_MaNhanSu_TienToNhom(d.Nhom, n.ChucVuId) + d.Duoi END,
            GiuMa = CAST(CASE WHEN d.GiuLuc IS NULL THEN 0 ELSE 1 END AS BIT),
            HieuLuc = JSON_QUERY(ISNULL((SELECT h.Id, h.Ma, TuNgay = CONVERT(VARCHAR(10), h.TuNgay, 126), DenNgay = CONVERT(VARCHAR(10), h.DenNgay, 126),
                        h.LanId, h.Nguon, Huy = CONVERT(VARCHAR(16), h.HuyLuc, 126)
                     FROM dbo.HR_NHANSU_MA_HIEULUC h WHERE h.NhanSuId = n.Id ORDER BY h.TuNgay DESC, h.Id DESC FOR JSON PATH), N'[]')),
            DinhDanhLs = JSON_QUERY(ISNULL((SELECT l.Id, l.Truong, l.GiaTriCu, l.GiaTriMoi, l.LyDo, l.Nguoi, Ngay = CONVERT(VARCHAR(16), l.Ngay, 126),
                        PhucHoi = CONVERT(VARCHAR(16), l.PhucHoiLuc, 126)
                     FROM dbo.HR_NHANSU_DINHDANH_LS l WHERE l.NhanSuId = n.Id ORDER BY l.Ngay DESC FOR JSON PATH), N'[]')),
            MaCu = JSON_QUERY(ISNULL((SELECT s.Ma FROM dbo.HR_NHANSU_MA_SOHUU s WHERE s.NhanSuId = n.Id AND s.Ma <> ISNULL(n.MaNhanSu, N'') FOR JSON PATH), N'[]')),
            May = JSON_QUERY(ISNULL((SELECT h.Id, h.MaMay, TuLuc = CONVERT(VARCHAR(16), h.TuLuc, 126), DenLuc = CONVERT(VARCHAR(16), h.DenLuc, 126),
                        h.Nguon, h.LyDo, Huy = CONVERT(VARCHAR(16), h.HuyLuc, 126),
                        SoLuot = (SELECT COUNT(*) FROM dbo.CC_MAY_LUOTCHAM l WHERE l.MaMay = h.MaMay AND l.TaiKhoanId = h.TaiKhoanId AND l.TrangThai = 'GHI'
                                  AND l.ThoiGian >= h.TuLuc AND (h.DenLuc IS NULL OR l.ThoiGian < h.DenLuc))
                     FROM dbo.CC_MAY_MA_HIEULUC h WHERE h.TaiKhoanId = t.Id ORDER BY h.HuyLuc, h.TuLuc DESC FOR JSON PATH), N'[]')),
            TkId = t.Id, t.UserName, QuanTri = @LaQT, QuyenMay = @QuyenMay
        FROM dbo.THONGTINNHANSU n
        LEFT JOIN dbo.HR_NHANSU_DINHDANH d ON d.NhanSuId = n.Id
        LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = n.ChucVuId
        OUTER APPLY (SELECT TOP 1 a.Id, a.UserName FROM dbo.TAIKHOAN a WHERE a.NhanSuId = n.Id AND ISNULL(a.IsDeleted, 0) = 0) t
        WHERE n.Id = @Id
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- dongbo: tự đổi mã theo chức danh / chuyển nhóm; ghi nhận đổi ngoài luồng ---------- */
    IF @Lenh = 'dongbo'
    BEGIN
        IF @LaQT = 0 AND @Q & 4 = 0 THROW 51924, N'Cần quyền Sửa «Thông tin nhân sự».', 1;
        -- hồ sơ mới: ghi định danh + sổ sở hữu + dòng thời gian (giống khoitao, chỉ phần thiếu)
        IF @ThuKhong = 0
        BEGIN
            ;WITH c AS (SELECT n.Id, Nhom = dbo.fn_HR_NhomNS_TheoMa(n.MaNhanSu), Duoi = dbo.fn_HR_MaNhanSu_DuoiCuaMa(n.MaNhanSu),
                               r = ROW_NUMBER() OVER (PARTITION BY dbo.fn_HR_MaNhanSu_DuoiCuaMa(n.MaNhanSu) ORDER BY n.NgayTao)
                        FROM dbo.THONGTINNHANSU n WHERE n.IsDeleted = 0 AND dbo.fn_HR_NhomNS_TheoMa(n.MaNhanSu) IS NOT NULL
                          AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DINHDANH d WHERE d.NhanSuId = n.Id))
            INSERT dbo.HR_NHANSU_DINHDANH (NhanSuId, Nhom, Duoi, Nguoi)
            SELECT c.Id, c.Nhom, c.Duoi, @u FROM c
            WHERE c.r = 1 AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DINHDANH d WHERE d.Duoi = c.Duoi)
              AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_SOHUU s JOIN dbo.THONGTINNHANSU o ON o.Id = s.NhanSuId AND o.IsDeleted = 0
                              WHERE dbo.fn_HR_MaNhanSu_DuoiCuaMa(s.Ma) = c.Duoi AND s.NhanSuId <> c.Id);
            INSERT dbo.HR_NHANSU_MA_SOHUU (Ma, NhanSuId, Nguon)
            SELECT n.MaNhanSu, n.Id, 'hoso' FROM dbo.THONGTINNHANSU n
            WHERE n.IsDeleted = 0 AND ISNULL(n.MaNhanSu, N'') <> N''
              AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_SOHUU s WHERE s.Ma = n.MaNhanSu)
              AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_HIEULUC h WHERE h.NhanSuId = n.Id AND h.HuyLuc IS NULL);
            INSERT dbo.HR_NHANSU_MA_HIEULUC (NhanSuId, Ma, TuNgay, Nguon)
            SELECT n.Id, n.MaNhanSu, CAST(ISNULL(n.NgayVaoCty, n.NgayTao) AS DATE), N'hồ sơ mới'
            FROM dbo.THONGTINNHANSU n
            WHERE n.IsDeleted = 0 AND ISNULL(n.MaNhanSu, N'') <> N''
              AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_HIEULUC h WHERE h.NhanSuId = n.Id AND h.HuyLuc IS NULL)
              AND EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_SOHUU s WHERE s.Ma = n.MaNhanSu AND s.NhanSuId = n.Id);
            -- «giữ mã» hết hiệu lực khi chức vụ / loại đã đổi
            UPDATE d SET GiuChucVuId = NULL, GiuLoai = NULL, GiuLuc = NULL
            FROM dbo.HR_NHANSU_DINHDANH d JOIN dbo.THONGTINNHANSU n ON n.Id = d.NhanSuId
            WHERE d.GiuLuc IS NOT NULL AND (ISNULL(CAST(d.GiuChucVuId AS VARCHAR(36)), '') <> ISNULL(CAST(n.ChucVuId AS VARCHAR(36)), '')
                                         OR ISNULL(d.GiuLoai, -1) <> ISNULL(n.LoaiNhanVienId, -1));
        END

        CREATE TABLE #v (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, HoTen NVARCHAR(300), MaHS NVARCHAR(100), MaTL NVARCHAR(100), Nhom VARCHAR(4), NhomHS VARCHAR(4),
                         Duoi VARCHAR(60), ChucVuId UNIQUEIDENTIFIER, Loai INT, Viec VARCHAR(20), MaDung NVARCHAR(100), NhomMoi VARCHAR(4), TuNgay DATE,
                         LyDo NVARCHAR(500), KetQua NVARCHAR(500));
        INSERT #v (NhanSuId, HoTen, MaHS, MaTL, Nhom, NhomHS, Duoi, ChucVuId, Loai)
        SELECT n.Id, n.HoTen, n.MaNhanSu, h.Ma, d.Nhom, dbo.fn_HR_NhomNS_HoSo(n.LoaiNhanVienId, n.ChucVuId), d.Duoi, n.ChucVuId, n.LoaiNhanVienId
        FROM dbo.THONGTINNHANSU n JOIN dbo.HR_NHANSU_DINHDANH d ON d.NhanSuId = n.Id
        LEFT JOIN dbo.HR_NHANSU_MA_HIEULUC h ON h.NhanSuId = n.Id AND h.DenNgay IS NULL AND h.HuyLuc IS NULL
        WHERE n.IsDeleted = 0
          AND NOT (d.GiuLuc IS NOT NULL AND ISNULL(CAST(d.GiuChucVuId AS VARCHAR(36)), '') = ISNULL(CAST(n.ChucVuId AS VARCHAR(36)), '')
                   AND ISNULL(d.GiuLoai, -1) = ISNULL(n.LoaiNhanVienId, -1));
        -- A. đổi ngoài luồng (sửa hồ sơ trực tiếp): ghi nhận qua luồng chuẩn nếu đúng nhóm + đuôi + chủ mã
        UPDATE v SET Viec = 'GHINHAN', MaDung = v.MaHS, LyDo = N'Ghi nhận mã đã sửa trực tiếp trên hồ sơ'
        FROM #v v WHERE v.MaTL IS NOT NULL AND v.MaHS <> v.MaTL
          AND dbo.fn_HR_NhomNS_TheoMa(v.MaHS) = v.Nhom AND dbo.fn_HR_MaNhanSu_DuoiGoc(dbo.fn_HR_MaNhanSu_DuoiCuaMa(v.MaHS)) = dbo.fn_HR_MaNhanSu_DuoiGoc(v.Duoi)
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_SOHUU s WHERE s.Ma = v.MaHS AND s.NhanSuId <> v.NhanSuId);
        UPDATE v SET Viec = 'NGOAILUONG', KetQua = N'Mã hồ sơ «' + v.MaHS + N'» đổi ngoài luồng, sai nhóm / đuôi / chủ mã — cần quản trị xử lý'
        FROM #v v WHERE v.MaTL IS NOT NULL AND v.MaHS <> v.MaTL AND v.Viec IS NULL;
        -- C. lệch nhóm: chỉ nhận khi có «Chuyển nhóm» chưa hoàn tác, đúng loại hiện tại, sau lần đặt nhóm
        UPDATE v SET Viec = 'NHOM', NhomMoi = v.NhomHS, TuNgay = c.NgayChuyen,
                     LyDo = N'Chuyển nhóm ' + v.Nhom + N' → ' + v.NhomHS + N' từ ' + CONVERT(VARCHAR(10), c.NgayChuyen, 103) + ISNULL(N': ' + c.LyDo, N'')
        FROM #v v JOIN dbo.HR_NHANSU_DINHDANH d ON d.NhanSuId = v.NhanSuId
        CROSS APPLY (SELECT TOP 1 c.NgayChuyen, c.LyDo FROM dbo.HR_NHANSU_CHUYENNHOM c
                     WHERE c.NhanSuId = v.NhanSuId AND c.DaHoanTac = 0 AND c.LoaiMoi = v.Loai AND c.NgayTao > d.NgayNhom AND c.NgayChuyen <= @Nay
                     ORDER BY c.NgayTao DESC) c
        WHERE v.Viec IS NULL AND v.NhomHS IS NOT NULL AND v.NhomHS <> v.Nhom;
        UPDATE v SET Viec = 'LECHNHOM', KetQua = N'Lệch nhóm ' + v.Nhom + N' ↔ ' + v.NhomHS + N' — chờ quản trị xác nhận «Đổi nhóm»'
        FROM #v v WHERE v.Viec IS NULL AND v.NhomHS IS NOT NULL AND v.NhomHS <> v.Nhom;
        -- B. cùng nhóm, chức danh đổi tiền tố
        UPDATE v SET Viec = 'CHUCDANH', MaDung = dbo.fn_HR_MaNhanSu_TienToNhom(v.Nhom, v.ChucVuId) + v.Duoi
        FROM #v v WHERE v.Viec IS NULL AND v.MaHS = ISNULL(v.MaTL, v.MaHS) AND v.MaHS <> dbo.fn_HR_MaNhanSu_TienToNhom(v.Nhom, v.ChucVuId) + v.Duoi;
        UPDATE v SET MaDung = dbo.fn_HR_MaNhanSu_TienToNhom(v.NhomMoi, v.ChucVuId) + v.Duoi FROM #v v WHERE v.Viec = 'NHOM';
        -- ngày hiệu lực theo lịch sử hồ sơ (chức vụ / loại hiện tại có hiệu lực từ ngày…); tương lai → chờ
        UPDATE v SET TuNgay = x.Ngay,
                     LyDo = ISNULL(v.LyDo, N'Đổi theo chức danh: ' + ISNULL((SELECT TenChucVu FROM dbo.DM_CHUCVU WHERE Id = v.ChucVuId), N'(trống)'))
        FROM #v v OUTER APPLY (SELECT Ngay = MAX(l.NgayHieuLuc) FROM dbo.HR_NHANSU_LICHSU l
                               WHERE l.NhanSuId = v.NhanSuId AND ((l.Truong = 'ChucVuId' AND l.GiaTriMoi = CAST(v.ChucVuId AS NVARCHAR(36)))
                                                               OR (l.Truong = 'LoaiNhanVienId' AND l.GiaTriMoi = CAST(v.Loai AS NVARCHAR(10))))) x
        WHERE v.Viec = 'CHUCDANH';
        UPDATE #v SET Viec = 'CHOHIEULUC', KetQua = N'Chờ tới ngày hiệu lực ' + CONVERT(VARCHAR(10), TuNgay, 103) WHERE Viec = 'CHUCDANH' AND TuNgay > @Nay;
        -- đích bị người khác giữ → không đổi, báo
        UPDATE v SET Viec = 'KETMA', KetQua = N'Mã đích «' + v.MaDung + N'» đã thuộc người khác'
        FROM #v v WHERE v.Viec IN ('CHUCDANH', 'NHOM')
          AND (EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_SOHUU s WHERE s.Ma = v.MaDung AND s.NhanSuId <> v.NhanSuId)
               OR EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU o WHERE o.MaNhanSu = v.MaDung AND o.Id <> v.NhanSuId));

        IF @ThuKhong = 0
        BEGIN
            DECLARE @nId UNIQUEIDENTIFIER, @nViec VARCHAR(20), @nMa NVARCHAR(100), @nMaTL NVARCHAR(100), @nNhom VARCHAR(4), @nNhomMoi VARCHAR(4),
                    @nTu DATE, @nLd NVARCHAR(500), @nLs BIGINT, @kq NVARCHAR(MAX), @Lan UNIQUEIDENTIFIER, @ap NVARCHAR(MAX);
            CREATE TABLE #r (Json NVARCHAR(MAX));
            DECLARE cu CURSOR LOCAL FAST_FORWARD FOR
                SELECT NhanSuId, Viec, MaDung, MaTL, Nhom, NhomMoi, TuNgay, LyDo FROM #v WHERE Viec IN ('GHINHAN', 'CHUCDANH', 'NHOM');
            OPEN cu;
            FETCH NEXT FROM cu INTO @nId, @nViec, @nMa, @nMaTL, @nNhom, @nNhomMoi, @nTu, @nLd;
            WHILE @@FETCH_STATUS = 0
            BEGIN
                BEGIN TRY
                    SET XACT_ABORT ON;
                    BEGIN TRAN;
                        IF @nViec = 'GHINHAN' UPDATE dbo.THONGTINNHANSU SET MaNhanSu = @nMaTL WHERE Id = @nId;   -- trả về mã trước để luồng chuẩn đổi đủ (MaNV, mã máy, lịch sử)
                        IF @nViec = 'NHOM'
                        BEGIN
                            UPDATE dbo.HR_NHANSU_DINHDANH SET Nhom = @nNhomMoi, NgayNhom = GETDATE() WHERE NhanSuId = @nId;
                            INSERT dbo.HR_NHANSU_DINHDANH_LS (NhanSuId, Truong, GiaTriCu, GiaTriMoi, LyDo, Nguoi) VALUES (@nId, 'Nhom', @nNhom, @nNhomMoi, @nLd, @u);
                            SET @nLs = SCOPE_IDENTITY();
                        END
                        IF @nTu IS NOT NULL EXEC sys.sp_set_session_context N'mans_tungay', @nTu;
                        SET @ap = (SELECT Ds = JSON_QUERY((SELECT Id = @nId, MaMoi = @nMa FOR JSON PATH)), LyDo = @nLd FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                        DELETE #r;
                        INSERT #r EXEC dbo.sp_HR_NhanSu_MaChamCong 'ap', @ap, @u;
                        EXEC sys.sp_set_session_context N'mans_tungay', NULL;
                        SET @Lan = TRY_CONVERT(UNIQUEIDENTIFIER, (SELECT TOP 1 JSON_VALUE(Json, '$.LanId') FROM #r));
                        IF @nViec = 'NHOM' UPDATE dbo.HR_NHANSU_DINHDANH_LS SET LanId = @Lan WHERE Id = @nLs;
                    COMMIT;
                    UPDATE #v SET KetQua = N'Đã đổi → ' + @nMa + ISNULL(N' (lần ' + CAST(@Lan AS VARCHAR(36)) + N')', N'') WHERE NhanSuId = @nId;
                END TRY
                BEGIN CATCH
                    IF XACT_STATE() <> 0 ROLLBACK;
                    EXEC sys.sp_set_session_context N'mans_tungay', NULL;
                    UPDATE #v SET KetQua = N'Lỗi: ' + LEFT(ERROR_MESSAGE(), 400) WHERE NhanSuId = @nId;
                END CATCH
                FETCH NEXT FROM cu INTO @nId, @nViec, @nMa, @nMaTL, @nNhom, @nNhomMoi, @nTu, @nLd;
            END
            CLOSE cu; DEALLOCATE cu;
        END
        SELECT (SELECT ThuKhong = @ThuKhong,
                       Ds = JSON_QUERY(ISNULL((SELECT NhanSuId, HoTen, MaHS, MaDung, Viec, TuNgay = CONVERT(VARCHAR(10), TuNgay, 126), LyDo, KetQua
                                               FROM #v WHERE Viec IS NOT NULL ORDER BY Viec, HoTen FOR JSON PATH), N'[]'))
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- nhom-doi / duoi-doi: quản trị đổi nhóm / đuôi cố định (lý do bắt buộc) ---------- */
    IF @Lenh IN ('nhom-doi', 'duoi-doi')
    BEGIN
        IF @LaQT = 0 AND NOT (@Lenh = 'duoi-doi' AND @Q & 4 = 4) THROW 51925, N'Chỉ quản trị (admin / ceo) đổi nhóm NS hoặc phần chữ của đuôi mã.', 1;
        IF @LyDo IS NULL THROW 51926, N'Cần lý do.', 1;
        SET @Id = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
        DECLARE @dNhom VARCHAR(4), @dDuoi VARCHAR(60), @dCv UNIQUEIDENTIFIER, @dMa NVARCHAR(100), @gMoi VARCHAR(60), @Tu DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay'));
        SELECT @dNhom = d.Nhom, @dDuoi = d.Duoi, @dCv = n.ChucVuId, @dMa = n.MaNhanSu
        FROM dbo.HR_NHANSU_DINHDANH d JOIN dbo.THONGTINNHANSU n ON n.Id = d.NhanSuId AND n.IsDeleted = 0 WHERE d.NhanSuId = @Id;
        IF @dNhom IS NULL THROW 51927, N'Người này chưa có nhóm / đuôi cố định (mã chưa đúng quy cách).', 1;
        IF @Tu > @Nay THROW 51928, N'Ngày hiệu lực không được sau hôm nay (đổi nhóm tương lai: chờ tới ngày rồi đổi).', 1;
        IF @Lenh = 'nhom-doi'
        BEGIN
            SET @gMoi = UPPER(LTRIM(RTRIM(JSON_VALUE(@j, '$.Nhom'))));
            IF @gMoi NOT IN ('NS01', 'NS02', 'NS04') THROW 51929, N'Nhóm phải là NS01 / NS02 / NS04.', 1;
            IF @gMoi = @dNhom THROW 51929, N'Nhóm không đổi.', 1;
            SET @gMoi = @gMoi;
        END
        ELSE
        BEGIN
            SET @gMoi = LOWER(LTRIM(RTRIM(JSON_VALUE(@j, '$.Duoi'))));
            IF ISNULL(@gMoi, '') = '' OR @gMoi LIKE '%[^a-z0-9]%' OR LEN(@gMoi) > 40 THROW 51929, N'Đuôi chỉ gồm chữ thường không dấu và số (tối đa 40).', 1;
            IF @gMoi = @dDuoi THROW 51929, N'Đuôi không đổi.', 1;
            IF @LaQT = 0 AND dbo.fn_HR_MaNhanSu_DuoiGoc(@gMoi) <> dbo.fn_HR_MaNhanSu_DuoiGoc(@dDuoi)
                THROW 51925, N'Chỉ được thêm / đổi số sau đuôi; đổi phần chữ do quản trị làm.', 1;
            IF EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DINHDANH WHERE Duoi = @gMoi AND NhanSuId <> @Id)
                THROW 51929, N'Đuôi này đã là đuôi cố định của người khác.', 1;
        END
        DECLARE @MaMoi NVARCHAR(100) = CASE WHEN @Lenh = 'nhom-doi' THEN dbo.fn_HR_MaNhanSu_TienToNhom(@gMoi, @dCv) + @dDuoi
                                             ELSE dbo.fn_HR_MaNhanSu_TienToNhom(@dNhom, @dCv) + @gMoi END;
        IF EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_SOHUU WHERE Ma = @MaMoi AND NhanSuId <> @Id) OR EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE MaNhanSu = @MaMoi AND Id <> @Id)
        BEGIN SET @e = N'Mã «' + @MaMoi + N'» đã thuộc người khác.'; THROW 51929, @e, 1; END
        IF @ThuKhong = 1 BEGIN SELECT (SELECT MaCu = @dMa, MaMoi = @MaMoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN; END
        DECLARE @Ls BIGINT = NULL, @Lan2 UNIQUEIDENTIFIER, @ap2 NVARCHAR(MAX), @t0 DATETIME = DATEADD(SECOND, -1, GETDATE());
        CREATE TABLE #r2 (Json NVARCHAR(MAX));
        SET XACT_ABORT ON;
        BEGIN TRAN;
            IF @Lenh = 'nhom-doi' UPDATE dbo.HR_NHANSU_DINHDANH SET Nhom = @gMoi, NgayNhom = GETDATE() WHERE NhanSuId = @Id;
            ELSE IF dbo.fn_HR_MaNhanSu_DuoiGoc(@gMoi) <> dbo.fn_HR_MaNhanSu_DuoiGoc(@dDuoi) UPDATE dbo.HR_NHANSU_DINHDANH SET Duoi = @gMoi WHERE NhanSuId = @Id;
            IF @Lenh = 'nhom-doi' OR dbo.fn_HR_MaNhanSu_DuoiGoc(@gMoi) <> dbo.fn_HR_MaNhanSu_DuoiGoc(@dDuoi)
            BEGIN
                INSERT dbo.HR_NHANSU_DINHDANH_LS (NhanSuId, Truong, GiaTriCu, GiaTriMoi, LyDo, Nguoi)
                VALUES (@Id, CASE WHEN @Lenh = 'nhom-doi' THEN 'Nhom' ELSE 'Duoi' END, CASE WHEN @Lenh = 'nhom-doi' THEN @dNhom ELSE @dDuoi END, @gMoi, @LyDo, @u);
                SET @Ls = SCOPE_IDENTITY();
            END
            IF @Tu IS NOT NULL EXEC sys.sp_set_session_context N'mans_tungay', @Tu;
            SET @ap2 = (SELECT Ds = JSON_QUERY((SELECT Id = @Id, MaMoi = @MaMoi FOR JSON PATH)), LyDo = @LyDo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            INSERT #r2 EXEC dbo.sp_HR_NhanSu_MaChamCong 'ap', @ap2, N'he-thong:quantri';
            EXEC sys.sp_set_session_context N'mans_tungay', NULL;
            SET @Lan2 = TRY_CONVERT(UNIQUEIDENTIFIER, (SELECT TOP 1 JSON_VALUE(Json, '$.LanId') FROM #r2));
            IF @Ls IS NOT NULL UPDATE dbo.HR_NHANSU_DINHDANH_LS SET LanId = @Lan2 WHERE Id = @Ls;
            UPDATE dbo.HR_NHANSU_DINHDANH_LS SET Nguoi = @u, LyDo = @LyDo WHERE LanId = @Lan2 AND Truong = 'Duoi';
            UPDATE dbo.HR_NHANSU_MACU SET Nguoi = @u WHERE LanId = @Lan2;
            -- 11/12 demo PROD: 'ap' chạy bằng he-thong:quantri → mã máy giữ lại + dòng thời gian ghi đúng người thao tác
            UPDATE m SET NguoiGan = @u FROM dbo.CC_MAY_MA m JOIN dbo.TAIKHOAN t ON t.Id = m.TaiKhoanId
            WHERE t.NhanSuId = @Id AND m.NguoiGan = N'he-thong:quantri' AND m.NgayGan >= @t0;
            UPDATE h SET Nguon = REPLACE(h.Nguon, N'he-thong:quantri', @u) FROM dbo.CC_MAY_MA_HIEULUC h JOIN dbo.TAIKHOAN t ON t.Id = h.TaiKhoanId
            WHERE t.NhanSuId = @Id AND h.NgayTao >= @t0 AND h.Nguon LIKE N'he-thong:quantri%';
            UPDATE dbo.HR_NHANSU_MA_HIEULUC SET Nguon = REPLACE(Nguon, N'he-thong:quantri', @u)
            WHERE NhanSuId = @Id AND NgayTao >= @t0 AND Nguon LIKE N'%he-thong:quantri%';
        COMMIT;
        SELECT (SELECT MaCu = @dMa, MaMoi = @MaMoi, LanId = @Lan2 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- mã máy theo khoảng ---------- */
    IF @Lenh IN ('may-gan-hl', 'may-dong', 'may-huy')
    BEGIN
        IF @QuyenMay = 0 THROW 51935, N'Cần quyền Sửa / Duyệt «Quản lý chấm công».', 1;
        IF @LyDo IS NULL THROW 51926, N'Cần lý do.', 1;
        DECLARE @MaMay NVARCHAR(100) = LTRIM(RTRIM(JSON_VALUE(@j, '$.MaMay'))), @TkM UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.TaiKhoanId')),
                -- 11/12 demo PROD: ô datetime-local gửi «yyyy-MM-ddTHH:mm» (không giây) → style 126 trả NULL; thêm «:00»
                @TuL DATETIME = TRY_CONVERT(DATETIME, JSON_VALUE(@j, '$.TuLuc') + CASE WHEN LEN(JSON_VALUE(@j, '$.TuLuc')) = 16 THEN ':00' ELSE '' END, 126),
                @DenL DATETIME = TRY_CONVERT(DATETIME, JSON_VALUE(@j, '$.DenLuc') + CASE WHEN LEN(JSON_VALUE(@j, '$.DenLuc')) = 16 THEN ':00' ELSE '' END, 126),
                @HlId BIGINT = TRY_CONVERT(BIGINT, JSON_VALUE(@j, '$.Id')), @SoLuot INT = 0, @luot BIGINT, @kqL VARCHAR(10);

        IF @Lenh = 'may-gan-hl'
        BEGIN
            IF ISNULL(@MaMay, N'') = N'' OR @TkM IS NULL OR @TuL IS NULL THROW 51936, N'Cần mã máy, tài khoản và thời điểm bắt đầu.', 1;
            IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @TkM AND ISNULL(IsDeleted, 0) = 0) THROW 51936, N'Tài khoản không tồn tại.', 1;
            IF @DenL IS NOT NULL AND @DenL <= @TuL THROW 51936, N'Thời điểm kết thúc phải sau thời điểm bắt đầu.', 1;
            -- mã máy trùng mã NS / MaNV của người khác → không cho (tránh lượt nhảy sang người đó khi hết khoảng)
            IF EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.MaNV = @MaMay AND a.Id <> @TkM AND ISNULL(a.IsDeleted, 0) = 0)
               OR EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_SOHUU s JOIN dbo.TAIKHOAN a ON a.Id = @TkM WHERE s.Ma = @MaMay AND s.NhanSuId <> ISNULL(a.NhanSuId, '00000000-0000-0000-0000-000000000000'))
                THROW 51937, N'Mã máy này là mã nhân sự / mã nhân viên của người khác.', 1;
            -- lượt đã vào bảng công người khác trong khoảng → chặn (toàn vẹn)
            SET @SoLuot = (SELECT COUNT(*) FROM dbo.CC_MAY_LUOTCHAM WHERE MaMay = @MaMay AND TrangThai = 'GHI' AND TaiKhoanId <> @TkM
                           AND ThoiGian >= @TuL AND (@DenL IS NULL OR ThoiGian < @DenL));
            IF @SoLuot > 0 BEGIN SET @e = N'Trong khoảng này đã có ' + CAST(@SoLuot AS NVARCHAR(10)) + N' lượt của mã đã vào bảng công người khác — chọn khoảng khác.'; THROW 51938, @e, 1; END
            IF @ThuKhong = 1
            BEGIN
                SELECT (SELECT SoLuotChuaGan = (SELECT COUNT(*) FROM dbo.CC_MAY_LUOTCHAM WHERE MaMay = @MaMay AND TrangThai = 'CHUAGAN' AND ThoiGian >= @TuL AND (@DenL IS NULL OR ThoiGian < @DenL))
                        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
                RETURN;
            END
            SET XACT_ABORT ON;
            BEGIN TRAN;
                -- khoảng đang mở của người khác bắt đầu trước → đóng tại TuLuc mới (mở mới không có DenLuc)
                IF @DenL IS NULL
                    UPDATE dbo.CC_MAY_MA_HIEULUC SET DenLuc = @TuL WHERE MaMay = @MaMay AND DenLuc IS NULL AND HuyLuc IS NULL AND TuLuc < @TuL AND TaiKhoanId <> @TkM;
                INSERT dbo.CC_MAY_MA_HIEULUC (MaMay, TaiKhoanId, TuLuc, DenLuc, Nguon, LyDo)
                VALUES (@MaMay, @TkM, @TuL, @DenL, @u + N' (gán theo khoảng)', @LyDo);   -- trigger chặn chồng
                -- khoảng mở tới nay → mã đang dùng
                IF @DenL IS NULL AND @TuL <= GETDATE()
                BEGIN
                    DELETE dbo.CC_MAY_MA WHERE MaMay = @MaMay AND TaiKhoanId <> @TkM;
                    IF NOT EXISTS (SELECT 1 FROM dbo.CC_MAY_MA WHERE MaMay = @MaMay)
                    BEGIN
                        INSERT dbo.CC_MAY_MA (MaMay, TaiKhoanId, NguoiGan, NgayGan) VALUES (@MaMay, @TkM, @u, GETDATE());
                        INSERT dbo.CC_MAY_MA_LS (MaMay, TaiKhoanCu, TaiKhoanMoi, Nguoi, Ngay) VALUES (@MaMay, NULL, @TkM, @u + N' (gán theo khoảng)', GETDATE());
                    END
                END
            COMMIT;
            -- áp lại lượt chưa gắn trong khoảng
            DECLARE cl CURSOR LOCAL FAST_FORWARD FOR SELECT Id FROM dbo.CC_MAY_LUOTCHAM WHERE MaMay = @MaMay AND TrangThai = 'CHUAGAN' AND ThoiGian >= @TuL AND (@DenL IS NULL OR ThoiGian < @DenL) ORDER BY ThoiGian;
            OPEN cl; FETCH NEXT FROM cl INTO @luot; SET @SoLuot = 0;
            WHILE @@FETCH_STATUS = 0
            BEGIN
                EXEC dbo.sp_CC_May_GhiLuot @LuotId = @luot, @oKetQua = @kqL OUTPUT;
                IF @kqL = 'GHI' SET @SoLuot += 1;
                FETCH NEXT FROM cl INTO @luot;
            END
            CLOSE cl; DEALLOCATE cl;
            SELECT (SELECT MaMay = @MaMay, SoLuotGhi = @SoLuot FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        IF @Lenh = 'may-dong'   -- máy đã cập nhật mã mới: đóng mã cũ từ thời điểm (lượt sau đó của mã cũ sẽ «chưa gắn»)
        BEGIN
            IF ISNULL(@MaMay, N'') = N'' THROW 51936, N'Cần mã máy.', 1;
            SET @DenL = ISNULL(@DenL, GETDATE());
            SELECT TOP 1 @HlId = Id, @TkM = TaiKhoanId, @TuL = TuLuc FROM dbo.CC_MAY_MA_HIEULUC WHERE MaMay = @MaMay AND DenLuc IS NULL AND HuyLuc IS NULL;
            IF @HlId IS NULL THROW 51936, N'Mã máy này không có khoảng đang mở.', 1;
            IF @DenL <= @TuL THROW 51936, N'Thời điểm đóng phải sau thời điểm bắt đầu khoảng.', 1;
            SET @SoLuot = (SELECT COUNT(*) FROM dbo.CC_MAY_LUOTCHAM WHERE MaMay = @MaMay AND TrangThai = 'GHI' AND TaiKhoanId = @TkM AND ThoiGian >= @DenL);
            IF @SoLuot > 0 BEGIN SET @e = N'Sau thời điểm đóng còn ' + CAST(@SoLuot AS NVARCHAR(10)) + N' lượt của mã đã vào bảng công — chọn thời điểm sau lượt cuối.'; THROW 51938, @e, 1; END
            SET XACT_ABORT ON;
            BEGIN TRAN;
                UPDATE dbo.CC_MAY_MA_HIEULUC SET DenLuc = @DenL, LyDo = ISNULL(LyDo + N' · ', N'') + N'Đóng: ' + @LyDo WHERE Id = @HlId;
                IF EXISTS (SELECT 1 FROM dbo.CC_MAY_MA WHERE MaMay = @MaMay AND TaiKhoanId = @TkM)
                BEGIN
                    DELETE dbo.CC_MAY_MA WHERE MaMay = @MaMay AND TaiKhoanId = @TkM;
                    INSERT dbo.CC_MAY_MA_LS (MaMay, TaiKhoanCu, TaiKhoanMoi, Nguoi, Ngay) VALUES (@MaMay, @TkM, NULL, @u + N' (đóng mã cũ — máy đã cập nhật)', GETDATE());
                END
            COMMIT;
            SELECT (SELECT MaMay = @MaMay, DenLuc = CONVERT(VARCHAR(16), @DenL, 126) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        -- may-huy: huỷ một khoảng gán nhầm (chỉ khi chưa có lượt nào vào bảng công qua khoảng đó)
        SELECT @MaMay = MaMay, @TkM = TaiKhoanId, @TuL = TuLuc, @DenL = DenLuc FROM dbo.CC_MAY_MA_HIEULUC WHERE Id = @HlId AND HuyLuc IS NULL;
        IF @MaMay IS NULL THROW 51936, N'Không có khoảng cần huỷ.', 1;
        SET @SoLuot = (SELECT COUNT(*) FROM dbo.CC_MAY_LUOTCHAM WHERE MaMay = @MaMay AND TrangThai = 'GHI' AND TaiKhoanId = @TkM AND ThoiGian >= @TuL AND (@DenL IS NULL OR ThoiGian < @DenL));
        IF @SoLuot > 0 BEGIN SET @e = N'Khoảng này đã đưa ' + CAST(@SoLuot AS NVARCHAR(10)) + N' lượt vào bảng công — không huỷ được (dùng «Đóng mã» từ thời điểm sau lượt cuối, hoặc sửa bảng công có lý do).'; THROW 51938, @e, 1; END
        SET XACT_ABORT ON;
        BEGIN TRAN;
            UPDATE dbo.CC_MAY_MA_HIEULUC SET HuyLuc = GETDATE(), HuyNguoi = @u, LyDo = ISNULL(LyDo + N' · ', N'') + N'Huỷ: ' + @LyDo WHERE Id = @HlId;
            IF @DenL IS NULL AND EXISTS (SELECT 1 FROM dbo.CC_MAY_MA WHERE MaMay = @MaMay AND TaiKhoanId = @TkM)
            BEGIN
                DELETE dbo.CC_MAY_MA WHERE MaMay = @MaMay AND TaiKhoanId = @TkM;
                INSERT dbo.CC_MAY_MA_LS (MaMay, TaiKhoanCu, TaiKhoanMoi, Nguoi, Ngay) VALUES (@MaMay, @TkM, NULL, @u + N' (huỷ khoảng gán nhầm)', GETDATE());
            END
        COMMIT;
        SELECT (SELECT MaMay = @MaMay, Huy = 1 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    ;THROW 51939, N'Lệnh không hợp lệ.', 1;
END
GO

-- job NhacVanHanh (30 phút)
CREATE OR ALTER PROCEDURE dbo.sp_HR_NhanSu_MaDongBo
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'MANS_DONGBO' AND JSON_VALUE(GiaTri, '$.Bat') = 'false') RETURN;
    EXEC dbo.sp_HR_NhanSu_MaRangBuoc 'dongbo', NULL, N'he-thong:mans', 0;   -- không INSERT…EXEC (bên trong đã dùng)
END
GO

/* ======================= 6. Khởi tạo sổ từ dữ liệu hiện có ======================= */
EXEC dbo.sp_HR_NhanSu_MaRangBuoc 'khoitao', NULL, N'he-thong:khoitao';
GO

/* ======================= 7. Chỉ mục duy nhất trên bảng gốc (chỉ tạo khi dữ liệu không trùng) ======================= */
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_THONGTINNHANSU_MaNhanSu' AND object_id = OBJECT_ID('dbo.THONGTINNHANSU'))
   AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE IsDeleted = 0 AND MaNhanSu IS NOT NULL GROUP BY MaNhanSu HAVING COUNT(*) > 1)
    CREATE UNIQUE INDEX UX_THONGTINNHANSU_MaNhanSu ON dbo.THONGTINNHANSU (MaNhanSu) WHERE IsDeleted = 0 AND MaNhanSu IS NOT NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_TAIKHOAN_MaNV' AND object_id = OBJECT_ID('dbo.TAIKHOAN'))
   AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE IsDeleted = 0 AND MaNV IS NOT NULL AND MaNV <> N'' GROUP BY MaNV HAVING COUNT(*) > 1)
    CREATE UNIQUE INDEX UX_TAIKHOAN_MaNV ON dbo.TAIKHOAN (MaNV) WHERE IsDeleted = 0 AND MaNV IS NOT NULL AND MaNV <> N'';
GO
