/* Phase 20 (30/11/2026) — đưa màn hình "Cơ hội & báo giá" (/QuanLyDuAn/CoHoi) vào menu trái.
   - SYS_MENU: thêm 1 dòng cùng nhóm với "Theo dõi dự án" (quanlyduancontroller), ngay sau nó.
     ControllerName là khóa chính nên dùng tên riêng 'quanlyduan_cohoicontroller' (chỉ dùng để hiện menu).
   - PHANQUYEN: mỗi vai trò nhận quyền y như quyền "Theo dõi dự án" → ai vào được màn hình (quyền thật xét theo
     QuanLyDuAnController) thì thấy menu; ai không có quyền thì không thấy.
   Chạy lại được nhiều lần (không tạo trùng). Chạy PROD rồi DEV. */
SET NOCOUNT ON;
DECLARE @goc varchar(100) = 'quanlyduancontroller', @moi varchar(100) = 'quanlyduan_cohoicontroller';
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @moi)
    INSERT INTO dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    SELECT @moi, 'quanlyduan', 'cohoi', N'Cơ hội & báo giá', NhomQuyenId, ISNULL(Sort, 0) + 1, 1, 1, 1, 1, 0, 0, 1, 1
    FROM dbo.SYS_MENU WHERE ControllerName = @goc;
INSERT INTO dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), q.VaiTroId, @moi, q.IsXem, q.IsThem, q.IsCapNhat, q.IsXoa, q.IsDuyet, q.IsThongKe
FROM dbo.PHANQUYEN q
WHERE q.ControllerName = @goc
  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.ControllerName = @moi AND x.VaiTroId = q.VaiTroId);
SELECT (SELECT COUNT(*) FROM dbo.SYS_MENU WHERE ControllerName = @moi) SoMenu,
       (SELECT COUNT(*) FROM dbo.PHANQUYEN WHERE ControllerName = @moi) SoQuyen,
       (SELECT COUNT(*) FROM dbo.PHANQUYEN WHERE ControllerName = @moi AND IsXem = 1) SoVaiTroThay;
