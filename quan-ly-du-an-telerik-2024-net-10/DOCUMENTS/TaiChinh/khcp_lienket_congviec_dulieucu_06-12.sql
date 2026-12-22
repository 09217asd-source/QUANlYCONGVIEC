/* 06/12/2026 — LIÊN KẾT LẠI dữ liệu kế hoạch chi phí đã có với CÔNG VIỆC danh mục (CongViecController / DM_CONGVIEC).
   Chủ dự án: «Lập kế hoạch là dự trù tất cả công việc (được định nghĩa trong congviecController): sửa lại và liên kết lại dữ liệu
   đã có sẵn trên hệ thống PROD».
   - Chỉ gắn dòng CHƯA gắn (không đổi liên kết đã có); ghi lịch sử DUAN_KEHOACH_CHIPHI_CONGVIEC_LS (cùng LanId, như sp 'LIENKET').
   - Thứ tự: (1) trùng tên công việc (không dấu, không hoa thường) → (2) bảng quy tắc theo nội dung chi bên dưới.
   - Công việc chưa có trong danh mục thì TẠO (nguyên tắc import-thieu-tu-tao-prod): Scan A2 – A0, Chi phí quản lý dự án,
     Chi phí ngoại giao, Chi phí vận chuyển / di chuyển, Kiểm tra an ninh máy móc. Không đổi số tiền / khối lượng kế hoạch.
   - Idempotent. Sao lưu _bk_DUAN_KEHOACH_CHIPHI_CONGVIEC_20261206 (lần đầu). Nhãn người sửa: claude:lienket-kh-0612.
   Đã chạy: DEV 06/12/2026 · PROD 06/12/2026
   Phục hồi: khối cuối tệp. */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @nguoi VARCHAR(50) = 'claude:lienket-kh-0612';

IF OBJECT_ID('dbo._bk_DUAN_KEHOACH_CHIPHI_CONGVIEC_20261206') IS NULL
    SELECT * INTO dbo._bk_DUAN_KEHOACH_CHIPHI_CONGVIEC_20261206 FROM dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC;

BEGIN TRAN;

/* 1. công việc còn thiếu trong danh mục */
DECLARE @moi TABLE (Ma NVARCHAR(50), TenGoi NVARCHAR(250), DinhMuc NVARCHAR(100), Loai INT);
INSERT @moi VALUES
 (N'scanA2A0',     N'Scan A2 – A0',                          N'Trang', 1),
 (N'cp-quanly',    N'Chi phí quản lý dự án',                 N'đồng',  2),
 (N'cp-ngoaigiao', N'Chi phí ngoại giao (CĐT, cơ quan)',      N'đồng',  2),
 (N'cp-vanchuyen', N'Chi phí vận chuyển, di chuyển',          N'đồng',  2),
 (N'cp-anninh',    N'Kiểm tra an ninh, máy móc trước / sau thi công', N'đồng', 2);
INSERT DM_CONGVIEC (Id, Ma, TenGoi, DinhMuc, LoaiChamCongId, NgayTao, NguoiTao, IsDeleted)
SELECT NEWID(), m.Ma, m.TenGoi, m.DinhMuc, m.Loai, GETDATE(), @nguoi, 0
FROM @moi m WHERE NOT EXISTS (SELECT 1 FROM DM_CONGVIEC d WHERE d.IsDeleted = 0 AND LTRIM(RTRIM(d.Ma)) = m.Ma);

/* 2. quy tắc nội dung chi → mã công việc (so không dấu: bỏ đ→d + Latin1_General_CI_AI — Vietnamese_CI_AI coi â/ê/ô/ơ/ư là chữ riêng) */
DECLARE @qt TABLE (UuTien INT, Mau NVARCHAR(200), Ma NVARCHAR(50));
INSERT @qt VALUES
 (10, N'%thue may scan%', N'cp-thuethietbi'), (11, N'%sever%', N'cp-thuethietbi'), (12, N'%server%', N'cp-thuethietbi'),
 (20, N'scan tai lieu a2%', N'scanA2A0'), (21, N'scan tai lieu a3%', N'scanA3'), (22, N'scan tai lieu a4%', N'scanA4'),
 (30, N'kiem tra nhap lieu%', N'checknl'), (31, N'nhap lieu%', N'nl'),
 (32, N'%dat ten file%', N'datten'), (33, N'tach vb%', N'datten'),
 (34, N'tich hop%', N'bm12-tichhop'), (35, N'chuan hoa du lieu%', N'chdl'),
 (36, N'nen, ky so%', N'bm12-chuanhoadulieunentiffocrnentiffocr'),
 (37, N'phan loai (%', N'pl'), (37, N'phan loai%', N'pl'), (38, N'leader%', N'leader'), (39, N'support%', N'sp'),
 (40, N'quan ly, fix bien muc%', N'bm12-suabienmuc'),
 (41, N'ns khoan chinh ly%', N'chinhly'), (42, N'khoan %', N'chinhly'), (43, N'chinh ly lai%', N'chinhly'),
 (50, N'chi phi cong tac%', N'cp-congtac'), (51, N'tam ung cong tac%', N'cp-congtac'),
 (52, N'chi phi luu tru%', N'cp-luutru'), (53, N'nuoc uong%', N'cp-anuong'), (54, N'bao ve, tap vu%', N'cp-thuenhancong'),
 (55, N'chi phi quan ly du an%', N'cp-quanly'), (56, N'chi phi ngoai giao%', N'cp-ngoaigiao'),
 (57, N'chi phi van chuyen%', N'cp-vanchuyen'), (58, N'chi phi di chuyen%', N'cp-vanchuyen'),
 (59, N'chi phi kiem tra an ninh%', N'cp-anninh'),
 (60, N'van phong pham%', N'cp-inan'), (61, N'o cung%', N'cp-muasam'), (62, N'bia ho so%', N'cp-muasam'), (63, N'hop', N'cp-muasam'),
 (70, N'chi khac%', N'cp-khac'), (71, N'khac', N'cp-khac');

