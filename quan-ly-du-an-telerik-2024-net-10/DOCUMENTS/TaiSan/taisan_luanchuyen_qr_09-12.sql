/* =====================================================================================================
   -- ĐÃ CHẠY: DEV 09/12/2026 ✓ · PROD 09/12/2026 ✓ (md5 OBJECT_DEFINITION khớp DEV; backfill 251 TS, QrToken 251/251 duy nhất, 167 DANGDUNG + 84 TRONGKHO)
   TÀI SẢN LUÂN CHUYỂN + QR MOBILE (09/12/2026) — nâng cấp module Quản lý tài sản 360°
   Mục tiêu: tài sản luân chuyển liên tục qua nhiều dự án/địa điểm; lấy QUÉT QR điện thoại làm trung tâm
             để điều chuyển – xác nhận bàn giao – kiểm kê từ xa; chặn đóng dự án khi còn tài sản gắn dự án.
   KẾ THỪA bảng cũ (THONGTINTAISAN, TS_TAISAN_SUDUNG, THONGTINTAISAN_LICHSUSUDUNG, TS_TAISAN_XACNHAN) —
           KHÔNG dựng bảng English song song; SP mới ghi SONG SONG vào bảng cũ để màn 360° cũ vẫn chạy.
   Đối tượng MỚI:
     - THONGTINTAISAN + 6 cột trạng thái hiện tại: QrToken, TrangThaiLC, ViTriHienTaiLoai, DuAnHienTaiId,
       NguoiGiuHienTaiId, NgayThuHoiDuKien (denormalized — SP luân chuyển cập nhật; fn_TS_QL_Bang vẫn là nguồn đối chiếu).
     - Bảng TS_LUANCHUYEN (điều chuyển + bàn giao vị trí/dự án, có xác nhận 2 bước).
     - Bảng TS_KIEMKE_DOT (đợt kiểm kê) + TS_TAISAN_XACNHAN thêm DotKiemKeId, AnhUrl, QuetThat.
     - fn_TS_ConTaiSanDuAn (guard đóng dự án), fn_TS_TheoMa (tra tài sản theo MaTaiSan/QrToken).
     - sp_TS_LUANCHUYEN (cổng JSON: scan-ngucanh, xuat-duan, nhan-duan, chuyen-thang, tra-kho, bao-hong,
       kiemke-dot-ds, kiemke-dot-luu, kiemke-ghi, canhbao).  (routes ql-doc/ql-toi dùng chung — xem ThongTinTaiSanController.QuanLy.cs)
   Vòng đời (TrangThaiLC): TRONGKHO=InStock · DANGCHUYEN=InTransit · DANGDUNG=InUse · BAOTRI=Maintenance · THANHLY=Disposed.
   Quyền: dùng quyền màn «Thông tin tài sản» (fn_TS_LaQuanLyTS) — KHÔNG tạo quyền mới; người giữ / PIC / người quản lý
          được giao chỉ thao tác trên tài sản của mình (SP tự kiểm).
   Chạy: DEV 09/12/2026 trước (QUANLYDUAN_2024_DEV) → kiểm md5 → PROD khi chủ dự án nói «chạy PROD». Idempotent.
   Phục hồi: cuối tệp.
   ===================================================================================================== */
SET NOCOUNT ON;
GO

/* ---------- 1. THÊM CỘT TRẠNG THÁI HIỆN TẠI VÀO THONGTINTAISAN ---------- */
IF COL_LENGTH('dbo.THONGTINTAISAN', 'QrToken') IS NULL
    ALTER TABLE dbo.THONGTINTAISAN ADD QrToken VARCHAR(32) NULL;
GO
IF COL_LENGTH('dbo.THONGTINTAISAN', 'TrangThaiLC') IS NULL
    ALTER TABLE dbo.THONGTINTAISAN ADD TrangThaiLC VARCHAR(12) NULL;   -- TRONGKHO·DANGCHUYEN·DANGDUNG·BAOTRI·THANHLY
GO
IF COL_LENGTH('dbo.THONGTINTAISAN', 'ViTriHienTaiLoai') IS NULL
    ALTER TABLE dbo.THONGTINTAISAN ADD ViTriHienTaiLoai VARCHAR(8) NULL; -- KHO·DUAN
GO
IF COL_LENGTH('dbo.THONGTINTAISAN', 'DuAnHienTaiId') IS NULL
    ALTER TABLE dbo.THONGTINTAISAN ADD DuAnHienTaiId UNIQUEIDENTIFIER NULL;
