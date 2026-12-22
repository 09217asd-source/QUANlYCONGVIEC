
/* Phần riêng của sức khoẻ dự án (giờ công QLCV + trần định mức + cờ nội bộ) — số tiền kế hoạch / thực tế lấy ở sp_DUAN_KHCP_TheoDoi. */
CREATE   FUNCTION dbo.fn_DUAN_SucKhoe (@DuAnId UNIQUEIDENTIFIER)
RETURNS TABLE
AS RETURN
WITH hm AS (SELECT SUM(ISNULL(V, 0)) V, SUM(C) C, COUNT(*) SoHm, SUM(CASE WHEN C IS NULL THEN 1 ELSE 0 END) HmChuaLoai
            FROM dbo.fn_DUAN_DuTruTrienKhai(@DuAnId)),
g AS (SELECT SUM(CAST(ISNULL(c.SoGioCong, 0) AS DECIMAL(18, 2))) Gio, COUNT(DISTINCT v.NguoiThucHienId) SoNguoi,
             SUM(CASE WHEN c.NgayHoanThanh >= DATEADD(DAY, -7, CAST(GETDATE() AS DATE)) THEN CAST(ISNULL(c.SoGioCong, 0) AS DECIMAL(18, 2)) ELSE 0 END) Gio7Ngay
      FROM dbo.DUAN_QUANLYCONGVIEC v
      JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET c ON c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0
      WHERE v.DuAnId = @DuAnId AND ISNULL(v.IsDeleted, 0) = 0)
SELECT d.Id DuAnId, d.MaDuAn, d.TenDuAn, d.NguoiChuTriId, ISNULL(d.TienDo, 0) TienDo,
       CAST(ISNULL(q.LaNoiBo, 0) AS BIT) LaNoiBo,
       CASE WHEN ISNULL(hm.V, 0) > 0 THEN hm.V ELSE ISNULL(d.GiaTriHD, 0) END GiaTri,
       NULLIF(ISNULL(hm.C, 0), 0) TranDinhMuc, ISNULL(hm.SoHm, 0) SoHangMuc, ISNULL(hm.HmChuaLoai, 0) HangMucChuaLoai,
       ISNULL(g.Gio, 0) GioDaLam, ISNULL(g.Gio7Ngay, 0) Gio7Ngay, ISNULL(g.SoNguoi, 0) SoNguoi
FROM dbo.DUAN_QUANLYDUAN d
CROSS JOIN hm CROSS JOIN g
LEFT JOIN dbo.DUAN_QUANTRI_CO q ON q.DuAnId = d.Id
WHERE d.Id = @DuAnId;
