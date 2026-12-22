/* 16/12/2026 — Thu – Chi: bỏ tab nhóm «Theo dõi thu» (trùng Quản lý thu › «Công nợ phải thu» › «Sổ theo dõi thu & hồ sơ lưu»).
   FE: Helpers/NhomTab.cs bỏ tab khỏi nhóm "thuchi". Dòng SYS_MENU quanlythu_theodoithucontroller không còn nơi nào dùng
   (sổ + API kiểm quyền «Quản lý thu») → ẩn khỏi menu + tắt công tắc thừa ở /VaiTro. Đường dẫn /QuanLyThu/TheoDoiThu vẫn tự chuyển
   về /QuanLyThu/Index#theo-doi-thu (không phụ thuộc dòng này).
   PROD trước khi chạy (chỉ đọc 16/12): 5 TK có dòng này (admin, ceo, hailq, hienltt, hieutc) đều có Xem «Quản lý thu» → không ai mất chỗ xem.
   Chạy: DEV ✓ 16/12 · PROD ✓ 17/12 (chủ dự án «Chạy PROD SQL tắt menu Theo dõi thu»; trước True/True → sau False/False).
   Phục hồi: UPDATE dbo.SYS_MENU SET IsActived = 1, IsShowMenu = 1 WHERE ControllerName = 'quanlythu_theodoithucontroller'
*/
SET NOCOUNT ON;
UPDATE dbo.SYS_MENU SET IsActived = 0, IsShowMenu = 0
WHERE ControllerName = 'quanlythu_theodoithucontroller' AND (ISNULL(IsActived, 1) = 1 OR ISNULL(IsShowMenu, 1) = 1);
SELECT ControllerName, TenGoi, IsActived, IsShowMenu FROM dbo.SYS_MENU WHERE ControllerName = 'quanlythu_theodoithucontroller';
