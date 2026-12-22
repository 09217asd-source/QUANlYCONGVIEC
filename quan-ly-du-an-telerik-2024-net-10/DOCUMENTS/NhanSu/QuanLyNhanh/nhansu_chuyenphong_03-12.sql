/* =====================================================================================================================
   03/12/2026 — NHÂN SỰ › tab «Cập nhật phòng ban»: chuyển phòng ban hàng loạt (người dùng bấm / kéo thả — có xác nhận)
   sp_HR_NSN_ChuyenPhong(@iUserName, @iIds, @iPhongBanId): đặt PhongBanId = phòng đích và DonViId = đơn vị của phòng đó
   (phòng ban luôn thuộc đúng đơn vị); ghi HR_NHANSU_SUANHANH_LS chung 1 lô (chỉ ô thực sự đổi) → «Hoàn tác» = sp_HR_NSN_PhucHoi @iLoId.
   Phòng đích phải đang hoạt động. Tối đa 2.000 người / lần. CREATE OR ALTER — y hệt DEV + PROD.
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_ChuyenPhong
    @iUserName VARCHAR(256), @iIds NVARCHAR(MAX), @iPhongBanId UNIQUEIDENTIFIER, @iGhiChu NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @dv UNIQUEIDENTIFIER;
    SELECT @dv = DonViId FROM dbo.DM_PHONGBAN WHERE Id = @iPhongBanId AND IsDeleted = 0 AND IsActived = 1;
    IF @dv IS NULL THROW 52151, N'Phòng ban đích không tồn tại hoặc đã ngừng hoạt động.', 1;
    DECLARE @ds TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @ds SELECT DISTINCT TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) FROM STRING_SPLIT(@iIds, ',') WHERE TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) IS NOT NULL;
    DELETE d FROM @ds d WHERE NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU t WHERE t.Id = d.Id AND ISNULL(t.IsDeleted, 0) = 0);
    DECLARE @n INT = (SELECT COUNT(*) FROM @ds);
    IF @n = 0 THROW 52152, N'Chưa chọn nhân sự.', 1;
    IF @n > 2000 THROW 52153, N'Mỗi lần chuyển tối đa 2.000 người.', 1;

    DECLARE @lo UNIQUEIDENTIFIER = NEWID(), @gc NVARCHAR(500) = ISNULL(@iGhiChu, N'Chuyển phòng ban (tab Cập nhật phòng ban)');
    BEGIN TRAN;
        -- đơn vị trước, phòng ban sau (phục hồi chạy ngược: phòng ban → đơn vị)
        INSERT dbo.HR_NHANSU_SUANHANH_LS (LoId, NhanSuId, Cot, GiaTriCu, GiaTriMoi, GhiChu, NguoiSua)
        SELECT @lo, t.Id, 'DonViId', CAST(t.DonViId AS VARCHAR(36)), CAST(@dv AS VARCHAR(36)), @gc, @iUserName
        FROM dbo.THONGTINNHANSU t JOIN @ds d ON d.Id = t.Id WHERE t.DonViId IS NULL OR t.DonViId <> @dv;
        INSERT dbo.HR_NHANSU_SUANHANH_LS (LoId, NhanSuId, Cot, GiaTriCu, GiaTriMoi, GhiChu, NguoiSua)
        SELECT @lo, t.Id, 'PhongBanId', CAST(t.PhongBanId AS VARCHAR(36)), CAST(@iPhongBanId AS VARCHAR(36)), @gc, @iUserName
        FROM dbo.THONGTINNHANSU t JOIN @ds d ON d.Id = t.Id WHERE t.PhongBanId IS NULL OR t.PhongBanId <> @iPhongBanId;
        UPDATE t SET DonViId = @dv, PhongBanId = @iPhongBanId, NgaySua = GETDATE(), NguoiSua = @iUserName
        FROM dbo.THONGTINNHANSU t JOIN @ds d ON d.Id = t.Id
        WHERE t.PhongBanId IS NULL OR t.PhongBanId <> @iPhongBanId OR t.DonViId IS NULL OR t.DonViId <> @dv;
        DECLARE @doi INT = @@ROWCOUNT;
    COMMIT;
    SELECT CAST(@lo AS VARCHAR(36)) LoId, @n SoChon, @doi SoDoi,
           (SELECT COUNT(DISTINCT NhanSuId) FROM dbo.HR_NHANSU_SUANHANH_LS WHERE LoId = @lo AND Cot = 'DonViId') SoDoiDonVi;
END
GO
