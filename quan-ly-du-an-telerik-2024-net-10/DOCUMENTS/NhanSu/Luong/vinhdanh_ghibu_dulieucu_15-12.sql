/* =====================================================================================================================
   15/12/2026 — GHI BÙ BẢNG VINH DANH từ dữ liệu cũ (chủ dự án «Chạy lại toàn bộ dữ liệu trên PROD để ghi nhận thành tích toàn bộ dữ liệu cũ»)
   Nguồn có thật trên PROD (rà 15/12): HR_DIEMTHANG 2025–2026 · DUAN_CONGVIEC_SAO. (Khen thưởng quyết định NHANSU_QUANLYKHENTHUONGKYLUAT,
   chi thưởng dự án, thưởng chuyên cần: 0 dòng → không có gì để ghi.)
   Lời vinh danh viết theo mẫu từ chính số liệu (không suy diễn thêm). Bài đề ngày theo thời điểm đạt được, KHÔNG gửi chuông (tránh dồn hàng trăm thông báo).
     1) «Xuất sắc tháng mm/yyyy» — mọi tháng đã qua có ≥ 1 người đạt xếp loại cao nhất (danh sách tính sống khi đọc như bài tự động)
     2) «Top 1–3 điểm tích luỹ năm yyyy» — năm đã qua (2025)
     3) «n tháng liên tiếp xếp loại Xuất sắc» — chuỗi ≥ 3 tháng liền
     4) «Công việc được chấm 5 sao» — DUAN_CONGVIEC_SAO.KetQua = 5
   Loai 'THANG' / 'THANHTICH' (sp_HR_VinhDanh hiển thị sẵn, không cần sửa code). NguoiTao 'he-thong' → hiện «SmartBee». Khoa duy nhất → chạy lại không trùng.
   ĐÃ CHẠY: DEV ✓ 15/12 (không có dữ liệu cũ → 0 bài) · PROD ✓ 15/12 (chạy thử trong giao dịch rồi huỷ, rồi ghi thật: +22 xuất sắc tháng, 3 top năm 2025, 23 chuỗi, 8 công việc 5 sao → 57 bài; chạy lại +0; 0 chuông)
   PHỤC HỒI: DELETE c FROM dbo.HR_VINHDANH_CAMXUC c JOIN dbo.HR_VINHDANH v ON v.Id = c.BaiId WHERE v.Khoa LIKE 'bu:%' OR (v.Loai='THANG' AND v.NgayTao < '2026-12-01');
             (tương tự _CHUCMUNG) rồi DELETE dbo.HR_VINHDANH WHERE Khoa LIKE 'bu:%' OR (Loai = 'THANG' AND Khoa <> 'thang:2026-11' AND NguoiTao = 'he-thong');
   ===================================================================================================================== */
SET NOCOUNT ON; SET XACT_ABORT ON;
BEGIN TRAN;
DECLARE @truoc int = (SELECT COUNT(*) FROM dbo.HR_VINHDANH);
DECLARE @thangNay int = YEAR(GETDATE()) * 12 + MONTH(GETDATE()) - 1;   -- chỉ số tháng hiện tại (tháng chưa xong không ghi)

/* mốc xuất sắc theo thang điểm hiệu lực từng tháng + danh sách người đạt */
IF OBJECT_ID('tempdb..#xs') IS NOT NULL DROP TABLE #xs;
SELECT d.TaiKhoanId, d.Nam, d.Thang, d.Diem, d.Nam * 12 + d.Thang - 1 AS Idx
INTO #xs
FROM dbo.HR_DIEMTHANG d
CROSS APPLY (SELECT MAX(TRY_CAST(JSON_VALUE(x.value, '$.tu') AS decimal(9,2))) Moc
             FROM dbo.fn_DIEMTHANG_CauHinh(EOMONTH(DATEFROMPARTS(d.Nam, d.Thang, 1))) ch CROSS APPLY OPENJSON(ch.ThamSoJson, '$.xepLoai') x) m
WHERE d.Diem >= m.Moc AND ISNULL(d.DiemLiet, 0) = 0 AND d.Nam * 12 + d.Thang - 1 < @thangNay;

/* 1) Xuất sắc tháng */
INSERT dbo.HR_VINHDANH (Id, Loai, Khoa, TaiKhoanId, Nam, Thang, TieuDe, NoiDung, NguoiTao, NgayTao)
SELECT NEWID(), 'THANG', CONCAT('thang:', t.Nam, '-', RIGHT(CONCAT('0', t.Thang), 2)), NULL, t.Nam, t.Thang,
       CONCAT(N'Xuất sắc tháng ', t.Thang, N'/', t.Nam),
       N'Những đồng nghiệp đạt xếp loại cao nhất theo thang điểm KPI tháng.', 'he-thong',
       DATEADD(hour, 8, CAST(DATEADD(day, 1, EOMONTH(DATEFROMPARTS(t.Nam, t.Thang, 1))) AS datetime))
