/* 13/12/2026 — chủ dự án: «hãy phân quyền cho admin toàn quyền».
   Vai trò «Quản trị» dùng chung với hieutc, tunh (nhóm cộng dồn) → KHÔNG sửa vai trò đó.
   Thêm vai trò riêng «Admin · Toàn quyền» (Ma ADMIN_TOANQUYEN) đủ 6 thao tác mọi chức năng SYS_MENU đang hoạt động,
   gắn làm nhóm cộng dồn CHỈ cho tài khoản admin. Không ai khác đổi quyền. Idempotent: chạy lại là bổ sung chức năng SYS_MENU mới.
   Đã chạy: DEV 13/12 (chỉ admin +220 chức năng, 0 mất quyền) · PROD 13/12 (chỉ admin +213, 0 mất quyền; admin 238/238 chức năng đang hoạt động đủ 6 quyền).
   PHỤC HỒI (bỏ hẳn):
     DELETE N FROM dbo.HT_TAIKHOAN_NHOMQUYEN N JOIN dbo.VAITRO V ON V.Id=N.VaiTroId WHERE V.Ma='ADMIN_TOANQUYEN';
     DELETE P FROM dbo.PHANQUYEN P JOIN dbo.VAITRO V ON V.Id=P.VaiTroId WHERE V.Ma='ADMIN_TOANQUYEN';
     DELETE FROM dbo.VAITRO WHERE Ma='ADMIN_TOANQUYEN';
*/
SET XACT_ABORT ON;
BEGIN TRAN;
DECLARE @V UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE Ma = 'ADMIN_TOANQUYEN');
IF @V IS NULL
BEGIN
    SET @V = NEWID();
    INSERT dbo.VAITRO (Id, TenGoi, NgayTao, NguoiTao, IsActived, IsDeleted, Ma, IsSystemDefault)
    VALUES (@V, N'Admin · Toàn quyền', GETDATE(), 'claude:admin-toanquyen', 1, 0, 'ADMIN_TOANQUYEN', 1);
END
ELSE
    UPDATE dbo.VAITRO SET IsActived = 1, IsDeleted = 0 WHERE Id = @V;

UPDATE P SET IsXem = 1, IsThem = 1, IsCapNhat = 1, IsXoa = 1, IsDuyet = 1, IsThongKe = 1
FROM dbo.PHANQUYEN P WHERE P.VaiTroId = @V;

INSERT dbo.PHANQUYEN (VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT DISTINCT @V, S.ControllerName, 1, 1, 1, 1, 1, 1
FROM dbo.SYS_MENU S
WHERE S.IsActived = 1 AND ISNULL(S.ControllerName, '') <> ''
  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN P WHERE P.VaiTroId = @V AND P.ControllerName = S.ControllerName);

INSERT dbo.HT_TAIKHOAN_NHOMQUYEN (TaiKhoanId, VaiTroId, NguoiSua)
SELECT T.Id, @V, 'claude:admin-toanquyen' FROM dbo.TAIKHOAN T
WHERE T.UserName = 'admin'
  AND NOT EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_NHOMQUYEN N WHERE N.TaiKhoanId = T.Id AND N.VaiTroId = @V);
COMMIT;
