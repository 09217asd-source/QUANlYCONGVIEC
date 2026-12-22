/* =====================================================================================================================
   CHUYỂN MENU «Phân công dự án» → nhóm «Chấm công – Sản lượng dự án» (08/12/2026)
   Chủ dự án 08/12: «phancongduan dùng để bố trí nhân sự thực hiện dự án → đưa vào Chấm công sản lượng (hoặc Công việc)».
   Trước đây nằm ở «Quản lý dự án › 02. Thông tin dự án» nên khi ở khu Chấm công nhìn như bị mất.
   Chỉ đổi NhomQuyenId (gom nhóm / hiển thị menu trái), KHÔNG đổi quyền thật (PHANQUYEN khoá theo ControllerName).
   Nhóm đích resolve theo TÊN để an toàn DEV/PROD (Id khác nhau). Idempotent. Sao lưu: _bk_SYS_MENU_phancongduan_20261208. Đảo ngược: khối cuối.
   Đã chạy: DEV 08/12/2026 ✓ · PROD 08/12/2026 ✓ (chủ dự án đang dùng PROD, báo lỗi mất menu + chỉ định nhóm đích).
            Menu trái FE có cache (MenuTai + localStorage) → đăng nhập lại / lưu một menu để nạp lại.
   ===================================================================================================================== */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @dich UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE TenGoi = N'Chấm công – Sản lượng dự án');
IF @dich IS NULL BEGIN RAISERROR(N'Không thấy nhóm «Chấm công – Sản lượng dự án».',16,1); RETURN; END;
BEGIN TRAN;
    IF OBJECT_ID('dbo._bk_SYS_MENU_phancongduan_20261208') IS NULL
        SELECT ControllerName, NhomQuyenId, NgaySaoLuu = GETDATE()
        INTO dbo._bk_SYS_MENU_phancongduan_20261208
        FROM dbo.SYS_MENU WHERE ControllerName = 'phancongduancontroller';

    UPDATE dbo.SYS_MENU SET NhomQuyenId = @dich
    WHERE ControllerName = 'phancongduancontroller' AND ISNULL(NhomQuyenId,0x0) <> @dich;
    DECLARE @so INT = @@ROWCOUNT;
COMMIT;
SELECT DaChuyen = @so, NhomDich = (SELECT TenGoi FROM dbo.PHANQUYEN_NHOMQUYEN WHERE Id=@dich),
       NhomHienTai = (SELECT n.TenGoi FROM dbo.SYS_MENU m JOIN dbo.PHANQUYEN_NHOMQUYEN n ON n.Id=m.NhomQuyenId WHERE m.ControllerName='phancongduancontroller');

/* ===== ĐẢO NGƯỢC =====
UPDATE m SET m.NhomQuyenId = b.NhomQuyenId
FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_phancongduan_20261208 b ON b.ControllerName = m.ControllerName;
*/
