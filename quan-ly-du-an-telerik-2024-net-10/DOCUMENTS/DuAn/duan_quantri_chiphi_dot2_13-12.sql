/* =====================================================================================================================
   QUẢN TRỊ CHI PHÍ · QUỸ GIỜ · LỜI/LỖ DỰ ÁN — ĐỢT 2 (13/12/2026): tỷ trọng nhân công R_NC + bảng đơn giá giờ theo cấp bậc + quỹ giờ
   Đề xuất DOCUMENTS/DuAn/DeXuat_QuanTriChiPhi_QuyGio_LoiLo_13-12.md (Đ2), quyết định chủ dự án: chi phí THỰC TẾ giữ đơn giá thật từng người
   (DUAN_PHANBO_CHIPHINHANSU — không đổi số P&L); bảng đơn giá cấp bậc CHỈ dùng cho kế hoạch / dự báo quỹ giờ.
     · R_NC (% chi phí dự trù dành cho nhân công trực tiếp): tầng 1 theo loại dự án (DUAN_KHOAN_TYLE_NC; dòng GUID rỗng = mặc định chung),
       tầng 2 theo hạng mục của từng dự án (DUAN_KHOAN_LOAI_NC). Bảng riêng — không sửa DUAN_KHOAN_TYLE / DUAN_KHOAN_LOAI / sp_DUAN_DINHMUC.
     · Đơn giá giờ nội bộ theo cấp bậc (DUAN_DONGIA_CAPBAC) gán theo chức vụ (DUAN_DONGIA_CAPBAC_CV); nguồn NHAP (Kế toán nhập)
       hoặc BANGLUONG (bình quân đơn giá giờ thật 3 tháng có bảng lương gần nhất của người thuộc cấp — fn_DUAN_DonGiaCapBac).
     · Quỹ giờ: H_i = C_DT,i × R_NC,i ÷ P_TB (hạng mục có định mức hợp đồng); chưa có hạng mục định mức → kế hoạch chi phí × R_NC mặc định ÷ P_TB.
       P_TB dự án = bình quân đơn giá cấp của người đã ghi giờ (trọng số giờ) / được phân công; không gán cấp → cấp mặc định → bình quân công ty.
       Giờ đã dùng = giờ công khai trong QLCV của dự án (việc QLCV chưa gắn hạng mục nên chỉ so ở cấp dự án).
   Lệnh mới sp_DUAN_QuanTriChiPhi: CAPBAC_DS · CAPBAC_LUU · RNC_DS · RNC_LUU; DUAN thêm QuyGio / PhanTramGio / DenGio / HangMuc.
   Ghi chỉ khi @iSuaKT = 1; số tiền (đơn giá, C) chỉ khi được xem tiền. Idempotent.
   PHỤC HỒI: chạy lại duan_quantri_chiphi_dot1_13-12.sql (đưa sp_DUAN_QuanTriChiPhi về Đợt 1) rồi
             DROP FUNCTION dbo.fn_DUAN_QuyGio, dbo.fn_DUAN_DonGiaCapBac;
             DROP TABLE dbo.DUAN_DONGIA_CAPBAC_LS, dbo.DUAN_DONGIA_CAPBAC_CV, dbo.DUAN_DONGIA_CAPBAC, dbo.DUAN_KHOAN_LOAI_NC, dbo.DUAN_KHOAN_TYLE_NC;
   Đã chạy: DEV + PROD 13/12/2026 (chủ dự án «Chạy PROD»; md5 khớp sp_DUAN_QuanTriChiPhi 3CFD671E, fn_DUAN_QuyGio 3029C459, fn_DUAN_DonGiaCapBac 49159C6C)
   ===================================================================================================================== */
SET NOCOUNT ON;
GO
IF OBJECT_ID('dbo.DUAN_KHOAN_TYLE_NC') IS NULL
CREATE TABLE dbo.DUAN_KHOAN_TYLE_NC (
    LoaiDuAnId    UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_KHOAN_TYLE_NC PRIMARY KEY,   -- GUID rỗng = mặc định chung
    TyLeNhanCong  DECIMAL(5, 2) NOT NULL CONSTRAINT CK_DUAN_KHOAN_TYLE_NC CHECK (TyLeNhanCong BETWEEN 0 AND 100),
    NguoiSua      NVARCHAR(256) NULL, NgaySua DATETIME NOT NULL CONSTRAINT DF_DUAN_KHOAN_TYLE_NC_Ngay DEFAULT GETDATE());
GO
IF OBJECT_ID('dbo.DUAN_KHOAN_LOAI_NC') IS NULL
CREATE TABLE dbo.DUAN_KHOAN_LOAI_NC (
    KhoanLoaiId   UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_KHOAN_LOAI_NC PRIMARY KEY,
    TyLeNhanCong  DECIMAL(5, 2) NOT NULL CONSTRAINT CK_DUAN_KHOAN_LOAI_NC CHECK (TyLeNhanCong BETWEEN 0 AND 100),
    NguoiSua      NVARCHAR(256) NULL, NgaySua DATETIME NOT NULL CONSTRAINT DF_DUAN_KHOAN_LOAI_NC_Ngay DEFAULT GETDATE());
GO
IF OBJECT_ID('dbo.DUAN_DONGIA_CAPBAC') IS NULL
CREATE TABLE dbo.DUAN_DONGIA_CAPBAC (
    Id         UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_DONGIA_CAPBAC PRIMARY KEY CONSTRAINT DF_DUAN_DONGIA_CAPBAC_Id DEFAULT NEWID(),
    Ma         VARCHAR(30) NOT NULL,
    Ten        NVARCHAR(200) NOT NULL,
    Nguon      VARCHAR(20) NOT NULL CONSTRAINT DF_DUAN_DONGIA_CAPBAC_Nguon DEFAULT 'BANGLUONG' CONSTRAINT CK_DUAN_DONGIA_CAPBAC_Nguon CHECK (Nguon IN ('NHAP', 'BANGLUONG')),
    DonGiaGio  DECIMAL(18, 0) NULL,          -- dùng khi Nguon = NHAP (hoặc BANGLUONG chưa có dữ liệu)
    MacDinh    BIT NOT NULL CONSTRAINT DF_DUAN_DONGIA_CAPBAC_MacDinh DEFAULT 0,
    ThuTu      INT NOT NULL CONSTRAINT DF_DUAN_DONGIA_CAPBAC_ThuTu DEFAULT 0,
    IsDeleted  BIT NOT NULL CONSTRAINT DF_DUAN_DONGIA_CAPBAC_Xoa DEFAULT 0,
    NguoiSua   NVARCHAR(256) NULL, NgaySua DATETIME NOT NULL CONSTRAINT DF_DUAN_DONGIA_CAPBAC_Ngay DEFAULT GETDATE());
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_DUAN_DONGIA_CAPBAC_Ma')
    CREATE UNIQUE INDEX UX_DUAN_DONGIA_CAPBAC_Ma ON dbo.DUAN_DONGIA_CAPBAC (Ma) WHERE IsDeleted = 0;
