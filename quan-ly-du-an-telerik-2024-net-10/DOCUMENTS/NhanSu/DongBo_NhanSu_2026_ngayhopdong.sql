/* Bổ sung 01/12/2026 — ngày vào / ngày kết thúc hợp đồng khớp lịch sử chi lương 2026 (HR_TRALUONG_THANG), để roster
   point-in-time hiện đúng người ở đúng tháng được trả. Người dùng duyệt 01/12/2026 («Đồng ý, sửa cả hai»).
   Mọi thay đổi ghi HR_NHANSU_DONGBO_LOG (phục hồi được). Chạy được nhiều lần.
   1) Đang làm mà ngày kết thúc hợp đồng < tháng được trả cuối → xoá ngày kết thúc (vd ghi trùng ngày vào 01/01/2026).
   2) Đã nghỉ, chưa có ngày kết thúc → ghi ngày cuối tháng được trả cuối.
   3) Ngày vào công ty sau tháng được trả đầu tiên → ngày đầu tháng được trả đầu tiên. */
SET XACT_ABORT ON;
BEGIN TRAN;
IF OBJECT_ID('tempdb..#T') IS NOT NULL DROP TABLE #T;
SELECT NhanSuId, MIN(Nam * 12 + Thang) kDau, MAX(Nam * 12 + Thang) kCuoi INTO #T FROM dbo.HR_TRALUONG_THANG WHERE IsDeleted = 0 GROUP BY NhanSuId;

INSERT dbo.HR_NHANSU_DONGBO_LOG (NhanSuId, Truong, GiaTriCu, GiaTriMoi, Nguon, NguoiTao)
SELECT ns.Id, 'NgayKetThucHopDong', CONVERT(nvarchar(10), ns.NgayKetThucHopDong, 23), NULL,
       N'Đang làm, được chi lương đến T' + CAST((t.kCuoi - 1) % 12 + 1 AS nvarchar(2)) + N'/2026', 'luongmau-2026'
FROM dbo.THONGTINNHANSU ns JOIN #T t ON t.NhanSuId = ns.Id
WHERE ISNULL(ns.IsDeleted, 0) = 0 AND ISNULL(ns.IsActived, 1) = 1 AND ns.NgayKetThucHopDong < DATEFROMPARTS((t.kCuoi - 1) / 12, (t.kCuoi - 1) % 12 + 1, 1);
UPDATE ns SET NgayKetThucHopDong = NULL, NgaySua = GETDATE(), NguoiSua = 'luongmau-2026'
FROM dbo.THONGTINNHANSU ns JOIN #T t ON t.NhanSuId = ns.Id
WHERE ISNULL(ns.IsDeleted, 0) = 0 AND ISNULL(ns.IsActived, 1) = 1 AND ns.NgayKetThucHopDong < DATEFROMPARTS((t.kCuoi - 1) / 12, (t.kCuoi - 1) % 12 + 1, 1);

INSERT dbo.HR_NHANSU_DONGBO_LOG (NhanSuId, Truong, GiaTriCu, GiaTriMoi, Nguon, NguoiTao)
SELECT ns.Id, 'NgayKetThucHopDong', NULL, CONVERT(nvarchar(10), EOMONTH(DATEFROMPARTS((t.kCuoi - 1) / 12, (t.kCuoi - 1) % 12 + 1, 1)), 23),
       N'Đã nghỉ; lần chi lương cuối T' + CAST((t.kCuoi - 1) % 12 + 1 AS nvarchar(2)) + N'/2026', 'luongmau-2026'
FROM dbo.THONGTINNHANSU ns JOIN #T t ON t.NhanSuId = ns.Id
WHERE ISNULL(ns.IsDeleted, 0) = 0 AND ISNULL(ns.IsActived, 1) = 0 AND ns.NgayKetThucHopDong IS NULL;
UPDATE ns SET NgayKetThucHopDong = EOMONTH(DATEFROMPARTS((t.kCuoi - 1) / 12, (t.kCuoi - 1) % 12 + 1, 1)), NgaySua = GETDATE(), NguoiSua = 'luongmau-2026'
FROM dbo.THONGTINNHANSU ns JOIN #T t ON t.NhanSuId = ns.Id
WHERE ISNULL(ns.IsDeleted, 0) = 0 AND ISNULL(ns.IsActived, 1) = 0 AND ns.NgayKetThucHopDong IS NULL;

INSERT dbo.HR_NHANSU_DONGBO_LOG (NhanSuId, Truong, GiaTriCu, GiaTriMoi, Nguon, NguoiTao)
SELECT ns.Id, 'NgayVaoCty', CONVERT(nvarchar(10), ns.NgayVaoCty, 23), CONVERT(nvarchar(10), DATEFROMPARTS((t.kDau - 1) / 12, (t.kDau - 1) % 12 + 1, 1), 23),
       N'Được chi lương từ T' + CAST((t.kDau - 1) % 12 + 1 AS nvarchar(2)) + N'/2026', 'luongmau-2026'
FROM dbo.THONGTINNHANSU ns JOIN #T t ON t.NhanSuId = ns.Id
WHERE ISNULL(ns.IsDeleted, 0) = 0 AND ns.NgayVaoCty > EOMONTH(DATEFROMPARTS((t.kDau - 1) / 12, (t.kDau - 1) % 12 + 1, 1));
UPDATE ns SET NgayVaoCty = DATEFROMPARTS((t.kDau - 1) / 12, (t.kDau - 1) % 12 + 1, 1), NgaySua = GETDATE(), NguoiSua = 'luongmau-2026'
FROM dbo.THONGTINNHANSU ns JOIN #T t ON t.NhanSuId = ns.Id
WHERE ISNULL(ns.IsDeleted, 0) = 0 AND ns.NgayVaoCty > EOMONTH(DATEFROMPARTS((t.kDau - 1) / 12, (t.kDau - 1) % 12 + 1, 1));
COMMIT;
/* Phục hồi: dùng GiaTriCu trong HR_NHANSU_DONGBO_LOG (NguoiTao = 'luongmau-2026', Truong NgayKetThucHopDong / NgayVaoCty). */
GO
