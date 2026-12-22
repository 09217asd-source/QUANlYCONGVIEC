-- =====================================================================
-- 04_SuaDuLieuMoCoi.sql — GHÉP LẠI dữ liệu tài sản bị gắn Guid rỗng 0000… (lỗi BE: Id tài sản chưa cấp khi tạo bản ghi con — đã sửa trong code)
-- Chạy thử (chỉ đọc, PROD 29/11/2026): chuyển giao 197/199, lịch sử sử dụng 23/30 ghép được DUY NHẤT.
-- Quy tắc ghép: cùng người tạo + tạo trong vòng 5 giây với tài sản (chuyển giao: cùng người quản lý nếu tài sản có).
-- Sao lưu trước khi sửa. CHƯA chạy trên PROD (chờ duyệt).
-- =====================================================================
SET XACT_ABORT ON;
BEGIN TRAN;
IF OBJECT_ID('dbo._BK_TS_CHUYENGIAO_20261129') IS NULL SELECT * INTO dbo._BK_TS_CHUYENGIAO_20261129 FROM dbo.THONGTINTAISAN_CHUYENGIAO WHERE TaiSanId = '00000000-0000-0000-0000-000000000000';
IF OBJECT_ID('dbo._BK_TS_LICHSU_20261129') IS NULL SELECT * INTO dbo._BK_TS_LICHSU_20261129 FROM dbo.THONGTINTAISAN_LICHSUSUDUNG WHERE TaiSanId = '00000000-0000-0000-0000-000000000000';

;WITH M AS (SELECT g.Id, MIN(CONVERT(varchar(36), t.Id)) TS FROM dbo.THONGTINTAISAN_CHUYENGIAO g
    JOIN dbo.THONGTINTAISAN t ON t.NguoiTao = g.NguoiTao AND ABS(DATEDIFF(SECOND, t.NgayTao, g.NgayTao)) <= 5 AND (t.NguoiQuanLyId = g.NguoiQuanLyId OR t.NguoiQuanLyId IS NULL)
    WHERE g.TaiSanId = '00000000-0000-0000-0000-000000000000' GROUP BY g.Id HAVING COUNT(*) = 1)
UPDATE g SET TaiSanId = CONVERT(uniqueidentifier, M.TS) FROM dbo.THONGTINTAISAN_CHUYENGIAO g JOIN M ON M.Id = g.Id;

;WITH M AS (SELECT g.Id, MIN(CONVERT(varchar(36), t.Id)) TS FROM dbo.THONGTINTAISAN_LICHSUSUDUNG g
    JOIN dbo.THONGTINTAISAN t ON ABS(DATEDIFF(SECOND, t.NgayTao, g.NgayApDung)) <= 5
    WHERE g.TaiSanId = '00000000-0000-0000-0000-000000000000' GROUP BY g.Id HAVING COUNT(*) = 1)
UPDATE g SET TaiSanId = CONVERT(uniqueidentifier, M.TS) FROM dbo.THONGTINTAISAN_LICHSUSUDUNG g JOIN M ON M.Id = g.Id;
COMMIT;

-- Còn lại sau khi ghép (cần xem tay)
SELECT 'CHUYENGIAO' Bang, Id, NguoiTao, NgayTao FROM dbo.THONGTINTAISAN_CHUYENGIAO WHERE TaiSanId = '00000000-0000-0000-0000-000000000000'
UNION ALL SELECT 'LICHSUSUDUNG', Id, NULL, NgayApDung FROM dbo.THONGTINTAISAN_LICHSUSUDUNG WHERE TaiSanId = '00000000-0000-0000-0000-000000000000';
-- Mã vạch sinh từ Guid rỗng (56 tài sản): mở tài sản và lưu lại trên giao diện sau khi cập nhật BE để sinh mã vạch đúng.
SELECT Id, MaTaiSan, TenTaiSan FROM dbo.THONGTINTAISAN WHERE BarCode LIKE '%00000000%' AND ISNULL(IsDeleted,0) = 0;
