/* =====================================================================================================================
   03/12/2026 — THANG BẢNG LƯƠNG MỘT NGUỒN: ThongTinNhanSu › «Bậc lương & đãi ngộ» đọc đúng Quá trình bậc lương của chức năng Lương
   (HR_QUATRINH_BACLUONG theo cấu hình HR_DM_THANGBANG_LUONG_VTVL / _PHIENBAN / _BAC). Thêm / đổi bậc dùng CHUNG luồng Lương
   (qt-them-goiy XEM → qt-them GHI = sp_HR_QuaTrinhThamNien_Them: bậc · hệ số · Lmin · mức đóng theo phiên bản thang tại «từ ngày»,
   tháng đã chi giữ nguyên chỉ đánh dấu, lịch sử + phục hồi). Bảng cũ NHANSU_DIENBIENBACLUONG / DM_HESOLUONG (rỗng) không dùng nữa.
   Route BE: thuetncn/qt-ns (đọc, quyền Xem của Lương). CREATE OR ALTER — y hệt PROD + DEV.
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HR_QuaTrinhBac_TheoNguoi
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Ns UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.NhanSuId') AS UNIQUEIDENTIFIER);
    IF @Ns IS NULL THROW 51901, N'Thiếu nhân sự.', 1;
    SELECT (SELECT
        HoTen = (SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @Ns),
        Dong = JSON_QUERY(ISNULL((
            SELECT q.Id, TuNgay = CONVERT(VARCHAR(10), q.TuNgay, 23), DenNgay = CONVERT(VARCHAR(10), q.DenNgay, 23),
                   v.MaVTVL, v.TenVTVL, cv.TenChucVu, ChucVuId = q.ChucVuId,
                   Bac = COALESCE(q.BacSo, TRY_CAST(q.BacLuong AS INT)), SoBac = COALESCE(q.TongBac, v.SoBacLuong),
                   HeSo = q.HeSoLuong, Lmin = q.MucLuongCoSo, MucDong = q.MucLuongApDung,
                   Loai = CASE q.LoaiDieuChinh WHEN 1 THEN N'Khởi tạo' WHEN 2 THEN N'Nâng bậc định kỳ' WHEN 3 THEN N'Điều chỉnh' ELSE N'Khác' END,
                   q.LyDo, HienHanh = CAST(CASE WHEN q.TuNgay <= CAST(GETDATE() AS DATE) AND (q.DenNgay IS NULL OR q.DenNgay >= CAST(GETDATE() AS DATE)) THEN 1 ELSE 0 END AS BIT),
                   q.NguoiSua, NgaySua = CONVERT(VARCHAR(16), q.NgaySua, 120)
            FROM dbo.HR_QUATRINH_BACLUONG q
            LEFT JOIN dbo.HR_DM_THANGBANG_LUONG_VTVL v ON v.Id = q.ThangBangLuongVTVLId
            LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = q.ChucVuId
            WHERE q.NhanSuId = @Ns AND ISNULL(q.IsDeleted, 0) = 0
            ORDER BY q.TuNgay DESC FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')),
        -- lương cơ bản hiện tại (= Quá trình thâm niên) để tab nạp lại lưới «Lương cơ bản» sau khi thêm / đổi bậc có ghi Lương CB
        LuongCB = JSON_QUERY(ISNULL((
            SELECT t.Id, NhanSuId = t.NhanSuId, LuongCoBan = CAST(t.LuongCB AS FLOAT), NgayApDung = CONVERT(VARCHAR(10), t.TuNgay, 23), t.GhiChu
            FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = @Ns AND ISNULL(t.IsDeleted, 0) = 0
            ORDER BY t.TuNgay DESC FOR JSON PATH, INCLUDE_NULL_VALUES), '[]'))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
