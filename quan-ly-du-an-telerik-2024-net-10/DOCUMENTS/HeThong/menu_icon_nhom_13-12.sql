/* Icon nhóm menu trái (PHANQUYEN_NHOMQUYEN.Icon) — 13/12/2026
   Chủ dự án: «rà icon của tất cả chức năng menu trái: chưa có thì thêm cho đúng ý nghĩa tên, có mà chưa đúng thì cập nhật».
   Icon từng mục (SYS_MENU không có cột icon) nằm ở FE wwwroot/js/sb-menu-bocuc.js; tệp này chỉ sửa icon NHÓM:
     - 3 nhóm con chưa có icon: Tài chính › Lợi nhuận – Phân phối (fa-sack-dollar), Tài chính › Báo cáo – Thống kê (fa-chart-pie), Tài sản › Báo cáo – Thống kê (fa-chart-bar);
     - Quản lý dự án «fad fa-briefcase» (duotone, thiếu nav-icon) → fa-project-diagram;
     - Chấm công – Sản lượng dự án trùng icon Quản lý Nhân sự (fa-users) → fa-hard-hat;
     - Quản lý Tài sản trùng icon nhóm con Bảo trì (fa-tools) → fa-boxes.
   Tra theo TÊN (Id DEV / PROD khác nhau). Idempotent. Sao lưu _bk_PHANQUYEN_NHOMQUYEN_icon_20261213 (lần chạy đầu).
   Đã chạy: DEV ✓ 13/12 · PROD ✓ 13/12 (chủ dự án «Chạy PROD cả hai»; 6 nhóm đổi, sao lưu 41 dòng).
   PHỤC HỒI: UPDATE g SET Icon = b.Icon FROM dbo.PHANQUYEN_NHOMQUYEN g JOIN dbo._bk_PHANQUYEN_NHOMQUYEN_icon_20261213 b ON b.Id = g.Id;
*/
SET NOCOUNT ON;
IF OBJECT_ID('dbo._bk_PHANQUYEN_NHOMQUYEN_icon_20261213') IS NULL
    SELECT Id, TenGoi, Icon INTO dbo._bk_PHANQUYEN_NHOMQUYEN_icon_20261213 FROM dbo.PHANQUYEN_NHOMQUYEN;

DECLARE @S TABLE (Cha NVARCHAR(200) NULL, Ten NVARCHAR(200), Icon NVARCHAR(200));
INSERT @S VALUES
 (NULL, N'Quản lý dự án', N'<i class="fas fa-project-diagram nav-icon"></i>'),
 (NULL, N'Chấm công – Sản lượng dự án', N'<i class="fas fa-hard-hat nav-icon"></i>'),
 (NULL, N'Quản lý Tài sản', N'<i class="fas fa-boxes nav-icon"></i>'),
 (N'Quản lý Tài chính', N'04. Lợi nhuận – Phân phối', N'fa-sack-dollar'),
 (N'Quản lý Tài chính', N'05. Báo cáo – Thống kê', N'fa-chart-pie'),
 (N'Quản lý Tài sản', N'05. Báo cáo – Thống kê', N'fa-chart-bar');

UPDATE g SET Icon = s.Icon
FROM dbo.PHANQUYEN_NHOMQUYEN g
LEFT JOIN dbo.PHANQUYEN_NHOMQUYEN p ON p.Id = g.ParentId
JOIN @S s ON LTRIM(RTRIM(g.TenGoi)) = s.Ten
         AND ((s.Cha IS NULL AND g.ParentId IS NULL) OR LTRIM(RTRIM(p.TenGoi)) = s.Cha)
WHERE ISNULL(g.Icon, N'') <> s.Icon;
SELECT @@ROWCOUNT AS SoDongDoi;
