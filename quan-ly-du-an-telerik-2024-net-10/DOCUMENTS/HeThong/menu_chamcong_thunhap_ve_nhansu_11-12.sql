/* =====================================================================================================================
   MENU: ĐƯA «CHẤM CÔNG – THU NHẬP» (luong_tongthunhapcontroller) VỀ NHÓM «QUẢN LÝ NHÂN SỰ › 03. Chấm công – Thu nhập» (11/12/2026 khuya)
   Chủ dự án: «Chức năng chấm công - thu nhập đưa lên nhóm Quản lý Nhân sự» — đảo phần menu_chamcong_thunhap_vao_ccsl_11-12.sql,
   xếp ĐẦU thành phần 03 (Sort 0 = màn gốc có 5 tab Chấm công · Tiền lương · Tiền công · Bảo hiểm · Tổng thu nhập).
   Chỉ đổi NhomQuyenId + Sort một dòng menu; quyền (PHANQUYEN) không đổi. Menu mới: sb-menu-bocuc.js đã chuyển mục — CẦN DEPLOY FE.
   Idempotent. Sao lưu: _bk_SYS_MENU_cctnns_20261211. Phục hồi: khối cuối tệp.
   Đã chạy: DEV 11/12/2026 ✓ · PROD 11/12/2026 ✓ (chủ dự án «chạy PROD quyền hienltt và menu»)
   ===================================================================================================================== */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @nhom UNIQUEIDENTIFIER = (SELECT TOP 1 n.Id FROM dbo.PHANQUYEN_NHOMQUYEN n JOIN dbo.PHANQUYEN_NHOMQUYEN g ON g.Id = n.ParentId
                                  WHERE n.TenGoi = N'03. Chấm công – Thu nhập' AND g.TenGoi = N'Quản lý Nhân sự');
IF @nhom IS NULL THROW 50001, N'Không thấy nhóm «Quản lý Nhân sự › 03. Chấm công – Thu nhập».', 1;
BEGIN TRAN;
    IF OBJECT_ID('dbo._bk_SYS_MENU_cctnns_20261211') IS NULL
        SELECT ControllerName, NhomQuyenId, Sort, NgaySaoLuu = GETDATE() INTO dbo._bk_SYS_MENU_cctnns_20261211 FROM dbo.SYS_MENU WHERE ControllerName = 'luong_tongthunhapcontroller';
    UPDATE dbo.SYS_MENU SET NhomQuyenId = @nhom, Sort = 0
    WHERE ControllerName = 'luong_tongthunhapcontroller' AND (NhomQuyenId IS NULL OR NhomQuyenId <> @nhom OR Sort <> 0);
    SELECT DoiNhom = @@ROWCOUNT;
COMMIT;
SELECT m.Sort, m.TenGoi, m.ControllerName, m.IsShowMenu FROM dbo.SYS_MENU m WHERE m.NhomQuyenId = @nhom AND m.IsActived = 1 ORDER BY m.Sort;
/* ===== PHỤC HỒI =====
UPDATE m SET NhomQuyenId = b.NhomQuyenId, Sort = b.Sort FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_cctnns_20261211 b ON b.ControllerName = m.ControllerName;
*/
