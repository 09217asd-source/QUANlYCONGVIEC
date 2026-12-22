/* =====================================================================================================================
   12/12/2026 — «Loại tài khoản» (/LoaiTaiKhoan) quản lý ở Danh mục dùng chung, bỏ khỏi menu
   Chủ dự án: «đưa menu loaitaikhoan/index vào danh mục dùng chung và bỏ ra khỏi menu».
   · Như 5 danh mục tổ chức (danhmuc_dungchung_controller_tochuc_12-12.sql): SYS_MENU loaitaikhoancontroller chuyển từ
     «02. Tài khoản – Phân quyền» về nhóm «03. Danh mục dùng chung» + ẩn menu (IsShowMenu = 0).
     GIỮ dòng SYS_MENU + PHANQUYEN (quyền Xem/Sửa danh mục ở lưới chung + ô chọn ở màn Tài khoản vẫn dùng). Đường dẫn /LoaiTaiKhoan vẫn mở được.
   · Lưới sửa: bộ máy danh mục chung đã có «loaitaikhoan» từ đợt 2 (DEV + PROD).
   Idempotent. Sao lưu: _bk_SYS_MENU_loaitk_20261212. Phục hồi: khối cuối tệp.
   Đã chạy: DEV ✓ 12/12 (ẩn menu + nhóm 03, PHANQUYEN giữ nguyên) · PROD ✓ 12/12 (chủ dự án «Chạy PROD»; kết quả = DEV, quyền giữ nguyên)
   ===================================================================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRAN;
IF OBJECT_ID('dbo._bk_SYS_MENU_loaitk_20261212') IS NULL
    SELECT *, NgaySaoLuu = GETDATE() INTO dbo._bk_SYS_MENU_loaitk_20261212 FROM dbo.SYS_MENU WHERE ControllerName = 'loaitaikhoancontroller';
DECLARE @nhom03 UNIQUEIDENTIFIER = (SELECT TOP 1 g.Id FROM dbo.PHANQUYEN_NHOMQUYEN g JOIN dbo.PHANQUYEN_NHOMQUYEN p ON p.Id = g.ParentId
                                    WHERE g.TenGoi = N'03. Danh mục dùng chung' AND p.TenGoi = N'Quản trị hệ thống');
IF @nhom03 IS NULL THROW 51000, N'Thiếu nhóm «03. Danh mục dùng chung».', 1;
UPDATE dbo.SYS_MENU SET NhomQuyenId = @nhom03, IsShowMenu = 0
WHERE ControllerName = 'loaitaikhoancontroller' AND (NhomQuyenId <> @nhom03 OR IsShowMenu <> 0);
COMMIT;
GO

/* ===== PHỤC HỒI =====
UPDATE m SET m.NhomQuyenId = b.NhomQuyenId, m.IsShowMenu = b.IsShowMenu, m.Sort = b.Sort
FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_loaitk_20261212 b ON b.ControllerName = m.ControllerName
WHERE m.ControllerName = 'loaitaikhoancontroller';
*/
