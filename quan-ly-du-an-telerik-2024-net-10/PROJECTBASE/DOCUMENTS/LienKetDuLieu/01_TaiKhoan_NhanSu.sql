-- =====================================================================
-- 01_TaiKhoan_NhanSu.sql — NỐI CỨNG TÀI KHOẢN (TAIKHOAN) ↔ HỒ SƠ NHÂN SỰ (THONGTINNHANSU)
-- Vấn đề (PROD 29/11/2026): hai bảng KHÔNG có cột khóa nối; V_TAIKHOAN_NHANSU ghép bằng chữ MaNhanSu = MaNV
--   → chỉ 68/114 tài khoản ghép được; 29/61 người đang được giao việc không nối được sang lương/chấm công/tài sản.
-- Sửa: thêm TAIKHOAN.NhanSuId (FK → THONGTINNHANSU) + cột ghi nguồn ghép; điền tự động theo thứ tự
--   1) MaNV = MaNhanSu  2) Email  3) Số điện thoại  4) Họ tên — CHỈ khi khớp DUY NHẤT (chạy thử: 68 + 17 + 5 = 90/114).
--   Bước 3–4 nên được người quản trị xác nhận (cột NhanSuGhepTheo cho biết cách ghép).
-- View V_TAIKHOAN_NHANSU ưu tiên NhanSuId, tạm giữ cách ghép cũ cho tài khoản chưa nối → không làm hỏng màn hình hiện có.
-- CHƯA chạy trên PROD (chờ duyệt). Có bảng sao lưu trước khi sửa.
-- =====================================================================
SET XACT_ABORT ON;
BEGIN TRAN;

IF OBJECT_ID('dbo._BK_TAIKHOAN_20261129') IS NULL
    SELECT Id, MaNV, Email, SoDienThoai INTO dbo._BK_TAIKHOAN_20261129 FROM dbo.TAIKHOAN;

IF COL_LENGTH('dbo.TAIKHOAN','NhanSuId') IS NULL
    ALTER TABLE dbo.TAIKHOAN ADD NhanSuId uniqueidentifier NULL, NhanSuGhepTheo varchar(20) NULL;
COMMIT;
GO
SET XACT_ABORT ON;
BEGIN TRAN;
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_TAIKHOAN_NhanSuId')
    ALTER TABLE dbo.TAIKHOAN WITH CHECK ADD CONSTRAINT FK_TAIKHOAN_NhanSuId FOREIGN KEY (NhanSuId) REFERENCES dbo.THONGTINNHANSU(Id);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UX_TAIKHOAN_NhanSuId')
    CREATE UNIQUE INDEX UX_TAIKHOAN_NhanSuId ON dbo.TAIKHOAN(NhanSuId) WHERE NhanSuId IS NOT NULL;

;WITH NS AS (SELECT Id, MaNhanSu, Email, SoDienThoai, HoTen FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted,0)=0)
UPDATE t SET NhanSuId = n.Id, NhanSuGhepTheo = 'MaNV'
FROM dbo.TAIKHOAN t JOIN NS n ON LTRIM(RTRIM(n.MaNhanSu)) = LTRIM(RTRIM(t.MaNV))
WHERE t.NhanSuId IS NULL AND ISNULL(t.MaNV,'') <> '' AND ISNULL(t.IsDeleted,0)=0
  AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN k WHERE k.NhanSuId = n.Id)
  -- một hồ sơ chỉ gán cho MỘT tài khoản (tránh vi phạm chỉ mục duy nhất khi 2 tài khoản trùng MaNV)
  AND (SELECT COUNT(*) FROM dbo.TAIKHOAN k2 WHERE ISNULL(k2.IsDeleted,0)=0 AND LTRIM(RTRIM(k2.MaNV)) = LTRIM(RTRIM(t.MaNV))) = 1
  AND (SELECT COUNT(*) FROM dbo.THONGTINNHANSU n2 WHERE ISNULL(n2.IsDeleted,0)=0 AND LTRIM(RTRIM(n2.MaNhanSu)) = LTRIM(RTRIM(t.MaNV))) = 1;

