/* 10/12/2026 (chủ dự án «Bổ sung đi — cho phép chấm công / sửa ngay trong bảng»): Bảng tháng điểm danh trả thêm DaChot
   (sổ Chấm công dự án tháng đó đã chốt → khoá sửa trong bảng, thẻ «Chưa chốt»). Chỉ đọc thêm 1 cột, không đổi dữ liệu.
   Cần chạy SAU diemdanh_bangthang_10-12.sql. Idempotent (có dấu BANG-THANG-CHOT-1012 thì bỏ qua).
   Đã chạy: DEV + PROD 10/12/2026 (chủ dự án «ghi lên PROD trước rồi deploy sau») — md5 sp_CL_CHAMNHANH DEV = PROD 9E85C8A01B9B39C9C1F76965A060B240; sao lưu PROD trước: _bk_sp_CL_CHAMNHANH_PROD_truoc_chot_20261210.sql (md5 88344A87…) */
SET NOCOUNT ON;
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_CL_CHAMNHANH'));
IF @d IS NULL THROW 51990, N'Chưa có sp_CL_CHAMNHANH.', 1;
IF CHARINDEX(N'BANG-THANG-CHOT-1012', @d) = 0
BEGIN
    DECLARE @cu NVARCHAR(200) = N'DAY(@btC) AS SoNgay, CONVERT(VARCHAR(10), @HomNay, 23) AS HomNay,';
    IF (LEN(@d) - LEN(REPLACE(@d, @cu, N''))) / LEN(@cu) <> 1 THROW 51991, N'Không tìm thấy đúng 1 chỗ chèn (chạy diemdanh_bangthang_10-12.sql trước).', 1;
    SET @d = REPLACE(@d, @cu, N'DAY(@btC) AS SoNgay, CONVERT(VARCHAR(10), @HomNay, 23) AS HomNay, dbo.fn_CL_BM12_DaChot(@DuAnId, @btT) AS DaChot /* BANG-THANG-CHOT-1012 */,');
    DECLARE @p INT = PATINDEX(N'%CREATE%PROC%', @d);
    SET @d = STUFF(@d, @p, 6, N'ALTER');
    EXEC (@d);
END
