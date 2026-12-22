/* 12/12/2026 — Đồng bộ SYS_MENU PROD → DEV (chủ dự án «Đồng bộ DEV»): DEV thiếu các dòng chức năng PROD có
   (payrollcontroller, dashboardtaichinh, xulycongviec, ketoan…) nên thử quyền trên DEV khác PROD.
   CHỈ CHẠY TRÊN DEV (QUANLYDUAN_2024_DEV) — đọc PROD qua tên CSDL, KHÔNG ghi PROD. Không đẩy DEV → PROD.
   - Chỉ THÊM dòng DEV chưa có (khoá ControllerName); dòng đã có giữ nguyên.
   - Nhóm menu (PHANQUYEN_NHOMQUYEN): ghép theo tên + nhóm cha vào nhóm DEV sẵn có (DEV nhiều nhóm cùng tên khác mã);
     không có mới chép nhóm PROD (giữ mã PROD). Không cấp quyền ai (DEV chỉ thử).
   Idempotent. ĐÃ CHẠY: DEV ✓ 12/12 (thêm 20 dòng menu, 3 nhóm mới «Quản lý dự án» + «01. Tổng quan» + «02. Thông tin dự án», 10 nhóm ghép theo tên; DEV = PROD 208 dòng; chạy lại 0). Chạy nhầm trên PROD bị chặn ở dòng đầu (đã xác nhận PROD không đổi).
   Còn lại (chưa làm): 32 dòng có cả hai bên nhưng khác tên / cờ Co* / IsShowMenu — DEV giữ nguyên.
   PHỤC HỒI (DEV):
     DELETE m FROM dbo.SYS_MENU m WHERE NOT EXISTS (SELECT 1 FROM dbo._bk_SYS_MENU_dongbo_20261212 b WHERE b.ControllerName = m.ControllerName);
     DELETE n FROM dbo.PHANQUYEN_NHOMQUYEN n WHERE NOT EXISTS (SELECT 1 FROM dbo._bk_PHANQUYEN_NHOMQUYEN_dongbo_20261212 b WHERE b.Id = n.Id);
*/
SET NOCOUNT ON; SET XACT_ABORT ON;
IF DB_NAME() <> N'QUANLYDUAN_2024_DEV' THROW 50001, N'Chỉ chạy trên DEV', 1;
GO
IF OBJECT_ID('dbo._bk_SYS_MENU_dongbo_20261212') IS NULL SELECT * INTO dbo._bk_SYS_MENU_dongbo_20261212 FROM dbo.SYS_MENU;
IF OBJECT_ID('dbo._bk_PHANQUYEN_NHOMQUYEN_dongbo_20261212') IS NULL SELECT * INTO dbo._bk_PHANQUYEN_NHOMQUYEN_dongbo_20261212 FROM dbo.PHANQUYEN_NHOMQUYEN;
GO
SET NOCOUNT ON; SET XACT_ABORT ON;
IF DB_NAME() <> N'QUANLYDUAN_2024_DEV' THROW 50001, N'Chỉ chạy trên DEV', 1;
BEGIN TRAN;
DECLARE @Map TABLE (ProdId uniqueidentifier PRIMARY KEY, DevId uniqueidentifier, Moi bit);
-- nhóm PROD cần (của dòng thiếu) + mọi nhóm cha, kèm cấp (gốc = 0)
DECLARE @Can TABLE (Id uniqueidentifier PRIMARY KEY, ParentId uniqueidentifier NULL, TenGoi nvarchar(500), Cap int);
;WITH thieu AS (SELECT DISTINCT p.NhomQuyenId Id FROM QUANLYDUAN_2024.dbo.SYS_MENU p
                WHERE NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU d WHERE d.ControllerName = p.ControllerName)),
 len AS (SELECT n.Id, n.ParentId FROM QUANLYDUAN_2024.dbo.PHANQUYEN_NHOMQUYEN n JOIN thieu t ON t.Id = n.Id
         UNION ALL SELECT n.Id, n.ParentId FROM QUANLYDUAN_2024.dbo.PHANQUYEN_NHOMQUYEN n JOIN len ON len.ParentId = n.Id),
 cap AS (SELECT n.Id, n.ParentId, 0 Cap FROM QUANLYDUAN_2024.dbo.PHANQUYEN_NHOMQUYEN n WHERE n.ParentId IS NULL
         UNION ALL SELECT n.Id, n.ParentId, cap.Cap + 1 FROM QUANLYDUAN_2024.dbo.PHANQUYEN_NHOMQUYEN n JOIN cap ON cap.Id = n.ParentId)