GO
IF OBJECT_ID('dbo.DUAN_DONGIA_CAPBAC_CV') IS NULL
CREATE TABLE dbo.DUAN_DONGIA_CAPBAC_CV (
    ChucVuId   UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_DONGIA_CAPBAC_CV PRIMARY KEY,
    CapBacId   UNIQUEIDENTIFIER NOT NULL,
    NguoiSua   NVARCHAR(256) NULL, NgaySua DATETIME NOT NULL CONSTRAINT DF_DUAN_DONGIA_CAPBAC_CV_Ngay DEFAULT GETDATE());
GO
IF OBJECT_ID('dbo.DUAN_DONGIA_CAPBAC_LS') IS NULL
CREATE TABLE dbo.DUAN_DONGIA_CAPBAC_LS (
    Id         BIGINT IDENTITY(1, 1) CONSTRAINT PK_DUAN_DONGIA_CAPBAC_LS PRIMARY KEY,
    Loai       VARCHAR(20) NOT NULL,          -- CAPBAC | CHUCVU | RNC_LOAI | RNC_HANGMUC
    DoiTuongId UNIQUEIDENTIFIER NULL,
    DuAnId     UNIQUEIDENTIFIER NULL,
    Truong     VARCHAR(50) NOT NULL,
    GiaTriCu   NVARCHAR(500) NULL, GiaTriMoi NVARCHAR(500) NULL,
    NguoiSua   NVARCHAR(256) NULL, NgaySua DATETIME NOT NULL CONSTRAINT DF_DUAN_DONGIA_CAPBAC_LS_Ngay DEFAULT GETDATE());
GO
/* 4 cấp mẫu theo đặc tả — đơn giá lấy từ bảng lương (chưa gán chức vụ → bình quân công ty); Kế toán đổi / gán chức vụ ở màn Định mức. */
IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_DONGIA_CAPBAC)
    INSERT dbo.DUAN_DONGIA_CAPBAC (Ma, Ten, Nguon, MacDinh, ThuTu, NguoiSua) VALUES
    ('THOIVU', N'Thời vụ / Nhập liệu', 'BANGLUONG', 0, 1, N'claude:quantri-chiphi-2'),
    ('CHUYENVIEN', N'Junior / Chuyên viên', 'BANGLUONG', 1, 2, N'claude:quantri-chiphi-2'),
    ('CVCHINH', N'Senior / Chuyên viên chính', 'BANGLUONG', 0, 3, N'claude:quantri-chiphi-2'),
    ('CHUYENGIA', N'Chuyên gia / PM', 'BANGLUONG', 0, 4, N'claude:quantri-chiphi-2');
GO
/* Đơn giá hiệu lực từng cấp. BANGLUONG = Σ chi phí / Σ giờ của người thuộc cấp, 3 tháng gần nhất có bảng lương (DUAN_PHANBO_CHIPHINHANSU, nguồn BANGLUONG). */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_DonGiaCapBac ()
RETURNS TABLE
AS RETURN
WITH ky AS (SELECT DISTINCT TOP 3 Nam * 100 + Thang K FROM dbo.DUAN_PHANBO_CHIPHINHANSU
            WHERE NguonChiPhi = 'BANGLUONG' AND ISNULL(IsDeleted, 0) = 0 AND DonGiaGio > 0 ORDER BY K DESC),
p AS (SELECT p.TaiKhoanId, p.NhanSuId, p.Nam * 100 + p.Thang K, MAX(p.DonGiaGio) DonGiaGio, MAX(p.TongGioThang) Gio
      FROM dbo.DUAN_PHANBO_CHIPHINHANSU p JOIN ky ON ky.K = p.Nam * 100 + p.Thang
      WHERE p.NguonChiPhi = 'BANGLUONG' AND ISNULL(p.IsDeleted, 0) = 0 AND p.DonGiaGio > 0
      GROUP BY p.TaiKhoanId, p.NhanSuId, p.Nam * 100 + p.Thang),
cty AS (SELECT CAST(ROUND(SUM(DonGiaGio * NULLIF(Gio, 0)) / NULLIF(SUM(NULLIF(Gio, 0)), 0), 0) AS DECIMAL(18, 0)) BinhQuan FROM p),
pc AS (SELECT m.CapBacId, p.DonGiaGio, p.Gio, p.NhanSuId
       FROM p JOIN dbo.THONGTINNHANSU n ON n.Id = p.NhanSuId JOIN dbo.DUAN_DONGIA_CAPBAC_CV m ON m.ChucVuId = n.ChucVuId),
bl AS (SELECT CapBacId, CAST(ROUND(SUM(DonGiaGio * NULLIF(Gio, 0)) / NULLIF(SUM(NULLIF(Gio, 0)), 0), 0) AS DECIMAL(18, 0)) DonGia, COUNT(DISTINCT NhanSuId) SoNguoi
       FROM pc GROUP BY CapBacId)
SELECT c.Id CapBacId, c.Ma, c.Ten, c.Nguon, c.MacDinh, c.ThuTu, c.DonGiaGio DonGiaNhap, bl.DonGia DonGiaBangLuong, ISNULL(bl.SoNguoi, 0) SoNguoiBangLuong,
       cty.BinhQuan BinhQuanCongTy,
       COALESCE(CASE WHEN c.Nguon = 'NHAP' THEN c.DonGiaGio END, bl.DonGia, c.DonGiaGio, cty.BinhQuan) DonGia,
       CASE WHEN c.Nguon = 'NHAP' AND c.DonGiaGio IS NOT NULL THEN 'NHAP' WHEN bl.DonGia IS NOT NULL THEN 'BANGLUONG'
            WHEN c.DonGiaGio IS NOT NULL THEN 'NHAP' ELSE 'CONGTY' END DonGiaTu,
       (SELECT COUNT(*) FROM dbo.DUAN_DONGIA_CAPBAC_CV x WHERE x.CapBacId = c.Id) SoChucVu