GO
IF COL_LENGTH('dbo.THONGTINTAISAN', 'NguoiGiuHienTaiId') IS NULL
    ALTER TABLE dbo.THONGTINTAISAN ADD NguoiGiuHienTaiId UNIQUEIDENTIFIER NULL; -- THONGTINNHANSU.Id
GO
IF COL_LENGTH('dbo.THONGTINTAISAN', 'NgayThuHoiDuKien') IS NULL
    ALTER TABLE dbo.THONGTINTAISAN ADD NgayThuHoiDuKien DATE NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_THONGTINTAISAN_QrToken' AND object_id = OBJECT_ID('dbo.THONGTINTAISAN'))
    CREATE UNIQUE INDEX IX_THONGTINTAISAN_QrToken ON dbo.THONGTINTAISAN (QrToken) WHERE QrToken IS NOT NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_THONGTINTAISAN_DuAnHienTai' AND object_id = OBJECT_ID('dbo.THONGTINTAISAN'))
    CREATE INDEX IX_THONGTINTAISAN_DuAnHienTai ON dbo.THONGTINTAISAN (DuAnHienTaiId) INCLUDE (TrangThaiLC) WHERE DuAnHienTaiId IS NOT NULL;
GO

/* ---------- 2. BẢNG TS_LUANCHUYEN (điều chuyển có xác nhận 2 bước) ---------- */
IF OBJECT_ID('dbo.TS_LUANCHUYEN') IS NULL
CREATE TABLE dbo.TS_LUANCHUYEN (
    Id               UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_TS_LUANCHUYEN PRIMARY KEY CONSTRAINT DF_TS_LUANCHUYEN_Id DEFAULT NEWID(),
    TaiSanId         UNIQUEIDENTIFIER NOT NULL,
    LoaiLC           VARCHAR(12) NOT NULL,                 -- XUATKHO·CHUYENDUAN·TRAKHO·NHANDUNG·BAOHONG
    TuLoai           VARCHAR(8) NULL,                      -- KHO·DUAN  (vị trí nguồn)
    TuDuAnId         UNIQUEIDENTIFIER NULL,
    TuNguoiId        UNIQUEIDENTIFIER NULL,                -- THONGTINNHANSU.Id (người giữ cũ)
    DenLoai          VARCHAR(8) NULL,                      -- KHO·DUAN  (vị trí đích)
    DenDuAnId        UNIQUEIDENTIFIER NULL,
    DenNguoiId       UNIQUEIDENTIFIER NULL,                -- Site PIC / người nhận
    NgayThuHoiDuKien DATE NULL,
    TrangThai        VARCHAR(12) NOT NULL CONSTRAINT DF_TS_LUANCHUYEN_TT DEFAULT 'CHO_XACNHAN',  -- CHO_XACNHAN·HOANTAT·HUY
    GhiChuBanGiao    NVARCHAR(1000) NULL,
    Lat              DECIMAL(10,6) NULL,
    Lon              DECIMAL(10,6) NULL,
    AnhUrl           NVARCHAR(500) NULL,
    NguoiTaoId       UNIQUEIDENTIFIER NULL,
    NguoiTao         VARCHAR(100) NULL,
    NgayTao          DATETIME NOT NULL CONSTRAINT DF_TS_LUANCHUYEN_NgayTao DEFAULT GETDATE(),
    NguoiXacNhanId   UNIQUEIDENTIFIER NULL,
    NguoiXacNhan     VARCHAR(100) NULL,
    NgayXacNhan      DATETIME NULL);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TS_LUANCHUYEN_TaiSan')
    CREATE INDEX IX_TS_LUANCHUYEN_TaiSan ON dbo.TS_LUANCHUYEN (TaiSanId, NgayTao DESC) INCLUDE (TrangThai, LoaiLC);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TS_LUANCHUYEN_Cho')
    CREATE INDEX IX_TS_LUANCHUYEN_Cho ON dbo.TS_LUANCHUYEN (TrangThai, NgayTao) WHERE TrangThai = 'CHO_XACNHAN';
GO

