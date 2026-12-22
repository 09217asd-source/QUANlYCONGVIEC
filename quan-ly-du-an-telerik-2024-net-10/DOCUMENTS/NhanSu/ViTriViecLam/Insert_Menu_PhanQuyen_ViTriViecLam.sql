-- =============================================
-- Author:		nhidh
-- Create date: 25-11-2026
-- Description:	Thêm menu + phân quyền cho màn hình Vị trí việc làm & nhân sự
--				Menu đặt trong nhóm "Quản lý nhân sự" (cùng nhóm với Thông tin nhân sự)
--				Phân quyền copy theo các vai trò đang có quyền ở Thông tin nhân sự
--				(chỉ dùng quyền Xem và Cập nhật – cập nhật = phân công nhân sự)
-- =============================================

-- 1. MENU
IF NOT EXISTS (SELECT 1 FROM SYS_MENU WHERE ControllerName = 'vitrivieclamcontroller')
BEGIN
	INSERT INTO SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort,
		CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
	VALUES ('vitrivieclamcontroller', 'vitrivieclam', 'index', N'Vị trí việc làm',
		'3DFF5DC5-FB6C-412A-A0F4-87A44E8736B0', 0,
		1, 0, 1, 0, 0, 0, 1, 1)
END
GO

-- 2. PHÂN QUYỀN (copy từ Thông tin nhân sự)
INSERT INTO PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), p.VaiTroId, 'vitrivieclamcontroller', p.IsXem, 0, p.IsCapNhat, 0, 0, 0
FROM PHANQUYEN p
WHERE p.ControllerName = 'thongtinnhansucontroller'
AND NOT EXISTS (
	SELECT 1 FROM PHANQUYEN x
	WHERE x.ControllerName = 'vitrivieclamcontroller' AND x.VaiTroId = p.VaiTroId
)
GO
