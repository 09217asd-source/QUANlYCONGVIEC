/* 11/12/2026 — chủ dự án «Áp dụng, chạy PROD» (nguyên tắc điểm lãnh đạo phòng): ghi người duyệt giờ năm 2025 cho phòng của hieutc và hailq
   như đã làm cho Phòng Dự Án (vietlq, diem_nam2025_11-12.sql): dòng giờ 2025 chưa duyệt / chưa trả lại, việc chưa xoá, của người có người duyệt
   mặc định (dbo.fn_QCV_NguoiDuyetMacDinh) là hieutc hoặc hailq → DuyetGio = 1, NguoiDuyetGio = người duyệt mặc định. Không đụng lương.
   Sao lưu: _bk_DUAN_QUANLYCONGVIEC_CHITIET_duyet2025b_20261211.
   ĐÃ CHẠY: PROD 11/12/2026 ✓ · DEV: không cần (dữ liệu 2025 chỉ có trên PROD)
   Phục hồi: UPDATE d SET DuyetGio = b.DuyetGio, NguoiDuyetGio = b.NguoiDuyetGio, NgayDuyetGio = b.NgayDuyetGio
             FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d JOIN dbo._bk_DUAN_QUANLYCONGVIEC_CHITIET_duyet2025b_20261211 b ON b.Id = d.Id; */
SET NOCOUNT ON;
SELECT d.Id, d.DuyetGio, d.NguoiDuyetGio, d.NgayDuyetGio, d.NguoiTao, d.SoGioCong, ql.UserName QuanLy INTO #ds
FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d
JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = d.CongViecId AND ISNULL(c.IsDeleted, 0) = 0
JOIN dbo.TAIKHOAN t ON t.UserName = d.NguoiTao AND ISNULL(t.IsDeleted, 0) = 0
JOIN dbo.TAIKHOAN ql ON ql.Id = dbo.fn_QCV_NguoiDuyetMacDinh(t.Id) AND ql.UserName IN ('hieutc', 'hailq') AND ql.Id <> t.Id
WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.DuyetGio, 0) = 0 AND d.LyDoTraGio IS NULL
  AND d.NgayHoanThanh >= '2025-01-01' AND d.NgayHoanThanh < '2026-01-01';
BEGIN TRAN;
IF OBJECT_ID('dbo._bk_DUAN_QUANLYCONGVIEC_CHITIET_duyet2025b_20261211') IS NULL
    SELECT Id, DuyetGio, NguoiDuyetGio, NgayDuyetGio, NguoiTao, SoGioCong, QuanLy, GETDATE() NgaySaoLuu
    INTO dbo._bk_DUAN_QUANLYCONGVIEC_CHITIET_duyet2025b_20261211 FROM #ds;
UPDATE d SET DuyetGio = 1, NguoiDuyetGio = s.QuanLy, NgayDuyetGio = GETDATE()
FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d JOIN #ds s ON s.Id = d.Id;
SELECT QuanLy, COUNT(*) SoDong, SUM(SoGioCong) SoGio FROM #ds GROUP BY QuanLy;
COMMIT;
