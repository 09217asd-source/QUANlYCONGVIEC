/* 14/12/2026 — chủ dự án: «cho tài khoản admin quản lý cả hai luôn» (O2 + DND như ceo)
   admin thêm 2 dòng TAIKHOAN_DONVI (vai trò = vai trò mặc định của admin, không «xem tất cả»)
   → menu tài khoản › Đơn vị làm việc + hộp chọn đơn vị khi đăng nhập có HINOVA / O2 / DND.
   Idempotent. PHỤC HỒI:
     UPDATE m SET IsActived = 0, IsDangChon = 0 FROM dbo.TAIKHOAN_DONVI m JOIN dbo.TAIKHOAN t ON t.Id = m.TaiKhoanId
     WHERE t.UserName = 'admin' AND m.NguoiTao = 'claude:admin-dv-1412';
     (+ nếu admin đang chọn O2/DND: UPDATE dòng IsMacDinh = 1 của admin SET IsDangChon = 1)
   Đã chạy: DEV 14/12 · PROD 14/12 */
SET NOCOUNT ON;
DECLARE @Tk uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = 'admin' AND IsDeleted = 0);
DECLARE @Vt uniqueidentifier = COALESCE((SELECT TOP (1) VaiTroId FROM dbo.TAIKHOAN_DONVI WHERE TaiKhoanId = @Tk AND IsMacDinh = 1),
                                        (SELECT VaiTroId FROM dbo.TAIKHOAN WHERE Id = @Tk));
IF @Tk IS NULL THROW 50001, N'Không thấy tài khoản admin', 1;
DECLARE @Dv TABLE (Id uniqueidentifier);
INSERT @Dv SELECT Id FROM dbo.DM_DONVI WHERE IsDeleted = 0 AND (TenGoi LIKE N'%O2 VIỆT NAM%' OR TenGoi LIKE N'%CÔNG NGHỆ DND%');
IF (SELECT COUNT(*) FROM @Dv) <> 2 THROW 50002, N'Không xác định đúng 2 đơn vị O2 / DND', 1;
UPDATE m SET IsActived = 1, NgaySua = GETDATE(), NguoiSua = 'claude:admin-dv-1412'
FROM dbo.TAIKHOAN_DONVI m JOIN @Dv d ON d.Id = m.DonViId WHERE m.TaiKhoanId = @Tk AND m.IsActived = 0;
INSERT dbo.TAIKHOAN_DONVI (TaiKhoanId, DonViId, VaiTroId, IsMacDinh, IsDangChon, IsXemTatCa, IsActived, NguoiTao)
SELECT @Tk, d.Id, @Vt, 0, 0, 0, 1, 'claude:admin-dv-1412' FROM @Dv d
WHERE NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = @Tk AND m.DonViId = d.Id);
SELECT d.TenGoi, m.IsMacDinh, m.IsDangChon, m.IsXemTatCa FROM dbo.TAIKHOAN_DONVI m JOIN dbo.DM_DONVI d ON d.Id = m.DonViId
WHERE m.TaiKhoanId = @Tk AND m.IsActived = 1;
