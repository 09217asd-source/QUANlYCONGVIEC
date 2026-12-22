/* =====================================================================================================================
   03/12/2026 — THỜI VỤ: GỢI Ý BỔ SUNG HỒ SƠ TỪ CHỨNG TỪ CHI TRẢ + ẢNH CCCD (chỉ ghi khi NGƯỜI DÙNG bấm)
   - sp_HR_NSN_ThoiVu_GoiY(@iNhanSuId): (1) CCCD / số tài khoản / ngân hàng mới nhất trên chứng từ chi trả (HR_THOIVU_CHITRA)
     cho các ô hồ sơ ĐANG TRỐNG; (2) ảnh CCCD khớp họ tên (HR_HOSO_CCCD, không dấu / không phân biệt hoa thường) để nhìn và nhập số.
   - sp_HR_NSN_ThoiVu_BuHoSo(@iUserName, @iIds): bù hàng loạt CHỈ ô trống (CCCD, SoTaiKhoan, NganHang) từ chứng từ mới nhất;
     bỏ qua CCCD đã thuộc hồ sơ khác; ghi HR_NHANSU_SUANHANH_LS chung 1 lô → «Hoàn tác lô» (sp_HR_NSN_PhucHoi @iLoId).
   Script không ghi dữ liệu. CREATE OR ALTER — y hệt DEV + PROD.
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_ThoiVu_GoiY
    @iNhanSuId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ten NVARCHAR(255) = (SELECT LTRIM(RTRIM(HoTen)) FROM dbo.THONGTINNHANSU WHERE Id = @iNhanSuId);
    SELECT g.Cot, g.Nhan, g.GiaTri, g.Thang, g.Nam
    FROM dbo.THONGTINNHANSU t
    CROSS APPLY (
        SELECT 'CCCD' Cot, N'Số CCCD' Nhan, x.v GiaTri, x.Thang, x.Nam FROM (SELECT TOP 1 LTRIM(RTRIM(c.CCCD)) v, c.Thang, c.Nam FROM dbo.HR_THOIVU_CHITRA c
            WHERE c.NhanSuId = t.Id AND ISNULL(c.IsDeleted, 0) = 0 AND NULLIF(LTRIM(RTRIM(c.CCCD)), N'') IS NOT NULL ORDER BY c.Nam DESC, c.Thang DESC) x
        WHERE NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NULL
          AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU o WHERE ISNULL(o.IsDeleted, 0) = 0 AND o.Id <> t.Id AND LTRIM(RTRIM(o.CCCD)) = x.v)
        UNION ALL
        SELECT 'SoTaiKhoan', N'Số tài khoản', x.v, x.Thang, x.Nam FROM (SELECT TOP 1 LTRIM(RTRIM(c.SoTaiKhoan)) v, c.Thang, c.Nam FROM dbo.HR_THOIVU_CHITRA c
            WHERE c.NhanSuId = t.Id AND ISNULL(c.IsDeleted, 0) = 0 AND NULLIF(LTRIM(RTRIM(c.SoTaiKhoan)), N'') IS NOT NULL ORDER BY c.Nam DESC, c.Thang DESC) x
        WHERE NULLIF(LTRIM(RTRIM(t.SoTaiKhoan)), N'') IS NULL
        UNION ALL
        SELECT 'NganHang', N'Ngân hàng', x.v, x.Thang, x.Nam FROM (SELECT TOP 1 LTRIM(RTRIM(c.NganHang)) v, c.Thang, c.Nam FROM dbo.HR_THOIVU_CHITRA c
            WHERE c.NhanSuId = t.Id AND ISNULL(c.IsDeleted, 0) = 0 AND NULLIF(LTRIM(RTRIM(c.NganHang)), N'') IS NOT NULL ORDER BY c.Nam DESC, c.Thang DESC) x
        WHERE NULLIF(LTRIM(RTRIM(t.NganHang)), N'') IS NULL
    ) g
    WHERE t.Id = @iNhanSuId;

    SELECT TOP 8 h.DuongDan, h.Mat, h.TenFile, d.MaDuAn
    FROM dbo.HR_HOSO_CCCD h LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = h.DuAnId
    WHERE ISNULL(h.IsDeleted, 0) = 0 AND @ten IS NOT NULL AND h.HoTen COLLATE Vietnamese_CI_AI = @ten COLLATE Vietnamese_CI_AI
    ORDER BY h.Mat, h.NgayTao DESC;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_ThoiVu_BuHoSo
    @iUserName VARCHAR(256), @iIds NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @ds TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @ds SELECT DISTINCT TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) FROM STRING_SPLIT(@iIds, ',') WHERE TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) IS NOT NULL;
    IF NOT EXISTS (SELECT 1 FROM @ds) THROW 52141, N'Chưa chọn nhân sự.', 1;
    IF (SELECT COUNT(*) FROM @ds) > 2000 THROW 52142, N'Mỗi lần tối đa 2.000 người.', 1;

    SELECT t.Id,
           CASE WHEN NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NULL THEN (SELECT TOP 1 LTRIM(RTRIM(c.CCCD)) FROM dbo.HR_THOIVU_CHITRA c WHERE c.NhanSuId = t.Id AND ISNULL(c.IsDeleted, 0) = 0 AND NULLIF(LTRIM(RTRIM(c.CCCD)), N'') IS NOT NULL ORDER BY c.Nam DESC, c.Thang DESC) END vCCCD,
           CASE WHEN NULLIF(LTRIM(RTRIM(t.SoTaiKhoan)), N'') IS NULL THEN (SELECT TOP 1 LTRIM(RTRIM(c.SoTaiKhoan)) FROM dbo.HR_THOIVU_CHITRA c WHERE c.NhanSuId = t.Id AND ISNULL(c.IsDeleted, 0) = 0 AND NULLIF(LTRIM(RTRIM(c.SoTaiKhoan)), N'') IS NOT NULL ORDER BY c.Nam DESC, c.Thang DESC) END vSTK,
           CASE WHEN NULLIF(LTRIM(RTRIM(t.NganHang)), N'') IS NULL THEN (SELECT TOP 1 LTRIM(RTRIM(c.NganHang)) FROM dbo.HR_THOIVU_CHITRA c WHERE c.NhanSuId = t.Id AND ISNULL(c.IsDeleted, 0) = 0 AND NULLIF(LTRIM(RTRIM(c.NganHang)), N'') IS NOT NULL ORDER BY c.Nam DESC, c.Thang DESC) END vNH
    INTO #b FROM dbo.THONGTINNHANSU t JOIN @ds d ON d.Id = t.Id WHERE ISNULL(t.IsDeleted, 0) = 0;
    -- CCCD đã thuộc hồ sơ khác (hoặc trùng nhau trong lô) → không điền
    UPDATE b SET vCCCD = NULL FROM #b b
    WHERE b.vCCCD IS NOT NULL AND (EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU o WHERE ISNULL(o.IsDeleted, 0) = 0 AND o.Id <> b.Id AND LTRIM(RTRIM(o.CCCD)) = b.vCCCD)
                                OR (SELECT COUNT(*) FROM #b x WHERE x.vCCCD = b.vCCCD) > 1);

    DECLARE @lo UNIQUEIDENTIFIER = NEWID(), @gc NVARCHAR(500) = N'Bù từ chứng từ chi trả thời vụ';
    BEGIN TRAN;
        INSERT dbo.HR_NHANSU_SUANHANH_LS (LoId, NhanSuId, Cot, GiaTriCu, GiaTriMoi, GhiChu, NguoiSua)
        SELECT @lo, Id, 'CCCD', NULL, vCCCD, @gc, @iUserName FROM #b WHERE vCCCD IS NOT NULL
        UNION ALL SELECT @lo, Id, 'SoTaiKhoan', NULL, vSTK, @gc, @iUserName FROM #b WHERE vSTK IS NOT NULL
        UNION ALL SELECT @lo, Id, 'NganHang', NULL, vNH, @gc, @iUserName FROM #b WHERE vNH IS NOT NULL;
        UPDATE t SET CCCD = ISNULL(b.vCCCD, t.CCCD), SoTaiKhoan = ISNULL(b.vSTK, t.SoTaiKhoan), NganHang = ISNULL(b.vNH, t.NganHang),
                     NgaySua = GETDATE(), NguoiSua = @iUserName
        FROM dbo.THONGTINNHANSU t JOIN #b b ON b.Id = t.Id
        WHERE b.vCCCD IS NOT NULL OR b.vSTK IS NOT NULL OR b.vNH IS NOT NULL;
        DECLARE @nguoi INT = @@ROWCOUNT;
    COMMIT;
    SELECT CAST(@lo AS VARCHAR(36)) LoId, (SELECT COUNT(*) FROM @ds) SoChon, @nguoi SoNguoi,
           (SELECT COUNT(*) FROM dbo.HR_NHANSU_SUANHANH_LS WHERE LoId = @lo) SoO;
END
GO
