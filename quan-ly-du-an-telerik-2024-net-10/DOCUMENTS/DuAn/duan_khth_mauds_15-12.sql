/* duan_khth_mauds_15-12.sql — Cập nhật dự án › 03. Kế hoạch thực hiện: «CHÉP KẾ HOẠCH TỪ DỰ ÁN KHÁC» (như mẫu dự án MS Project / Asana).
   Chủ dự án 15/12 «làm tiếp tab Kế hoạch» (nguyên tắc ít thao tác: lập kế hoạch dự án mới từ dự án tương tự trong vài giây).
   - sp_DUAN_KHTH_MauDs (CHỈ ĐỌC): danh sách dự án KHÁC đã có kế hoạch thực hiện (DUAN_KEHOACH_THUCHIEN) để chọn làm mẫu —
     số hạng mục, số công việc, tổng chi phí kế hoạch, khoảng thời gian, lần sửa cuối, số công việc trùng danh mục với dự án đang mở (gợi ý «tương tự»).
     Phạm vi: @iTatCa = 1 (người thấy 100% dự án, BE quyết) thì mọi dự án; ngược lại chỉ dự án trong fn_DUAN_PhamViCuaToi(@iNguoi).
     Nội dung mẫu đọc qua route sẵn có khth-doc (BE kiểm TrongPhamViDuAn); chép chỉ xảy ra trên màn hình, người dùng bấm «Lưu» như sửa tay.
   Idempotent. Đã chạy: DEV + PROD ✓ 15/12 (chủ dự án «Chạy PROD»). Không ghi dữ liệu.
   Phục hồi: DROP PROCEDURE dbo.sp_DUAN_KHTH_MauDs.
*/
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHTH_MauDs
    @iDuAnId UNIQUEIDENTIFIER,
    @iNguoi  NVARCHAR(100) = NULL,
    @iTatCa  BIT = 0,
    @iTim    NVARCHAR(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @tim NVARCHAR(210) = N'%' + NULLIF(LTRIM(RTRIM(ISNULL(@iTim, N''))), N'') + N'%';
    SELECT CAST(k.DuAnId AS VARCHAR(36)) Id, da.MaDuAn, da.TenDuAn,
           SUM(CASE WHEN k.ChaId IS NULL THEN 1 ELSE 0 END) SoHangMuc,
           SUM(CASE WHEN k.ChaId IS NOT NULL THEN 1 ELSE 0 END) SoViec,
           CAST(SUM(CASE WHEN k.ChaId IS NOT NULL THEN ISNULL(k.ChiPhi, 0) ELSE 0 END) AS FLOAT) ChiPhi,
           CONVERT(VARCHAR(10), MIN(CAST(k.TuNgay AS DATE)), 23) TuNgay,
           CONVERT(VARCHAR(10), MAX(CAST(k.DenNgay AS DATE)), 23) DenNgay,
           CONVERT(VARCHAR(10), MAX(k.NgaySua), 23) SuaLuc,
           SUM(CASE WHEN k.ChaId IS NOT NULL AND m.CongViecId IS NOT NULL THEN 1 ELSE 0 END) TrungCv
    INTO #m
    FROM dbo.DUAN_KEHOACH_THUCHIEN k
    JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = k.DuAnId AND ISNULL(da.IsDeleted, 0) = 0
    LEFT JOIN (SELECT DISTINCT CongViecId FROM dbo.DUAN_KEHOACH_THUCHIEN WHERE DuAnId = @iDuAnId AND CongViecId IS NOT NULL) m ON m.CongViecId = k.CongViecId
    WHERE k.DuAnId <> ISNULL(@iDuAnId, '00000000-0000-0000-0000-000000000000')
      AND (@iTatCa = 1 OR k.DuAnId IN (SELECT DuAnId FROM dbo.fn_DUAN_PhamViCuaToi(@iNguoi)))
      AND (@tim IS NULL OR da.MaDuAn LIKE @tim COLLATE Latin1_General_CI_AI OR da.TenDuAn LIKE @tim COLLATE Latin1_General_CI_AI)
    GROUP BY k.DuAnId, da.MaDuAn, da.TenDuAn
    HAVING SUM(CASE WHEN k.ChaId IS NOT NULL THEN 1 ELSE 0 END) > 0;
    SELECT (SELECT TOP 60 * FROM #m ORDER BY TrungCv DESC, SuaLuc DESC FOR JSON PATH) AS Json;
END
GO
