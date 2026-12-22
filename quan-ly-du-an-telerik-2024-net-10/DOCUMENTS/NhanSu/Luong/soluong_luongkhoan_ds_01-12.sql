/* 01/12/2026 — Sổ lương: nguồn sheet «Lương CTV» / «Thời vụ» / phiếu lương CTV = LƯƠNG KHOÁN ĐÃ LƯU (HR_LUONGKHOAN_THANG, một nguồn với bảng lương),
   không dùng sp_HR_LuongKhoan_GetListPaging (màn Lương khoán — tính lại theo công, ra 0 khi chưa có giờ công, liệt kê cả người chưa có dòng khoán).
   Mỗi dòng: người, loại tại tháng (fn_HR_NhanSu_LoaiTaiNgay), phòng, mức khoán, ngày công, thành tiền, tăng thêm, thực lãnh, ghi chú.
   Cầu nối /Payroll/TncnApi/lk-ds (đọc). PROD + DEV. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_SOLUONG_LuongKhoan
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT);
    IF @Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12 THROW 50311, N'Chọn kỳ (tháng/năm).', 1;
    DECLARE @cuoi DATE = EOMONTH(DATEFROMPARTS(@Nam, @Thang, 1));
    SELECT (SELECT (
        SELECT u.* FROM (
        SELECT l.Id, l.NhanSuId, n.HoTen, n.MaNhanSu, TenPhongBan = pb.TenGoi, n.DonViId,
               LoaiNhanVienId = COALESCE(lt.LoaiNhanVienId, l.LoaiNhanVienId, n.LoaiNhanVienId), LoaiDongKhoan = l.LoaiNhanVienId,
               ViecKhoan = cv.TenChucVu, l.MucTienCongKhoan, l.SoNgayCong, l.SoNgayLamViecQuyDinh, l.ThanhTien, l.NgayNghiTangThem, l.TongThucLanh, l.GhiChu,
               l.IsKhoaDuLieu, Nam = l.Nam, Thang = l.Thang, DuKien = CAST(0 AS BIT), ThuTu = ISNULL(n.ThuTu, 1000000)
        FROM dbo.HR_LUONGKHOAN_THANG l
        JOIN dbo.THONGTINNHANSU n ON n.Id = l.NhanSuId AND ISNULL(n.IsDeleted, 0) = 0
        LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = n.PhongBanId
        LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = n.ChucVuId
        OUTER APPLY (SELECT TOP 1 x.LoaiNhanVienId FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(n.Id, @cuoi) x) lt
        WHERE l.Nam = @Nam AND l.Thang = @Thang AND ISNULL(l.IsDeleted, 0) = 0
        UNION ALL
        -- [01/12] DỰ KIẾN: CTV còn làm trong tháng (fn_HR_NhanSu_LamTrongKy) mà tháng chưa có dòng khoán → mức khoán theo QUÁ TRÌNH THÂM NIÊN
        --         (HR_LUONG_THAMSO_NHANSU.LuongCB hiệu lực cuối tháng; chưa có → mức khoán gần nhất), đủ mức, chưa trừ tạm ứng.
        --         [02/12] Khoán theo việc / thời vụ (loại 9) không lặp sang tháng sau.
        SELECT Id = NULL, l.NhanSuId, n.HoTen, n.MaNhanSu, TenPhongBan = pb.TenGoi, n.DonViId,
               LoaiNhanVienId = COALESCE(lt.LoaiNhanVienId, l.LoaiNhanVienId, n.LoaiNhanVienId), LoaiDongKhoan = l.LoaiNhanVienId,
               ViecKhoan = cv.TenChucVu, MucTienCongKhoan = COALESCE(qt.LuongCB, l.MucTienCongKhoan), SoNgayCong = NULL, l.SoNgayLamViecQuyDinh,
               ThanhTien = COALESCE(qt.LuongCB, l.MucTienCongKhoan), NgayNghiTangThem = 0, TongThucLanh = COALESCE(qt.LuongCB, l.MucTienCongKhoan),
               GhiChu = CASE WHEN qt.LuongCB IS NOT NULL THEN N'DỰ KIẾN theo Quá trình thâm niên (từ ' + CONVERT(NVARCHAR(10), qt.TuNgay, 103) + N')'
                             ELSE N'DỰ KIẾN theo mức khoán tháng ' + CAST(l.Thang AS NVARCHAR(2)) + N'/' + CAST(l.Nam AS NVARCHAR(4)) END, IsKhoaDuLieu = CAST(0 AS BIT), Nam = @Nam, Thang = @Thang, DuKien = CAST(1 AS BIT), ThuTu = ISNULL(n.ThuTu, 1000000)
        FROM dbo.HR_LUONGKHOAN_THANG l
        JOIN dbo.THONGTINNHANSU n ON n.Id = l.NhanSuId AND ISNULL(n.IsDeleted, 0) = 0
        LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = n.PhongBanId
        LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = n.ChucVuId
        OUTER APPLY (SELECT TOP 1 x.LoaiNhanVienId FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(n.Id, @cuoi) x) lt
        OUTER APPLY (SELECT TOP 1 t.LuongCB, t.TuNgay FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = n.Id AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.LuongCB, 0) > 0 AND t.TuNgay <= @cuoi ORDER BY t.TuNgay DESC) qt
        WHERE @cuoi >= CAST(GETDATE() AS DATE)   -- chỉ tháng chưa kết thúc
          AND ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(l.MucTienCongKhoan, 0) > 0
          AND l.Nam * 100 + l.Thang = (SELECT MAX(z.Nam * 100 + z.Thang) FROM dbo.HR_LUONGKHOAN_THANG z WHERE z.NhanSuId = l.NhanSuId AND ISNULL(z.IsDeleted, 0) = 0 AND z.Nam * 100 + z.Thang < @Nam * 100 + @Thang)
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG z WHERE z.NhanSuId = l.NhanSuId AND z.Nam = @Nam AND z.Thang = @Thang AND ISNULL(z.IsDeleted, 0) = 0)
          AND EXISTS (SELECT 1 FROM dbo.fn_HR_NhanSu_LamTrongKy(n.Id, DATEFROMPARTS(@Nam, @Thang, 1), @cuoi) lk WHERE lk.CoLam = 1)
          AND COALESCE(lt.LoaiNhanVienId, l.LoaiNhanVienId, n.LoaiNhanVienId) NOT IN (1, 2, 4, 9)
        ) u ORDER BY u.ThuTu, u.HoTen
        FOR JSON PATH, INCLUDE_NULL_VALUES) AS Dong
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
