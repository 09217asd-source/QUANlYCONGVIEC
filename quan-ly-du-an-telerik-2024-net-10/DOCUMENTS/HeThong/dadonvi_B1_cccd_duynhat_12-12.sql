/* =====================================================================
   ĐA ĐƠN VỊ — CÁCH B, ĐỢT B1 (12/12/2026): MỘT NGƯỜI MỘT HỒ SƠ → SỐ CCCD DUY NHẤT TRONG TOÀN CSDL
   Chủ dự án 12/12: «Sửa kiểm trùng CCCD dò cả cơ sở dữ liệu» + «Một người có thể làm ở nhiều đơn vị» + chọn «Cách B»
   (một hồ sơ gắn nhiều đơn vị — thiết kế: DeXuat_DaDonVi_ChoThue_12-12.md mục 12).

   Vì sao ở mức CSDL: hồ sơ THONGTINNHANSU chịu RLS đơn vị (pol_DaDonVi) → kiểm trùng bằng truy vấn chỉ thấy hồ sơ đơn vị mình.
   Chỉ mục DUY NHẤT thì máy chủ luôn kiểm trên toàn bảng, không phụ thuộc người gọi / thủ tục nào ghi (160 thủ tục ghi hồ sơ, đều QUOTED_IDENTIFIER ON).
   - Cột tính CCCD_Khoa (PERSISTED): CCCD bỏ dấu cách / chấm / gạch. Hồ sơ đã xoá, CCCD trống, hoặc SỐ GIẢ (một chữ số lặp lại
     như 999999999999 / 000000000000, hoặc bắt đầu 0000 — mã tỉnh thật 001–096) → khoá riêng theo Id (không tính trùng).
   - Chỉ mục UX_THONGTINNHANSU_CCCD_Khoa (UNIQUE) trên cột đó.
   Đo 12/12 trước khi chạy: PROD 0 nhóm trùng thật (1 nhóm số giả 999999999999 × 3 CTV), DEV 0 nhóm thật (số giả 000000000001).
   Không đổi dữ liệu nào. EF không biết cột mới → không ảnh hưởng đọc/ghi qua EF.
   PHỤC HỒI: DROP INDEX UX_THONGTINNHANSU_CCCD_Khoa ON dbo.THONGTINNHANSU; ALTER TABLE dbo.THONGTINNHANSU DROP COLUMN CCCD_Khoa;
   Idempotent. Chạy: DEV 12/12 ✓ (2 lần; thử: người Golf không thấy hồ sơ HINOVA thêm trùng CCCD viết có chấm → chặn 2601; sửa hồ sơ khác thành trùng → chặn;
     khôi phục hồ sơ đã xoá đang trùng → chặn; 2 hồ sơ số giả 999999999999 / hồ sơ đã xoá trùng → cho) · PROD 12/12 ✓ (chủ dự án «Chạy PROD»): 573 hồ sơ, 304 CCCD thật, định nghĩa cột PROD = DEV,
     thử sửa hồ sơ thành trùng (giao dịch huỷ) → chặn 2601.
   Đi kèm C# (chờ deploy BE): ThongTinNhanSuService.CccdToanCsdl.cs — thêm / sửa / nhập file dò trùng toàn CSDL, hồ sơ đơn vị khác chỉ báo tên đơn vị.
   ===================================================================== */
SET NOCOUNT ON; SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON; SET ANSI_PADDING ON; SET ANSI_WARNINGS ON; SET ARITHABORT ON; SET CONCAT_NULL_YIELDS_NULL ON; SET NUMERIC_ROUNDABORT OFF;
GO
IF COL_LENGTH('dbo.THONGTINNHANSU', 'CCCD_Khoa') IS NULL
    ALTER TABLE dbo.THONGTINNHANSU ADD CCCD_Khoa AS (
        CASE
            WHEN IsDeleted = 1
              OR REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(ISNULL(CCCD, N''))), N' ', N''), N'.', N''), N'-', N'') = N''
              OR REPLICATE(LEFT(REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(CCCD)), N' ', N''), N'.', N''), N'-', N''), 1),
                           LEN(REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(CCCD)), N' ', N''), N'.', N''), N'-', N'')))
                 = REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(CCCD)), N' ', N''), N'.', N''), N'-', N'')
              OR LEFT(REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(CCCD)), N' ', N''), N'.', N''), N'-', N''), 4) = N'0000'
            THEN N'ID:' + CONVERT(nvarchar(36), Id)
            ELSE CONVERT(nvarchar(100), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(CCCD)), N' ', N''), N'.', N''), N'-', N''))
        END) PERSISTED;
GO
-- Còn trùng thật thì dừng, không tạo chỉ mục (báo danh sách để xử lý tay)
IF EXISTS (SELECT CCCD_Khoa FROM dbo.THONGTINNHANSU GROUP BY CCCD_Khoa HAVING COUNT(*) > 1)
BEGIN
    SELECT CCCD_Khoa, COUNT(*) AS SoHoSo, STRING_AGG(CONCAT(MaNhanSu, N' – ', HoTen), N' | ') AS HoSo
    FROM dbo.THONGTINNHANSU GROUP BY CCCD_Khoa HAVING COUNT(*) > 1;
    THROW 51901, N'Còn hồ sơ trùng CCCD thật — gộp / sửa trước rồi chạy lại.', 1;
END
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.THONGTINNHANSU') AND name = 'UX_THONGTINNHANSU_CCCD_Khoa')
    CREATE UNIQUE NONCLUSTERED INDEX UX_THONGTINNHANSU_CCCD_Khoa ON dbo.THONGTINNHANSU (CCCD_Khoa);
GO
SELECT N'Chỉ mục CCCD duy nhất' AS Muc,
       (SELECT COUNT(*) FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.THONGTINNHANSU') AND name = 'UX_THONGTINNHANSU_CCCD_Khoa') AS Co,
       (SELECT COUNT(*) FROM dbo.THONGTINNHANSU WHERE CCCD_Khoa NOT LIKE N'ID:%') AS SoCccdThat;
GO
