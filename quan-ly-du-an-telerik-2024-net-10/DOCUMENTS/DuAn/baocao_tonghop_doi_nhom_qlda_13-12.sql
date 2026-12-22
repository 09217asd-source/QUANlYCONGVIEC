/* «Báo cáo tổng hợp» → nhóm menu «Quản lý dự án», đổi tên «Báo cáo & Thống kê» — 13/12/2026
   Chủ dự án: «dời chức năng Báo cáo tổng hợp (quanlyduan/baocaotonghop) vào nhóm menu Quản lý dự án và đổi tên thành Báo cáo & Thống kê».
   - SYS_MENU quanlyduan_baocaotonghopcontroller: NhomQuyenId → nhóm con «05. Báo cáo & Thống kê» của «Quản lý dự án» (thiếu thì tạo, icon fa-chart-line), TenGoi → «Báo cáo & Thống kê».
   - Chỉ đổi nhóm + tên hiển thị; mã chức năng / quyền (PHANQUYEN, HT_QUYEN_RIENG) giữ nguyên → không ai mất / thêm quyền.
   - Dòng cũ quanlyduan_baocaothongkecontroller (ẩn menu) không đụng.
   Idempotent. Sao lưu _bk_SYS_MENU_bcth_nhom_20261213 (lần chạy đầu).
   Đã chạy: DEV ✓ · PROD ✓ 13/12 (chờ chủ dự án «chạy PROD»).
   PHỤC HỒI:
     UPDATE m SET NhomQuyenId = b.NhomQuyenId, TenGoi = b.TenGoi, Sort = b.Sort FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_bcth_nhom_20261213 b ON b.ControllerName = m.ControllerName;
     (nhóm con tạo mới — nếu có — xoá khi không còn dòng nào: DELETE dbo.PHANQUYEN_NHOMQUYEN WHERE Id = <Id in ra lúc chạy> AND NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE NhomQuyenId = <Id>))
*/
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @Ma varchar(200) = 'quanlyduan_baocaotonghopcontroller';
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @Ma) THROW 52740, N'Chưa có chức năng quanlyduan_baocaotonghopcontroller (chạy baocao_tonghop_menu_quyen_13-12.sql trước).', 1;
DECLARE @Cha uniqueidentifier = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE TenGoi = N'Quản lý dự án' AND ParentId IS NULL);
IF @Cha IS NULL THROW 52741, N'Không thấy nhóm gốc «Quản lý dự án».', 1;

IF OBJECT_ID('dbo._bk_SYS_MENU_bcth_nhom_20261213') IS NULL
    SELECT ControllerName, NhomQuyenId, TenGoi, Sort INTO dbo._bk_SYS_MENU_bcth_nhom_20261213 FROM dbo.SYS_MENU WHERE ControllerName = @Ma;

BEGIN TRAN;
DECLARE @Nhom uniqueidentifier = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE ParentId = @Cha AND LTRIM(RTRIM(TenGoi)) = N'05. Báo cáo & Thống kê');
IF @Nhom IS NULL
BEGIN
    SET @Nhom = NEWID();
    INSERT dbo.PHANQUYEN_NHOMQUYEN (Id, TenGoi, Sort, Icon, IsActived, ParentId) VALUES (@Nhom, N'05. Báo cáo & Thống kê', 5, 'fa-chart-line', 1, @Cha);
    PRINT N'Tạo nhóm con 05. Báo cáo & Thống kê: ' + CAST(@Nhom AS varchar(36));
END
ELSE UPDATE dbo.PHANQUYEN_NHOMQUYEN SET IsActived = 1 WHERE Id = @Nhom AND IsActived = 0;

UPDATE dbo.SYS_MENU SET NhomQuyenId = @Nhom, TenGoi = N'Báo cáo & Thống kê', Sort = 1
WHERE ControllerName = @Ma AND (NhomQuyenId <> @Nhom OR TenGoi <> N'Báo cáo & Thống kê' OR Sort <> 1);
COMMIT;

SELECT m.ControllerName, m.TenGoi, g.TenGoi Nhom, p.TenGoi Cha, m.IsShowMenu, m.IsActived
FROM dbo.SYS_MENU m JOIN dbo.PHANQUYEN_NHOMQUYEN g ON g.Id = m.NhomQuyenId LEFT JOIN dbo.PHANQUYEN_NHOMQUYEN p ON p.Id = g.ParentId WHERE m.ControllerName = @Ma;
