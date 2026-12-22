/* =====================================================================================================
   QUYỀN «Ghi nhận chi phí thực tế» (ghinhanchiphithucteduancontroller) cho vai trò «Điều hành (CEO)» — 12/12/2026
   Chủ dự án «Sửa cả 3» sau khi thử ghi dữ liệu 12/12: vai trò CEO chỉ có Xem · Duyệt · Thống kê (mã 49) → ceo không ghi nhận /
   sửa / xoá khoản chi được (BE THEMMOI / XOA từ chối). Bổ sung Thêm + Cập nhật + Xoá vào dòng PHANQUYEN sẵn có (quyền sẵn có của màn).
   Vai trò này chỉ gán cho ceo. Idempotent. Sao lưu: _bk_PHANQUYEN_gncp_ceo_20261212. Phục hồi: khối cuối tệp.
   ĐÃ CHẠY: DEV 12/12 ✓ · PROD 12/12 ✓ (ceo 49 → 63, sao lưu _bk_PHANQUYEN_gncp_ceo_20261212)
   ===================================================================================================== */
SET NOCOUNT ON; SET XACT_ABORT ON;
BEGIN TRAN;
DECLARE @vt UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = N'Điều hành (CEO)');
IF @vt IS NULL THROW 50000, N'Không thấy vai trò Điều hành (CEO)', 1;
IF OBJECT_ID('dbo._bk_PHANQUYEN_gncp_ceo_20261212') IS NULL
    SELECT *, NgaySaoLuu = GETDATE() INTO dbo._bk_PHANQUYEN_gncp_ceo_20261212
    FROM dbo.PHANQUYEN WHERE VaiTroId = @vt AND ControllerName = 'ghinhanchiphithucteduancontroller';
IF EXISTS (SELECT 1 FROM dbo.PHANQUYEN WHERE VaiTroId = @vt AND ControllerName = 'ghinhanchiphithucteduancontroller')
    UPDATE dbo.PHANQUYEN SET IsXem = 1, IsThem = 1, IsCapNhat = 1, IsXoa = 1
    WHERE VaiTroId = @vt AND ControllerName = 'ghinhanchiphithucteduancontroller' AND (IsThem = 0 OR IsCapNhat = 0 OR IsXem = 0 OR IsXoa = 0);
ELSE
    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    VALUES (NEWID(), @vt, 'ghinhanchiphithucteduancontroller', 1, 1, 1, 1, 1, 1);
PRINT N'Cập nhật quyền: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));
COMMIT;

/* ---- PHỤC HỒI ----
UPDATE p SET p.IsThem = b.IsThem, p.IsCapNhat = b.IsCapNhat, p.IsXem = b.IsXem, p.IsXoa = b.IsXoa
FROM dbo.PHANQUYEN p JOIN dbo._bk_PHANQUYEN_gncp_ceo_20261212 b ON b.Id = p.Id;
*/
