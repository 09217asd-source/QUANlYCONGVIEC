/* 02/12/2026 — DỌN DÒNG QUÁ TRÌNH THÂM NIÊN TRÙNG (người dùng duyệt «Dọn dòng trùng»).
   Nguyễn Xuân Vũ có 2 dòng đang dùng cùng «từ ngày» (do lần nhập ÁP THÂM NIÊN 01/12/2026 17:22 ghi 2 lần):
     • 01/07/2025: CA03E630… (đến ngày trống — sai) và 7E001048… (đến 31/12/2025) → GIỮ 7E001048, ẩn CA03E630.
     • 01/01/2026: A9F7AA19… và 03D1B0EC… (giống hệt) → GIỮ 03D1B0EC (dòng hệ thống đang lấy — tạo sau), ẩn A9F7AA19.
   sp_HR_QuaTrinhThamNien lấy dòng tạo sau cùng mỗi «từ ngày» nên số lương / Lương CB KHÔNG đổi.
   Ẩn mềm (IsDeleted = 1, NguoiSua = 'don-trung-0212'); sao lưu nguyên dòng vào _bk_quatrinh_dontrung_20261202.
   PHỤC HỒI: UPDATE q SET IsDeleted = 0 FROM dbo.HR_QUATRINH_BACLUONG q JOIN dbo._bk_quatrinh_dontrung_20261202 b ON b.Id = q.Id;
   Tổng quát: dòng trùng «từ ngày» khác của người khác cũng được ẩn theo cùng quy tắc (giữ dòng có «đến ngày» hợp lệ, rồi dòng tạo sau). Chạy lại được. PROD (DEV không có dòng trùng). */
IF OBJECT_ID('dbo._bk_quatrinh_dontrung_20261202') IS NULL
    SELECT TOP 0 * INTO dbo._bk_quatrinh_dontrung_20261202 FROM dbo.HR_QUATRINH_BACLUONG;
GO
;WITH Q AS (
    SELECT q.Id, q.NhanSuId, q.TuNgay,
           ROW_NUMBER() OVER (PARTITION BY q.NhanSuId, q.TuNgay
                              ORDER BY CASE WHEN q.DenNgay IS NOT NULL OR NOT EXISTS (SELECT 1 FROM dbo.HR_QUATRINH_BACLUONG s WHERE s.NhanSuId = q.NhanSuId AND ISNULL(s.IsDeleted, 0) = 0 AND s.TuNgay > q.TuNgay) THEN 0 ELSE 1 END,
                                       q.NgayTao DESC) AS rn
    FROM dbo.HR_QUATRINH_BACLUONG q WHERE ISNULL(q.IsDeleted, 0) = 0)
INSERT dbo._bk_quatrinh_dontrung_20261202
SELECT b.* FROM dbo.HR_QUATRINH_BACLUONG b JOIN Q ON Q.Id = b.Id WHERE Q.rn > 1
  AND NOT EXISTS (SELECT 1 FROM dbo._bk_quatrinh_dontrung_20261202 x WHERE x.Id = b.Id);
UPDATE q SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = N'don-trung-0212'
FROM dbo.HR_QUATRINH_BACLUONG q JOIN dbo._bk_quatrinh_dontrung_20261202 b ON b.Id = q.Id WHERE ISNULL(q.IsDeleted, 0) = 0;
SELECT n.HoTen, b.TuNgay, b.DenNgay, b.Id FROM dbo._bk_quatrinh_dontrung_20261202 b JOIN dbo.THONGTINNHANSU n ON n.Id = b.NhanSuId ORDER BY n.HoTen, b.TuNgay;
GO
