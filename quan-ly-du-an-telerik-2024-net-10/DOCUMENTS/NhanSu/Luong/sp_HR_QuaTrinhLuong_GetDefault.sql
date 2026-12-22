/* 30/11/2026 — sp_HR_QuaTrinhLuong_GetDefault: code gọi (ThongTinNhanSuService.GetDefault → popup thêm quá trình lương) nhưng PROD/DEV
   đều thiếu nên popup mở ra trống. Gợi ý giá trị mặc định theo nguyên tắc point-in-time:
   - dòng HR_QUATRINH_BACLUONG có TuNgay muộn nhất còn hiệu lực tại @TuNgay (không có thì dòng mới nhất);
   - LTTV (HR_CAUHINH_LUONG.LuongToiThieuVung) của tháng @TuNgay (không có thì tháng gần nhất trước đó);
   - MucLuongApDung = HeSoLuong × LTTV. Chỉ đọc. Tạo y hệt PROD + DEV. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_QuaTrinhLuong_GetDefault
    @NhanSuId uniqueidentifier, @TuNgay datetime = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @TuNgay = ISNULL(@TuNgay, GETDATE());
    DECLARE @LTTV decimal(18,2) = (SELECT TOP 1 LuongToiThieuVung FROM dbo.HR_CAUHINH_LUONG
        WHERE ISNULL(IsDeleted,0) = 0 AND Nam * 100 + Thang <= YEAR(@TuNgay) * 100 + MONTH(@TuNgay)
        ORDER BY Nam DESC, Thang DESC);
    SELECT n.Id AS NhanSuId, n.MaNhanSu, n.HoTen,
           COALESCE(q.ChucVuId, n.ChucVuId) AS ChucVuId, cv.TenChucVu,
           q.BacLuong, CAST(q.HeSoLuong AS decimal(18,4)) AS HeSoLuong,
           CAST(NULL AS uniqueidentifier) AS LuongCoBanId,
           CAST(ISNULL(@LTTV, q.MucLuongCoSo) AS decimal(18,2)) AS MucLuongCoBan,
           q.CongThucLuongId, q.LoaiCongThuc, q.TenCongThuc,
           CAST(CASE WHEN q.HeSoLuong IS NOT NULL AND @LTTV IS NOT NULL THEN ROUND(q.HeSoLuong * @LTTV, 0) ELSE q.MucLuongApDung END AS decimal(18,2)) AS MucLuongApDung
    FROM dbo.THONGTINNHANSU n
    OUTER APPLY (SELECT TOP 1 * FROM dbo.HR_QUATRINH_BACLUONG x
                 WHERE x.NhanSuId = n.Id AND ISNULL(x.IsDeleted,0) = 0
                 ORDER BY CASE WHEN x.TuNgay <= @TuNgay AND (x.DenNgay IS NULL OR x.DenNgay >= @TuNgay) THEN 0 ELSE 1 END, x.TuNgay DESC) q
    LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = COALESCE(q.ChucVuId, n.ChucVuId)
    WHERE n.Id = @NhanSuId;
END
GO
