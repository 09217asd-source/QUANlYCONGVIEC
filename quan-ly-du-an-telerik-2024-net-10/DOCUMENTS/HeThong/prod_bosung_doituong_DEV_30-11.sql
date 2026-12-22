/* 30/11/2026 — ĐÃ CHẠY PROD 30/11/2026 (cùng 6 file kèm); PROD = DEV về cột. Bổ sung lên PROD các đối tượng code đã gọi nhưng chỉ có trên DEV
   (theo RaSoat_DoiTuongDB_File_30-11.md mục 3). Chỉ THÊM mới (IF NOT EXISTS), không đụng dữ liệu cũ. Cấu trúc lấy y hệt DEV.
   Thứ tự chạy trên PROD (QUANLYDUAN_2024):
     1. file này
     2. DanhMuc/sp_DM_LOAIHOPDONGLAODONG_GetListPaging.sql
     3. DanhMuc/Import_DM_LOAIHOPDONGLAODONG.sql   (4 loại HĐLĐ, bỏ qua nếu đã có)
     4. NhanSu/ViTriViecLam/sp_HR_VITRIVIECLAM.sql
     5. DuAn/phase3_dutoan_nghiemthu_von.sql, DuAn/phase4_tiendo_gantt.sql, DuAn/phase5_hoso_nhatky_ruiro.sql
   KHÔNG gồm: đa đơn vị/RLS (TAIKHOAN_DONVI, fn_RLS_*, sp_TAIKHOAN_DONVI_*) — để riêng vì ảnh hưởng quyền xem dữ liệu. */
IF OBJECT_ID('dbo.DM_LOAIHOPDONGLAODONG','U') IS NULL
CREATE TABLE dbo.DM_LOAIHOPDONGLAODONG (
    Id uniqueidentifier NOT NULL CONSTRAINT PK_DM_LOAIHOPDONGLAODONG PRIMARY KEY,
    Ma nvarchar(256) NOT NULL, TenGoi nvarchar(max) NOT NULL, GhiChu nvarchar(max) NULL,
    NgayTao datetime NOT NULL, NguoiTao varchar(256) NOT NULL, NgaySua datetime NOT NULL, NguoiSua varchar(256) NOT NULL,
    NgayXoa datetime NULL, NguoiXoa varchar(256) NULL, IsActived bit NOT NULL, IsDeleted bit NOT NULL);
GO
IF OBJECT_ID('dbo.BANGLUONGCHINHLY','U') IS NULL
CREATE TABLE dbo.BANGLUONGCHINHLY (
    Id uniqueidentifier NOT NULL CONSTRAINT PK_BANGLUONGCHINHLY PRIMARY KEY DEFAULT (newid()),
    DuAnId uniqueidentifier NULL, NoiLamViecId uniqueidentifier NULL, Thang datetime NULL, HoTen nvarchar(max) NULL,
    TongGioCongThuong nvarchar(max) NULL, TongGioCongOT nvarchar(max) NULL, TongGioCong nvarchar(max) NULL,
    DonGiaTrungBinh nvarchar(max) NULL, ThanhTien float NULL, GhiChu nvarchar(max) NULL);
GO
