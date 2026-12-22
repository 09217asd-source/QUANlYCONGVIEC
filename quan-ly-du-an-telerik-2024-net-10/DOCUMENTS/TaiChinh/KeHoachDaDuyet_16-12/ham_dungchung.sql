/* 16/12/2026 (chủ dự án «Sửa trên DEV») — Tài chính chỉ nhận kế hoạch chi phí ĐÃ DUYỆT, tách định phí / biến phí. CHỈ ĐỌC, không đổi dữ liệu.
   dbo.fn_DUAN_KeHoachHieuLuc(@DuAnId): 0–1 dòng.
     · Bản hiệu lực = bản mới nhất nếu đã duyệt (TrangThai = 2; đang mở điều chỉnh ở tab 04 vẫn là bản đã duyệt);
       bản mới nhất chưa duyệt (nháp / chờ / trả lại) → bản đã duyệt gần nhất trong DUAN_KEHOACH_CHIPHI_LICHSU; chưa từng duyệt → không có dòng.
     · DinhPhi = nhân sự hưởng lương (NS01) + máy công ty ở tab 04 (DUAN_KHTH_NGUONLUC) — cùng quy tắc laDinh() của sb-duan-4tab.js.
       Đang điều chỉnh → lấy ảnh bản đã duyệt (DUAN_KHTH_DUYET_LS.AnhNl), không lấy dòng đang sửa.
     · BienPhi = Tong − DinhPhi (gồm cả thưởng kế hoạch). Kế hoạch không có dòng tab 04 → DinhPhi 0, BienPhi = Tong như trước. */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_KeHoachHieuLuc (@DuAnId UNIQUEIDENTIFIER) RETURNS TABLE
AS RETURN
    SELECT h.Tong, dp.DinhPhi, h.Tong - dp.DinhPhi AS BienPhi, h.PhienBan, h.NgayDuyet
    FROM (SELECT TOP 1 k.Id, k.TrangThai FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.DuAnId = @DuAnId AND ISNULL(k.IsDeleted, 0) = 0
          ORDER BY ISNULL(k.PhienBan, 0) DESC, ISNULL(k.NgaySua, k.NgayTao) DESC) m
    CROSS APPLY (SELECT TOP 1 CAST(ISNULL(x.Tong, 0) AS DECIMAL(19, 0)) Tong, x.PhienBan, x.NgayDuyet
                 FROM (SELECT k.TongChiPhiKeHoach Tong, k.PhienBan, k.NgayDuyet FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.Id = m.Id AND k.TrangThai = 2
                       UNION ALL
                       SELECT l.TongChiPhiKeHoach, l.PhienBan, l.NgayDuyet FROM dbo.DUAN_KEHOACH_CHIPHI_LICHSU l
                       WHERE l.DuAnId = @DuAnId AND ISNULL(l.IsDeleted, 0) = 0 AND l.TrangThai = 2 AND ISNULL(m.TrangThai, 0) <> 2) x
                 ORDER BY ISNULL(x.PhienBan, 0) DESC, x.NgayDuyet DESC) h
    OUTER APPLY (SELECT TOP 1 a.AnhNl FROM dbo.DUAN_KHTH_DUYET_LS a WHERE a.DuAnId = @DuAnId AND a.HanhDong = 'DIEUCHINH' AND a.AnhKhth IS NOT NULL
                   AND dbo.fn_DUAN_KHTH_DieuChinh(@DuAnId) IS NOT NULL ORDER BY a.Id DESC) anh
    CROSS APPLY (SELECT ISNULL(SUM(d.ThanhTien), 0) Dp
                 FROM (SELECT n.Nhom, n.NhomNS, n.Thue, n.ThanhTien FROM dbo.DUAN_KHTH_NGUONLUC n WHERE n.DuAnId = @DuAnId AND anh.AnhNl IS NULL
                       UNION ALL
                       SELECT j.Nhom, j.NhomNS, j.Thue, j.ThanhTien FROM OPENJSON(ISNULL(anh.AnhNl, N'[]')) WITH (Nhom VARCHAR(2), NhomNS VARCHAR(10), Thue BIT, ThanhTien DECIMAL(18, 0)) j) d
                 WHERE (d.Nhom = 'NS' AND d.NhomNS = 'NS01') OR (d.Nhom = 'MM' AND ISNULL(d.Thue, 0) = 0)) t
    CROSS APPLY (SELECT CAST(CASE WHEN t.Dp > h.Tong THEN h.Tong ELSE t.Dp END AS DECIMAL(19, 0)) DinhPhi) dp;
GO
