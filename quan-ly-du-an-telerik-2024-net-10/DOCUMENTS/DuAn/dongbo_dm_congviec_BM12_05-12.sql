/* =====================================================================================================
   ĐỒNG BỘ DANH MỤC CÔNG VIỆC (DM_CONGVIEC — màn «Thiết lập công việc Dự Án», CongViecController) THEO FILE BM12 (05/12/2026)
   Nguồn: ~/Documents/mau/BM12 HNV T10 SoHoa DU-SH_BinhHungHoa_T10.xlsm, sheet «Start» (23 công việc: STT · Công việc · Định mức / 8h · Đơn vị).
   Nguyên tắc (linh hoạt nhưng kiểm soát):
   - Khớp theo TÊN (bỏ dấu cách, không phân biệt hoa thường). Việc đã có: CHỈ điền «Đơn vị định mức» / «Số lượng định mức» khi đang TRỐNG —
     không đổi mã, tên, mức công, loại chấm công (không làm đổi tiền công đã tính).
   - Việc chưa có: thêm mới, loại chấm công = 1 (Ngày, như các việc cùng nhóm đang dùng), mức công để trống (nhập ở Danh mục / Phân bổ nhanh).
   - Sao lưu toàn bảng trước khi ghi: _bk_DM_CONGVIEC_20261205. Dòng thêm có NguoiTao = 'dongbo-bm12'.
   Idempotent (chạy lại không thêm trùng). Đã chạy: DEV + PROD 05/12/2026 (chủ dự án duyệt «Chạy lên PROD»; md5 SP DEV = PROD).
   PHỤC HỒI:
     DELETE dbo.DM_CONGVIEC WHERE NguoiTao = 'dongbo-bm12'
        AND NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY_CONGVIEC x WHERE x.CongViecId = DM_CONGVIEC.Id);   -- việc đã dùng thì xoá mềm thay vì xoá
     UPDATE c SET c.DinhMuc = b.DinhMuc, c.DonVi = b.DonVi, c.NgaySua = b.NgaySua, c.NguoiSua = b.NguoiSua
       FROM dbo.DM_CONGVIEC c JOIN dbo._bk_DM_CONGVIEC_20261205 b ON b.Id = c.Id;
   ===================================================================================================== */
IF OBJECT_ID('dbo._bk_DM_CONGVIEC_20261205') IS NULL
    SELECT *, GETDATE() AS NgaySaoLuu INTO dbo._bk_DM_CONGVIEC_20261205 FROM dbo.DM_CONGVIEC;
GO
SET XACT_ABORT ON;
BEGIN TRAN;
DECLARE @F TABLE (STT INT, Ma NVARCHAR(50), TenGoi NVARCHAR(200), DinhMuc NVARCHAR(50), DonVi INT);
INSERT @F VALUES
 (1, N'sp', N'Support', NULL, NULL),
 (2, N'checkscan', N'Check scan', N'Trang', 3000),
 (3, N'goghim', N'Gỡ ghim', N'Hồ sơ', 40),
 (4, N'number', N'Đánh số trang', N'Trang', 3000),
 (5, N'leader', N'Leader', NULL, NULL),
 (6, N'scanA01', N'Scan A01', N'Trang', NULL),
 (7, N'scanA02', N'Scan A02', N'Trang', NULL),
 (8, N'scanA11', N'Scan A11', N'Trang', NULL),
 (9, N'scanA12', N'Scan A12', N'Trang', NULL),
 (10, N'scanA21', N'Scan A21', N'Trang', NULL),
 (11, N'scanA22', N'Scan A22', N'Trang', NULL),
 (12, N'scanA3', N'Scan A3', N'Trang', 1300),
 (13, N'scanA32', N'Scan A32', N'Trang', NULL),
 (14, N'scanA4', N'Scan A4', N'Trang', 3000),
 (15, N'scansoxau', N'Scan sổ xấu', N'Trang', NULL),
 (16, N'scanA51', N'Scan A51', N'Trang', NULL),
 (17, N'scanA52', N'Scan A52', N'Trang', NULL),
 (18, N'gopfile', N'Gộp file', N'Hồ sơ', 40),
 (19, N'chinhly', N'Chỉnh lý', NULL, NULL),
 (20, N'checknl', N'Check nhập liệu', N'File', 575),
 (21, N'pl', N'Phân loại', N'Hồ sơ', 3000),
 (22, N'datten', N'Đặt tên', N'Trang', 2000),
 (23, N'nl', N'Nhập liệu', N'File', 460);

-- khớp việc đã có: theo tên bỏ dấu cách (CheckScan = Check scan) hoặc mã (bỏ khoảng trắng thừa)
DECLARE @K TABLE (STT INT PRIMARY KEY, Id UNIQUEIDENTIFIER);
INSERT @K
SELECT f.STT, (SELECT TOP 1 c.Id FROM dbo.DM_CONGVIEC c WHERE ISNULL(c.IsDeleted, 0) = 0
               AND (LOWER(REPLACE(LTRIM(RTRIM(c.TenGoi)), N' ', N'')) = LOWER(REPLACE(f.TenGoi, N' ', N''))
                    OR LOWER(LTRIM(RTRIM(c.Ma))) = LOWER(f.Ma))
               ORDER BY CASE WHEN LOWER(REPLACE(LTRIM(RTRIM(c.TenGoi)), N' ', N'')) = LOWER(REPLACE(f.TenGoi, N' ', N'')) THEN 0 ELSE 1 END, c.NgayTao)
FROM @F f;

-- 1) việc đã có: điền ô trống
UPDATE c SET c.DinhMuc = CASE WHEN NULLIF(LTRIM(RTRIM(c.DinhMuc)), N'') IS NULL THEN f.DinhMuc ELSE c.DinhMuc END,
             c.DonVi   = CASE WHEN ISNULL(c.DonVi, 0) = 0 THEN f.DonVi ELSE c.DonVi END,
             c.NgaySua = GETDATE(), c.NguoiSua = 'dongbo-bm12'
FROM dbo.DM_CONGVIEC c JOIN @K k ON k.Id = c.Id JOIN @F f ON f.STT = k.STT
WHERE (NULLIF(LTRIM(RTRIM(c.DinhMuc)), N'') IS NULL AND f.DinhMuc IS NOT NULL) OR (ISNULL(c.DonVi, 0) = 0 AND f.DonVi IS NOT NULL);
PRINT N'Điền định mức cho việc đã có: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));

-- 2) việc chưa có: thêm
INSERT dbo.DM_CONGVIEC (Id, Ma, TenGoi, DinhMuc, DonVi, LoaiChamCongId, NgayTao, NguoiTao, IsDeleted)
SELECT NEWID(), f.Ma, f.TenGoi, f.DinhMuc, f.DonVi, 1, GETDATE(), 'dongbo-bm12', 0
FROM @F f JOIN @K k ON k.STT = f.STT WHERE k.Id IS NULL;
PRINT N'Thêm việc mới: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));
COMMIT;
GO
