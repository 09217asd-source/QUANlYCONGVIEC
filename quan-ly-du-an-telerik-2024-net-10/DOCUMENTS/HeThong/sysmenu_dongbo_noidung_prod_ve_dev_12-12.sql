/* 12/12/2026 — Đồng bộ NỘI DUNG SYS_MENU PROD → DEV (chủ dự án «Đồng bộ 32 dòng»), tiếp sysmenu_dongbo_prod_ve_dev_12-12.sql.
   Dòng có cả hai bên (khoá ControllerName) mà khác: TenGoi, Controller, Action, IsShowMenu, IsActived, CoXem…CoThongKe → lấy theo PROD.
   KHÔNG đổi NhomQuyenId / Sort (mã nhóm DEV khác PROD). CHỈ CHẠY TRÊN DEV, đọc PROD qua tên CSDL — không ghi PROD.
   Rà trước: 32 dòng, không có script chỉ-DEV nào đang thử trên các dòng này (DEV chậm hơn PROD: đổi tên, ẩn menu, bật cờ).
   Idempotent. ĐÃ CHẠY: DEV ✓ 12/12 (32 dòng; chạy lại 0; kiểm lại: DEV = PROD 208 dòng, 0 dòng khác nội dung, PROD không có bảng sao lưu = không bị ghi)
   PHỤC HỒI (DEV): UPDATE d SET TenGoi=b.TenGoi, Controller=b.Controller, Action=b.Action, IsShowMenu=b.IsShowMenu, IsActived=b.IsActived,
       CoXem=b.CoXem, CoThem=b.CoThem, CoCapNhat=b.CoCapNhat, CoXoa=b.CoXoa, CoDuyet=b.CoDuyet, CoThongKe=b.CoThongKe
     FROM dbo.SYS_MENU d JOIN dbo._bk_SYS_MENU_noidung_20261212 b ON b.ControllerName = d.ControllerName;
*/
SET NOCOUNT ON; SET XACT_ABORT ON;
IF DB_NAME() <> N'QUANLYDUAN_2024_DEV' THROW 50001, N'Chỉ chạy trên DEV', 1;
GO
IF OBJECT_ID('dbo._bk_SYS_MENU_noidung_20261212') IS NULL SELECT * INTO dbo._bk_SYS_MENU_noidung_20261212 FROM dbo.SYS_MENU;
GO
SET NOCOUNT ON; SET XACT_ABORT ON;
IF DB_NAME() <> N'QUANLYDUAN_2024_DEV' THROW 50001, N'Chỉ chạy trên DEV', 1;
UPDATE d SET TenGoi = p.TenGoi, Controller = p.Controller, Action = p.Action, IsShowMenu = p.IsShowMenu, IsActived = p.IsActived,
       CoXem = p.CoXem, CoThem = p.CoThem, CoCapNhat = p.CoCapNhat, CoXoa = p.CoXoa, CoDuyet = p.CoDuyet, CoThongKe = p.CoThongKe
FROM dbo.SYS_MENU d JOIN QUANLYDUAN_2024.dbo.SYS_MENU p ON p.ControllerName = d.ControllerName
WHERE ISNULL(p.TenGoi, N'') COLLATE Latin1_General_BIN <> ISNULL(d.TenGoi, N'') COLLATE Latin1_General_BIN
   OR ISNULL(p.Controller, '') <> ISNULL(d.Controller, '') OR ISNULL(p.Action, '') <> ISNULL(d.Action, '')
   OR ISNULL(p.IsShowMenu, 0) <> ISNULL(d.IsShowMenu, 0) OR ISNULL(p.IsActived, 0) <> ISNULL(d.IsActived, 0)
   OR ISNULL(p.CoXem, 0) <> ISNULL(d.CoXem, 0) OR ISNULL(p.CoThem, 0) <> ISNULL(d.CoThem, 0) OR ISNULL(p.CoCapNhat, 0) <> ISNULL(d.CoCapNhat, 0)
   OR ISNULL(p.CoXoa, 0) <> ISNULL(d.CoXoa, 0) OR ISNULL(p.CoDuyet, 0) <> ISNULL(d.CoDuyet, 0) OR ISNULL(p.CoThongKe, 0) <> ISNULL(d.CoThongKe, 0);
SELECT @@ROWCOUNT DongCapNhat;
GO
