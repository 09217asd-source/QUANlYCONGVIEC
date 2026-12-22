/* =====================================================================================
   04/12/2026 — Danh sách phiếu thu: dòng «Tổng thu» (hình Drive #72 Group…1059-2, #155 qlv-16).
   SP MỚI chỉ đọc, CÙNG điều kiện lọc với sp_TAICHINH_QUANLYTHU_GetListPaging (SP cũ GIỮ NGUYÊN):
   tổng theo bộ lọc, tách Tiền mặt / Chuyển khoản (PhuongThucThanhToan = 1 là chuyển khoản, còn lại tiền mặt — như SP cũ).
   Chạy giống hệt trên DEV và PROD.
   ===================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_TAICHINH_QUANLYTHU_TongThu
    @iDuAnId UNIQUEIDENTIFIER = NULL,
    @iPhuongThucThanhToan INT = NULL,
    @iTuNgay DATETIME = NULL,
    @iDenNgay DATETIME = NULL,
    @iTextSearch NVARCHAR(4000) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    SELECT SoPhieu        = COUNT(*),
           TongThu        = ISNULL(SUM(ISNULL(TQ.TongThu, 0)), 0),
           SoPhieuTM      = SUM(CASE WHEN ISNULL(TQ.PhuongThucThanhToan, 0) = 1 THEN 0 ELSE 1 END),
           TienMat        = ISNULL(SUM(CASE WHEN ISNULL(TQ.PhuongThucThanhToan, 0) = 1 THEN 0 ELSE ISNULL(TQ.TongThu, 0) END), 0),
           SoPhieuCK      = SUM(CASE WHEN TQ.PhuongThucThanhToan = 1 THEN 1 ELSE 0 END),
           ChuyenKhoan    = ISNULL(SUM(CASE WHEN TQ.PhuongThucThanhToan = 1 THEN ISNULL(TQ.TongThu, 0) ELSE 0 END), 0),
           SoDuAn         = COUNT(DISTINCT TQ.DuAnId)
    FROM dbo.TAICHINH_QUANLYTHU TQ
    WHERE ISNULL(TQ.IsDeleted, 0) = 0
      AND (ISNULL(@iTextSearch, '') = '' OR TQ.SoPhieu LIKE N'%' + @iTextSearch + '%')
      AND (ISNULL(@iDuAnId, 0x0) = 0x0 OR TQ.DuAnId = @iDuAnId)
      AND (@iPhuongThucThanhToan IS NULL OR TQ.PhuongThucThanhToan = @iPhuongThucThanhToan)
      AND (@iTuNgay IS NULL OR DATEDIFF(DAY, @iTuNgay, TQ.NgayChungTu) >= 0)
      AND (@iDenNgay IS NULL OR DATEDIFF(DAY, TQ.NgayChungTu, @iDenNgay) >= 0);
END
GO
