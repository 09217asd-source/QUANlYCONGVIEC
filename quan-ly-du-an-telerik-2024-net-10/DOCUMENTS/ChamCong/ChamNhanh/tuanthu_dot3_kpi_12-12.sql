/* =====================================================================================================================
   12/12/2026 — TUÂN THỦ CHẤM CÔNG DỰ ÁN · ĐỢT 3: GẮN ĐIỂM THÁNG (chủ dự án «Làm theo đề xuất» — bản tư vấn mục 5 Đợt 3)
   Chỉ áp dụng từ tháng có ngày cuối ≥ CC_DUAN_TUANTHU.KpiTuNgay (mặc định 2026-12-01 → từ tháng 12/2026; tháng trước, tháng đã chốt không đổi).
   Chỉ số = thẻ điểm tuân thủ tháng 0–100 (dbo.fn_CL_TuanThuCC_XepHang, Đợt 1), chỉ xét người có ≥ NgayToiThieu (5) ngày phụ trách đã tới hạn.
   - ĐIỂM CỘNG tiêu chí mới CC_DUAN_TOT: chỉ số ≥ Nguong.Tot (95) → +DiemCong.Tot (2), ≥ Nguong.Dat (85) → +DiemCong.Dat (1), trần DiemCong.Tran (3);
     nằm trong trần cộng chung của thang điểm. Tắt: bỏ mục CC_DUAN_TOT khỏi $.cong thang điểm hoặc DiemCong.Bat = false.
   - TRỪ BẬC THANG (THIEU_CC_DUAN): chỉ số < Nguong.RatKem (30) → trừ tối thiểu DiemTru.RatKem (10), < Nguong.Kem (50) → tối thiểu DiemTru.Kem (5);
     vẫn −1/ngày thiếu nếu nhiều hơn, vẫn trần thang điểm (10); vẫn «lần đầu trong năm chỉ nhắc». Tắt: DiemTru.BacThang = false.
   - TIẾN BỘ: chỉ số tháng này > tháng trước → giảm TienBoGiam % (50) khoản trừ THIEU_CC_DUAN.
   - Thưởng cuối năm theo chỉ số: CHƯA làm (để tắt; sp_THUONGNAM_Tinh đang do phiên «thuong-cauhinh-dong» sửa — làm sau để không giẫm nhau).
   Không trừ lương. Lý do mỗi khoản trừ: sp_DIEMTHANG_LyDoTru (vá trong tuanthu_dot3_kpi_12-12_sinh.py cùng sp_DIEMTHANG_Tinh + thang điểm).
   Phục hồi: chạy lại 2 hàm bản cũ trong _saoluu_tuanthu_dot3_<DB>_truoc_12-12.sql (script sinh lưu) + DROP FUNCTION dbo.fn_CL_TuanThuCC_DiemThang.
   Trạng thái: xem dòng cuối tệp.
   ===================================================================================================================== */
