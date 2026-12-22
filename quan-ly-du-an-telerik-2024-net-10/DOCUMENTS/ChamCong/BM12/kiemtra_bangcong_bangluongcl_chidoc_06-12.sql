-- kiemtra_bangcong_bangluongcl_chidoc_06-12.sql — CHỈ ĐỌC (SELECT), chạy được trên PROD.
-- So «Bảng công» (cộng ThanhTien đã lưu) với «Bảng lương chỉnh lý» (tính lại bằng fn_CL_MucCongNgay + fn_CL_QuyDoi, cùng biểu thức sp_BANGLUONGCHINHLY_GetListPaging)
-- theo dự án · tháng. KHÔNG gọi 2 SP gốc vì chúng tự EXEC sp_CL_DongBoThanhTien (ghi).
-- 07/12: lệch thật là PHẠM VI (công NoiLamViecId NULL bị ẩn khỏi bảng lương) → sửa ở bangluongcl_chuagan_noilamviec_07-12.sql (mục «Chưa gán nơi làm việc»).
-- Kết quả 06/12/2026: PROD 0 dòng lệch (8 dự án·tháng); DEV ASXH-BRVT 12 T10 +43.269 đ, T11 +92.308 đ (dòng IsDieuChinh = 0).
SET NOCOUNT ON;
WITH R AS (
  SELECT cc.DuAnId, cc.NoiLamViecId, cc.NhanSuId, DATEFROMPARTS(YEAR(cc.NgayChamCong),MONTH(cc.NgayChamCong),1) Thang,
         ISNULL(cc_cv.IsDieuChinh,1) DC,
         ROUND(ISNULL(cc_cv.ThanhTien,0),0) Luu,
         ISNULL(qd.TienThuong,0)*ISNULL(CAST(qd.TinhLuong AS INT),1) + ISNULL(qd.TienOT,0)*ISNULL(CAST(qd.TinhLuong AS INT),1) + ISNULL(cc_cv.TienThuongThem,0) TinhLai
  FROM CHAMCONGNHANSUCHINHLY cc
  JOIN THONGTINNHANSU ns ON ns.Id=cc.NhanSuId AND ns.IsDeleted<>1
  JOIN CHAMCONGNHANSUCHINHLY_CONGVIEC cc_cv ON cc_cv.ChamCongId=cc.Id AND cc_cv.IsDeleted<>1
  LEFT JOIN DM_CONGVIEC cv ON cv.Id=cc_cv.CongViecId
  OUTER APPLY dbo.fn_CL_MucCongNgay(cc.NhanSuId, cc.DuAnId, cc_cv.CongViecId, cc.NgayChamCong, cc_cv.MucCong) dg
  OUTER APPLY dbo.fn_CL_QuyDoi(cc_cv.CongViecId, cv.LoaiChamCongId, cc_cv.TGian, cc_cv.OT_TGian, cc_cv.KLuong, cc_cv.OT_KLuong, cc_cv.DonVi, cc_cv.DonVi_GioCong,
                               dg.MucCong, cc.NgayChamCong, dg.HeSoOT, dg.HeSoCN, cc_cv.TienThuongThem, cc_cv.ThanhTien) qd
  WHERE cc.IsDeleted<>1
    AND EXISTS (SELECT 1 FROM NHANSUCHINHLY ncl JOIN NHANSUCHINHLY_NOILAMVIEC nl ON nl.NhanSuChinhLyId=ncl.Id AND nl.IsDeleted<>1
                WHERE ncl.IsDeleted<>1 AND ncl.NhanSuId=cc.NhanSuId AND ncl.DuAnId=cc.DuAnId AND nl.NoiLamViecId=cc.NoiLamViecId)
)
SELECT d.MaDuAn, CONVERT(VARCHAR(7),r.Thang,120) Thang,
       COUNT(*) SoDong, SUM(CASE WHEN ABS(r.Luu-ROUND(r.TinhLai,0))>1 THEN 1 ELSE 0 END) DongLech,
       SUM(CASE WHEN ABS(r.Luu-ROUND(r.TinhLai,0))>1 AND r.DC=0 THEN 1 ELSE 0 END) LechDaChot,
       COUNT(DISTINCT CASE WHEN ABS(r.Luu-ROUND(r.TinhLai,0))>1 THEN r.NhanSuId END) NguoiLech,
       CAST(SUM(r.Luu) AS BIGINT) BangCong, CAST(ROUND(SUM(r.TinhLai),0) AS BIGINT) BangLuongCL, CAST(ROUND(SUM(r.TinhLai)-SUM(r.Luu),0) AS BIGINT) ChenhLech,
       CASE WHEN EXISTS (SELECT 1 FROM BANGLUONGCHINHLY b WHERE b.DuAnId=r.DuAnId AND FORMAT(b.Thang,'yyyy-MM')=CONVERT(VARCHAR(7),r.Thang,120)) THEN 'BL-chot' ELSE '' END
     + CASE WHEN EXISTS (SELECT 1 FROM CL_CHAMNHANH_CHOT k WHERE k.DuAnId=r.DuAnId AND k.Thang=r.Thang AND k.TrangThai=1) THEN ' CN-chot' ELSE '' END
     + CASE WHEN EXISTS (SELECT 1 FROM CL_BM12_SO s WHERE s.DuAnId=r.DuAnId AND s.Thang=r.Thang AND s.IsDeleted=0 AND s.TrangThai=1) THEN ' So-khoa' ELSE '' END Chot
FROM R JOIN DUAN_QUANLYDUAN d ON d.Id=r.DuAnId
GROUP BY d.MaDuAn, r.DuAnId, r.Thang
ORDER BY r.Thang, d.MaDuAn;
