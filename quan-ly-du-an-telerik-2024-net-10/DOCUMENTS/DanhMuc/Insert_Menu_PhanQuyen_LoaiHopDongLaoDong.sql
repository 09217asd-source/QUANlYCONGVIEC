-- =============================================
-- Author:		nhidh
-- Create date: 25-11-2026
-- Description:	Thêm menu + phân quyền cho danh mục Loại hợp đồng lao động
--				Menu đặt trong nhóm "Danh mục > Quản lý nhân sự" (cùng nhóm với Hình thức đào tạo)
--				Phân quyền copy theo các vai trò đang có quyền ở Hình thức đào tạo
-- =============================================

-- 1. MENU
IF NOT EXISTS (SELECT 1 FROM SYS_MENU WHERE ControllerName = 'loaihopdonglaodongcontroller')
BEGIN
	INSERT INTO SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort,
		CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
	VALUES ('loaihopdonglaodongcontroller', 'loaihopdonglaodong', 'index', N'Loại hợp đồng lao động',
		'405DD325-A98A-4B57-AC09-D55116585066', 0,
		1, 1, 1, 1, 0, 0, 1, 1)
END
GO

-- 2. PHÂN QUYỀN (copy từ Hình thức đào tạo)
INSERT INTO PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), p.VaiTroId, 'loaihopdonglaodongcontroller', p.IsXem, p.IsThem, p.IsCapNhat, p.IsXoa, 0, 0
FROM PHANQUYEN p
WHERE p.ControllerName = 'hinhthucdaotaocontroller'
AND NOT EXISTS (
	SELECT 1 FROM PHANQUYEN x
	WHERE x.ControllerName = 'loaihopdonglaodongcontroller' AND x.VaiTroId = p.VaiTroId
)
GO