FROM (SELECT DISTINCT Nam, Thang FROM #xs) t
WHERE NOT EXISTS (SELECT 1 FROM dbo.HR_VINHDANH v WHERE v.Khoa = CONCAT('thang:', t.Nam, '-', RIGHT(CONCAT('0', t.Thang), 2)));
DECLARE @n1 int = @@ROWCOUNT;

/* 2) Top 3 điểm tích luỹ năm đã qua (tổng DiemTichLuy 12 tháng) */
;WITH nam AS (
    SELECT d.TaiKhoanId, d.Nam, SUM(ISNULL(d.DiemTichLuy, 0)) TichLuy,
           (SELECT COUNT(*) FROM #xs x WHERE x.TaiKhoanId = d.TaiKhoanId AND x.Nam = d.Nam) SoThangXs
    FROM dbo.HR_DIEMTHANG d
    WHERE d.Nam < YEAR(GETDATE())
    GROUP BY d.TaiKhoanId, d.Nam
), xh AS (SELECT *, ROW_NUMBER() OVER (PARTITION BY Nam ORDER BY TichLuy DESC) Hang FROM nam WHERE TichLuy > 0)
INSERT dbo.HR_VINHDANH (Id, Loai, Khoa, TaiKhoanId, Nam, Thang, TieuDe, NoiDung, NguoiTao, NgayTao)
SELECT NEWID(), 'THANHTICH', CONCAT('bu:nam:', xh.Nam, ':top', xh.Hang), xh.TaiKhoanId, xh.Nam, 12,
       CONCAT(N'Top ', xh.Hang, N' điểm tích luỹ năm ', xh.Nam),
       CONCAT(N'Cả năm ', xh.Nam, N' tích luỹ ', FORMAT(xh.TichLuy, '#,##0.##', 'vi-VN'), N' điểm',
              CASE WHEN xh.SoThangXs > 0 THEN CONCAT(N', trong đó ', xh.SoThangXs, N' tháng xếp loại Xuất sắc') ELSE N'' END, N'.'),
       'he-thong', DATEADD(hour, 9, CAST(DATEFROMPARTS(xh.Nam + 1, 1, 2) AS datetime))
FROM xh
WHERE xh.Hang <= 3 AND EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.Id = xh.TaiKhoanId)
  AND NOT EXISTS (SELECT 1 FROM dbo.HR_VINHDANH v WHERE v.Khoa = CONCAT('bu:nam:', xh.Nam, ':top', xh.Hang));
DECLARE @n2 int = @@ROWCOUNT;

/* 3) Chuỗi ≥ 3 tháng liên tiếp Xuất sắc (đảo – khoảng) */
;WITH g AS (SELECT TaiKhoanId, Idx, Diem, Idx - ROW_NUMBER() OVER (PARTITION BY TaiKhoanId ORDER BY Idx) Nhom FROM #xs),
c AS (SELECT TaiKhoanId, MIN(Idx) TuIdx, MAX(Idx) DenIdx, COUNT(*) SoThang, AVG(Diem) DiemTB FROM g GROUP BY TaiKhoanId, Nhom HAVING COUNT(*) >= 3)
INSERT dbo.HR_VINHDANH (Id, Loai, Khoa, TaiKhoanId, Nam, Thang, TieuDe, NoiDung, NguoiTao, NgayTao)
SELECT NEWID(), 'THANHTICH', CONCAT('bu:chuoi:', CAST(c.TaiKhoanId AS varchar(36)), ':', c.TuIdx), c.TaiKhoanId, c.DenIdx / 12, c.DenIdx % 12 + 1,
       CONCAT(c.SoThang, N' tháng liên tiếp xếp loại Xuất sắc'),
       CONCAT(N'Từ tháng ', c.TuIdx % 12 + 1, N'/', c.TuIdx / 12, N' đến tháng ', c.DenIdx % 12 + 1, N'/', c.DenIdx / 12,
              N' — điểm tháng bình quân ', FORMAT(c.DiemTB, '0.#', 'vi-VN'), N'.'),
       'he-thong', DATEADD(hour, 9, CAST(DATEADD(day, 1, EOMONTH(DATEFROMPARTS(c.DenIdx / 12, c.DenIdx % 12 + 1, 1))) AS datetime))
FROM c
WHERE EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.Id = c.TaiKhoanId)
  AND NOT EXISTS (SELECT 1 FROM dbo.HR_VINHDANH v WHERE v.Khoa = CONCAT('bu:chuoi:', CAST(c.TaiKhoanId AS varchar(36)), ':', c.TuIdx));
DECLARE @n3 int = @@ROWCOUNT;

/* 4) Công việc được chấm 5 sao */
INSERT dbo.HR_VINHDANH (Id, Loai, Khoa, TaiKhoanId, Nam, Thang, TieuDe, NoiDung, NguoiTao, NgayTao)
SELECT NEWID(), 'THANHTICH', CONCAT('bu:sao:', CAST(s.CongViecId AS varchar(36))), cv.NguoiThucHienId, YEAR(s.NgayCham), MONTH(s.NgayCham),
       N'Công việc được chấm 5 sao',
       LEFT(CONCAT(N'«', LTRIM(RTRIM(cv.TenCongViec)), N'»',
                   CASE WHEN s.DoKho IS NOT NULL THEN CONCAT(N' — độ khó ', s.DoKho, N'/5') ELSE N'' END,
                   CASE WHEN NULLIF(LTRIM(s.NhanXet), N'') IS NOT NULL THEN CONCAT(N'. Nhận xét: ', s.NhanXet) ELSE N'.' END), 1000),
       s.NguoiCham, s.NgayCham
FROM dbo.DUAN_CONGVIEC_SAO s
JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = s.CongViecId
WHERE s.KetQua = 5 AND cv.NguoiThucHienId IS NOT NULL AND s.NgayCham IS NOT NULL
  AND EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.Id = cv.NguoiThucHienId)
  AND NOT EXISTS (SELECT 1 FROM dbo.HR_VINHDANH v WHERE v.Khoa = CONCAT('bu:sao:', CAST(s.CongViecId AS varchar(36))));
DECLARE @n4 int = @@ROWCOUNT;

COMMIT;
SELECT Truoc = @truoc, XuatSacThang = @n1, TopNam = @n2, Chuoi = @n3, Sao5 = @n4, Sau = (SELECT COUNT(*) FROM dbo.HR_VINHDANH);
