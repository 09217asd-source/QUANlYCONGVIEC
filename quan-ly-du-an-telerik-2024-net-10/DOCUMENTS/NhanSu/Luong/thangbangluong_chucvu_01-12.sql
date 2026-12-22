/* 01/12/2026 — THANG BẢNG LƯƠNG ↔ DANH MỤC CHỨC VỤ (vị trí việc làm của hệ thống = DM_CHUCVU, màn «Vị trí việc làm»).
   Một dòng thang (HR_DM_THANGBANG_LUONG_VTVL) gắn NHIỀU chức vụ qua DM_CHUCVU.ThangBangLuongVTVLId (mỗi chức vụ thuộc một thang)
   — chính liên kết công thức lương dùng để dò ngạch bậc. Sheet «Thang bảng lương» của Sổ lương: ô «Chức danh áp dụng» chọn nhiều.
   @ThamSo: {} → danh sách chức vụ + thang đang gắn · {VTVLId, ChucVuIds:[...], Luu:1} → gắn đúng các chức vụ đã chọn
   (chức vụ đang thuộc thang này mà bỏ chọn → bỏ gắn; chức vụ đang ở thang khác → chuyển sang thang này).
   Cầu nối tbl-cv (đọc) / tbl-cv-luu (ghi). PROD + DEV. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_ThangBangLuong_ChucVu
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @V UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.VTVLId') AS UNIQUEIDENTIFIER), @Luu BIT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.Luu') AS BIT), 0);
    IF @Luu = 1
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.HR_DM_THANGBANG_LUONG_VTVL WHERE Id = @V AND ISNULL(IsDeleted, 0) = 0) THROW 50021, N'Không tìm thấy dòng thang bảng lương.', 1;
        DECLARE @Chon TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @Chon SELECT DISTINCT TRY_CAST(value AS UNIQUEIDENTIFIER) FROM OPENJSON(@ThamSo, '$.ChucVuIds') WHERE TRY_CAST(value AS UNIQUEIDENTIFIER) IS NOT NULL;
        BEGIN TRAN;
        UPDATE c SET ThangBangLuongVTVLId = NULL, NgaySua = GETDATE(), NguoiSua = @Nguoi
        FROM dbo.DM_CHUCVU c WHERE c.ThangBangLuongVTVLId = @V AND NOT EXISTS (SELECT 1 FROM @Chon x WHERE x.Id = c.Id);
        UPDATE c SET ThangBangLuongVTVLId = @V, NgaySua = GETDATE(), NguoiSua = @Nguoi
        FROM dbo.DM_CHUCVU c JOIN @Chon x ON x.Id = c.Id WHERE ISNULL(c.ThangBangLuongVTVLId, '00000000-0000-0000-0000-000000000000') <> @V;
        COMMIT;
    END
    SELECT (SELECT
        ChucVu = JSON_QUERY((SELECT c.Id, c.MaChucVu, c.TenChucVu, VTVLId = c.ThangBangLuongVTVLId, v.TenVTVL,
                    SoNhanSu = (SELECT COUNT(*) FROM dbo.THONGTINNHANSU n WHERE n.ChucVuId = c.Id AND ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(n.IsActived, 0) = 1)
                 FROM dbo.DM_CHUCVU c LEFT JOIN dbo.HR_DM_THANGBANG_LUONG_VTVL v ON v.Id = c.ThangBangLuongVTVLId
                 WHERE ISNULL(c.IsDeleted, 0) = 0 ORDER BY ISNULL(c.CapDo, 99), c.TenChucVu FOR JSON PATH, INCLUDE_NULL_VALUES))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
