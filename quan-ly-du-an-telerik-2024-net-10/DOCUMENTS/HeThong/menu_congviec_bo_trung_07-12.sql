/* 07/12/2026 — Nhóm «Công việc»: bỏ 2 mục trùng (chủ dự án «Gộp luôn», sau menu_gomnhom_khoahoc_07-12.sql)
   1) homecontroller «Tổng quan» (= Trang chủ /, đã có ở logo / mục Trang chủ; menu mới sb-menu-bocuc cũng ẩn «home») → IsShowMenu = 0.
      Giữ «Tổng quan» công việc (dashboardcongvieccontroller). Không đổi quyền: /Home vẫn mở được với mọi vai trò như cũ.
   2) thongkebaocaocongvieccanhan «Thông kê số giờ công việc cá nhân» (đường dẫn cũ /thongkebaocaocongvieccanhancontroller/index)
      trùng «Thống kê cá nhân» (thongkebaocaocongvieccanhancontroller) → ẩn chỉ khi mọi vai trò xem được mục cũ đều xem được mục giữ lại (PROD: 0 vai trò mất lối vào).
   Không xoá dòng, không đổi PHANQUYEN. Sao lưu _bk_SYS_MENU_congviec_trung_20261207 + phục hồi cuối tệp. Chạy lại được.
   Đã chạy: DEV 07/12/2026 · PROD 07/12/2026 (chủ dự án «Gộp luôn»). */
SET NOCOUNT ON;
IF OBJECT_ID('dbo._bk_SYS_MENU_congviec_trung_20261207') IS NULL
    SELECT ControllerName, IsShowMenu INTO dbo._bk_SYS_MENU_congviec_trung_20261207 FROM dbo.SYS_MENU
    WHERE ControllerName IN ('homecontroller', 'thongkebaocaocongvieccanhan');

UPDATE dbo.SYS_MENU SET IsShowMenu = 0
WHERE ControllerName = 'homecontroller' AND IsShowMenu = 1
  AND EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'dashboardcongvieccontroller' AND IsActived = 1 AND IsShowMenu = 1);

UPDATE dbo.SYS_MENU SET IsShowMenu = 0
WHERE ControllerName = 'thongkebaocaocongvieccanhan' AND IsShowMenu = 1
  AND EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'thongkebaocaocongvieccanhancontroller' AND IsActived = 1 AND IsShowMenu = 1)
  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN a WHERE a.ControllerName = 'thongkebaocaocongvieccanhan' AND a.IsXem = 1
                  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN b WHERE b.VaiTroId = a.VaiTroId AND b.ControllerName = 'thongkebaocaocongvieccanhancontroller' AND b.IsXem = 1));

SELECT ControllerName, TenGoi, IsShowMenu FROM dbo.SYS_MENU WHERE ControllerName IN ('homecontroller', 'dashboardcongvieccontroller', 'thongkebaocaocongvieccanhan', 'thongkebaocaocongvieccanhancontroller');
/* ===== PHỤC HỒI =====
UPDATE m SET IsShowMenu = b.IsShowMenu FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_congviec_trung_20261207 b ON b.ControllerName = m.ControllerName;
*/
