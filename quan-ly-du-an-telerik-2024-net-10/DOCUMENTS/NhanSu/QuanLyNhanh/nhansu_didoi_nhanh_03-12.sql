/* =====================================================================================================================
   03/12/2026 — DI DỜI NHANH NHÂN SỰ sang PHÒNG BAN / ĐƠN VỊ khác (tab «Cập nhật phòng ban»)
   Nâng cấp sp_HR_NSN_ChuyenPhong (giữ nguyên chữ ký cũ, chỉ THÊM tham số cuối có mặc định → mọi lời gọi cũ chạy như trước):
     @iDonViId   : chuyển sang ĐƠN VỊ khác khi không chọn phòng (phòng ban cũ không thuộc đơn vị mới → bỏ trống, ghi nhật ký)
     @iChiXem = 1: XEM TRƯỚC — chỉ đếm tác động, KHÔNG ghi.
   Chỉ đổi THONGTINNHANSU.DonViId / PhongBanId. Tài khoản đăng nhập, lương, hợp đồng, chấm công KHÔNG đổi.
   Mỗi lần = 1 lô trong HR_NHANSU_SUANHANH_LS → «Hoàn tác» cả lô bằng sp_HR_NSN_PhucHoi @iLoId (có sẵn).
   sp_HR_NSN_ChuyenPhong_Lo: các lô chuyển gần đây (để xem lại / hoàn tác). CREATE OR ALTER — y hệt DEV + PROD. Script không ghi dữ liệu.
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_ChuyenPhong
    @iUserName VARCHAR(256), @iIds NVARCHAR(MAX), @iPhongBanId UNIQUEIDENTIFIER = NULL, @iGhiChu NVARCHAR(500) = NULL,
    @iDonViId UNIQUEIDENTIFIER = NULL, @iChiXem BIT = 0
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @dv UNIQUEIDENTIFIER;
    IF @iPhongBanId IS NOT NULL
    BEGIN
        SELECT @dv = DonViId FROM dbo.DM_PHONGBAN WHERE Id = @iPhongBanId AND IsDeleted = 0 AND IsActived = 1;
        IF @dv IS NULL THROW 52151, N'Phòng ban đích không tồn tại hoặc đã ngừng hoạt động.', 1;
        IF @iDonViId IS NOT NULL AND @iDonViId <> @dv THROW 52154, N'Phòng ban đích không thuộc đơn vị đã chọn.', 1;
    END
    ELSE
    BEGIN
        IF @iDonViId IS NULL THROW 52155, N'Chọn đơn vị hoặc phòng ban đích.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.DM_DONVI WHERE Id = @iDonViId AND ISNULL(IsDeleted, 0) = 0 AND IsActived = 1)
            THROW 52156, N'Đơn vị đích không tồn tại hoặc đang ngừng hoạt động.', 1;
        SET @dv = @iDonViId;
    END
    DECLARE @ds TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @ds SELECT DISTINCT TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) FROM STRING_SPLIT(@iIds, ',') WHERE TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) IS NOT NULL;
    DELETE d FROM @ds d WHERE NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU t WHERE t.Id = d.Id AND ISNULL(t.IsDeleted, 0) = 0);
    DECLARE @n INT = (SELECT COUNT(*) FROM @ds);
    IF @n = 0 THROW 52152, N'Chưa chọn nhân sự.', 1;
    IF @n > 2000 THROW 52153, N'Mỗi lần chuyển tối đa 2.000 người.', 1;

    -- giá trị mới từng người: phòng đích nếu có; nếu chỉ chọn đơn vị → giữ phòng khi phòng thuộc đơn vị mới, ngược lại bỏ trống
    SELECT t.Id, t.DonViId DvCu, t.PhongBanId PbCu, @dv DvMoi,
           CASE WHEN @iPhongBanId IS NOT NULL THEN @iPhongBanId WHEN p.DonViId = @dv THEN t.PhongBanId ELSE NULL END PbMoi
    INTO #x FROM dbo.THONGTINNHANSU t JOIN @ds d ON d.Id = t.Id LEFT JOIN dbo.DM_PHONGBAN p ON p.Id = t.PhongBanId;

    IF @iChiXem = 1
    BEGIN
        SELECT @n SoChon,
               SUM(CASE WHEN DvCu IS NULL OR DvCu <> DvMoi THEN 1 ELSE 0 END) SoDoiDonVi,
               SUM(CASE WHEN PbMoi IS NOT NULL AND (PbCu IS NULL OR PbCu <> PbMoi) THEN 1 ELSE 0 END) SoDoiPhong,
               SUM(CASE WHEN PbCu IS NOT NULL AND PbMoi IS NULL THEN 1 ELSE 0 END) SoBoPhong,
               SUM(CASE WHEN ISNULL(CAST(DvCu AS VARCHAR(36)), '') = CAST(DvMoi AS VARCHAR(36)) AND ISNULL(CAST(PbCu AS VARCHAR(36)), '') = ISNULL(CAST(PbMoi AS VARCHAR(36)), '') THEN 1 ELSE 0 END) SoKhongDoi,
               (SELECT COUNT(*) FROM dbo.TAIKHOAN k JOIN #x x ON x.Id = k.NhanSuId WHERE ISNULL(k.IsDeleted, 0) = 0 AND (k.DonViId IS NULL OR k.DonViId <> x.DvMoi)) SoTaiKhoanKhacDonVi
        FROM #x;
        RETURN;
    END

    DECLARE @lo UNIQUEIDENTIFIER = NEWID(), @gc NVARCHAR(500) = ISNULL(@iGhiChu, CASE WHEN @iPhongBanId IS NULL THEN N'Chuyển đơn vị (tab Cập nhật phòng ban)' ELSE N'Chuyển phòng ban (tab Cập nhật phòng ban)' END);
    BEGIN TRAN;
        -- đơn vị trước, phòng ban sau (phục hồi chạy ngược: phòng ban → đơn vị)
        INSERT dbo.HR_NHANSU_SUANHANH_LS (LoId, NhanSuId, Cot, GiaTriCu, GiaTriMoi, GhiChu, NguoiSua)
        SELECT @lo, Id, 'DonViId', CAST(DvCu AS VARCHAR(36)), CAST(DvMoi AS VARCHAR(36)), @gc, @iUserName FROM #x WHERE DvCu IS NULL OR DvCu <> DvMoi;
        INSERT dbo.HR_NHANSU_SUANHANH_LS (LoId, NhanSuId, Cot, GiaTriCu, GiaTriMoi, GhiChu, NguoiSua)
        SELECT @lo, Id, 'PhongBanId', CAST(PbCu AS VARCHAR(36)), CAST(PbMoi AS VARCHAR(36)), @gc, @iUserName FROM #x
        WHERE ISNULL(CAST(PbCu AS VARCHAR(36)), '') <> ISNULL(CAST(PbMoi AS VARCHAR(36)), '');
        UPDATE t SET DonViId = x.DvMoi, PhongBanId = x.PbMoi, NgaySua = GETDATE(), NguoiSua = @iUserName
        FROM dbo.THONGTINNHANSU t JOIN #x x ON x.Id = t.Id
        WHERE x.DvCu IS NULL OR x.DvCu <> x.DvMoi OR ISNULL(CAST(x.PbCu AS VARCHAR(36)), '') <> ISNULL(CAST(x.PbMoi AS VARCHAR(36)), '');
        DECLARE @doi INT = @@ROWCOUNT;
    COMMIT;
    SELECT CAST(@lo AS VARCHAR(36)) LoId, @n SoChon, @doi SoDoi,
           (SELECT COUNT(DISTINCT NhanSuId) FROM dbo.HR_NHANSU_SUANHANH_LS WHERE LoId = @lo AND Cot = 'DonViId') SoDoiDonVi;
END
GO

/* Các lô chuyển đơn vị / phòng ban gần đây */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_ChuyenPhong_Lo
    @iSoLo INT = 30
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP (@iSoLo) CAST(l.LoId AS VARCHAR(36)) LoId, MIN(l.NgaySua) NgaySua, MIN(l.NguoiSua) NguoiSua, MIN(l.GhiChu) GhiChu,
           COUNT(DISTINCT l.NhanSuId) SoNguoi, SUM(CASE WHEN l.DaPhucHoi = 1 THEN 1 ELSE 0 END) SoODaPhucHoi, COUNT(*) SoO,
           MAX(CASE WHEN l.Cot = 'PhongBanId' THEN l.GiaTriMoi END) PhongMoiId, MAX(CASE WHEN l.Cot = 'DonViId' THEN l.GiaTriMoi END) DonViMoiId,
           MAX(pb.TenGoi) PhongMoi, MAX(dv.TenGoi) DonViMoi
    FROM dbo.HR_NHANSU_SUANHANH_LS l
    LEFT JOIN dbo.DM_PHONGBAN pb ON l.Cot = 'PhongBanId' AND pb.Id = TRY_CAST(l.GiaTriMoi AS UNIQUEIDENTIFIER)
    LEFT JOIN dbo.DM_DONVI dv ON l.Cot = 'DonViId' AND dv.Id = TRY_CAST(l.GiaTriMoi AS UNIQUEIDENTIFIER)
    WHERE l.LoId IS NOT NULL
    GROUP BY l.LoId
    HAVING SUM(CASE WHEN l.Cot IN ('DonViId', 'PhongBanId') THEN 0 ELSE 1 END) = 0   -- lô chỉ đổi đơn vị / phòng ban
    ORDER BY MIN(l.NgaySua) DESC;
END
GO
