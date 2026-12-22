/* =====================================================================================================================
   ĐƯA NHÓM «Thống kê - Báo cáo» LÊN CẤP TRÊN (nhóm bình thường) — 08/12/2026
   Chủ dự án 08/12: «cho Thống kê - Báo cáo là nhóm bình thường» → ParentId = NULL (top-level), không còn nằm trong «Quản lý nhân sự».
   Sort = 9 (sau «Quản lý bán hàng»=8, trước «Danh mục»=90).
   Idempotent. Sao lưu ParentId/Sort: _bk_NHOMQUYEN_tkbc2_20261208. Đảo ngược: khối cuối tệp.
   LƯU Ý: menu trái FE có cache (MenuTai + localStorage) → đăng nhập lại / lưu một menu bất kỳ để nạp lại.
   ===================================================================================================================== */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @id UNIQUEIDENTIFIER = '6D8AA260-0382-4EF3-9C3F-4790D0DD37DA';
BEGIN TRAN;
    IF OBJECT_ID('dbo._bk_NHOMQUYEN_tkbc2_20261208') IS NULL
        SELECT Id, TenGoi, ParentId, Sort, IsActived, NgaySaoLuu = GETDATE()
        INTO dbo._bk_NHOMQUYEN_tkbc2_20261208
        FROM dbo.PHANQUYEN_NHOMQUYEN WHERE Id = @id;

    UPDATE dbo.PHANQUYEN_NHOMQUYEN SET ParentId = NULL, Sort = 9, IsActived = 1 WHERE Id = @id;
COMMIT;
SELECT TenGoi, ISNULL(CAST(ParentId AS VARCHAR(36)),'(top-level)') ParentId, Sort, IsActived
FROM dbo.PHANQUYEN_NHOMQUYEN WHERE Id = @id;

/* ===== ĐẢO NGƯỢC =====
UPDATE n SET n.ParentId = b.ParentId, n.Sort = b.Sort, n.IsActived = b.IsActived
FROM dbo.PHANQUYEN_NHOMQUYEN n JOIN dbo._bk_NHOMQUYEN_tkbc2_20261208 b ON b.Id = n.Id;
*/
