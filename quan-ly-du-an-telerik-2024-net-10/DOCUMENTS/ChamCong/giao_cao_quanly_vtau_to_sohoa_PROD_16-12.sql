/* 16/12/2026 chiều — 26.clyshubvtau: giao lại Trần Văn Thanh Cao (caotvt) quản lý chấm công (Quyen 30, như trước 11:56) + tổ trưởng tổ «Số Hóa».
   Chủ dự án: «phân Cao vào dự án Vũng Tàu làm quản lý» → chọn «Cao tổ Số Hóa» (giữ Thảo). Chỉ PROD.
   Thảo giữ nguyên (phụ trách chính + chủ trì). Thảo CHƯA làm tổ trưởng «Chỉnh Lý»: sp_CL_NHANLUC buộc tổ trưởng nằm trong nhân lực dự án, Thảo không nằm trong đó.
   Sao lưu: _bk_CL_CHAMNHANH_QUANLY_vtau2_20261216, _bk_CL_DUAN_TO_vtau_20261216, _bk_CL_DUAN_TO_NGUOI_vtau_20261216. ĐÃ CHẠY PROD ✓ 16/12 14:39, KHÔNG chạy lại.
   PHỤC HỒI: pq-thuhoi dòng mới của Cao ở màn Phân công; UPDATE CL_DUAN_TO SET ToTruongId = NULL cho tổ «Số Hóa»; DELETE CL_DUAN_TO_NGUOI dòng của Cao (không có trong bản sao lưu). */
SET NOCOUNT ON; SET XACT_ABORT ON;
IF DB_NAME() <> N'QUANLYDUAN_2024' THROW 50001, N'Chỉ chạy trên PROD.', 1;
DECLARE @da UNIQUEIDENTIFIER = 'C97C5482-0874-406C-BBF0-A4409091CCAC', @cao UNIQUEIDENTIFIER = '51871285-6556-48FE-8FBA-60E41D74744D';
IF (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_QUANLY WHERE DuAnId = @da AND TrangThai = 1) <> 1 THROW 50002, N'Phân công quản lý đã đổi — dừng.', 1;
DECLARE @to UNIQUEIDENTIFIER = (SELECT Id FROM dbo.CL_DUAN_TO WHERE DuAnId = @da AND IsDeleted = 0 AND TenTo = N'Số Hóa' AND ToTruongId IS NULL);
IF @to IS NULL THROW 50003, N'Tổ Số Hóa đã đổi — dừng.', 1;
SELECT * INTO dbo._bk_CL_CHAMNHANH_QUANLY_vtau2_20261216 FROM dbo.CL_CHAMNHANH_QUANLY WHERE DuAnId = @da;
SELECT * INTO dbo._bk_CL_DUAN_TO_vtau_20261216 FROM dbo.CL_DUAN_TO WHERE DuAnId = @da;
SELECT x.* INTO dbo._bk_CL_DUAN_TO_NGUOI_vtau_20261216 FROM dbo.CL_DUAN_TO_NGUOI x JOIN dbo.CL_DUAN_TO o ON o.Id = x.ToId WHERE o.DuAnId = @da;
EXEC dbo.sp_CL_CHAMNHANH @iLenh = 'pq-cap', @iJson = N'{"DuAnId":"C97C5482-0874-406C-BBF0-A4409091CCAC","NhanSuId":"51871285-6556-48FE-8FBA-60E41D74744D","Quyen":30,"GhiChu":"16/12 chủ dự án giao lại Cao quản lý, tổ Số Hóa (claude)"}', @iNguoi = N'ceo';
DECLARE @js NVARCHAR(MAX) = (SELECT CAST(@da AS VARCHAR(36)) AS DuAnId, CAST(@to AS VARCHAR(36)) AS Id, N'Số Hóa' AS TenTo, CAST(@cao AS VARCHAR(36)) AS ToTruongId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
EXEC dbo.sp_CL_NHANLUC @iLenh = 'to-luu', @iJson = @js, @iNguoi = N'ceo';
IF (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_QUANLY WHERE DuAnId = @da AND TrangThai = 1) <> 2 OR NOT EXISTS (SELECT 1 FROM dbo.CL_DUAN_TO WHERE Id = @to AND ToTruongId = @cao) THROW 50004, N'Kết quả không đúng — huỷ.', 1;
SELECT N'XONG';