FROM dbo.DUAN_DONGIA_CAPBAC c CROSS JOIN cty
LEFT JOIN bl ON bl.CapBacId = c.Id
WHERE c.IsDeleted = 0;
GO
/* Quỹ giờ theo hạng mục (DUAN_KHOAN_LOAI của dự án) + một dòng tổng (KhoanLoaiId NULL, LaTong = 1). */
IF OBJECT_ID('dbo.fn_DUAN_QuyGio') IS NOT NULL AND OBJECTPROPERTY(OBJECT_ID('dbo.fn_DUAN_QuyGio'), 'IsInlineFunction') = 1 DROP FUNCTION dbo.fn_DUAN_QuyGio;
GO
CREATE OR ALTER FUNCTION dbo.fn_DUAN_QuyGio (@DuAnId UNIQUEIDENTIFIER, @KeHoach DECIMAL(19, 0))
RETURNS @kq TABLE (KhoanLoaiId UNIQUEIDENTIFIER NULL, TenLoai NVARCHAR(500) NULL, ThuTu INT NULL, LaTong BIT NOT NULL, C DECIMAL(19, 0) NULL,
                   RNC DECIMAL(5, 2) NULL, RNCTu VARCHAR(20) NULL, PTB DECIMAL(18, 0) NULL, PTBTu VARCHAR(20) NULL, QuyGio DECIMAL(18, 1) NULL)
AS
BEGIN
    -- nhiều bước (biến bảng) để SQL không mở rộng CTE nhiều lần
    DECLARE @dg TABLE (CapBacId UNIQUEIDENTIFIER PRIMARY KEY, DonGia DECIMAL(18, 0), MacDinh BIT, ThuTu INT, BinhQuanCongTy DECIMAL(18, 0));
    INSERT @dg SELECT CapBacId, DonGia, MacDinh, ThuTu, BinhQuanCongTy FROM dbo.fn_DUAN_DonGiaCapBac();
    DECLARE @mac DECIMAL(18, 0) = (SELECT TOP 1 DonGia FROM @dg ORDER BY MacDinh DESC, ThuTu),
            @cty DECIMAL(18, 0) = (SELECT TOP 1 BinhQuanCongTy FROM @dg),
            @rnc0 DECIMAL(5, 2) = (SELECT TyLeNhanCong FROM dbo.DUAN_KHOAN_TYLE_NC WHERE LoaiDuAnId = '00000000-0000-0000-0000-000000000000');

    -- người đã ghi giờ (trọng số giờ); chưa ai ghi → người được phân công (trọng số 1)
    DECLARE @ng TABLE (TaiKhoanId UNIQUEIDENTIFIER PRIMARY KEY, TrongSo DECIMAL(18, 2));
    INSERT @ng SELECT v.NguoiThucHienId, SUM(CAST(c.SoGioCong AS DECIMAL(18, 2)))
    FROM dbo.DUAN_QUANLYCONGVIEC v JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET c ON c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0
    WHERE v.DuAnId = @DuAnId AND ISNULL(v.IsDeleted, 0) = 0 AND v.NguoiThucHienId IS NOT NULL AND c.SoGioCong > 0
    GROUP BY v.NguoiThucHienId;
    IF NOT EXISTS (SELECT 1 FROM @ng)
        INSERT @ng SELECT DISTINCT p.NhanSuId, 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p
        WHERE p.DuAnId = @DuAnId AND ISNULL(p.IsDeleted, 0) = 0 AND p.NhanSuId IS NOT NULL;

    DECLARE @ptb DECIMAL(18, 0), @ptbTu VARCHAR(20);
    SELECT @ptb = CAST(ROUND(SUM(n.TrongSo * COALESCE(d.DonGia, @mac)) / NULLIF(SUM(n.TrongSo), 0), 0) AS DECIMAL(18, 0))
    FROM @ng n
    LEFT JOIN dbo.TAIKHOAN t ON t.Id = n.TaiKhoanId
    LEFT JOIN dbo.THONGTINNHANSU s ON s.Id = t.NhanSuId
    LEFT JOIN dbo.DUAN_DONGIA_CAPBAC_CV m ON m.ChucVuId = s.ChucVuId
    LEFT JOIN @dg d ON d.CapBacId = m.CapBacId;
    SELECT @ptbTu = CASE WHEN NULLIF(@ptb, 0) IS NOT NULL THEN 'NGUOI' WHEN @mac IS NOT NULL THEN 'MACDINH' ELSE 'CONGTY' END,
           @ptb = COALESCE(NULLIF(@ptb, 0), @mac, @cty);

    DECLARE @hm TABLE (KhoanLoaiId UNIQUEIDENTIFIER PRIMARY KEY, C DECIMAL(19, 0));
    INSERT @hm SELECT KhoanLoaiId, SUM(C) FROM dbo.fn_DUAN_DuTruTrienKhai(@DuAnId) WHERE KhoanLoaiId IS NOT NULL GROUP BY KhoanLoaiId;

    INSERT @kq (KhoanLoaiId, TenLoai, ThuTu, LaTong, C, RNC, RNCTu, PTB, PTBTu, QuyGio)
    SELECT l.Id, l.TenLoai, l.ThuTu, 0, hm.C, x.RNC, x.RNCTu, @ptb, @ptbTu,
           CAST(CASE WHEN hm.C > 0 AND x.RNC > 0 AND @ptb > 0 THEN ROUND(hm.C * x.RNC / 100.0 / @ptb, 1) END AS DECIMAL(18, 1))
    FROM dbo.DUAN_KHOAN_LOAI l
    LEFT JOIN @hm hm ON hm.KhoanLoaiId = l.Id
    LEFT JOIN dbo.DUAN_KHOAN_LOAI_NC n2 ON n2.KhoanLoaiId = l.Id
    LEFT JOIN dbo.DUAN_KHOAN_TYLE_NC n1 ON n1.LoaiDuAnId = l.LoaiDuAnId
    CROSS APPLY (SELECT COALESCE(n2.TyLeNhanCong, n1.TyLeNhanCong, @rnc0) RNC,
                        CASE WHEN n2.TyLeNhanCong IS NOT NULL THEN 'DUAN' WHEN n1.TyLeNhanCong IS NOT NULL THEN 'LOAI' WHEN @rnc0 IS NOT NULL THEN 'CHUNG' END RNCTu) x
    WHERE l.DuAnId = @DuAnId AND l.IsDeleted = 0;

    IF EXISTS (SELECT 1 FROM @kq WHERE QuyGio > 0)
        INSERT @kq (KhoanLoaiId, TenLoai, ThuTu, LaTong, C, RNC, RNCTu, PTB, PTBTu, QuyGio)
        SELECT NULL, N'Cả dự án', 9999, 1, SUM(C), NULL, 'DINHMUC', @ptb, @ptbTu, SUM(QuyGio) FROM @kq WHERE QuyGio > 0;
    ELSE
        INSERT @kq (KhoanLoaiId, TenLoai, ThuTu, LaTong, C, RNC, RNCTu, PTB, PTBTu, QuyGio)
        VALUES (NULL, N'Cả dự án', 9999, 1, NULLIF(@KeHoach, 0), @rnc0, CASE WHEN NULLIF(@KeHoach, 0) IS NOT NULL THEN 'KEHOACH' END, @ptb, @ptbTu,
                CASE WHEN @KeHoach > 0 AND @rnc0 > 0 AND @ptb > 0 THEN CAST(ROUND(@KeHoach * @rnc0 / 100.0 / @ptb, 1) AS DECIMAL(18, 1)) END);
    RETURN;