/* ---------- 3. BẢNG TS_KIEMKE_DOT + mở rộng TS_TAISAN_XACNHAN ---------- */
IF OBJECT_ID('dbo.TS_KIEMKE_DOT') IS NULL
CREATE TABLE dbo.TS_KIEMKE_DOT (
    Id         UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_TS_KIEMKE_DOT PRIMARY KEY CONSTRAINT DF_TS_KIEMKE_DOT_Id DEFAULT NEWID(),
    Ten        NVARCHAR(300) NOT NULL,
    PhamVi     VARCHAR(10) NOT NULL CONSTRAINT DF_TS_KIEMKE_DOT_PV DEFAULT 'TATCA',  -- TATCA·DUAN·KHO·PHONGBAN
    PhamViId   UNIQUEIDENTIFIER NULL,
    TuNgay     DATE NULL,
    DenNgay    DATE NULL,
    TrangThai  VARCHAR(6) NOT NULL CONSTRAINT DF_TS_KIEMKE_DOT_TT DEFAULT 'MO',       -- MO·DONG
    NguoiTao   VARCHAR(100) NULL,
    NgayTao    DATETIME NOT NULL CONSTRAINT DF_TS_KIEMKE_DOT_NgayTao DEFAULT GETDATE(),
    NguoiSua   VARCHAR(100) NULL,
    NgaySua    DATETIME NULL);
GO
IF COL_LENGTH('dbo.TS_TAISAN_XACNHAN', 'DotKiemKeId') IS NULL
    ALTER TABLE dbo.TS_TAISAN_XACNHAN ADD DotKiemKeId UNIQUEIDENTIFIER NULL;
GO
IF COL_LENGTH('dbo.TS_TAISAN_XACNHAN', 'AnhUrl') IS NULL
    ALTER TABLE dbo.TS_TAISAN_XACNHAN ADD AnhUrl NVARCHAR(500) NULL;
GO
IF COL_LENGTH('dbo.TS_TAISAN_XACNHAN', 'QuetThat') IS NULL
    ALTER TABLE dbo.TS_TAISAN_XACNHAN ADD QuetThat BIT NULL;  -- 1 = đã quét QR vật lý (kiểm kê chống gian lận)
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TS_TAISAN_XACNHAN_Dot' AND object_id = OBJECT_ID('dbo.TS_TAISAN_XACNHAN'))
    CREATE INDEX IX_TS_TAISAN_XACNHAN_Dot ON dbo.TS_TAISAN_XACNHAN (DotKiemKeId, TaiSanId) WHERE DotKiemKeId IS NOT NULL;
GO

/* ---------- 4. HÀM TRA CỨU + GUARD ---------- */
/* Tra tài sản theo MaTaiSan hoặc QrToken (dùng cho trang quét công khai) */
CREATE OR ALTER FUNCTION dbo.fn_TS_TheoMa (@Ma NVARCHAR(100), @Token VARCHAR(32))
RETURNS TABLE
AS RETURN
    SELECT TOP 1 t.Id
    FROM dbo.THONGTINTAISAN t
    WHERE t.IsDeleted = 0
      AND ( (@Token IS NOT NULL AND t.QrToken = @Token)
         OR (@Ma IS NOT NULL AND t.MaTaiSan = @Ma) )
    ORDER BY CASE WHEN @Token IS NOT NULL AND t.QrToken = @Token THEN 0 ELSE 1 END;
GO
/* Guard đóng dự án: số tài sản đang gắn dự án (DuAnHienTaiId) chưa thanh lý */
CREATE OR ALTER FUNCTION dbo.fn_TS_ConTaiSanDuAn (@DuAnId UNIQUEIDENTIFIER)
RETURNS INT
AS
BEGIN
    DECLARE @n INT = (SELECT COUNT(*) FROM dbo.THONGTINTAISAN
                      WHERE IsDeleted = 0 AND DuAnHienTaiId = @DuAnId AND ISNULL(TrangThaiLC, '') <> 'THANHLY');
    RETURN ISNULL(@n, 0);
END
GO
/* Guard cho service QUANLYDUAN.Update (trả So + DanhSach tối đa 20 tài sản) */
CREATE OR ALTER PROCEDURE dbo.sp_TS_DuAn_ChanDong @iDuAnId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    SELECT So = dbo.fn_TS_ConTaiSanDuAn(@iDuAnId),
           DanhSach = (SELECT STRING_AGG(x.Ten, N'; ') FROM
                        (SELECT TOP 20 CONCAT(ISNULL(MaTaiSan + N' · ', N''), TenTaiSan) Ten
                         FROM dbo.THONGTINTAISAN
                         WHERE IsDeleted = 0 AND DuAnHienTaiId = @iDuAnId AND ISNULL(TrangThaiLC, '') <> 'THANHLY'
                         ORDER BY MaTaiSan) x);
