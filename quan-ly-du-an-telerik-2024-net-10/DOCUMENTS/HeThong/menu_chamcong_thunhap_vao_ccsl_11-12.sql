/* =====================================================================================================================
   MENU: ĐƯA «CHẤM CÔNG – THU NHẬP» (/Luong/TongThuNhap, SYS_MENU luong_tongthunhapcontroller) VÀO NHÓM «CHẤM CÔNG – SẢN LƯỢNG DỰ ÁN» (11/12/2026)
   Chủ dự án: «Đưa chấm công thu nhập vào luôn nhóm Chấm công - sản lượng».
   · Chỉ đổi NhomQuyenId + Sort của MỘT dòng menu (xếp cuối nhóm). Không đổi quyền (PHANQUYEN giữ nguyên ControllerName), không màn mới,
     không đụng các mục khác của nhóm «03. Chấm công – Thu nhập» và nhóm Chấm công – Sản lượng.
   · Menu mới (sb-menu-bocuc.js) thêm cùng mục vào nhóm «chinhly» — CẦN DEPLOY FE.
   Idempotent. Sao lưu: _bk_SYS_MENU_cctn_20261211. Phục hồi: khối cuối tệp.
   Đã chạy: DEV 11/12/2026 ✓ · PROD 11/12/2026 ✓ (chủ dự án «chạy PROD»).
   ===================================================================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;
DECLARE @nhom UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE TenGoi = N'Chấm công – Sản lượng dự án' AND ISNULL(IsActived, 1) = 1);
IF @nhom IS NULL THROW 50001, N'Không thấy nhóm menu «Chấm công – Sản lượng dự án».', 1;
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'luong_tongthunhapcontroller') THROW 50002, N'Không thấy menu luong_tongthunhapcontroller.', 1;

BEGIN TRAN;
    IF OBJECT_ID('dbo._bk_SYS_MENU_cctn_20261211') IS NULL
        SELECT ControllerName, NhomQuyenId, Sort, NgaySaoLuu = GETDATE() INTO dbo._bk_SYS_MENU_cctn_20261211 FROM dbo.SYS_MENU WHERE ControllerName = 'luong_tongthunhapcontroller';

    DECLARE @sort INT = (SELECT ISNULL(MAX(Sort), 0) + 1 FROM dbo.SYS_MENU WHERE NhomQuyenId = @nhom AND ControllerName <> 'luong_tongthunhapcontroller');
    UPDATE dbo.SYS_MENU SET NhomQuyenId = @nhom, Sort = @sort
    WHERE ControllerName = 'luong_tongthunhapcontroller' AND (NhomQuyenId IS NULL OR NhomQuyenId <> @nhom);
    SELECT DoiNhom = @@ROWCOUNT;
COMMIT;

SELECT m.Sort, m.TenGoi, m.ControllerName, m.IsShowMenu,
       SoVaiTroThay = (SELECT COUNT(*) FROM dbo.PHANQUYEN p WHERE p.ControllerName = m.ControllerName AND p.IsXem = 1)
FROM dbo.SYS_MENU m WHERE m.NhomQuyenId = @nhom AND m.IsActived = 1 ORDER BY m.Sort;

/* ===== PHỤC HỒI =====
UPDATE m SET NhomQuyenId = b.NhomQuyenId, Sort = b.Sort FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_cctn_20261211 b ON b.ControllerName = m.ControllerName;
*/
