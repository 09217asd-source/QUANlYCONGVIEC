/* ============================================================================
   Dữ liệu NGƯỜI ĐÃ NGHỈ → NGƯỜI DUYỆT (11/12/2026, chủ dự án):
     «vanglh, thanhhv là người của hieutc · tailt, huyenttn là người của vietlq · hanhbh, hieut là người của hailq»
   1. TAIKHOAN.NguoiQuanLyId theo bảng trên (thanhhv hailq→hieutc, huyenttn hailq→vietlq, hanhbh sontc→hailq, hieut sontc→hailq;
      tailt, vanglh đã đúng) → fn_QCV_NguoiDuyetMacDinh trả đúng người duyệt.
   2. Duyệt giờ năm 2026 của 6 người theo người duyệt đó (DuyetGio = 1, NguoiDuyetGio, NgayDuyetGio = lúc chạy); bỏ dòng đã duyệt / trả lại.
      (tailt đã duyệt bởi vietlq ở duyetgio_phongduan_vietlq_11-12.sql.)
   3. Tính lại điểm T1–T12/2026 chưa chốt cho người đã nghỉ + 3 người duyệt (cần chạy SAU diem_nguoiduyet_cungphong_11-12_sinh.py).
   Chạy chế độ autocommit (sp_DIEMCHUYENCAN_Chot có ROLLBACK bên trong). Idempotent.
   ĐÃ CHẠY: PROD 11/12/2026 ✓ · DEV: không cần (không có dữ liệu)
   PHỤC HỒI:
     UPDATE t SET NguoiQuanLyId = b.NguoiQuanLyId FROM dbo.TAIKHOAN t JOIN dbo._bk_TAIKHOAN_nguoicua_20261211 b ON b.Id = t.Id;
     UPDATE d SET DuyetGio = b.DuyetGio, NguoiDuyetGio = b.NguoiDuyetGio, NgayDuyetGio = b.NgayDuyetGio
     FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d JOIN dbo._bk_DUAN_QUANLYCONGVIEC_CHITIET_nguoicua_20261211 b ON b.Id = d.Id;
     điểm: trả HR_DIEMTHANG / HR_DIEMTHANG_DUAN từ _bk_*_nguoicua_20261211 (hoặc chạy lại khối 3).
   ============================================================================ */
SET NOCOUNT ON;
DECLARE @map TABLE (Nghi varchar(256), Duyet varchar(256));
INSERT @map VALUES ('vanglh','hieutc'),('thanhhv','hieutc'),('tailt','vietlq'),('huyenttn','vietlq'),('hanhbh','hailq'),('hieut','hailq');

IF OBJECT_ID('dbo._bk_HR_DIEMTHANG_nguoicua_20261211') IS NULL
    SELECT * INTO dbo._bk_HR_DIEMTHANG_nguoicua_20261211 FROM dbo.HR_DIEMTHANG WHERE Nam = 2026;
IF OBJECT_ID('dbo._bk_HR_DIEMTHANG_DUAN_nguoicua_20261211') IS NULL
    SELECT x.* INTO dbo._bk_HR_DIEMTHANG_DUAN_nguoicua_20261211 FROM dbo.HR_DIEMTHANG_DUAN x JOIN dbo.HR_DIEMTHANG d ON d.Id = x.DiemThangId WHERE d.Nam = 2026;
IF OBJECT_ID('dbo._bk_TAIKHOAN_nguoicua_20261211') IS NULL
    SELECT t.Id, t.UserName, t.NguoiQuanLyId, GETDATE() NgaySaoLuu INTO dbo._bk_TAIKHOAN_nguoicua_20261211
    FROM dbo.TAIKHOAN t JOIN @map m ON m.Nghi = t.UserName WHERE ISNULL(t.IsDeleted, 0) = 0;

SELECT d.Id, d.DuyetGio, d.NguoiDuyetGio, d.NgayDuyetGio, d.NguoiTao, d.SoGioCong, m.Duyet
INTO #ds
FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d
JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = d.CongViecId AND ISNULL(c.IsDeleted, 0) = 0
JOIN @map m ON m.Nghi = d.NguoiTao
WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.DuyetGio, 0) = 0 AND d.LyDoTraGio IS NULL
  AND d.NgayHoanThanh >= '2026-01-01' AND d.NgayHoanThanh < '2027-01-01';

BEGIN TRAN;
    UPDATE t SET NguoiQuanLyId = q.Id
    FROM dbo.TAIKHOAN t JOIN @map m ON m.Nghi = t.UserName JOIN dbo.TAIKHOAN q ON q.UserName = m.Duyet AND ISNULL(q.IsDeleted, 0) = 0
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.NguoiQuanLyId, '00000000-0000-0000-0000-000000000000') <> q.Id;

    IF OBJECT_ID('dbo._bk_DUAN_QUANLYCONGVIEC_CHITIET_nguoicua_20261211') IS NULL
        SELECT Id, DuyetGio, NguoiDuyetGio, NgayDuyetGio, NguoiTao, SoGioCong, GETDATE() NgaySaoLuu
        INTO dbo._bk_DUAN_QUANLYCONGVIEC_CHITIET_nguoicua_20261211 FROM #ds;
    ELSE
        INSERT dbo._bk_DUAN_QUANLYCONGVIEC_CHITIET_nguoicua_20261211 (Id, DuyetGio, NguoiDuyetGio, NgayDuyetGio, NguoiTao, SoGioCong, NgaySaoLuu)
        SELECT Id, DuyetGio, NguoiDuyetGio, NgayDuyetGio, NguoiTao, SoGioCong, GETDATE() FROM #ds s
        WHERE NOT EXISTS (SELECT 1 FROM dbo._bk_DUAN_QUANLYCONGVIEC_CHITIET_nguoicua_20261211 b WHERE b.Id = s.Id);
    UPDATE d SET DuyetGio = 1, NguoiDuyetGio = s.Duyet, NgayDuyetGio = GETDATE()
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d JOIN #ds s ON s.Id = d.Id;
COMMIT;
SELECT NguoiTao, Duyet, COUNT(*) SoDong, SUM(SoGioCong) SoGio FROM #ds GROUP BY NguoiTao, Duyet;
GO

/* 3. tính lại điểm 2026 (tháng chưa chốt) */
DECLARE @tk uniqueidentifier, @t int;
DECLARE cu CURSOR LOCAL FAST_FORWARD FOR
    SELECT Id FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0
      AND UserName IN ('vanglh','thanhhv','tailt','huyenttn','hanhbh','hieut','khanhhm','vietlq','hieutc','hailq');
OPEN cu; FETCH NEXT FROM cu INTO @tk;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @t = 1;
    WHILE @t <= MONTH(GETDATE())
    BEGIN
        EXEC dbo.sp_DIEMTHANG_Tinh @iNam = 2026, @iThang = @t, @iTaiKhoanId = @tk, @iGhi = 1;
        SET @t += 1;
    END
    FETCH NEXT FROM cu INTO @tk;
END
CLOSE cu; DEALLOCATE cu;
GO
