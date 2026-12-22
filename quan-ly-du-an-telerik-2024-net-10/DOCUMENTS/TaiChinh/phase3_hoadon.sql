-- =====================================================================
-- Phase 3 — HÓA ĐƠN ĐIỆN TỬ (KT_HOADON) đầu ra/vào + thuế GTGT
-- Idempotent. Áp dụng DEV trước; PROD cần được duyệt (prod-la-nguon-that).
-- Khóa trục DuAnId -> DUAN_QUANLYDUAN(Id). Nguồn dữ liệu bảng kê thuế GTGT (mẫu 01/GTGT).
-- Trạng thái theo NĐ123/2020 + TT78/2021: Nháp / Đã lập / Đã cấp mã CQT / Đã gửi / Điều chỉnh / Thay thế / Hủy.
-- =====================================================================
IF OBJECT_ID('dbo.KT_HOADON','U') IS NULL
CREATE TABLE dbo.KT_HOADON(
  Id uniqueidentifier NOT NULL CONSTRAINT PK_KT_HOADON PRIMARY KEY DEFAULT NEWID(),
  Loai varchar(5) NOT NULL,                       -- 'RA' (đầu ra) / 'VAO' (đầu vào)
  MauSo nvarchar(20) NULL, KyHieu nvarchar(20) NULL, SoHoaDon nvarchar(20) NULL,
  NgayLap date NULL, NgayKy date NULL,
  DoiTac nvarchar(300) NULL,                      -- khách hàng (RA) / nhà cung cấp (VAO)
  MST nvarchar(20) NULL,
  DuAnId uniqueidentifier NULL,                   -- FK trục -> DUAN_QUANLYDUAN(Id)
  ChuDauTuId uniqueidentifier NULL, NhaCungCapId uniqueidentifier NULL,
  NoiDung nvarchar(500) NULL,
  TienTruocThue decimal(18,2) NOT NULL CONSTRAINT DF_KT_HD_Truoc DEFAULT 0,
  ThueSuat decimal(5,2) NOT NULL CONSTRAINT DF_KT_HD_TS DEFAULT 0,   -- 0 / 5 / 8 / 10 (%)
  TienThue decimal(18,2) NOT NULL CONSTRAINT DF_KT_HD_Thue DEFAULT 0,
  TongThanhToan decimal(18,2) NOT NULL CONSTRAINT DF_KT_HD_Tong DEFAULT 0,
  TrangThai nvarchar(30) NOT NULL CONSTRAINT DF_KT_HD_TT DEFAULT N'Nháp',
  MaCQT nvarchar(50) NULL,
  ChungTuGocId uniqueidentifier NULL, ChungTuGocType nvarchar(50) NULL, -- liên kết phiếu thu/chi/đợt thanh toán
  ButToanId uniqueidentifier NULL,                -- liên kết KT_BUTTOAN (nếu đã ghi sổ)
  CheDo varchar(10) NULL,
  IsDeleted bit NOT NULL CONSTRAINT DF_KT_HD_Del DEFAULT 0,
  NguoiTao nvarchar(100) NULL,
  NgayTao datetime NOT NULL CONSTRAINT DF_KT_HD_Ngay DEFAULT GETDATE()
);
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_KT_HOADON_DUAN')
ALTER TABLE dbo.KT_HOADON WITH NOCHECK ADD CONSTRAINT FK_KT_HOADON_DUAN FOREIGN KEY(DuAnId) REFERENCES dbo.DUAN_QUANLYDUAN(Id);

-- Gợi ý Phase sau: KT_HOADON_CHITIET (dòng hàng: TenHang, DVT, SoLuong, DonGia, ThanhTien, ThueSuat);
-- ký số + gửi CQT qua nhà cung cấp HĐĐT (VNPT/Viettel/MISA...) — cần MST + CKS + tài khoản của công ty.
