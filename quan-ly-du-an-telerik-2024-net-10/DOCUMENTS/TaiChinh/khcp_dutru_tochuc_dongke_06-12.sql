/* 06/12/2026 — TỔ CHỨC LẠI dòng kế hoạch chi phí đã lưu (PROD) theo «Dự trù công việc»: MỘT dòng kế hoạch / công việc.
   Chủ dự án: «Đồng bộ tổ chức lại dữ liệu đã lưu PROD về chức năng này đảm bảo không mất dữ liệu và cập nhật cho những chức năng khác có liên quan».
   Chạy sau khcp_dutru_dongbo_kehoach_06-12.sql (dự trù đã có cho 12 dự án PROD).

   Vì sao gộp ở máy chủ: popup mới sinh dòng kế hoạch từ dự trù (1 dòng / công việc); dòng thứ 2, 3… cùng công việc sẽ bị bỏ khi Lưu
   → BE xoá mềm dòng đó, còn khoản chi thực tế (DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI.DongKeHoachId) vẫn trỏ dòng đã xoá.
   Gộp trước ở đây để KHÔNG mất liên kết:
     - Mỗi (kế hoạch, công việc) có > 1 dòng: GIỮ dòng có khoản chi thực tế trỏ tới (rồi dòng tiền lớn nhất);
       dòng giữ = tổng thành tiền, số lượng = khối lượng dự trù, thời gian 1, đơn giá = tổng ÷ khối lượng,
       ghi chú «Gộp n dòng: tên 1 | tên 2 …» (+ ghi chú cũ).
     - Khoản chi thực tế trỏ dòng bị gộp → chuyển sang dòng giữ.
     - Dòng bị gộp: XOÁ MỀM (IsDeleted = 1, NguoiXoa = nhãn) — dữ liệu còn nguyên trong bảng + bản sao lưu.
     - Dòng đơn (1 dòng / công việc) và dòng chưa gắn công việc: không đổi.
   Tổng thành tiền mỗi kế hoạch không đổi (kiểm cuối tệp; lệch → THROW, không ghi).
   Sao lưu: _bk_DUAN_KEHOACH_CHIPHI_CHITIET_20261206, _bk_DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_20261206 (cả bảng, tạo một lần).
   Nhãn: 'claude:tochuc-dutru-0612'. Idempotent: chạy lại không còn nhóm > 1 dòng thì không làm gì.
   Đã chạy: DEV 06/12/2026 · PROD 06/12/2026
   Phục hồi: khối cuối tệp. */
SET NOCOUNT ON; SET XACT_ABORT ON;
IF OBJECT_ID('dbo._bk_DUAN_KEHOACH_CHIPHI_CHITIET_20261206') IS NULL
    SELECT * INTO dbo._bk_DUAN_KEHOACH_CHIPHI_CHITIET_20261206 FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET;
IF OBJECT_ID('dbo._bk_DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_20261206') IS NULL
    SELECT * INTO dbo._bk_DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_20261206 FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI;
GO
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @nhan NVARCHAR(100) = N'claude:tochuc-dutru-0612';

SELECT c.Id, c.KeHoachId, kh.DuAnId, l.CongViecId, ISNULL(c.ThanhTien, 0) TT, c.NoiDungChi, c.GhiChu,
       ROW_NUMBER() OVER (PARTITION BY c.KeHoachId, l.CongViecId
                          ORDER BY CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k WHERE k.DongKeHoachId = c.Id) THEN 0 ELSE 1 END,
                                   ISNULL(c.ThanhTien, 0) DESC, c.NgayTao, c.Id) rn,
       COUNT(*) OVER (PARTITION BY c.KeHoachId, l.CongViecId) n
INTO #l
FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET c
JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = c.KeHoachId AND ISNULL(kh.IsDeleted, 0) = 0
JOIN dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC l ON l.DongKeHoachId = c.Id
WHERE ISNULL(c.IsDeleted, 0) = 0;
DELETE #l WHERE n < 2;

