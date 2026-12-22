/* =============================================================================
   Phase 21 (30/11/2026) — DANH MỤC KHÁCH HÀNG / CHỦ ĐẦU TƯ DÙNG CHUNG (DM_CHUDAUTU) — phần CẤU TRÚC (giống nhau DEV/PROD)
   Thiết kế: DOCUMENTS/DuAn/ThongNhat_KhachHang_ChuDauTu.md. Dữ liệu làm sạch: phase21_thongnhat_khachhang_<DB>.sql (sinh riêng, chạy SAU file này).
   - DM_CHUDAUTU.TenDayDu: tên pháp lý / đầy đủ (in hợp đồng, hoá đơn, báo giá) thay ô chữ tự do trên dự án.
   - DM_CHUDAUTU_GOP: nhật ký gộp khách trùng (Id cũ → Id mới) để truy vết và tra Id cũ.
   - sp_KH_GopKhachHang: chuyển MỌI tham chiếu ChuDauTuId (mọi bảng có cột này) sang khách giữ lại, bổ sung thông tin còn thiếu, xoá mềm khách cũ.
   - Khoá ngoại ChuDauTuId → DM_CHUDAUTU(Id) trên mọi bảng có cột này (chỉ tạo khi không có Id mồ côi).
   - Chỉ mục duy nhất MaSoThue (khác rỗng, chưa xoá) — chỉ tạo khi hiện không trùng.
   - vw_KHACHHANG: thông tin khách + số dự án / cơ hội / báo giá / hợp đồng, doanh thu hoá đơn, công nợ 131 (theo dự án của khách).
   Idempotent. PROD tạo gì thì DEV tạo nấy.
   ============================================================================= */
IF COL_LENGTH('dbo.DM_CHUDAUTU', 'TenDayDu') IS NULL ALTER TABLE dbo.DM_CHUDAUTU ADD TenDayDu nvarchar(1000) NULL;
GO
IF OBJECT_ID('dbo.DM_CHUDAUTU_GOP') IS NULL
CREATE TABLE dbo.DM_CHUDAUTU_GOP (
    Id      uniqueidentifier NOT NULL CONSTRAINT PK_DM_CHUDAUTU_GOP PRIMARY KEY DEFAULT NEWID(),
    IdCu    uniqueidentifier NOT NULL,
    IdMoi   uniqueidentifier NOT NULL,
    TenCu   nvarchar(1000) NULL,
    LyDo    nvarchar(1000) NULL,
    SoThamChieu int NOT NULL DEFAULT 0,
    NguoiGop varchar(256) NOT NULL, NgayGop datetime NOT NULL DEFAULT GETDATE()
);
GO

