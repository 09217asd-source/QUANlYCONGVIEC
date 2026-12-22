/* 10/12/2026 — Sửa cờ «đã chốt» ghi nhầm trên dòng công việc chấm công (CHAMCONGNHANSUCHINHLY_CONGVIEC.IsDieuChinh = 0)
   Lỗi (chủ dự án báo: «nhập giờ xong nhập sản lượng trong 1 công việc thì báo lỗi Sửa chấm công tháng đã chốt / chi»):
   bản BE đang chạy ghi IsDieuChinh = 0 cho dòng MỚI nhập trên lưới → lần lưu sau cùng ngày bị coi «Dòng đã chốt bảng lương».
   Code đã sửa (ChamCongNhanSuDuAnService: addcv.IsDieuChinh = true) — chờ deploy BE. Script này trả cờ về 1 cho dòng mà
   dự án · nơi làm việc · ngày KHÔNG thuộc tháng chốt (dbo.fn_CL_BangLuong_ThangChot trả NULL) VÀ dự án chưa từng có bảng tiền công chốt
   (BANGLUONGCHINHLY) — dự án đã chốt (SVH_DT_GD02) giữ nguyên. PROD 10/12 trước khi chạy: 14 dòng (CM_CL_SL 7, sh_CM 5, 26.clshdutg 2).
   Chưa deploy BE thì dòng nhập mới vẫn bị ghi 0 → chạy lại script này được (idempotent).
   Đã chạy: DEV 10/12/2026 ✓ · PROD 10/12/2026 ✓ (14 dòng, sao lưu 14).
*/
IF OBJECT_ID('dbo._bk_CL_CONGVIEC_IsDieuChinh_20261210') IS NULL
    CREATE TABLE dbo._bk_CL_CONGVIEC_IsDieuChinh_20261210 (Id UNIQUEIDENTIFIER NOT NULL, IsDieuChinhCu BIT NOT NULL, NgayBk DATETIME NOT NULL DEFAULT GETDATE());
GO
SELECT cv.Id INTO #sua
FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC cv
JOIN dbo.CHAMCONGNHANSUCHINHLY cc ON cc.Id = cv.ChamCongId AND cc.IsDeleted = 0
WHERE cv.IsDeleted = 0 AND cv.IsDieuChinh = 0
  AND NOT EXISTS (SELECT 1 FROM dbo.BANGLUONGCHINHLY b WHERE b.DuAnId = cc.DuAnId)
  AND NOT EXISTS (SELECT 1 FROM dbo.fn_CL_BangLuong_ThangChot(cc.DuAnId, cc.NoiLamViecId, CAST(cc.NgayChamCong AS DATE)) t WHERE t.LyDo IS NOT NULL);

INSERT dbo._bk_CL_CONGVIEC_IsDieuChinh_20261210 (Id, IsDieuChinhCu)
SELECT s.Id, 0 FROM #sua s WHERE NOT EXISTS (SELECT 1 FROM dbo._bk_CL_CONGVIEC_IsDieuChinh_20261210 b WHERE b.Id = s.Id);

UPDATE cv SET IsDieuChinh = 1 FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC cv JOIN #sua s ON s.Id = cv.Id;
SELECT @@ROWCOUNT AS SoDongSua;
DROP TABLE #sua;
GO
/* PHỤC HỒI:
UPDATE cv SET IsDieuChinh = b.IsDieuChinhCu FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC cv JOIN dbo._bk_CL_CONGVIEC_IsDieuChinh_20261210 b ON b.Id = cv.Id;
*/
