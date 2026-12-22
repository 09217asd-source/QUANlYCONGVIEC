/* 09/12/2026 — Gộp 4 màn trùng một phần vào màn gốc «Chấm công sản lượng» (/ChamCongNhanSuDuAn), chủ dự án «Gộp 4 cặp màn».
   4 màn thành tab nhóm «Tổng hợp» của màn gốc (nhúng theo dự án đang chọn, tab theo quyền Xem màn gốc của từng màn):
     Dự án của tôi (quản lý chấm công) · Bảng công dự án · Bảng tiền công sản lượng · Dữ liệu chấm công lao động (danh sách · nhập Excel).
   CHỈ ẩn khỏi menu (IsShowMenu = 0), giữ dòng + quyền: link cũ vẫn mở; /ChamCongChinhLy/MenuDuAnCuaToi chuyển về tab «Dự án của tôi».
   Kiểm PROD 09/12: 73 tài khoản hoạt động — ai có quyền Xem 4 màn đều có quyền Xem màn gốc (0 người mất lối vào).
   Đã chạy: DEV 09/12/2026 ✓ · PROD 10/12/2026 ✓ (chủ dự án «Chạy PROD»; 4 dòng IsShowMenu=0, sao lưu _bk_SYS_MENU_gop4man_20261209 4 dòng). Idempotent.
*/
IF OBJECT_ID('dbo._bk_SYS_MENU_gop4man_20261209') IS NULL
    SELECT * INTO dbo._bk_SYS_MENU_gop4man_20261209 FROM dbo.SYS_MENU
    WHERE ControllerName IN ('chamcongchinhly_menuduancuatoicontroller', 'bangcongcontroller', 'bangluongchinhlycontroller', 'chamcongchinhlycontroller');
GO
UPDATE dbo.SYS_MENU SET IsShowMenu = 0
WHERE ControllerName IN ('chamcongchinhly_menuduancuatoicontroller', 'bangcongcontroller', 'bangluongchinhlycontroller', 'chamcongchinhlycontroller')
  AND IsShowMenu = 1;
SELECT TenGoi, IsShowMenu FROM dbo.SYS_MENU
WHERE ControllerName IN ('chamcongchinhly_menuduancuatoicontroller', 'bangcongcontroller', 'bangluongchinhlycontroller', 'chamcongchinhlycontroller');
GO
/* PHỤC HỒI:
UPDATE m SET IsShowMenu = b.IsShowMenu FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_gop4man_20261209 b ON b.ControllerName = m.ControllerName;
*/
