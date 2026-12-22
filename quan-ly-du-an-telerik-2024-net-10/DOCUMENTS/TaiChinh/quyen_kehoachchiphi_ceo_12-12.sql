/* =====================================================================================================
   QUYỀN «Kế hoạch chi phí» (kehoachchiphicontroller) cho vai trò «Điều hành (CEO)» — 12/12/2026
   Chủ dự án: «KeHoachChiPhi không cho thêm mới hoặc cập nhật kế hoạch chi phí từng dự án, thêm nút lập kế hoạch».
   Nguyên nhân: vai trò CEO chỉ có Xem · Duyệt · Thống kê → FE ẩn nút «Lập kế hoạch» + ✏, BE (AttributePermission
   THEMMOI / CAPNHAT) từ chối. Bổ sung Thêm + Cập nhật vào dòng PHANQUYEN sẵn có (quyền sẵn có của màn, không quyền mới;
   đúng ghi chú menu_kehoach_taichinh_nam_12-12.sql «sửa / trình: CEO + Kế toán»). Vai trò này chỉ gán cho ceo.
   Không đổi Xoá. Idempotent. Sao lưu: _bk_PHANQUYEN_khcp_ceo_20261212. Phục hồi: khối cuối tệp.
   ĐÃ CHẠY: DEV 12/12 ✓ · PROD 12/12 ✓ (ceo 1,1,1,0,1,1)
   ===================================================================================================== */
SET NOCOUNT ON; SET XACT_ABORT ON;
BEGIN TRAN;
DECLARE @vt UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = N'Điều hành (CEO)');
IF @vt IS NULL THROW 50000, N'Không thấy vai trò Điều hành (CEO)', 1;
IF OBJECT_ID('dbo._bk_PHANQUYEN_khcp_ceo_20261212') IS NULL
    SELECT *, NgaySaoLuu = GETDATE() INTO dbo._bk_PHANQUYEN_khcp_ceo_20261212
    FROM dbo.PHANQUYEN WHERE VaiTroId = @vt AND ControllerName = 'kehoachchiphicontroller';
IF EXISTS (SELECT 1 FROM dbo.PHANQUYEN WHERE VaiTroId = @vt AND ControllerName = 'kehoachchiphicontroller')
    UPDATE dbo.PHANQUYEN SET IsXem = 1, IsThem = 1, IsCapNhat = 1
    WHERE VaiTroId = @vt AND ControllerName = 'kehoachchiphicontroller' AND (IsThem = 0 OR IsCapNhat = 0 OR IsXem = 0);
ELSE
    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    VALUES (NEWID(), @vt, 'kehoachchiphicontroller', 1, 1, 1, 0, 1, 1);
PRINT N'Cập nhật quyền: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));
COMMIT;

/* ---- PHỤC HỒI ----
UPDATE p SET p.IsThem = b.IsThem, p.IsCapNhat = b.IsCapNhat, p.IsXem = b.IsXem
FROM dbo.PHANQUYEN p JOIN dbo._bk_PHANQUYEN_khcp_ceo_20261212 b ON b.Id = p.Id;
*/
