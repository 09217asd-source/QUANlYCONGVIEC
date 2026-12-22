/* 01/12/2026 — GIỜ CÔNG CHO PHÂN BỔ CHI PHÍ DỰ ÁN = ĐÚNG TRUY VẤN TRANG «THỐNG KÊ SỐ GIỜ CÔNG»
   (sp_ThongKe_SoGioCongNhanVien — trang theo người; tách theo dự án của công việc):
     1) giờ chi tiết (DUAN_QUANLYCONGVIEC_CHITIET.SoGioCong, gồm OT) theo NgayHoanThanh, của công việc TrangThaiId = 6, cho người thực hiện
     2) giờ fix bug (DUAN_QUANLYCONGVIEC_LOI.SoGioFix) theo NgayFix, của công việc TrangThaiId = 6, cho người thực hiện công việc
     3) giờ test (LOI.SoGioTest, gồm OT) theo NgayTest, cho người test (LOI.NguoiTao) khi người test khác người làm chi tiết
     (không tính SoGioThucTe của việc không có chi tiết — giống trang)
   Khác trang: KHÔNG bỏ tài khoản đã nghỉ (tháng cũ họ vẫn có lương); việc không gắn dự án → NOIBO.
   Thay fn_DUAN_GioCong trong sp_DUAN_PhanBoChiPhiNhanSu_Tinh. Giống nhau PROD + DEV. */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_GioCong_ThongKe (@TuNgay DATE, @DenNgay DATE)
RETURNS TABLE AS RETURN
WITH HourSource AS
(
    -- [01/12] dòng chi tiết OT đã sửa (HR_GIOCONG_DIEUCHINH, Cot OT_CT) → dùng số đã sửa
    SELECT CV.NguoiThucHienId AS TaiKhoanId, CV.DuAnId, COALESCE(DC.GiaTriMoi, CT.SoGioCong, 0) AS SoGio
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
    JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = CT.CongViecId
    OUTER APPLY (SELECT TOP 1 x.GiaTriMoi FROM dbo.HR_GIOCONG_DIEUCHINH x WHERE x.ChiTietId = CT.Id AND x.Cot = 'OT_CT' AND x.IsHieuLuc = 1 AND x.Loai = 'SUA' ORDER BY x.Id DESC) DC
    WHERE ISNULL(CT.IsDeleted, 0) = 0 AND ISNULL(CV.IsDeleted, 0) = 0 AND ISNULL(CV.TrangThaiId, 0) = 6
      AND DATEDIFF(DAY, @TuNgay, CT.NgayHoanThanh) >= 0 AND DATEDIFF(DAY, CT.NgayHoanThanh, @DenNgay) >= 0
    UNION ALL
    SELECT CV.NguoiThucHienId, CV.DuAnId, ISNULL(LOI.SoGioFix, 0)
    FROM dbo.DUAN_QUANLYCONGVIEC_LOI LOI
    JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.Id = LOI.ChiTietCongViecId
    JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = LOI.CongViecId
    WHERE ISNULL(LOI.IsDeleted, 0) = 0 AND ISNULL(CT.IsDeleted, 0) = 0 AND ISNULL(CV.IsDeleted, 0) = 0 AND ISNULL(CV.TrangThaiId, 0) = 6
      AND DATEDIFF(DAY, @TuNgay, LOI.NgayFix) >= 0 AND DATEDIFF(DAY, LOI.NgayFix, @DenNgay) >= 0
    UNION ALL
    SELECT TK.Id, CV.DuAnId, ISNULL(LOI.SoGioTest, 0)
    FROM dbo.DUAN_QUANLYCONGVIEC_LOI LOI
    JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.Id = LOI.ChiTietCongViecId
    JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = LOI.CongViecId
    JOIN dbo.TAIKHOAN TK ON TK.UserName = LOI.NguoiTao AND TK.IsDeleted = 0
    WHERE ISNULL(LOI.IsDeleted, 0) = 0 AND ISNULL(CT.IsDeleted, 0) = 0 AND ISNULL(CV.IsDeleted, 0) = 0
      AND CT.NguoiTao <> LOI.NguoiTao
      AND DATEDIFF(DAY, @TuNgay, LOI.NgayTest) >= 0 AND DATEDIFF(DAY, LOI.NgayTest, @DenNgay) >= 0
)
SELECT m.NhanSuId, h.TaiKhoanId, h.DuAnId, SUM(h.SoGio) AS SoGio
FROM HourSource h
OUTER APPLY (SELECT TOP 1 x.NhanSuId FROM dbo.fn_DUAN_TaiKhoanNhanSu() x WHERE x.TaiKhoanId = h.TaiKhoanId) m
WHERE h.TaiKhoanId IS NOT NULL
GROUP BY m.NhanSuId, h.TaiKhoanId, h.DuAnId
HAVING SUM(h.SoGio) > 0;
GO