INSERT @Can SELECT DISTINCT n.Id, n.ParentId, n.TenGoi, c.Cap
FROM (SELECT DISTINCT Id FROM len) l JOIN QUANLYDUAN_2024.dbo.PHANQUYEN_NHOMQUYEN n ON n.Id = l.Id JOIN cap c ON c.Id = n.Id;

DECLARE @Id uniqueidentifier, @Cha uniqueidentifier, @Ten nvarchar(500), @ChaDev uniqueidentifier, @Dev uniqueidentifier;
DECLARE cu CURSOR LOCAL FAST_FORWARD FOR SELECT Id, ParentId, TenGoi FROM @Can ORDER BY Cap;
OPEN cu; FETCH NEXT FROM cu INTO @Id, @Cha, @Ten;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @ChaDev = (SELECT DevId FROM @Map WHERE ProdId = @Cha);
    IF @Cha IS NOT NULL AND @ChaDev IS NULL SET @ChaDev = @Cha;          -- cha không nằm trong @Can (đã có trên DEV cùng mã)
    SET @Dev = NULL;
    IF EXISTS (SELECT 1 FROM dbo.PHANQUYEN_NHOMQUYEN WHERE Id = @Id) SET @Dev = @Id;
    IF @Dev IS NULL
        SET @Dev = (SELECT TOP 1 d.Id FROM dbo.PHANQUYEN_NHOMQUYEN d
                    WHERE LTRIM(RTRIM(d.TenGoi)) = LTRIM(RTRIM(@Ten)) AND ((@ChaDev IS NULL AND d.ParentId IS NULL) OR d.ParentId = @ChaDev)
                    ORDER BY ISNULL(d.IsActived, 0) DESC, (SELECT COUNT(*) FROM dbo.SYS_MENU m WHERE m.NhomQuyenId = d.Id) DESC);
    IF @Dev IS NULL
    BEGIN
        INSERT dbo.PHANQUYEN_NHOMQUYEN (Id, TenGoi, Sort, Icon, IsActived, ParentId)
        SELECT n.Id, n.TenGoi, n.Sort, n.Icon, n.IsActived, @ChaDev FROM QUANLYDUAN_2024.dbo.PHANQUYEN_NHOMQUYEN n WHERE n.Id = @Id;
        INSERT @Map VALUES (@Id, @Id, 1);
    END
    ELSE INSERT @Map VALUES (@Id, @Dev, 0);
    FETCH NEXT FROM cu INTO @Id, @Cha, @Ten;
END
CLOSE cu; DEALLOCATE cu;

DECLARE @MenuMoi TABLE (ControllerName varchar(200));
INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
OUTPUT inserted.ControllerName INTO @MenuMoi
SELECT p.ControllerName, p.Controller, p.Action, p.TenGoi, ISNULL(m.DevId, p.NhomQuyenId), p.Sort, p.CoXem, p.CoThem, p.CoCapNhat, p.CoXoa, p.CoDuyet, p.CoThongKe, p.IsActived, p.IsShowMenu
FROM QUANLYDUAN_2024.dbo.SYS_MENU p LEFT JOIN @Map m ON m.ProdId = p.NhomQuyenId
WHERE NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU d WHERE d.ControllerName = p.ControllerName);

SELECT (SELECT COUNT(*) FROM @MenuMoi) DongMenuThem,
       (SELECT COUNT(*) FROM @Map WHERE Moi = 1) NhomThem,
       (SELECT COUNT(*) FROM @Map WHERE Moi = 0) NhomGhep,
       (SELECT COUNT(*) FROM dbo.SYS_MENU) DevSauCung,
       (SELECT COUNT(*) FROM QUANLYDUAN_2024.dbo.SYS_MENU) Prod;
COMMIT;
GO
