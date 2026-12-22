/* 10/12/2026 — Bổ sung đơn vị cho tài khoản thiếu dòng TAIKHOAN_DONVI (thaoltt88, tạo 08/12)
   Lỗi: trigger trg_TAIKHOAN_DongBoDonVi đang TẮT (từ 02/12, chờ deploy BE) + TAIKHOAN.DonViId NULL → không có dòng TAIKHOAN_DONVI
        → RLS dbo.fn_RLS_DonVi ẩn mọi bảng có DonViId: PROD thaoltt88 thấy 0/200 dự án, 1/477 hồ sơ nhân sự → màn nào cũng rỗng.
   Sửa: gán đơn vị HINOVA (06F58867…, như 109/124 tài khoản) + dòng TAIKHOAN_DONVI IsDangChon = IsMacDinh = IsXemTatCa = 1
        (giống MỌI tài khoản đang hoạt động: 124/124 IsXemTatCa = 1). Code gốc: TAIKHOANService.Insert tự thêm dòng (chờ deploy BE).
   Idempotent. Chạy: DEV 10/12 ✓ · PROD 10/12 ✓ (chủ dự án «Chạy PROD»; sau chạy thaoltt88 thấy 200/200 dự án, 477/477 hồ sơ; 0 tài khoản hoạt động còn thiếu đơn vị).
   PHỤC HỒI:
     DELETE dbo.TAIKHOAN_DONVI WHERE NguoiTao = 'claude:donvi-1012';
     UPDATE dbo.TAIKHOAN SET DonViId = NULL WHERE UserName = 'thaoltt88';   -- giá trị cũ NULL
*/
SET XACT_ABORT ON;
BEGIN TRAN;
DECLARE @dv UNIQUEIDENTIFIER = '06F58867-F9A1-4F3D-84A9-7C78352ED824';   -- CÔNG TY CỔ PHẦN CÔNG NGHỆ HINOVA

UPDATE t SET DonViId = @dv
FROM dbo.TAIKHOAN t
WHERE t.UserName = 'thaoltt88' AND t.DonViId IS NULL AND EXISTS (SELECT 1 FROM dbo.DM_DONVI d WHERE d.Id = @dv);

INSERT dbo.TAIKHOAN_DONVI (TaiKhoanId, DonViId, VaiTroId, IsMacDinh, IsDangChon, IsXemTatCa, IsActived, NguoiTao)
SELECT t.Id, @dv, t.VaiTroId, 1, 1, 1, 1, 'claude:donvi-1012'
FROM dbo.TAIKHOAN t
WHERE t.UserName = 'thaoltt88' AND t.IsDeleted = 0
  AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = t.Id AND m.IsActived = 1 AND m.IsDangChon = 1);
COMMIT;
GO