GO
CREATE OR ALTER FUNCTION dbo.fn_CL_TuanThuCC_CauHinh ()
RETURNS TABLE AS RETURN
/* Tham số khoá CC_DUAN_TUANTHU, thiếu → mặc định. 12/12 Đợt 3: thêm cột điểm tháng (cuối danh sách). */
    SELECT ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.Bat') AS bit), 1) AS Bat,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.TinhTuNgayGiao') AS bit), 1) AS TinhTuNgayGiao,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.NgayAnHan') AS int), 3) AS NgayAnHan,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.ChiTruPhuTrachChinh') AS bit), 1) AS ChiTruPhuTrachChinh,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.HanNgay') AS int), 1) AS HanNgay,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.GioDuyetTuKhai') AS int), 24) AS GioDuyetTuKhai,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.NgayXuLySaiSot') AS int), 3) AS NgayXuLySaiSot,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.TrongSo.DuNgay') AS decimal(9,2)), 40) AS WDuNgay,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.TrongSo.DungHan') AS decimal(9,2)), 30) AS WDungHan,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.TrongSo.TuKhai') AS decimal(9,2)), 15) AS WTuKhai,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.TrongSo.SaiSot') AS decimal(9,2)), 15) AS WSaiSot,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.Nguong.Tot') AS int), 95) AS NguongTot,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.Nguong.Dat') AS int), 85) AS NguongDat,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.Nguong.Kem') AS int), 50) AS NguongKem,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.CongKhai.Bat') AS bit), 1) AS CongKhai,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.CongKhai.Top') AS int), 5) AS CongKhaiTop,
           ISNULL(NULLIF(JSON_VALUE(x.j, '$.CongKhai.HienDuoiNguong'), ''), 'quanly') AS HienDuoiNguong,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.CongKhai.ChaoTuan') AS bit), 1) AS ChaoTuan,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.HuyHieu.ChuoiNgay') AS int), 10) AS HuyHieuChuoi,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.HuyHieu.TienBo') AS int), 20) AS HuyHieuTienBo,
           -- 12/12 Đợt 3
           ISNULL(TRY_CONVERT(date, JSON_VALUE(x.j, '$.KpiTuNgay')), '2026-12-01') AS KpiTuNgay,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.NgayToiThieu') AS int), 5) AS NgayToiThieu,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.DiemCong.Bat') AS bit), 1) AS DiemCongBat,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.DiemCong.Tot') AS decimal(9,2)), 2) AS DiemCongTot,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.DiemCong.Dat') AS decimal(9,2)), 1) AS DiemCongDat,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.DiemCong.Tran') AS decimal(9,2)), 3) AS DiemCongTran,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.DiemTru.BacThang') AS bit), 1) AS BacThang,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.DiemTru.Kem') AS decimal(9,2)), 5) AS TruKem,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.DiemTru.RatKem') AS decimal(9,2)), 10) AS TruRatKem,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.Nguong.RatKem') AS int), 30) AS NguongRatKem,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.TienBoGiam') AS decimal(9,2)), 50) AS TienBoGiam
    FROM (SELECT (SELECT TOP (1) CASE WHEN ISJSON(GiaTri) = 1 THEN GiaTri END FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CC_DUAN_TUANTHU') AS j) x;
GO
CREATE OR ALTER FUNCTION dbo.fn_CL_TuanThuCC_DiemThang (@iNam int, @iThang int)
RETURNS TABLE AS RETURN
/* 12/12 Đợt 3: chỉ số tuân thủ tháng của người quản lý → điểm cộng CC_DUAN_TOT, mức trừ bậc thang, cờ tiến bộ (so tháng trước).
   ApDung = thẻ điểm bật, tháng ≥ KpiTuNgay, ≥ NgayToiThieu ngày phụ trách đã tới hạn, có chỉ số. Không áp dụng → Cong = MucBac = 0, TienBo = 0. */
    WITH c AS (SELECT * FROM dbo.fn_CL_TuanThuCC_CauHinh()),
    th AS (SELECT DATEFROMPARTS(@iNam, @iThang, 1) AS Tu, EOMONTH(DATEFROMPARTS(@iNam, @iThang, 1)) AS Den,
                  DATEADD(MONTH, -1, DATEFROMPARTS(@iNam, @iThang, 1)) AS TuT, EOMONTH(DATEADD(MONTH, -1, DATEFROMPARTS(@iNam, @iThang, 1))) AS DenT),
    x AS (SELECT h.TaiKhoanId, h.SoNgay, h.Diem FROM th CROSS APPLY dbo.fn_CL_TuanThuCC_XepHang(th.Tu, th.Den) h),
    y AS (SELECT h.TaiKhoanId, h.Diem FROM th CROSS APPLY dbo.fn_CL_TuanThuCC_XepHang(th.TuT, th.DenT) h)
    SELECT x.TaiKhoanId, x.SoNgay, x.Diem AS ChiSo, y.Diem AS ChiSoTruoc, a.ApDung,
           CAST(CASE WHEN a.ApDung = 1 AND c.DiemCongBat = 1 THEN
                     CASE WHEN g.Cong > c.DiemCongTran THEN c.DiemCongTran ELSE g.Cong END ELSE 0 END AS decimal(9,2)) AS Cong,
           CAST(CASE WHEN a.ApDung = 1 AND c.BacThang = 1 THEN
                     CASE WHEN x.Diem < c.NguongRatKem THEN c.TruRatKem WHEN x.Diem < c.NguongKem THEN c.TruKem ELSE 0 END ELSE 0 END AS decimal(9,2)) AS MucBac,
           CAST(CASE WHEN a.ApDung = 1 AND y.Diem IS NOT NULL AND x.Diem > y.Diem THEN 1 ELSE 0 END AS bit) AS TienBo,
           c.TienBoGiam
    FROM x CROSS JOIN th CROSS JOIN c LEFT JOIN y ON y.TaiKhoanId = x.TaiKhoanId
    CROSS APPLY (SELECT CASE WHEN c.Bat = 1 AND th.Den >= c.KpiTuNgay AND x.SoNgay >= c.NgayToiThieu AND x.Diem IS NOT NULL THEN 1 ELSE 0 END AS ApDung) a
    CROSS APPLY (SELECT CASE WHEN x.Diem >= c.NguongTot THEN c.DiemCongTot WHEN x.Diem >= c.NguongDat THEN c.DiemCongDat ELSE 0 END AS Cong) g;
GO
CREATE OR ALTER FUNCTION dbo.fn_CL_ThieuCCDuAn_Thang (@iNam int, @iThang int)
RETURNS TABLE AS RETURN
/* Tổng theo người quản lý trong tháng: SoNgay (ngày × dự án), SoNgayMocDA (đang dùng mốc dự án), LanDau (chưa thiếu ngày nào trước đó trong năm
   → chỉ nhắc), DiemTru (đã áp trần).
   12/12 Đợt 3 (từ CC_DUAN_TUANTHU.KpiTuNgay): DiemTru = MAX(ngày × điểm, mức bậc thang theo chỉ số tuân thủ) trong trần, tiến bộ → giảm TienBoGiam %;
   thêm người chỉ số dưới ngưỡng dù không thiếu ngày nào (SoNgay = 0). Cột thêm: ChiSo, ChiSoTruoc, MucBac, TienBo, DiemTruNgay (cách tính cũ). */
WITH th AS (SELECT DATEFROMPARTS(@iNam, @iThang, 1) AS Tu, EOMONTH(DATEFROMPARTS(@iNam, @iThang, 1)) AS Den),
mt AS (SELECT m.DiemMoiNgay, m.TranDiem, m.LanDauNhac FROM th CROSS APPLY dbo.fn_CL_ThieuCCDuAn_MucTru(th.Den) m),
f AS (SELECT f.TaiKhoanId, COUNT(*) AS SoNgay, SUM(CAST(f.DungMocDA AS int)) AS SoNgayMocDA, COUNT(DISTINCT f.DuAnId) AS SoDuAn
      FROM th CROSS APPLY dbo.fn_CL_ThieuCCDuAn_Ngay(th.Tu, th.Den) f GROUP BY f.TaiKhoanId),
tr AS (SELECT DISTINCT t.TaiKhoanId FROM th CROSS APPLY dbo.fn_CL_ThieuCCDuAn_Ngay(DATEFROMPARTS(@iNam, 1, 1), DATEADD(DAY, -1, th.Tu)) t WHERE @iThang > 1),
k AS (SELECT * FROM dbo.fn_CL_TuanThuCC_DiemThang(@iNam, @iThang)),
u AS (SELECT TaiKhoanId FROM f UNION SELECT TaiKhoanId FROM k WHERE MucBac > 0)
SELECT u.TaiKhoanId, ISNULL(f.SoNgay, 0) AS SoNgay, ISNULL(f.SoNgayMocDA, 0) AS SoNgayMocDA, ISNULL(f.SoDuAn, 0) AS SoDuAn,
       CAST(CASE WHEN mt.LanDauNhac = 1 AND tr.TaiKhoanId IS NULL THEN 1 ELSE 0 END AS bit) AS LanDau,
       CAST(CASE WHEN ISNULL(mt.DiemMoiNgay, 0) = 0 OR (mt.LanDauNhac = 1 AND tr.TaiKhoanId IS NULL) THEN 0
                 ELSE ROUND(b.Goc * CASE WHEN k.TienBo = 1 THEN (100 - k.TienBoGiam) / 100.0 ELSE 1 END, 2) END AS decimal(9,2)) AS DiemTru,
       k.ChiSo, k.ChiSoTruoc, ISNULL(k.MucBac, 0) AS MucBac, ISNULL(k.TienBo, CAST(0 AS bit)) AS TienBo,
       CAST(CASE WHEN ISNULL(mt.DiemMoiNgay, 0) = 0 THEN 0 WHEN mt.TranDiem IS NOT NULL AND n.Ngay > mt.TranDiem THEN mt.TranDiem ELSE n.Ngay END AS decimal(9,2)) AS DiemTruNgay
FROM u CROSS JOIN mt LEFT JOIN f ON f.TaiKhoanId = u.TaiKhoanId LEFT JOIN tr ON tr.TaiKhoanId = u.TaiKhoanId LEFT JOIN k ON k.TaiKhoanId = u.TaiKhoanId
CROSS APPLY (SELECT ISNULL(f.SoNgay, 0) * ISNULL(mt.DiemMoiNgay, 0) AS Ngay) n
CROSS APPLY (SELECT CASE WHEN ISNULL(k.MucBac, 0) > n.Ngay THEN k.MucBac ELSE n.Ngay END AS Tho) t
CROSS APPLY (SELECT CASE WHEN mt.TranDiem IS NOT NULL AND t.Tho > mt.TranDiem THEN mt.TranDiem ELSE t.Tho END AS Goc) b;
GO

/* Trạng thái: DEV ✓ 12/12 (chạy bằng tuanthu_dot3_kpi_12-12_sinh.py QUANLYDUAN_2024_DEV --ghi): md5 fn_CL_TuanThuCC_CauHinh C6C1EC41 · fn_CL_TuanThuCC_DiemThang C0D45EF1 · fn_CL_ThieuCCDuAn_Thang C5617892;
   sp_DIEMTHANG_Tinh / sp_DIEMTHANG_LyDoTru vá trên định nghĩa sống (md5 từng bên khác nhau là bình thường), thang điểm 5 phiên bản thêm CC_DUAN_TOT.
   PROD ✓ 12/12 (chủ dự án «Chạy PROD»): 3 hàm md5 = DEV, sp_DIEMTHANG_LyDoTru md5 = DEV 90B4984A, sp_DIEMTHANG_Tinh PROD 18BC0414 (định nghĩa sống riêng), thang điểm 9 phiên bản thêm CC_DUAN_TOT; T1–T11 không đổi. Thử chỉ đọc PROD T12: chưa ai đủ 5 ngày phụ trách → điểm không đổi. */
