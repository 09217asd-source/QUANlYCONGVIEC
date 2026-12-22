/* ============================================================================
   «Tổng quan Ban Giám đốc» (/Home/DashboardTong) thành CHỨC NĂNG RIÊNG có quyền Xem — 12/12/2026
   Chủ dự án: «Home/DashboardTong có thể chủ động cấu hình trong chức năng nào để tắt hay hiển thị trên menu» → «Hãy viết thành một chức năng
   riêng và gắn vào menu» (giữ vị trí nhóm Dashboard).
   Trước: mục cứng sb-khung.js, hiện khi gọi được tổng quan toàn công ty (danh sách Ban Giám đốc ở Cấu hình chung HOẶC đủ Thêm/Sửa/Xoá
          Quản lý dự án) → không có chỗ bật/tắt, 5 người có đủ quyền QLDA thấy ngoài ý muốn.
   Sau  : dòng SYS_MENU 'home_dashboardtongcontroller' (chỉ cột Xem, IsShowMenu = 0 — không lặp trong nhóm Quản lý Việc; FE vẽ ở nhóm Dashboard
          theo quyền Xem). Bật/tắt: Phân quyền vai trò / Phân quyền từng người như mọi màn. Số liệu vẫn do SP tổng quan tự kiểm phạm vi
          (Ban Giám đốc ở Cấu hình chung / toàn quyền dự án) — không mở thêm dữ liệu.
   Cấp sẵn Xem (cấp thêm riêng HT_QUYEN_RIENG.MaThem, có nhật ký _LS) cho người đang trong danh sách Ban Giám đốc, trừ admin (toàn quyền sẵn):
          PROD 12/12 = ceo, hienltt. Không vai trò nào đổi quyền.
   Cần FE kèm theo (HomeController.DashboardTong.cs, HomeController.Dashboard.cs, sb-khung.js) — chạy SQL trước hay sau deploy FE đều được:
          FE cũ không đọc dòng mới (IsShowMenu = 0 nên menu cũ không lặp).
   Idempotent.
   ĐÃ CHẠY: DEV ✓ 12/12 · PROD ✓ 12/12 (chủ dự án «Chạy PROD»; SYS_MENU + quyền riêng ceo, hienltt DEV = PROD; menu hiệu lực ceo/hienltt chỉ thêm dòng mới)
   PHỤC HỒI (cuối tệp).
   ============================================================================ */
SET NOCOUNT ON;
DECLARE @Ma varchar(100) = 'home_dashboardtongcontroller';
DECLARE @Nhom uniqueidentifier = ISNULL((SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'homecontroller'),
                                        'A39FBD7C-EAEC-48B2-8DF9-04AFDF21A9F4');   -- nhóm «Quản lý Việc» (cùng nhóm Trang chủ)

IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @Ma)
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES (@Ma, 'home', 'dashboardtong', N'Tổng quan Ban Giám đốc', @Nhom, 0, 1, 0, 0, 0, 0, 0, 1, 0);

DECLARE @Lo uniqueidentifier = NEWID();
DECLARE @LyDo nvarchar(500) = N'Chủ dự án 12/12: «Tổng quan Ban Giám đốc» thành chức năng riêng — giữ người đang trong danh sách Ban Giám đốc (Cấu hình chung) thấy mục menu';
DECLARE @Cap TABLE (TaiKhoanId uniqueidentifier, MaThemCu int NULL, MaBoCu int NULL, CoDong bit);
INSERT @Cap
SELECT a.Id, r.MaThem, r.MaBo, CASE WHEN r.TaiKhoanId IS NULL THEN 0 ELSE 1 END
FROM dbo.TAIKHOAN a
LEFT JOIN dbo.HT_QUYEN_RIENG r ON r.TaiKhoanId = a.Id AND r.ControllerName = @Ma
WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
  AND LOWER(a.UserName) <> 'admin'
  AND dbo.fn_QCV_LaBanGiamDoc(a.UserName) = 1
  AND ISNULL(r.MaThem, 0) & 1 = 0;

INSERT dbo.HT_QUYEN_RIENG_LS (Id, Lo, TaiKhoanId, ControllerName, MaBoCu, MaBoMoi, LyDo, Nguoi, Luc, DaPhucHoi, MaThemCu, MaThemMoi)
SELECT NEWID(), @Lo, c.TaiKhoanId, @Ma, ISNULL(c.MaBoCu, 0), ISNULL(c.MaBoCu, 0), @LyDo, 'claude:tongquan-bgd', GETDATE(), 0, ISNULL(c.MaThemCu, 0), ISNULL(c.MaThemCu, 0) | 1
FROM @Cap c;

UPDATE r SET MaThem = ISNULL(r.MaThem, 0) | 1, LyDo = @LyDo, NguoiSua = 'claude:tongquan-bgd', NgaySua = GETDATE()
FROM dbo.HT_QUYEN_RIENG r JOIN @Cap c ON c.TaiKhoanId = r.TaiKhoanId AND c.CoDong = 1
WHERE r.ControllerName = @Ma;

INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, LyDo, NguoiSua, NgaySua, MaThem)
SELECT c.TaiKhoanId, @Ma, 0, @LyDo, 'claude:tongquan-bgd', GETDATE(), 1 FROM @Cap c WHERE c.CoDong = 0;

-- Kiểm: ai có Xem chức năng mới (quyền hiệu lực, admin luôn toàn quyền)
SELECT a.UserName, dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, @Ma) AS MaQuyen, dbo.fn_QCV_LaBanGiamDoc(a.UserName) AS BanGiamDoc
FROM dbo.TAIKHOAN a
WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND (dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, @Ma) & 1 = 1 OR LOWER(a.UserName) = 'admin');
GO

/* ===== PHỤC HỒI =====
DELETE FROM dbo.HT_QUYEN_RIENG WHERE ControllerName = 'home_dashboardtongcontroller';
DELETE FROM dbo.PHANQUYEN      WHERE ControllerName = 'home_dashboardtongcontroller';
DELETE FROM dbo.SYS_MENU       WHERE ControllerName = 'home_dashboardtongcontroller';
-- (nhật ký HT_QUYEN_RIENG_LS giữ lại; FE mới khi không có dòng này: chỉ admin thấy mục)
*/
