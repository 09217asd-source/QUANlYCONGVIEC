/* 09/12/2026 — Ẩn mục menu «Chấm công nhanh · QR» (nhóm Chấm công – Sản lượng dự án)
   Lý do (chủ dự án «làm luôn»): toàn bộ Chấm công nhanh đã gộp vào màn «Chấm công sản lượng» (/ChamCongNhanSuDuAn, tab Hằng ngày · Theo dõi · Thiết lập);
   mục menu này chỉ mở lại chính màn đó → trùng. CHỈ ẩn (IsShowMenu = 0), giữ dòng + quyền: link cũ /ChamCongChinhLy/MenuChamNhanh vẫn chạy.
   Đã chạy: DEV 09/12/2026 ✓ · PROD 09/12/2026 ✓ (chủ dự án «Chạy PROD»). Idempotent.
*/
IF OBJECT_ID('dbo._bk_SYS_MENU_an_chamnhanh_20261209') IS NULL
    SELECT * INTO dbo._bk_SYS_MENU_an_chamnhanh_20261209 FROM dbo.SYS_MENU WHERE Controller = 'chamcongchinhly' AND Action = 'menuchamnhanh';
GO
UPDATE dbo.SYS_MENU SET IsShowMenu = 0 WHERE Controller = 'chamcongchinhly' AND Action = 'menuchamnhanh' AND IsShowMenu = 1;
SELECT TenGoi, IsShowMenu FROM dbo.SYS_MENU WHERE Controller = 'chamcongchinhly' AND Action = 'menuchamnhanh';
GO
/* PHỤC HỒI:
UPDATE m SET IsShowMenu = b.IsShowMenu FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_an_chamnhanh_20261209 b ON b.ControllerName = m.ControllerName;
*/
