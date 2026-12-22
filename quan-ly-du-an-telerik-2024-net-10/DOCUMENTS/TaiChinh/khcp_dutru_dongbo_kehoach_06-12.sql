/* 06/12/2026 — ĐỒNG BỘ dữ liệu kế hoạch chi phí đã nhập (/KeHoachChiPhi/Index) sang cách quản lý mới «Dự trù công việc».
   Chủ dự án: «Hãy đồng bộ lại dữ liệu đã nhập trên /KeHoachChiPhi/Index có trên PROD theo cách quản lý mới».
   Cần chạy trước: khcp_dutru_nguoi_congviec_06-12.sql (bảng DUAN_KEHOACH_CHIPHI_DUTRU + hàm fn_DUAN_KHCP_DuTru_O).

   - Mỗi dự án CHƯA có dự trù: gom dòng kế hoạch (đã gắn công việc qua DUAN_KEHOACH_CHIPHI_CONGVIEC) theo công việc → 1 dòng dự trù
     (NhanSuId NULL):
       Khối lượng = Σ khối lượng quy về ĐVT công việc (cùng công thức KhoiLuongKH của sp_DUAN_KHCP_TheoDoi 'CV'):
         đơn giá < 20.000 → thành tiền ÷ đơn giá; ≥ 20.000 (đơn giá công) → số công × định mức / ngày; không định mức → số công × giờ công (nhập giờ);
         thiếu đơn giá → số lượng × thời gian.
       Số người = số lượng lớn nhất của dòng công (đơn giá ≥ 20.000).
       Đơn giá = chỉnh để thành tiền tính lại bằng fn_DUAN_KHCP_DuTru_O = đúng Σ thành tiền cũ (thử với 1.000.000 rồi nhân tỷ lệ).
       Ghi chú = các nội dung chi cũ (nhiều dòng cùng công việc → nối bằng « | »).
   - KHÔNG sửa dòng kế hoạch cũ; tổng kế hoạch giữ nguyên (kiểm cuối tệp). Lần mở popup + Lưu sau, dòng kế hoạch sinh lại theo dự trù.
   - Nhãn NguoiSua = 'claude:dongbo-dutru-0612'; lịch sử _LS HanhDong 'luu'. Idempotent: dự án đã có dự trù thì bỏ qua.
   Đã chạy: DEV 06/12/2026 · PROD 06/12/2026 · sửa 07/12: dòng CHI PHÍ khối lượng = số lượng × thời gian (bản 06/12 quy về số công × 8 — đã chữa dữ liệu bằng khcp_dutru_sua_chiphi_07-12.sql)
   Phục hồi: khối cuối tệp (xoá đúng các dòng nhãn trên — bảng dự trù mới, không đè dữ liệu nào). */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @nhan NVARCHAR(100) = N'claude:dongbo-dutru-0612', @Ngay DATE = CAST(GETDATE() AS DATE);

DECLARE @d TABLE (DuAnId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, TT FLOAT, KL FLOAT, SN INT, GhiChu NVARCHAR(300), SoDong INT,
                  T1 FLOAT NULL, DonGia FLOAT NULL, TTMoi FLOAT NULL);
WITH l AS (
    SELECT kh.DuAnId, lk.CongViecId, ISNULL(c.ThanhTien, 0) TT, c.DonGia, c.SoLuong, c.ThoiGian, c.NoiDungChi,
           CAST(cv.DonVi AS FLOAT) DinhMuc, 8.0 GioCong, kc.Cach
    FROM dbo.DUAN_KEHOACH_CHIPHI kh
    JOIN dbo.DUAN_KEHOACH_CHIPHI_CHITIET c ON c.KeHoachId = kh.Id AND ISNULL(c.IsDeleted, 0) = 0
    JOIN dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC lk ON lk.DongKeHoachId = c.Id
    JOIN dbo.DM_CONGVIEC cv ON cv.Id = lk.CongViecId
    CROSS APPLY dbo.fn_DUAN_KHCP_DuTru_Cach(lk.CongViecId) kc
    WHERE ISNULL(kh.IsDeleted, 0) = 0
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU t WHERE t.DuAnId = kh.DuAnId)),
k AS (
    SELECT l.*, CASE WHEN l.Cach = 'CHIPHI' THEN ISNULL(ISNULL(l.SoLuong, 0), 0) * ISNULL(NULLIF(l.ThoiGian, 0), 1)   -- 07/12: chi phí = số lượng × thời gian (đúng ĐVT)
                     WHEN ISNULL(l.DonGia, 0) <= 0 OR l.TT <= 0 THEN ISNULL(l.SoLuong, 0) * ISNULL(NULLIF(l.ThoiGian, 0), 1)
                     WHEN l.DonGia < 20000 THEN l.TT / l.DonGia
                     WHEN l.DinhMuc > 0 THEN ROUND(l.TT / l.DonGia, 2) * l.DinhMuc
                     ELSE ROUND(l.TT / l.DonGia, 2) * l.GioCong END AS KL,
           CASE WHEN l.DonGia >= 20000 THEN l.SoLuong END AS SN
    FROM l)
