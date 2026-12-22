/* 16/12/2026 — chọn sẵn nhóm việc cho 13 dự án đang có người (chủ dự án «Chọn sẵn 13 dự án»), theo việc dự án đang dùng.
   Ghi qua dbo.sp_CL_PHANVIEC_NHOM 'nhom-luu' (có lịch sử). Dự án đã có người chọn nhóm thì BỎ QUA → chạy lại không đổi gì.
   Chỉ lọc danh sách việc khi giao; không đụng phân công, chấm công, tiền công.
   Sao lưu: _bk_CL_DUAN_PHAMVIVIEC_20261216. Phục hồi: chonnhom_13duan_phuchoi_16-12.sql hoặc nút «Lịch sử» từng dự án. Đã chạy: DEV 16/12 (thử, đã gỡ) · PROD ✓ 16/12. */
SET NOCOUNT ON; SET XACT_ABORT ON;
IF OBJECT_ID('dbo._bk_CL_DUAN_PHAMVIVIEC_20261216') IS NULL SELECT * INTO dbo._bk_CL_DUAN_PHAMVIVIEC_20261216 FROM dbo.CL_DUAN_PHAMVIVIEC;
DECLARE @t TABLE (MaDuAn NVARCHAR(200), Nhom VARCHAR(10));
INSERT @t VALUES (N'26.clsh.bhh','CL,SH'),(N'26.clsh.hoahoi','CL,SH'),(N'26.clshdutg','CL,SH'),(N'26.clshlonghai','CL,SH'),(N'26.clshubtg','CL,SH'),
 (N'26.shtudn','CL,SH'),(N'CM_CL_SL','CL,SH'),(N'SVH_DT_GD02','CL,SH'),(N'26.cly.dhdn','CL'),(N'26.clynhontrach','CL'),(N'VCT-Hiday','CL'),
 (N'26.cly.thongnhat','SH'),(N'sh_CM','SH');
DECLARE @id UNIQUEIDENTIFIER, @nhom VARCHAR(10), @j NVARCHAR(MAX);
DECLARE c CURSOR LOCAL STATIC FOR
 SELECT d.Id, t.Nhom FROM @t t JOIN dbo.DUAN_QUANLYDUAN d ON d.MaDuAn = t.MaDuAn AND ISNULL(d.IsDeleted, 0) = 0
 WHERE NOT EXISTS (SELECT 1 FROM dbo.CL_DUAN_PHAMVIVIEC p WHERE p.DuAnId = d.Id AND p.Loai = 'NHOM')
   AND NOT EXISTS (SELECT 1 FROM dbo.CL_DUAN_PHAMVIVIEC_LS s WHERE s.DuAnId = d.Id AND s.Loai = 'NHOM');
OPEN c; FETCH NEXT FROM c INTO @id, @nhom;
WHILE @@FETCH_STATUS = 0
BEGIN
  SET @j = (SELECT N'{"DuAnId":"' + CAST(@id AS NVARCHAR(36)) + N'","Ds":[' + STRING_AGG(N'"' + CAST(l.Id AS NVARCHAR(36)) + N'"', N',') + N']}'
            FROM dbo.DM_LOAIDUAN l WHERE ISNULL(l.IsDeleted, 0) = 0 AND UPPER(LTRIM(RTRIM(l.Ma))) IN (SELECT value FROM STRING_SPLIT(@nhom, ',')));
  IF @j IS NULL THROW 50001, N'Thiếu nhóm việc trong danh mục.', 1;
  EXEC dbo.sp_CL_PHANVIEC_NHOM @iLenh = 'nhom-luu', @iJson = @j, @iNguoi = N'claude:chonnhom-1612';
  FETCH NEXT FROM c INTO @id, @nhom;
END
CLOSE c; DEALLOCATE c;
GO
