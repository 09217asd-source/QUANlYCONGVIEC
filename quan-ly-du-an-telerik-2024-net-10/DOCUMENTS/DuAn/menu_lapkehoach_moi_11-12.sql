/* ============================================================================
   Menu «Quản lý dự án › Thông tin dự án › Lập kế hoạch dự án» → màn lập kế hoạch mới (11/12/2026 khuya, phiên Mô tả smartbee)
   Chủ dự án: «Đồng ý, cho mở thẳng phần lập kế hoạch mới».
   Trước: kehoachcontroller Action 'index' → /kehoach (màn cũ).
   Sau:   Action 'lapmoi' → FE KeHoachController.LapMoi chuyển /ChiPhiDuAn/IndexNew (Hạng mục → … → Chi phí, Import Excel, xuất Word).
   Cùng controller → quyền menu không đổi. CHỈ chạy khi FE đã có action LapMoi (deploy FE trước, nếu không menu ra 404).
   ĐÃ CHẠY: DEV — không cần (DEV không có dòng kehoachcontroller) · PROD ✓ 11/12 khuya (sau deploy FE, chủ dự án «Đã deploy FE, chạy PROD 2 tệp menu»)
   Phục hồi: UPDATE dbo.SYS_MENU SET Action = 'index' WHERE ControllerName = 'kehoachcontroller' AND Action = 'lapmoi';
   ============================================================================ */
SET NOCOUNT ON;
UPDATE dbo.SYS_MENU SET Action = 'lapmoi' WHERE ControllerName = 'kehoachcontroller' AND Action = 'index';
SELECT ControllerName, Controller, Action, TenGoi FROM dbo.SYS_MENU WHERE ControllerName = 'kehoachcontroller';
GO
