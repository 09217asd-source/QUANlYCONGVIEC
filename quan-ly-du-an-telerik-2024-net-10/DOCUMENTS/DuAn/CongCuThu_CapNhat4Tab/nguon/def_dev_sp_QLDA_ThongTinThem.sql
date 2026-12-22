
CREATE   PROCEDURE dbo.sp_QLDA_ThongTinThem
    @iUserName varchar(256), @iLenh varchar(10), @iDuAnId uniqueidentifier, @iDichVu nvarchar(400) = NULL, @iPhongBanId uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF @iLenh = 'luu'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND ISNULL(IsDeleted, 0) = 0) THROW 50621, N'Không tìm thấy dự án.', 1;
        IF dbo.fn_HT_LaCeoDonVi(@iUserName) = 0 AND dbo.fn_HT_CoChucNang(@iUserName, 'duan_moiduancontroller') = 0 AND dbo.fn_DUAN_TrongPhamVi(@iUserName, @iDuAnId) = 0 THROW 50622, N'Bạn không có quyền cập nhật dự án này.', 1;
        SET @iDichVu = NULLIF(LTRIM(RTRIM(@iDichVu)), N'');
        BEGIN TRAN;
        INSERT dbo.DUAN_QUANLYDUAN_THONGTINTHEM_LS (DuAnId, DichVuCu, PhongBanIdCu, DichVuMoi, PhongBanIdMoi, Nguoi)
        SELECT @iDuAnId, t.DichVu, t.PhongBanId, @iDichVu, @iPhongBanId, @iUserName
        FROM (SELECT 1 x) a LEFT JOIN dbo.DUAN_QUANLYDUAN_THONGTINTHEM t ON t.DuAnId = @iDuAnId
        WHERE ISNULL(t.DichVu, N'') <> ISNULL(@iDichVu, N'') OR ISNULL(t.PhongBanId, '00000000-0000-0000-0000-000000000000') <> ISNULL(@iPhongBanId, '00000000-0000-0000-0000-000000000000');
        MERGE dbo.DUAN_QUANLYDUAN_THONGTINTHEM AS d USING (SELECT @iDuAnId DuAnId) s ON d.DuAnId = s.DuAnId
        WHEN MATCHED THEN UPDATE SET DichVu = @iDichVu, PhongBanId = @iPhongBanId, NguoiCapNhat = @iUserName, NgayCapNhat = GETDATE()
        WHEN NOT MATCHED THEN INSERT (DuAnId, DichVu, PhongBanId, NguoiCapNhat) VALUES (@iDuAnId, @iDichVu, @iPhongBanId, @iUserName);
        EXEC dbo.sp_DUAN_DichVu_DongBoLoai @DuAnId = @iDuAnId, @NguoiTao = @iUserName;   -- 14/12: dịch vụ = phân loại dự án (một nguồn)
        COMMIT;
    END
    SELECT CAST(@iDuAnId AS varchar(36)) DuAnId, dbo.fn_DUAN_DichVuMa(@iDuAnId) DichVu, CAST(t.PhongBanId AS varchar(36)) PhongBanId, t.NguoiCapNhat, t.NgayCapNhat,
           (SELECT STRING_AGG(c.TenGoi, ', ') WITHIN GROUP (ORDER BY c.LaChinh DESC, c.TenGoi) FROM dbo.fn_DUAN_CacLoaiDuAn(@iDuAnId) c) TenDichVu
    FROM (SELECT 1 x) a LEFT JOIN dbo.DUAN_QUANLYDUAN_THONGTINTHEM t ON t.DuAnId = @iDuAnId;
END
