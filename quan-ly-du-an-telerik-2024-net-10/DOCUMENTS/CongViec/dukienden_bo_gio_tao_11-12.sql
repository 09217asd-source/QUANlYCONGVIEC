/* 11/12/2026 — «Dự kiến xong» bị gán giờ phút lúc tạo việc (BE Insert gán DateTime.Now khi hạn < hôm nay hoặc trống; đã sửa code → DateTime.Today).
   Dọn dữ liệu cũ: chỉ BỎ PHẦN GIỜ (giữ nguyên ngày) cho việc có DuKienDenNgay lệch NgayTao ≤ 5 giây — ngày không đổi nên lọc Quá hạn / Hôm nay không đổi.
   Sao lưu _bk_DUAN_QUANLYCONGVIEC_dukienden_20261211 (Id, DuKienDenNgay cũ); chạy lại được (lần 2: 0 dòng).
   DEV: đã chạy 11/12. PROD: ĐÃ CHẠY 11/12 (chủ dự án «Chạy PROD») — 245 dòng (gồm 19 việc đã xoá mềm), kiểm lại kết nối mới: còn 0, ngày giữ nguyên 245/245.
   Phục hồi: UPDATE c SET DuKienDenNgay = b.DuKienDenNgay FROM dbo.DUAN_QUANLYCONGVIEC c JOIN dbo._bk_DUAN_QUANLYCONGVIEC_dukienden_20261211 b ON b.Id = c.Id; */
SET XACT_ABORT ON;
IF OBJECT_ID('dbo._bk_DUAN_QUANLYCONGVIEC_dukienden_20261211') IS NULL
    CREATE TABLE dbo._bk_DUAN_QUANLYCONGVIEC_dukienden_20261211 (Id uniqueidentifier PRIMARY KEY, DuKienDenNgay datetime NULL, NgayTao datetime NULL, LucSaoLuu datetime NOT NULL DEFAULT GETDATE());
BEGIN TRAN;
INSERT INTO dbo._bk_DUAN_QUANLYCONGVIEC_dukienden_20261211 (Id, DuKienDenNgay, NgayTao)
SELECT c.Id, c.DuKienDenNgay, c.NgayTao FROM dbo.DUAN_QUANLYCONGVIEC c
WHERE CAST(c.DuKienDenNgay AS time) <> '00:00' AND ABS(DATEDIFF(SECOND, c.DuKienDenNgay, c.NgayTao)) <= 5
  AND NOT EXISTS (SELECT 1 FROM dbo._bk_DUAN_QUANLYCONGVIEC_dukienden_20261211 b WHERE b.Id = c.Id);
UPDATE c SET DuKienDenNgay = CAST(CAST(c.DuKienDenNgay AS date) AS datetime)
FROM dbo.DUAN_QUANLYCONGVIEC c
WHERE CAST(c.DuKienDenNgay AS time) <> '00:00' AND ABS(DATEDIFF(SECOND, c.DuKienDenNgay, c.NgayTao)) <= 5;
SELECT @@ROWCOUNT AS SoDongBoGio;
COMMIT;