;WITH M AS (SELECT t.Id TK, MIN(CONVERT(varchar(36), n.Id)) NS FROM dbo.TAIKHOAN t
    JOIN dbo.THONGTINNHANSU n ON ISNULL(n.IsDeleted,0)=0 AND LOWER(LTRIM(RTRIM(n.Email))) = LOWER(LTRIM(RTRIM(t.Email)))
    WHERE t.NhanSuId IS NULL AND ISNULL(t.Email,'') <> '' AND ISNULL(t.IsDeleted,0)=0 GROUP BY t.Id HAVING COUNT(*)=1),
     M1 AS (SELECT * FROM M WHERE NS IN (SELECT NS FROM M GROUP BY NS HAVING COUNT(*)=1))  -- khớp duy nhất CẢ HAI phía
UPDATE t SET NhanSuId = CONVERT(uniqueidentifier, M1.NS), NhanSuGhepTheo = 'Email'
FROM dbo.TAIKHOAN t JOIN M1 ON M1.TK = t.Id WHERE NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN k WHERE k.NhanSuId = CONVERT(uniqueidentifier, M1.NS));

;WITH M AS (SELECT t.Id TK, MIN(CONVERT(varchar(36), n.Id)) NS FROM dbo.TAIKHOAN t
    JOIN dbo.THONGTINNHANSU n ON ISNULL(n.IsDeleted,0)=0 AND REPLACE(REPLACE(n.SoDienThoai,' ',''),'.','') = REPLACE(REPLACE(t.SoDienThoai,' ',''),'.','')
    WHERE t.NhanSuId IS NULL AND LEN(ISNULL(t.SoDienThoai,'')) >= 9 AND ISNULL(t.IsDeleted,0)=0 GROUP BY t.Id HAVING COUNT(*)=1),
     M1 AS (SELECT * FROM M WHERE NS IN (SELECT NS FROM M GROUP BY NS HAVING COUNT(*)=1))  -- khớp duy nhất CẢ HAI phía
UPDATE t SET NhanSuId = CONVERT(uniqueidentifier, M1.NS), NhanSuGhepTheo = 'SoDienThoai'
FROM dbo.TAIKHOAN t JOIN M1 ON M1.TK = t.Id WHERE NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN k WHERE k.NhanSuId = CONVERT(uniqueidentifier, M1.NS));

;WITH M AS (SELECT t.Id TK, MIN(CONVERT(varchar(36), n.Id)) NS FROM dbo.TAIKHOAN t
    JOIN dbo.THONGTINNHANSU n ON ISNULL(n.IsDeleted,0)=0 AND LOWER(n.HoTen) = LOWER(LTRIM(RTRIM(CONCAT(ISNULL(t.HoLot,''),' ',ISNULL(t.Ten,'')))))
    WHERE t.NhanSuId IS NULL AND ISNULL(t.IsDeleted,0)=0 GROUP BY t.Id HAVING COUNT(*)=1),
     M1 AS (SELECT * FROM M WHERE NS IN (SELECT NS FROM M GROUP BY NS HAVING COUNT(*)=1))  -- khớp duy nhất CẢ HAI phía
UPDATE t SET NhanSuId = CONVERT(uniqueidentifier, M1.NS), NhanSuGhepTheo = 'HoTen'
FROM dbo.TAIKHOAN t JOIN M1 ON M1.TK = t.Id WHERE NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN k WHERE k.NhanSuId = CONVERT(uniqueidentifier, M1.NS));

COMMIT;
GO

-- Kiểm tra: tài khoản chưa nối được (cần người quản trị gán tay)
SELECT Id, UserName, MaNV, Email, SoDienThoai FROM dbo.TAIKHOAN WHERE NhanSuId IS NULL AND ISNULL(IsDeleted,0)=0 ORDER BY UserName;
GO