END
GO
/* sp_DUAN_QuanTriChiPhi = bản Đợt 1 + quỹ giờ trong DUAN + lệnh CAPBAC_* / RNC_* */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_QuanTriChiPhi
    @iLenh      VARCHAR(20),
    @iDuAnId    UNIQUEIDENTIFIER = NULL,
    @iUserName  NVARCHAR(256) = NULL,
    @iMucXem    INT = 0,          -- 0: chỉ giờ + %, >= 1: kèm số tiền
    @iSuaKT     BIT = 0,          -- quyền Sửa «Kế toán · Định mức chi phí dự án»
    @iDanhSach  NVARCHAR(MAX) = NULL   -- NOIBO_LUU / CAPBAC_LUU / RNC_LUU: JSON
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @tien BIT = CASE WHEN @iMucXem >= 1 OR @iSuaKT = 1 THEN 1 ELSE 0 END;

    IF @iLenh IN ('DUAN', 'NHAC')
    BEGIN
        IF @iDuAnId IS NULL THROW 52201, N'Chọn một dự án.', 1;
        -- số Kế hoạch chi phí của đúng dự án (cùng nguồn màn Kế hoạch chi phí / Chi phí dự án); quyền tiền xét ở @tien bên dưới
        CREATE TABLE #tatca (DuAnId VARCHAR(36), MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), NguoiChuTriId UNIQUEIDENTIFIER, TinhTrang VARCHAR(20),
                             KeHoach FLOAT, TongThucTe FLOAT, TyLeDung FLOAT, LoiNhuanUoc FLOAT);
        EXEC dbo.sp_DUAN_KHCP_TheoDoi @iLenh = 'TATCA', @iDuAnId = @iDuAnId, @iMucXem = 2;
        SELECT s.*, k.TinhTrang TinhTrangKH, CAST(ISNULL(k.KeHoach, 0) AS DECIMAL(19, 0)) KeHoach, CAST(ISNULL(k.TongThucTe, 0) AS DECIMAL(19, 0)) ChiPhiThucTe,
               CAST(k.TyLeDung AS DECIMAL(9, 1)) PhanTramDung,
               TrangThai = CASE WHEN s.LaNoiBo = 1 THEN 'NOIBO' WHEN ISNULL(k.TinhTrang, 'CHUA_KH') IN ('CHUA_KH', 'PS_KHONG_KH') THEN 'CHUADUTRU' ELSE 'CODUTRU' END,
               Den = CASE WHEN s.LaNoiBo = 1 OR ISNULL(k.TinhTrang, 'CHUA_KH') IN ('CHUA_KH', 'PS_KHONG_KH') THEN NULL
                          WHEN k.TinhTrang = 'VUOT' THEN 'DO' WHEN k.TinhTrang IN ('SAP_VUOT', 'SE_VUOT') THEN 'VANG' ELSE 'XANH' END
        INTO #sk
        FROM dbo.fn_DUAN_SucKhoe(@iDuAnId) s LEFT JOIN #tatca k ON k.DuAnId = CAST(s.DuAnId AS VARCHAR(36));
        IF NOT EXISTS (SELECT 1 FROM #sk) THROW 52202, N'Không tìm thấy dự án.', 1;
        DECLARE @khoa NVARCHAR(200) = 'dutru|' + LOWER(CAST(@iDuAnId AS VARCHAR(36))) + '|' + CONVERT(VARCHAR(10), GETDATE(), 23);

        IF @iLenh = 'DUAN'
        BEGIN
            -- Đợt 2: quỹ giờ theo hạng mục + cả dự án (fn_DUAN_QuyGio — đơn giá cấp bậc chỉ cho kế hoạch)
            SELECT * INTO #qg FROM dbo.fn_DUAN_QuyGio(@iDuAnId, (SELECT KeHoach FROM #sk));
            DECLARE @quy DECIMAL(18, 1) = (SELECT QuyGio FROM #qg WHERE LaTong = 1), @daLam DECIMAL(18, 2) = (SELECT GioDaLam FROM #sk);
            IF @iMucXem < 0   -- ngoài phạm vi dự án: chỉ có / chưa dự trù
                SELECT (SELECT DuAnId, MaDuAn, TenDuAn, TrangThai, XemTien = CAST(0 AS BIT), ChiTrangThai = CAST(1 AS BIT) FROM #sk FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
            ELSE
                SELECT (SELECT s.DuAnId, s.MaDuAn, s.TenDuAn, s.TrangThai, s.TinhTrangKH, s.LaNoiBo, s.Den, s.PhanTramDung, s.TienDo,
                               s.GioDaLam, s.Gio7Ngay, s.SoNguoi, s.SoHangMuc, s.HangMucChuaLoai, XemTien = @tien,
                               GiaTri = CASE WHEN @tien = 1 THEN s.GiaTri END, KeHoach = CASE WHEN @tien = 1 THEN s.KeHoach END,
                               ChiPhiThucTe = CASE WHEN @tien = 1 THEN s.ChiPhiThucTe END,
                               ConLai = CASE WHEN @tien = 1 AND s.KeHoach > 0 THEN s.KeHoach - s.ChiPhiThucTe END,
                               TranDinhMuc = CASE WHEN @tien = 1 THEN s.TranDinhMuc END,
                               KeHoachVuotDinhMuc = CAST(CASE WHEN s.TranDinhMuc > 0 AND s.KeHoach > s.TranDinhMuc THEN 1 ELSE 0 END AS BIT),
                               QuyGio = @quy, GioConLai = CASE WHEN @quy > 0 THEN @quy - @daLam END,
                               PhanTramGio = CASE WHEN @quy > 0 THEN CAST(ROUND(@daLam * 100.0 / @quy, 1) AS DECIMAL(9, 1)) END,
                               DenGio = CASE WHEN ISNULL(@quy, 0) <= 0 THEN NULL WHEN @daLam > @quy THEN 'DO' WHEN @daLam >= @quy * 0.8 THEN 'VANG' ELSE 'XANH' END,
                               NguonQuy = (SELECT RNCTu FROM #qg WHERE LaTong = 1), PTBTu = (SELECT PTBTu FROM #qg WHERE LaTong = 1),
                               PTB = CASE WHEN @tien = 1 THEN (SELECT PTB FROM #qg WHERE LaTong = 1) END,
                               RNCChung = (SELECT RNC FROM #qg WHERE LaTong = 1), SuaKT = @iSuaKT,
                               HangMuc = (SELECT q.KhoanLoaiId, q.TenLoai, C = CASE WHEN @tien = 1 THEN q.C END, q.RNC, q.RNCTu, q.QuyGio
                                          FROM #qg q WHERE q.LaTong = 0 ORDER BY q.ThuTu, q.TenLoai FOR JSON PATH),
                               DaNhacHomNay = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC n WHERE n.NguoiTao = N'he-thong:nhacbs-dutru'
                                                 AND n.NgayNhac >= CAST(GETDATE() AS DATE) AND ISJSON(n.NoiDung) = 1 AND JSON_VALUE(n.NoiDung, '$.Khoa') = @khoa) THEN 1 ELSE 0 END AS BIT)
                        FROM #sk s FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
            RETURN;
        END

        -- NHAC
        DECLARE @ma NVARCHAR(255), @ten NVARCHAR(MAX), @ct UNIQUEIDENTIFIER, @tt VARCHAR(20), @gio DECIMAL(18, 2), @cp DECIMAL(19, 0), @nguoiTen NVARCHAR(256);
        SELECT @ma = MaDuAn, @ten = TenDuAn, @ct = NguoiChuTriId, @tt = TrangThai, @gio = GioDaLam, @cp = ChiPhiThucTe FROM #sk;
        IF @tt <> 'CHUADUTRU' THROW 52203, N'Dự án đã có kế hoạch chi phí (hoặc là dự án nội bộ) — không cần nhắc.', 1;
        SELECT @nguoiTen = ISNULL(NULLIF(Ten, N''), UserName) FROM dbo.TAIKHOAN WHERE UserName = @iUserName;
        CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(3000), Url NVARCHAR(1000), MucDo VARCHAR(20), Khoa NVARCHAR(200));
        INSERT #NhacGui (UserId, TieuDe, Nd, Url, MucDo, Khoa)
        SELECT DISTINCT u.Id,
               N'Dự án «' + ISNULL(@ma, N'') + N'» chưa lập kế hoạch chi phí (dự trù)',
               ISNULL(@nguoiTen, @iUserName) + N' nhắc: dự án «' + LEFT(ISNULL(@ten, N''), 300) + N'» chưa có kế hoạch chi phí. Đã ghi '
                 + FORMAT(@gio, 'N1', 'vi-VN') + N' giờ công' + CASE WHEN @cp > 0 THEN N', đã phát sinh chi phí' ELSE N'' END
                 + N' — sẽ tự vào so sánh kế hoạch / thực tế ngay khi lập kế hoạch.',
               N'/KeHoachChiPhi/Index?lap=' + LOWER(CAST(@iDuAnId AS VARCHAR(36))), 'warn', @khoa
        FROM (SELECT @ct Id WHERE @ct IS NOT NULL
              UNION SELECT q.TaiKhoanId FROM dbo.fn_HT_QuyenHieuLuc_Bang(NULL) q
                    WHERE q.ControllerName = 'ketoan_dinhmucchiphicontroller' AND q.Ma & 4 = 4 AND LOWER(q.UserName) <> 'admin') u
        JOIN dbo.TAIKHOAN a ON a.Id = u.Id
        WHERE a.UserName <> ISNULL(@iUserName, N'');
        IF NOT EXISTS (SELECT 1 FROM #NhacGui) THROW 52204, N'Dự án chưa có người chủ trì và chưa ai được giao «Kế toán · Định mức chi phí dự án» — báo admin phân công.', 1;
        DECLARE @kq TABLE (SoChuong INT);
        INSERT @kq EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'dutru', @iLoaiNhac = N'NHAC';
        SELECT (SELECT SoChuong = (SELECT TOP 1 SoChuong FROM @kq), SoNguoiNhan = (SELECT COUNT(DISTINCT UserId) FROM #NhacGui)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh = 'NOIBO_DS'
    BEGIN
        IF @iSuaKT = 0 AND @iMucXem < 1 THROW 52205, N'Cần quyền «Kế toán · Định mức chi phí dự án».', 1;
        ;WITH g AS (SELECT v.DuAnId, SUM(CAST(ISNULL(c.SoGioCong, 0) AS DECIMAL(18, 2))) Gio, MAX(c.NgayHoanThanh) GioCuoi
                    FROM dbo.DUAN_QUANLYCONGVIEC v
                    JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET c ON c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0
                    WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.DuAnId IS NOT NULL GROUP BY v.DuAnId)
        SELECT (SELECT d.Id DuAnId, d.MaDuAn, d.TenDuAn, CAST(ISNULL(q.LaNoiBo, 0) AS BIT) LaNoiBo, q.GhiChu, q.NguoiSua, q.NgaySua,
                       -- «có dự trù» = đã lập kế hoạch chi phí (cùng tiêu chí CHUA_KH / PS_KHONG_KH của sp_DUAN_KHCP_TheoDoi)
                       CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.DuAnId = d.Id AND ISNULL(k.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS BIT) CoDuTru,
                       ISNULL(g.Gio, 0) GioDaLam, g.GioCuoi
                FROM dbo.DUAN_QUANLYDUAN d
                LEFT JOIN g ON g.DuAnId = d.Id
                LEFT JOIN dbo.DUAN_QUANTRI_CO q ON q.DuAnId = d.Id
                WHERE ISNULL(d.IsDeleted, 0) = 0
                ORDER BY CASE WHEN ISNULL(q.LaNoiBo, 0) = 1 THEN 0 ELSE 1 END, ISNULL(g.Gio, 0) DESC, d.MaDuAn
                FOR JSON PATH) Json;
        RETURN;
    END

    IF @iLenh = 'NOIBO_LUU'
    BEGIN
        IF @iSuaKT = 0 THROW 52205, N'Cần quyền Sửa «Kế toán · Định mức chi phí dự án».', 1;
        IF ISJSON(@iDanhSach) = 0 THROW 52206, N'Danh sách không hợp lệ.', 1;
        DECLARE @ds TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, LaNoiBo BIT, GhiChu NVARCHAR(500));
        INSERT @ds SELECT DISTINCT j.DuAnId, ISNULL(j.LaNoiBo, 0), NULLIF(LTRIM(RTRIM(j.GhiChu)), N'')
        FROM OPENJSON(@iDanhSach) WITH (DuAnId UNIQUEIDENTIFIER, LaNoiBo BIT, GhiChu NVARCHAR(500)) j
        JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = j.DuAnId;
        BEGIN TRAN;
            INSERT dbo.DUAN_QUANTRI_CO_LS (DuAnId, Truong, GiaTriCu, GiaTriMoi, NguoiSua)
            SELECT s.DuAnId, 'LaNoiBo', CAST(ISNULL(q.LaNoiBo, 0) AS NVARCHAR(5)), CAST(s.LaNoiBo AS NVARCHAR(5)), @iUserName
            FROM @ds s LEFT JOIN dbo.DUAN_QUANTRI_CO q ON q.DuAnId = s.DuAnId
            WHERE ISNULL(q.LaNoiBo, 0) <> s.LaNoiBo OR ISNULL(q.GhiChu, N'') <> ISNULL(s.GhiChu, N'');
            MERGE dbo.DUAN_QUANTRI_CO t USING @ds s ON t.DuAnId = s.DuAnId
            WHEN MATCHED AND (t.LaNoiBo <> s.LaNoiBo OR ISNULL(t.GhiChu, N'') <> ISNULL(s.GhiChu, N''))
                THEN UPDATE SET LaNoiBo = s.LaNoiBo, GhiChu = s.GhiChu, NguoiSua = @iUserName, NgaySua = GETDATE()
            WHEN NOT MATCHED THEN INSERT (DuAnId, LaNoiBo, GhiChu, NguoiSua) VALUES (s.DuAnId, s.LaNoiBo, s.GhiChu, @iUserName);
        COMMIT;
        SELECT (SELECT SoDong = (SELECT COUNT(*) FROM @ds) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    /* ---------- Đợt 2: bảng đơn giá giờ nội bộ theo cấp bậc (chỉ kế hoạch / dự báo) ---------- */
    IF @iLenh = 'CAPBAC_DS'
    BEGIN
        IF @tien = 0 THROW 52205, N'Cần quyền «Kế toán · Định mức chi phí dự án».', 1;
        SELECT (SELECT CapBac = (SELECT d.CapBacId Id, d.Ma, d.Ten, d.Nguon, d.MacDinh, d.ThuTu, d.DonGiaNhap, d.DonGiaBangLuong, d.SoNguoiBangLuong,
                                        d.DonGia, d.DonGiaTu, d.SoChucVu, d.BinhQuanCongTy
                                 FROM dbo.fn_DUAN_DonGiaCapBac() d ORDER BY d.ThuTu, d.Ten FOR JSON PATH),
                       ChucVu = (SELECT c.Id, c.TenChucVu Ten, m.CapBacId,
                                        SoNguoi = (SELECT COUNT(*) FROM dbo.THONGTINNHANSU n WHERE n.ChucVuId = c.Id AND ISNULL(n.IsDeleted, 0) = 0)
                                 FROM dbo.DM_CHUCVU c LEFT JOIN dbo.DUAN_DONGIA_CAPBAC_CV m ON m.ChucVuId = c.Id
                                 WHERE ISNULL(c.IsDeleted, 0) = 0
                                 ORDER BY (SELECT COUNT(*) FROM dbo.THONGTINNHANSU n WHERE n.ChucVuId = c.Id AND ISNULL(n.IsDeleted, 0) = 0) DESC, c.TenChucVu FOR JSON PATH),
                       SuaKT = @iSuaKT
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh = 'CAPBAC_LUU'
    BEGIN
        IF @iSuaKT = 0 THROW 52205, N'Cần quyền Sửa «Kế toán · Định mức chi phí dự án».', 1;
        IF ISJSON(@iDanhSach) = 0 THROW 52206, N'Dữ liệu không hợp lệ.', 1;
        DECLARE @cb TABLE (Id UNIQUEIDENTIFIER, Ma VARCHAR(30), Ten NVARCHAR(200), Nguon VARCHAR(20), DonGiaGio DECIMAL(18, 0), MacDinh BIT, ThuTu INT, Xoa BIT);
        INSERT @cb SELECT ISNULL(j.Id, NEWID()), UPPER(LTRIM(RTRIM(j.Ma))), LTRIM(RTRIM(j.Ten)), ISNULL(NULLIF(j.Nguon, ''), 'BANGLUONG'),
                          CASE WHEN j.DonGiaGio > 0 THEN j.DonGiaGio END, ISNULL(j.MacDinh, 0), ISNULL(j.ThuTu, 0), ISNULL(j.Xoa, 0)
        FROM OPENJSON(@iDanhSach, '$.CapBac') WITH (Id UNIQUEIDENTIFIER, Ma VARCHAR(30), Ten NVARCHAR(200), Nguon VARCHAR(20), DonGiaGio DECIMAL(18, 0), MacDinh BIT, ThuTu INT, Xoa BIT) j;
        IF EXISTS (SELECT 1 FROM @cb WHERE Xoa = 0 AND (ISNULL(Ma, '') = '' OR ISNULL(Ten, N'') = N'')) THROW 52207, N'Mỗi cấp bậc cần mã và tên.', 1;
        IF EXISTS (SELECT 1 FROM @cb WHERE Xoa = 0 AND Nguon NOT IN ('NHAP', 'BANGLUONG')) THROW 52207, N'Nguồn đơn giá không hợp lệ.', 1;
        IF EXISTS (SELECT 1 FROM @cb WHERE Xoa = 0 AND Nguon = 'NHAP' AND DonGiaGio IS NULL) THROW 52207, N'Cấp bậc «nhập tay» cần đơn giá giờ.', 1;
        IF EXISTS (SELECT Ma FROM (SELECT Ma FROM @cb WHERE Xoa = 0 UNION ALL SELECT c.Ma FROM dbo.DUAN_DONGIA_CAPBAC c WHERE c.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM @cb x WHERE x.Id = c.Id)) m GROUP BY Ma HAVING COUNT(*) > 1)
            THROW 52207, N'Mã cấp bậc bị trùng.', 1;
        DECLARE @cv TABLE (ChucVuId UNIQUEIDENTIFIER PRIMARY KEY, CapBacId UNIQUEIDENTIFIER);
        INSERT @cv SELECT DISTINCT j.ChucVuId, j.CapBacId FROM OPENJSON(@iDanhSach, '$.ChucVu') WITH (ChucVuId UNIQUEIDENTIFIER, CapBacId UNIQUEIDENTIFIER) j
        JOIN dbo.DM_CHUCVU c ON c.Id = j.ChucVuId;
        BEGIN TRAN;
            INSERT dbo.DUAN_DONGIA_CAPBAC_LS (Loai, DoiTuongId, Truong, GiaTriCu, GiaTriMoi, NguoiSua)
            SELECT 'CAPBAC', s.Id, 'CapBac',
                   (SELECT c.Ma, c.Ten, c.Nguon, c.DonGiaGio, c.MacDinh, c.IsDeleted FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   (SELECT s.Ma, s.Ten, s.Nguon, s.DonGiaGio, s.MacDinh, IsDeleted = s.Xoa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @iUserName
            FROM @cb s LEFT JOIN dbo.DUAN_DONGIA_CAPBAC c ON c.Id = s.Id
            WHERE c.Id IS NULL OR c.Ma <> s.Ma OR c.Ten <> s.Ten OR c.Nguon <> s.Nguon OR ISNULL(c.DonGiaGio, -1) <> ISNULL(s.DonGiaGio, -1) OR c.MacDinh <> s.MacDinh OR c.IsDeleted <> s.Xoa;
            MERGE dbo.DUAN_DONGIA_CAPBAC t USING @cb s ON t.Id = s.Id
            WHEN MATCHED THEN UPDATE SET Ma = s.Ma, Ten = s.Ten, Nguon = s.Nguon, DonGiaGio = s.DonGiaGio, MacDinh = s.MacDinh, ThuTu = s.ThuTu,
                                         IsDeleted = s.Xoa, NguoiSua = @iUserName, NgaySua = GETDATE()
            WHEN NOT MATCHED AND s.Xoa = 0 THEN INSERT (Id, Ma, Ten, Nguon, DonGiaGio, MacDinh, ThuTu, NguoiSua) VALUES (s.Id, s.Ma, s.Ten, s.Nguon, s.DonGiaGio, s.MacDinh, s.ThuTu, @iUserName);
            -- một cấp mặc định
            IF (SELECT COUNT(*) FROM dbo.DUAN_DONGIA_CAPBAC WHERE IsDeleted = 0 AND MacDinh = 1) > 1
                UPDATE dbo.DUAN_DONGIA_CAPBAC SET MacDinh = 0
                WHERE IsDeleted = 0 AND MacDinh = 1 AND Id <> (SELECT TOP 1 Id FROM dbo.DUAN_DONGIA_CAPBAC WHERE IsDeleted = 0 AND MacDinh = 1 ORDER BY NgaySua DESC, ThuTu);
            INSERT dbo.DUAN_DONGIA_CAPBAC_LS (Loai, DoiTuongId, Truong, GiaTriCu, GiaTriMoi, NguoiSua)
            SELECT 'CHUCVU', s.ChucVuId, 'CapBacId', CAST(m.CapBacId AS NVARCHAR(36)), CAST(s.CapBacId AS NVARCHAR(36)), @iUserName
            FROM @cv s LEFT JOIN dbo.DUAN_DONGIA_CAPBAC_CV m ON m.ChucVuId = s.ChucVuId
            WHERE ISNULL(CAST(m.CapBacId AS VARCHAR(36)), '') <> ISNULL(CAST(s.CapBacId AS VARCHAR(36)), '');
            DELETE m FROM dbo.DUAN_DONGIA_CAPBAC_CV m JOIN @cv s ON s.ChucVuId = m.ChucVuId WHERE s.CapBacId IS NULL;
            MERGE dbo.DUAN_DONGIA_CAPBAC_CV t USING (SELECT * FROM @cv WHERE CapBacId IS NOT NULL) s ON t.ChucVuId = s.ChucVuId
            WHEN MATCHED AND t.CapBacId <> s.CapBacId THEN UPDATE SET CapBacId = s.CapBacId, NguoiSua = @iUserName, NgaySua = GETDATE()
            WHEN NOT MATCHED THEN INSERT (ChucVuId, CapBacId, NguoiSua) VALUES (s.ChucVuId, s.CapBacId, @iUserName);
            DELETE m FROM dbo.DUAN_DONGIA_CAPBAC_CV m JOIN dbo.DUAN_DONGIA_CAPBAC c ON c.Id = m.CapBacId WHERE c.IsDeleted = 1;
        COMMIT;
        SELECT (SELECT SoCapBac = (SELECT COUNT(*) FROM @cb), SoChucVu = (SELECT COUNT(*) FROM @cv) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    /* ---------- Đợt 2: tỷ trọng nhân công trực tiếp R_NC (tầng 1 theo loại dự án · tầng 2 theo hạng mục dự án) ---------- */
    IF @iLenh = 'RNC_DS'
    BEGIN
        IF @tien = 0 THROW 52205, N'Cần quyền «Kế toán · Định mức chi phí dự án».', 1;
        SELECT (SELECT Loai = (SELECT x.LoaiDuAnId, x.Ma, x.Ten, x.TyLeDinhMuc, n.TyLeNhanCong
                               FROM (SELECT CAST('00000000-0000-0000-0000-000000000000' AS UNIQUEIDENTIFIER) LoaiDuAnId, '' Ma, N'Mặc định chung (khi loại chưa đặt)' Ten,
                                            CAST(NULL AS FLOAT) TyLeDinhMuc, 0 Th
                                     UNION ALL
                                     SELECT d.Id, d.Ma, d.TenGoi, y.TyLe, 1 FROM dbo.DM_LOAIDUAN d LEFT JOIN dbo.DUAN_KHOAN_TYLE y ON y.LoaiDuAnId = d.Id
                                     WHERE ISNULL(d.IsDeleted, 0) = 0) x
                               LEFT JOIN dbo.DUAN_KHOAN_TYLE_NC n ON n.LoaiDuAnId = x.LoaiDuAnId
                               ORDER BY x.Th, x.Ma FOR JSON PATH, INCLUDE_NULL_VALUES),
                       SuaKT = @iSuaKT
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh = 'RNC_LUU'
    BEGIN
        IF @iSuaKT = 0 THROW 52205, N'Cần quyền Sửa «Kế toán · Định mức chi phí dự án».', 1;
        IF ISJSON(@iDanhSach) = 0 THROW 52206, N'Dữ liệu không hợp lệ.', 1;
        DECLARE @rl TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, TyLe DECIMAL(5, 2), LaHangMuc BIT, DuAnId UNIQUEIDENTIFIER);
        INSERT @rl SELECT j.LoaiDuAnId, j.TyLeNhanCong, 0, NULL FROM OPENJSON(@iDanhSach, '$.Loai') WITH (LoaiDuAnId UNIQUEIDENTIFIER, TyLeNhanCong DECIMAL(5, 2)) j
        WHERE j.LoaiDuAnId = '00000000-0000-0000-0000-000000000000' OR EXISTS (SELECT 1 FROM dbo.DM_LOAIDUAN d WHERE d.Id = j.LoaiDuAnId);
        INSERT @rl SELECT j.KhoanLoaiId, j.TyLeNhanCong, 1, l.DuAnId FROM OPENJSON(@iDanhSach, '$.HangMuc') WITH (KhoanLoaiId UNIQUEIDENTIFIER, TyLeNhanCong DECIMAL(5, 2)) j
        JOIN dbo.DUAN_KHOAN_LOAI l ON l.Id = j.KhoanLoaiId AND l.IsDeleted = 0;
        IF EXISTS (SELECT 1 FROM @rl WHERE TyLe < 0 OR TyLe > 100) THROW 52207, N'Tỷ trọng nhân công phải từ 0 đến 100%.', 1;
        BEGIN TRAN;
            INSERT dbo.DUAN_DONGIA_CAPBAC_LS (Loai, DoiTuongId, DuAnId, Truong, GiaTriCu, GiaTriMoi, NguoiSua)
            SELECT CASE r.LaHangMuc WHEN 1 THEN 'RNC_HANGMUC' ELSE 'RNC_LOAI' END, r.Id, r.DuAnId, 'TyLeNhanCong',
                   CAST(COALESCE(a.TyLeNhanCong, b.TyLeNhanCong) AS NVARCHAR(20)), CAST(r.TyLe AS NVARCHAR(20)), @iUserName
            FROM @rl r
            LEFT JOIN dbo.DUAN_KHOAN_TYLE_NC a ON r.LaHangMuc = 0 AND a.LoaiDuAnId = r.Id
            LEFT JOIN dbo.DUAN_KHOAN_LOAI_NC b ON r.LaHangMuc = 1 AND b.KhoanLoaiId = r.Id
            WHERE ISNULL(COALESCE(a.TyLeNhanCong, b.TyLeNhanCong), -1) <> ISNULL(r.TyLe, -1);
            DELETE a FROM dbo.DUAN_KHOAN_TYLE_NC a JOIN @rl r ON r.LaHangMuc = 0 AND r.Id = a.LoaiDuAnId WHERE r.TyLe IS NULL;
            DELETE b FROM dbo.DUAN_KHOAN_LOAI_NC b JOIN @rl r ON r.LaHangMuc = 1 AND r.Id = b.KhoanLoaiId WHERE r.TyLe IS NULL;
            MERGE dbo.DUAN_KHOAN_TYLE_NC t USING (SELECT * FROM @rl WHERE LaHangMuc = 0 AND TyLe IS NOT NULL) s ON t.LoaiDuAnId = s.Id
            WHEN MATCHED AND t.TyLeNhanCong <> s.TyLe THEN UPDATE SET TyLeNhanCong = s.TyLe, NguoiSua = @iUserName, NgaySua = GETDATE()
            WHEN NOT MATCHED THEN INSERT (LoaiDuAnId, TyLeNhanCong, NguoiSua) VALUES (s.Id, s.TyLe, @iUserName);
            MERGE dbo.DUAN_KHOAN_LOAI_NC t USING (SELECT * FROM @rl WHERE LaHangMuc = 1 AND TyLe IS NOT NULL) s ON t.KhoanLoaiId = s.Id
            WHEN MATCHED AND t.TyLeNhanCong <> s.TyLe THEN UPDATE SET TyLeNhanCong = s.TyLe, NguoiSua = @iUserName, NgaySua = GETDATE()
            WHEN NOT MATCHED THEN INSERT (KhoanLoaiId, TyLeNhanCong, NguoiSua) VALUES (s.Id, s.TyLe, @iUserName);
        COMMIT;
        SELECT (SELECT SoDong = (SELECT COUNT(*) FROM @rl) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    ;THROW 52200, N'Lệnh không hợp lệ.', 1;
END
GO
