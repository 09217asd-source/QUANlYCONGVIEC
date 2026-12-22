-- 06/12/2026 — Quyết định nhân sự: tệp đính kèm ghi NGƯỜI XOÁ / NGÀY XOÁ (để màn «Tệp đã xoá…» + Phục hồi hiện đủ).
-- Idempotent: thêm 2 cột nullable vào HR_QUYETDINH_NHANSU_DINHKEM (không EF, không trigger) + CREATE OR ALTER sp_HR_QuyetDinhNhanSu_DinhKem_Delete.
-- Phục hồi tệp (BE QuyetDinhNhanSuService.DinhKemPhucHoi) đặt lại IsDeleted = 0, NgayXoa/NguoiXoa = NULL.
-- KHỐI PHỤC HỒI (trả thủ tục về bản cũ, giữ 2 cột vì vô hại):
--   CREATE OR ALTER PROCEDURE dbo.sp_HR_QuyetDinhNhanSu_DinhKem_Delete @Id UNIQUEIDENTIFIER, @NguoiThaoTac NVARCHAR(256)=N'system'
--   AS BEGIN SET NOCOUNT ON; UPDATE dbo.HR_QUYETDINH_NHANSU_DINHKEM SET IsDeleted=1 WHERE Id=@Id; SELECT 1 AS Success, N'Đã xóa tệp' AS [Message]; END
--   (bản cũ md5 OBJECT_DEFINITION 9CCB6838… — DEV = PROD trước khi chạy)
IF COL_LENGTH('dbo.HR_QUYETDINH_NHANSU_DINHKEM', 'NgayXoa') IS NULL
    ALTER TABLE dbo.HR_QUYETDINH_NHANSU_DINHKEM ADD NgayXoa DATETIME NULL;
GO
IF COL_LENGTH('dbo.HR_QUYETDINH_NHANSU_DINHKEM', 'NguoiXoa') IS NULL
    ALTER TABLE dbo.HR_QUYETDINH_NHANSU_DINHKEM ADD NguoiXoa NVARCHAR(256) NULL;
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_QuyetDinhNhanSu_DinhKem_Delete
    @Id UNIQUEIDENTIFIER, @NguoiThaoTac NVARCHAR(256)=N'system'
AS
BEGIN
  SET NOCOUNT ON;
  -- 06/12/2026: ghi người / ngày xoá (xoá mềm, phục hồi được)
  UPDATE dbo.HR_QUYETDINH_NHANSU_DINHKEM SET IsDeleted=1, NgayXoa=GETDATE(), NguoiXoa=@NguoiThaoTac WHERE Id=@Id AND IsDeleted=0;
  SELECT 1 AS Success, N'Đã xóa tệp' AS [Message];
END
GO
-- ĐÃ CHẠY DEV + PROD 06/12/2026: md5 OBJECT_DEFINITION sp_HR_QuyetDinhNhanSu_DinhKem_Delete F7399BE97CC8991AC53EBF0A2ED4D172 (DEV = PROD);
-- 2 cột NgayXoa, NguoiXoa có ở cả hai. PROD lúc chạy chưa có tệp đính kèm quyết định nào (0 dòng) → không cần sao lưu dữ liệu.