CREATE OR ALTER PROCEDURE dbo.sp_KH_GopKhachHang
    @iIdCu uniqueidentifier, @iIdMoi uniqueidentifier, @iNguoi varchar(256), @iLyDo nvarchar(1000) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF @iIdCu = @iIdMoi THROW 53001, N'Không gộp khách vào chính nó.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.DM_CHUDAUTU WHERE Id = @iIdMoi AND ISNULL(IsDeleted,0) = 0) THROW 53002, N'Khách giữ lại không tồn tại.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.DM_CHUDAUTU WHERE Id = @iIdCu) THROW 53003, N'Khách cần gộp không tồn tại.', 1;
    DECLARE @sql nvarchar(max) = N'', @n int = 0, @t nvarchar(300);
    BEGIN TRAN;
    -- mọi bảng (trừ chính danh mục) có cột ChuDauTuId kiểu uniqueidentifier
    DECLARE c CURSOR LOCAL FAST_FORWARD FOR
        SELECT QUOTENAME(s.name) + '.' + QUOTENAME(t.name) FROM sys.columns col JOIN sys.tables t ON t.object_id = col.object_id JOIN sys.schemas s ON s.schema_id = t.schema_id
        WHERE col.name = 'ChuDauTuId' AND col.system_type_id = 36 AND t.name NOT IN ('DM_CHUDAUTU', 'DM_CHUDAUTU_LOGO');   -- logo xử lý riêng bên dưới
    OPEN c; FETCH NEXT FROM c INTO @t;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @sql = N'UPDATE ' + @t + N' SET ChuDauTuId = @moi WHERE ChuDauTuId = @cu; SET @k = @k + @@ROWCOUNT;';
        EXEC sp_executesql @sql, N'@moi uniqueidentifier, @cu uniqueidentifier, @k int OUTPUT', @iIdMoi, @iIdCu, @n OUTPUT;
        FETCH NEXT FROM c INTO @t;
    END
    CLOSE c; DEALLOCATE c;
    -- xoá mềm khách cũ TRƯỚC khi chép MST sang (chỉ mục MST duy nhất chỉ tính khách chưa xoá) — sửa 30/11/2026
    UPDATE dbo.DM_CHUDAUTU SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = @iNguoi WHERE Id = @iIdCu;
    -- bổ sung thông tin còn thiếu của khách giữ lại từ khách cũ
    UPDATE m SET MaSoThue = ISNULL(NULLIF(m.MaSoThue,''), o.MaSoThue), DiaChi = ISNULL(NULLIF(m.DiaChi,''), o.DiaChi), Email = ISNULL(NULLIF(m.Email,''), o.Email),
                 NguoiLienHe = ISNULL(NULLIF(m.NguoiLienHe,''), o.NguoiLienHe), SoLienHe = ISNULL(NULLIF(m.SoLienHe,''), o.SoLienHe),
                 TenDayDu = ISNULL(NULLIF(m.TenDayDu,''), o.TenDayDu), NgaySua = GETDATE(), NguoiSua = @iNguoi
    FROM dbo.DM_CHUDAUTU m CROSS JOIN dbo.DM_CHUDAUTU o WHERE m.Id = @iIdMoi AND o.Id = @iIdCu;
    -- logo / tên đơn vị (phase21b): khách giữ lại chưa có thì nhận của khách cũ
    IF OBJECT_ID('dbo.DM_CHUDAUTU_LOGO') IS NOT NULL
        EXEC sp_executesql N'IF NOT EXISTS (SELECT 1 FROM dbo.DM_CHUDAUTU_LOGO WHERE ChuDauTuId = @moi)
                                 UPDATE dbo.DM_CHUDAUTU_LOGO SET ChuDauTuId = @moi WHERE ChuDauTuId = @cu;', N'@moi uniqueidentifier, @cu uniqueidentifier', @iIdMoi, @iIdCu;
    INSERT INTO dbo.DM_CHUDAUTU_GOP (IdCu, IdMoi, TenCu, LyDo, SoThamChieu, NguoiGop)
    SELECT @iIdCu, @iIdMoi, TenToChuc, @iLyDo, @n, @iNguoi FROM dbo.DM_CHUDAUTU WHERE Id = @iIdCu;
    -- tên hiển thị trên dự án theo khách giữ lại
    UPDATE d SET ChuDauTu = LEFT(c2.TenToChuc, 500) FROM dbo.DUAN_QUANLYDUAN d JOIN dbo.DM_CHUDAUTU c2 ON c2.Id = d.ChuDauTuId WHERE d.ChuDauTuId = @iIdMoi;
    COMMIT;
    SELECT @n SoThamChieu;
END
GO

/* Số nơi đang dùng 1 khách (chặn xoá khách đang dùng) */
CREATE OR ALTER PROCEDURE dbo.sp_KH_DemThamChieu @iId uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @sql nvarchar(max) = N'SELECT 0 AS So', @t nvarchar(300);
    SELECT @sql = @sql + N' UNION ALL SELECT COUNT(*) FROM ' + QUOTENAME(s.name) + '.' + QUOTENAME(t.name) + N' WHERE ChuDauTuId = @id'
    FROM sys.columns col JOIN sys.tables t ON t.object_id = col.object_id JOIN sys.schemas s ON s.schema_id = t.schema_id
    WHERE col.name = 'ChuDauTuId' AND col.system_type_id = 36 AND t.name NOT IN ('DM_CHUDAUTU', 'DM_CHUDAUTU_LOGO');   -- logo xử lý riêng bên dưới
    SET @sql = N'SELECT SUM(So) SoThamChieu FROM (' + @sql + N') x';
    EXEC sp_executesql @sql, N'@id uniqueidentifier', @iId;
END
GO

/* Khoá ngoại: mọi bảng có ChuDauTuId (chỉ khi không có Id mồ côi) */
DECLARE @t sysname, @s sysname, @sql nvarchar(max), @mo int;
DECLARE f CURSOR LOCAL FAST_FORWARD FOR
    SELECT s.name, t.name FROM sys.columns col JOIN sys.tables t ON t.object_id = col.object_id JOIN sys.schemas s ON s.schema_id = t.schema_id
    WHERE col.name = 'ChuDauTuId' AND col.system_type_id = 36 AND t.name <> 'DM_CHUDAUTU'
      AND NOT EXISTS (SELECT 1 FROM sys.foreign_key_columns k JOIN sys.columns cc ON cc.object_id = k.parent_object_id AND cc.column_id = k.parent_column_id
                      WHERE k.parent_object_id = t.object_id AND cc.name = 'ChuDauTuId');
