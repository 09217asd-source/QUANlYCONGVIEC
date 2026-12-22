/* =====================================================================================================================
   GỘM NHÓM QUYỀN «Thống kê - Báo cáo» (08/12/2026)
   Chủ dự án 08/12: nhóm «Thống kê - Báo cáo» phải chứa hết các chức năng báo cáo/thống kê. Chọn «Gộm hết 1 nhóm».
   - Đổi tên nhóm «06. Báo cáo – Thống kê» → «Thống kê - Báo cáo».
   - Chuyển vào nhóm đó: 3 CN của «06. Báo cáo & Thống kê» (theo dự án) + 2 CN đang ở nhóm «Công việc» (thống kê cá nhân).
   - Nhóm «06. Báo cáo & Thống kê» rỗng → IsActived = 0 (không xoá).
   LƯU Ý: đổi SYS_MENU.NhomQuyenId chỉ đổi CÁCH GOM NHÓM/HIỂN THỊ, KHÔNG đổi quyền thật (PHANQUYEN khoá theo ControllerName).
   Idempotent. Sao lưu: _bk_SYS_MENU_tkbc_20261208, _bk_NHOMQUYEN_tkbc_20261208. Đảo ngược: khối cuối tệp.
   Đã chạy: PROD 08/12/2026 ✓ (chuyển 5 CN → nhóm «Thống kê - Báo cáo» đủ 10 CN; «06. Báo cáo & Thống kê» rỗng, IsActived=0)
            DEV 08/12/2026 ✓ (chuyển 4 CN → 9 CN; DEV thiếu 1 controller báo cáo so với PROD).
   ===================================================================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @tenMoi NVARCHAR(200) = N'Thống kê - Báo cáo';
DECLARE @dich UNIQUEIDENTIFIER = COALESCE(
    (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE TenGoi = @tenMoi),
    (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE TenGoi LIKE N'%Báo cáo%Thống kê%' AND TenGoi NOT LIKE N'%&%'));
DECLARE @nguon UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE TenGoi LIKE N'%Báo cáo & Thống kê%');

-- Danh sách controller sẽ gom về nhóm đích (3 theo dự án + 2 cá nhân)
DECLARE @cv TABLE (C VARCHAR(256) PRIMARY KEY);
INSERT @cv VALUES ('thongkeduancontroller'),('thongkesogiocongtheoduancontroller'),('sogiocongnhanviensovoiduancontroller'),
                  ('thongkebaocaocongvieccanhan'),('thongkebaocaocongvieccanhancontroller');

BEGIN TRAN;
    -- Sao lưu trạng thái hiện tại
    IF OBJECT_ID('dbo._bk_SYS_MENU_tkbc_20261208') IS NULL
        SELECT m.ControllerName, m.NhomQuyenId, NgaySaoLuu = GETDATE()
        INTO dbo._bk_SYS_MENU_tkbc_20261208
        FROM dbo.SYS_MENU m WHERE m.ControllerName IN (SELECT C FROM @cv);
    IF OBJECT_ID('dbo._bk_NHOMQUYEN_tkbc_20261208') IS NULL
        SELECT n.Id, n.TenGoi, n.IsActived, NgaySaoLuu = GETDATE()
        INTO dbo._bk_NHOMQUYEN_tkbc_20261208
        FROM dbo.PHANQUYEN_NHOMQUYEN n WHERE n.Id IN (@dich, @nguon);

    -- 1) Đổi tên nhóm đích
    UPDATE dbo.PHANQUYEN_NHOMQUYEN SET TenGoi = @tenMoi WHERE Id = @dich AND TenGoi <> @tenMoi;

    -- 2) Chuyển các controller về nhóm đích
    UPDATE m SET m.NhomQuyenId = @dich
    FROM dbo.SYS_MENU m WHERE m.ControllerName IN (SELECT C FROM @cv) AND ISNULL(m.NhomQuyenId, 0x0) <> @dich;
    DECLARE @soChuyen INT = @@ROWCOUNT;

    -- 3) Nhóm nguồn rỗng → tắt
    IF @nguon IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE NhomQuyenId = @nguon)
        UPDATE dbo.PHANQUYEN_NHOMQUYEN SET IsActived = 0 WHERE Id = @nguon;
COMMIT;

SELECT NhomDich = @dich, NhomNguon = @nguon, SoChuyen = @soChuyen,
       SoCN_NhomDich = (SELECT COUNT(*) FROM dbo.SYS_MENU WHERE NhomQuyenId = @dich),
       SoCN_NhomNguon = (SELECT COUNT(*) FROM dbo.SYS_MENU WHERE NhomQuyenId = @nguon);

/* ===== ĐẢO NGƯỢC =====
BEGIN TRAN;
  UPDATE m SET m.NhomQuyenId = b.NhomQuyenId
  FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_tkbc_20261208 b ON b.ControllerName = m.ControllerName;
  UPDATE n SET n.TenGoi = b.TenGoi, n.IsActived = b.IsActived
  FROM dbo.PHANQUYEN_NHOMQUYEN n JOIN dbo._bk_NHOMQUYEN_tkbc_20261208 b ON b.Id = n.Id;
COMMIT;
*/
