/* =====================================================================================================
   RÀNG BUỘC DUY NHẤT PHANQUYEN (VaiTroId, ControllerName) — 06/12/2026
   Lý do: màn Phân quyền (BE VAITROService.PostPhanQuyenVaiTro) thêm dòng mới khi không có Id → hai người/hai tab cùng phân quyền
   một vai trò sinh dòng trùng (PROD có 23 cặp, đã dọn bằng phanquyen_trung_don_06-12.sql). Code BE đã sửa: không có Id thì tìm theo
   vai trò × màn và cập nhật; đụng ràng buộc thì báo «vừa được người khác phân quyền cùng lúc».
   ControllerName collation CI → không phân biệt hoa/thường. Script dừng (THROW) nếu còn trùng; idempotent.
   ĐÃ CHẠY DEV + PROD 06/12/2026 (chủ dự án: «Kiểm màn Phân quyền rồi thêm ràng buộc duy nhất»): chỉ mục UX_PHANQUYEN_VaiTro_Controller có ở cả hai; DEV thử chèn trùng (khác hoa/thường) bị chặn.
   ===================================================================================================== */
SET NOCOUNT ON;
GO
IF EXISTS (SELECT 1 FROM dbo.PHANQUYEN GROUP BY VaiTroId, ControllerName HAVING COUNT(*) > 1)
    THROW 51992, N'PHANQUYEN còn dòng trùng (VaiTroId, ControllerName) — dọn trước (phanquyen_trung_don_06-12.sql).', 1;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.PHANQUYEN') AND name = 'UX_PHANQUYEN_VaiTro_Controller')
    CREATE UNIQUE NONCLUSTERED INDEX UX_PHANQUYEN_VaiTro_Controller ON dbo.PHANQUYEN (VaiTroId, ControllerName);
GO
/* ---------- GỠ ----------
DROP INDEX IF EXISTS UX_PHANQUYEN_VaiTro_Controller ON dbo.PHANQUYEN;
*/
