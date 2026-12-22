/* Phase 23b (30/11/2026) — CHỜ DUYỆT, CHƯA CHẠY. Sau phase23: khép DenNgay của dòng quá trình bậc lương CŨ bị dòng MỚI
   (bổ sung theo thang lương 01.01.2026, NguoiTao = 'thangluong-2026') chồng thời gian: DenNgay cũ = ngày trước TuNgay của dòng mới.
   Kết quả tính lương KHÔNG đổi (các SP lương/phiếu lương luôn lấy dòng TuNgay muộn nhất còn hiệu lực trong tháng) — chỉ để dòng thời gian
   trên màn hình không chồng nhau. Sao lưu vào _bk_qtbl_20261130 trước khi sửa. */
SET XACT_ABORT ON;
BEGIN TRAN;
;WITH cap AS (
    SELECT a.Id AS IdCu, MIN(b.TuNgay) AS TuNgayMoi
    FROM dbo.HR_QUATRINH_BACLUONG a
    JOIN dbo.HR_QUATRINH_BACLUONG b ON b.NhanSuId = a.NhanSuId AND b.Id <> a.Id AND ISNULL(b.IsDeleted,0) = 0
         AND b.NguoiTao = 'thangluong-2026' AND b.TuNgay > a.TuNgay AND (a.DenNgay IS NULL OR b.TuNgay <= a.DenNgay)
    WHERE ISNULL(a.IsDeleted,0) = 0 AND ISNULL(a.NguoiTao,'') <> 'thangluong-2026'
    GROUP BY a.Id
)
SELECT * INTO #cap FROM cap;
INSERT INTO dbo._bk_qtbl_20261130 SELECT q.* FROM dbo.HR_QUATRINH_BACLUONG q JOIN #cap c ON c.IdCu = q.Id
WHERE NOT EXISTS (SELECT 1 FROM dbo._bk_qtbl_20261130 k WHERE k.Id = q.Id);
UPDATE q SET DenNgay = DATEADD(day, -1, c.TuNgayMoi), LyDo = LEFT(ISNULL(q.LyDo,N'') + N' | Khép theo thang lương 01.01.2026', 500),
       NgaySua = GETDATE(), NguoiSua = 'thangluong-2026'
FROM dbo.HR_QUATRINH_BACLUONG q JOIN #cap c ON c.IdCu = q.Id;
COMMIT;
GO
