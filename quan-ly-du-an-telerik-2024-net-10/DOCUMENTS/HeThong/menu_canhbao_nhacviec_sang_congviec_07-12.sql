/* =====================================================================
   «Cảnh báo, nhắc việc» (SYS_MENU thongbaocontroller, màn /ThongBao) RA KHỎI nhóm «Hệ thống» → VÀO nhóm «Công việc»
   (07/12/2026, chủ dự án «quyền cảnh báo nhắc việc đưa vào nhóm quản lý công việc luôn», «cho ra khỏi nhóm Hệ thống»)
   - CHỈ đổi SYS_MENU.NhomQuyenId / Sort / TenGoi → menu trái + ma trận phân quyền /VaiTro hiện mục này dưới «Công việc».
   - KHÔNG đổi PHANQUYEN (ai đang có quyền vẫn giữ nguyên), không quyền mới.
   - Idempotent. Sao lưu dòng cũ vào _bk_SYS_MENU_thongbao_20261207 (một lần).
   Đã chạy: DEV ✓ 07/12/2026 · PROD ✓ 07/12/2026 (chủ dự án «Chạy PROD»)
   PHỤC HỒI:
     UPDATE m SET NhomQuyenId = b.NhomQuyenId, Sort = b.Sort, TenGoi = b.TenGoi
     FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_thongbao_20261207 b ON b.ControllerName = m.ControllerName;
   ===================================================================== */
SET XACT_ABORT ON;
BEGIN TRAN;

IF OBJECT_ID('dbo._bk_SYS_MENU_thongbao_20261207') IS NULL
    SELECT ControllerName, NhomQuyenId, Sort, TenGoi, NgaySaoLuu = GETDATE()
    INTO dbo._bk_SYS_MENU_thongbao_20261207
    FROM dbo.SYS_MENU WHERE ControllerName = 'thongbaocontroller';

DECLARE @CongViec UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE TenGoi = N'Công việc' AND ParentId IS NULL AND IsActived = 1);
IF @CongViec IS NULL THROW 51000, N'Không tìm thấy nhóm «Công việc»', 1;

UPDATE dbo.SYS_MENU
SET NhomQuyenId = @CongViec, Sort = 5, TenGoi = N'Cảnh báo, nhắc việc'
WHERE ControllerName = 'thongbaocontroller'
  AND (NhomQuyenId <> @CongViec OR ISNULL(Sort, -1) <> 5 OR ISNULL(TenGoi, N'') <> N'Cảnh báo, nhắc việc');

COMMIT;
GO
