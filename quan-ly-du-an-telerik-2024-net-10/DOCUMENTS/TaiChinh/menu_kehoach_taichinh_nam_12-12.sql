/* =====================================================================================================
   MENU «Quản lý Tài chính › 02. Kế hoạch tài chính» trỏ màn mới «Kế hoạch chi phí năm» (4.2) — 12/12/2026
   Chủ dự án: «Menu trỏ màn mới» — Kế hoạch chi phí dự án cũ (kehoachchiphicontroller) vẫn mở được từ Chi phí dự án / Xem dự án, chỉ thôi hiện ở menu.
   · Thêm dòng SYS_MENU 'chiphiduan_kehoachtaichinhcontroller' → /ChiPhiDuAn/KeHoachTaiChinh, đầu nhóm con «02. Kế hoạch tài chính».
   · PHANQUYEN: chép quyền Xem của mục cũ «Kế hoạch chi phí» (cùng người thấy) — KHÔNG quyền mới. Số liệu lương trong màn còn do BE kiểm
     (quyền Xem Bảng lương); sửa / trình: CEO + Kế toán; duyệt: CEO.
   · Mục cũ «Kế hoạch chi phí»: IsShowMenu = 0 (giữ IsActived + PHANQUYEN → lối vào khác vẫn dùng được).
   ⚠ 12/12 sau: chủ dự án «Hiện lại» mục cũ → menu_kehoachchiphi_hienlai_12-12.sql (DEV + PROD ✓); chạy lại tệp này sẽ ẩn mục cũ lần nữa.
   Idempotent. Sao lưu: _bk_SYS_MENU_khtc_20261212. Phục hồi: khối cuối tệp.
   ĐÃ CHẠY: DEV ✓ 12/12/2026 (1 mục + 9 quyền Xem chép, mục cũ ẩn) · PROD ✓ 12/12/2026 (1 mục + 11 quyền Xem, mục cũ ẩn, sao lưu _bk_SYS_MENU_khtc_20261212)
   ===================================================================================================== */
SET NOCOUNT ON; SET XACT_ABORT ON;
BEGIN TRAN;
IF OBJECT_ID('dbo._bk_SYS_MENU_khtc_20261212') IS NULL
    SELECT ControllerName, TenGoi, NhomQuyenId, Sort, IsShowMenu, IsActived, NgaySaoLuu = GETDATE()
    INTO dbo._bk_SYS_MENU_khtc_20261212 FROM dbo.SYS_MENU WHERE ControllerName = 'kehoachchiphicontroller';

INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
SELECT 'chiphiduan_kehoachtaichinhcontroller', 'chiphiduan', 'kehoachtaichinh', N'Kế hoạch chi phí năm', g.NhomQuyenId, 0, 1, 0, 0, 0, 0, 0, 1, 1
FROM dbo.SYS_MENU g
WHERE g.ControllerName = 'kehoachchiphicontroller'
  AND NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU x WHERE x.ControllerName = 'chiphiduan_kehoachtaichinhcontroller');
PRINT N'Thêm mục menu: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));

INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), q.VaiTroId, 'chiphiduan_kehoachtaichinhcontroller', 1, 0, 0, 0, 0, 0
FROM dbo.PHANQUYEN q
WHERE q.ControllerName = 'kehoachchiphicontroller' AND q.IsXem = 1
  AND EXISTS (SELECT 1 FROM dbo.SYS_MENU x WHERE x.ControllerName = 'chiphiduan_kehoachtaichinhcontroller')
  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.ControllerName = 'chiphiduan_kehoachtaichinhcontroller' AND x.VaiTroId = q.VaiTroId);
PRINT N'Chép quyền Xem: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));

UPDATE dbo.SYS_MENU SET IsShowMenu = 0 WHERE ControllerName = 'kehoachchiphicontroller' AND IsShowMenu = 1;
PRINT N'Ẩn mục cũ: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));
COMMIT;

/* ---- PHỤC HỒI ----
BEGIN TRAN;
UPDATE m SET m.IsShowMenu = b.IsShowMenu FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_khtc_20261212 b ON b.ControllerName = m.ControllerName;
DELETE FROM dbo.PHANQUYEN WHERE ControllerName = 'chiphiduan_kehoachtaichinhcontroller';
DELETE FROM dbo.SYS_MENU WHERE ControllerName = 'chiphiduan_kehoachtaichinhcontroller';
COMMIT;
*/
