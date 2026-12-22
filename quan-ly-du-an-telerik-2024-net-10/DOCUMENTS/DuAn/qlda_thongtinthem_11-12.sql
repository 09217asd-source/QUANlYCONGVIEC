/* ============================================================================
   QLDA › «Thêm dự án mới» theo hình 21 «Mô tả smartbee» (11/12/2026): Dịch vụ / Hạng mục chính + Phòng ban phụ trách.
   Bảng riêng (không ALTER bảng EF DUAN_QUANLYDUAN): DUAN_QUANLYDUAN_THONGTINTHEM (1 dòng / dự án) + _LS lịch sử (giá trị cũ, ai, khi).
   sp_QLDA_ThongTinThem @iLenh 'doc' | 'luu' — ghi khi là ceo hoặc dự án trong phạm vi (fn_DUAN_TrongPhamVi).
   DichVu = mã cách nhau dấu phẩy: PHANMEM, PHANCUNG, TUVAN, CHINHLY, SOHOA, TRIENKHAI.
   ĐÃ CHẠY: DEV 11/12/2026 ✓ (thử lưu / không ghi lịch sử trùng / chặn ngoài phạm vi, đã dọn)  ·  PROD 11/12/2026 ✓ (chủ dự án «Chạy PROD»)
   Phục hồi: DROP PROCEDURE dbo.sp_QLDA_ThongTinThem; DROP TABLE dbo.DUAN_QUANLYDUAN_THONGTINTHEM_LS; DROP TABLE dbo.DUAN_QUANLYDUAN_THONGTINTHEM;
   ============================================================================ */
IF OBJECT_ID('dbo.DUAN_QUANLYDUAN_THONGTINTHEM') IS NULL
    CREATE TABLE dbo.DUAN_QUANLYDUAN_THONGTINTHEM (
        DuAnId uniqueidentifier NOT NULL CONSTRAINT PK_DUAN_QLDA_TTTHEM PRIMARY KEY,
        DichVu nvarchar(400) NULL, PhongBanId uniqueidentifier NULL,
        NguoiCapNhat varchar(256) NULL, NgayCapNhat datetime NOT NULL CONSTRAINT DF_DUAN_QLDA_TTTHEM_Ngay DEFAULT GETDATE());
GO
IF OBJECT_ID('dbo.DUAN_QUANLYDUAN_THONGTINTHEM_LS') IS NULL
    CREATE TABLE dbo.DUAN_QUANLYDUAN_THONGTINTHEM_LS (
        Id bigint IDENTITY(1,1) CONSTRAINT PK_DUAN_QLDA_TTTHEM_LS PRIMARY KEY, DuAnId uniqueidentifier NOT NULL,
        DichVuCu nvarchar(400) NULL, PhongBanIdCu uniqueidentifier NULL, DichVuMoi nvarchar(400) NULL, PhongBanIdMoi uniqueidentifier NULL,
        Nguoi varchar(256) NULL, Ngay datetime NOT NULL CONSTRAINT DF_DUAN_QLDA_TTTHEM_LS_Ngay DEFAULT GETDATE());
GO
CREATE OR ALTER PROCEDURE dbo.sp_QLDA_ThongTinThem
    @iUserName varchar(256), @iLenh varchar(10), @iDuAnId uniqueidentifier, @iDichVu nvarchar(400) = NULL, @iPhongBanId uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF @iLenh = 'luu'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND ISNULL(IsDeleted, 0) = 0) THROW 50621, N'Không tìm thấy dự án.', 1;
        IF dbo.fn_HT_LaCeo(@iUserName) = 0 AND dbo.fn_DUAN_TrongPhamVi(@iUserName, @iDuAnId) = 0 THROW 50622, N'Bạn không có quyền cập nhật dự án này.', 1;
        SET @iDichVu = NULLIF(LTRIM(RTRIM(@iDichVu)), N'');
        BEGIN TRAN;
        INSERT dbo.DUAN_QUANLYDUAN_THONGTINTHEM_LS (DuAnId, DichVuCu, PhongBanIdCu, DichVuMoi, PhongBanIdMoi, Nguoi)
        SELECT @iDuAnId, t.DichVu, t.PhongBanId, @iDichVu, @iPhongBanId, @iUserName
        FROM (SELECT 1 x) a LEFT JOIN dbo.DUAN_QUANLYDUAN_THONGTINTHEM t ON t.DuAnId = @iDuAnId
        WHERE ISNULL(t.DichVu, N'') <> ISNULL(@iDichVu, N'') OR ISNULL(t.PhongBanId, '00000000-0000-0000-0000-000000000000') <> ISNULL(@iPhongBanId, '00000000-0000-0000-0000-000000000000');
        MERGE dbo.DUAN_QUANLYDUAN_THONGTINTHEM AS d USING (SELECT @iDuAnId DuAnId) s ON d.DuAnId = s.DuAnId
        WHEN MATCHED THEN UPDATE SET DichVu = @iDichVu, PhongBanId = @iPhongBanId, NguoiCapNhat = @iUserName, NgayCapNhat = GETDATE()
        WHEN NOT MATCHED THEN INSERT (DuAnId, DichVu, PhongBanId, NguoiCapNhat) VALUES (@iDuAnId, @iDichVu, @iPhongBanId, @iUserName);
        COMMIT;
    END
    SELECT CAST(t.DuAnId AS varchar(36)) DuAnId, t.DichVu, CAST(t.PhongBanId AS varchar(36)) PhongBanId, t.NguoiCapNhat, t.NgayCapNhat
    FROM dbo.DUAN_QUANLYDUAN_THONGTINTHEM t WHERE t.DuAnId = @iDuAnId;
END
GO
