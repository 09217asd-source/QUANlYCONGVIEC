/* 07/12/2026 — SỬA dự trù đồng bộ (khcp_dutru_dongbo_kehoach_06-12.sql) cho công việc loại CHI PHÍ (cp-*, Cach = CHIPHI).
   Phát hiện khi chủ dự án yêu cầu «test lại trên hệ thống thật PROD»: script đồng bộ quy dòng đơn giá ≥ 20.000 về «số công × 8 giờ»
   kể cả dòng chi phí (Gói, Phòng, Cái…) → tổng tiền đúng nhưng khối lượng / đơn giá sai đơn vị (vd. Bảo vệ 2 × 2 gói × 1.000.000 → 32 × 125.000).
   Sửa: dự trù CHIPHI: khối lượng = Σ số lượng × thời gian của các dòng kế hoạch gốc (bản sao lưu _bk_DUAN_KEHOACH_CHIPHI_CHITIET_20261206),
        đơn giá = thành tiền ÷ khối lượng (thành tiền KHÔNG đổi; kiểm lại bằng fn_DUAN_KHCP_DuTru_O, lệch → huỷ).
        Dòng kế hoạch đã gộp (nhãn claude:tochuc-dutru-0612) loại CHIPHI: số lượng / đơn giá theo cùng số; thời gian 1.
   Chỉ dòng dự trù còn nhãn 'claude:dongbo-dutru-0612' (chưa ai sửa). Sao lưu _bk_DUAN_KEHOACH_CHIPHI_DUTRU_20261207 + _LS HanhDong 'sua'.
   Idempotent (chạy lại: khối lượng đã đúng thì không đổi).
   Đã chạy: DEV 07/12/2026 · PROD 07/12/2026
   Phục hồi: khối cuối tệp. */
SET NOCOUNT ON; SET XACT_ABORT ON;
IF OBJECT_ID('dbo._bk_DUAN_KEHOACH_CHIPHI_DUTRU_20261207') IS NULL
    SELECT * INTO dbo._bk_DUAN_KEHOACH_CHIPHI_DUTRU_20261207 FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU;
GO
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @Ngay DATE = CAST(GETDATE() AS DATE);
SELECT t.Id, t.DuAnId, t.CongViecId, t.KhoiLuong KLCu, t.DonGia DGCu, t.ThanhTien TT, g.SL,
       CAST(NULL AS FLOAT) DGMoi, CAST(NULL AS FLOAT) TTMoi
INTO #s
FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU t
CROSS APPLY dbo.fn_DUAN_KHCP_DuTru_Cach(t.CongViecId) k
CROSS APPLY (SELECT SUM(ISNULL(ISNULL(b.SoLuong, b.KhoiLuong), 0) * ISNULL(NULLIF(b.ThoiGian, 0), 1)) SL
             FROM dbo._bk_DUAN_KEHOACH_CHIPHI_CHITIET_20261206 b
             JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = b.KeHoachId AND ISNULL(kh.IsDeleted, 0) = 0
             JOIN dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC l ON l.DongKeHoachId = b.Id
             WHERE ISNULL(b.IsDeleted, 0) = 0 AND kh.DuAnId = t.DuAnId AND l.CongViecId = t.CongViecId) g
WHERE t.NhanSuId IS NULL AND t.NguoiSua = N'claude:dongbo-dutru-0612' AND k.Cach = 'CHIPHI' AND ISNULL(t.ThanhTien, 0) > 0 AND g.SL > 0
  AND ABS(ISNULL(t.KhoiLuong, 0) - g.SL) > 0.0001;
UPDATE #s SET DGMoi = TT / SL;
UPDATE s SET TTMoi = o.ThanhTien FROM #s s CROSS APPLY dbo.fn_DUAN_KHCP_DuTru_O(s.DuAnId, NULL, s.CongViecId, s.SL, s.DGMoi, @Ngay) o;
SELECT COUNT(*) SoDong, SUM(TT) TongCu, SUM(TTMoi) TongMoi, SUM(CASE WHEN ABS(ISNULL(TTMoi, 0) - TT) > 1 THEN 1 ELSE 0 END) SoLech FROM #s;
IF EXISTS (SELECT 1 FROM #s WHERE ABS(ISNULL(TTMoi, 0) - TT) > 1) THROW 51936, N'Tính lại lệch thành tiền — huỷ.', 1;

BEGIN TRAN;
INSERT dbo.DUAN_KEHOACH_CHIPHI_DUTRU_LS (LanId, DuAnId, HanhDong, SoO, TongCu, TongMoi, Cu, Moi, NguoiSua)
SELECT NEWID(), g.DuAnId, 'sua', COUNT(*), SUM(g.TT), SUM(g.TTMoi),
       (SELECT CAST(x.CongViecId AS VARCHAR(36)) CongViecId, x.KLCu KhoiLuong, x.DGCu DonGia FROM #s x WHERE x.DuAnId = g.DuAnId FOR JSON PATH),
       (SELECT CAST(x.CongViecId AS VARCHAR(36)) CongViecId, x.SL KhoiLuong, x.DGMoi DonGia FROM #s x WHERE x.DuAnId = g.DuAnId FOR JSON PATH),
       N'claude:sua-chiphi-0712'
FROM #s g GROUP BY g.DuAnId;
UPDATE t SET KhoiLuong = s.SL, DonGia = s.DGMoi, ThanhTien = s.TTMoi
FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU t JOIN #s s ON s.Id = t.Id;   -- giữ NguoiSua nhãn đồng bộ (để phục hồi theo bản sao lưu)
-- dòng kế hoạch đã gộp cùng công việc CHIPHI
UPDATE c SET SoLuong = s.SL, ThoiGian = 1, DonGia = ROUND(s.TT / s.SL, 2)
FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET c
JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = c.KeHoachId
JOIN dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC l ON l.DongKeHoachId = c.Id
JOIN #s s ON s.DuAnId = kh.DuAnId AND s.CongViecId = l.CongViecId
WHERE c.NguoiSua = N'claude:tochuc-dutru-0612' AND ISNULL(c.IsDeleted, 0) = 0;
COMMIT;
SELECT (SELECT SUM(ThanhTien) FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU) TongDuTru,
       (SELECT SUM(ISNULL(c.ThanhTien, 0)) FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET c JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = c.KeHoachId AND ISNULL(kh.IsDeleted, 0) = 0 WHERE ISNULL(c.IsDeleted, 0) = 0) TongKeHoach;
GO

/* ---- PHỤC HỒI (chỉ chạy khi cần) ----
UPDATE t SET KhoiLuong = b.KhoiLuong, DonGia = b.DonGia, ThanhTien = b.ThanhTien
FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU t JOIN dbo._bk_DUAN_KEHOACH_CHIPHI_DUTRU_20261207 b ON b.Id = t.Id
WHERE t.KhoiLuong <> b.KhoiLuong OR ISNULL(t.DonGia, -1) <> ISNULL(b.DonGia, -1);
-- dòng kế hoạch gộp: chạy lại khối phục hồi của khcp_dutru_tochuc_dongke_06-12.sql rồi khcp_dutru_tochuc_dongke_06-12.sql (bản trước sửa) nếu cần đúng số cũ
*/
