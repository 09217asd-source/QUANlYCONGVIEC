/* =====================================================================
   Phase 18 (30/11/2026) — MẪU BÁO GIÁ TỰ ĐỘNG (theo mẫu nội bộ: công văn báo giá / bảng báo giá có tiêu đề thư)
   ---------------------------------------------------------------------
   - DM_DONVI: thông tin "bên báo giá" in trên mẫu (người ký, chức vụ, địa danh, ký hiệu số báo giá, logo).
     Tên, địa chỉ, MST, điện thoại, email, website đã có sẵn trong DM_DONVI.
   - KH_BAOGIA: nhớ mẫu in + đơn vị báo giá + tùy chọn in (JSON) của từng báo giá → in lại ra đúng như lần trước.
   Chỉ THÊM cột NULL, không đổi dữ liệu cũ. Chạy được nhiều lần. PROD tạo gì thì DEV tạo nấy.
   ===================================================================== */

IF COL_LENGTH('dbo.DM_DONVI', 'NguoiDaiDien') IS NULL ALTER TABLE dbo.DM_DONVI ADD NguoiDaiDien nvarchar(200) NULL;
IF COL_LENGTH('dbo.DM_DONVI', 'ChucVuDaiDien') IS NULL ALTER TABLE dbo.DM_DONVI ADD ChucVuDaiDien nvarchar(100) NULL;
IF COL_LENGTH('dbo.DM_DONVI', 'DiaDanh') IS NULL ALTER TABLE dbo.DM_DONVI ADD DiaDanh nvarchar(100) NULL;
IF COL_LENGTH('dbo.DM_DONVI', 'KyHieuBaoGia') IS NULL ALTER TABLE dbo.DM_DONVI ADD KyHieuBaoGia nvarchar(30) NULL;
IF COL_LENGTH('dbo.DM_DONVI', 'LogoUrl') IS NULL ALTER TABLE dbo.DM_DONVI ADD LogoUrl nvarchar(500) NULL;
GO
IF COL_LENGTH('dbo.KH_BAOGIA', 'MauIn') IS NULL ALTER TABLE dbo.KH_BAOGIA ADD MauIn varchar(20) NULL;
IF COL_LENGTH('dbo.KH_BAOGIA', 'DonViId') IS NULL ALTER TABLE dbo.KH_BAOGIA ADD DonViId uniqueidentifier NULL;
IF COL_LENGTH('dbo.KH_BAOGIA', 'TuyChonIn') IS NULL ALTER TABLE dbo.KH_BAOGIA ADD TuyChonIn nvarchar(2000) NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_KH_BAOGIA_DONVI')
    ALTER TABLE dbo.KH_BAOGIA ADD CONSTRAINT FK_KH_BAOGIA_DONVI FOREIGN KEY (DonViId) REFERENCES dbo.DM_DONVI(Id);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_KH_BAOGIA_DuAn' AND object_id = OBJECT_ID('dbo.KH_BAOGIA'))
    CREATE INDEX IX_KH_BAOGIA_DuAn ON dbo.KH_BAOGIA(DuAnId) WHERE IsDeleted = 0;
GO
