/* 02/12/2026 — Menu «Người duyệt lương» trong nhóm Quản lý nhân sự (cùng nhóm Thông tin nhân sự).
   Phân quyền chép theo vai trò đang có quyền ở Thông tin nhân sự (Xem + Cập nhật). Dữ liệu và quyền thao tác thật do sp_HR_LUONG_TrinhDuyet kiểm
   (chỉ ceo hoặc người đang có quyền duyệt mới sửa được danh sách). PROD + DEV. Chạy lại được. */
IF NOT EXISTS (SELECT 1 FROM SYS_MENU WHERE ControllerName = 'nguoiduyetluongcontroller')
    INSERT INTO SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    SELECT 'nguoiduyetluongcontroller', 'nguoiduyetluong', 'index', N'Người duyệt lương', m.NhomQuyenId, 0, 1, 0, 1, 0, 0, 0, 1, 1
    FROM SYS_MENU m WHERE m.ControllerName = 'thongtinnhansucontroller';
GO
INSERT INTO PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), p.VaiTroId, 'nguoiduyetluongcontroller', p.IsXem, 0, p.IsCapNhat, 0, 0, 0
FROM PHANQUYEN p
WHERE p.ControllerName = 'thongtinnhansucontroller'
  AND NOT EXISTS (SELECT 1 FROM PHANQUYEN x WHERE x.ControllerName = 'nguoiduyetluongcontroller' AND x.VaiTroId = p.VaiTroId);
GO
SELECT m.ControllerName, m.TenGoi, (SELECT COUNT(*) FROM PHANQUYEN p WHERE p.ControllerName = m.ControllerName) AS SoVaiTro FROM SYS_MENU m WHERE m.ControllerName = 'nguoiduyetluongcontroller';
GO