SELECT c.Id DongId, c.KeHoachId,
       COALESCE(
         (SELECT TOP 1 d.Id FROM DM_CONGVIEC d WHERE d.IsDeleted = 0
            AND REPLACE(REPLACE(LTRIM(RTRIM(d.TenGoi)), N'đ', N'd'), N'Đ', N'D') COLLATE Latin1_General_CI_AI = REPLACE(REPLACE(LTRIM(RTRIM(c.NoiDungChi)), N'đ', N'd'), N'Đ', N'D') COLLATE Latin1_General_CI_AI
          ORDER BY d.NgayTao),
         (SELECT TOP 1 d.Id FROM @qt q JOIN DM_CONGVIEC d ON d.IsDeleted = 0 AND LTRIM(RTRIM(d.Ma)) = q.Ma
          WHERE REPLACE(REPLACE(LTRIM(RTRIM(c.NoiDungChi)), N'đ', N'd'), N'Đ', N'D') COLLATE Latin1_General_CI_AI LIKE q.Mau COLLATE Latin1_General_CI_AI
          ORDER BY q.UuTien, d.NgayTao)) CongViecId
INTO #g
FROM DUAN_KEHOACH_CHIPHI_CHITIET c
JOIN DUAN_KEHOACH_CHIPHI h ON h.Id = c.KeHoachId AND h.IsDeleted = 0
WHERE c.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM DUAN_KEHOACH_CHIPHI_CONGVIEC o WHERE o.DongKeHoachId = c.Id);
DELETE #g WHERE CongViecId IS NULL;

DECLARE @lan UNIQUEIDENTIFIER = NEWID();
INSERT DUAN_KEHOACH_CHIPHI_CONGVIEC_LS (LanId, DongKeHoachId, KeHoachId, CongViecCu, CongViecMoi, HeSoCu, HeSoMoi, NguoiSua)
SELECT @lan, DongId, KeHoachId, NULL, CongViecId, NULL, 1, @nguoi FROM #g;
INSERT DUAN_KEHOACH_CHIPHI_CONGVIEC (DongKeHoachId, KeHoachId, CongViecId, HeSo, NguoiSua)
SELECT DongId, KeHoachId, CongViecId, 1, @nguoi FROM #g;
PRINT N'Đã gắn ' + CAST(@@ROWCOUNT AS NVARCHAR(10)) + N' dòng kế hoạch.';
COMMIT;

/* còn chưa gắn (xem tay) */
SELECT LTRIM(RTRIM(c.NoiDungChi)) NoiDungChi, c.DVT, COUNT(*) SoDong
FROM DUAN_KEHOACH_CHIPHI_CHITIET c JOIN DUAN_KEHOACH_CHIPHI h ON h.Id = c.KeHoachId AND h.IsDeleted = 0
WHERE c.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM DUAN_KEHOACH_CHIPHI_CONGVIEC o WHERE o.DongKeHoachId = c.Id)
GROUP BY LTRIM(RTRIM(c.NoiDungChi)), c.DVT;
GO

/* ---- PHỤC HỒI (chỉ chạy khi cần) ----
BEGIN TRAN;
DELETE DUAN_KEHOACH_CHIPHI_CONGVIEC WHERE NguoiSua = 'claude:lienket-kh-0612'
  AND DongKeHoachId NOT IN (SELECT DongKeHoachId FROM dbo._bk_DUAN_KEHOACH_CHIPHI_CONGVIEC_20261206);
DELETE DUAN_KEHOACH_CHIPHI_CONGVIEC_LS WHERE NguoiSua = 'claude:lienket-kh-0612';
UPDATE DM_CONGVIEC SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = 'claude:phuchoi'
 WHERE NguoiTao = 'claude:lienket-kh-0612' AND Id NOT IN (SELECT CongViecId FROM DUAN_KEHOACH_CHIPHI_CONGVIEC);
COMMIT;
*/