SELECT g.KeHoachId, g.CongViecId, g.Id GiuId, s.TT, s.SoDong, s.Ten, dt.KhoiLuong KL
INTO #g
FROM #l g
CROSS APPLY (SELECT SUM(x.TT) TT, COUNT(*) SoDong,
                    STRING_AGG(CAST(LTRIM(RTRIM(ISNULL(x.NoiDungChi, N''))) AS NVARCHAR(MAX)), N' | ') WITHIN GROUP (ORDER BY x.rn) Ten
             FROM #l x WHERE x.KeHoachId = g.KeHoachId AND x.CongViecId = g.CongViecId) s
OUTER APPLY (SELECT SUM(t.KhoiLuong) KhoiLuong FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU t WHERE t.DuAnId = g.DuAnId AND t.CongViecId = g.CongViecId) dt
WHERE g.rn = 1;

SELECT COUNT(*) SoNhom, SUM(SoDong) SoDong, SUM(SoDong) - COUNT(*) SoDongXoaMem, SUM(TT) TongTien,
       (SELECT COUNT(*) FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN #l x ON x.Id = k.DongKeHoachId WHERE x.rn > 1) SoKhoanChiChuyen
FROM #g;

-- tổng theo kế hoạch trước
SELECT c.KeHoachId, SUM(ISNULL(c.ThanhTien, 0)) Tong INTO #truoc
FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET c WHERE ISNULL(c.IsDeleted, 0) = 0 GROUP BY c.KeHoachId;

BEGIN TRAN;
UPDATE k SET DongKeHoachId = g.GiuId
FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k
JOIN #l x ON x.Id = k.DongKeHoachId AND x.rn > 1
JOIN #g g ON g.KeHoachId = x.KeHoachId AND g.CongViecId = x.CongViecId;

UPDATE c SET ThanhTien = g.TT,
             SoLuong = CASE WHEN g.KL > 0 THEN g.KL ELSE c.SoLuong END,
             ThoiGian = CASE WHEN g.KL > 0 THEN 1 ELSE c.ThoiGian END,
             DonGia = CASE WHEN g.KL > 0 THEN ROUND(g.TT / g.KL, 2) ELSE c.DonGia END,
             GhiChu = N'Gộp ' + CAST(g.SoDong AS NVARCHAR(10)) + N' dòng: ' + g.Ten + ISNULL(N' · ' + NULLIF(LTRIM(RTRIM(c.GhiChu)), N''), N''),
             NgaySua = GETDATE(), NguoiSua = @nhan
FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET c JOIN #g g ON g.GiuId = c.Id;

UPDATE c SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = @nhan
FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET c JOIN #l x ON x.Id = c.Id AND x.rn > 1;

IF EXISTS (SELECT 1 FROM #truoc t
           OUTER APPLY (SELECT SUM(ISNULL(c.ThanhTien, 0)) Tong FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET c WHERE c.KeHoachId = t.KeHoachId AND ISNULL(c.IsDeleted, 0) = 0) s
           WHERE ABS(ISNULL(s.Tong, 0) - t.Tong) > 0.5)
    THROW 51938, N'Tổng kế hoạch sau khi gộp bị lệch — huỷ.', 1;
IF EXISTS (SELECT 1 FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN dbo.DUAN_KEHOACH_CHIPHI_CHITIET c ON c.Id = k.DongKeHoachId
           WHERE c.NguoiXoa = @nhan)
    THROW 51937, N'Còn khoản chi thực tế trỏ dòng bị gộp — huỷ.', 1;
COMMIT;

SELECT (SELECT COUNT(*) FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET WHERE NguoiXoa = @nhan) DaXoaMem,
       (SELECT COUNT(*) FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET WHERE NguoiSua = @nhan AND ISNULL(IsDeleted, 0) = 0) DongGop,
       (SELECT SUM(ISNULL(c.ThanhTien, 0)) FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET c JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = c.KeHoachId AND ISNULL(kh.IsDeleted, 0) = 0
        WHERE ISNULL(c.IsDeleted, 0) = 0) TongKeHoach;
GO

/* (2) dòng gộp mang tên dòng đầu (vd. «Thuê máy Scan A4» nhưng gồm cả A3 + server) → nội dung chi = tên công việc;
   tên các dòng cũ đã nằm trong ghi chú «Gộp n dòng: …». Idempotent. */
UPDATE c SET NoiDungChi = cv.TenGoi
FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET c
JOIN dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC l ON l.DongKeHoachId = c.Id
JOIN dbo.DM_CONGVIEC cv ON cv.Id = l.CongViecId
WHERE c.NguoiSua = N'claude:tochuc-dutru-0612' AND ISNULL(c.IsDeleted, 0) = 0 AND c.GhiChu LIKE N'Gộp %' AND ISNULL(c.NoiDungChi, N'') <> cv.TenGoi;
GO

/* ---- PHỤC HỒI (chỉ chạy khi cần) ----
BEGIN TRAN;
UPDATE k SET DongKeHoachId = b.DongKeHoachId FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k
JOIN dbo._bk_DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_20261206 b ON b.Id = k.Id WHERE ISNULL(k.DongKeHoachId, '00000000-0000-0000-0000-000000000000') <> ISNULL(b.DongKeHoachId, '00000000-0000-0000-0000-000000000000');
UPDATE c SET NoiDungChi = b.NoiDungChi, ThanhTien = b.ThanhTien, SoLuong = b.SoLuong, ThoiGian = b.ThoiGian, DonGia = b.DonGia, GhiChu = b.GhiChu,
             NgaySua = b.NgaySua, NguoiSua = b.NguoiSua, IsDeleted = b.IsDeleted, NgayXoa = b.NgayXoa, NguoiXoa = b.NguoiXoa
FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET c JOIN dbo._bk_DUAN_KEHOACH_CHIPHI_CHITIET_20261206 b ON b.Id = c.Id
WHERE c.NguoiSua = N'claude:tochuc-dutru-0612' OR c.NguoiXoa = N'claude:tochuc-dutru-0612';
COMMIT;
*/
