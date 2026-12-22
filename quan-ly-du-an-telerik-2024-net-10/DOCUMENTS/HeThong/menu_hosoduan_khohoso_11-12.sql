/* ============================================================================
   Menu trái «Hồ sơ dự án» → kho hồ sơ có hạn sử dụng (11/12/2026 tối, phiên Mô tả smartbee — demo menu PROD, mục 2.4)
   Trước: hosoduancontroller Action 'index' → /hosoduan (màn cũ, không có hạn sử dụng).
   Sau:   Action 'khohoso' → FE HoSoDuAnController.KhoHoSo chuyển /HoSoDuAn/HoSoChung?tab=luutru (cột hạn, lọc hạn, Đặt hạn).
   Cùng controller → quyền không đổi. CHỈ chạy khi FE đã có action KhoHoSo (deploy FE trước, nếu không menu ra 404).
   ĐÃ CHẠY: DEV ✓ 11/12 tối (1 dòng, index → khohoso) · PROD ✓ 11/12 khuya (sau deploy FE, chủ dự án «Đã deploy FE, chạy PROD 2 tệp menu»)
   Phục hồi: UPDATE dbo.SYS_MENU SET Action = 'index' WHERE ControllerName = 'hosoduancontroller';
   ============================================================================ */
SET NOCOUNT ON;
UPDATE dbo.SYS_MENU SET Action = 'khohoso' WHERE ControllerName = 'hosoduancontroller' AND Action = 'index';
SELECT ControllerName, Controller, Action, TenGoi FROM dbo.SYS_MENU WHERE ControllerName = 'hosoduancontroller';
GO
