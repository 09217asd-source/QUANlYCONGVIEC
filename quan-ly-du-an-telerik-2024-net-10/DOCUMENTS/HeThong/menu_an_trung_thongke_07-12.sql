/* 07/12/2026 — ẨN 2 MỤC MENU TRÙNG sau khi gom thống kê cùng chức năng thành tab (chủ dự án «Ẩn 2 mục»; ghi chú ClaudeMemory/gom-dashboard-tab-0712.md).
   1. «Thông kê số giờ công việc cá nhân» (thongkebaocaocongvieccanhan) — mở CÙNG màn với «Thống kê cá nhân» (thongkebaocaocongvieccanhancontroller).
   2. «Thống kê quản lý chi» (thongkequanlychicontroller) — nay là tab «Thống kê phiếu chi» của /DashBoardTaiChinh («Tổng quan» tài chính, dashboardtaichinhcontroller).
   Chỉ IsShowMenu = 0: KHÔNG xoá dòng, KHÔNG đổi PHANQUYEN → URL vẫn mở, tab vẫn hiện theo quyền Xem.
   An toàn: mỗi mục chỉ ẩn khi mục giữ lại còn hiện VÀ mọi vai trò xem được mục bị ẩn đều xem được mục giữ lại (không ai mất lối vào); ngược lại BỎ QUA.
   Chạy lại được. Đã chạy 07/12/2026: DEV ✓ (ẩn mục 1; mục 2 BỎ QUA — DEV không có dòng dashboardtaichinhcontroller); PROD ✓ (ẩn cả 2, sao lưu _bk_SYS_MENU_an_thongke_20261207, kiểm lại bằng kết nối mới) */
SET NOCOUNT ON;
IF OBJECT_ID('dbo._bk_SYS_MENU_an_thongke_20261207') IS NULL
    SELECT * INTO dbo._bk_SYS_MENU_an_thongke_20261207 FROM dbo.SYS_MENU
    WHERE ControllerName IN ('thongkebaocaocongvieccanhan', 'thongkebaocaocongvieccanhancontroller', 'thongkequanlychicontroller', 'dashboardtaichinhcontroller');

DECLARE @ds TABLE (An varchar(200), Giu varchar(200));
INSERT @ds VALUES ('thongkebaocaocongvieccanhan', 'thongkebaocaocongvieccanhancontroller'), ('thongkequanlychicontroller', 'dashboardtaichinhcontroller');

DECLARE @kq TABLE (An varchar(200), KetQua nvarchar(200));
DECLARE @an varchar(200), @giu varchar(200), @hien bit, @matLoi int;
DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT An, Giu FROM @ds;
OPEN c; FETCH NEXT FROM c INTO @an, @giu;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @hien = CASE WHEN EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @giu AND IsActived = 1 AND IsShowMenu = 1) THEN 1 ELSE 0 END;
    SET @matLoi = (SELECT COUNT(DISTINCT a.VaiTroId) FROM dbo.PHANQUYEN a WHERE a.ControllerName = @an AND a.IsXem = 1
                   AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN b WHERE b.VaiTroId = a.VaiTroId AND b.ControllerName = @giu AND b.IsXem = 1));
    IF @hien = 1 AND @matLoi = 0
    BEGIN
        UPDATE dbo.SYS_MENU SET IsShowMenu = 0 WHERE ControllerName = @an AND IsShowMenu = 1;
        INSERT @kq VALUES (@an, N'ĐÃ ẨN / đã ẩn từ trước');
    END
    ELSE INSERT @kq VALUES (@an, N'BỎ QUA: ' + CASE WHEN @hien = 0 THEN N'mục giữ lại không hiện' ELSE CAST(@matLoi AS nvarchar(10)) + N' vai trò sẽ mất lối vào' END);
    FETCH NEXT FROM c INTO @an, @giu;
END
CLOSE c; DEALLOCATE c;

SELECT k.KetQua, m.ControllerName, m.TenGoi, m.IsActived, m.IsShowMenu
FROM @kq k LEFT JOIN dbo.SYS_MENU m ON m.ControllerName = k.An;

/* ===== PHỤC HỒI =====
UPDATE m SET m.IsShowMenu = b.IsShowMenu FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_an_thongke_20261207 b ON b.ControllerName = m.ControllerName;
*/
