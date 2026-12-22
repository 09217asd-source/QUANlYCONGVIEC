/* 12/12/2026 — Xoá hẳn đơn vị «SÂN TẬP GOLF NHẬT LÂM» (đã xoá mềm từ 31/12/2025) + 9 hàng hoá thử của đơn vị này.
   Chủ dự án: «bỏ luôn trên PROD SÂN TẬP GOLF NHẬT LÂM và những thứ liên quan» → «Xoá hẳn».
   Rà PROD trước khi chạy: không tài khoản / nhân sự / phòng ban / dự án / chấm công / lương / cấu hình nào gắn Golf (80 khoá ngoại tới DM_DONVI = 0 dòng);
   9 hàng hoá không nơi nào dùng (bảng bán hàng trống). Menu Bán hàng GIỮ NGUYÊN (Hàng hóa còn dùng cho đơn vị khác).
   Chỉ chạy PROD (DEV giữ dữ liệu thử). Đã chạy PROD 12/12/2026.
   Idempotent: sao lưu chỉ tạo một lần; xoá khi còn dòng. */
SET XACT_ABORT ON;
DECLARE @G UNIQUEIDENTIFIER = '6AF7E7B5-356E-42D1-B31C-8F3B194B761B';
IF OBJECT_ID('dbo._bk_DM_DONVI_golf_20261212') IS NULL
    SELECT * INTO dbo._bk_DM_DONVI_golf_20261212 FROM dbo.DM_DONVI WHERE Id = @G;
IF OBJECT_ID('dbo._bk_DM_HANGHOA_golf_20261212') IS NULL
    SELECT * INTO dbo._bk_DM_HANGHOA_golf_20261212 FROM dbo.DM_HANGHOA WHERE DonViId = @G;
BEGIN TRAN;
    DELETE FROM dbo.DM_HANGHOA WHERE DonViId = @G;
    DELETE FROM dbo.DM_DONVI WHERE Id = @G;
COMMIT;
GO
/* PHỤC HỒI:
(bảng khoá GUID, không cần IDENTITY_INSERT)
INSERT INTO dbo.DM_DONVI SELECT * FROM dbo._bk_DM_DONVI_golf_20261212 WHERE Id NOT IN (SELECT Id FROM dbo.DM_DONVI);
INSERT INTO dbo.DM_HANGHOA SELECT * FROM dbo._bk_DM_HANGHOA_golf_20261212 WHERE Id NOT IN (SELECT Id FROM dbo.DM_HANGHOA);
*/