-- View: ưu tiên NhanSuId (giữ nguyên các cột đầu ra để không ảnh hưởng SP/màn hình đang dùng)
CREATE OR ALTER VIEW dbo.V_TAIKHOAN_NHANSU
AS
SELECT
    -- Khóa & Định danh
    NS.Id                                                                               AS NhanSuId,
    TK.Id                                                                               AS TaiKhoanId,
    COALESCE(NS.MaNhanSu, TK.MaNV)                                                      AS MaNhanSu,
    TK.UserName,

    -- Họ tên & Thông tin cá nhân (ưu tiên Nhân sự)
    COALESCE(NS.HoTen, LTRIM(RTRIM(CONCAT(ISNULL(TK.HoLot, ''), ' ', ISNULL(TK.Ten, ''))))) AS HoTen,
    TK.HoLot,
    TK.Ten,
    COALESCE(NS.NgaySinh, TK.NgaySinh)                                                  AS NgaySinh,
    COALESCE(NS.GioiTinhId, TK.GioiTinh)                                                AS GioiTinhId,

    -- Cơ cấu tổ chức (ưu tiên Nhân sự)
    COALESCE(NS.DonViId, TK.DonViId)                                                    AS DonViId,
    COALESCE(NS.PhongBanId, TK.PhongBanId)                                              AS PhongBanId,
    COALESCE(NS.ChucVuId, TK.ChucVuID)                                                  AS ChucVuId,
    TK.VaiTroId,
    TK.NguoiQuanLyId,
    TK.LoaiTaiKhoanId,
    TK.DuAnId,

    -- Liên hệ (ưu tiên Nhân sự)
    COALESCE(NS.SoDienThoai, TK.SoDienThoai)                                            AS SoDienThoai,
     COALESCE(NS.Email, TK.Email)                                                        AS Email,

    -- Ảnh (ưu tiên Nhân sự)
    COALESCE(NS.HinhAnh, TK.AnhDaiDien)                                                 AS AnhDaiDien,
    TK.AnhChuKy,

    -- Địa chỉ hành chính (Tài khoản)
    TK.TinhId,
    TK.HuyenId,
    TK.XaId,
	TK.MatKhauSalt,
    TK.CountLoginFail,
    TK.TimeLoginFail,
    TK.TimeChangePassword,
    TK.IsFirstLogin,
    TK.Level,
    TK.IsTaiKhoanKeToan,

    -- Chi tiết hồ sơ (Nhân sự)
    NS.CCCD,
    NS.NgayCap,
    NS.NoiCap,
    NS.QuocTichId,
    NS.DanTocId,
    NS.TonGiaoId,
    NS.MaSoThueCaNhan,
    NS.ThuongTru,
    NS.TrinhDoHocVanId,
    NS.NgayVaoCty,
    NS.NgayKyHopDong,
    NS.MucLuong,
    NS.BacLuong,
    NS.LoaiHopDongId,
    NS.NgayKetThucHopDong,
    NS.HinhThucTraLuong,
	NS.SoTaiKhoan,
    NS.NganHang,
    NS.ChiNhanh,
    NS.HeSoLuong,
    NS.LoaiNhanVienId,
    NS.NgachLuongId,
    NS.BacLuongId,
    NS.ThuTu,
    NS.PhuCapId,
    NS.IsChamCong,
    NS.TenGoiKhac,
    NS.NoiSinh,
    NS.NoiDangKyKhaiSinh,
    NS.QueQuan,
    NS.NguyenQuan,
    NS.NoiTamTru,
    NS.NoiOHienTai,
    NS.TinhTrangHonNhan,
    NS.ChuTaiKhoan,
    NS.IsDangVien,
    NS.MaSoBHXH,
    NS.NgayCapSoBHXH,
    NS.ChucDanhId,
    NS.CongViecChinhDuocGiao,
    NS.SoTruongCongTac,
    NS.BacTho,
    NS.TrinhDoChuyenMonId,
    NS.TrinhDoChuyenMonKhac,
    NS.ChuyenMonNghiepVu,
    NS.LyLuanChinhTri,
    NS.NgoaiNgu,
    NS.TinHoc,
    NS.QuanLyNhaNuocId,
    NS.NgayThamGiaTCCTXH,
    NS.NgayNhapNgu,
    NS.NgayXuatNgu,
    NS.ToChucXaHoiKhac,
    NS.ThuongBinhLoai,
    NS.GiaDinhLietSi,
    NS.GiaDinhCoCong,
    NS.TinhTrangSucKhoe,
    NS.ChieuCao,
    NS.CanNang,
    NS.NhomMau
FROM dbo.THONGTINNHANSU NS
INNER JOIN dbo.TAIKHOAN TK
    ON TK.NhanSuId = NS.Id
       OR (TK.NhanSuId IS NULL AND LTRIM(RTRIM(NS.MaNhanSu)) = LTRIM(RTRIM(TK.MaNV)))  -- tạm giữ cách ghép cũ cho tài khoản chưa nối
WHERE NS.IsDeleted = 0
  AND TK.IsDeleted = 0;
GO
