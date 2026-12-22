/* Thêm quyền Kế toán (Thêm + Cập nhật + Xoá) cho vai trò «Điều hành (CEO)» — chủ dự án yêu cầu 07/12/2026 «Thêm quyền Kế toán cho vai trò ceo trên PROD».
   Lý do: BE mới (bịt lỗ hổng api/dexuat-muahang + ketoan-tienich, chờ deploy) xét quyền Kế toán thật; trước đây vai trò ceo PROD chỉ có Xem + Duyệt + Thống kê
   → sau deploy ceo không lập / sửa / xoá được đề xuất mua hàng, tệp Kế toán.
   Vai trò 3BFBC6E2-53BB-46B7-B543-64F31BC2A9C6 chỉ có tài khoản ceo dùng (kiểm 07/12). Giữ Xem / Duyệt / Thống kê.
   Idempotent. ĐÃ CHẠY PROD 07/12/2026 (claude:bit-lo-hong-quyen-be). DEV: không chạy — DEV thiếu dòng SYS_MENU ketoancontroller nên quyền Kế toán không có hiệu lực ở DEV.
*/
SET XACT_ABORT ON;
DECLARE @vt UNIQUEIDENTIFIER = (SELECT VaiTroId FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0);
IF @vt IS NULL THROW 51000, N'Không thấy vai trò của ceo', 1;

IF OBJECT_ID('dbo._bk_PHANQUYEN_ketoan_ceo_20261207') IS NULL
    SELECT * INTO dbo._bk_PHANQUYEN_ketoan_ceo_20261207 FROM dbo.PHANQUYEN WHERE VaiTroId = @vt AND ControllerName = 'ketoancontroller';

BEGIN TRAN;
IF EXISTS (SELECT 1 FROM dbo.PHANQUYEN WHERE VaiTroId = @vt AND ControllerName = 'ketoancontroller')
    UPDATE dbo.PHANQUYEN SET IsXem = 1, IsThem = 1, IsCapNhat = 1, IsXoa = 1
    WHERE VaiTroId = @vt AND ControllerName = 'ketoancontroller';
ELSE
    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    VALUES (NEWID(), @vt, 'ketoancontroller', 1, 1, 1, 1, 1, 1);
COMMIT;
GO

/* ===== PHỤC HỒI (chạy tay nếu cần) =====
UPDATE p SET IsXem = b.IsXem, IsThem = b.IsThem, IsCapNhat = b.IsCapNhat, IsXoa = b.IsXoa, IsDuyet = b.IsDuyet, IsThongKe = b.IsThongKe
FROM dbo.PHANQUYEN p JOIN dbo._bk_PHANQUYEN_ketoan_ceo_20261207 b ON b.Id = p.Id;
-- (nếu bản sao lưu rỗng = dòng do script thêm mới → xoá dòng ketoancontroller của vai trò ceo)
*/