INSERT @d (DuAnId, CongViecId, TT, KL, SN, GhiChu, SoDong)
SELECT k.DuAnId, k.CongViecId, SUM(k.TT), SUM(k.KL), CAST(MAX(k.SN) AS INT),
       LEFT(STRING_AGG(CAST(LTRIM(RTRIM(ISNULL(k.NoiDungChi, N''))) AS NVARCHAR(MAX)), N' | '), 300), COUNT(*)
FROM k GROUP BY k.DuAnId, k.CongViecId;

DELETE @d WHERE ISNULL(KL, 0) = 0 AND ISNULL(TT, 0) = 0;
-- đơn giá: thử 1.000.000 → tỷ lệ (bộ quy đổi tuyến tính theo mức công)
UPDATE d SET T1 = t.ThanhTien FROM @d d CROSS APPLY dbo.fn_DUAN_KHCP_DuTru_O(d.DuAnId, NULL, d.CongViecId, d.KL, 1000000, @Ngay) t;
UPDATE @d SET DonGia = CASE WHEN T1 > 0 THEN 1000000.0 * TT / T1 END;
UPDATE d SET TTMoi = t.ThanhTien FROM @d d CROSS APPLY dbo.fn_DUAN_KHCP_DuTru_O(d.DuAnId, NULL, d.CongViecId, d.KL, d.DonGia, @Ngay) t;

SELECT COUNT(DISTINCT DuAnId) SoDuAn, COUNT(*) SoDongDuTru, SUM(SoDong) SoDongKeHoach, SUM(TT) TongCu, SUM(TTMoi) TongMoi,
       SUM(CASE WHEN ABS(ISNULL(TTMoi, 0) - TT) > 1 THEN 1 ELSE 0 END) SoLech
FROM @d;
SELECT d.*, cv.Ma FROM @d d JOIN dbo.DM_CONGVIEC cv ON cv.Id = d.CongViecId WHERE ABS(ISNULL(d.TTMoi, 0) - d.TT) > 1;
IF EXISTS (SELECT 1 FROM @d WHERE ABS(ISNULL(TTMoi, 0) - TT) > 1) THROW 51939, N'Có dòng tính lại lệch thành tiền cũ — không ghi.', 1;

BEGIN TRAN;
INSERT dbo.DUAN_KEHOACH_CHIPHI_DUTRU (DuAnId, NhanSuId, CongViecId, KhoiLuong, DonGia, ThanhTien, SoNguoi, GhiChu, NguoiSua)
SELECT DuAnId, NULL, CongViecId, KL, DonGia, TTMoi, SN, GhiChu, @nhan FROM @d;
INSERT dbo.DUAN_KEHOACH_CHIPHI_DUTRU_LS (LanId, DuAnId, HanhDong, SoO, TongCu, TongMoi, Cu, Moi, NguoiSua)
SELECT NEWID(), g.DuAnId, 'luu', g.SoO, 0, g.Tong, NULL,
       (SELECT CAST(x.CongViecId AS VARCHAR(36)) CongViecId, x.KL KhoiLuong, x.DonGia, x.SN SoNguoi, x.TTMoi ThanhTien, x.GhiChu
        FROM @d x WHERE x.DuAnId = g.DuAnId FOR JSON PATH), @nhan
FROM (SELECT DuAnId, COUNT(*) SoO, SUM(TTMoi) Tong FROM @d GROUP BY DuAnId) g;
COMMIT;

-- kiểm: tổng dự trù = tổng dòng kế hoạch (theo dự án)
SELECT kh.DuAnId, SUM(ISNULL(c.ThanhTien, 0)) TongKeHoach,
       (SELECT SUM(t.ThanhTien) FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU t WHERE t.DuAnId = kh.DuAnId) TongDuTru
FROM dbo.DUAN_KEHOACH_CHIPHI kh JOIN dbo.DUAN_KEHOACH_CHIPHI_CHITIET c ON c.KeHoachId = kh.Id AND ISNULL(c.IsDeleted, 0) = 0
WHERE ISNULL(kh.IsDeleted, 0) = 0 GROUP BY kh.DuAnId;
GO

/* ---- PHỤC HỒI (chỉ chạy khi cần) ----
DELETE dbo.DUAN_KEHOACH_CHIPHI_DUTRU_LS WHERE NguoiSua = N'claude:dongbo-dutru-0612';
DELETE dbo.DUAN_KEHOACH_CHIPHI_DUTRU WHERE NguoiSua = N'claude:dongbo-dutru-0612';
*/
