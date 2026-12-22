/* ============================================================================
   11/12/2026 — Chủ dự án «Tạo điểm 2025»: điểm tháng T1–T12/2025 toàn công ty + vietlq (trưởng Phòng Dự Án, kiểm tra mọi việc của phòng)
   duyệt giờ năm 2025 của thành viên phòng (cả người đã nghỉ) → giờ duyệt theo đặc tả giờ công (100%, trần 8h/ngày, diem_giocong_dacta_duyet100_11-12_sinh.py).
   1. Thang điểm DIEMTHANG phiên bản mới HIỆU LỰC 01/01/2025 = chép bản đang dùng (đặc tả giờ công, người duyệt 100% trần 8h/ngày), khác duy nhất:
      $.mienTru.ngoaiDienLuong = false — dữ liệu lương 2025 trong phần mềm chỉ có bảng lương T1/T3/T11/T12 (28 người), không có trả lương /
      lương khoán → lọc «diện trả lương» sẽ loại gần hết. Vẫn miễn ceo + không lương (loại 6). Năm 2026 vẫn dùng bản 01/01/2026 (hiệu lực mới hơn).
      Thiếu chấm công: $.thieuChamCong.tuNgay 2026-01-01 → 2025 không trừ. Chuyên cần: không có dữ liệu ngày 2025 → không cộng.
      Tích luỹ 2025 tính theo giờ đã khai (trước $.tichLuy.chiGioDaDuyetTu 12/2026) như 2026.
   2. Duyệt giờ 2025 (ngày hoàn thành trong 2025, việc chưa xoá, chưa duyệt / chưa trả lại) của tramttb, tannd, tailt, huyenttn, anhdhl, linhthp
      → NguoiDuyetGio 'vietlq'. Sao lưu _bk_DUAN_QUANLYCONGVIEC_CHITIET_duyet2025_20261211.
   3. Tính + ghi điểm T1–T12/2025 (cuối tệp, từng tháng — chạy bằng kết nối autocommit, sp_DIEMCHUYENCAN_Chot có ROLLBACK bên trong).
   KHÔNG tính thưởng năm 2025 (sp_THUONGNAM_Tinh) và không đụng lương.
   ĐÃ CHẠY: PROD 11/12/2026 ✓ · DEV: không cần (dữ liệu 2025 chỉ có trên PROD)
   Phục hồi:
     UPDATE d SET DuyetGio = b.DuyetGio, NguoiDuyetGio = b.NguoiDuyetGio, NgayDuyetGio = b.NgayDuyetGio
       FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d JOIN dbo._bk_DUAN_QUANLYCONGVIEC_CHITIET_duyet2025_20261211 b ON b.Id = d.Id;
     DELETE x FROM dbo.HR_DIEMTHANG_DUAN x JOIN dbo.HR_DIEMTHANG d ON d.Id = x.DiemThangId WHERE d.Nam = 2025;
     DELETE dbo.HR_DIEMTHANG WHERE Nam = 2025;
     DELETE dbo.HR_DANHGIA_CAUHINH WHERE Ma = 'DIEMTHANG' AND NguoiTao = 'claude:diem2025-1112';
   ============================================================================ */
SET NOCOUNT ON;
IF NOT EXISTS (SELECT 1 FROM dbo.HR_DANHGIA_CAUHINH WHERE Ma = 'DIEMTHANG' AND NguoiTao = 'claude:diem2025-1112')
INSERT dbo.HR_DANHGIA_CAUHINH (Id, Ma, Ten, PhienBan, HieuLucTu, ThamSoJson, GhiChu, IsActived, IsDeleted, NgayTao, NguoiTao)
SELECT NEWID(), c.Ma, c.Ten, (SELECT MAX(PhienBan) + 1 FROM dbo.HR_DANHGIA_CAUHINH WHERE Ma = 'DIEMTHANG'), '2025-01-01',
       JSON_MODIFY(c.ThamSoJson, '$.mienTru.ngoaiDienLuong', CAST(0 AS bit)),
       N'11/12/2026: thang điểm năm 2025 (chủ dự án «Tạo điểm 2025») — chép phiên bản ' + CAST(c.PhienBan AS nvarchar(10)) +
       N', không lọc diện trả lương (phần mềm thiếu dữ liệu lương 2025). Năm 2026 dùng bản hiệu lực 01/01/2026.',
       1, 0, GETDATE(), 'claude:diem2025-1112'
FROM dbo.fn_DIEMTHANG_CauHinh('2026-12-31') f JOIN dbo.HR_DANHGIA_CAUHINH c ON c.Id = f.Id;
GO
DECLARE @ng TABLE (UserName nvarchar(256) PRIMARY KEY);
INSERT @ng VALUES (N'tramttb'), (N'tannd'), (N'tailt'), (N'huyenttn'), (N'anhdhl'), (N'linhthp');
SELECT d.Id, d.DuyetGio, d.NguoiDuyetGio, d.NgayDuyetGio, d.NguoiTao, d.SoGioCong INTO #ds
FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d
JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = d.CongViecId AND ISNULL(c.IsDeleted, 0) = 0
JOIN @ng n ON n.UserName = d.NguoiTao
WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.DuyetGio, 0) = 0 AND d.LyDoTraGio IS NULL
  AND d.NgayHoanThanh >= '2025-01-01' AND d.NgayHoanThanh < '2026-01-01';
BEGIN TRAN;
IF OBJECT_ID('dbo._bk_DUAN_QUANLYCONGVIEC_CHITIET_duyet2025_20261211') IS NULL
    SELECT Id, DuyetGio, NguoiDuyetGio, NgayDuyetGio, NguoiTao, SoGioCong, GETDATE() NgaySaoLuu
    INTO dbo._bk_DUAN_QUANLYCONGVIEC_CHITIET_duyet2025_20261211 FROM #ds;
UPDATE d SET DuyetGio = 1, NguoiDuyetGio = 'vietlq', NgayDuyetGio = GETDATE()
FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d JOIN #ds s ON s.Id = d.Id;
SELECT NguoiTao, COUNT(*) SoDong, SUM(SoGioCong) SoGio FROM #ds GROUP BY NguoiTao;
COMMIT;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2025, 1, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2025, 2, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2025, 3, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2025, 4, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2025, 5, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2025, 6, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2025, 7, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2025, 8, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2025, 9, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2025, 10, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2025, 11, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2025, 12, NULL, 1;
GO
