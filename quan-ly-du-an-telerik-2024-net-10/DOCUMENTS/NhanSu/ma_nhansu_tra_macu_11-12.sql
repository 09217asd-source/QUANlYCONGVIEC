/* ma_nhansu_tra_macu_11-12.sql — tra hồ sơ theo MÃ CŨ sau khi đổi mã nhân sự theo quy cách (11/12/2026, chủ dự án «Chốt, chạy PROD» + «làm tiếp»)
   File Excel / dữ liệu cũ còn ghi mã trước khi đổi (00020, TV-123, CTV-<CCCD>…) → vẫn ra đúng người.
   dbo.fn_HR_NhanSu_TheoMa(@Ma): mã hiện tại trước, không có thì mã cũ trong HR_NHANSU_MACU (lần chưa phục hồi, mới nhất).
   dbo.sp_HR_NhanSu_TheoMa @Ma: cùng hàm, trả cột Id — cho C# (repository chỉ gọi được thủ tục).
   Dùng ở: sp_HR_SOLUONG_CheDo (vá trong ma_nhansu_tra_macu_va_sp_11-12.py) + C# import Bảng lương chỉnh lý (BangLuongChinhLyService).
   Idempotent. Đã chạy: DEV 11/12/2026 · PROD 11/12/2026 */
CREATE OR ALTER FUNCTION dbo.fn_HR_NhanSu_TheoMa (@Ma NVARCHAR(100))
RETURNS UNIQUEIDENTIFIER
AS
BEGIN
    DECLARE @Id UNIQUEIDENTIFIER, @m NVARCHAR(100) = NULLIF(LTRIM(RTRIM(@Ma)), N'');
    IF @m IS NULL RETURN NULL;
    SELECT TOP 1 @Id = Id FROM dbo.THONGTINNHANSU WHERE MaNhanSu = @m AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao;
    IF @Id IS NULL
        SELECT TOP 1 @Id = h.NhanSuId FROM dbo.HR_NHANSU_MACU h JOIN dbo.THONGTINNHANSU n ON n.Id = h.NhanSuId AND ISNULL(n.IsDeleted, 0) = 0
         WHERE h.MaCu = @m AND h.PhucHoiLuc IS NULL ORDER BY h.Id DESC;
    RETURN @Id;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_NhanSu_TheoMa @Ma NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id = dbo.fn_HR_NhanSu_TheoMa(@Ma);
END
GO
