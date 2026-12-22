/* 12/12/2026 — Tiếp «Đồng bộ DEV» SYS_MENU: 20 dòng chức năng vừa thêm trên DEV (sysmenu_dongbo_prod_ve_dev_12-12.sql) chưa ai có quyền trên DEV
   (PROD: ceo + 8–20 vai trò) → test lại thấy ceo DEV bị mã 0 ở Lương hàng tháng / Việc của tôi / Dashboard… Chép dòng PHANQUYEN của PROD
   cho đúng 20 chức năng đó, chỉ vai trò đã có trên DEV, chỉ dòng (VaiTroId, ControllerName) DEV chưa có. CHỈ CHẠY TRÊN DEV — không ghi PROD.
   Idempotent. ĐÃ CHẠY: DEV ✓ 12/12 (79 dòng theo mã vai trò + 79 dòng ghép theo tên; chạy lại 0; ceo DEV = PROD trên 20 màn; theo tên đăng nhập 634/640 cặp khớp — 6 lệch do tài khoản khác vai trò / nhóm giữa hai bên)
   PHỤC HỒI (DEV): DELETE q FROM dbo.PHANQUYEN q WHERE NOT EXISTS (SELECT 1 FROM dbo._bk_PHANQUYEN_dongbo_20261212 b WHERE b.Id = q.Id);
*/
SET NOCOUNT ON; SET XACT_ABORT ON;
IF DB_NAME() <> N'QUANLYDUAN_2024_DEV' THROW 50001, N'Chỉ chạy trên DEV', 1;
GO
IF OBJECT_ID('dbo._bk_PHANQUYEN_dongbo_20261212') IS NULL SELECT * INTO dbo._bk_PHANQUYEN_dongbo_20261212 FROM dbo.PHANQUYEN;
GO
SET NOCOUNT ON; SET XACT_ABORT ON;
IF DB_NAME() <> N'QUANLYDUAN_2024_DEV' THROW 50001, N'Chỉ chạy trên DEV', 1;
-- vai trò DEV ↔ PROD: cùng mã; không có thì cùng tên (tên duy nhất trên DEV) — DEV/PROD nhiều vai trò cùng tên khác mã (vd «Điều hành (CEO)»)
DECLARE @VT TABLE (ProdId uniqueidentifier PRIMARY KEY, DevId uniqueidentifier);
INSERT @VT SELECT pv.Id, COALESCE(dv.Id, (SELECT MIN(CAST(x.Id AS varchar(36))) FROM dbo.VAITRO x WHERE LTRIM(RTRIM(x.TenGoi)) = LTRIM(RTRIM(pv.TenGoi))
                                                   HAVING COUNT(*) = 1))
FROM QUANLYDUAN_2024.dbo.VAITRO pv LEFT JOIN dbo.VAITRO dv ON dv.Id = pv.Id;
INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT CASE WHEN EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.Id = p.Id) THEN NEWID() ELSE p.Id END,
       vt.DevId, p.ControllerName, p.IsXem, p.IsThem, p.IsCapNhat, p.IsXoa, p.IsDuyet, p.IsThongKe
FROM QUANLYDUAN_2024.dbo.PHANQUYEN p JOIN @VT vt ON vt.ProdId = p.VaiTroId AND vt.DevId IS NOT NULL
WHERE p.ControllerName IN (SELECT m.ControllerName FROM dbo.SYS_MENU m
                           WHERE NOT EXISTS (SELECT 1 FROM dbo._bk_SYS_MENU_dongbo_20261212 b WHERE b.ControllerName = m.ControllerName))
  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN d WHERE d.VaiTroId = vt.DevId AND d.ControllerName = p.ControllerName);
SELECT @@ROWCOUNT DongThem;
GO