OPEN f; FETCH NEXT FROM f INTO @s, @t;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @sql = N'SELECT @m = COUNT(*) FROM ' + QUOTENAME(@s) + '.' + QUOTENAME(@t) + N' x WHERE x.ChuDauTuId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DM_CHUDAUTU c WHERE c.Id = x.ChuDauTuId)';
    EXEC sp_executesql @sql, N'@m int OUTPUT', @mo OUTPUT;
    IF @mo = 0
    BEGIN
        SET @sql = N'ALTER TABLE ' + QUOTENAME(@s) + '.' + QUOTENAME(@t) + N' WITH CHECK ADD CONSTRAINT ' + QUOTENAME('FK_' + @t + '_DM_CHUDAUTU') + N' FOREIGN KEY (ChuDauTuId) REFERENCES dbo.DM_CHUDAUTU(Id)';
        EXEC (@sql);
    END
    ELSE PRINT N'Bỏ qua FK ' + @t + N': còn ' + CAST(@mo AS nvarchar(10)) + N' Id mồ côi';
    FETCH NEXT FROM f INTO @s, @t;
END
CLOSE f; DEALLOCATE f;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_DM_CHUDAUTU_MST' AND object_id = OBJECT_ID('dbo.DM_CHUDAUTU'))
   AND NOT EXISTS (SELECT MaSoThue FROM dbo.DM_CHUDAUTU WHERE ISNULL(IsDeleted,0) = 0 AND NULLIF(LTRIM(MaSoThue),'') IS NOT NULL GROUP BY MaSoThue HAVING COUNT(*) > 1)
    EXEC (N'CREATE UNIQUE INDEX UX_DM_CHUDAUTU_MST ON dbo.DM_CHUDAUTU(MaSoThue) WHERE IsDeleted = 0 AND MaSoThue IS NOT NULL AND MaSoThue <> ''''');
GO

/* View dùng chung: mọi màn chọn khách / Khách hàng 360 */
CREATE OR ALTER VIEW dbo.vw_KHACHHANG
AS
SELECT c.Id, c.MaToChuc, c.TenToChuc, c.TenDayDu, c.MaSoThue, c.DiaChi, c.Email, c.NguoiLienHe, c.SoLienHe, c.TinhThanhId, c.IsActived,
       (SELECT COUNT(*) FROM dbo.DUAN_QUANLYDUAN d WHERE d.ChuDauTuId = c.Id AND ISNULL(d.IsDeleted,0) = 0) SoDuAn,
       (SELECT COUNT(*) FROM dbo.KH_COHOI x WHERE x.ChuDauTuId = c.Id AND ISNULL(x.IsDeleted,0) = 0) SoCoHoi,
       (SELECT COUNT(*) FROM dbo.KH_BAOGIA x WHERE x.ChuDauTuId = c.Id AND x.IsDeleted = 0) SoBaoGia,
       (SELECT COUNT(*) FROM dbo.DUAN_QUANLYDUAN_HOPDONG h JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = h.DuAnId WHERE d.ChuDauTuId = c.Id AND ISNULL(h.IsDeleted,0) = 0) SoHopDong,
       ISNULL((SELECT SUM(h.TongThanhToan) FROM dbo.KT_HOADON h WHERE h.IsDeleted = 0 AND h.Loai = 'RA' AND ISNULL(h.TrangThai,N'') NOT IN (N'Nháp', N'Hủy')
                AND (h.ChuDauTuId = c.Id OR (h.ChuDauTuId IS NULL AND h.DuAnId IN (SELECT d.Id FROM dbo.DUAN_QUANLYDUAN d WHERE d.ChuDauTuId = c.Id)))), 0) DoanhThuHoaDon,
       ISNULL((SELECT SUM(CASE WHEN t.TaiKhoanNo LIKE '131%' THEN t.SoTien ELSE 0 END) - SUM(CASE WHEN t.TaiKhoanCo LIKE '131%' THEN t.SoTien ELSE 0 END)
                FROM dbo.KT_BUTTOAN_CHITIET t JOIN dbo.KT_BUTTOAN b ON b.Id = t.ButToanId AND b.IsDeleted = 0
                WHERE t.DuAnId IN (SELECT d.Id FROM dbo.DUAN_QUANLYDUAN d WHERE d.ChuDauTuId = c.Id)), 0) CongNo131
FROM dbo.DM_CHUDAUTU c
WHERE ISNULL(c.IsDeleted,0) = 0;
GO
