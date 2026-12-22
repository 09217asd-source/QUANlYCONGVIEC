/* 01/12/2026 — BẢNG CHUNG «XẾP LƯƠNG THEO THANG BẬC»: đối chiếu ngạch bậc (sheet THANG BẢNG LƯƠNG TỪ 1.1.26) ↔ nhân viên ↔ công thức lương.
   Mỗi nhân viên (chính thức / thử việc / tập sự tại tháng):
     Thang (VTVL)  = HR_QUATRINH_BACLUONG.ThangBangLuongVTVLId, thiếu thì DM_CHUCVU.ThangBangLuongVTVLId của chức vụ
     Bậc, hệ số    = quá trình bậc lương có hiệu lực tại cuối tháng (thiếu số bậc thì dò hệ số trong thang)
     Lmin          = HR_DM_MUCLUONG_COSO có hiệu lực tại cuối tháng (sheet «các mức lương MIN»)
     Mức theo thang = hệ số × Lmin  ·  Lương CB đang dùng (E) = HR_LUONG_THAMSO_NHANSU tại tháng  ·  Chênh = E − mức theo thang
     Mốc xét tăng bậc kế tiếp = NgayDuKienTangBac của quá trình, hoặc TuNgay + số năm xét nâng bậc của thang.
   Cầu nối /Payroll/TncnApi/xl-thangbac. Chỉ đọc. Giống nhau PROD + DEV. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_BangXepLuong_ThangBac
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT);
    DECLARE @dau DATE = DATEFROMPARTS(@Nam, @Thang, 1); DECLARE @cuoi DATE = EOMONTH(@dau);
    -- Lmin = mức lương cơ sở có hiệu lực tại cuối tháng (HR_DM_MUCLUONG_COSO, theo sheet «các mức lương MIN»); thiếu thì cấu hình tháng
    DECLARE @Lmin DECIMAL(18,2) = COALESCE(
        (SELECT TOP 1 MucLuongCoSo FROM dbo.HR_DM_MUCLUONG_COSO WHERE ISNULL(IsDeleted, 0) = 0 AND TuNgay <= @cuoi AND (DenNgay IS NULL OR DenNgay >= @cuoi) ORDER BY TuNgay DESC),
        (SELECT TOP 1 LuongToiThieuVung FROM dbo.HR_CAUHINH_LUONG WHERE ISNULL(IsDeleted, 0) = 0 AND (Nam < @Nam OR (Nam = @Nam AND Thang <= @Thang)) ORDER BY Nam DESC, Thang DESC));
    SELECT (SELECT
        Lmin = @Lmin,
        Thang = JSON_QUERY((SELECT v.Id, v.MaVTVL, v.TenVTVL, v.ThuTu, v.MucTangMoiBac, v.SoNamXetNangBac,
                    Bac = JSON_QUERY((SELECT b.ThuTuBac, b.GiaTriBac FROM dbo.HR_DM_THANGBANG_LUONG_BAC b WHERE b.VTVLId = v.Id AND ISNULL(b.IsDeleted, 0) = 0 ORDER BY b.ThuTuBac FOR JSON PATH))
             FROM dbo.HR_DM_THANGBANG_LUONG_VTVL v WHERE ISNULL(v.IsDeleted, 0) = 0 ORDER BY v.ThuTu FOR JSON PATH)),
        Dong = JSON_QUERY((
            SELECT n.Id AS NhanSuId, n.HoTen, n.MaNhanSu, cv.TenChucVu AS ChucVu, LT.LoaiNhanVienId,
                   v.MaVTVL, v.TenVTVL,
                   Bac = COALESCE(q.BacSo, bx.ThuTuBac), TongBac = COALESCE(q.TongBac, v.SoBacLuong),
                   HeSo = q.HeSoLuong, Lmin = @Lmin,
                   MucTheoThang = ROUND(q.HeSoLuong * @Lmin, 0),
                   LuongCB = ts.LuongCB, Chenh = ts.LuongCB - ROUND(q.HeSoLuong * @Lmin, 0),
                   ComNgay = ts.MucComTruaNgay, TyLeXang = ts.TyLeXangXe,
                   QuaTrinhTu = CONVERT(VARCHAR(10), q.TuNgay, 23),
                   TangBacKeTiep = CONVERT(VARCHAR(10), COALESCE(q.NgayDuKienTangBac, DATEADD(YEAR, ISNULL(v.SoNamXetNangBac, 3), q.TuNgay)), 23),
                   ThamSoTu = CONVERT(VARCHAR(10), ts.TuNgay, 23)
            FROM dbo.THONGTINNHANSU n
            CROSS APPLY dbo.fn_HR_NhanSu_LoaiTaiNgay(n.Id, @cuoi) LT
            LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = n.ChucVuId
            OUTER APPLY (SELECT TOP 1 x.* FROM dbo.HR_QUATRINH_BACLUONG x WHERE x.NhanSuId = n.Id AND ISNULL(x.IsDeleted, 0) = 0 AND x.TuNgay <= @cuoi
                         AND (x.DenNgay IS NULL OR x.DenNgay >= @dau) ORDER BY x.TuNgay DESC, x.NgayTao DESC) q
            LEFT JOIN dbo.HR_DM_THANGBANG_LUONG_VTVL v ON v.Id = COALESCE(q.ThangBangLuongVTVLId, cv.ThangBangLuongVTVLId)
            OUTER APPLY (SELECT TOP 1 b.ThuTuBac FROM dbo.HR_DM_THANGBANG_LUONG_BAC b WHERE b.VTVLId = v.Id AND ISNULL(b.IsDeleted, 0) = 0
                         ORDER BY ABS(b.GiaTriBac - ISNULL(q.HeSoLuong, 0))) bx
            OUTER APPLY (SELECT TOP 1 t.* FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = n.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.TuNgay <= @cuoi ORDER BY t.TuNgay DESC) ts
            WHERE ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(LT.LoaiNhanVienId, 1) IN (1, 2, 4)
              AND (ts.Id IS NOT NULL OR q.Id IS NOT NULL)
              AND (n.NgayVaoCty IS NULL OR n.NgayVaoCty <= @cuoi) AND (n.NgayKetThucHopDong IS NULL OR n.NgayKetThucHopDong >= @dau)
            ORDER BY v.ThuTu, q.HeSoLuong DESC, n.HoTen
            FOR JSON PATH))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
END
GO