END
GO

/* ---------- 5. BACKFILL 1 LẦN (idempotent — chỉ ghi khi cột đang trống) ---------- */
-- 5a) QrToken: sinh token tĩnh cho mọi tài sản chưa có (16 ký tự hex, không đoán được)
UPDATE dbo.THONGTINTAISAN
   SET QrToken = LOWER(REPLACE(CONVERT(VARCHAR(36), NEWID()), '-', ''))
 WHERE IsDeleted = 0 AND (QrToken IS NULL OR QrToken = '');
GO
UPDATE dbo.THONGTINTAISAN SET QrToken = LEFT(QrToken, 16) WHERE LEN(QrToken) > 16;
GO
-- 5b) Trạng thái hiện tại suy từ dữ liệu cũ (chỉ khi TrangThaiLC còn trống).
--     Vòng đời = CUSTODY (đang ở đâu / ai giữ), KHÔNG lẫn tình trạng kỹ thuật (TrangThaiId).
--     BAOTRI chỉ khi có phiếu bảo trì ĐANG MỞ; THANHLY không tự suy (đặt về sau qua thao tác) để an toàn PROD.
;WITH h AS (
    SELECT t.Id,
           sd.NguoiSuDungId,
           da.DuAnId,
           CASE WHEN EXISTS (SELECT 1 FROM dbo.TS_BAOTRI_PHIEU p
                             WHERE p.TaiSanId = t.Id AND p.IsDeleted = 0 AND p.TrangThai IN (0, 1)) THEN 1 ELSE 0 END DangBaoTri
    FROM dbo.THONGTINTAISAN t
    OUTER APPLY (SELECT TOP 1 s.NguoiSuDungId FROM dbo.TS_TAISAN_SUDUNG s
                 WHERE s.TaiSanId = t.Id AND s.TrangThai = 1 ORDER BY s.NgayXacNhan DESC, s.NgayGiao DESC) sd
    OUTER APPLY (SELECT TOP 1 l.DuAnId FROM dbo.THONGTINTAISAN_LICHSUSUDUNG l
                 WHERE l.TaiSanId = t.Id AND l.DuAnId IS NOT NULL ORDER BY l.NgayApDung DESC) da
    WHERE t.IsDeleted = 0
)
UPDATE t
   SET t.TrangThaiLC      = CASE WHEN h.DangBaoTri = 1 THEN 'BAOTRI'
                                 WHEN h.DuAnId IS NOT NULL OR h.NguoiSuDungId IS NOT NULL THEN 'DANGDUNG'
                                 ELSE 'TRONGKHO' END,
       t.DuAnHienTaiId    = h.DuAnId,
       t.ViTriHienTaiLoai = CASE WHEN h.DuAnId IS NOT NULL THEN 'DUAN' ELSE 'KHO' END,
       t.NguoiGiuHienTaiId= COALESCE(h.NguoiSuDungId, t.NguoiQuanLyId)
  FROM dbo.THONGTINTAISAN t JOIN h ON h.Id = t.Id
 WHERE t.TrangThaiLC IS NULL;
GO
PRINT 'Schema + guard + backfill TS luân chuyển: xong.';
GO

/* ------------------------------- PHỤC HỒI (bỏ chú thích khi cần gỡ) -------------------------------
DROP PROCEDURE IF EXISTS dbo.sp_TS_DuAn_ChanDong;
DROP FUNCTION IF EXISTS dbo.fn_TS_ConTaiSanDuAn, dbo.fn_TS_TheoMa;
DROP TABLE IF EXISTS dbo.TS_LUANCHUYEN;        -- mất lịch sử điều chuyển mới
DROP TABLE IF EXISTS dbo.TS_KIEMKE_DOT;
ALTER TABLE dbo.TS_TAISAN_XACNHAN DROP COLUMN DotKiemKeId, AnhUrl, QuetThat;
DROP INDEX IF EXISTS IX_THONGTINTAISAN_QrToken ON dbo.THONGTINTAISAN;
DROP INDEX IF EXISTS IX_THONGTINTAISAN_DuAnHienTai ON dbo.THONGTINTAISAN;
ALTER TABLE dbo.THONGTINTAISAN DROP COLUMN QrToken, TrangThaiLC, ViTriHienTaiLoai, DuAnHienTaiId, NguoiGiuHienTaiId, NgayThuHoiDuKien;
--------------------------------------------------------------------------------------------------------- */
