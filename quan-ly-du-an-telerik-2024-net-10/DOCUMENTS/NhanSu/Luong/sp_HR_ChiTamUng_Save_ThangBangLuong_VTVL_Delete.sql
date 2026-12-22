/* 30/11/2026 — 2 SP code gọi (ThongTinNhanSuService.SaveChiTamUng, DeleteSalaryScaleVTVL) nhưng PROD/DEV đều thiếu.
   Viết theo mẫu sp_HR_ChiTamUng_Delete / sp_HR_QuaTrinhBacLuong_Delete đang có. Trả Success, Message, Id. Tạo y hệt PROD + DEV. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_ChiTamUng_Save
    @Id uniqueidentifier = NULL, @NhanSuId uniqueidentifier, @Nam int, @Thang int, @NgayChi date = NULL,
    @SoTaiKhoan nvarchar(50) = NULL, @TenDonViThuHuong nvarchar(500) = NULL, @NganHangThuHuong nvarchar(500) = NULL,
    @SoTien decimal(18,2), @ChiTietThanhToan nvarchar(1000) = NULL, @GhiChu nvarchar(1000) = NULL,
    @NguoiThucHien nvarchar(256) = N'system'
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @NhanSuId AND ISNULL(IsDeleted,0) = 0)
    BEGIN SELECT CAST(0 AS bit) Success, N'Không tìm thấy nhân sự.' Message, CAST(NULL AS uniqueidentifier) Id; RETURN; END
    IF ISNULL(@Thang,0) NOT BETWEEN 1 AND 12 OR ISNULL(@Nam,0) < 2000
    BEGIN SELECT CAST(0 AS bit) Success, N'Kỳ chi (năm/tháng) không hợp lệ.' Message, CAST(NULL AS uniqueidentifier) Id; RETURN; END
    IF ISNULL(@SoTien,0) < 0
    BEGIN SELECT CAST(0 AS bit) Success, N'Số tiền không được âm.' Message, CAST(NULL AS uniqueidentifier) Id; RETURN; END

    IF @Id = '00000000-0000-0000-0000-000000000000' SET @Id = NULL;
    IF @Id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.HR_CHITAMUNG_NHANSU WHERE Id = @Id AND ISNULL(IsDeleted,0) = 0) SET @Id = NULL;
    -- Mỗi nhân sự 1 dòng / tháng (khớp sp_HR_ChiTamUng_GenerateFromNhanSu): thêm mới mà tháng đã có dòng thì cập nhật dòng đó
    IF @Id IS NULL
        SELECT TOP 1 @Id = Id FROM dbo.HR_CHITAMUNG_NHANSU
        WHERE NhanSuId = @NhanSuId AND Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted,0) = 0 ORDER BY NgayTao DESC;
    IF @Id IS NOT NULL
    BEGIN
        UPDATE dbo.HR_CHITAMUNG_NHANSU SET NhanSuId = @NhanSuId, Nam = @Nam, Thang = @Thang, NgayChi = @NgayChi,
            SoTaiKhoan = @SoTaiKhoan, TenDonViThuHuong = @TenDonViThuHuong, NganHangThuHuong = @NganHangThuHuong,
            SoTien = ISNULL(@SoTien,0), ChiTietThanhToan = @ChiTietThanhToan, GhiChu = @GhiChu,
            NgaySua = GETDATE(), NguoiSua = @NguoiThucHien
        WHERE Id = @Id;
        SELECT CAST(1 AS bit) Success, N'Cập nhật chi tạm ứng thành công.' Message, @Id Id; RETURN;
    END

    DECLARE @MoiId uniqueidentifier = NEWID();
    INSERT dbo.HR_CHITAMUNG_NHANSU (Id, NhanSuId, Nam, Thang, NgayChi, SoTaiKhoan, TenDonViThuHuong, NganHangThuHuong, SoTien,
        ChiTietThanhToan, GhiChu, NgayTao, NguoiTao, IsActived, IsDeleted)
    VALUES (@MoiId, @NhanSuId, @Nam, @Thang, ISNULL(@NgayChi, CAST(GETDATE() AS date)), @SoTaiKhoan, @TenDonViThuHuong, @NganHangThuHuong,
        ISNULL(@SoTien,0), @ChiTietThanhToan, @GhiChu, GETDATE(), @NguoiThucHien, 1, 0);
    SELECT CAST(1 AS bit) Success, N'Thêm chi tạm ứng thành công.' Message, @MoiId Id;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_ThangBangLuong_VTVL_Delete
    @Id uniqueidentifier, @NguoiThucHien nvarchar(256) = N'system'
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.HR_DM_THANGBANG_LUONG_VTVL WHERE Id = @Id AND ISNULL(IsDeleted,0) = 0)
    BEGIN SELECT CAST(0 AS bit) Success, N'Không tìm thấy dữ liệu.' Message, @Id Id; RETURN; END
    -- Không xóa thang lương đang được dùng (quá trình bậc lương hoặc chức vụ đang trỏ tới)
    IF EXISTS (SELECT 1 FROM dbo.HR_QUATRINH_BACLUONG WHERE ThangBangLuongVTVLId = @Id AND ISNULL(IsDeleted,0) = 0)
       OR EXISTS (SELECT 1 FROM dbo.DM_CHUCVU WHERE ThangBangLuongVTVLId = @Id AND ISNULL(IsDeleted,0) = 0)
    BEGIN SELECT CAST(0 AS bit) Success, N'Vị trí việc làm đang được dùng ở chức vụ hoặc quá trình bậc lương, không thể xóa.' Message, @Id Id; RETURN; END

    BEGIN TRAN;
    UPDATE dbo.HR_DM_THANGBANG_LUONG_BAC SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @NguoiThucHien
    WHERE VTVLId = @Id AND ISNULL(IsDeleted,0) = 0;
    UPDATE dbo.HR_DM_THANGBANG_LUONG_VTVL SET IsDeleted = 1, IsActived = 0, NgaySua = GETDATE(), NguoiSua = @NguoiThucHien
    WHERE Id = @Id;
    COMMIT;
    SELECT CAST(1 AS bit) Success, N'Đã xóa thang bảng lương vị trí việc làm.' Message, @Id Id;
END
GO
