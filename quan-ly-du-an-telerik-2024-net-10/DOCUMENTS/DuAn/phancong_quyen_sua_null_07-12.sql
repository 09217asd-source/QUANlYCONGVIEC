-- 07/12/2026 — Sửa lỗi dbo.fn_DUAN_PhanCong_Quyen: «SELECT @q = @q | MAX(...)» ra NULL khi người dùng không có dòng
-- DUAN_PHANCONG_QUYEN → chủ trì dự án (bit 1) bị mất quyền phân công (PROD 105/156 cặp chủ trì–dự án).
-- Sửa: ISNULL(MAX(...), 0). Thống nhất DEV = PROD (dùng dbo.fn_HT_LaCeo như bản PROD).
-- Sao lưu: _saoluu_fn_DUAN_PhanCong_Quyen_DEV_truoc_07-12.sql (md5 712ED12C…), _saoluu_fn_DUAN_PhanCong_Quyen_PROD_truoc_07-12.sql (md5 3ED927FD…)
-- Phục hồi: chạy tệp sao lưu tương ứng.
-- Đã chạy: DEV 07/12/2026, PROD 07/12/2026 (xem ghi chú DOCUMENTS/ClaudeMemory/hoso-theodoi-khoiluong-0712.md)
CREATE OR ALTER FUNCTION dbo.fn_DUAN_PhanCong_Quyen (@u NVARCHAR(100), @DuAnId UNIQUEIDENTIFIER) RETURNS TINYINT AS BEGIN
    IF dbo.fn_HT_LaCeo(@u) = 1 RETURN 3;
    DECLARE @Tk UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    IF @Tk IS NULL RETURN 0;
    DECLARE @q TINYINT = 0;
    IF @DuAnId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND NguoiChuTriId = @Tk) SET @q = 1;
    SELECT @q = @q | ISNULL(MAX(CASE WHEN DuocCapLai = 1 THEN 3 ELSE 1 END), 0)
    FROM dbo.DUAN_PHANCONG_QUYEN WHERE TaiKhoanId = @Tk AND TrangThai = 1 AND (DenNgay IS NULL OR DenNgay >= CAST(GETDATE() AS DATE)) AND (DuAnId IS NULL OR DuAnId = @DuAnId);
    RETURN ISNULL(@q, 0);
END
GO
